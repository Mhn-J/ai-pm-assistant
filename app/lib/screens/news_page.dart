import 'package:flutter/material.dart';

import '../config.dart';
import '../models/news_item.dart';
import '../services/news_repository.dart';
import '../widgets/news_card.dart';
import 'news_detail_page.dart';

const List<String> _categories = [
  '全部',
  '产品发布',
  '融资并购',
  '开源动态',
  '政策监管',
  '工具评测',
  '论文热点',
  '行业动态',
  '技术前沿',
  '海外动态',
];

/// 资讯页：搜索 + 分类筛选 + 下拉刷新 + 无限滚动。
class NewsPage extends StatefulWidget {
  const NewsPage({super.key});

  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage>
    with AutomaticKeepAliveClientMixin {
  final List<NewsItem> _items = [];
  final ScrollController _scroll = ScrollController();
  final TextEditingController _search = TextEditingController();
  String _category = '全部';
  int _page = 0;
  bool _loading = false;
  bool _hasMore = true;
  bool _inited = false;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) {
        _loadMore();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    _error = null;
    _page = 0;
    _hasMore = true;
    await _load(reset: true);
    _inited = true;
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore || !_inited) return;
    await _load(reset: false);
  }

  Future<void> _load({required bool reset}) async {
    setState(() => _loading = true);
    try {
      final rows = await NewsRepository.fetchNews(
        category: _category,
        query: _search.text.trim().isEmpty ? null : _search.text.trim(),
        page: reset ? 0 : _page + 1,
      );
      if (!mounted) return;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(rows);
        _page = reset ? 0 : _page + 1;
        _hasMore = rows.length >= NewsRepository.pageSize;
      });
    } catch (e) {
      if (mounted) setState(() => _error = '加载失败：$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        if (!AppConfig.isConfigured)
          Container(
            width: double.infinity,
            color: Theme.of(context).colorScheme.secondaryContainer,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              '演示模式 · 正在展示示例数据，接入云端后即为真实每日资讯',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSecondaryContainer,
                  ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: TextField(
            controller: _search,
            decoration: InputDecoration(
              hintText: '搜索资讯…',
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _search.clear();
                        _refresh();
                      },
                    ),
            ),
            onSubmitted: (_) => _refresh(),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            itemCount: _categories.length,
            itemBuilder: (context, i) {
              final c = _categories[i];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FilterChip(
                  label: Text(c),
                  selected: c == _category,
                  onSelected: (_) {
                    setState(() => _category = c);
                    _refresh();
                  },
                ),
              );
            },
          ),
        ),
        Expanded(child: _buildBody()),
      ],
    );
  }

  Widget _buildBody() {
    if (_error != null && _items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: _refresh, child: const Text('重试')),
          ],
        ),
      );
    }
    if (_items.isEmpty && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: _refresh,
      child: _items.isEmpty
          ? LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: constraints.maxHeight,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome,
                          size: 48,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          '资讯正在路上…',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '每天上午 8 点自动更新，也可以下拉刷新',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .outline),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 4, bottom: 24),
        itemCount: _items.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, i) {
          if (i >= _items.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final item = _items[i];
          return NewsCard(
            item: item,
            onTap: () async {
              final navigator = Navigator.of(context);
              await NewsRepository.markRead(item.id);
              if (!mounted) return;
              setState(() => _items[i] = item.copyWith(isRead: true));
              await navigator.push(
                MaterialPageRoute(builder: (_) => NewsDetailPage(item: item)),
              );
              if (mounted) setState(() {});
            },
            onToggleFavorite: () async {
              final nowFav = await NewsRepository.toggleFavorite(item);
              if (mounted) {
                setState(() =>
                    _items[i] = item.copyWith(isFavorite: nowFav));
              }
            },
          );
        },
      ),
    );
  }
}
