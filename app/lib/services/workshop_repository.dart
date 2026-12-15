import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../models/project.dart';
import 'learning_repository.dart';

/// 实战工作坊仓库：作业存取 + DeepSeek AI 批改。
class WorkshopRepository {
  static final SupabaseClient _client = Supabase.instance.client;
  static bool get _configured => AppConfig.isConfigured;
  static String get _userId =>
      _configured ? (_client.auth.currentUser?.id ?? '') : '';

  // 演示模式内存态
  static final Map<String, Assignment> _demo = {};

  static Future<List<Assignment>> list() async {
    if (!_configured) return _demo.values.toList();
    final uid = _userId;
    if (uid.isEmpty) return [];
    try {
      final rows = await _client
          .from('assignments')
          .select()
          .eq('user_id', uid)
          .order('updated_at', ascending: false);
      return (rows as List<dynamic>)
          .map((r) => Assignment.fromJson((r as Map).cast<String, dynamic>()))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<Assignment?> findByProject(String projectId) async {
    final all = await list();
    for (final a in all) {
      if (a.projectId == projectId) return a;
    }
    return null;
  }

  static Future<void> saveDraft(String projectId, String content) async {
    if (!_configured) {
      _demo[projectId] = Assignment(
        id: 'demo-$projectId',
        projectId: projectId,
        content: content,
        status: 'draft',
      );
      return;
    }
    final uid = _userId;
    if (uid.isEmpty) return;
    try {
      final existing = await _client
          .from('assignments')
          .select('id')
          .eq('user_id', uid)
          .eq('project_id', projectId)
          .maybeSingle();
      if (existing != null) {
        await _client
            .from('assignments')
            .update({'content': content})
            .eq('id', (existing as Map)['id']);
      } else {
        await _client.from('assignments').insert({
          'user_id': uid,
          'project_id': projectId,
          'content': content,
          'status': 'draft',
        });
      }
    } catch (_) {
      // 表不存在时静默降级
    }
  }

  static Future<void> saveGrade(
      String projectId, String content, String score, String feedback) async {
    if (!_configured) {
      _demo[projectId] = Assignment(
        id: 'demo-$projectId',
        projectId: projectId,
        content: content,
        status: 'graded',
        aiScore: score,
        aiFeedback: feedback,
      );
      return;
    }
    final uid = _userId;
    if (uid.isEmpty) return;
    try {
      final existing = await _client
          .from('assignments')
          .select('id')
          .eq('user_id', uid)
          .eq('project_id', projectId)
          .maybeSingle();
      final data = {
        'content': content,
        'status': 'graded',
        'ai_score': score,
        'ai_feedback': feedback,
      };
      if (existing != null) {
        await _client
            .from('assignments')
            .update(data)
            .eq('id', (existing as Map)['id']);
      } else {
        await _client.from('assignments').insert({
          'user_id': uid,
          'project_id': projectId,
          ...data,
        });
      }
    } catch (_) {
      // 静默降级
    }
  }

  /// 调用 DeepSeek 对作业打分批改，返回格式化文本。
  static Future<String> gradeWithAI(
      WorkshopProject project, String content) async {
    final settings = await LearningRepository.settings();
    final key = settings['deepseek_key'] as String? ?? '';
    if (key.trim().isEmpty) {
      throw Exception('请先在「我的 → 学习设置」填写 DeepSeek API Key');
    }
    final res = await http
        .post(
          Uri.parse('https://api.deepseek.com/chat/completions'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${key.trim()}',
          },
          body: jsonEncode({
            'model': 'deepseek-chat',
            'temperature': 0.4,
            'messages': [
              {
                'role': 'system',
                'content': '你是资深 AI 产品经理导师，负责批改学员作业。'
                    '评分标准：${project.rubric} '
                    '只输出一个 JSON 对象，不要任何其他文字，格式：'
                    '{"total": 总分数字1-10, "dims": [{"name":"维度名","score":数字}], "comment": "总体评价100字内", "suggestions": ["建议1","建议2","建议3"]}',
              },
              {
                'role': 'user',
                'content': '作业题目：${project.title}\n\n学员作业内容：\n$content',
              },
            ],
          }),
        )
        .timeout(const Duration(seconds: 120));
    if (res.statusCode != 200) {
      throw Exception('AI 批改服务返回错误（HTTP ${res.statusCode}），请检查 Key 是否有效');
    }
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final raw = ((data['choices'] as List?)?.first
            as Map<String, dynamic>?)?['message']?['content'] as String? ??
        '';
    return _format(raw);
  }

  static String _format(String raw) {
    try {
      final cleaned = raw
          .trim()
          .replaceFirst(RegExp(r'^```(json)?'), '')
          .replaceFirst(RegExp(r'```$'), '')
          .trim();
      final j = jsonDecode(cleaned) as Map<String, dynamic>;
      final buf = StringBuffer();
      buf.writeln('总分：${j['total']} / 10');
      final dims = (j['dims'] as List?) ?? const [];
      for (final d in dims) {
        buf.writeln(
            '· ${(d as Map)['name']}：${d['score']} 分');
      }
      buf.writeln('');
      buf.writeln('【总体评价】${j['comment'] ?? ''}');
      final sugs = (j['suggestions'] as List?) ?? const [];
      if (sugs.isNotEmpty) {
        buf.writeln('');
        buf.writeln('【修改建议】');
        for (var i = 0; i < sugs.length; i++) {
          buf.writeln('${i + 1}. ${sugs[i]}');
        }
      }
      return buf.toString().trim();
    } catch (_) {
      return raw;
    }
  }
}
