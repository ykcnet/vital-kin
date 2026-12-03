/// 血壓輸入驗證（F-01）。與個人資料表單相同策略：回傳錯誤代碼，文案由 UI 決定。
library;

enum BpFieldError { empty, notInteger, outOfRange, sbpNotGreaterThanDbp }

abstract final class BpInputValidators {
  /// SBP 必填，60–260。
  static BpFieldError? systolic(String? raw) => _required(raw, min: 60, max: 260);

  /// DBP 必填，30–160。
  static BpFieldError? diastolic(String? raw) => _required(raw, min: 30, max: 160);

  /// 脈搏選填，30–220。
  static BpFieldError? pulse(String? raw) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return null;
    final parsed = int.tryParse(value);
    if (parsed == null) return BpFieldError.notInteger;
    if (parsed < 30 || parsed > 220) return BpFieldError.outOfRange;
    return null;
  }

  /// SBP 必須大於 DBP；任一未填或非數字時不檢查。
  static BpFieldError? cross({
    required String? systolicRaw,
    required String? diastolicRaw,
  }) {
    final sbp = int.tryParse(systolicRaw?.trim() ?? '');
    final dbp = int.tryParse(diastolicRaw?.trim() ?? '');
    if (sbp == null || dbp == null) return null;
    return sbp <= dbp ? BpFieldError.sbpNotGreaterThanDbp : null;
  }

  /// 體重 20–300 kg，最多一位小數（F-02）。
  static BpFieldError? weight(String? raw) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return BpFieldError.empty;
    final parsed = double.tryParse(value);
    if (parsed == null) return BpFieldError.notInteger;
    if (parsed < 20 || parsed > 300) return BpFieldError.outOfRange;
    return null;
  }

  static BpFieldError? _required(
    String? raw, {
    required int min,
    required int max,
  }) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return BpFieldError.empty;
    final parsed = int.tryParse(value);
    if (parsed == null) return BpFieldError.notInteger;
    if (parsed < min || parsed > max) return BpFieldError.outOfRange;
    return null;
  }
}
