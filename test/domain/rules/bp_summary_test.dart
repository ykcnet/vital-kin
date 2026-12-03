import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/domain/entities/bp_reading.dart';
import 'package:vital_kin/domain/rules/bp_summary.dart';

void main() {
  BpReading bp(int systolic, int diastolic) => BpReading(
        id: '$systolic-$diastolic',
        profileId: 'p',
        measuredAt: DateTime.utc(2026, 12, 3),
        systolic: systolic,
        diastolic: diastolic,
      );

  test('平均、最高、最低與達標率', () {
    final summary = summarizeBp(
      [bp(120, 78), bp(140, 90), bp(128, 82)],
      targetSbp: 130,
      targetDbp: 80,
    );

    expect(summary, isNotNull);
    expect(summary!.count, 3);
    expect(summary.averageSystolic, closeTo(129.33, 0.01));
    expect(summary.averageDiastolic, closeTo(83.33, 0.01));
    expect(summary.highestSystolic, 140);
    expect(summary.highestDiastolic, 90);
    expect(summary.lowestSystolic, 120);
    expect(summary.lowestDiastolic, 78);
    expect(summary.achievementRatePct, closeTo(33.33, 0.01));
  });

  test('空集合回傳 null', () {
    expect(summarizeBp(const [], targetSbp: 130, targetDbp: 80), isNull);
  });

  test('全部達標時為 100%', () {
    final summary = summarizeBp(
      [bp(120, 78), bp(125, 79)],
      targetSbp: 130,
      targetDbp: 80,
    );
    expect(summary!.achievementRatePct, 100);
  });
}
