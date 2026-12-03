import '../entities/bp_reading.dart';

/// 血壓讀值存取介面（純 Dart）。
abstract interface class BpReadingRepository {
  /// 依量測時間新到舊。`from`/`to` 為 UTC，皆為含端點。
  Future<List<BpReading>> listForProfile(
    String profileId, {
    DateTime? from,
    DateTime? to,
    int? limit,
  });

  Future<BpReading?> latestForProfile(String profileId);

  Future<void> save(BpReading reading);

  /// 軟刪除。
  Future<void> delete(String id);

  /// 同一成員在 [window] 內是否已有量測（F-01 重複送出提示，預設 60 秒）。
  Future<bool> hasReadingWithin(
    String profileId,
    DateTime measuredAt, {
    Duration window = const Duration(seconds: 60),
  });
}
