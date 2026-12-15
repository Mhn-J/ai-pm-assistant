import 'package:flutter/material.dart';

import '../models/lesson.dart';
import '../services/content_loader.dart';
import '../services/learning_repository.dart';
import 'dictionary_page.dart';
import 'module_lessons_page.dart';
import 'workshop_page.dart';

/// 学习页：学习地图（模块列表 + 进度）+ 词典入口。
class LearnPage extends StatefulWidget {
  const LearnPage({super.key});

  @override
  State<LearnPage> createState() => _LearnPageState();
}

class _LearnPageState extends State<LearnPage> {
  List<ModuleInfo> _modules = const [];
  Set<String> _completed = {};
  bool _loaded = false;

  static const _icons = <String, IconData>{
    'flag': Icons.flag,
    'science': Icons.science,
    'build': Icons.build,
    'psychology': Icons.psychology,
    'search': Icons.search,
    'hammer': Icons.handyman,
    'rocket': Icons.rocket,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final modules = await ContentLoader.modules();
    final completed = await LearningRepository.completedLessons();
    if (!mounted) return;
    setState(() {
      _modules = modules;
      _completed = completed;
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
          child: Row(
            children: [
              Text('学习地图',
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const Spacer(),
              IconButton(
                tooltip: '实战工作坊',
                icon: const Icon(Icons.workspace_premium_outlined),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const WorkshopPage())),
              ),
              IconButton(
                tooltip: 'AI 术语词典',
                icon: const Icon(Icons.menu_book_outlined),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const DictionaryPage())),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: _modules.length,
              itemBuilder: (context, i) {
                final m = _modules[i];
                final done =
                    m.lessons.where((id) => _completed.contains(id)).length;
                final progress =
                    m.lessons.isEmpty ? 0.0 : done / m.lessons.length;
                return Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor:
                          theme.colorScheme.secondaryContainer,
                      child: Icon(
                        _icons[m.icon] ?? Icons.book,
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
                    title: Text('模块 ${m.id} · ${m.title}',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 2),
                        Text(m.subtitle),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Chip(
                              label: Text(m.weeks),
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                            ),
                            const SizedBox(width: 8),
                            Text('$done/${m.lessons.length} 节',
                                style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.outline)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                            value: progress, minHeight: 5),
                      ],
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      await Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => ModuleLessonsPage(module: m)));
                      _load();
                    },
                  ),
                );
              },
            ),
          ),
        ),
        if (!_loaded) const Center(child: CircularProgressIndicator()),
      ],
    );
  }
}
