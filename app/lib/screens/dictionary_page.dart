import 'package:flutter/material.dart';

import '../models/lesson.dart';
import '../services/content_loader.dart';
import '../services/term_store.dart';
import '../services/tts_helper.dart';
import 'lesson_page.dart';

/// AI 术语词典：分组浏览 + 搜索 + 收藏 + 掌握度 + 复习清单 + 朗读 + 关联课程。
class DictionaryPage extends StatefulWidget {
  const DictionaryPage({super.key});

  @override
  State<DictionaryPage> createState() => _DictionaryPageState();
}

class _DictionaryPageState extends State<DictionaryPage> {
  List<TermEntry> _all = const [];
  String _mode = '全部'; // 全部 | 收藏 | 待复习
  String _category = '全部';
  String _query = '';
  Map<String, int> _mastery = {};
  Set<String> _favorites = {};
  Set<String> _review = {};
  bool _loaded = false;

  static const _categories = ['全部', '认知', '技术', '应用', '数据', '产品', '行业', '案例', '实战', '求职', '通用'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final terms = await ContentLoader.terms();
    terms.sort((a, b) => a.word.compareTo(b.word));
    final mastery = <String, int>{};
    final favorites = <String>{};
    for (final t in terms) {
      mastery[t.id] = await TermStore.masteryOf(t.id);
      if (await TermStore.isFavorite(t.id)) favorites.add(t.id);
    }
    final review = await TermStore.reviewIds();
    if (!mounted) return;
    setState(() {
      _all = terms;
      _mastery = mastery;
      _favorites = favorites;
      _review = review;
      _loaded = true;
    });
  }

  static String _categoryOf(TermEntry t) {
    if (t.lessons.isEmpty) return '通用';
    final m = int.tryParse(t.lessons.first.split('.').first);
    switch (m) {
      case 0: return '认知';
      case 1: return '技术';
      case 2: return '应用';
      case 3: return '数据';
      case 4: return '产品';
      case 5: return '行业';
      case 6: return '案例';
      case 7: return '实战';
      case 8: return '求职';
      default: return '通用';
    }
  }

  List<TermEntry> get _shown {
    var list = _all;
    if (_mode == '收藏') {
      list = list.where((t) => _favorites.contains(t.id)).toList();
    } else if (_mode == '待复习') {
      list = list.where((t) => _review.contains(t.id)).toList();
    }
    if (_category != '全部') {
      list = list.where((t) => _categoryOf(t) == _category).toList();
    }
    if (_query.trim().isNotEmpty) {
      final q = _query.trim();
      list = list
          .where((t) =>
              t.word.contains(q) ||
              t.explain.contains(q) ||
              t.analogy.contains(q))
          .toList();
    }
    return list;
  }

  Future<void> _openLesson(String lessonId) async {
    try {
      final lesson = await ContentLoader.lesson(lessonId);
      if (!mounted) return;
      await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => LessonPage(lesson: lesson)));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shown = _shown;
    return Scaffold(
      appBar: AppBar(title: const Text('AI 术语词典')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              decoration: InputDecoration(
                hintText: '搜索术语，如「幻觉」「RAG」…',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onChanged: (q) => setState(() => _query = q),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: ['全部', '收藏', '待复习'].map((m) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(m == '待复习' ? '待复习（${_review.length}）' : m),
                    selected: _mode == m,
                    onSelected: (_) => setState(() => _mode = m),
                  ),
                );
              }).toList(),
            ),
          ),
          if (_mode == '全部')
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: _categories.map((c) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: FilterChip(
                      label: Text(c),
                      selected: _category == c,
                      onSelected: (_) => setState(() => _category = c),
                    ),
                  );
                }).toList(),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Text('共 ${shown.length} 个词条',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.outline)),
                const Spacer(),
                Text('🔊 点击朗读 · ★ 收藏 · 长按设置掌握度',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.outline)),
              ],
            ),
          ),
          Expanded(
            child: !_loaded
                ? const Center(child: CircularProgressIndicator())
                : shown.isEmpty
                    ? const Center(child: Text('没有符合条件的词条'))
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: shown.length,
                        itemBuilder: (context, i) {
                          final t = shown[i];
                          final m = _mastery[t.id] ?? 0;
                          final fav = _favorites.contains(t.id);
                          final speak = TtsHelper.speakable(t.word);
                          final mColor = m == 2
                              ? Colors.green
                              : (m == 1 ? Colors.orange : theme.colorScheme.outline);
                          final mLabel = m == 2 ? '已掌握' : (m == 1 ? '模糊' : '未学');
                          return ExpansionTile(
                            leading: Icon(Icons.circle,
                                size: 12, color: mColor),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(t.word,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600)),
                                ),
                                if (speak != null)
                                  IconButton(
                                    tooltip: '朗读',
                                    icon:
                                        const Icon(Icons.volume_up, size: 20),
                                    onPressed: () => TtsHelper.speak(speak),
                                  ),
                                IconButton(
                                  tooltip: '收藏',
                                  icon: Icon(
                                      fav ? Icons.star : Icons.star_outline,
                                      size: 20,
                                      color: fav ? Colors.amber : null),
                                  onPressed: () async {
                                    await TermStore.toggleFavorite(t.id);
                                    _load();
                                  },
                                ),
                              ],
                            ),
                            subtitle: Text(
                                '${t.explain}\n[$mLabel]',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis),
                            childrenPadding:
                                const EdgeInsets.fromLTRB(16, 0, 16, 12),
                            expandedCrossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(t.explain,
                                  style: theme.textTheme.bodyMedium
                                      ?.copyWith(height: 1.5)),
                              const SizedBox(height: 4),
                              Text('💡 ${t.analogy}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.outline,
                                      height: 1.4)),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  TextButton.icon(
                                    icon: const Icon(Icons.flag, size: 16),
                                    label: Text('掌握度：$mLabel'),
                                    onPressed: () => _masteryMenu(t),
                                  ),
                                  const Spacer(),
                                  if (speak != null)
                                    TextButton.icon(
                                      icon:
                                          const Icon(Icons.volume_up, size: 16),
                                      label: const Text('朗读'),
                                      onPressed: () => TtsHelper.speak(speak),
                                    ),
                                ],
                              ),
                              if (t.lessons.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text('关联课程：',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.w700)),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: t.lessons
                                      .map((id) => ActionChip(
                                            label: Text('第 $id 课'),
                                            onPressed: () => _openLesson(id),
                                          ))
                                      .toList(),
                                ),
                              ],
                            ],
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  void _masteryMenu(TermEntry t) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(t.word, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('设置掌握程度'),
            ),
            ListTile(
              leading: const Icon(Icons.check_circle, color: Colors.green),
              title: const Text('已掌握'),
              onTap: () async {
                await TermStore.setMastery(t.id, 2);
                if (ctx.mounted) Navigator.of(ctx).pop();
                _load();
              },
            ),
            ListTile(
              leading: const Icon(Icons.error_outline, color: Colors.orange),
              title: const Text('有点模糊（加入复习）'),
              onTap: () async {
                await TermStore.setMastery(t.id, 1);
                await TermStore.toggleFavorite(t.id);
                if (ctx.mounted) Navigator.of(ctx).pop();
                _load();
              },
            ),
            ListTile(
              leading: const Icon(Icons.remove_circle_outline),
              title: const Text('未学'),
              onTap: () async {
                await TermStore.setMastery(t.id, 0);
                if (ctx.mounted) Navigator.of(ctx).pop();
                _load();
              },
            ),
          ],
        ),
      ),
    );
  }
}
