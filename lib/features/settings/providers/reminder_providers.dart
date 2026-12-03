import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../data/repositories/drift_reminder_repository.dart';
import '../../../domain/entities/reminder.dart';
import '../../../domain/repositories/reminder_repository.dart';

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
