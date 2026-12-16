import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';

/// 学习进度仓库：课程完成、打卡、用户设置（云端同步，演示模式用内存态）。
class LearningRepository {
  static final SupabaseClient _client = Supabase.instance.client;
  static bool get _configured => AppConfig.isConfigured;
  static String get _userId =>
      _configured ? (_client.auth.currentUser?.id ?? '') : '';

  // 演示模式内存态
  static final Set<String> _demoCompleted = {};
  static final Set<String> _demoCheckins = {};

  static Future<Set<String>> completedLessons() async {
    if (!_configured) return _demoCompleted;
    final uid = _userId;
    if (uid.isEmpty) return {};
    try {
      final rows = await _client
          .from('lesson_progress')
          .select('lesson_id')
          .eq('user_id', uid)
          .eq('completed', true);
      return (rows as List<dynamic>)
          .map((r) => (r as Map)['lesson_id'] as String)
          .toSet();
    } catch (_) {
      return {};
    }
  }

  static Future<void> markLessonDone(String lessonId) async {
    if (!_configured) {
      _demoCompleted.add(lessonId);
      return;
    }
    final uid = _userId;
    if (uid.isEmpty) return;
    try {
      await _client.from('lesson_progress').upsert(
          {'user_id': uid, 'lesson_id': lessonId, 'completed': true});
    } catch (_) {
      // 表不存在时静默降级，不影响学习
    }
  }

  static Future<void> checkIn(int minutes) async {
    if (!_configured) {
      _demoCheckins.add(_today());
      return;
    }
    final uid = _userId;
    if (uid.isEmpty) return;
    try {
      await _client.from('checkins').upsert(
          {'user_id': uid, 'check_date': _today(), 'minutes': minutes});
    } catch (_) {
      // 表不存在时静默降级
    }
  }

  static Future<Set<String>> checkinDates() async {
    if (!_configured) return _demoCheckins;
    final uid = _userId;
    if (uid.isEmpty) return {};
    try {
      final rows = await _client
          .from('checkins')
          .select('check_date')
          .eq('user_id', uid);
      return (rows as List<dynamic>)
          .map((r) => (r as Map)['check_date'] as String)
          .toSet();
    } catch (_) {
      return {};
    }
  }

  /// 由打卡日期集合计算连续打卡天数。
  static int streakOf(Set<String> dates) {
    var streak = 0;
    var d = DateTime.now();
    while (dates.contains(_fmt(d))) {
      streak++;
      d = d.subtract(const Duration(days: 1));
    }
    return streak;
  }

  static Future<Map<String, dynamic>> settings() async {
    const defaults = {'goal_tier': 'job', 'daily_minutes': 60, 'deepseek_key': ''};
    if (!_configured) return defaults;
    final uid = _userId;
    if (uid.isEmpty) return defaults;
    try {
      final row = await _client
          .from('user_settings')
          .select()
          .eq('user_id', uid)
          .maybeSingle();
      if (row == null) return defaults;
      return (row as Map).cast<String, dynamic>();
    } catch (_) {
      return defaults;
    }
  }

  static Future<void> saveSettings({
    String? goalTier,
    int? dailyMinutes,
    String? deepseekKey,
  }) async {
    if (!_configured) return;
    final uid = _userId;
    if (uid.isEmpty) return;
    final update = <String, dynamic>{'user_id': uid};
    if (goalTier != null) update['goal_tier'] = goalTier;
    if (dailyMinutes != null) update['daily_minutes'] = dailyMinutes;
    if (deepseekKey != null) update['deepseek_key'] = deepseekKey;
    try {
      await _client.from('user_settings').upsert(update);
    } catch (_) {
      // 表不存在时静默降级
    }
  }

  static Future<int> todayMinutes() async {
    if (!_configured) return 0;
    final uid = _userId;
    if (uid.isEmpty) return 0;
    try {
      final row = await _client
          .from('checkins')
          .select('minutes')
          .eq('user_id', uid)
          .eq('check_date', _today())
          .maybeSingle();
      return ((row as Map?)?['minutes'] as num?)?.toInt() ?? 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> addMinutesToToday(int minutes) async {
    if (!_configured) return;
    final uid = _userId;
    if (uid.isEmpty) return;
    try {
      final current = await todayMinutes();
      await _client.from('checkins').upsert(
          {'user_id': uid, 'check_date': _today(), 'minutes': current + minutes});
    } catch (_) {
      // 静默降级
    }
  }

  static Future<int> weekMinutes() async {
    if (!_configured) return 0;
    final uid = _userId;
    if (uid.isEmpty) return 0;
    try {
      final from = DateTime.now().subtract(const Duration(days: 7));
      final rows = await _client
          .from('checkins')
          .select('minutes')
          .eq('user_id', uid)
          .gte('check_date', _fmt(from));
      var sum = 0;
      for (final r in (rows as List<dynamic>)) {
        sum += ((r as Map)['minutes'] as num?)?.toInt() ?? 0;
      }
      return sum;
    } catch (_) {
      return 0;
    }
  }

  static String _today() => _fmt(DateTime.now());
  static String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
