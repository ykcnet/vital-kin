/// 提醒類型（P1-10）。時間固定，UI 只提供開關。
enum ReminderType {
  bpMorning('bp_morning', '早上血壓', 7, 30),
  bpEvening('bp_evening', '晚上血壓', 21, 30);

  const ReminderType(this.storageValue, this.label, this.hour, this.minute);

  final String storageValue;
  final String label;
  final int hour;
  final int minute;

  String get timeLabel =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  static ReminderType? fromStorage(String value) {
    for (final type in values) {
      if (type.storageValue == value) return type;
    }
    return null;
  }
}

class Reminder {
  const Reminder({
    required this.id,
    required this.profileId,
    required this.type,
    required this.enabled,
    required this.timeOfDay,
  });

  final String id;
  final String profileId;
  final ReminderType type;
  final bool enabled;
  final String timeOfDay;

  String get timeLabel => timeOfDay;

  int get hour => int.tryParse(timeOfDay.split(':').first) ?? type.hour;

  int get minute {
    final parts = timeOfDay.split(':');
    return parts.length > 1
        ? int.tryParse(parts[1]) ?? type.minute
        : type.minute;
  }
}
