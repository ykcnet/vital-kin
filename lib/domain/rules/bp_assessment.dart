/// 單筆血壓的評估結果（§6.2 分級 + §6.5 提示規則）。
///
/// 這裡只做「這筆數值是否合理、是否需要提醒就醫」，不做疾病診斷。
library;

import 'blood_pressure.dart';

class BpAssessment {
  const BpAssessment({
    required this.level,
    required this.isOutlier,
    required this.needsAttention,
  });

  final BpLevel level;

  /// 超出 §6.6 的合理範圍，儲存但排除於統計。
  final bool isOutlier;

  /// SBP ≥ 180 或 DBP ≥ 120（§6.5 高風險提示）。
  final bool needsAttention;
}

BpAssessment assessBp({
  required int systolic,
  required int diastolic,
  BpStandard standard = BpStandard.taiwanHome,
}) {
  final isOutlier = systolic < 60 ||
      systolic > 260 ||
      diastolic < 30 ||
      diastolic > 160 ||
      systolic <= diastolic;

  return BpAssessment(
    level: classifyBp(
      systolic: systolic,
      diastolic: diastolic,
      standard: standard,
    ),
    isOutlier: isOutlier,
    needsAttention: systolic >= 180 || diastolic >= 120,
  );
}
