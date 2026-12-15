import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import 'content_fs_stub.dart' if (dart.library.io) 'content_fs_io.dart' as fs;

/// 内容热更新：课程内容包托管在 Supabase 公共存储，
/// App 启动时检查新版本，自动下载并解压到本地，无需重装。
class ContentUpdater {
  static const String _versionKey = 'content_version';
  static String? _contentRoot;

  static String? get contentRoot => _contentRoot;

  static Uri get manifestUrl => Uri.parse(
      '${AppConfig.supabaseUrl}/storage/v1/object/public/content/version.json');

  static Uri get packUrl => Uri.parse(
      '${AppConfig.supabaseUrl}/storage/v1/object/public/content/content.zip');

  /// 内容文件加载：优先用已下载的新版内容，缺失则回退到内置资源。
  static Future<String> loadContent(
      String relPath, Future<String> Function() fallback) {
    final root = _contentRoot;
    if (root == null) return fallback();
    return fs.tryRead(root, relPath).then((s) {
      return s ?? fallback();
    });
  }

  /// 本地已缓存的内容版本号。
  static Future<int> localVersion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_versionKey) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// 云端内容版本号（网络失败返回 0）。
  static Future<int> remoteVersion() async {
    try {
      final res = await http
          .get(manifestUrl)
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return 0;
      final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return (j['version'] as num?)?.toInt() ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// 拉取云端版本清单（用于「我的」页展示）。
  static Future<Map<String, dynamic>?> manifest() async {
    try {
      final res = await http
          .get(manifestUrl)
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return null;
      return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// 检查并应用内容更新。返回是否发生了更新。
  static Future<bool> checkAndUpdate() async {
    try {
      final remote = await remoteVersion();
      final local = await localVersion();
      if (remote <= local) return false;

      final res = await http.get(packUrl).timeout(const Duration(seconds: 90));
      if (res.statusCode != 200) return false;

      final archive = ZipDecoder().decodeBytes(res.bodyBytes);
      final files = <String, List<int>>{};
      for (final f in archive.files) {
        if (f.isFile && f.name.endsWith('.json')) {
          files[f.name] = f.content as List<int>;
        }
      }
      if (files.isEmpty) return false;

      final root = await fs.writeAll(files);
      if (root != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(_versionKey, remote);
        _contentRoot = root;
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// App 启动时恢复已缓存内容目录。
  static Future<void> restoreRoot() async {
    _contentRoot = await fs.restoreRoot();
  }

  /// 安卓：应用内下载并安装最新 APK（其他平台返回 false）。
  static Future<bool> downloadAndInstallApk(String url) {
    return fs.downloadAndInstallApk(url);
  }
}
