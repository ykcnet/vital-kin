import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

/// 把既有的明文 SQLite 轉成加密檔（SQLite3MultipleCiphers）。
///
/// 已是加密或檔案不存在時不做任何事。
Future<void> encryptExistingDatabase({
  required File file,
  required String key,
}) async {
  if (!await file.exists()) return;
  if (!await _isPlaintext(file)) return;

  final tmp = File('${file.path}.migrating');
  if (await tmp.exists()) await tmp.delete();

  final plain = sqlite3.open(file.path);
  try {
    plain.execute("VACUUM INTO '${_escape(tmp.path)}';");
  } finally {
    plain.close();
  }

  final encrypted = sqlite3.open(tmp.path);
  try {
    encrypted.execute("PRAGMA rekey = '${_escape(key)}';");
  } finally {
    encrypted.close();
  }

  await file.delete();
  await tmp.rename(file.path);
}

Future<bool> _isPlaintext(File file) async {
  try {
    final db = sqlite3.open(file.path);
    try {
      db.select('SELECT count(*) FROM sqlite_master;');
    } finally {
      db.close();
    }
    return true;
  } on SqliteException {
    return false;
  }
}

String _escape(String value) => value.replaceAll("'", "''");
