import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/database/database_provider.dart';
import '../../../data/sync/supabase_sync_remote.dart';
import '../../../data/sync/sync_service.dart';
import '../../../domain/sync/sync_models.dart';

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
