import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/domain/entities/bp_reading.dart';
import 'package:vital_kin/domain/entities/weight_reading.dart';
import 'package:vital_kin/domain/rules/insights.dart';

void main() {
  final today = DateTime(2026, 12, 3, 20);

  BpReading bp(int day, int systolic) => BpReading(
        id: 'b$day',
        profileId: 'p',
        measuredAt: DateTime(2026, 12, 3)
            .subtract(Duration(days: day))
            .add(const Duration(hours: 8))
            .toUtc(),
        systolic: systolic,
        diastolic: 80,
      );

  WeightReading weight(int day, double kg) => WeightReading(
        id: 'w$day',
        profileId: 'p',
        measuredAt: DateTime(2026, 12, 3)
            .subtract(Duration(days: day))
            .add(const Duration(hours: 9))
            .toUtc(),
        weightKg: kg,
      );

  test('體重下降與收縮壓下降呈正相關', () {
    final bpReadings = <BpReading>[];
    final weightReadings = <WeightReading>[];
    for (var day = 0; day < 14; day++) {
      weightReadings.add(weight(day, 70 - day * 0.5));
      bpReadings.add(bp(day, 130 - day * 2));
    }

    final insight = analyzeWeightBp(
      bpReadings: bpReadings,
      weightReadings: weightReadings,
      today: today,
    );

    expect(insight, isNotNull);
    expect(insight!.sampleDays, 14);
    expect(insight.slopeMmHgPerKg, closeTo(4, 0.001));
    expect(insight.correlation, closeTo(1, 0.001));
  });

  test('少於 14 天不顯示', () {
    final bpReadings = <BpReading>[];
    final weightReadings = <WeightReading>[];
    for (var day = 0; day < 13; day++) {
      weightReadings.add(weight(day, 70 - day * 0.5));
      bpReadings.add(bp(day, 130 - day * 2));
    }

    expect(
      analyzeWeightBp(
        bpReadings: bpReadings,
        weightReadings: weightReadings,
        today: today,
      ),
      isNull,
    );
  });

  test('體重沒有變化時回傳 null', () {
    final bpReadings = <BpReading>[];
    final weightReadings = <WeightReading>[];
    for (var day = 0; day < 14; day++) {
      weightReadings.add(weight(day, 70));
      bpReadings.add(bp(day, 130 - day * 2));
    }

    expect(
      analyzeWeightBp(
        bpReadings: bpReadings,
        weightReadings: weightReadings,
        today: today,
      ),
      isNull,
    );
  });
}
