import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/lesson.dart';
import '../models/news_item.dart';
import '../services/content_loader.dart';
import '../services/news_repository.dart';
import '../services/translator.dart';
import '../services/tts_helper.dart';
import '../utils/time_format.dart';

/// 资讯详情页：中文摘要 + 一键全文翻译 + 原文跳转。
class NewsDetailPage extends StatefulWidget {
  const NewsDetailPage({super.key, required this.item});

  final NewsItem item;

  @override
  State<NewsDetailPage> createState() => _NewsDetailPageState();
}

class _NewsDetailPageState extends State<NewsDetailPage> {
  late NewsItem _item;
  bool _translating = false;
  String? _translatedText;
  String? _translateError;
  List<TermEntry> _related = const [];

  @override
  void initState() {
    super.initState();
    _item = widget.item;
    final cached = widget.item.fullTextZh;
    _translatedText =
        (cached != null && cached.trim().isNotEmpty) ? cached : null;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadRelated());
  }

  /// 资讯 ↔ 词典联动：识别标题/摘要里出现的术语。
  Future<void> _loadRelated() async {
    try {
      final terms = await ContentLoader.terms();
      final text =
          '${_item.displayTitle} ${_item.displaySummary} ${_item.summary}';
      final matched = <TermEntry>[];
      for (final t in terms) {
        final word = t.word.replaceAll(RegExp(r'（.*?）'), '').trim();
        if (word.length >= 2 && text.contains(word)) matched.add(t);
        if (matched.length >= 6) break;
      }
      if (mounted) setState(() => _related = matched);
    } catch (_) {
      // 词典不可用时静默跳过
    }
  }

  void _showTerm(TermEntry t) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('📖 ${t.word}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t.explain, style: const TextStyle(height: 1.5)),
            const SizedBox(height: 8),
            Text('💡 ${t.analogy}',
                style: TextStyle(
                    color: Theme.of(ctx).colorScheme.outline, height: 1.4)),
          ],
        ),
        actions: [
          if (TtsHelper.speakable(t.word) != null)
            TextButton.icon(
                onPressed: () => TtsHelper.speak(TtsHelper.speakable(t.word)!),
                icon: const Icon(Icons.volume_up, size: 18),
                label: const Text('朗读')),
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(), child: const Text('知道了')),
        ],
      ),
    );
  }

  Future<void> _translate() async {
    setState(() {
      _translating = true;
      _translateError = null;
    });
    try {
      final text = await Translator.translateFullText(_item);
      if (!mounted) return;
      setState(() {
        _translatedText = text;
        _item = _item.copyWith(fullTextZh: text);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _translateError = '翻译失败：$e');
    } finally {
      if (mounted) setState(() => _translating = false);
    }
  }

  Future<void> _openLink() async {
    final uri = Uri.tryParse(_item.link);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('无法打开链接')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('资讯详情'),
        actions: [
          IconButton(
            icon: Icon(
              _item.isFavorite ? Icons.star : Icons.star_outline,
              color: _item.isFavorite ? Colors.amber : null,
            ),
            onPressed: () {
              // 乐观更新：立即切换收藏状态，云端后台同步
              final prev = _item.isFavorite;
              setState(() => _item = _item.copyWith(isFavorite: !prev));
              NewsRepository.toggleFavorite(_item.copyWith(isFavorite: prev));
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            _item.displayTitle,
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Chip(
                label: Text(_item.category),
                visualDensity: VisualDensity.compact,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_item.source} · ${formatRelativeTime(_item.pubDate)}',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.outline),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if ((_item.imageUrl ?? '').trim().isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                _item.imageUrl!,
                width: double.infinity,
                height: 180,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (_item.displaySummary.isNotEmpty) ...[
            Text(
              '内容摘要',
              style: theme.textTheme.titleSmall
                  ?.copyWith(color: theme.colorScheme.primary),
            ),
            const SizedBox(height: 6),
            Text(
              _item.displaySummary,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
            ),
            const SizedBox(height: 16),
          ],
          if (_related.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('相关术语（点击查看解释）',
                style: theme.textTheme.titleSmall
                    ?.copyWith(color: theme.colorScheme.primary)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: _related
                  .map((t) => ActionChip(
                        label: Text(t.word),
                        onPressed: () => _showTerm(t),
                      ))
                  .toList(),
            ),
          ],
          if ((_item.fullTextZh ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('全文（中文）',
                style: theme.textTheme.titleSmall
                    ?.copyWith(color: theme.colorScheme.primary)),
            const SizedBox(height: 6),
            SelectableText(
              _item.fullTextZh!,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.7),
            ),
          ],
          if (_item.lang == 'en' &&
              (_item.fullTextZh ?? '').trim().isEmpty) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.translate),
                        const SizedBox(width: 8),
                        Text(
                          '全文翻译（免费，仅需几秒）',
                          style: theme.textTheme.titleSmall,
                        ),
                        const Spacer(),
                        FilledButton.tonal(
                          onPressed: _translating ? null : _translate,
                          child: Text(
                              _translatedText == null ? '翻译全文' : '重新翻译'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_translating)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(8),
                          child: CircularProgressIndicator(),
                        ),
                      ),
                    if (_translateError != null)
                      Text(
                        _translateError!,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    if (_translatedText != null && !_translating)
                      SelectableText(
                        _translatedText!,
                        style: theme.textTheme.bodyMedium?.copyWith(height: 1.7),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          OutlinedButton.icon(
            onPressed: _openLink,
            icon: const Icon(Icons.open_in_new),
            label: const Text('查看原文（浏览器打开）'),
          ),
          const SizedBox(height: 8),
          Text(
            '本文由 AI 产品经理学习助手自动聚合，版权归原作者与媒体所有。',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.outline),
          ),
        ],
      ),
    );
  }
}
