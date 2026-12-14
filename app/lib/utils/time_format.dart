/// 相对时间格式化：刚刚 / x 分钟前 / x 小时前 / x 天前 / 日期。
String formatRelativeTime(DateTime time, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final diff = n.difference(time);
  if (diff.inMinutes < 1) return '刚刚';
  if (diff.inHours < 1) return '${diff.inMinutes} 分钟前';
  if (diff.inDays < 1) return '${diff.inHours} 小时前';
  if (diff.inDays < 7) return '${diff.inDays} 天前';
  final md = '${time.month}月${time.day}日';
  return time.year == n.year ? md : '${time.year}年$md';
}
