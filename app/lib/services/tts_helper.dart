import 'package:flutter_tts/flutter_tts.dart';

/// 术语朗读：系统语音引擎（免费离线，零成本）。
class TtsHelper {
  static final FlutterTts _tts = FlutterTts();
  static bool _inited = false;

  static Future<void> speak(String word) async {
    try {
      if (!_inited) {
        await _tts.setLanguage(word.contains(RegExp(r'[A-Za-z]'))
            ? 'en-US'
            : 'zh-CN');
        await _tts.setSpeechRate(0.5);
        _inited = true;
      } else {
        await _tts.setLanguage(word.contains(RegExp(r'[A-Za-z]'))
            ? 'en-US'
            : 'zh-CN');
      }
      await _tts.stop();
      await _tts.speak(word);
    } catch (_) {
      // 无声卡/引擎时静默
    }
  }
}
