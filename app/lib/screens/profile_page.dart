import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../services/news_repository.dart';

/// 我的页：账号信息、同步说明、退出登录。
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String _displayName = '';
  bool _loaded = false;
  bool _editing = false;
  final _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final name = await NewsRepository.fetchDisplayName();
    if (mounted) {
      setState(() {
        _displayName = name;
        _loaded = true;
      });
    }
  }

  Future<void> _saveName() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    await NewsRepository.updateDisplayName(name);
    if (!mounted) return;
    setState(() {
      _displayName = name;
      _editing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = AppConfig.isConfigured
        ? Supabase.instance.client.auth.currentUser
        : null;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        CircleAvatar(
          radius: 36,
          child: Icon(Icons.person, size: 40, color: theme.colorScheme.primary),
        ),
        const SizedBox(height: 12),
        Center(child: Text(_loaded ? _displayName : '…', style: theme.textTheme.titleLarge)),
        Center(
          child: Text(
            user?.email ?? '',
            style:
                theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: _editing
                ? Column(
                    children: [
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                            labelText: '昵称', border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          FilledButton(
                              onPressed: _saveName, child: const Text('保存')),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () => setState(() => _editing = false),
                            child: const Text('取消'),
                          ),
                        ],
                      ),
                    ],
                  )
                : Row(
                    children: [
                      const Icon(Icons.badge_outlined),
                      const SizedBox(width: 8),
                      const Text('昵称'),
                      const Spacer(),
                      Text(
                        _displayName,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: theme.colorScheme.outline),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () {
                          _nameController.text = _displayName;
                          setState(() => _editing = true);
                        },
                      ),
                    ],
                  ),
          ),
        ),
        const Card(
          child: Column(
            children: [
              ListTile(
                leading: Icon(Icons.cloud_done_outlined),
                title: Text('数据云端同步'),
                subtitle: Text('学习进度、收藏与已读状态在手机 / 电脑 / 网页间自动同步'),
              ),
              ListTile(
                leading: Icon(Icons.auto_awesome_outlined),
                title: Text('资讯每日自动更新'),
                subtitle: Text('每天上午自动抓取行业资讯，英文内容自动翻译'),
              ),
              ListTile(
                leading: Icon(Icons.school_outlined),
                title: Text('学习中心即将上线'),
                subtitle: Text('第 2 期将上线 AI 产品经理系统课程（7 大模块）'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (AppConfig.isConfigured)
          OutlinedButton(
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
            },
            child: const Text('退出登录'),
          ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            'AI 产品经理学习助手 v0.1.0 · 第 1 期',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.outline),
          ),
        ),
      ],
    );
  }
}
