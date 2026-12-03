/// 同步資料模型（純 Dart）。
library;

class SyncChange {
  const SyncChange({
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.changedAt,
  });

  final String entityType;
  final String entityId;

  /// `upsert` 或 `delete`。
  final String operation;
  final DateTime changedAt;
}

/// 遠端推送介面；Supabase 實作在 Phase 3 再接。
abstract interface class SyncRemote {
  Future<void> push(List<SyncChange> changes);
}
