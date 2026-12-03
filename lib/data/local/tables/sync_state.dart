import 'package:drift/drift.dart';

/// 同步游標（目前只存上次 pull 時間）。
@DataClassName('SyncStateRow')
class SyncState extends Table {
  TextColumn get id => text()();
  DateTimeColumn get lastPulledAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
