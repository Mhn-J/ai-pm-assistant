import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import 'content_fs_stub.dart' if (dart.library.io) 'content_fs_io.dart' as fs;

/// 内容热更新 + 应用版本更新。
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

  static Future<int> localVersion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_versionKey) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<int> remoteVersion() async {
    try {
      final res =
          await http.get(manifestUrl).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return 0;
      final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return (j['version'] as num?)?.toInt() ?? 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<Map<String, dynamic>?> manifest() async {
    try {
      final res =
          await http.get(manifestUrl).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return null;
      return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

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

  static Future<void> restoreRoot() async {
    _contentRoot = await fs.restoreRoot();
  }

  static const String _ignoreKey = 'ignore_app_version';

  static Future<String?> ignoredVersion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_ignoreKey);
    } catch (_) {
      return null;
    }
  }

  static Future<void> ignoreVersion(String v) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_ignoreKey, v);
    } catch (_) {}
  }

  static Future<String> downloadAndInstallApk(
      String url, void Function(double) onProgress) {
    return fs.downloadAndInstallApk(url, onProgress);
  }

  /// 弹出版本更新引导（更新中心按钮与启动自动检查共用）。
  static Future<void> promptUpdate(BuildContext context) async {
    final m = await manifest();
    if (!context.mounted) return;
    if (m == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('无法获取版本信息，请稍后再试')));
      return;
    }
    final remote = m['appVersion'] as String? ?? '';
    String? url;
    if (defaultTargetPlatform == TargetPlatform.android) {
      url = m['apkUrl'] as String?;
    } else if (defaultTargetPlatform == TargetPlatform.windows) {
      url = m['windowsUrl'] as String?;
    } else {
      url = AppConfig.webUrl;
    }
    if (url == null || url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('暂未发布新版本安装包，当前已是最新版')));
      return;
    }
    if (defaultTargetPlatform != TargetPlatform.android) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      return;
    }
    final notes = m['notes'] as String? ?? '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('发现新版本 v$remote'),
        content: SingleChildScrollView(
            child: Text(notes.isEmpty ? '包含性能优化与新功能' : notes,
                style: const TextStyle(height: 1.5))),
        actions: [
          TextButton(
              onPressed: () async {
                await ignoreVersion(remote);
                if (ctx.mounted) Navigator.of(ctx).pop(false);
              },
              child: const Text('稍后（不再提醒此版本）')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('立即更新')),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final progress = ValueNotifier<double>(0);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => ValueListenableBuilder<double>(
        valueListenable: progress,
        builder: (c, v, _) => AlertDialog(
          title: const Text('正在下载最新版本…'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LinearProgressIndicator(value: v),
              const SizedBox(height: 8),
              Text('${(v * 100).toStringAsFixed(0)}%'),
            ],
          ),
        ),
      ),
    );
    final result =
        await downloadAndInstallApk(url, (p) => progress.value = p);
    if (context.mounted) Navigator.of(context).pop(); // 关闭进度框
    if (result == 'ok') {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('下载完成！请在弹出的系统界面中点击「安装」')));
      }
    } else {
      if (!context.mounted) return;
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('更新未完成'),
          content: SingleChildScrollView(
              child: Text(result, style: const TextStyle(height: 1.5))),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: url!));
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('复制下载链接'),
            ),
            TextButton(
              onPressed: () async {
                await launchUrl(Uri.parse(url!),
                    mode: LaunchMode.externalApplication);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('用浏览器下载'),
            ),
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('关闭')),
          ],
        ),
      );
    }
  }
}
