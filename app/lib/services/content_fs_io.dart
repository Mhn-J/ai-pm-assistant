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
Future<bool> downloadAndInstallApk(String url) async {
  try {
    final res = await http
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 300));
    if (res.statusCode != 200) return false;
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}${Platform.pathSeparator}ai-pm-assistant-update.apk';
    await File(path).writeAsBytes(res.bodyBytes);
    final r = await OpenFilex.open(
        path,
        type: 'application/vnd.android.package-archive');
    return r.type == ResultType.done;
  } catch (_) {
    return false;
  }
}
