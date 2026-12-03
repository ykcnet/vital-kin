import '../rules/age.dart';
import '../rules/blood_pressure.dart';

/// 本機使用者資料（純 Dart，不含任何框架依賴）。
///
/// 只保留出生年（西元），不存完整生日；年齡由 [ageAt] 換算。
class Profile {
  const Profile({
    required this.id,
    required this.name,
    this.birthYear,
    this.sex = Sex.unspecified,
    this.heightCm,
    this.targetWeightKg,
    this.targetSbp = 130,
    this.targetDbp = 80,
    this.elderMode = false,
    this.quietStart,
    this.quietEnd,
    this.bpStandard = BpStandard.taiwanHome,
  });

  final String id;
  final String name;

  /// 西元年；null 代表未設定。
  final int? birthYear;

  final Sex sex;
  final int? heightCm;
  final double? targetWeightKg;
  final int targetSbp;
  final int targetDbp;
  final bool elderMode;

  /// 安靜時段（`HH:mm`）；兩者皆有值才生效。
  final String? quietStart;
  final String? quietEnd;

  /// 血壓分級標準（D7，預設台灣居家）。
  final BpStandard bpStandard;

  /// 只清掉安靜時段，其他欄位保留。
  Profile clearQuietHours() {
    return Profile(
      id: id,
      name: name,
      birthYear: birthYear,
      sex: sex,
      heightCm: heightCm,
      targetWeightKg: targetWeightKg,
      targetSbp: targetSbp,
      targetDbp: targetDbp,
      elderMode: elderMode,
      bpStandard: bpStandard,
    );
  }

  /// 換算年紀；未設定出生年時為 null。
  int? ageAt(DateTime now) {
    final year = birthYear;
    return year == null ? null : ageFromBirthYear(year, now);
  }

  Profile copyWith({
    String? name,
    int? birthYear,
    Sex? sex,
    int? heightCm,
    double? targetWeightKg,
    int? targetSbp,
    int? targetDbp,
    bool? elderMode,
    String? quietStart,
    String? quietEnd,
    BpStandard? bpStandard,
  }) {
    return Profile(
      id: id,
      name: name ?? this.name,
      birthYear: birthYear ?? this.birthYear,
      sex: sex ?? this.sex,
      heightCm: heightCm ?? this.heightCm,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      targetSbp: targetSbp ?? this.targetSbp,
      targetDbp: targetDbp ?? this.targetDbp,
      elderMode: elderMode ?? this.elderMode,
      quietStart: quietStart ?? this.quietStart,
      quietEnd: quietEnd ?? this.quietEnd,
      bpStandard: bpStandard ?? this.bpStandard,
    );
  }
}

enum Sex {
  unspecified('未指定'),
  female('女'),
  male('男');

  const Sex(this.label);

  final String label;

  static Sex fromStorage(String value) {
    return Sex.values.firstWhere(
      (s) => s.name == value,
      orElse: () => Sex.unspecified,
    );
  }
}
