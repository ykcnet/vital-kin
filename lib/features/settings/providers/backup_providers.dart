import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../data/backup/backup_service.dart';
import '../../../features/blood_pressure/providers/bp_providers.dart';
import '../../../features/profile/providers/profile_providers.dart';
import '../../../features/weight/providers/weight_providers.dart';
import 'reminder_providers.dart';

final Provider<BackupService> backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(
    ref.watch(appDatabaseProvider),
    ref.watch(profileRepositoryProvider),
    ref.watch(bpReadingRepositoryProvider),
    ref.watch(weightReadingRepositoryProvider),
    ref.watch(reminderRepositoryProvider),
  ),
);
