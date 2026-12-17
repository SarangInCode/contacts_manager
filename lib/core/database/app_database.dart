import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../features/contacts/data/local/contact_tables.dart';
import '../../features/contacts/domain/entities/contact.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Contacts, SyncQueue])
class AppDatabase extends _$AppDatabase {
    AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'contacts'));
  @override
  int get schemaVersion => 1;
} 