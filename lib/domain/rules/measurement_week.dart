/// F-08「722 量測週」：連續 7 天、每天早晚各 2 次。
library;

import '../entities/bp_reading.dart';

class MeasurementWeekProgress {
  const MeasurementWeekProgress({
    required this.completedDays,
    required this.totalDays,
    required this.dayCompleted,
  });

  final int completedDays;
  final int totalDays;

  /// 舊到新，長度同 [totalDays]。
  final List<bool> dayCompleted;

  double get ratio => totalDays == 0 ? 0 : completedDays / totalDays;
}

/// 從 [today] 往回算 [totalDays] 天；每天中午前後各至少 2 筆才算完成。
MeasurementWeekProgress sevenDayMeasurementProgress(
  Iterable<BpReading> readings, {
  required DateTime today,
  int totalDays = 7,
}) {
  final local = today.toLocal();
  final end = DateTime(local.year, local.month, local.day);
  final completed = <bool>[];

  for (var offset = totalDays - 1; offset >= 0; offset--) {
    final day = end.subtract(Duration(days: offset));
    var morning = 0;
    var evening = 0;
    for (final reading in readings) {
      final time = reading.measuredAt.toLocal();
      if (time.year != day.year ||
          time.month != day.month ||
          time.day != day.day) {
        continue;
      }
      if (time.hour < 12) {
        morning++;
      } else {
        evening++;
      }
    }
    completed.add(morning >= 2 && evening >= 2);
  }

  return MeasurementWeekProgress(
    completedDays: completed.where((done) => done).length,
    totalDays: totalDays,
    dayCompleted: completed,
  );
}
