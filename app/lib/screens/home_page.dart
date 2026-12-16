import 'package:flutter/material.dart';

import '../models/lesson.dart';
import '../services/content_loader.dart';
import '../services/learning_repository.dart';
import '../services/learning_state.dart';
import 'lesson_page.dart';

/// 今日首页：每日一学 + 打卡 + 今日任务 + 学习进度（全局状态实时刷新）。
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  TermEntry? _dailyTerm;
  List<ModuleInfo> _modules = const [];
  bool _loaded = false;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    if (!LearningState.instance.initialized) {
      LearningState.instance.init();
    }
  }

  Future<void> _load() async {
    final terms = await ContentLoader.terms();
    final dayIndex = DateTime.now().difference(DateTime(2026, 1, 1)).inDays;
    final modules = await ContentLoader.modules();
    if (!mounted) return;
    setState(() {
      _dailyTerm = terms.isEmpty ? null : terms[dayIndex.abs() % terms.length];
      _modules = modules;
      _loaded = true;
    });
  }

  String? get _nextLesson {
    final done = LearningState.instance.completed;
    for (final m in _modules) {
      for (final id in m.lessons) {
        if (!done.contains(id)) return id;
      }
    }
    return null;
  }

  Future<void> _checkIn() async {
    setState(() => _checking = true);
    await LearningState.instance.checkIn();
    if (!mounted) return;
    setState(() => _checking = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            '✅ 今日打卡成功！已学习 ${LearningState.instance.todayMinutes} 分钟')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: LearningState.instance,
      builder: (context, _) {
        final state = LearningState.instance;
        final streak = LearningRepository.streakOf(state.checkinDates);
        final totalLessons =
            _modules.fold<int>(0, (sum, m) => sum + m.lessons.length);
        final nextId = _nextLesson;
        final checkedIn = state.isCheckedIn();

        return RefreshIndicator(
          onRefresh: () async {
            await _load();
            await state.init();
          },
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
              // 打卡按钮（显示实际学习分钟）
              Card(
                color: theme.colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(checkedIn ? Icons.check_circle : Icons.check_circle_outline,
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
                              checkedIn
                                  ? '今天已打卡，学习了 ${state.todayMinutes} 分钟'
                                  : '今日已学习 ${state.todayMinutes} 分钟',
                              style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onPrimaryContainer),
                            ),
                          ],
                        ),
                      ),
                      FilledButton(
                        onPressed: (_checking || checkedIn) ? null : _checkIn,
                        child: Text(checkedIn ? '已打卡' : '打卡'),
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
                                style: theme.textTheme.labelLarge?.copyWith(
                                    color: theme.colorScheme.primary)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(_dailyTerm!.word,
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(_dailyTerm!.explain,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(height: 1.5)),
                        const SizedBox(height: 4),
                        Text('💡 ${_dailyTerm!.analogy}',
                            style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.outline,
                                height: 1.4)),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              // 今日任务（带完成反馈）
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
                      _taskTile(
                        icon: Icons.menu_book,
                        title: nextId == null
                            ? '继续学习：全部课程已完成！'
                            : '继续学习：第 $nextId 课',
                        done: nextId == null,
                        onTap: nextId == null
                            ? null
                            : () async {
                                final lesson =
                                    await ContentLoader.lesson(nextId);
                                if (!mounted) return;
                                await Navigator.of(context).push(
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            LessonPage(lesson: lesson)));
                              },
                      ),
                      _taskTile(
                        icon: Icons.article_outlined,
                        title: '读 3 条 AI 资讯（资讯页）',
                        done: false,
                      ),
                      _taskTile(
                        icon: Icons.checklist,
                        title: checkedIn
                            ? '完成今日打卡（已学习 ${state.todayMinutes} 分钟）'
                            : '完成今日打卡',
                        done: checkedIn,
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
                        '已完成 ${state.completed.length} / $totalLessons 节课 · 今日 ${state.todayMinutes} 分钟 · 本周 ${state.weekMinutes} 分钟',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: totalLessons == 0
                            ? 0
                            : state.completed.length / totalLessons,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '按地图顺序学习：认知入门 → 技术原理 → 应用工程 → 数据增长 → 产品方法 → 行业生态 → 案例拆解 → 实战工作坊 → 求职冲刺',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: theme.colorScheme.outline),
                      ),
                    ],
                  ),
                ),
              ),
              if (!_loaded)
                const Center(child: CircularProgressIndicator()),
            ],
          ),
        );
      },
    );
  }

  Widget _taskTile({
    required IconData icon,
    required String title,
    required bool done,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        done ? Icons.check_circle : icon,
        color: done ? Colors.green : theme.colorScheme.primary,
      ),
      title: Text(title,
          style: done
              ? TextStyle(
                  decoration: TextDecoration.lineThrough,
                  color: theme.colorScheme.outline)
              : null),
      trailing: done
          ? const Text('已完成', style: TextStyle(color: Colors.green))
          : (onTap == null
              ? null
              : const Icon(Icons.chevron_right)),
      onTap: onTap,
    );
  }
}
