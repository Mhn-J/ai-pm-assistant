import 'package:flutter/material.dart';

import '../models/lesson.dart';
import '../services/content_loader.dart';

/// AI 术语词典：搜索 + 全部词条浏览。
class DictionaryPage extends StatefulWidget {
  const DictionaryPage({super.key});

  @override
  State<DictionaryPage> createState() => _DictionaryPageState();
}

class _DictionaryPageState extends State<DictionaryPage> {
  List<TermEntry> _all = const [];
  List<TermEntry> _shown = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final terms = await ContentLoader.terms();
    terms.sort((a, b) => a.word.compareTo(b.word));
    if (!mounted) return;
    setState(() {
      _all = terms;
      _shown = terms;
    });
  }

  void _search(String q) {
    setState(() {
      _shown = q.trim().isEmpty
          ? _all
          : _all.where((t) =>
                  t.word.contains(q) ||
                  t.explain.contains(q) ||
                  t.analogy.contains(q)).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
              onChanged: _search,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Text('共 ${_shown.length} 个词条',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.outline)),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: _shown.length,
              itemBuilder: (context, i) {
                final t = _shown[i];
                return ExpansionTile(
                  leading: const Icon(Icons.menu_book),
                  title: Text(t.word,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(t.explain,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.explain,
                        style:
                            theme.textTheme.bodyMedium?.copyWith(height: 1.5)),
                    const SizedBox(height: 4),
                    Text('💡 ${t.analogy}',
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.outline, height: 1.4)),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
