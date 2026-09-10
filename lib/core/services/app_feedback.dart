import 'package:flutter/services.dart';
import 'package:mafqud/core/services/app_settings_store.dart';

class AppFeedback {
  const AppFeedback._();

  static void selection() {
    if (AppSettingsStore.instance.soundVibrationEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  static void light() {
    if (AppSettingsStore.instance.soundVibrationEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  static void medium() {
    if (AppSettingsStore.instance.soundVibrationEnabled) {
      HapticFeedback.mediumImpact();
    }
  }

  static void heavy() {
    if (AppSettingsStore.instance.soundVibrationEnabled) {
      HapticFeedback.heavyImpact();
    }
  }
}
