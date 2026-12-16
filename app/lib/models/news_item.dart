/// 资讯条目模型。
class NewsItem {
  const NewsItem({
    required this.id,
    required this.source,
    required this.title,
    required this.summary,
    required this.link,
    required this.category,
    required this.lang,
    required this.pubDate,
    this.titleZh,
    this.summaryZh,
    this.fullTextEn,
    this.fullTextZh,
    this.imageUrl,
    this.isFavorite = false,
    this.isRead = false,
  });

  final String id;
  final String source;
  final String title;
  final String? titleZh;
  final String summary;
  final String? summaryZh;
  final String link;
  final String category;
  final String lang;
  final String? fullTextEn;
  final String? fullTextZh;
  final String? imageUrl;
  final DateTime pubDate;
  final bool isFavorite;
  final bool isRead;

  /// 优先展示中文标题（英文资讯入库时已自动翻译）。
  String get displayTitle => _pick(titleZh, title);

  /// 优先展示中文摘要。
  String get displaySummary => _pick(summaryZh, summary);

  static String _pick(String? zh, String fallback) =>
      (zh != null && zh.trim().isNotEmpty) ? zh.trim() : fallback;

  NewsItem copyWith({
    bool? isFavorite,
    bool? isRead,
    String? fullTextZh,
  }) {
    return NewsItem(
      id: id,
      source: source,
      title: title,
      titleZh: titleZh,
      summary: summary,
      summaryZh: summaryZh,
      link: link,
      category: category,
      lang: lang,
      pubDate: pubDate,
      fullTextEn: fullTextEn,
      fullTextZh: fullTextZh ?? this.fullTextZh,
      imageUrl: imageUrl,
      isFavorite: isFavorite ?? this.isFavorite,
      isRead: isRead ?? this.isRead,
    );
  }

  factory NewsItem.fromJson(
    Map<String, dynamic> json, {
    bool isFavorite = false,
    bool isRead = false,
  }) {
    return NewsItem(
      id: json['id'] as String? ?? '',
      source: json['source'] as String? ?? '',
      title: json['title'] as String? ?? '',
      titleZh: json['title_zh'] as String?,
      summary: json['summary'] as String? ?? '',
      summaryZh: json['summary_zh'] as String?,
      link: json['link'] as String? ?? '',
      category: json['category'] as String? ?? '行业动态',
      lang: json['lang'] as String? ?? 'zh',
      fullTextEn: json['full_text_en'] as String?,
      fullTextZh: json['full_text_zh'] as String?,
      imageUrl: json['image_url'] as String?,
      pubDate:
          DateTime.tryParse(json['pub_date'] as String? ?? '') ?? DateTime.now(),
      isFavorite: isFavorite,
      isRead: isRead,
    );
  }
}
