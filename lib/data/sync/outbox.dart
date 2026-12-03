import 'package:uuid/uuid.dart';

import '../local/app_database.dart';

/// 寫入同步 Outbox；同步引擎之後只處理這張表。
Future<void> enqueueSyncChange(
  AppDatabase db, {
  required String entityType,
  required String entityId,
  required String operation,
}) async {
  await db.into(db.syncOutbox).insert(
        SyncOutboxCompanion.insert(
          id: const Uuid().v4(),
          entityType: entityType,
          entityId: entityId,
          operation: operation,
          changedAt: DateTime.now().toUtc(),
        ),
      );
}
