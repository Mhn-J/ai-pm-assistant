import 'package:flutter/material.dart';

import '../models/lesson.dart';
import '../services/content_loader.dart';
import '../services/learning_state.dart';
import 'exam_page.dart';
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
  int _missing = 0;
  Set<String> _completed = {};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    LearningState.instance.addListener(_onState);
  }

  @override
  void dispose() {
    LearningState.instance.removeListener(_onState);
    super.dispose();
  }

  void _onState() {
    if (mounted) {
      setState(() => _completed = LearningState.instance.completed);
    }
  }

  Future<void> _load() async {
    // 内容分批生产期间，缺失的课程文件优雅跳过并提示
    final lessons = <Lesson>[];
    var missing = 0;
    for (final id in widget.module.lessons) {
      try {
        lessons.add(await ContentLoader.lesson(id));
      } catch (_) {
        missing++;
      }
    }
    if (!mounted) return;
    setState(() {
      _lessons = lessons;
      _missing = missing;
      _completed = LearningState.instance.completed;
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('模块 ${widget.module.id} · ${widget.module.title}'),
        actions: [
          IconButton(
            tooltip: '结业测验',
            icon: const Icon(Icons.assignment_turned_in_outlined),
            onPressed: () async {
              final exam = await ContentLoader.exam('${widget.module.id}');
              if (!mounted) return;
              if (exam == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('本模块测验内容生产中')));
                return;
              }
              await Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ExamPage(exam: exam)));
            },
          ),
        ],
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: _lessons.length + (_missing > 0 ? 1 : 0),
                itemBuilder: (context, i) {
                  if (i >= _lessons.length) {
                    return Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        '本模块还有 $_missing 课内容生产中，应用更新后即可学习',
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(
                                color: Theme.of(context).colorScheme.outline),
                      ),
                    );
                  }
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
                      },
                    ),
                  );
                },
              ),
            ),
    );
  }
}
