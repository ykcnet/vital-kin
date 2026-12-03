import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:vital_kin/core/database/encrypt_database.dart';

void main() {
  test('既有明文資料庫會轉成加密，且需要金鑰才能讀取', () async {
    final directory = await Directory.systemTemp.createTemp('vk_enc');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/test.sqlite');

    final plain = sqlite3.open(file.path);
    plain.execute('CREATE TABLE t (v TEXT);');
    plain.execute("INSERT INTO t VALUES ('hi');");
    plain.close();

    await encryptExistingDatabase(file: file, key: "s3cret'key");

    var rejectedWithoutKey = false;
    final raw = sqlite3.open(file.path);
    try {
      raw.select('SELECT * FROM t;');
    } on SqliteException {
      rejectedWithoutKey = true;
    } finally {
      raw.close();
    }
    expect(rejectedWithoutKey, isTrue);

    final encrypted = sqlite3.open(file.path);
    encrypted.execute("PRAGMA key = 's3cret''key';");
    final rows = encrypted.select('SELECT * FROM t;');
    expect(rows.single['v'], 'hi');
    encrypted.close();
  });
}
