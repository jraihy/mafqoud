/// Spacing, radius and motion tokens — the sizing counterpart to
/// [AppColorTokens]. Keeps every screen's paddings/radii consistent
/// instead of ad-hoc magic numbers scattered across widgets.
class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 28;
  static const double xxxl = 40;

  /// Hero/section-break spacing — reserved for the one or two places per
  /// screen that need real air (a case header, an empty state), not for
  /// routine gaps between rows.
  static const double xxxxl = 56;
}

/// Radius carries meaning, not just a rounded-corner default. Keep the
/// two ends of the scale ([sharp], [soft]) intentional rather than
/// reaching for [lg] everywhere:
/// - [sharp]: alert/status surfaces that need to read as serious and
///   procedural (an urgent-case banner, a report form).
/// - [soft]: calm, transient surfaces (a snackbar, an empty-state card).
class AppRadius {
  const AppRadius._();

  static const double sharp = 6;
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 24;
  static const double soft = 28;
  static const double pill = 999;
}

class AppMotion {
  const AppMotion._();

  static const Duration fast = Duration(milliseconds: 180);
  static const Duration base = Duration(milliseconds: 280);
  static const Duration slow = Duration(milliseconds: 420);

  /// A slow, breathing loop for "signal" affordances — e.g. a subtle glow
  /// pulse on an urgent case card or the search FAB. Not for entrances.
  static const Duration pulse = Duration(milliseconds: 1200);
}
