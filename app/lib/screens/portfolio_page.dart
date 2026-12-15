import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/project.dart';
import '../services/content_loader.dart';
import '../services/workshop_repository.dart';

/// 作品集：全部作业归档，可查看与导出。
class PortfolioPage extends StatefulWidget {
  const PortfolioPage({super.key});

  @override
  State<PortfolioPage> createState() => _PortfolioPageState();
}

class _PortfolioPageState extends State<PortfolioPage> {
  List<Assignment> _assignments = const [];
  List<WorkshopProject> _projects = const [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final assignments = await WorkshopRepository.list();
    final projects = await ContentLoader.projects();
    if (!mounted) return;
    setState(() {
      _assignments = assignments;
      _projects = projects;
      _loaded = true;
    });
  }

  String _titleOf(String projectId) {
    for (final p in _projects) {
      if (p.id == projectId) return p.title;
    }
    return projectId;
  }

  Future<void> _export(Assignment a) async {
    final title = _titleOf(a.projectId);
    final md = '# $title\n\n$a.content\n\n---\n\n## AI 批改\n\n${a.aiFeedback ?? '（未批改）'}\n';
    await Clipboard.setData(ClipboardData(text: md));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('已复制为 Markdown 文本，可粘贴到简历/文档中')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final graded = _assignments.where((a) => a.isGraded).length;
    return Scaffold(
      appBar: AppBar(title: const Text('我的作品集')),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: theme.colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(Icons.workspace_premium,
                            color: theme.colorScheme.primary),
                        const SizedBox(width: 10),
                        Text('已完成 $graded / ${_assignments.length} 件作品',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (_assignments.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                        child: Text('还没有作品。去「实战工作坊」完成第一个项目吧！')),
                  ),
                ..._assignments.map((a) => Card(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      child: ExpansionTile(
                        leading: Icon(
                          a.isGraded ? Icons.verified : Icons.drafts,
                          color: a.isGraded
                              ? Colors.green
                              : theme.colorScheme.outline,
                        ),
                        title: Text(_titleOf(a.projectId),
                            style: const TextStyle(
                                fontWeight: FontWeight.w600)),
                        subtitle: Text(a.isGraded
                            ? '${a.aiScore ?? '已批改'} · 点击查看'
                            : '草稿 · 点击查看'),
                        childrenPadding:
                            const EdgeInsets.fromLTRB(16, 0, 16, 14),
                        expandedCrossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(a.content,
                              style: const TextStyle(height: 1.5)),
                          if (a.isGraded) ...[
                            const SizedBox(height: 10),
                            const Divider(),
                            Text('AI 批改',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: theme.colorScheme.primary)),
                            const SizedBox(height: 4),
                            Text(a.aiFeedback ?? '',
                                style: const TextStyle(height: 1.5)),
                          ],
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () => _export(a),
                            icon: const Icon(Icons.copy_all_outlined),
                            label: const Text('复制导出（Markdown）'),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
    );
  }
}
