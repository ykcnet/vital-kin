import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';
import 'package:vital_kin/data/local/app_database.dart';
import 'package:vital_kin/data/repositories/drift_weight_reading_repository.dart';
import 'package:vital_kin/domain/entities/weight_reading.dart';

void main() {
  late AppDatabase db;
  late DriftWeightReadingRepository repo;
  const profileId = 'p1';

  setUp(() async {
    db = AppDatabase.withExecutor(NativeDatabase.memory());
    repo = DriftWeightReadingRepository(db);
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

  WeightReading reading(DateTime at, double kg) => WeightReading(
        id: const Uuid().v4(),
        profileId: profileId,
        measuredAt: at,
        weightKg: kg,
      );

  test('保留 0.1 kg 精度並依時間排序', () async {
    await repo.save(reading(DateTime.utc(2026, 12, 1), 68.4));
    await repo.save(reading(DateTime.utc(2026, 12, 2), 68.1));

    final list = await repo.listForProfile(profileId);
    expect(list.first.weightKg, 68.1);
    expect(list.last.weightKg, 68.4);
  });

  test('latestForProfile 與軟刪除', () async {
    final latest = reading(DateTime.utc(2026, 12, 3), 67.9);
    await repo.save(reading(DateTime.utc(2026, 12, 1), 68.4));
    await repo.save(latest);

    expect((await repo.latestForProfile(profileId))?.weightKg, 67.9);

    await repo.delete(latest.id);
    expect((await repo.latestForProfile(profileId))?.weightKg, 68.4);
  });
}
