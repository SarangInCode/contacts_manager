import 'package:contacts_manager/core/database/app_database.dart';
import 'package:contacts_manager/core/error/failures.dart';
import 'package:contacts_manager/features/contacts/data/remote/contact_api.dart';
import 'package:contacts_manager/features/contacts/data/repositories/contact_repository_impl.dart';
import 'package:contacts_manager/features/contacts/data/sync/sync_engine.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockApi extends Mock implements ContactApi {}

void main() {
  late AppDatabase db;
  late MockApi api;
  late ContactRepositoryImpl repository;
  late SyncEngine engine;
  var online = true;

  setUpAll(() => registerFallbackValue(<String, dynamic>{}));

  setUp(() {
    online = true;
    db = AppDatabase(NativeDatabase.memory());
    api = MockApi();
    repository = ContactRepositoryImpl(db, api);
    engine = SyncEngine(db, api, isOnline: () async => online);
  });

  tearDown(() async {
    engine.dispose();
    await db.close();
  });

  Future<void> createContact() => repository.create(
        name: 'Asha Rao',
        email: 'asha@test.com',
        phone: '9876543210',
      );

  test('offline create is saved and queued', () async {
    online = false;
    await createContact();
    await engine.flush();

    expect(await db.select(db.contacts).get(), hasLength(1));
    expect(await db.select(db.syncQueue).get(), hasLength(1));
    verifyNever(() => api.create(any()));
  });

  test('create then delete while offline sends nothing', () async {
    await createContact();
    final row = await db.select(db.contacts).getSingle();
    await repository.delete(row.localId);
    await engine.flush();

    expect(await db.select(db.contacts).get(), isEmpty);
    expect(await db.select(db.syncQueue).get(), isEmpty);
    verifyNever(() => api.create(any()));
  });

  test('successful sync empties the queue', () async {
    when(() => api.create(any())).thenAnswer((_) async => 209);
    await createContact();
    await engine.flush();

    expect(await db.select(db.syncQueue).get(), isEmpty);
    final row = await db.select(db.contacts).getSingle();
    expect(row.syncStatus.name, 'synced');
  });

  test('failed sync records an attempt and a retry time', () async {
    when(() => api.create(any())).thenThrow(const NetworkFailure());
    await createContact();
    await engine.flush();

    final op = await db.select(db.syncQueue).getSingle();
    expect(op.attempts, 1);
    expect(op.nextRetryAt, isNotNull);
  });

  test('refresh does not overwrite a local edit', () async {
    when(() => api.fetchPage(skip: 0)).thenAnswer((_) async => const [
          ContactDto(
            id: 1,
            name: 'Server Name',
            email: 'server@test.com',
            phone: '1234567890',
            avatar: '',
          ),
        ]);

    await repository.fetchPage(0);
    final contact = (await repository.watchContacts().first).single;
    await repository.update(contact);
    await db.customStatement("UPDATE contacts SET name = 'Local Name'");
    await repository.fetchPage(0);

    final row = await db.select(db.contacts).getSingle();
    expect(row.name, 'Local Name');
  });
}