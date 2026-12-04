import 'package:material_ui/material_ui.dart';
import 'package:mafqud/generated/l10n.dart';

extension LocalizationExtension on BuildContext {
  S get l10n => S.of(this);
}
