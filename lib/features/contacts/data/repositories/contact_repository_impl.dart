import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/contact.dart';
import '../../domain/repositories/contact_repository.dart';
import '../local/contact_tables.dart';
import '../remote/contact_api.dart';

class ContactRepositoryImpl implements ContactRepository {
  ContactRepositoryImpl(this._db, this._api);

  final AppDatabase _db;
  final ContactApi _api;
  CancelToken? _searchToken;

  @override
  Stream<List<Contact>> watchContacts({String query = ''}) {
    final select = _db.select(_db.contacts)
      ..where((t) => t.isDeleted.equals(false))
      ..orderBy([(t) => OrderingTerm(expression: t.remoteId)]);
    if (query.isNotEmpty) {
      select.where((t) => t.name.contains(query) | t.email.contains(query));
    }
    return select.watch().map((rows) => rows.map(_toEntity).toList());
  }

  @override
  Stream<Contact?> watchContact(String localId) {
    final select = _db.select(_db.contacts)
      ..where((t) => t.localId.equals(localId) & t.isDeleted.equals(false));
    return select
        .watchSingleOrNull()
        .map((row) => row == null ? null : _toEntity(row));
  }

  @override
  Future<bool> fetchPage(int skip) async {
    final page = await _api.fetchPage(skip: skip);
    await _cache(page);
    return page.length == 20;
  }

  @override
  Future<void> searchRemote(String query) async {
    _searchToken?.cancel();
    final token = _searchToken = CancelToken();
    try {
      await _cache(await _api.search(query, cancelToken: token));
    } on DioException catch (e) {
      if (!CancelToken.isCancel(e)) rethrow;
    }
  }

  @override
  Future<void> create({
    required String name,
    required String email,
    required String phone,
  }) {
    final localId = const Uuid().v4();
    return _db.transaction(() async {
      await _db.into(_db.contacts).insert(
            ContactsCompanion.insert(
              localId: localId,
              name: name,
              email: Value(email),
              phone: Value(phone),
              syncStatus: SyncStatus.pending,
              isModified: const Value(true),
            ),
          );
      await _enqueue(localId, SyncOperation.create);
    });
  }

  @override
  Future<void> update(Contact contact) => _db.transaction(() async {
        await _write(
          contact.localId,
          ContactsCompanion(
            name: Value(contact.name),
            email: Value(contact.email),
            phone: Value(contact.phone),
            syncStatus: const Value(SyncStatus.pending),
            isModified: const Value(true),
          ),
        );
        await _enqueue(contact.localId, SyncOperation.update);
      });

  @override
  Future<void> delete(String localId) => _db.transaction(() async {
        await _write(
          localId,
          const ContactsCompanion(
            isDeleted: Value(true),
            isModified: Value(true),
            syncStatus: Value(SyncStatus.pending),
          ),
        );
        await _enqueue(localId, SyncOperation.delete);
      });

  /// Keeps at most one queued operation per contact.
  Future<void> _enqueue(String localId, SyncOperation next) async {
    final queued = await (_db.select(_db.syncQueue)
          ..where((t) => t.localId.equals(localId)))
        .getSingleOrNull();

    if (queued != null) {
      await _db.delete(_db.syncQueue).delete(queued);
    }

    final neverSent = queued?.operation == SyncOperation.create;
    if (neverSent && next == SyncOperation.delete) {
      await (_db.delete(_db.contacts)
            ..where((t) => t.localId.equals(localId)))
          .go();
      return;
    }

    // A fresh row gets a new id, so an in-flight sync can't remove this change.
    await _db.into(_db.syncQueue).insert(
          SyncQueueCompanion.insert(
            localId: localId,
            operation: neverSent ? SyncOperation.create : next,
          ),
        );
  }

  Future<void> _write(String localId, ContactsCompanion values) =>
      (_db.update(_db.contacts)..where((t) => t.localId.equals(localId)))
          .write(values);

  Future<void> _cache(List<ContactDto> items) => _db.transaction(() async {
        for (final dto in items) {
          final existing = await (_db.select(_db.contacts)
                ..where((t) => t.remoteId.equals(dto.id)))
              .getSingleOrNull();
          if (existing?.isModified ?? false) continue;

          await _db.into(_db.contacts).insertOnConflictUpdate(
                ContactsCompanion.insert(
                  localId: existing?.localId ?? 'remote-${dto.id}',
                  remoteId: Value(dto.id),
                  name: dto.name,
                  email: Value(dto.email),
                  phone: Value(dto.phone),
                  avatar: Value(dto.avatar),
                  syncStatus: SyncStatus.synced,
                ),
              );
        }
      });

  Contact _toEntity(ContactRow row) => Contact(
        localId: row.localId,
        remoteId: row.remoteId,
        name: row.name,
        email: row.email,
        phone: row.phone,
        avatar: row.avatar,
        syncStatus: row.syncStatus,
      );
}