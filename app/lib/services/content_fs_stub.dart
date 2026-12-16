// 网页端占位实现：内容更新随网页部署自动生效，无需本地文件。
Future<String?> tryRead(String root, String relPath) async => null;

Future<String?> writeAll(Map<String, List<int>> files) async => null;

Future<String?> restoreRoot() async => null;

Future<String> downloadAndInstallApk(
        String url, void Function(double) onProgress) async =>
    '当前平台不支持应用内安装，请用浏览器下载';
