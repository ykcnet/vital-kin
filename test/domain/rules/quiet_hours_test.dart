import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/domain/rules/quiet_hours.dart';

void main() {
  test('一般時段', () {
    expect(
      isWithinQuietHours(13, 0, start: '12:00', end: '14:00'),
      isTrue,
    );
    expect(
      isWithinQuietHours(11, 59, start: '12:00', end: '14:00'),
      isFalse,
    );
    expect(
      isWithinQuietHours(14, 0, start: '12:00', end: '14:00'),
      isFalse,
    );
  });

  test('跨午夜時段', () {
    expect(isWithinQuietHours(23, 0, start: '22:00', end: '07:00'), isTrue);
    expect(isWithinQuietHours(6, 59, start: '22:00', end: '07:00'), isTrue);
    expect(isWithinQuietHours(7, 0, start: '22:00', end: '07:00'), isFalse);
    expect(isWithinQuietHours(12, 0, start: '22:00', end: '07:00'), isFalse);
  });

  test('未設定或起訖相同視為關閉', () {
    expect(isWithinQuietHours(23, 0), isFalse);
    expect(isWithinQuietHours(23, 0, start: '22:00'), isFalse);
    expect(
      isWithinQuietHours(23, 0, start: '22:00', end: '22:00'),
      isFalse,
    );
  });
}
