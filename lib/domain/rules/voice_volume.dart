/// 語音回饋的音量策略（純函式，可測試）。
library;

/// 目前音量低於 [minimum] 時回傳要暫時調到的音量；否則回傳 null（維持原狀）。
double? boostedVolume(
  double current, {
  double minimum = 0.25,
  double target = 0.7,
}) {
  if (current >= minimum) return null;
  return target.clamp(0.0, 1.0);
}
