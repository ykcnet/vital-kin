import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// ML Kit 文字辨識（F-13）；僅 Android 提供。
class OcrService {
  Future<String> recognize(String imagePath) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(
        InputImage.fromFilePath(imagePath),
      );
      return result.text;
    } finally {
      await recognizer.close();
    }
  }
}
