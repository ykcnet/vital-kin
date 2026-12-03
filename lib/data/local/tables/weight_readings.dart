import 'package:drift/drift.dart';

import 'profiles.dart';

/// 體重（§5.1 WEIGHT_READING）。體重精度 0.1 kg，以 real 儲存。
@DataClassName('WeightReadingRow')
@TableIndex(name: 'idx_weight_profile_measured', columns: {#profileId, #measuredAt})
class WeightReadings extends Table {
  TextColumn get id => text()();
  TextColumn get profileId =>
      text().references(Profiles, #id, onDelete: KeyAction.cascade)();

  DateTimeColumn get measuredAt => dateTime()();
  RealColumn get weightKg => real()();
  RealColumn get bodyFatPct => real().nullable()();
  BoolColumn get isFasting => boolean().nullable()();
  TextColumn get note => text().nullable()();

  TextColumn get source => text().withDefault(const Constant('manual'))();
  TextColumn get enteredByAccountId => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
