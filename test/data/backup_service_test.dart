import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/data/backup/backup_service.dart';
import 'package:vital_kin/data/local/app_database.dart';
import 'package:vital_kin/data/repositories/drift_bp_reading_repository.dart';
import 'package:vital_kin/data/repositories/drift_profile_repository.dart';
import 'package:vital_kin/data/repositories/drift_reminder_repository.dart';
import 'package:vital_kin/data/repositories/drift_weight_reading_repository.dart';
import 'package:vital_kin/domain/entities/bp_reading.dart';
import 'package:vital_kin/domain/entities/profile.dart';
import 'package:vital_kin/domain/entities/reminder.dart';
import 'package:vital_kin/domain/entities/weight_reading.dart';

void main() {
  BackupService serviceFor(AppDatabase db) => BackupService(
        db,
        DriftProfileRepository(db),
        DriftBpReadingRepository(db),
        DriftWeightReadingRepository(db),
        DriftReminderRepository(db),
      );

  Future<AppDatabase> seedDatabase() async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    final profiles = DriftProfileRepository(db);
    final bp = DriftBpReadingRepository(db);
    final weights = DriftWeightReadingRepository(db);
    final reminders = DriftReminderRepository(db);

    await profiles.save(
      const Profile(id: 'p', name: '我', birthYear: 1956),
    );
    await bp.save(
      BpReading(
        id: 'b1',
        profileId: 'p',
        measuredAt: DateTime.utc(2026, 12, 1, 8),
        systolic: 132,
        diastolic: 84,
      ),
    );
    await weights.save(
      WeightReading(
        id: 'w1',
        profileId: 'p',
        measuredAt: DateTime.utc(2026, 12, 1, 9),
        weightKg: 68.4,
      ),
    );
    await reminders.ensureDefaults('p');
    await reminders.setEnabled('p', ReminderType.bpEvening, false);
    return db;
  }

  test('匯出後可在另一台資料庫還原', () async {
    final source = await seedDatabase();
    addTearDown(source.close);
    final directory = await Directory.systemTemp.createTemp('vkbak');
    addTearDown(() => directory.delete(recursive: true));

    final file = await serviceFor(source).export(
      password: 'password123',
      directory: directory,
    );
    expect(await file.length(), greaterThan(0));

    final target = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(target.close);
    // 先放一筆舊資料，確認還原會覆蓋。
    await DriftProfileRepository(target).save(
      const Profile(id: 'old', name: '舊資料'),
    );

    await serviceFor(target).restore(
      bytes: await file.readAsBytes(),
      password: 'password123',
    );

    final profile = await DriftProfileRepository(target).get();
    expect(profile?.id, 'p');
    expect(profile?.birthYear, 1956);

    final bp = await DriftBpReadingRepository(target).listForProfile('p');
    expect(bp, hasLength(1));
    expect(bp.single.systolic, 132);

    final weights =
        await DriftWeightReadingRepository(target).listForProfile('p');
    expect(weights, hasLength(1));

    final reminders =
        await DriftReminderRepository(target).listForProfile('p');
    expect(
      reminders.firstWhere((r) => r.type == ReminderType.bpEvening).enabled,
      isFalse,
    );
    expect(await DriftProfileRepository(target).get(), isNotNull);
    expect(
      (await target.select(target.profiles).get()).map((r) => r.id),
      isNot(contains('old')),
    );
  });

  test('密碼錯誤不會動到現有資料', () async {
    final source = await seedDatabase();
    addTearDown(source.close);
    final directory = await Directory.systemTemp.createTemp('vkbak');
    addTearDown(() => directory.delete(recursive: true));
    final file = await serviceFor(source).export(
      password: 'password123',
      directory: directory,
    );

    final target = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(target.close);
    await DriftProfileRepository(target).save(
      const Profile(id: 'keep', name: '保留'),
    );

    await expectLater(
      serviceFor(target).restore(
        bytes: await file.readAsBytes(),
        password: 'wrong-password',
      ),
      throwsA(isA<FormatException>()),
    );
    expect((await DriftProfileRepository(target).get())?.id, 'keep');
  });
}
