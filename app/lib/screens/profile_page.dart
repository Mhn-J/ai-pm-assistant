import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../services/app_settings.dart';
import '../services/content_loader.dart';
import '../services/content_updater.dart';
import '../services/learning_repository.dart';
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
  String _goalTier = 'job';
  int _dailyMinutes = 60;
  String _deepseekKey = '';
  bool _savingSettings = false;
  String _appVersion = '';
  int _contentLocal = 0;
  Map<String, dynamic>? _manifest;
  bool _checking = false;
  final _nameController = TextEditingController();
  final _keyController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _load();
      final s = await LearningRepository.settings();
      if (mounted) {
        setState(() {
          _goalTier = s['goal_tier'] as String? ?? 'job';
          _dailyMinutes = (s['daily_minutes'] as num?)?.toInt() ?? 60;
          _deepseekKey = s['deepseek_key'] as String? ?? '';
        });
        _keyController.text = _deepseekKey;
      }
      // 版本与内容更新信息
      try {
        final info = await PackageInfo.fromPlatform();
        if (mounted) setState(() => _appVersion = info.version);
      } catch (_) {}
      final local = await ContentUpdater.localVersion();
      if (mounted) setState(() => _contentLocal = local);
      final manifest = await ContentUpdater.manifest();
      if (mounted) setState(() => _manifest = manifest);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _saveSettings() async {
    setState(() => _savingSettings = true);
    await LearningRepository.saveSettings(
      goalTier: _goalTier,
      dailyMinutes: _dailyMinutes,
      deepseekKey: _keyController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _savingSettings = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('学习设置已保存')));
  }

  Future<void> _checkContentUpdate() async {
    setState(() => _checking = true);
    final updated = await ContentUpdater.checkAndUpdate();
    ContentLoader.resetCache();
    final local = await ContentUpdater.localVersion();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _contentLocal = local;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(updated ? '🎉 课程内容已更新到最新版！' : '已是最新内容，无需更新')));
  }

  Future<void> _downloadLatestApp() async {
    await ContentUpdater.promptUpdate(context);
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
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('学习设置',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _goalTier,
                  decoration: const InputDecoration(
                      labelText: '学习目标', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(
                        value: 'job', child: Text('求职冲刺（3 个月）')),
                    DropdownMenuItem(value: 'basic', child: Text('系统入门')),
                    DropdownMenuItem(value: 'fun', child: Text('兴趣探索')),
                  ],
                  onChanged: (v) => setState(() => _goalTier = v ?? 'job'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: _dailyMinutes,
                  decoration: const InputDecoration(
                      labelText: '每日学习时长', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 20, child: Text('20 分钟')),
                    DropdownMenuItem(value: 40, child: Text('40 分钟')),
                    DropdownMenuItem(value: 60, child: Text('60 分钟')),
                  ],
                  onChanged: (v) =>
                      setState(() => _dailyMinutes = v ?? 60),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _keyController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'DeepSeek API Key（可选，用于 AI 批改与导师）',
                    helperText: '仅保存在你自己的云端数据里，别人看不到',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _savingSettings ? null : _saveSettings,
                  child: Text(_savingSettings ? '保存中…' : '保存学习设置'),
                ),
              ],
            ),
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
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('显示设置',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                ValueListenableBuilder<double>(
                  valueListenable: AppSettings.fontSize,
                  builder: (context, v, _) => SegmentedButton<double>(
                    segments: const [
                      ButtonSegment(value: 0.9, label: Text('小')),
                      ButtonSegment(value: 1.0, label: Text('标准')),
                      ButtonSegment(value: 1.15, label: Text('大')),
                    ],
                    selected: {v},
                    onSelectionChanged: (s) =>
                        AppSettings.setFontScale(s.first),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('更新中心',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Icon(Icons.system_update_alt,
                        color: theme.colorScheme.primary),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '应用版本 ${_appVersion.isEmpty ? '-' : _appVersion}'
                  ' · 内容版本 v${_contentLocal}'
                  '${_manifest != null ? '（云端 v${_manifest!['version']}）' : ''}',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.outline),
                ),
                if (_manifest != null &&
                    (_manifest!['notes'] as String?)?.isNotEmpty == true) ...[
                  const SizedBox(height: 6),
                  Text('📝 ${_manifest!['notes']}',
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.4)),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _checking ? null : _checkContentUpdate,
                        icon: _checking
                            ? const SizedBox(
                                height: 14,
                                width: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2))
                            : const Icon(Icons.refresh),
                        label: Text(_checking ? '更新中…' : '检查内容更新'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: _downloadLatestApp,
                        icon: const Icon(Icons.download),
                        label: const Text('下载最新安装包'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '课程内容更新会自动推送；应用新版本可在此一键下载安装',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.outline),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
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
                title: Text('学习中心'),
                subtitle: Text('课程、地图、打卡、术语词典与实战作品集'),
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
