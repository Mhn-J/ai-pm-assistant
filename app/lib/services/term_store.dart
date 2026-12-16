import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// 术语学习状态（本地存储）：收藏 + 掌握度。
class TermStore {
  static const String _key = 'term_state';

  static Future<Map<String, dynamic>> _all() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return {};
    try {
      return (jsonDecode(raw) as Map).cast<String, dynamic>();
    } catch (_) {
      return {};
    }
  }

  /// 掌握度：0=未学 1=模糊 2=已掌握
  static Future<int> masteryOf(String id) async {
    final all = await _all();
    return ((all[id] as Map?)?['m'] as num?)?.toInt() ?? 0;
  }

  static Future<bool> isFavorite(String id) async {
    final all = await _all();
    return (all[id] as Map?)?['f'] == true;
  }

  static Future<void> setMastery(String id, int m) async {
    final all = await _all();
    final cur = (all[id] as Map?)?.cast<String, dynamic>() ?? {};
    cur['m'] = m;
    all[id] = cur;
    await _save(all);
  }

  static Future<void> toggleFavorite(String id) async {
    final all = await _all();
    final cur = (all[id] as Map?)?.cast<String, dynamic>() ?? {};
    cur['f'] = !(cur['f'] == true);
    all[id] = cur;
    await _save(all);
  }

  /// 需要复习的词（模糊/未学的收藏词）
  static Future<Set<String>> reviewIds() async {
    final all = await _all();
    return all.entries
        .where((e) =>
            (e.value['f'] == true) && ((e.value['m'] ?? 0) < 2))
        .map((e) => e.key)
        .toSet();
  }

  static Future<void> _save(Map<String, dynamic> all) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(all));
  }
}
