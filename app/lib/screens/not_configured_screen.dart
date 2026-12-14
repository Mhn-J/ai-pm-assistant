import 'package:flutter/material.dart';

/// 本地预览模式占位页：正式安装包会在构建时注入云端连接参数。
class NotConfiguredScreen extends StatelessWidget {
  const NotConfiguredScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off,
                  size: 64, color: theme.colorScheme.outline),
              const SizedBox(height: 16),
              const Text(
                '本地预览模式',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              const Text(
                '尚未注入云端连接参数（SUPABASE_URL / SUPABASE_ANON_KEY）。\n正式安装包会由云端自动构建并注入。',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
