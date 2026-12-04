import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:mafqud/core/theme/app_dimens.dart';

/// Central theme factory. This is the ONLY place `ThemeData` is built.
/// Every screen must consume colors through `Theme.of(context)` /
/// `context.tokens` — never redeclare a palette locally.
///
/// Restraint note: almost everything here stays flat and quiet
/// (elevation 0, border-defined cards, no per-widget shadows) on
/// purpose. The one deliberate flourish is the warm ember glow under
/// primary actions (`elevatedButtonTheme`, `floatingActionButtonTheme`)
/// — the "signal" moment — so it keeps its impact instead of competing
/// with a dozen identical drop shadows.
abstract final class AppTheme {
  static ThemeData get light => _build(lightAppColorTokens, Brightness.light);
  static ThemeData get dark => _build(darkAppColorTokens, Brightness.dark);

  static ThemeData _build(AppColorTokens t, Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: t.brandPrimary,
          brightness: brightness,
        ).copyWith(
          primary: t.brandPrimary,
          onPrimary: t.brandOnPrimary,
          secondary: t.brandPrimaryLight,
          surface: t.surfaceCard,
          onSurface: t.textPrimary,
          error: t.danger,
          onError: t.brandOnPrimary,
          outline: t.borderStrong,
          outlineVariant: t.borderSubtle,
        );

    final baseTextTheme = GoogleFonts.tajawalTextTheme(
      isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
    );

    final textTheme = baseTextTheme.copyWith(
      displayLarge: baseTextTheme.displayLarge?.copyWith(
        fontWeight: FontWeight.w900,
        color: t.textPrimary,
      ),
      headlineMedium: baseTextTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w900,
        color: t.textPrimary,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
        color: t.textPrimary,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: t.textPrimary,
      ),
      bodyLarge: baseTextTheme.bodyLarge?.copyWith(
        color: t.textPrimary,
        height: 1.55,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        color: t.textSecondary,
        height: 1.6,
      ),
      bodySmall: baseTextTheme.bodySmall?.copyWith(
        color: t.textMuted,
        height: 1.5,
      ),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w700,
        color: t.textPrimary,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: t.surfaceBase,
      canvasColor: t.surfaceBase,
      // Kept in sync with the tokens explicitly: many still-unmigrated
      // screens read `Theme.of(context).hintColor` / `.dividerColor`
      // directly rather than through `context.tokens`, and Flutter's
      // defaults for these two properties do NOT automatically follow
      // `ColorScheme` — without this they'd look inconsistent in dark mode.
      hintColor: t.textMuted,
      dividerColor: t.borderSubtle,
      splashFactory: InkSparkle.splashFactory,
      textTheme: textTheme,
      fontFamily: GoogleFonts.tajawal().fontFamily,
      extensions: [t],

      appBarTheme: AppBarTheme(
        backgroundColor: t.surfaceCard,
        foregroundColor: t.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: t.surfaceCard,
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        titleTextStyle: GoogleFonts.tajawal(
          fontSize: 18,
          fontWeight: FontWeight.w900,
          color: t.textPrimary,
        ),
        iconTheme: IconThemeData(color: t.textPrimary),
      ),

      // The one deliberate glow in the whole theme: a warm ember shadow
      // under primary actions, like a signal catching light. Every other
      // surface in this file stays flat — this is what keeps it reading
      // as intentional instead of decorative.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: t.brandPrimary,
          foregroundColor: t.textOnBrand,
          disabledBackgroundColor: t.borderStrong,
          disabledForegroundColor: t.textMuted,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          elevation: 3,
          shadowColor: t.brandPrimary.withValues(alpha: isDark ? 0.45 : 0.30),
          textStyle: GoogleFonts.tajawal(
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: t.brandPrimary,
          side: BorderSide(color: t.brandPrimary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg - 2),
          textStyle: GoogleFonts.tajawal(fontWeight: FontWeight.w700),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: t.brandPrimary,
          textStyle: GoogleFonts.tajawal(fontWeight: FontWeight.w700),
        ),
      ),

      // A glowing circular beacon — the FAB is the natural home for the
      // "start a search / report a case" action, so it gets to look like
      // the signal the whole palette is named after.
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: t.brandPrimary,
        foregroundColor: t.textOnBrand,
        elevation: 4,
        focusElevation: 6,
        hoverElevation: 6,
        highlightElevation: 8,
        splashColor: t.brandOnPrimary.withValues(alpha: 0.2),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.inputFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: t.borderStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: t.borderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: t.borderFocus, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: t.danger, width: 1.4),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: t.danger, width: 1.8),
        ),
        hintStyle: TextStyle(color: t.textMuted, fontSize: 14),
        labelStyle: TextStyle(color: t.textSecondary, fontSize: 13),
        floatingLabelStyle: TextStyle(
          color: t.brandPrimary,
          fontWeight: FontWeight.w700,
        ),
        prefixIconColor: t.textMuted,
        suffixIconColor: t.textMuted,
      ),

      // Flat, border-defined cards — no shadow. This is deliberate: a
      // uniform soft grey shadow under every card is the single fastest
      // tell of a templated UI. Hierarchy here comes from the border and
      // surface tone, not from stacked elevation.
      cardTheme: CardThemeData(
        color: t.surfaceCard,
        elevation: 0,
        shadowColor: t.shadow.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: t.borderSubtle),
        ),
        margin: EdgeInsets.zero,
      ),

      dividerTheme: DividerThemeData(
        color: t.borderSubtle,
        thickness: 1,
        space: 0,
      ),

      chipTheme: ChipThemeData(
        backgroundColor: t.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        side: BorderSide.none,
        labelStyle: GoogleFonts.tajawal(
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: t.textPrimary,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? t.brandOnPrimary
              : t.surfaceElevated,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? t.brandPrimary
              : t.borderStrong,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: t.textPrimary,
        contentTextStyle: GoogleFonts.tajawal(
          color: t.surfaceCard,
          fontWeight: FontWeight.w600,
        ),
        behavior: SnackBarBehavior.floating,
        // Softer/rounder than the structural cards on purpose — a
        // snackbar is transient, not procedural, so it earns the calmer
        // end of the radius scale.
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.soft),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: t.surfaceCard,
        surfaceTintColor: t.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.surfaceCard,
        surfaceTintColor: t.surfaceCard,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(color: t.brandPrimary),

      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: t.surfaceCard,
        selectedItemColor: t.brandPrimary,
        unselectedItemColor: t.textMuted,
        showUnselectedLabels: true,
        elevation: 8,
        type: BottomNavigationBarType.fixed,
      ),

      listTileTheme: ListTileThemeData(
        iconColor: t.textMuted,
        textColor: t.textPrimary,
      ),

      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? t.brandPrimary
              : Colors.transparent,
        ),
        side: BorderSide(color: t.borderStrong, width: 1.6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );
  }
}
