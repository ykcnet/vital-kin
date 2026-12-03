import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/data/local/app_database.dart';
import 'package:vital_kin/data/report/report_service.dart';
import 'package:vital_kin/data/repositories/drift_bp_reading_repository.dart';
import 'package:vital_kin/data/repositories/drift_profile_repository.dart';
import 'package:vital_kin/data/repositories/drift_weight_reading_repository.dart';
import 'package:vital_kin/domain/entities/bp_reading.dart';
import 'package:vital_kin/domain/entities/profile.dart';
import 'package:vital_kin/domain/entities/weight_reading.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('產生含中文與趨勢圖的 PDF', () async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final profiles = DriftProfileRepository(db);
    final bp = DriftBpReadingRepository(db);
    final weights = DriftWeightReadingRepository(db);

    await profiles.save(
      const Profile(
        id: 'p',
        name: '王大明',
        birthYear: 1956,
        heightCm: 172,
      ),
    );
    for (var day = 0; day < 5; day++) {
      await bp.save(
        BpReading(
          id: 'b$day',
          profileId: 'p',
          measuredAt: DateTime.now()
              .subtract(Duration(days: day))
              .toUtc(),
          systolic: 130 + day,
          diastolic: 82 + day,
        ),
      );
      await weights.save(
        WeightReading(
          id: 'w$day',
          profileId: 'p',
          measuredAt: DateTime.now()
              .subtract(Duration(days: day))
              .toUtc(),
          weightKg: 68 + day * 0.5,
        ),
      );
    }

    final directory = await Directory.systemTemp.createTemp('vk_report');
    addTearDown(() => directory.delete(recursive: true));

    final file = await ReportService(profiles, bp, weights).generate(
      directory: directory,
    );
    final bytes = await file.readAsBytes();

    expect(utf8.decode(bytes.sublist(0, 4)), '%PDF');
    expect(bytes.length, greaterThan(10000));
  });
}
