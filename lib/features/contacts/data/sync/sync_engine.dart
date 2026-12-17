import 'dart:async';

import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/contact.dart';
import '../local/contact_tables.dart';
import '../remote/contact_api.dart';

class SyncEngine {
  SyncEngine(this._db, this._api, {required this.isOnline});

  static const maxAttempts = 5;

  final AppDatabase _db;
  final ContactApi _api;
  final Future<bool> Function() isOnline;

  final _subscriptions = <StreamSubscription<Object?>>[];
  Timer? _retryTimer;
  Future<void>? _running;
  bool _runAgain = false;

  void start(Stream<bool> onlineChanges) {
    _subscriptions
      ..add(onlineChanges.listen((online) {
        if (online) _onReconnect();
      }))
      ..add(_db
          .tableUpdates(TableUpdateQuery.onTable(_db.syncQueue))
          .listen((_) => flush()));
    flush();
  }

  void dispose() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    _retryTimer?.cancel();
  }

  /// Only one flush runs at a time.
  Future<void> flush() {
    if (_running != null) {
      _runAgain = true;
      return _running!;
    }
    return _running = _drain().whenComplete(() => _running = null);
  }

  Stream<int> watchFailedCount() => (_db.select(_db.syncQueue)
        ..where((t) => t.attempts.isBiggerOrEqualValue(maxAttempts)))
      .watch()
      .map((ops) => ops.length);

  Future<void> retryFailed() async {
    await _db.transaction(() async {
      final ops = await _db.select(_db.syncQueue).get();
      for (final op in ops) {
        await _setStatus(op.localId, SyncStatus.pending);
      }
      await _db.update(_db.syncQueue).write(const SyncQueueCompanion(
            attempts: Value(0),
            nextRetryAt: Value(null),
          ));
    });
    await flush();
  }

  Future<void> _onReconnect() async {
    await (_db.update(_db.syncQueue)
          ..where((t) => t.attempts.isSmallerThanValue(maxAttempts)))
        .write(const SyncQueueCompanion(nextRetryAt: Value(null)));
    await flush();
  }

  Future<void> _drain() async {
    do {
      _runAgain = false;
      if (!await isOnline()) return;

      final now = DateTime.now();
      final due = await (_db.select(_db.syncQueue)
            ..where((t) =>
                t.attempts.isSmallerThanValue(maxAttempts) &
                (t.nextRetryAt.isNull() |
                    t.nextRetryAt.isSmallerOrEqualValue(now)))
            ..orderBy([(t) => OrderingTerm(expression: t.id)]))
          .get();

      for (final op in due) {
        await _process(op);
      }
    } while (_runAgain);

    await _scheduleRetry();
  }

  Future<void> _process(SyncOp op) async {
    // Skip if a newer change has replaced this operation.
    final current = await (_db.select(_db.syncQueue)
          ..where((t) => t.id.equals(op.id)))
        .getSingleOrNull();
    final row = await (_db.select(_db.contacts)
          ..where((t) => t.localId.equals(op.localId)))
        .getSingleOrNull();
    if (current == null || row == null) return;

    try {
      await _send(op.operation, row);
      await _onSuccess(op);
    } on Failure catch (e) {
      await _onFailure(op, e);
    }
  }

  Future<void> _send(SyncOperation operation, ContactRow row) async {
    final names = row.name.split(' ');
    final body = <String, dynamic>{
      'firstName': names.first,
      'lastName': names.skip(1).join(' '),
      'email': row.email,
      'phone': row.phone,
    };
    final remoteId = row.remoteId;

    try {
      switch (operation) {
        case SyncOperation.create:
          await _api.create(body);
        case SyncOperation.update:
          // App-created contacts don't exist on DummyJSON.
          if (remoteId != null) await _api.update(remoteId, body);
        case SyncOperation.delete:
          if (remoteId != null) await _api.delete(remoteId);
      }
    } on NotFoundFailure {
      // Already gone on the server, so there is nothing left to send.
    }
  }

  Future<void> _onSuccess(SyncOp op) => _db.transaction(() async {
        final removed = await (_db.delete(_db.syncQueue)
              ..where((t) => t.id.equals(op.id)))
            .go();

        if (removed == 0) {
          // Edited while being created: the newer change is now an update.
          if (op.operation == SyncOperation.create) {
            await (_db.update(_db.syncQueue)
                  ..where((t) => t.localId.equals(op.localId)))
                .write(const SyncQueueCompanion(
              operation: Value(SyncOperation.update),
            ));
          }
          return;
        }
        // Deleted rows stay hidden so a refresh can't bring them back.
        await _setStatus(op.localId, SyncStatus.synced);
      });

  Future<void> _onFailure(SyncOp op, Failure failure) =>
      _db.transaction(() async {
        final attempts = op.attempts + 1;
        final updated = await (_db.update(_db.syncQueue)
              ..where((t) => t.id.equals(op.id)))
            .write(SyncQueueCompanion(
          attempts: Value(attempts),
          nextRetryAt: Value(
            DateTime.now().add(Duration(seconds: 1 << attempts)),
          ),
          lastError: Value(failure.message),
        ));
        if (updated > 0 && attempts >= maxAttempts) {
          await _setStatus(op.localId, SyncStatus.failed);
        }
      });

  Future<void> _setStatus(String localId, SyncStatus status) =>
      (_db.update(_db.contacts)..where((t) => t.localId.equals(localId)))
          .write(ContactsCompanion(syncStatus: Value(status)));

  Future<void> _scheduleRetry() async {
    _retryTimer?.cancel();
    final waiting = await (_db.select(_db.syncQueue)
          ..where((t) =>
              t.attempts.isSmallerThanValue(maxAttempts) &
              t.nextRetryAt.isNotNull())
          ..orderBy([(t) => OrderingTerm(expression: t.nextRetryAt)])
          ..limit(1))
        .getSingleOrNull();
    if (waiting == null) return;

    final delay = waiting.nextRetryAt!.difference(DateTime.now());
    _retryTimer = Timer(
      delay.isNegative ? const Duration(seconds: 1) : delay,
      flush,
    );
  }
}