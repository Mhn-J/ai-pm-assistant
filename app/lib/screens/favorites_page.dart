import 'package:flutter/material.dart';

import '../models/news_item.dart';
import '../services/news_repository.dart';
import '../widgets/news_card.dart';
import 'news_detail_page.dart';

/// 收藏页。
class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage>
    with AutomaticKeepAliveClientMixin {
  List<NewsItem>? _items;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      final rows = await NewsRepository.fetchNews(favoritesOnly: true);
      if (mounted) {
        setState(() {
          _items = rows;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = '加载失败：$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: const Text('重试')),
          ],
        ),
      );
    }
    final items = _items;
    if (items == null) return const Center(child: CircularProgressIndicator());
    if (items.isEmpty) {
      return const Center(child: Text('还没有收藏，去资讯页点亮星星吧 ⭐'));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: items.length,
        itemBuilder: (context, i) => NewsCard(
          item: items[i],
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute(
                  builder: (_) => NewsDetailPage(item: items[i])))
              .then((_) => _load()),
          onToggleFavorite: () {
            // 乐观更新：立即移除并后台同步
            final target = items[i];
            setState(() => _items = List.of(items)..removeAt(i));
            NewsRepository.toggleFavorite(target);
          },
        ),
      ),
    );
  }
}
