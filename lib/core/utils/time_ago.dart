/// Formats a [DateTime] as a short relative string. Replaces the old
/// approach of hardcoding `timeAgo: 'الآن'` / `'Just now'` on every
/// newly-created post regardless of when it's actually viewed.
String timeAgoLabel(DateTime dateTime, {required bool isArabic}) {
  final diff = DateTime.now().difference(dateTime);

  if (diff.inSeconds < 45) return isArabic ? 'الآن' : 'Just now';
  if (diff.inMinutes < 60) {
    final m = diff.inMinutes;
    return isArabic ? 'منذ $m ${m == 1 ? "دقيقة" : "دقائق"}' : '${m}m ago';
  }
  if (diff.inHours < 24) {
    final h = diff.inHours;
    return isArabic ? 'منذ $h ${h == 1 ? "ساعة" : "ساعات"}' : '${h}h ago';
  }
  if (diff.inDays < 7) {
    final d = diff.inDays;
    return isArabic ? 'منذ $d ${d == 1 ? "يوم" : "أيام"}' : '${d}d ago';
  }
  final weeks = (diff.inDays / 7).floor();
  if (diff.inDays < 30) {
    return isArabic ? 'منذ $weeks ${weeks == 1 ? "أسبوع" : "أسابيع"}' : '${weeks}w ago';
  }
  final months = (diff.inDays / 30).floor();
  return isArabic ? 'منذ $months ${months == 1 ? "شهر" : "أشهر"}' : '${months}mo ago';
}
