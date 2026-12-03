import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/domain/rules/speech_bp.dart';

void main() {
  test('中文數字血壓', () {
    final result = parseBpFromSpeech('收縮壓一百三十五 舒張壓八十五 脈搏七十二');
    expect(result?.systolic, 135);
    expect(result?.diastolic, 85);
    expect(result?.pulse, 72);
  });

  test('沒有標籤的中文數字', () {
    final result = parseBpFromSpeech('一百二十 八十');
    expect(result?.systolic, 120);
    expect(result?.diastolic, 80);
  });

  test('阿拉伯數字也能用', () {
    final result = parseBpFromSpeech('135 85 72');
    expect(result?.systolic, 135);
    expect(result?.diastolic, 85);
    expect(result?.pulse, 72);
  });

  test('不合理的數字回傳 null', () {
    expect(parseBpFromSpeech('八十 一百二十'), isNull);
  });
}
