/// Pure Dart pluralization helpers for Arabic (singular, dual, 3–10 plural,
/// 11+ singular) and English (`1 item` / `N items`).
String formatReportCount(int count, {required bool isArabic}) {
  if (isArabic) {
    if (count == 0) return '0 بلاغ';
    if (count == 1) return 'بلاغ واحد';
    if (count == 2) return 'بلاغان';
    if (count >= 3 && count <= 10) return '$count بلاغات';
    return '$count بلاغ';
  }
  return count == 1 ? '1 report' : '$count reports';
}

String formatMemberCount(int count, {required bool isArabic}) {
  if (isArabic) {
    if (count == 0) return '0 عضو';
    if (count == 1) return 'عضو واحد';
    if (count == 2) return 'عضوان';
    if (count >= 3 && count <= 10) return '$count أعضاء';
    return '$count عضو';
  }
  return count == 1 ? '1 member' : '$count members';
}

String formatSavedCount(int count, {required bool isArabic}) {
  if (isArabic) {
    if (count == 0) return '0 بلاغ محفوظ';
    if (count == 1) return 'بلاغ محفوظ واحد';
    if (count == 2) return 'بلاغان محفوظان';
    if (count >= 3 && count <= 10) return '$count بلاغات محفوظة';
    return '$count بلاغ محفوظ';
  }
  return count == 1 ? '1 saved report' : '$count saved reports';
}
