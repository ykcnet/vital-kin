import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/database/database_provider.dart';
import '../../../data/sync/supabase_sync_remote.dart';
import '../../../data/sync/sync_service.dart';
import '../../../domain/sync/sync_models.dart';
import '../../auth/providers/auth_providers.dart';
import '../../blood_pressure/providers/bp_providers.dart';
import '../../weight/providers/weight_providers.dart';
import 'reminder_providers.dart';

class SyncStatus {
  const SyncStatus({required this.pending, this.lastPulledAt});

  final int pending;
  final DateTime? lastPulledAt;
}

final Provider<SyncRemote?> syncRemoteProvider = Provider<SyncRemote?>(
  (ref) {
    if (!SupabaseConfig.configured) return null;
    return SupabaseSyncRemote(Supabase.instance.client);
  },
);

final Provider<SyncService?> syncServiceProvider = Provider<SyncService?>(
  (ref) {
    final remote = ref.watch(syncRemoteProvider);
    if (remote == null) return null;
    return SyncService(ref.watch(appDatabaseProvider), remote);
  },
);

/// 待上傳筆數與上次同步時間。
final FutureProvider<SyncStatus?> syncStatusProvider =
    FutureProvider<SyncStatus?>((ref) async {
  final service = ref.watch(syncServiceProvider);
  if (service == null) return null;
  await ref.watch(autoSyncProvider.future);
  return SyncStatus(
    pending: await service.pendingCount(),
    lastPulledAt: await service.lastPulledAt(),
  );
});

/// App 啟動或登入後自動同步一次；失敗不影響其他功能。
final FutureProvider<void> autoSyncProvider = FutureProvider<void>((
  ref,
) async {
  final session = await ref.watch(authSessionProvider.future);
  if (session == null) return;
  final service = ref.watch(syncServiceProvider);
  if (service == null) return;

  try {
    await service.sync();
  } catch (_) {
    return;
  }

  ref.invalidate(latestBpProvider);
  ref.invalidate(bpReadingsProvider);
  ref.invalidate(latestWeightProvider);
  ref.invalidate(weightReadingsProvider);
  ref.invalidate(remindersProvider);
  ref.invalidate(reminderSyncProvider);
});
