import 'package:flutter/material.dart';

/// Every color the app uses lives here — nowhere else.
///
/// Screens must NEVER write `Color(0xFF...)` or `Colors.xxx` directly.
/// Instead, read `context.tokens.someToken`. Because this is a
/// [ThemeExtension], switching [ThemeMode] automatically swaps every
/// token app-wide (including inside `AnimatedTheme`), which is what
/// makes the dark-mode switch in Settings actually repaint the UI
/// instead of just flipping an icon.
///
/// ## Design concept: "Ink & Ember"
/// Mafqud is fundamentally about searching in the dark for someone and
/// the hope of a signal cutting through it. The palette is built from
/// exactly that tension:
/// - A cool, deep **teal-ink** neutral scale carries structure, text and
///   surfaces in both modes — serious, calm, unmistakably not generic
///   "Material blue" or a neutral grey SaaS scale.
/// - A single warm **copper/ember** hue is the only brand accent. It is
///   used deliberately (primary actions, focus, the brand gradient) so
///   it keeps its meaning as "the signal" instead of becoming wallpaper.
/// - Status colors (urgent / found / warning) are deeper and more
///   authoritative than stock traffic-light red/green/orange, and stay
///   clearly distinct in hue from the ember brand accent so a "case is
///   urgent" chip is never confused with a plain call-to-action.
@immutable
class AppColorTokens extends ThemeExtension<AppColorTokens> {
  const AppColorTokens({
    required this.brandPrimary,
    required this.brandPrimaryLight,
    required this.brandPrimaryDark,
    required this.brandOnPrimary,
    required this.gradientStart,
    required this.gradientEnd,
    required this.statusUrgent,
    required this.statusUrgentContainer,
    required this.onStatusUrgentContainer,
    required this.statusFound,
    required this.statusFoundContainer,
    required this.onStatusFoundContainer,
    required this.statusWarning,
    required this.statusWarningContainer,
    required this.onStatusWarningContainer,
    required this.surfaceBase,
    required this.surfaceCard,
    required this.surfaceElevated,
    required this.surfaceSunken,
    required this.surfaceOverlay,
    required this.borderSubtle,
    required this.borderStrong,
    required this.borderFocus,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textOnBrand,
    required this.inputFill,
    required this.inputFillFocused,
    required this.scrim,
    required this.glassFill,
    required this.glassBorder,
    required this.shadow,
    required this.shimmerBase,
    required this.shimmerHighlight,
    required this.success,
    required this.danger,
  });

  final Color brandPrimary;
  final Color brandPrimaryLight;
  final Color brandPrimaryDark;
  final Color brandOnPrimary;
  final Color gradientStart;
  final Color gradientEnd;

  final Color statusUrgent;
  final Color statusUrgentContainer;
  final Color onStatusUrgentContainer;
  final Color statusFound;
  final Color statusFoundContainer;
  final Color onStatusFoundContainer;
  final Color statusWarning;
  final Color statusWarningContainer;
  final Color onStatusWarningContainer;

  final Color surfaceBase;
  final Color surfaceCard;
  final Color surfaceElevated;
  final Color surfaceSunken;
  final Color surfaceOverlay;

  final Color borderSubtle;
  final Color borderStrong;
  final Color borderFocus;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textOnBrand;

  final Color inputFill;
  final Color inputFillFocused;

  final Color scrim;
  final Color glassFill;
  final Color glassBorder;
  final Color shadow;

  final Color shimmerBase;
  final Color shimmerHighlight;

  final Color success;
  final Color danger;

