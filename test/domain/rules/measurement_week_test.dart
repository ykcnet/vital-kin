import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/domain/entities/bp_reading.dart';
import 'package:vital_kin/domain/rules/measurement_week.dart';

void main() {
  final today = DateTime(2026, 12, 3, 20);

  BpReading bp(String id, DateTime local) => BpReading(
        id: id,
        profileId: 'p',
        measuredAt: local.toUtc(),
        systolic: 130,
        diastolic: 80,
      );

  test('每天早晚各 2 次才算完成', () {
    final readings = <BpReading>[];
    for (var offset = 0; offset < 3; offset++) {
      final day = DateTime(2026, 12, 3).subtract(Duration(days: offset));
      for (var i = 0; i < 2; i++) {
        readings.add(bp('m$offset$i', DateTime(day.year, day.month, day.day, 7, i * 2)));
        readings.add(bp('e$offset$i', DateTime(day.year, day.month, day.day, 21, i * 2)));
      }
    }

    final progress = sevenDayMeasurementProgress(readings, today: today);
    expect(progress.completedDays, 3);
    expect(progress.totalDays, 7);
    expect(progress.dayCompleted.length, 7);
  });

  test('同一天只有早晚各 1 次不算完成', () {
    final readings = <BpReading>[
      bp('m', DateTime(2026, 12, 3, 7)),
      bp('e', DateTime(2026, 12, 3, 21)),
    ];
    final progress = sevenDayMeasurementProgress(readings, today: today);
    expect(progress.completedDays, 0);
  });
}
