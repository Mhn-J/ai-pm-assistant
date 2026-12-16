import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 显示设置：字号倍率（全局实时生效）。
class AppSettings {
  static final ValueNotifier<double> fontSize = ValueNotifier<double>(1.0);
  static const String _key = 'font_scale';

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      fontSize.value = prefs.getDouble(_key) ?? 1.0;
    } catch (_) {}
  }

  static Future<void> setFontScale(double v) async {
    fontSize.value = v;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_key, v);
    } catch (_) {}
  }
}
