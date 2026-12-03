/// 同步資料模型（純 Dart）。
library;

class SyncChange {
  const SyncChange({
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.changedAt,
    this.payload,
  });

  final String entityType;
  final String entityId;

  /// `upsert` 或 `delete`。
  final String operation;
  final DateTime changedAt;

  /// 遠端需要的完整欄位；delete 可為 null。
  final Map<String, dynamic>? payload;
}

/// 遠端同步介面；Supabase 實作之後再接。
abstract interface class SyncRemote {
  Future<void> push(List<SyncChange> changes);

  /// 拉取伺服器上 [since] 之後的變更（含 payload），由本機以 updatedAt 做 LWW。
  Future<List<SyncChange>> pull({DateTime? since});
}
