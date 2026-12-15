import 'package:flutter/material.dart';

import '../models/project.dart';
import '../services/content_loader.dart';
import '../services/workshop_repository.dart';
import 'assignment_editor_page.dart';
import 'portfolio_page.dart';

/// 实战工作坊：5 大项目列表。
class WorkshopPage extends StatefulWidget {
  const WorkshopPage({super.key});

  @override
  State<WorkshopPage> createState() => _WorkshopPageState();
}

class _WorkshopPageState extends State<WorkshopPage> {
  List<WorkshopProject> _projects = const [];
  Map<String, Assignment> _assignments = {};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final projects = await ContentLoader.projects();
    final assignments = await WorkshopRepository.list();
    if (!mounted) return;
    setState(() {
      _projects = projects;
      _assignments = {for (final a in assignments) a.projectId: a};
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('实战工作坊'),
        actions: [
          IconButton(
            tooltip: '我的作品集',
            icon: const Icon(Icons.folder_copy_outlined),
            onPressed: () async {
              await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PortfolioPage()));
              _load();
            },
          ),
        ],
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _projects.length,
              itemBuilder: (context, i) {
                final p = _projects[i];
                final a = _assignments[p.id];
                return Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    leading: CircleAvatar(
                      backgroundColor: a?.isGraded == true
                          ? Colors.green
                          : theme.colorScheme.secondaryContainer,
                      child: Icon(
                        a?.isGraded == true
                            ? Icons.check
                            : (a == null ? Icons.edit_outlined : Icons.drafts),
                        color: a?.isGraded == true
                            ? Colors.white
                            : theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
                    title: Text(p.title,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 2),
                        Text(p.subtitle),
                        const SizedBox(height: 4),
                        Text(
                          a?.isGraded == true
                              ? '已获 AI 批改 ✅'
                              : (a == null
                                  ? '未开始 · ${p.steps.length} 步向导'
                                  : '草稿已保存 · 继续完善'),
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: a?.isGraded == true
                                  ? Colors.green
                                  : theme.colorScheme.outline),
                        ),
                      ],
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      await Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) =>
                              AssignmentEditorPage(project: p)));
                      _load();
                    },
                  ),
                );
              },
            ),
    );
  }
}
