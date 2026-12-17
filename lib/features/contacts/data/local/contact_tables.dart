import 'package:drift/drift.dart';

import '../../domain/entities/contact.dart';

enum SyncOperation { create, update, delete }

@DataClassName('ContactRow')
class Contacts extends Table {
  TextColumn get localId => text()();
  IntColumn get remoteId => integer().nullable().unique()();
  TextColumn get name => text()();
  TextColumn get email => text().withDefault(const Constant(''))();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get avatar => text().withDefault(const Constant(''))();
  TextColumn get syncStatus => textEnum<SyncStatus>()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  BoolColumn get isModified => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {localId};
}

@DataClassName('SyncOp')
class SyncQueue extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get localId => text()();
  TextColumn get operation => textEnum<SyncOperation>()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextRetryAt => dateTime().nullable()();
  TextColumn get lastError => text().nullable()();
}