import '../entities/weight_reading.dart';

/// 區間體重摘要；空集合回傳 null。
class WeightSummary {
  const WeightSummary({
    required this.count,
    required this.averageKg,
    required this.highestKg,
    required this.lowestKg,
  });

  final int count;
  final double averageKg;
  final double highestKg;
  final double lowestKg;
}

WeightSummary? summarizeWeight(Iterable<WeightReading> readings) {
  final list = readings.toList();
  if (list.isEmpty) return null;

  var sum = 0.0;
  var highest = list.first.weightKg;
  var lowest = list.first.weightKg;
  for (final reading in list) {
    sum += reading.weightKg;
    if (reading.weightKg > highest) highest = reading.weightKg;
    if (reading.weightKg < lowest) lowest = reading.weightKg;
  }

  return WeightSummary(
    count: list.length,
    averageKg: sum / list.length,
    highestKg: highest,
    lowestKg: lowest,
  );
}
