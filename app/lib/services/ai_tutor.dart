import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/lesson.dart';
import 'learning_repository.dart';

/// AI 导师：基于课程内容的随课问答（DeepSeek，按量计费极低）。
class AiTutor {
  static Future<String> ask({
    required Lesson lesson,
    required String question,
  }) async {
    final settings = await LearningRepository.settings();
    final key = settings['deepseek_key'] as String? ?? '';
    if (key.trim().isEmpty) {
      throw Exception('请先在「我的 → 学习设置」填写 DeepSeek API Key');
    }
    // 课程上下文：标题 + 导入 + 要点 + 术语（截断控制 token）
    final ctx = StringBuffer()
      ..writeln('课程：${lesson.id} ${lesson.title}')
      ..writeln('简介：${lesson.intro}')
      ..writeln('要点：${lesson.keyPoints.join('；')}')
      ..writeln('术语：${lesson.terms.join('、')}');
    final res = await http
        .post(
          Uri.parse('https://api.deepseek.com/chat/completions'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${key.trim()}',
          },
          body: jsonEncode({
            'model': 'deepseek-chat',
            'temperature': 0.5,
            'messages': [
              {
                'role': 'system',
                'content': '你是「AI 产品经理学习助手」的随课导师，'
                    '面向零基础学员，用大白话+类比解答问题，回答控制在 300 字内。'
                    '以下是本节课内容背景：\n${ctx.toString()}',
              },
              {'role': 'user', 'content': question},
            ],
          }),
        )
        .timeout(const Duration(seconds: 90));
    if (res.statusCode != 200) {
      throw Exception('AI 导师返回错误（HTTP ${res.statusCode}），请检查 Key 与余额');
    }
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final raw = ((data['choices'] as List?)?.first
            as Map<String, dynamic>?)?['message']?['content'] as String? ??
        '';
    return raw.trim();
  }
}
