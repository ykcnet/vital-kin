import '../entities/weight_reading.dart';

/// 體重讀值存取介面（純 Dart）。
abstract interface class WeightReadingRepository {
  Future<List<WeightReading>> listForProfile(
    String profileId, {
    DateTime? from,
    DateTime? to,
    int? limit,
  });

  Future<WeightReading?> latestForProfile(String profileId);

  Future<void> save(WeightReading reading);

  Future<void> delete(String id);
}
