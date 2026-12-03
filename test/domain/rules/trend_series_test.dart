import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/domain/entities/bp_reading.dart';
import 'package:vital_kin/domain/entities/weight_reading.dart';
import 'package:vital_kin/domain/rules/trend_series.dart';

/// F-05 趨勢圖的資料整形：時間窗、排序、7 日移動平均。
void main() {
  final today = DateTime(2026, 12, 3, 20);

  BpReading bp(String id, DateTime local, int systolic, int diastolic) {
    return BpReading(
      id: id,
      profileId: 'p1',
      measuredAt: local.toUtc(),
      systolic: systolic,
      diastolic: diastolic,
    );
  }

  WeightReading weight(String id, DateTime local, double kg) {
    return WeightReading(
      id: id,
      profileId: 'p1',
      measuredAt: local.toUtc(),
      weightKg: kg,
    );
  }

  group('bpTrendPoints', () {
    test('只保留窗內資料，依時間排序並換算成距窗起點的天數', () {
      final points = bpTrendPoints(
        [
          bp('late', DateTime(2026, 12, 3, 8), 130, 85),
          bp('start', DateTime(2026, 11, 27), 120, 78),
          bp('outside', DateTime(2026, 11, 26, 23, 59), 140, 90),
        ],
        window: TrendWindow.days7,
        today: today,
      );

      expect(points.map((p) => p.reading.id), ['start', 'late']);
      expect(points.first.day, 0);
      expect(points.last.day, closeTo(6 + 8 / 24, 1e-9));
    });

    test('窗起點當下算在窗內，前一刻不算', () {
      final points = bpTrendPoints(
        [
          bp('edge', DateTime(2026, 11, 4), 125, 80),
          bp('before', DateTime(2026, 11, 3, 23, 59), 125, 80),
        ],
        window: TrendWindow.days30,
        today: today,
      );

      expect(points.map((p) => p.reading.id), ['edge']);
      expect(points.single.day, 0);
    });

    test('空資料回傳空集合', () {
      expect(
        bpTrendPoints(const [], window: TrendWindow.days7, today: today),
        isEmpty,
      );
    });
  });

  group('weightTrendPoints', () {
    test('依時間排序，移動平均取當筆往前 7 個日曆日', () {
      final points = weightTrendPoints(
        [
          weight('d3', DateTime(2026, 12, 3, 8), 74),
          weight('d1', DateTime(2026, 11, 27, 8), 70),
          weight('d2', DateTime(2026, 11, 28, 8), 71),
          weight('d0', DateTime(2026, 12, 1, 8), 72),
        ],
        window: TrendWindow.days90,
        today: today,
      );

      expect(points.map((p) => p.reading.id), ['d1', 'd2', 'd0', 'd3']);
      expect(points[0].movingAverageKg, 70);
      expect(points[1].movingAverageKg, closeTo(70.5, 1e-9));
      expect(points[2].movingAverageKg, closeTo(71, 1e-9));
      // 12/3 往前 7 日含 11/27，四筆全在窗內。
      expect(points[3].movingAverageKg, closeTo(71.75, 1e-9));
    });

    test('超過 7 日的舊資料不計入移動平均', () {
      final points = weightTrendPoints(
        [
          weight('old', DateTime(2026, 11, 26, 8), 60),
          weight('now', DateTime(2026, 12, 3, 8), 74),
        ],
        window: TrendWindow.days90,
        today: today,
      );

      expect(points.first.movingAverageKg, 60);
      expect(points.last.movingAverageKg, 74);
    });
  });
}
