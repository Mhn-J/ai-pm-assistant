import 'package:flutter/material.dart';

import '../models/news_item.dart';
import '../utils/time_format.dart';

/// 资讯列表卡片（带缩略图，图片加载失败自动隐藏）。
class NewsCard extends StatelessWidget {
  const NewsCard({
    super.key,
    required this.item,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final NewsItem item;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleColor =
        item.isRead ? theme.colorScheme.outline : theme.colorScheme.onSurface;
    final hasImage = (item.imageUrl ?? '').trim().isNotEmpty;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: theme.colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                item.category,
                style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSecondaryContainer),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${item.source} · ${formatRelativeTime(item.pubDate)}',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.outline),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              icon: Icon(
                item.isFavorite ? Icons.star : Icons.star_outline,
                size: 22,
                color:
                    item.isFavorite ? Colors.amber : theme.colorScheme.outline,
              ),
              onPressed: onToggleFavorite,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          item.displayTitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium
              ?.copyWith(color: titleColor, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Text(
          item.displaySummary,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: titleColor.withValues(alpha: 0.75)),
        ),
      ],
    );

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: hasImage
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        item.imageUrl!,
                        width: 84,
                        height: 84,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: content),
                  ],
                )
              : content,
        ),
      ),
    );
  }
}
