import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// 語音辨識封裝；僅 Android 使用。
class SpeechService {
  final SpeechToText _speech = SpeechToText();
  bool _ready = false;

  bool get isListening => _speech.isListening;

  Future<bool> init({ValueChanged<String>? onStatus}) async {
    if (_ready) return true;
    _ready = await _speech.initialize(onStatus: onStatus);
    return _ready;
  }

  Future<void> listen({
    required ValueChanged<String> onResult,
    ValueChanged<String>? onStatus,
  }) async {
    if (!await init(onStatus: onStatus)) {
      throw StateError('語音辨識不可用，請確認麥克風權限');
    }
    await _speech.listen(
      onResult: (result) => onResult(result.recognizedWords),
      listenOptions: SpeechListenOptions(
        localeId: 'zh_TW',
        listenFor: const Duration(seconds: 15),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        cancelOnError: true,
      ),
    );
  }

  Future<void> stop() => _speech.stop();
}
