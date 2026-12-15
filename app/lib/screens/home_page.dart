import 'package:flutter/material.dart';

import '../models/lesson.dart';
import '../services/content_loader.dart';
import '../services/learning_repository.dart';
import 'lesson_page.dart';

/// 今日首页：每日一学 + 打卡 + 今日任务 + 学习进度。
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  TermEntry? _dailyTerm;
  List<ModuleInfo> _modules = const [];
  Set<String> _completed = {};
  Set<String> _checkins = {};
  bool _loaded = false;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final terms = await ContentLoader.terms();
    final dayIndex = DateTime.now().difference(DateTime(2026, 1, 1)).inDays;
    final modules = await ContentLoader.modules();
    final completed = await LearningRepository.completedLessons();
    final checkins = await LearningRepository.checkinDates();
    if (!mounted) return;
    setState(() {
      _dailyTerm = terms.isEmpty ? null : terms[dayIndex.abs() % terms.length];
      _modules = modules;
      _completed = completed;
      _checkins = checkins;
      _loaded = true;
    });
  }

  /// 找到第一个未完成的课（按模块顺序）。
  String? get _nextLesson {
    for (final m in _modules) {
      for (final id in m.lessons) {
        if (!_completed.contains(id)) return id;
      }
    }
    return null;
  }

  Future<void> _checkIn() async {
    setState(() => _checking = true);
    await LearningRepository.checkIn(60);
    final dates = await LearningRepository.checkinDates();
    if (!mounted) return;
    setState(() {
      _checkins = dates;
      _checking = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('✅ 今日打卡成功！连续坚持就是胜利')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final streak = LearningRepository.streakOf(_checkins);
    final totalLessons =
        _modules.fold<int>(0, (sum, m) => sum + m.lessons.length);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Text('今天也要进步一点点',
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const Spacer(),
              Chip(
                avatar: const Icon(Icons.local_fire_department,
                    color: Colors.deepOrange, size: 20),
                label: Text('连续 $streak 天'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // 打卡按钮
          Card(
            color: theme.colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.check_circle_outline,
                      size: 40, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('今日打卡',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600)),
                        Text(
                          _checkins.contains(_todayStr())
                              ? '今天已打卡，明天继续！'
                              : '学满 60 分钟，点亮今天',
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: _checking ||
                            _checkins.contains(_todayStr())
                        ? null
                        : _checkIn,
                    child: Text(
                        _checkins.contains(_todayStr()) ? '已打卡' : '打卡'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // 每日一学
          if (_dailyTerm != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.auto_awesome,
                            size: 18, color: theme.colorScheme.primary),
                        const SizedBox(width: 6),
                        Text('每日一学 · 2 分钟',
                            style: theme.textTheme.labelLarge
                                ?.copyWith(color: theme.colorScheme.primary)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(_dailyTerm!.word,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(_dailyTerm!.explain,
                        style: theme.textTheme.bodyMedium?.copyWith(height: 1.5)),
                    const SizedBox(height: 4),
                    Text('💡 ${_dailyTerm!.analogy}',
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.outline, height: 1.4)),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          // 今日任务
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('今日任务（求职冲刺 · 60 分钟）',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.menu_book),
                    title: Text(_nextLesson == null
                        ? '全部课程已完成！'
                        : '继续学习：第 $_nextLesson 课'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _nextLesson == null
                        ? null
                        : () async {
                            final lesson =
                                await ContentLoader.lesson(_nextLesson!);
                            if (!mounted) return;
                            await Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => LessonPage(lesson: lesson)));
                            _load();
                          },
                  ),
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.article_outlined),
                    title: Text('读 3 条 AI 资讯（资讯页）'),
                  ),
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.checklist),
                    title: Text('完成今日打卡'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // 学习进度
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('学习进度',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Text(
                    '已完成 ${_completed.length} / $totalLessons 节课',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: totalLessons == 0
                        ? 0
                        : _completed.length / totalLessons,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '按地图顺序学习：认知入门 → 技术通识 → 应用技术 → 产品思维 → 案例拆解 → 动手实战 → 求职冲刺',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.outline),
                  ),
                ],
              ),
            ),
          ),
          if (!_loaded) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }

  static String _todayStr() {
    final d = DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }
}
