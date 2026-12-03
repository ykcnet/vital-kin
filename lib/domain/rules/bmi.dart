/// BMI 與分級（規劃文件 §6.1，台灣衛福部成人標準）。
///
/// 純函式：不依賴任何框架，回傳值可直接餵給 UI 或測試。
library;

enum BmiCategory {
  underweight('過輕'),
  normal('正常'),
  overweight('過重'),
  mildObese('輕度肥胖'),
  moderateObese('中度肥胖'),
  severeObese('重度肥胖');

  const BmiCategory(this.label);

  final String label;
}

/// BMI = 體重(kg) / 身高(m)²。[heightCm] 必須大於 0。
double bmi({required double weightKg, required int heightCm}) {
  if (heightCm <= 0) {
    throw ArgumentError.value(heightCm, 'heightCm', '身高必須大於 0');
  }
  final heightM = heightCm / 100;
  return weightKg / (heightM * heightM);
}

/// 邊界依衛福部定義：<18.5 過輕；18.5–24 正常；24–27 過重；
/// 27–30 輕度肥胖；30–35 中度肥胖；≥35 重度肥胖。
BmiCategory bmiCategory(double value) {
  if (value < 18.5) return BmiCategory.underweight;
  if (value < 24) return BmiCategory.normal;
  if (value < 27) return BmiCategory.overweight;
  if (value < 30) return BmiCategory.mildObese;
  if (value < 35) return BmiCategory.moderateObese;
  return BmiCategory.severeObese;
}
