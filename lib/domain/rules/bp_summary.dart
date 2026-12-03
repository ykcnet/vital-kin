import '../entities/bp_reading.dart';
import 'blood_pressure.dart';

/// 區間血壓摘要（P1-09）；空集合回傳 null。
class BpSummary {
  const BpSummary({
    required this.count,
    required this.averageSystolic,
    required this.averageDiastolic,
    required this.highestSystolic,
    required this.highestDiastolic,
    required this.lowestSystolic,
    required this.lowestDiastolic,
    required this.achievementRatePct,
  });

  final int count;
  final double averageSystolic;
  final double averageDiastolic;
  final int highestSystolic;
  final int highestDiastolic;
  final int lowestSystolic;
  final int lowestDiastolic;
  final double achievementRatePct;
}

BpSummary? summarizeBp(
  Iterable<BpReading> readings, {
  required int targetSbp,
  required int targetDbp,
}) {
  final list = readings.toList();
  if (list.isEmpty) return null;

  var sumSystolic = 0;
  var sumDiastolic = 0;
  var hits = 0;
  var maxSystolic = list.first.systolic;
  var maxDiastolic = list.first.diastolic;
  var minSystolic = list.first.systolic;
  var minDiastolic = list.first.diastolic;

  for (final r in list) {
    sumSystolic += r.systolic;
    sumDiastolic += r.diastolic;
    if (r.systolic > maxSystolic) maxSystolic = r.systolic;
    if (r.diastolic > maxDiastolic) maxDiastolic = r.diastolic;
    if (r.systolic < minSystolic) minSystolic = r.systolic;
    if (r.diastolic < minDiastolic) minDiastolic = r.diastolic;
    if (meetsTarget(
      systolic: r.systolic,
      diastolic: r.diastolic,
      targetSbp: targetSbp,
      targetDbp: targetDbp,
    )) {
      hits++;
    }
  }

  return BpSummary(
    count: list.length,
    averageSystolic: sumSystolic / list.length,
    averageDiastolic: sumDiastolic / list.length,
    highestSystolic: maxSystolic,
    highestDiastolic: maxDiastolic,
    lowestSystolic: minSystolic,
    lowestDiastolic: minDiastolic,
    achievementRatePct: hits / list.length * 100,
  );
}
