import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/domain/rules/statistics.dart';

void main() {
  group('average', () {
    test('空集合回傳 null', () => expect(average(const <num>[]), isNull));

    test('一般平均', () {
      expect(average(const <num>[120, 130, 140]), closeTo(130, 0.001));
    });
  });

  group('standardDeviation', () {
    test('少於 2 筆回傳 null', () {
      expect(standardDeviation(const <num>[120]), isNull);
    });

    test('母體標準差', () {
      // 平均 130，離差 -10/0/10 → 變異數 200/3 → SD ≈ 8.165
      expect(
        standardDeviation(const <num>[120, 130, 140]),
        closeTo(8.165, 0.001),
      );
    });

    test('全部相同時為 0', () {
      expect(standardDeviation(const <num>[120, 120, 120]), 0);
    });
  });

  group('coefficientOfVariation', () {
    test('CV = SD / 平均 × 100', () {
      expect(
        coefficientOfVariation(const <num>[120, 130, 140]),
        closeTo(6.28, 0.01),
      );
    });

    test('平均為 0 回傳 null', () {
      expect(coefficientOfVariation(const <num>[0, 0]), isNull);
    });
  });

  group('changeRate', () {
    test('上升與下降', () {
      expect(changeRate(current: 110, previous: 100), closeTo(10, 0.001));
      expect(changeRate(current: 90, previous: 100), closeTo(-10, 0.001));
    });

    test('前期為 0 或缺少資料回傳 null', () {
      expect(changeRate(current: 110, previous: 0), isNull);
      expect(changeRate(current: 110), isNull);
      expect(changeRate(previous: 110), isNull);
    });
  });

  group('achievementRate', () {
    test('空集合回傳 null', () {
      expect(
        achievementRate(
          readings: const <({int systolic, int diastolic})>[],
          targetSbp: 130,
          targetDbp: 80,
        ),
        isNull,
      );
    });

    test('嚴格小於目標才算達標', () {
      final rate = achievementRate(
        readings: const <({int systolic, int diastolic})>[
          (systolic: 120, diastolic: 78),
          (systolic: 130, diastolic: 79),
          (systolic: 120, diastolic: 80),
          (systolic: 125, diastolic: 75),
        ],
        targetSbp: 130,
        targetDbp: 80,
      );
      expect(rate, closeTo(50, 0.001));
    });
  });

  group('withinLastDays', () {
    test('含當日往回 7 天，超出範圍排除', () {
      final today = DateTime(2026, 12, 3, 12);
      final items = <DateTime>[
        DateTime(2026, 11, 26, 23, 59), // 第 8 天前，排除
        DateTime(2026, 11, 27, 0, 1), // 第 7 天，保留
        DateTime(2026, 12, 3, 0, 0), // 今天
        DateTime(2026, 12, 3, 23, 58), // 今天稍晚
        DateTime(2026, 12, 4, 0, 1), // 未來，排除
      ];

      final result = withinLastDays(items, (d) => d, today: today).toList();

      expect(result, hasLength(3));
      expect(result.first, DateTime(2026, 11, 27, 0, 1));
      expect(result.last, DateTime(2026, 12, 3, 23, 58));
    });
  });
}
