import 'package:material_ui/material_ui.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';

export 'package:mafqud/core/l10n/l10n_extension.dart';
export 'package:mafqud/generated/l10n.dart';

/// `context.tokens.brandPrimary` instead of
/// `Theme.of(context).extension<AppColorTokens>()!.brandPrimary` everywhere.
extension AppThemeContextX on BuildContext {
  AppColorTokens get tokens {
    final tokens = Theme.of(this).extension<AppColorTokens>();
    assert(
      tokens != null,
      'AppColorTokens missing from ThemeData — check app_theme.dart',
    );
    return tokens ?? lightAppColorTokens;
  }

  ThemeData get theme => Theme.of(this);
  TextTheme get textStyles => Theme.of(this).textTheme;
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
  Size get screenSize => MediaQuery.sizeOf(this);
}
