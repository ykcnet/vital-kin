import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/sync/sync_models.dart';
import 'sync_row_mapper.dart';

/// Supabase 同步實作；所有查詢都受 RLS 限制在目前帳號。
class SupabaseSyncRemote implements SyncRemote {
  SupabaseSyncRemote(this._client);

  final SupabaseClient _client;

  static const Map<String, String> _tables = <String, String>{
    'profile': 'profiles',
    'bp_reading': 'bp_readings',
    'weight_reading': 'weight_readings',
    'reminder': 'reminders',
  };

  @override
  Future<void> push(List<SyncChange> changes) async {
    for (final change in changes) {
      final table = _tables[change.entityType];
      if (table == null) continue;

      final payload = change.payload;
      if (payload == null) {
        await _client.from(table).delete().eq('id', change.entityId);
      } else {
        await _client.from(table).upsert(
              SyncRowMapper.toRow(change.entityType, payload),
            );
      }
    }
  }

  @override
  Future<List<SyncChange>> pull({DateTime? since}) async {
    final changes = <SyncChange>[];
    for (final entry in _tables.entries) {
      final query = _client.from(entry.value).select();
      final rows = since == null
          ? await query
          : await query.gt('updated_at', since.toIso8601String());
      for (final row in rows) {
        final payload = SyncRowMapper.fromRow(entry.key, row);
        final updatedAt =
            DateTime.tryParse('${payload['updatedAt']}')?.toUtc() ??
                DateTime.now().toUtc();
        changes.add(
          SyncChange(
            entityType: entry.key,
            entityId: payload['id'] as String,
            operation: payload['deletedAt'] == null ? 'upsert' : 'delete',
            changedAt: updatedAt,
            payload: payload,
          ),
        );
      }
    }
    return changes;
  }
}
