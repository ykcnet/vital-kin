import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/band_daily.dart';
import 'tables/bp_readings.dart';
import 'tables/medications.dart';
import 'tables/profiles.dart';
import 'tables/reminders.dart';
import 'tables/reports.dart';
import 'tables/sync_outbox.dart';
import 'tables/sync_state.dart';
import 'tables/weight_readings.dart';

part 'app_database.g.dart';

/// 本機資料庫（真相來源）。Phase 0 先建立完整 schema，避免日後補欄位。
///
/// 帳號隔離（§5.2 第 8 點）在 Phase 3 改為每個 account 一個 DB 檔；
/// 目前用單一開發檔名。
@DriftDatabase(
  tables: <Type>[
    Profiles,
    BpReadings,
    WeightReadings,
    BandDailies,
    Medications,
    Reminders,
    Reports,
    SyncOutbox,
    SyncState,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase({File? file, String? encryptionKey})
      : super(
          driftDatabase(
            name: 'vital_kin_dev',
            native: DriftNativeOptions(
              databasePath: file == null ? null : () async => file.path,
              setup: encryptionKey == null
                  ? null
                  : (db) {
                      assert(db.select('PRAGMA cipher;').isNotEmpty);
                      db.execute(
                        "PRAGMA key = '${_escapeKey(encryptionKey)}';",
                      );
                    },
            ),
          ),
        );

  /// 測試用：注入記憶體資料庫。
  AppDatabase.withExecutor(super.executor);

  static String _escapeKey(String key) => key.replaceAll("'", "''");

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          // v2 起改為單人模型：v1 的資料（即使只有一位成員）一律清除。
          if (from < 2) await _clearAllData();
          // v3 起只存出生年，舊的完整生日換算後清空。
          if (from < 3) {
            await customStatement(
              'ALTER TABLE profiles ADD COLUMN birth_year INTEGER',
            );
            await customStatement(
              "UPDATE profiles SET birth_year = CAST(strftime('%Y', birth_date, 'unixepoch') AS INTEGER) WHERE birth_date IS NOT NULL",
            );
            await customStatement('UPDATE profiles SET birth_date = NULL');
          }
          // v4 起加入同步 Outbox。
          if (from < 4) await m.createTable(syncOutbox);
          // v5 起加入同步游標。
          if (from < 5) await m.createTable(syncState);
          // v6 起加入安靜時段。
          if (from < 6) {
            await m.addColumn(profiles, profiles.quietStart);
            await m.addColumn(profiles, profiles.quietEnd);
          }
          // v7 起可選血壓標準。
          if (from < 7) await m.addColumn(profiles, profiles.bpStandard);
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await enforceSingleProfile();
        },
      );

  static const List<String> _childTables = <String>[
    'bp_readings',
    'weight_readings',
    'band_dailies',
    'medications',
    'reminders',
    'reports',
    'sync_outbox',
    'sync_state',
  ];

  Future<void> _clearAllData() async {
    for (final table in _childTables) {
      await customStatement('DELETE FROM $table');
    }
    await customStatement('DELETE FROM profiles');
  }

  /// 防禦性檢查：v2 起正常只會有一位使用者；若仍偵測到不是
  /// 「剛好一位有效使用者」，就清除整個本機資料庫，避免多人健康資料
  /// 留在同一台裝置；回傳是否執行了清除。
  Future<bool> enforceSingleProfile() async {
    final total = (await customSelect('SELECT COUNT(*) AS c FROM profiles')
            .getSingle())
        .read<int>('c');
    if (total == 0) return false;

    final active = (await customSelect(
      'SELECT COUNT(*) AS c FROM profiles WHERE deleted_at IS NULL',
    ).getSingle())
        .read<int>('c');
    if (total == 1 && active == 1) return false;

    await _clearAllData();
    return true;
  }
}
