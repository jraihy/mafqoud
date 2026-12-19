import 'package:material_ui/material_ui.dart';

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
// Base hues — the deep royal navy-blue brand family.
// ---------------------------------------------------------------------------
const _brand = Color(0xFF0F3D7A); // dark blue — light mode's primary
const _brandLight = Color(0xFF1E5CB3); // medium blue — secondary tint
const _brandDeep = Color(0xFF09254D); // deep pressed navy
const _brandBright = Color(0xFF4D8DF7); // luminous blue — dark mode's primary
const _brandBrighter = Color(0xFF7FB0FF); // brightest blue — dark focus/tint

const lightAppColorTokens = AppColorTokens(
  brandPrimary: _brand,
  brandPrimaryLight: _brandLight,
  brandPrimaryDark: _brandDeep,
  brandOnPrimary: Color(0xFFFFFFFF),
  gradientStart: _brandLight,
  gradientEnd: _brandDeep,
  statusUrgent: Color(0xFFB3253D),
  statusUrgentContainer: Color(0xFFFBEAEA),
  onStatusUrgentContainer: Color(0xFFB3253D),
  statusFound: Color(0xFF1C7A5E),
  statusFoundContainer: Color(0xFFE5F5EE),
  onStatusFoundContainer: Color(0xFF1C7A5E),
  statusWarning: Color(0xFFC99A24),
  statusWarningContainer: Color(0xFFFBF3DC),
  onStatusWarningContainer: Color(0xFFC99A24),
  surfaceBase: Color(0xFFFFFFFF),
  surfaceCard: Color(0xFFFFFFFF),
  surfaceElevated: Color(0xFFF6F8FC),
  surfaceSunken: Color(0xFFEEF2F8),
  surfaceOverlay: Color(0xFFFFFFFF),
  borderSubtle: Color(0xFFE5EAF2),
  borderStrong: Color(0xFFC8D3E3),
  borderFocus: _brand,
  textPrimary: Color(0xFF0D1B2A),
  textSecondary: Color(0xFF41546B),
  textMuted: Color(0xFF6E8096),
  textOnBrand: Color(0xFFFFFFFF),
  inputFill: Color(0xFFF6F8FC),
  inputFillFocused: Color(0xFFEAF1FB),
  scrim: Color(0x66091526),
  glassFill: Color(0xCCFFFFFF),
  glassBorder: Color(0x330F3D7A),
  shadow: Color(0xFF0B2242),
  shimmerBase: Color(0xFFE9EEF6),
  shimmerHighlight: Color(0xFFF7F9FC),
  success: Color(0xFF1C7A5E),
  danger: Color(0xFFB3253D),
);

const darkAppColorTokens = AppColorTokens(
  brandPrimary: _brandBright,
  brandPrimaryLight: _brandBrighter,
  brandPrimaryDark: _brand,
  brandOnPrimary: Color(0xFF06162D),
  gradientStart: _brandLight,
  gradientEnd: Color(0xFF071324),
  statusUrgent: Color(0xFFE0536A),
  statusUrgentContainer: Color(0xFF3A1620),
  onStatusUrgentContainer: Color(0xFFF2909F),
  statusFound: Color(0xFF3FAE8B),
  statusFoundContainer: Color(0xFF123A2E),
  onStatusFoundContainer: Color(0xFF7FD9BA),
  statusWarning: Color(0xFFE0B23C),
  statusWarningContainer: Color(0xFF3A2E10),
  onStatusWarningContainer: Color(0xFFF2D48A),
  surfaceBase: Color(0xFF07111F),
  surfaceCard: Color(0xFF0E1B2E),
  surfaceElevated: Color(0xFF15263F),
  surfaceSunken: Color(0xFF040B14),
  surfaceOverlay: Color(0xFF0E1B2E),
  borderSubtle: Color(0xFF1B2E4A),
  borderStrong: Color(0xFF2C456B),
  borderFocus: _brandBrighter,
  textPrimary: Color(0xFFF0F4FA),
  textSecondary: Color(0xFFB0C0D6),
  textMuted: Color(0xFF7B90AB),
  textOnBrand: Color(0xFFFFFFFF),
  inputFill: Color(0xFF0E1B2E),
  inputFillFocused: Color(0xFF132948),
  scrim: Color(0x99030811),
  glassFill: Color(0xB30E1B2E),
  glassBorder: Color(0x334D8DF7),
  shadow: Color(0xFF000000),
  shimmerBase: Color(0xFF15263F),
  shimmerHighlight: Color(0xFF1F3659),
  success: Color(0xFF3FAE8B),
  danger: Color(0xFFE0536A),
);
