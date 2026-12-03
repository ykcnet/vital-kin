/// 提醒安靜時段（純函式）。
library;

/// [hour]:[minute] 是否落在安靜時段；支援跨午夜（例如 22:00–07:00）。
/// 起訖相同或缺少任一值時視為未設定。
bool isWithinQuietHours(
  int hour,
  int minute, {
  String? start,
  String? end,
}) {
  final startMinutes = _parse(start);
  final endMinutes = _parse(end);
  if (startMinutes == null || endMinutes == null) return false;
  if (startMinutes == endMinutes) return false;

  final value = hour * 60 + minute;
  if (startMinutes < endMinutes) {
    return value >= startMinutes && value < endMinutes;
  }
  return value >= startMinutes || value < endMinutes;
}

int? _parse(String? value) {
  if (value == null) return null;
  final parts = value.split(':');
  if (parts.length != 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
  return hour * 60 + minute;
}
