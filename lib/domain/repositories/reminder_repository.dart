import '../entities/reminder.dart';

/// 提醒設定存取（純 Dart）。實作在 `data/repositories`。
abstract interface class ReminderRepository {
  /// 第一次使用時建立預設提醒（早上 07:30、晚上 21:30，預設開啟）。
  Future<void> ensureDefaults(String profileId);

  Future<List<Reminder>> listForProfile(String profileId);

  Future<void> setEnabled(String profileId, ReminderType type, bool enabled);

  /// 設定提醒時間（`HH:mm`）。
  Future<void> setTime(String profileId, ReminderType type, String timeOfDay);
}
