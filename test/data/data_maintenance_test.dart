import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/data/local/app_database.dart';
import 'package:vital_kin/data/maintenance/data_maintenance.dart';
import 'package:vital_kin/data/repositories/drift_bp_reading_repository.dart';
import 'package:vital_kin/data/repositories/drift_profile_repository.dart';
import 'package:vital_kin/data/repositories/drift_reminder_repository.dart';
import 'package:vital_kin/data/repositories/drift_weight_reading_repository.dart';
import 'package:vital_kin/domain/entities/bp_reading.dart';
import 'package:vital_kin/domain/entities/profile.dart';
import 'package:vital_kin/domain/entities/weight_reading.dart';

void main() {
  test('刪除全部資料會清空個人資料、血壓、體重與提醒', () async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);

    await DriftProfileRepository(db).save(
      const Profile(id: 'p', name: '王大明'),
    );
    await DriftBpReadingRepository(db).save(
      BpReading(
        id: 'b',
        profileId: 'p',
        measuredAt: DateTime.utc(2026, 12, 3),
        systolic: 130,
        diastolic: 80,
      ),
    );
    await DriftWeightReadingRepository(db).save(
      WeightReading(
        id: 'w',
        profileId: 'p',
        measuredAt: DateTime.utc(2026, 12, 3),
        weightKg: 68,
      ),
    );
    await DriftReminderRepository(db).ensureDefaults('p');

    await DataMaintenance(db).deleteAll();

    expect(await db.select(db.profiles).get(), isEmpty);
    expect(await db.select(db.bpReadings).get(), isEmpty);
    expect(await db.select(db.weightReadings).get(), isEmpty);
    expect(await db.select(db.reminders).get(), isEmpty);
  });
}