  /// The "signal in the dark" gradient: ember fading into deep ink.
  /// Used sparingly — hero moments, the splash/logo mark, one signature
  /// glow — never as a generic decorative wash on every card.
  LinearGradient get brandGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gradientStart, gradientEnd],
  );

  @override
  AppColorTokens copyWith({
    Color? brandPrimary,
    Color? brandPrimaryLight,
    Color? brandPrimaryDark,
    Color? brandOnPrimary,
    Color? gradientStart,
    Color? gradientEnd,
    Color? statusUrgent,
    Color? statusUrgentContainer,
    Color? onStatusUrgentContainer,
    Color? statusFound,
    Color? statusFoundContainer,
    Color? onStatusFoundContainer,
    Color? statusWarning,
    Color? statusWarningContainer,
    Color? onStatusWarningContainer,
    Color? surfaceBase,
    Color? surfaceCard,
    Color? surfaceElevated,
    Color? surfaceSunken,
    Color? surfaceOverlay,
    Color? borderSubtle,
    Color? borderStrong,
    Color? borderFocus,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? textOnBrand,
    Color? inputFill,
    Color? inputFillFocused,
    Color? scrim,
    Color? glassFill,
    Color? glassBorder,
    Color? shadow,
    Color? shimmerBase,
    Color? shimmerHighlight,
    Color? success,
    Color? danger,
  }) {
    return AppColorTokens(
      brandPrimary: brandPrimary ?? this.brandPrimary,
      brandPrimaryLight: brandPrimaryLight ?? this.brandPrimaryLight,
      brandPrimaryDark: brandPrimaryDark ?? this.brandPrimaryDark,
      brandOnPrimary: brandOnPrimary ?? this.brandOnPrimary,
      gradientStart: gradientStart ?? this.gradientStart,
      gradientEnd: gradientEnd ?? this.gradientEnd,
      statusUrgent: statusUrgent ?? this.statusUrgent,
      statusUrgentContainer:
          statusUrgentContainer ?? this.statusUrgentContainer,
      onStatusUrgentContainer:
          onStatusUrgentContainer ?? this.onStatusUrgentContainer,
      statusFound: statusFound ?? this.statusFound,
      statusFoundContainer: statusFoundContainer ?? this.statusFoundContainer,
      onStatusFoundContainer:
          onStatusFoundContainer ?? this.onStatusFoundContainer,
      statusWarning: statusWarning ?? this.statusWarning,
      statusWarningContainer:
          statusWarningContainer ?? this.statusWarningContainer,
      onStatusWarningContainer:
          onStatusWarningContainer ?? this.onStatusWarningContainer,
      surfaceBase: surfaceBase ?? this.surfaceBase,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceSunken: surfaceSunken ?? this.surfaceSunken,
      surfaceOverlay: surfaceOverlay ?? this.surfaceOverlay,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderStrong: borderStrong ?? this.borderStrong,
      borderFocus: borderFocus ?? this.borderFocus,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      textOnBrand: textOnBrand ?? this.textOnBrand,
      inputFill: inputFill ?? this.inputFill,
      inputFillFocused: inputFillFocused ?? this.inputFillFocused,
      scrim: scrim ?? this.scrim,
      glassFill: glassFill ?? this.glassFill,
      glassBorder: glassBorder ?? this.glassBorder,
      shadow: shadow ?? this.shadow,
      shimmerBase: shimmerBase ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
      success: success ?? this.success,
      danger: danger ?? this.danger,
    );
  }

  @override
  AppColorTokens lerp(ThemeExtension<AppColorTokens>? other, double t) {
    if (other is! AppColorTokens) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColorTokens(
      brandPrimary: l(brandPrimary, other.brandPrimary),
      brandPrimaryLight: l(brandPrimaryLight, other.brandPrimaryLight),
      brandPrimaryDark: l(brandPrimaryDark, other.brandPrimaryDark),
      brandOnPrimary: l(brandOnPrimary, other.brandOnPrimary),
      gradientStart: l(gradientStart, other.gradientStart),
      gradientEnd: l(gradientEnd, other.gradientEnd),
      statusUrgent: l(statusUrgent, other.statusUrgent),
      statusUrgentContainer: l(
        statusUrgentContainer,
        other.statusUrgentContainer,
      ),
      onStatusUrgentContainer: l(
        onStatusUrgentContainer,
        other.onStatusUrgentContainer,
      ),
      statusFound: l(statusFound, other.statusFound),
      statusFoundContainer: l(statusFoundContainer, other.statusFoundContainer),
      onStatusFoundContainer: l(
        onStatusFoundContainer,
        other.onStatusFoundContainer,
      ),
      statusWarning: l(statusWarning, other.statusWarning),
      statusWarningContainer: l(
        statusWarningContainer,
        other.statusWarningContainer,
      ),
      onStatusWarningContainer: l(
        onStatusWarningContainer,
        other.onStatusWarningContainer,
      ),
      surfaceBase: l(surfaceBase, other.surfaceBase),
      surfaceCard: l(surfaceCard, other.surfaceCard),
      surfaceElevated: l(surfaceElevated, other.surfaceElevated),
      surfaceSunken: l(surfaceSunken, other.surfaceSunken),
      surfaceOverlay: l(surfaceOverlay, other.surfaceOverlay),
      borderSubtle: l(borderSubtle, other.borderSubtle),
      borderStrong: l(borderStrong, other.borderStrong),
      borderFocus: l(borderFocus, other.borderFocus),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      textMuted: l(textMuted, other.textMuted),
      textOnBrand: l(textOnBrand, other.textOnBrand),
      inputFill: l(inputFill, other.inputFill),
      inputFillFocused: l(inputFillFocused, other.inputFillFocused),
      scrim: l(scrim, other.scrim),
      glassFill: l(glassFill, other.glassFill),
      glassBorder: l(glassBorder, other.glassBorder),
      shadow: l(shadow, other.shadow),
      shimmerBase: l(shimmerBase, other.shimmerBase),
      shimmerHighlight: l(shimmerHighlight, other.shimmerHighlight),
      success: l(success, other.success),
      danger: l(danger, other.danger),
    );
  }
}

