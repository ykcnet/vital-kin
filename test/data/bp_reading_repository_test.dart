import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';
import 'package:vital_kin/data/local/app_database.dart';
import 'package:vital_kin/data/repositories/drift_bp_reading_repository.dart';
import 'package:vital_kin/domain/entities/bp_reading.dart';

void main() {
  late AppDatabase db;
  late DriftBpReadingRepository repo;
  const profileId = 'p1';

  setUp(() async {
    db = AppDatabase.withExecutor(NativeDatabase.memory());
    repo = DriftBpReadingRepository(db);
    await db.into(db.profiles).insert(
          ProfilesCompanion.insert(
            id: profileId,
            name: '測試',
            createdAt: DateTime.utc(2026),
            updatedAt: DateTime.utc(2026),
          ),
        );
  });

  tearDown(() => db.close());

  BpReading reading(DateTime at, {int sbp = 128, int dbp = 82}) => BpReading(
        id: const Uuid().v4(),
        profileId: profileId,
        measuredAt: at,
        systolic: sbp,
        diastolic: dbp,
      );

  test('依量測時間新到舊，且套用 from/to 與 limit', () async {
    await repo.save(reading(DateTime.utc(2026, 12, 1, 8)));
    await repo.save(reading(DateTime.utc(2026, 12, 3, 8)));
    await repo.save(reading(DateTime.utc(2026, 12, 2, 8)));

    final all = await repo.listForProfile(profileId);
    expect(all.map((r) => r.measuredAt.day), <int>[3, 2, 1]);

    final range = await repo.listForProfile(
      profileId,
      from: DateTime.utc(2026, 12, 2),
      to: DateTime.utc(2026, 12, 3, 23),
    );
    expect(range, hasLength(2));

    final limited = await repo.listForProfile(profileId, limit: 2);
    expect(limited, hasLength(2));
    expect(limited.first.measuredAt.day, 3);
  });

  test('latestForProfile 取最新一筆', () async {
    await repo.save(reading(DateTime.utc(2026, 12, 1, 8), sbp: 120));
    await repo.save(reading(DateTime.utc(2026, 12, 3, 8), sbp: 135));

    final latest = await repo.latestForProfile(profileId);
    expect(latest?.systolic, 135);
  });

  test('hasReadingWithin 以 60 秒為預設窗', () async {
    final base = DateTime.utc(2026, 12, 3, 8);
    await repo.save(reading(base));

    expect(await repo.hasReadingWithin(profileId, base.add(const Duration(seconds: 30))), isTrue);
    expect(await repo.hasReadingWithin(profileId, base.add(const Duration(seconds: 61))), isFalse);
  });

  test('軟刪除後不再列出，但資料仍在', () async {
    final r = reading(DateTime.utc(2026, 12, 3, 8));
    await repo.save(r);
    await repo.delete(r.id);

    expect(await repo.listForProfile(profileId), isEmpty);
    final raw = await db.select(db.bpReadings).getSingle();
    expect(raw.deletedAt, isNotNull);
  });

  test('更新保留 createdAt 並可改數值', () async {
    final r = reading(DateTime.utc(2026, 12, 3, 8), sbp: 128);
    await repo.save(r);
    final before = await db.select(db.bpReadings).getSingle();

    await repo.save(r.copyWith(systolic: 132));
    final after = await db.select(db.bpReadings).getSingle();

    expect(after.systolic, 132);
    expect(after.createdAt, before.createdAt);
    expect(await repo.listForProfile(profileId), hasLength(1));
  });
}
