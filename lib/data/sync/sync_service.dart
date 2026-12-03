import 'package:drift/drift.dart';

import '../../domain/sync/sync_models.dart';
import '../local/app_database.dart';

/// 把本機 Outbox 推給遠端；成功後標記 syncedAt。
class SyncService {
  SyncService(this._db, this._remote);

  final AppDatabase _db;
  final SyncRemote _remote;

  Future<int> pushPending({int limit = 100}) async {
    final rows = await (_db.select(_db.syncOutbox)
          ..where((t) => t.syncedAt.isNull())
          ..orderBy(<OrderingTerm Function($SyncOutboxTable)>[
            (t) => OrderingTerm.asc(t.changedAt),
          ])
          ..limit(limit))
        .get();
    if (rows.isEmpty) return 0;

    await _remote.push(<SyncChange>[
      for (final row in rows)
        SyncChange(
          entityType: row.entityType,
          entityId: row.entityId,
          operation: row.operation,
          changedAt: row.changedAt,
        ),
    ]);

    final now = DateTime.now().toUtc();
    await (_db.update(_db.syncOutbox)
          ..where((t) => t.id.isIn(rows.map((row) => row.id))))
        .write(SyncOutboxCompanion(syncedAt: Value(now)));
    return rows.length;
  }

  Future<int> pendingCount() async {
    final rows = await (_db.select(_db.syncOutbox)
          ..where((t) => t.syncedAt.isNull()))
        .get();
    return rows.length;
  }
}
