import 'package:drift/drift.dart';

import 'profiles.dart';

/// 血壓量測（§5.1 BP_READING）。
@DataClassName('BpReadingRow')
@TableIndex(name: 'idx_bp_profile_measured', columns: {#profileId, #measuredAt})
class BpReadings extends Table {
  TextColumn get id => text()();
  TextColumn get profileId =>
      text().references(Profiles, #id, onDelete: KeyAction.cascade)();

  DateTimeColumn get measuredAt => dateTime()();
  /// 本地時間另存一份，避免「晨間／夜間」判斷受時區換算誤差影響（§5.2）。
  DateTimeColumn get measuredAtLocal => dateTime().nullable()();

  IntColumn get systolic => integer()();
  IntColumn get diastolic => integer()();
  IntColumn get pulse => integer().nullable()();

  TextColumn get arm => text().nullable()();
  TextColumn get posture => text().nullable()();
  BoolColumn get medicationTaken => boolean().nullable()();
  TextColumn get note => text().nullable()();

  /// manual / ocr / import / device（§5.2）。
  TextColumn get source => text().withDefault(const Constant('manual'))();
  BoolColumn get isOutlier => boolean().withDefault(const Constant(false))();
  BoolColumn get isBackfilled => boolean().withDefault(const Constant(false))();

  TextColumn get enteredByAccountId => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
