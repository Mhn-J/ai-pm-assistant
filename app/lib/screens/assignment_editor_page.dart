import 'package:flutter/material.dart';

import '../models/project.dart';
import '../services/workshop_repository.dart';

/// 作业编辑器：分步向导 + 模板 + 草稿保存 + AI 批改。
class AssignmentEditorPage extends StatefulWidget {
  const AssignmentEditorPage({super.key, required this.project});

  final WorkshopProject project;

  @override
  State<AssignmentEditorPage> createState() => _AssignmentEditorPageState();
}

class _AssignmentEditorPageState extends State<AssignmentEditorPage> {
  final _controller = TextEditingController();
  bool _grading = false;
  bool _saving = false;
  String? _feedback;
  String? _score;
  bool _graded = false;
  bool _showSteps = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final existing =
          await WorkshopRepository.findByProject(widget.project.id);
      if (!mounted) return;
      setState(() {
        _controller.text =
            existing?.content ?? widget.project.template;
        _feedback = existing?.aiFeedback;
        _score = existing?.aiScore;
        _graded = existing?.isGraded ?? false;
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await WorkshopRepository.saveDraft(widget.project.id, _controller.text);
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('草稿已保存')));
  }

  Future<void> _grade() async {
    if (_controller.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('先写点内容再提交批改')));
      return;
    }
    setState(() => _grading = true);
    try {
      final feedback =
          await WorkshopRepository.gradeWithAI(widget.project, _controller.text);
      final score = _extractScore(feedback);
      await WorkshopRepository.saveGrade(
          widget.project.id, _controller.text, score, feedback);
      if (!mounted) return;
      setState(() {
        _feedback = feedback;
        _score = score;
        _graded = true;
        _grading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _grading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('批改失败：$e')));
    }
  }

  static String _extractScore(String feedback) {
    final m = RegExp(r'总分[：:]\s*([0-9.]+)').firstMatch(feedback);
    return m == null ? '已批改' : '${m.group(1)} 分';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = widget.project;
    return Scaffold(
      appBar: AppBar(title: Text(p.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 分步向导
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  leading: Icon(Icons.alt_route,
                      color: theme.colorScheme.primary),
                  title: const Text('分步向导',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  trailing: IconButton(
                    icon: Icon(
                        _showSteps ? Icons.expand_less : Icons.expand_more),
                    onPressed: () =>
                        setState(() => _showSteps = !_showSteps),
                  ),
                ),
                if (_showSteps)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: p.steps
                          .asMap()
                          .entries
                          .map((e) => Padding(
                                padding:
                                    const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    CircleAvatar(
                                      radius: 10,
                                      backgroundColor:
                                          theme.colorScheme.primary,
                                      child: Text('${e.key + 1}',
                                          style: TextStyle(
                                              fontSize: 11,
                                              color: theme
                                                  .colorScheme.onPrimary)),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                        child: Text(e.value,
                                            style: const TextStyle(
                                                height: 1.4))),
                                  ],
                                ),
                              ))
                          .toList(),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // 评分标准（提交前先看 AI 怎么评）
          Card(
            color: theme.colorScheme.tertiaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(Icons.rule, size: 18,
                        color: theme.colorScheme.onTertiaryContainer),
                    const SizedBox(width: 6),
                    Text('评分标准',
                        style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.onTertiaryContainer,
                            fontWeight: FontWeight.w700)),
                  ]),
                  const SizedBox(height: 4),
                  Text(p.rubric,
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onTertiaryContainer,
                          height: 1.5)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // 编辑器
          TextField(
            controller: _controller,
            maxLines: 18,
            decoration: InputDecoration(
              labelText: '你的作业（按模板填写）',
              alignLabelWithHint: true,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(_saving ? '保存中…' : '保存草稿'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _grading ? null : _grade,
                  icon: _grading
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.auto_awesome),
                  label: Text(_grading ? 'AI 批改中…' : '提交 AI 批改'),
                ),
              ),
            ],
          ),
          if (_graded) ...[
            const SizedBox(height: 16),
            Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.verified,
                            color: theme.colorScheme.primary),
                        const SizedBox(width: 6),
                        Text('AI 批改结果',
                            style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.primary)),
                        const Spacer(),
                        Text(_score ?? '',
                            style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(_feedback ?? '',
                        style:
                            const TextStyle(height: 1.6)),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
