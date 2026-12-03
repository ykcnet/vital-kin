import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/domain/validators/profile_input_validators.dart';

void main() {
  group('name', () {
    test('空白或只有空格視為未填', () {
      expect(ProfileInputValidators.name(null), ProfileFieldError.empty);
      expect(ProfileInputValidators.name('   '), ProfileFieldError.empty);
    });

    test('超過 50 字', () {
      expect(
        ProfileInputValidators.name('王' * 51),
        ProfileFieldError.nameTooLong,
      );
    });

    test('正常姓名通過', () {
      expect(ProfileInputValidators.name('王大明'), isNull);
    });
  });

  group('heightCm', () {
    test('選填，空白通過', () {
      expect(ProfileInputValidators.heightCm(''), isNull);
      expect(ProfileInputValidators.heightCm(null), isNull);
    });

    test('非整數', () {
      expect(ProfileInputValidators.heightCm('172.5'), ProfileFieldError.notInteger);
    });

    test('邊界 50 與 250 通過，49 與 251 不通過', () {
      expect(ProfileInputValidators.heightCm('50'), isNull);
      expect(ProfileInputValidators.heightCm('250'), isNull);
      expect(ProfileInputValidators.heightCm('49'), ProfileFieldError.outOfRange);
      expect(ProfileInputValidators.heightCm('251'), ProfileFieldError.outOfRange);
    });
  });

  group('血壓', () {
    test('收縮壓邊界 60 與 260', () {
      expect(ProfileInputValidators.systolic('60'), isNull);
      expect(ProfileInputValidators.systolic('260'), isNull);
      expect(ProfileInputValidators.systolic('59'), ProfileFieldError.outOfRange);
    });

    test('舒張壓邊界 30 與 160', () {
      expect(ProfileInputValidators.diastolic('30'), isNull);
      expect(ProfileInputValidators.diastolic('160'), isNull);
      expect(ProfileInputValidators.diastolic('161'), ProfileFieldError.outOfRange);
    });

    test('收縮壓必須大於舒張壓', () {
      expect(
        ProfileInputValidators.crossBp(systolicRaw: '80', diastolicRaw: '80'),
        ProfileFieldError.sbpNotGreaterThanDbp,
      );
      expect(
        ProfileInputValidators.crossBp(systolicRaw: '130', diastolicRaw: '80'),
        isNull,
      );
    });

    test('任一欄尚未合法時不做交叉檢查', () {
      expect(
        ProfileInputValidators.crossBp(systolicRaw: '', diastolicRaw: '80'),
        isNull,
      );
    });
  });
}
