/// 趨勢圖資料整形（F-05）：時間窗過濾、排序、7 日移動平均。
///
/// 純 Dart，不含圖表套件；UI 只負責把點位畫出來。
library;

import '../entities/bp_reading.dart';
import '../entities/weight_reading.dart';
import 'statistics.dart';

/// 趨勢頁可切換的區間。
enum TrendWindow {
  days7(7, '7 天'),
  days30(30, '30 天'),
  days90(90, '90 天');

  const TrendWindow(this.days, this.label);

  final int days;
  final String label;
}

/// 血壓點：`day` 是距窗起點的天數（含當日時間的小數）。
class BpTrendPoint {
  const BpTrendPoint({required this.day, required this.reading});

  final double day;
  final BpReading reading;
}

/// 體重點，附上當筆往前 7 個日曆日的移動平均。
class WeightTrendPoint {
  const WeightTrendPoint({
    required this.day,
    required this.reading,
    required this.movingAverageKg,
  });

  final double day;
  final WeightReading reading;
  final double movingAverageKg;
}

/// 窗起點：`today` 當日往回 [TrendWindow.days] − 1 天的本地午夜。
DateTime trendWindowStart({
  required TrendWindow window,
  required DateTime today,
}) {
  final local = today.toLocal();
  return DateTime(local.year, local.month, local.day)
      .subtract(Duration(days: window.days - 1));
}

/// 血壓趨勢點，新到舊的來源資料會重新排成舊到新。
List<BpTrendPoint> bpTrendPoints(
  Iterable<BpReading> readings, {
  required TrendWindow window,
  required DateTime today,
}) {
  final start = trendWindowStart(window: window, today: today);
  final points = <BpTrendPoint>[
    for (final reading in withinLastDays(
      readings,
      (r) => r.measuredAt,
      today: today,
      days: window.days,
    ))
      BpTrendPoint(day: _dayOffset(reading.measuredAt, start), reading: reading),
  ]..sort((a, b) => a.reading.measuredAt.compareTo(b.reading.measuredAt));
  return points;
}

/// 體重趨勢點；移動平均只取當筆往前 7 個日曆日內的資料。
List<WeightTrendPoint> weightTrendPoints(
  Iterable<WeightReading> readings, {
  required TrendWindow window,
  required DateTime today,
}) {
  final start = trendWindowStart(window: window, today: today);
  final source = <({double day, WeightReading reading})>[
    for (final reading in withinLastDays(
      readings,
      (r) => r.measuredAt,
      today: today,
      days: window.days,
    ))
      (day: _dayOffset(reading.measuredAt, start), reading: reading),
  ]..sort((a, b) => a.day.compareTo(b.day));

  final points = <WeightTrendPoint>[];
  var first = 0;
  var sum = 0.0;
  for (var i = 0; i < source.length; i++) {
    sum += source[i].reading.weightKg;
    while (source[i].day - source[first].day > 6) {
      sum -= source[first].reading.weightKg;
      first++;
    }
    points.add(
      WeightTrendPoint(
        day: source[i].day,
        reading: source[i].reading,
        movingAverageKg: sum / (i - first + 1),
      ),
    );
  }
  return points;
}

double _dayOffset(DateTime timestamp, DateTime start) {
  final local = timestamp.toLocal();
  final timeOfDay =
      local.hour * 3600 +
      local.minute * 60 +
      local.second +
      local.millisecond / 1000;
  final days = DateTime.utc(local.year, local.month, local.day)
      .difference(DateTime.utc(start.year, start.month, start.day))
      .inDays;
  return days + timeOfDay / 86400;
}
