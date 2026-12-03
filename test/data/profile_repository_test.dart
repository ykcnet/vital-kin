import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';
import 'package:vital_kin/data/local/app_database.dart';
import 'package:vital_kin/data/repositories/drift_profile_repository.dart';
import 'package:vital_kin/domain/entities/profile.dart';

void main() {
  late AppDatabase db;
  late DriftProfileRepository repo;

  setUp(() {
    db = AppDatabase.withExecutor(NativeDatabase.memory());
    repo = DriftProfileRepository(db);
  });

  tearDown(() => db.close());

  test('儲存後可讀取，欄位完整保留', () async {
    final profile = Profile(
      id: const Uuid().v4(),
      name: '王大明',
      birthYear: 1956,
      sex: Sex.male,
      heightCm: 172,
      targetSbp: 135,
      targetDbp: 82,
      elderMode: true,
    );

    await repo.save(profile);
    final saved = await repo.get();

    expect(saved, isNotNull);
    expect(saved!.name, '王大明');
    expect(saved.sex, Sex.male);
    expect(saved.heightCm, 172);
    expect(saved.targetSbp, 135);
    expect(saved.elderMode, isTrue);
    expect(saved.birthYear, 1956);
  });

  test('重複儲存同一 id 不會產生第二筆', () async {
    final id = const Uuid().v4();
    await repo.save(Profile(id: id, name: '阿嬤'));
    await repo.save(Profile(id: id, name: '阿嬤', heightCm: 155, targetSbp: 140));

    final rows = await db.select(db.profiles).get();
    expect(rows, hasLength(1));
    expect(rows.single.heightCm, 155);
    expect(rows.single.targetSbp, 140);
  });

  test('更新時保留 createdAt 與其他未提供欄位', () async {
    final id = const Uuid().v4();
    await repo.save(Profile(id: id, name: '阿嬤'));
    final before = await db.select(db.profiles).getSingle();

    await repo.save(Profile(id: id, name: '阿嬤', heightCm: 155));
    final after = await db.select(db.profiles).getSingle();

    expect(after.createdAt, before.createdAt);
    expect(
      after.updatedAt.isAfter(before.updatedAt) ||
          after.updatedAt == before.updatedAt,
      isTrue,
    );
    expect(after.heightCm, 155);
    expect(after.deletedAt, isNull);
  });
}