// ---------------------------------------------------------------------------
// Base hues — the ember (brand) family. One warm copper hue, four tonal
// steps of it, reused deliberately instead of inventing a new orange per
// screen.
// ---------------------------------------------------------------------------
const _ember = Color(0xFFA85814); // mid copper — light mode's primary
const _emberLight = Color(0xFFCB812E); // lighter copper — secondary tint
const _emberDeep = Color(0xFF6B3B0C); // deep pressed copper
const _emberBright = Color(0xFFE2965A); // bright ember — dark mode's primary
const _emberBrighter = Color(0xFFF0B27E); // brightest ember — dark focus/tint

const lightAppColorTokens = AppColorTokens(
  brandPrimary: _ember,
  brandPrimaryLight: _emberLight,
  brandPrimaryDark: _emberDeep,
  brandOnPrimary: Color(0xFFFFF8EE),
  gradientStart: _emberLight,
  gradientEnd: Color(0xFF123A34),
  statusUrgent: Color(0xFFB3253D),
  statusUrgentContainer: Color(0xFFFBEAEA),
  onStatusUrgentContainer: Color(0xFFB3253D),
  statusFound: Color(0xFF1C7A5E),
  statusFoundContainer: Color(0xFFE5F5EE),
  onStatusFoundContainer: Color(0xFF1C7A5E),
  statusWarning: Color(0xFFC99A24),
  statusWarningContainer: Color(0xFFFBF3DC),
  onStatusWarningContainer: Color(0xFFC99A24),
  surfaceBase: Color(0xFFF1F5F4),
  surfaceCard: Color(0xFFFBFDFC),
  surfaceElevated: Color(0xFFF5F9F8),
  surfaceSunken: Color(0xFFE7EEEC),
  surfaceOverlay: Color(0xFFFCFEFD),
  borderSubtle: Color(0xFFE3EBE9),
  borderStrong: Color(0xFFC9D6D3),
  borderFocus: _ember,
  textPrimary: Color(0xFF16211F),
  textSecondary: Color(0xFF45564F),
  textMuted: Color(0xFF6F8079),
  textOnBrand: Color(0xFFFFF8EE),
  inputFill: Color(0xFFF5F9F8),
  inputFillFocused: Color(0xFFFBEDE0),
  scrim: Color(0x66101917),
  glassFill: Color(0xCCFBFDFC),
  glassBorder: Color(0x33163F38),
  shadow: Color(0xFF12302B),
  shimmerBase: Color(0xFFE7EEEC),
  shimmerHighlight: Color(0xFFF5F9F8),
  success: Color(0xFF1C7A5E),
  danger: Color(0xFFB3253D),
);

const darkAppColorTokens = AppColorTokens(
  brandPrimary: _emberBright,
  brandPrimaryLight: _emberBrighter,
  brandPrimaryDark: _ember,
  brandOnPrimary: Color(0xFF201206),
  gradientStart: _emberBrighter,
  gradientEnd: Color(0xFF0A1613),
  statusUrgent: Color(0xFFE0536A),
  statusUrgentContainer: Color(0xFF3A1620),
  onStatusUrgentContainer: Color(0xFFF2909F),
  statusFound: Color(0xFF3FAE8B),
  statusFoundContainer: Color(0xFF123A2E),
  onStatusFoundContainer: Color(0xFF7FD9BA),
  statusWarning: Color(0xFFE0B23C),
  statusWarningContainer: Color(0xFF3A2E10),
  onStatusWarningContainer: Color(0xFFF2D48A),
  surfaceBase: Color(0xFF0A1613),
  surfaceCard: Color(0xFF10201C),
  surfaceElevated: Color(0xFF16302A),
  surfaceSunken: Color(0xFF060D0B),
  surfaceOverlay: Color(0xFF10201C),
  borderSubtle: Color(0xFF1B332D),
  borderStrong: Color(0xFF2C4C43),
  borderFocus: _emberBrighter,
  textPrimary: Color(0xFFEAF3EF),
  textSecondary: Color(0xFFAFC4BC),
  textMuted: Color(0xFF7E958C),
  textOnBrand: Color(0xFF201206),
  inputFill: Color(0xFF10201C),
  inputFillFocused: Color(0xFF2A1B0E),
  scrim: Color(0x99050B09),
  glassFill: Color(0xB310201C),
  glassBorder: Color(0x33E2965A),
  shadow: Color(0xFF000000),
  shimmerBase: Color(0xFF16302A),
  shimmerHighlight: Color(0xFF22443B),
  success: Color(0xFF3FAE8B),
  danger: Color(0xFFE0536A),
);
