import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'services/app_settings.dart';
import 'services/content_loader.dart';
import 'services/content_updater.dart';
import 'services/learning_state.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (AppConfig.isConfigured) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
  }
  // 恢复本地缓存内容，并后台检查内容热更新
  await ContentUpdater.restoreRoot();
  if (AppConfig.isConfigured) {
    ContentUpdater.checkAndUpdate().then((updated) {
      if (updated) ContentLoader.resetCache();
    });
  }
  // 预加载全局学习状态与显示设置
  LearningState.instance.init();
  await AppSettings.load();
  runApp(const AiPmApp());
  // 启动后自动检查新版本并提醒
  if (AppConfig.isConfigured) {
    _autoCheckAppUpdate();
  }
}

Future<void> _autoCheckAppUpdate() async {
  try {
    await Future<void>.delayed(const Duration(seconds: 6));
    final m = await ContentUpdater.manifest();
    if (m == null) return;
    final info = await PackageInfo.fromPlatform();
    final remote = m['appVersion'] as String? ?? '';
    final ignored = await ContentUpdater.ignoredVersion();
    if (remote.isNotEmpty && remote != info.version && ignored != remote) {
      final ctx = navigatorKey.currentContext;
      if (ctx != null) ContentUpdater.promptUpdate(ctx);
    }
  } catch (_) {
    // 静默
  }
}

class AiPmApp extends StatelessWidget {
  const AiPmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: AppSettings.fontSize,
      builder: (context, scale, _) {
        return MaterialApp(
          title: 'AI 产品经理学习助手',
          debugShowCheckedModeBanner: false,
          navigatorKey: navigatorKey,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF4F6DF5),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF4F6DF5),
        brightness: Brightness.dark,
      ),
          themeMode: ThemeMode.system,
          home: const AuthGate(),
        );
      },
    );
  }
}

/// 登录状态门：未登录显示登录页，已登录进入主界面。
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    // 未配置云端时进入演示模式：展示示例资讯，便于预览界面
    if (!AppConfig.isConfigured) return const HomeShell();
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = snapshot.hasData ? snapshot.data!.session : null;
        return session == null ? const AuthScreen() : const HomeShell();
      },
    );
  }
}
