import 'package:flutter/material.dart';
import 'package:mafqud/generated/l10n.dart';

extension LocalizationExtension on BuildContext {
  S get l10n => S.of(this);
}
