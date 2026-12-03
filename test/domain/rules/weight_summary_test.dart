import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/domain/entities/weight_reading.dart';
import 'package:vital_kin/domain/rules/weight_summary.dart';

void main() {
  WeightReading weight(double kg) => WeightReading(
        id: '$kg',
        profileId: 'p',
        measuredAt: DateTime.utc(2026, 12, 3),
        weightKg: kg,
      );

  test('平均、最高、最低與筆數', () {
    final summary = summarizeWeight([
      weight(68.4),
      weight(70.0),
      weight(67.2),
    ]);

    expect(summary, isNotNull);
    expect(summary!.count, 3);
    expect(summary.averageKg, closeTo(68.533, 0.001));
    expect(summary.highestKg, 70.0);
    expect(summary.lowestKg, 67.2);
  });

  test('空集合回傳 null', () {
    expect(summarizeWeight(const []), isNull);
  });
}
