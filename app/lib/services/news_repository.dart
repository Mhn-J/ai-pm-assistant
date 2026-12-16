import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../data/demo_data.dart';
import '../models/news_item.dart';

/// 数据仓库：资讯、收藏、已读、用户资料。所有数据都来自云端 Supabase，
/// 因此手机 / 电脑 / 网页三端天然同步。
class NewsRepository {
  static const int pageSize = 30;
  static final SupabaseClient _client = Supabase.instance.client;

  static String get _userId =>
      AppConfig.isConfigured ? (_client.auth.currentUser?.id ?? '') : '';

  /// 获取资讯列表，支持分类、搜索、翻页、只看收藏。
  static Future<List<NewsItem>> fetchNews({
    String? category,
    String? query,
    bool favoritesOnly = false,
    int page = 0,
  }) async {
    // 演示模式：未配置云端连接时展示示例数据，便于预览界面
    if (!AppConfig.isConfigured) {
      return favoritesOnly ? const [] : DemoData.items();
    }
    final uid = _userId;
    if (uid.isEmpty) return const [];

    if (favoritesOnly) {
      final rows = await _client
          .from('favorites')
          .select('news_items(*)')
          .eq('user_id', uid)
          .order('created_at', ascending: false);
      final list = (rows as List<dynamic>);
      return list
          .map((r) => NewsItem.fromJson(
                ((r as Map)['news_items'] as Map).cast<String, dynamic>(),
                isFavorite: true,
              ))
          .toList();
    }

    var builder = _client.from('news_items').select();

    if (category != null && category.isNotEmpty && category != '全部') {
      builder = builder.eq('category', category);
    }
    if (query != null && query.trim().isNotEmpty) {
      final q = query
          .trim()
          .replaceAll('%', '')
          .replaceAll(',', '')
          .replaceAll('(', '')
          .replaceAll(')', '');
      if (q.isNotEmpty) {
        builder = builder.or(
          'title.ilike.%$q%,title_zh.ilike.%$q%,summary.ilike.%$q%,summary_zh.ilike.%$q%',
        );
      }
    }

    final rows = await builder
        .order('pub_date', ascending: false)
        .range(page * pageSize, page * pageSize + pageSize - 1);
    final items = (rows as List<dynamic>)
        .map((r) => NewsItem.fromJson((r as Map).cast<String, dynamic>()))
        .toList();
    await _attachUserState(items);
    return items;
  }

  /// 拉取当前用户对这批资讯的收藏 / 已读状态。
  static Future<void> _attachUserState(List<NewsItem> items) async {
    if (items.isEmpty) return;
    final uid = _userId;
    final ids = items.map((e) => e.id).toList();

    final favRows = await _client
        .from('favorites')
        .select('news_id')
        .eq('user_id', uid)
        .inFilter('news_id', ids);
    final favSet = (favRows as List<dynamic>)
        .map((r) => (r as Map)['news_id'] as String)
        .toSet();

    final readRows = await _client
        .from('read_states')
        .select('news_id')
        .eq('user_id', uid)
        .inFilter('news_id', ids);
    final readSet = (readRows as List<dynamic>)
        .map((r) => (r as Map)['news_id'] as String)
        .toSet();

    for (var i = 0; i < items.length; i++) {
      items[i] = items[i].copyWith(
        isFavorite: favSet.contains(items[i].id),
        isRead: readSet.contains(items[i].id),
      );
    }
  }

  /// 切换收藏状态，返回切换后的状态。
  static Future<bool> toggleFavorite(NewsItem item) async {
    final uid = _userId;
    if (uid.isEmpty) return item.isFavorite;
    try {
      if (item.isFavorite) {
        await _client
            .from('favorites')
            .delete()
            .eq('user_id', uid)
            .eq('news_id', item.id);
        return false;
      }
      await _client
          .from('favorites')
          .upsert({'user_id': uid, 'news_id': item.id});
      return true;
    } catch (_) {
      return item.isFavorite;
    }
  }

  /// 标记已读。
  static Future<void> markRead(String newsId) async {
    final uid = _userId;
    if (uid.isEmpty) return;
    try {
      await _client
          .from('read_states')
          .upsert({'user_id': uid, 'news_id': newsId});
    } catch (_) {
      // 静默降级，下次加载自动校正
    }
  }

  /// 获取当前用户昵称。
  static Future<String> fetchDisplayName() async {
    final uid = _userId;
    if (uid.isEmpty) return 'AI PM 学习者';
    final row = await _client
        .from('profiles')
        .select('display_name')
        .eq('id', uid)
        .maybeSingle();
    final name = (row as Map?)?['display_name'] as String?;
    return (name == null || name.isEmpty) ? 'AI PM 学习者' : name;
  }

  /// 更新昵称。
  static Future<void> updateDisplayName(String name) async {
    final uid = _userId;
    if (uid.isEmpty) return;
    await _client
        .from('profiles')
        .update({'display_name': name})
        .eq('id', uid);
  }
}
