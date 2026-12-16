import 'package:flutter_tts/flutter_tts.dart';

/// 术语朗读：智能判断哪些该读、读什么（系统语音引擎，免费离线）。
/// 规则：纯中文不读；无意义的字母组合（abc/bba/acc 等）不读；
/// 中英混合只朗读其中有意义的英文单词。
class TtsHelper {
  static final FlutterTts _tts = FlutterTts();
  static bool _inited = false;

  /// 常见专业缩写白名单（这些要读）。
  static const Set<String> _whitelist = {
    'RAG', 'PRD', 'SQL', 'MVP', 'API', 'AIGC', 'LLM', 'GPU', 'CPU', 'MCP',
    'OKR', 'KPI', 'LTV', 'CAC', 'DAU', 'MAU', 'JD', 'PMF', 'NPS', 'ARR',
    'MOE', 'SFT', 'RLHF', 'DPO', 'ASR', 'TTS', 'CNN', 'RNN', 'GAN', 'AB',
    'GPT', 'CV', 'NLP', 'OCR', 'SOP', 'ROI', 'C端', 'B端', 'AGI', 'KOL',
    'UX', 'UI', 'AAR', 'AARRR',
  };

  /// 返回需要朗读的文本；返回 null 表示不需要朗读。
  static String? speakable(String word) {
    final tokens = RegExp(r'[A-Za-z]+').allMatches(word).map((m) => m.group(0)!).toList();
    if (tokens.isEmpty) return null;
    final meaningful = tokens.where(_isMeaningful).toList();
    if (meaningful.isEmpty) return null;
    return meaningful.join(' ');
  }

  static bool _isMeaningful(String t) {
    final s = t.toLowerCase();
    if (s == 'ai') return false; // 单独的 AI 不读（如「AI 办公」）
    if (_whitelist.contains(t.toUpperCase())) return true;
    if (t.length >= 4) return true; // 正常英文单词
    if (t.length == 3) {
      final hasVowel = s.contains(RegExp(r'[aeiou]'));
      final allSame = s.split('').toSet().length == 1;
      final asc = s.codeUnitAt(1) - s.codeUnitAt(0) == 1 &&
          s.codeUnitAt(2) - s.codeUnitAt(1) == 1;
      if (hasVowel && !allSame && !asc) return true;
    }
    return false;
  }

  static Future<void> speak(String text) async {
    try {
      final lang = text.contains(RegExp(r'[A-Za-z]')) ? 'en-US' : 'zh-CN';
      if (!_inited) {
        await _tts.setLanguage(lang);
        await _tts.setSpeechRate(0.5);
        _inited = true;
      } else {
        await _tts.setLanguage(lang);
      }
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {
      // 无声卡/引擎时静默
    }
  }
}
