/// F-07 洞察：體重與收縮壓的觀察式關聯（純 Dart）。
library;

import 'dart:math' as math;

import '../entities/bp_reading.dart';
import '../entities/weight_reading.dart';
import 'statistics.dart';

class WeightBpInsight {
  const WeightBpInsight({
    required this.slopeMmHgPerKg,
    required this.correlation,
    required this.sampleDays,
  });

  /// 體重每變化 1 kg，收縮壓平均變化多少 mmHg。
  final double slopeMmHgPerKg;
  final double correlation;
  final int sampleDays;
}

/// 取近 [windowDays] 天內「同一天同時有體重與血壓」的每日平均做線性迴歸。
/// 樣本天數 < [minDays] 或體重沒有變化時回傳 null。
WeightBpInsight? analyzeWeightBp({
  required Iterable<BpReading> bpReadings,
  required Iterable<WeightReading> weightReadings,
  required DateTime today,
  int windowDays = 30,
  int minDays = 14,
}) {
  final bpByDay = _dailyAverages(
    withinLastDays(
      bpReadings,
      (r) => r.measuredAt,
      today: today,
      days: windowDays,
    ),
    (r) => r.measuredAt,
    (r) => r.systolic.toDouble(),
  );
  final weightByDay = _dailyAverages(
    withinLastDays(
      weightReadings,
      (r) => r.measuredAt,
      today: today,
      days: windowDays,
    ),
    (r) => r.measuredAt,
    (r) => r.weightKg,
  );

  final days = <DateTime>[
    for (final day in bpByDay.keys)
      if (weightByDay.containsKey(day)) day,
  ];
  if (days.length < minDays) return null;

  final xs = <double>[for (final day in days) weightByDay[day]!];
  final ys = <double>[for (final day in days) bpByDay[day]!];
  final meanX = average(xs)!;
  final meanY = average(ys)!;

  var covariance = 0.0;
  var varianceX = 0.0;
  var varianceY = 0.0;
  for (var i = 0; i < days.length; i++) {
    final dx = xs[i] - meanX;
    final dy = ys[i] - meanY;
    covariance += dx * dy;
    varianceX += dx * dx;
    varianceY += dy * dy;
  }
  if (varianceX == 0 || varianceY == 0) return null;

  return WeightBpInsight(
    slopeMmHgPerKg: covariance / varianceX,
    correlation: covariance / math.sqrt(varianceX * varianceY),
    sampleDays: days.length,
  );
}

Map<DateTime, double> _dailyAverages<T>(
  Iterable<T> items,
  DateTime Function(T) timeOf,
  double Function(T) valueOf,
) {
  final sums = <DateTime, double>{};
  final counts = <DateTime, int>{};
  for (final item in items) {
    final local = timeOf(item).toLocal();
    final day = DateTime(local.year, local.month, local.day);
    sums[day] = (sums[day] ?? 0) + valueOf(item);
    counts[day] = (counts[day] ?? 0) + 1;
  }
  return <DateTime, double>{
    for (final entry in sums.entries)
      entry.key: entry.value / counts[entry.key]!,
  };
}
