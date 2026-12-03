/// 趨勢與統計（規劃文件 §6.3、§6.4）。數字都用 `double` 進出，避免 UI 各自四捨五入。
library;

import 'dart:math' as math;

/// 平均；空集合回傳 null。
double? average(Iterable<num> values) {
  if (values.isEmpty) return null;
  var sum = 0.0;
  for (final v in values) {
    sum += v;
  }
  return sum / values.length;
}

/// 母體標準差（血壓變異度 SD，§6.4）。樣本數 < 2 回傳 null。
double? standardDeviation(Iterable<num> values) {
  final mean = average(values);
  if (mean == null || values.length < 2) return null;
  var sumSquares = 0.0;
  for (final v in values) {
    final diff = v - mean;
    sumSquares += diff * diff;
  }
  return _sqrt(sumSquares / values.length);
}

/// 變異係數 CV = SD / 平均 × 100%；樣本不足或平均為 0 回傳 null。
double? coefficientOfVariation(Iterable<num> values) {
  final mean = average(values);
  final sd = standardDeviation(values);
  if (mean == null || sd == null || mean == 0) return null;
  return sd / mean * 100;
}

/// 變化率 (%) = (本期 − 前期) / 前期 × 100；前期為 0 或 null 時回傳 null。
double? changeRate({num? current, num? previous}) {
  if (current == null || previous == null || previous == 0) return null;
  return (current - previous) / previous * 100;
}

/// 達標率 (%) = 達標筆數 / 總筆數 × 100；空集合回傳 null。
double? achievementRate({
  required Iterable<({int systolic, int diastolic})> readings,
  required int targetSbp,
  required int targetDbp,
}) {
  if (readings.isEmpty) return null;
  var hits = 0;
  for (final r in readings) {
    if (r.systolic < targetSbp && r.diastolic < targetDbp) hits++;
  }
  return hits / readings.length * 100;
}

/// 只取最近 [days] 天（含 [today] 當日）的資料，用於 7 日移動平均。
Iterable<T> withinLastDays<T>(
  Iterable<T> items,
  DateTime Function(T item) timestampOf, {
  required DateTime today,
  int days = 7,
}) {
  final start = DateTime(today.year, today.month, today.day)
      .subtract(Duration(days: days - 1));
  final end = DateTime(today.year, today.month, today.day, 23, 59, 59, 999);
  return items.where((item) {
    final t = timestampOf(item).toLocal();
    return !t.isBefore(start) && !t.isAfter(end);
  });
}

double _sqrt(double value) => math.sqrt(value);
