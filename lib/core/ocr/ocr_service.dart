import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;

/// OCR 失敗時給使用者看的短訊息（細節只寫 log，不塞進 SnackBar）。
class OcrException implements Exception {
  const OcrException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// ML Kit 文字辨識（F-13）；僅 Android 提供。
class OcrService {
  Future<String> recognize(String imagePath) async {
    final prepared = await _prepareImage(imagePath);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(
        InputImage.fromFilePath(prepared.path),
      );
      return result.text;
    } on Exception catch (error, stack) {
      debugPrint('OCR failed for $imagePath: $error\n$stack');
      throw const OcrException('無法辨識這張照片，請重拍或改用手動輸入');
    } finally {
      await recognizer.close();
      if (prepared.isTemporary) {
        try {
          await prepared.delete();
        } catch (_) {
          // 暫存檔清不掉不影響結果。
        }
      }
    }
  }

  /// 轉正並重新壓成 JPEG，避免 HEIC／EXIF 旋轉導致辨識失敗。
  Future<_PreparedImage> _prepareImage(String path) async {
    final source = File(path);
    try {
      final bytes = await source.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded != null) {
        final normalized = img.encodeJpg(img.bakeOrientation(decoded), quality: 90);
        final temp = File(
          '${Directory.systemTemp.path}/ocr_'
          '${DateTime.now().microsecondsSinceEpoch}.jpg',
        );
        await temp.writeAsBytes(normalized, flush: true);
        return _PreparedImage(temp, isTemporary: true);
      }
    } catch (error, stack) {
      debugPrint('OCR image preparation failed: $error\n$stack');
    }
    return _PreparedImage(source, isTemporary: false);
  }
}

class _PreparedImage {
  const _PreparedImage(this.file, {required this.isTemporary});

  final File file;
  final bool isTemporary;

  String get path => file.path;

  Future<void> delete() => file.delete();
}
