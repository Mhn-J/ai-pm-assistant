// 桌面/移动端文件实现（dart:io）
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

Future<String?> tryRead(String root, String relPath) async {
  try {
    final f = File(
        '$root${Platform.pathSeparator}${relPath.replaceAll('/', Platform.pathSeparator)}');
    if (f.existsSync()) return await f.readAsString();
  } catch (_) {}
  return null;
}

Future<String?> writeAll(Map<String, List<int>> files) async {
  try {
    final dir = await getApplicationDocumentsDirectory();
    final root = '${dir.path}${Platform.pathSeparator}content';
    final rootDir = Directory(root);
    if (rootDir.existsSync()) rootDir.deleteSync(recursive: true);
    rootDir.createSync(recursive: true);
    for (final entry in files.entries) {
      final f = File(
          '$root${Platform.pathSeparator}${entry.key.replaceAll('/', Platform.pathSeparator)}');
      f.parent.createSync(recursive: true);
      f.writeAsBytesSync(entry.value);
    }
    return root;
  } catch (_) {
    return null;
  }
}

Future<String?> restoreRoot() async {
  try {
    final dir = await getApplicationDocumentsDirectory();
    final root = '${dir.path}${Platform.pathSeparator}content';
    final lessonsDir =
        Directory('$root${Platform.pathSeparator}lessons');
    if (lessonsDir.existsSync()) return root;
  } catch (_) {}
  return null;
}

/// 下载最新 APK 并唤起系统安装（仅安卓）。
/// 返回 'ok' 表示已唤起安装；否则返回错误说明文字。
Future<String> downloadAndInstallApk(
    String url, void Function(double) onProgress) async {
  try {
    final client = http.Client();
    final req = http.Request('GET', Uri.parse(url));
    final res = await client.send(req).timeout(const Duration(seconds: 30));
    if (res.statusCode != 200) {
      client.close();
      return '下载失败（HTTP ${res.statusCode}）';
    }
    final total = res.contentLength ?? 0;
    var received = 0;
    final bytes = <int>[];
    await for (final chunk in res.stream) {
      bytes.addAll(chunk);
      received += chunk.length;
      if (total > 0) onProgress(received / total);
    }
    client.close();
    if (bytes.isEmpty) return '下载内容为空';
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}${Platform.pathSeparator}ai-pm-assistant-update.apk';
    await File(path).writeAsBytes(bytes);
    final r = await OpenFilex.open(
        path,
        type: 'application/vnd.android.package-archive');
    if (r.type == ResultType.done) return 'ok';
    return '无法唤起安装：${r.message}';
  } catch (e) {
    return '下载或安装出错：$e';
  }
}
