import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/domain/rules/bp_ocr.dart';

void main() {
  test('英文標籤的血壓計畫面', () {
    final result = parseBpFromText('SYS 135 mmHg\nDIA 85 mmHg\nPUL 72');
    expect(result?.systolic, 135);
    expect(result?.diastolic, 85);
    expect(result?.pulse, 72);
  });

  test('中文標籤', () {
    final result = parseBpFromText('收縮壓 128\n舒張壓 82\n脈搏 74');
    expect(result?.systolic, 128);
    expect(result?.diastolic, 82);
    expect(result?.pulse, 74);
  });

  test('只有三個數字時依順序判斷', () {
    final result = parseBpFromText('135\n85\n72');
    expect(result?.systolic, 135);
    expect(result?.diastolic, 85);
    expect(result?.pulse, 72);
  });

  test('斜線格式', () {
    final result = parseBpFromText('120/80');
    expect(result?.systolic, 120);
    expect(result?.diastolic, 80);
  });

  test('全形數字也能解析', () {
    final result = parseBpFromText('ＳＹＳ １３２ ＤＩＡ ８４');
    expect(result?.systolic, 132);
    expect(result?.diastolic, 84);
  });

  test('不合理的數字回傳 null', () {
    expect(parseBpFromText('Hello 12 34'), isNull);
    expect(parseBpFromText('80/120'), isNull);
  });
}
