import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/news_item.dart';

/// 按需全文翻译：使用免费翻译接口（MyMemory，支持跨域、无需密钥），
/// 翻译结果写入云端缓存，换设备打开秒显。
/// 免费接口有单次 500 字符与每日额度限制，长文采用分块翻译并有截断提示。
class Translator {
  static const int _chunkSize = 450;
  static const int _maxChunks = 10;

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
    for (final chunk in chunks.take(_maxChunks)) {
      translated.add(await _myMemory(chunk));
    }
    var result = translated.join('\n\n');
    if (chunks.length > _maxChunks) {
      result += '\n\n……（文章较长，其余部分请点击下方"查看原文"阅读）';
    }
    await _saveCache(item.id, result);
    return result;
  }

  static Future<String> _myMemory(String text) async {
    final uri = Uri.parse('https://api.mymemory.translated.net/get')
        .replace(queryParameters: {'q': text, 'langpair': 'en|zh-CN'});
    final res = await http.get(uri).timeout(const Duration(seconds: 45));
    if (res.statusCode != 200) {
      throw Exception('翻译服务繁忙（HTTP ${res.statusCode}），请稍后再试');
    }
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (data['quotaFinished'] == true) {
      throw Exception('今日免费翻译额度已用完，明天自动恢复（可先看中文摘要）');
    }
    final translated = (data['responseData'] as Map<String, dynamic>?)?['translatedText']
            as String? ??
        '';
    if (translated.isEmpty) throw Exception('翻译结果为空，请稍后再试');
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
