import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/data/export/csv_service.dart';
import 'package:vital_kin/data/local/app_database.dart';
import 'package:vital_kin/data/repositories/drift_bp_reading_repository.dart';
import 'package:vital_kin/data/repositories/drift_profile_repository.dart';
import 'package:vital_kin/data/repositories/drift_weight_reading_repository.dart';
import 'package:vital_kin/domain/entities/bp_reading.dart';
import 'package:vital_kin/domain/entities/profile.dart';
import 'package:vital_kin/domain/entities/weight_reading.dart';

void main() {
  test('CSV 含 BOM、血壓與體重列，並跳脫逗號', () async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final profiles = DriftProfileRepository(db);
    final bp = DriftBpReadingRepository(db);
    final weights = DriftWeightReadingRepository(db);

    await profiles.save(const Profile(id: 'p', name: '王大明'));
    await bp.save(
      BpReading(
        id: 'b1',
        profileId: 'p',
        measuredAt: DateTime.utc(2026, 12, 3, 0),
        systolic: 132,
        diastolic: 84,
        pulse: 72,
        note: '早餐後,有服藥',
      ),
    );
    await weights.save(
      WeightReading(
        id: 'w1',
        profileId: 'p',
        measuredAt: DateTime.utc(2026, 12, 3, 1),
        weightKg: 68.4,
        bodyFatPct: 22.1,
      ),
    );

    final directory = await Directory.systemTemp.createTemp('vk_csv');
    addTearDown(() => directory.delete(recursive: true));
    final file = await CsvService(profiles, bp, weights).export(
      directory: directory,
    );
    final bytes = await file.readAsBytes();

    expect(bytes.sublist(0, 3), <int>[0xEF, 0xBB, 0xBF]);
    final text = utf8.decode(bytes.sublist(3));
    expect(text, contains('類型,日期時間,收縮壓,舒張壓,脈搏,體重kg,體脂%,備註'));
    expect(text, contains('血壓,'));
    expect(text, contains('132,84,72'));
    expect(text, contains('"早餐後,有服藥"'));
    expect(text, contains('體重,'));
    expect(text, contains('68.4,22.1'));
  });
}
