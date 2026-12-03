import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/domain/rules/weight_ocr.dart';

void main() {
  test('有 kg 標示時優先採用', () {
    expect(parseWeightFromText('12:30  68.4 kg'), closeTo(68.4, 0.001));
    expect(parseWeightFromText('體重 70,2 公斤'), closeTo(70.2, 0.001));
  });

  test('只有數字時取第一個合理值', () {
    expect(parseWeightFromText('68.4'), closeTo(68.4, 0.001));
  });

  test('全形數字', () {
    expect(parseWeightFromText('６８．４ kg'), closeTo(68.4, 0.001));
  });

  test('不合理數字回傳 null', () {
    expect(parseWeightFromText('5 kg'), isNull);
    expect(parseWeightFromText('abc'), isNull);
  });
}
