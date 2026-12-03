/// 出生年與年齡（個資最小化：只保留年份，不存完整生日）。
library;

/// 民國元年對應西元 1911 年。
const int rocEpochYear = 1911;

/// 解析使用者輸入的出生年：2–3 位視為民國、4 位視為西元，回傳西元年。
///
/// 只接受 1900 年到今年；空白或無效回傳 null。
int? parseBirthYear(String raw, {int? currentYear}) {
  final text = raw.trim();
  final value = int.tryParse(text);
  if (value == null) return null;

  final now = currentYear ?? DateTime.now().year;
  final westernYear = text.length <= 3 ? value + rocEpochYear : value;
  if (westernYear < 1900 || westernYear > now) return null;
  return westernYear;
}

/// 例：1956 → `民國 45 年（西元 1956）`。
String formatBirthYear(int westernYear) {
  return '民國 ${westernYear - rocEpochYear} 年（西元 $westernYear）';
}

/// 以年份估算年齡；沒有完整生日，因此標示為「約」。
int ageFromBirthYear(int westernYear, DateTime now) => now.year - westernYear;
