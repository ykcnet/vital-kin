import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/core/backup/backup_crypto.dart';

void main() {
  test('加密後可解密回原始內容', () async {
    final plain = utf8.encode('{"hello":"world"}');
    final encrypted = await BackupCrypto.encrypt(
      plain: plain,
      password: 'password123',
    );

    expect(latin1.decode(encrypted), isNot(contains('hello')));
    final decrypted = await BackupCrypto.decrypt(
      data: encrypted,
      password: 'password123',
    );
    expect(utf8.decode(decrypted), '{"hello":"world"}');
  });

  test('密碼錯誤或內容被竄改會失敗', () async {
    final encrypted = await BackupCrypto.encrypt(
      plain: utf8.encode('secret'),
      password: 'password123',
    );

    await expectLater(
      BackupCrypto.decrypt(data: encrypted, password: 'wrong-password'),
      throwsA(isA<FormatException>()),
    );

    encrypted[encrypted.length - 1] ^= 0xFF;
    await expectLater(
      BackupCrypto.decrypt(data: encrypted, password: 'password123'),
      throwsA(isA<FormatException>()),
    );
  });
}
