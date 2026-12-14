import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/news_item.dart';

/// 按需全文翻译：优先使用免费翻译接口（零成本），
/// 翻译结果写入云端缓存，换设备打开秒显。
class Translator {
  static const int _chunkSize = 4000;

  /// 翻译整篇原文并缓存到云端。
  static Future<String> translateFullText(NewsItem item) async {
    final cached = item.fullTextZh;
    if (cached != null && cached.trim().isNotEmpty) return cached;

    final src = (item.fullTextEn != null && item.fullTextEn!.trim().isNotEmpty)
        ? item.fullTextEn!
        : item.summary;
    if (src.trim().isEmpty) throw Exception('暂无可翻译的原文内容');

    final chunks = <String>[];
    for (var i = 0; i < src.length; i += _chunkSize) {
      final end = (i + _chunkSize > src.length) ? src.length : i + _chunkSize;
      chunks.add(src.substring(i, end));
    }

    final translated = <String>[];
    for (final chunk in chunks) {
      translated.add(await _translateChunk(chunk));
    }
    final result = translated.join('\n\n');
    await _saveCache(item.id, result);
    return result;
  }

  static Future<String> _translateChunk(String text) async {
    // 短文本走两个免费源兜底；长文本仅 LibreTranslate（MyMemory 限制 500 字符）。
    if (text.length <= 450) {
      try {
        return await _libreTranslate(text);
      } catch (_) {
        return _myMemory(text);
      }
    }
    return _libreTranslate(text);
  }

  static Future<String> _libreTranslate(String text) async {
    final urls = [
      'https://translate.argosopentech.com/translate',
      'https://libretranslate.com/translate',
    ];
    Object? lastError;
    for (final url in urls) {
      try {
        final res = await http
            .post(
              Uri.parse(url),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(
                  {'q': text, 'source': 'en', 'target': 'zh', 'format': 'text'}),
            )
            .timeout(const Duration(seconds: 45));
        if (res.statusCode != 200) {
          throw Exception('HTTP ${res.statusCode}');
        }
        final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final out = (data['translatedText'] as String? ?? '').trim();
        if (out.isEmpty) throw Exception('翻译结果为空');
        return out;
      } catch (e) {
        lastError = e;
      }
    }
    throw Exception('LibreTranslate 不可用: $lastError');
  }

  static Future<String> _myMemory(String text) async {
    final uri = Uri.parse('https://api.mymemory.translated.net/get')
        .replace(queryParameters: {'q': text, 'langpair': 'en|zh-CN'});
    final res =
        await http.get(uri).timeout(const Duration(seconds: 45));
    if (res.statusCode != 200) throw Exception('MyMemory HTTP ${res.statusCode}');
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final translated = (data['responseData'] as Map<String, dynamic>?)?['translatedText']
            as String? ??
        '';
    if (translated.isEmpty) throw Exception('MyMemory 返回为空');
    return translated.trim();
  }

  static Future<void> _saveCache(String newsId, String text) async {
    try {
      await Supabase.instance.client
          .from('news_items')
          .update({'full_text_zh': text})
          .eq('id', newsId);
    } catch (_) {
      // 缓存失败不影响本次展示
    }
  }
}
