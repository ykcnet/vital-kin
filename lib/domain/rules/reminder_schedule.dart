/// 提醒排程計算（純 Dart，可單獨測試）。
library;

/// 下一次提醒時間；[skipToday] 為 true 時，若下一次落在今天則順延一天。
DateTime nextReminderAt({
  required DateTime now,
  required int hour,
  required int minute,
  bool skipToday = false,
}) {
  var next = DateTime(now.year, now.month, now.day, hour, minute);
  if (!next.isAfter(now)) {
    next = DateTime(now.year, now.month, now.day + 1, hour, minute);
  }
  if (skipToday &&
      next.year == now.year &&
      next.month == now.month &&
      next.day == now.day) {
    next = DateTime(next.year, next.month, next.day + 1, hour, minute);
  }
  return next;
}
