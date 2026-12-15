import 'package:flutter/material.dart';

import '../models/lesson.dart';

/// 模块结业测验页：逐题作答，提交后判分并给出解析复盘。
class ExamPage extends StatefulWidget {
  const ExamPage({super.key, required this.exam});

  final Exam exam;

  @override
  State<ExamPage> createState() => _ExamPageState();
}

class _ExamPageState extends State<ExamPage> {
  final Map<int, int> _answers = {};
  bool _submitted = false;

  int get _correctCount {
    var n = 0;
    widget.exam.questions.asMap().forEach((i, q) {
      if (_answers[i] == q.answerIndex) n++;
    });
    return n;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final exam = widget.exam;
    final total = exam.questions.length;
    final answered = _answers.length;
    final score = total == 0 ? 0.0 : _correctCount / total;
    final passed = _submitted && score >= exam.passScore;

    return Scaffold(
      appBar: AppBar(title: Text(exam.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Icon(Icons.quiz_outlined, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '共 $total 题 · 已答 $answered · 通过线 ${(exam.passScore * 100).round()}%',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: total == 0 ? 0 : answered / total,
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
          ),
          const SizedBox(height: 10),
          if (_submitted) ...[
            Card(
              color: passed
                  ? Colors.green.withValues(alpha: 0.12)
                  : theme.colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      passed
                          ? '🎉 通过！得分 ${(score * 100).round()}%'
                          : '未通过：得分 ${(score * 100).round()}%，需 ${(exam.passScore * 100).round()}%。复习后再来一次！',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          ...exam.questions.asMap().entries.map((e) => _question(e.key, e.value)),
          const SizedBox(height: 16),
          if (!_submitted)
            FilledButton.icon(
              onPressed:
                  answered == total ? () => setState(() => _submitted = true) : null,
              icon: const Icon(Icons.done_all),
              label: Text(answered == total ? '提交测验' : '还有 ${total - answered} 题未答'),
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14)),
            )
          else
            OutlinedButton.icon(
              onPressed: () => setState(() {
                _answers.clear();
                _submitted = false;
              }),
              icon: const Icon(Icons.refresh),
              label: const Text('重新测验'),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _question(int index, QuizItem q) {
    final theme = Theme.of(context);
    final answered = _answers.containsKey(index);
    final correct = answered && _answers[index] == q.answerIndex;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${index + 1}. ${q.q}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            ...List.generate(q.opts?.length ?? 0, (i) {
              Color? tileColor;
              if (_submitted) {
                if (i == q.answerIndex) {
                  tileColor = Colors.green.withValues(alpha: 0.12);
                } else if (_answers[index] == i) {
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
                onChanged: _submitted
                    ? null
                    : (v) => setState(() => _answers[index] = v!),
              );
            }),
            if (_submitted) ...[
              Row(
                children: [
                  Icon(correct ? Icons.check_circle : Icons.cancel,
                      size: 18,
                      color: correct ? Colors.green : theme.colorScheme.error),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      q.e,
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
