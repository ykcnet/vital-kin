import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// 備份檔加解密：PBKDF2-HMAC-SHA256 衍生金鑰後以 AES-256-GCM 加密。
///
/// 檔案格式：`VKB1` + salt(16) + nonce(12) + tag(16) + ciphertext。
class BackupCrypto {
  static const int _iterations = 120000;
  static const int _saltLength = 16;
  static const int _nonceLength = 12;
  static const int _macLength = 16;
  static const List<int> _magic = <int>[0x56, 0x4b, 0x42, 0x31];

  static Future<Uint8List> encrypt({
    required List<int> plain,
    required String password,
  }) async {
    final random = Random.secure();
    final salt = List<int>.generate(_saltLength, (_) => random.nextInt(256));
    final nonce = List<int>.generate(_nonceLength, (_) => random.nextInt(256));
    final key = await _deriveKey(password, salt);
    final box = await AesGcm.with256bits().encrypt(
      plain,
      secretKey: key,
      nonce: nonce,
    );

    return Uint8List.fromList(<int>[
      ..._magic,
      ...salt,
      ...nonce,
      ...box.mac.bytes,
      ...box.cipherText,
    ]);
  }

  static Future<Uint8List> decrypt({
    required List<int> data,
    required String password,
  }) async {
    final headerLength = _magic.length + _saltLength + _nonceLength + _macLength;
    if (data.length <= headerLength) {
      throw const FormatException('不是有效的 VitalKin 備份檔');
    }
    for (var i = 0; i < _magic.length; i++) {
      if (data[i] != _magic[i]) {
        throw const FormatException('不是有效的 VitalKin 備份檔');
      }
    }

    var offset = _magic.length;
    final salt = data.sublist(offset, offset += _saltLength);
    final nonce = data.sublist(offset, offset += _nonceLength);
    final mac = data.sublist(offset, offset += _macLength);
    final cipherText = data.sublist(offset);

    final key = await _deriveKey(password, salt);
    try {
      final clear = await AesGcm.with256bits().decrypt(
        SecretBox(cipherText, nonce: nonce, mac: Mac(mac)),
        secretKey: key,
      );
      return Uint8List.fromList(clear);
    } on SecretBoxAuthenticationError {
      throw const FormatException('密碼錯誤或備份檔已損毀');
    }
  }

  static Future<SecretKey> _deriveKey(String password, List<int> salt) {
    return Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: _iterations,
      bits: 256,
    ).deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );
  }
}
