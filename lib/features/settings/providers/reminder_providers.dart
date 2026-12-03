import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../data/repositories/drift_reminder_repository.dart';
import '../../../domain/entities/reminder.dart';
import '../../../domain/repositories/reminder_repository.dart';
import '../../blood_pressure/providers/bp_providers.dart';
import '../../profile/providers/profile_providers.dart';

final Provider<ReminderRepository> reminderRepositoryProvider =
    Provider<ReminderRepository>(
  (ref) => DriftReminderRepository(ref.watch(appDatabaseProvider)),
);

final Provider<ReminderScheduler> reminderSchedulerProvider =
    Provider<ReminderScheduler>((ref) => NotificationService.instance);

/// 指定使用者的提醒設定；第一次讀取時建立預設 07:30／21:30。
final remindersProvider = FutureProvider.family<List<Reminder>, String>((
  ref,
  profileId,
) async {
  final repository = ref.watch(reminderRepositoryProvider);
  await repository.ensureDefaults(profileId);
  return repository.listForProfile(profileId);
});

/// 依「今天是否已量血壓」重排提醒；當天已有紀錄就跳過今天的提醒。
final reminderSyncProvider = FutureProvider.family<void, String>((
  ref,
  profileId,
) async {
  final repository = ref.watch(reminderRepositoryProvider);
  await repository.ensureDefaults(profileId);

  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day);
  final end = DateTime(now.year, now.month, now.day + 1);
  final todayReadings = await ref
      .watch(bpReadingRepositoryProvider)
      .listForProfile(profileId, from: start.toUtc(), to: end.toUtc());

  try {
    final profile = ref.watch(currentProfileProvider);
    await ref.watch(reminderSchedulerProvider).sync(
          await repository.listForProfile(profileId),
          skipToday: todayReadings.isNotEmpty,
          quietStart: profile?.quietStart,
          quietEnd: profile?.quietEnd,
        );
  } catch (_) {
    // 通知不可用時不影響其他功能。
  }
});
