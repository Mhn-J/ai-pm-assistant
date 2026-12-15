import 'package:flutter/material.dart';

import '../models/lesson.dart';
import '../services/learning_repository.dart';

/// 课程阅读页：六段式内容渲染 + 术语卡 + 随堂小测 + 实操任务。
class LessonPage extends StatefulWidget {
  const LessonPage({super.key, required this.lesson});

  final Lesson lesson;

  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> {
  final Map<int, int> _answers = {}; // 题目下标 -> 所选答案下标
  final Map<int, bool> _checked = {}; // 是否已判分
  bool _done = false;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lesson = widget.lesson;
    return Scaffold(
      appBar: AppBar(
        title: Text('第 ${lesson.id} 课'),
        actions: [
          if (_done)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                avatar: const Icon(Icons.check, size: 16),
                label: const Text('已完成'),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(lesson.title,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('模块 ${lesson.module} · 约 ${lesson.minutes} 分钟阅读',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.outline)),
          const SizedBox(height: 14),
          // 情景导入
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.movie_outlined,
                      size: 18, color: theme.colorScheme.primary),
                  const SizedBox(width: 6),
                  Text('情景导入',
                      style: theme.textTheme.labelLarge
                          ?.copyWith(color: theme.colorScheme.primary)),
                ]),
                const SizedBox(height: 6),
                Text(lesson.intro,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.6)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...lesson.blocks.map((b) => _BlockView(block: b)),
          // 要点卡片
          if (lesson.keyPoints.isNotEmpty) ...[
            const SizedBox(height: 10),
            _SectionTitle(title: '要点卡片', icon: Icons.star_outline),
            const SizedBox(height: 8),
            ...lesson.keyPoints.map((k) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check_circle,
                          size: 18, color: theme.colorScheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(k,
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(height: 1.5))),
                    ],
                  ),
                )),
          ],
          // 随堂小测
          if (lesson.quiz.isNotEmpty) ...[
            const SizedBox(height: 16),
            _SectionTitle(title: '随堂小测', icon: Icons.quiz_outlined),
            const SizedBox(height: 8),
            ...lesson.quiz.asMap().entries.map((e) => _quizItem(e.key, e.value)),
          ],
          // 实操任务
          if (lesson.task != null) ...[
            const SizedBox(height: 16),
            _SectionTitle(title: '实操任务', icon: Icons.assignment_outlined),
            const SizedBox(height: 8),
            _TaskView(task: lesson.task!),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _saving ? null : _markDone,
            icon: Icon(_done ? Icons.check : Icons.flag_outlined),
            label: Text(_done ? '已完成本节' : '标记完成，继续下一课'),
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14)),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _quizItem(int index, QuizItem q) {
    final theme = Theme.of(context);
    final answered = _answers.containsKey(index);
    final checked = _checked[index] ?? false;
    final correct = answered && _answers[index] == q.answerIndex;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${index + 1}. ${q.q}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            ...List.generate(q.opts?.length ?? 0, (i) {
              final isAnswer = i == q.answerIndex;
              Color? tileColor;
              if (checked) {
                if (isAnswer) tileColor = Colors.green.withValues(alpha: 0.12);
                if (_answers[index] == i && !correct) {
                  tileColor = theme.colorScheme.errorContainer;
                }
              }
              return RadioListTile<int>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(q.opts![i]),
                value: i,
                groupValue: _answers[index],
                tileColor: tileColor,
                onChanged: checked
                    ? null
                    : (v) => setState(() => _answers[index] = v!),
              );
            }),
            const SizedBox(height: 4),
            Row(
              children: [
                if (!checked)
                  OutlinedButton(
                    onPressed: answered
                        ? () => setState(() => _checked[index] = true)
                        : null,
                    child: const Text('提交答案'),
                  )
                else
                  Icon(correct ? Icons.check_circle : Icons.cancel,
                      color: correct ? Colors.green : theme.colorScheme.error),
                if (checked) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      correct ? '回答正确！' : '再想想：${q.e}',
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: correct
                              ? Colors.green
                              : theme.colorScheme.error,
                          height: 1.4),
                    ),
                  ),
                ],
              ],
            ),
            if (checked && correct) ...[
              const SizedBox(height: 4),
              Text('💡 ${q.e}',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.outline)),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _markDone() async {
    setState(() => _saving = true);
    await LearningRepository.markLessonDone(widget.lesson.id);
    if (!mounted) return;
    setState(() {
      _done = true;
      _saving = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('🎉 本节完成！进度已同步到云端')),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.primary),
        const SizedBox(width: 6),
        Text(title,
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _BlockView extends StatelessWidget {
  const _BlockView({required this.block});

  final LessonBlock block;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    switch (block.t) {
      case 'h':
        return Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child: Text(block.x ?? '',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
        );
      case 'ul':
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: (block.items ?? const [])
                .map((s) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('•  ',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          Expanded(
                              child: Text(s,
                                  style: theme.textTheme.bodyMedium
                                      ?.copyWith(height: 1.5))),
                        ],
                      ),
                    ))
                .toList(),
          ),
        );
      case 'tip':
        return Container(
          margin: const EdgeInsets.only(top: 8, bottom: 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.tertiaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('💡 ${block.title ?? '提示'}',
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: theme.colorScheme.onTertiaryContainer)),
              const SizedBox(height: 4),
              Text(block.x ?? '',
                  style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onTertiaryContainer,
                      height: 1.5)),
            ],
          ),
        );
      case 'table':
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Table(
            border: TableBorder.all(
                color: theme.colorScheme.outlineVariant, width: 0.5),
            columnWidths: const {
              0: FlexColumnWidth(1.2),
              1: FlexColumnWidth(3),
            },
            children: [
              if (block.head != null)
                TableRow(
                  decoration: BoxDecoration(
                      color: theme.colorScheme.secondaryContainer),
                  children: block.head!
                      .map((h) => Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(h,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                          ))
                      .toList(),
                ),
              ...(block.rows ?? const []).map((r) => TableRow(
                    children: r
                        .map((c) => Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(c,
                                  style: theme.textTheme.bodySmall
                                      ?.copyWith(height: 1.4)),
                            ))
                        .toList(),
                  )),
            ],
          ),
        );
      case 'term':
        return Container(
          margin: const EdgeInsets.only(top: 8, bottom: 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: theme.colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('📖 ${block.w}',
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: theme.colorScheme.primary)),
              const SizedBox(height: 4),
              Text(block.x ?? '',
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5)),
            ],
          ),
        );
      case 'case':
        return Container(
          margin: const EdgeInsets.only(top: 8, bottom: 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('🔍 ${block.title ?? '案例'}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(block.x ?? '',
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5)),
            ],
          ),
        );
      default:
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(block.x ?? '',
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.7)),
        );
    }
  }
}

class _TaskView extends StatelessWidget {
  const _TaskView({required this.task});

  final TaskItem task;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('📝 ${task.title}',
                style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onPrimaryContainer)),
            const SizedBox(height: 8),
            Text('怎么做：', style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(task.doStep, style: const TextStyle(height: 1.5)),
            const SizedBox(height: 8),
            Text('完成标准：', style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(task.standard, style: const TextStyle(height: 1.5)),
            const SizedBox(height: 8),
            Text('优秀样例：', style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(task.example, style: const TextStyle(height: 1.5)),
          ],
        ),
      ),
    );
  }
}
