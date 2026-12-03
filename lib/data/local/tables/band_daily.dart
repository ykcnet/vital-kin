import 'package:drift/drift.dart';

import 'profiles.dart';

/// 手環日彙總（§5.1 BAND_DAILY）。同一成員同一天只能有一列，
/// 因此 `(profile_id, day)` 設為 unique，同步時可直接 upsert。
/// 資料來源未定案（F-03 為 P2），表先建好避免日後遷移。
@DataClassName('BandDailyRow')
@TableIndex(
  name: 'uq_band_profile_day',
  columns: {#profileId, #day},
  unique: true,
)
class BandDailies extends Table {
  TextColumn get id => text()();
  TextColumn get profileId =>
      text().references(Profiles, #id, onDelete: KeyAction.cascade)();

  DateTimeColumn get day => dateTime()();

  IntColumn get steps => integer().nullable()();
  IntColumn get restingHr => integer().nullable()();
  IntColumn get sleepTotalMin => integer().nullable()();
  IntColumn get deepMin => integer().nullable()();
  IntColumn get remMin => integer().nullable()();
  IntColumn get lightMin => integer().nullable()();
  IntColumn get awakeMin => integer().nullable()();

  RealColumn get spo2Avg => real().nullable()();
  TextColumn get source => text()();
  DateTimeColumn get syncedAt => dateTime()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
