import 'dart:ui';

final RegExp _rtlStrongCharRegex = RegExp(
  r'[\u0591-\u07FF\uFB1D-\uFDFD\uFE70-\uFEFC]',
);
final RegExp _ltrStrongCharRegex = RegExp(r'[A-Za-z]');

/// Detects the natural reading direction ([TextDirection.rtl] or
/// [TextDirection.ltr]) from the first strong directional character in [text].
///
/// Falls back to [fallbackIsArabic] when [text] contains no strong letters
/// (for example, numbers, punctuation, or emojis only).
TextDirection detectTextDirection(
  String text, {
  required bool fallbackIsArabic,
}) {
  for (final rune in text.runes) {
    final char = String.fromCharCode(rune);
    if (_rtlStrongCharRegex.hasMatch(char)) return TextDirection.rtl;
    if (_ltrStrongCharRegex.hasMatch(char)) return TextDirection.ltr;
  }
  return fallbackIsArabic ? TextDirection.rtl : TextDirection.ltr;
}
