import 'package:flutter/material.dart';

import '../models/lesson.dart';
import '../services/content_loader.dart';
import '../services/learning_repository.dart';
import 'lesson_page.dart';

/// 模块内课时列表页。
class ModuleLessonsPage extends StatefulWidget {
  const ModuleLessonsPage({super.key, required this.module});

  final ModuleInfo module;

  @override
  State<ModuleLessonsPage> createState() => _ModuleLessonsPageState();
}

class _ModuleLessonsPageState extends State<ModuleLessonsPage> {
  List<Lesson> _lessons = const [];
  Set<String> _completed = {};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final lessons = await ContentLoader.lessonsOf(widget.module);
    final completed = await LearningRepository.completedLessons();
    if (!mounted) return;
    setState(() {
      _lessons = lessons;
      _completed = completed;
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('模块 ${widget.module.id} · ${widget.module.title}')),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: _lessons.length,
                itemBuilder: (context, i) {
                  final lesson = _lessons[i];
                  final done = _completed.contains(lesson.id);
                  return Card(
                    margin: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 5),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: done
                            ? theme.colorScheme.primary
                            : theme.colorScheme.surfaceContainerHighest,
                        child: Icon(
                          done ? Icons.check : Icons.play_arrow,
                          color: done
                              ? theme.colorScheme.onPrimary
                              : theme.colorScheme.primary,
                        ),
                      ),
                      title: Text('${lesson.id} · ${lesson.title}',
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: done
                                  ? theme.colorScheme.outline
                                  : null)),
                      subtitle: Text('约 ${lesson.minutes} 分钟'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        await Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => LessonPage(lesson: lesson)));
                        _load();
                      },
                    ),
                  );
                },
              ),
            ),
    );
  }
}
