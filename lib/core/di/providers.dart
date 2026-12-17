import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/contacts/domain/usecases/contact_usecases.dart';
import '../../features/contacts/data/remote/contact_api.dart';
import '../../features/contacts/data/repositories/contact_repository_impl.dart';
import '../../features/contacts/data/sync/sync_engine.dart';
import '../../features/contacts/domain/repositories/contact_repository.dart';
import '../database/app_database.dart';
import '../network/dio_client.dart';

bool _isOnline(List<ConnectivityResult> r) =>
    !r.contains(ConnectivityResult.none);

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final apiProvider = Provider((ref) => ContactApi(createDio()));

final repositoryProvider = Provider<ContactRepository>(
  (ref) => ContactRepositoryImpl(
    ref.watch(databaseProvider),
    ref.watch(apiProvider),
  ),
);

final syncEngineProvider = Provider<SyncEngine>((ref) {
  final connectivity = Connectivity();
  final engine = SyncEngine(
    ref.watch(databaseProvider),
    ref.watch(apiProvider),
    isOnline: () async => _isOnline(await connectivity.checkConnectivity()),
  )..start(connectivity.onConnectivityChanged.map(_isOnline));
  ref.onDispose(engine.dispose);
  return engine;
});
final saveContactProvider =
    Provider((ref) => SaveContact(ref.watch(repositoryProvider)));

final deleteContactProvider =
    Provider((ref) => DeleteContact(ref.watch(repositoryProvider)));