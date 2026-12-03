import 'bp_reading.dart';

/// 一筆體重（純 Dart）。時間語意同 [BpReading]。
class WeightReading {
  const WeightReading({
    required this.id,
    required this.profileId,
    required this.measuredAt,
    required this.weightKg,
    this.bodyFatPct,
    this.isFasting,
    this.note,
    this.source = ReadingSource.manual,
    this.enteredByAccountId,
  });

  final String id;
  final String profileId;

  /// UTC。
  final DateTime measuredAt;

  final double weightKg;
  final double? bodyFatPct;
  final bool? isFasting;
  final String? note;
  final ReadingSource source;
  final String? enteredByAccountId;
}
