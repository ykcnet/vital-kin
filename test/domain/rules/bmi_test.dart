import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/domain/rules/bmi.dart';

void main() {
  group('bmi', () {
    test('以 kg 與 cm 計算', () {
      expect(bmi(weightKg: 68.4, heightCm: 172), closeTo(23.12, 0.01));
    });

    test('身高 0 拋錯', () {
      expect(() => bmi(weightKg: 60, heightCm: 0), throwsArgumentError);
    });
  });

  group('bmiCategory 邊界', () {
    test('18.49 過輕、18.5 正常', () {
      expect(bmiCategory(18.49), BmiCategory.underweight);
      expect(bmiCategory(18.5), BmiCategory.normal);
    });

    test('24 過重、27 輕度肥胖、30 中度肥胖、35 重度肥胖', () {
      expect(bmiCategory(23.99), BmiCategory.normal);
      expect(bmiCategory(24), BmiCategory.overweight);
      expect(bmiCategory(27), BmiCategory.mildObese);
      expect(bmiCategory(30), BmiCategory.moderateObese);
      expect(bmiCategory(35), BmiCategory.severeObese);
      expect(bmiCategory(40), BmiCategory.severeObese);
    });
  });
}
