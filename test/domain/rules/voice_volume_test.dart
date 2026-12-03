import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/domain/rules/voice_volume.dart';

void main() {
  test('音量太低時調到目標值', () {
    expect(boostedVolume(0), closeTo(0.7, 0.001));
    expect(boostedVolume(0.1), closeTo(0.7, 0.001));
  });

  test('音量足夠時不改', () {
    expect(boostedVolume(0.25), isNull);
    expect(boostedVolume(0.8), isNull);
  });
}
