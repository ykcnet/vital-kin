/// 個人資料表單的輸入規則（純 Dart，可單獨測試；錯誤以代碼回傳，文案由 UI 決定）。
library;

import '../rules/age.dart';

enum ProfileFieldError {
  empty,
  notInteger,
  outOfRange,
  nameTooLong,
  sbpNotGreaterThanDbp,
  invalidBirthYear,
}

abstract final class ProfileInputValidators {
  static ProfileFieldError? name(String? raw) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return ProfileFieldError.empty;
    if (value.length > 50) return ProfileFieldError.nameTooLong;
    return null;
  }

  /// 身高選填；有值時必須是 50–250 的整數。
  static ProfileFieldError? heightCm(String? raw) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return null;
    final parsed = int.tryParse(value);
    if (parsed == null) return ProfileFieldError.notInteger;
    if (parsed < 50 || parsed > 250) return ProfileFieldError.outOfRange;
    return null;
  }

  /// 出生年選填；2–3 位視為民國、4 位視為西元。
  static ProfileFieldError? birthYear(String? raw, {int? currentYear}) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return null;
    if (parseBirthYear(value, currentYear: currentYear) == null) {
      return ProfileFieldError.invalidBirthYear;
    }
    return null;
  }

  static ProfileFieldError? systolic(String? raw) => _bp(raw, min: 60, max: 260);

  static ProfileFieldError? diastolic(String? raw) => _bp(raw, min: 30, max: 160);

  /// 收縮壓必須大於舒張壓（兩者都已合法時才檢查）。
  static ProfileFieldError? crossBp({
    required String? systolicRaw,
    required String? diastolicRaw,
  }) {
    final sbp = int.tryParse(systolicRaw?.trim() ?? '');
    final dbp = int.tryParse(diastolicRaw?.trim() ?? '');
    if (sbp == null || dbp == null) return null;
    return sbp <= dbp ? ProfileFieldError.sbpNotGreaterThanDbp : null;
  }

  static ProfileFieldError? _bp(String? raw, {required int min, required int max}) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return ProfileFieldError.empty;
    final parsed = int.tryParse(value);
    if (parsed == null) return ProfileFieldError.notInteger;
    if (parsed < min || parsed > max) return ProfileFieldError.outOfRange;
    return null;
  }
}
