import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/data/local/app_database.dart';
import 'package:vital_kin/data/repositories/drift_bp_reading_repository.dart';
import 'package:vital_kin/data/repositories/drift_profile_repository.dart';
import 'package:vital_kin/domain/entities/bp_reading.dart';
import 'package:vital_kin/domain/entities/profile.dart';

/// 單人模型上線時，舊版「單機多成員」資料必須清乾淨。
void main() {
  late AppDatabase db;
  late DriftProfileRepository profiles;
  late DriftBpReadingRepository bp;

  setUp(() {
    db = AppDatabase.withExecutor(NativeDatabase.memory());
    profiles = DriftProfileRepository(db);
    bp = DriftBpReadingRepository(db);
  });

  tearDown(() => db.close());

  test('偵測到多位成員時清除成員與所有健康紀錄', () async {
    await profiles.save(const Profile(id: 'a', name: '王大明'));
    await profiles.save(const Profile(id: 'b', name: '阿嬤'));
    await bp.save(
      BpReading(
        id: 'r1',
        profileId: 'a',
        measuredAt: DateTime.utc(2026, 12, 3, 8),
        systolic: 128,
        diastolic: 82,
      ),
    );

    expect(await db.enforceSingleProfile(), isTrue);

    expect(await profiles.get(), isNull);
    expect(await db.select(db.profiles).get(), isEmpty);
    expect(await db.select(db.bpReadings).get(), isEmpty);
  });

  test('只有一位有效成員時保留資料', () async {
    await profiles.save(const Profile(id: 'a', name: '王大明'));

    expect(await db.enforceSingleProfile(), isFalse);

    expect((await profiles.get())?.name, '王大明');
  });

  test('只剩軟刪除成員時也清除，避免孤兒資料', () async {
    await profiles.save(const Profile(id: 'a', name: '王大明'));
    await (db.update(db.profiles)..where((t) => t.id.equals('a'))).write(
      ProfilesCompanion(deletedAt: Value(DateTime.now().toUtc())),
    );

    expect(await db.enforceSingleProfile(), isTrue);
    expect(await db.select(db.profiles).get(), isEmpty);
  });
}
