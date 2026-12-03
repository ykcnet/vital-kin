import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/domain/rules/age.dart';
import 'package:vital_kin/domain/validators/profile_input_validators.dart';

void main() {
  test('民國與西元出生年都換算成西元年', () {
    expect(parseBirthYear('45', currentYear: 2026), 1956);
    expect(parseBirthYear('1956', currentYear: 2026), 1956);
    expect(parseBirthYear('115', currentYear: 2026), 2026);
  });

  test('無效或未來年份回傳 null', () {
    expect(parseBirthYear('', currentYear: 2026), isNull);
    expect(parseBirthYear('abc', currentYear: 2026), isNull);
    expect(parseBirthYear('120', currentYear: 2026), isNull);
    expect(parseBirthYear('1899', currentYear: 2026), isNull);
  });

  test('年齡與顯示文字', () {
    expect(ageFromBirthYear(1956, DateTime(2026, 12, 3)), 70);
    expect(formatBirthYear(1956), '民國 45 年（西元 1956）');
  });

  test('表單驗證允許空白、擋掉無效年份', () {
    expect(ProfileInputValidators.birthYear(''), isNull);
    expect(
      ProfileInputValidators.birthYear('abc'),
      ProfileFieldError.invalidBirthYear,
    );
  });
}
