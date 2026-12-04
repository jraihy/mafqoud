import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/core/services/app_settings_store.dart';

/// Riverpod-facing reactive view of [AppSettingsStore.darkModeEnabled].
///
/// [AppSettingsStore] remains the single persisted source of truth (it's
/// already wired into every existing screen across the app), so this
/// controller does NOT duplicate storage — it just mirrors the store's
/// notifications into Riverpod and forwards writes back to it. This
/// means the dark-mode switch keeps working identically whether it's
/// flipped from an old `ChangeNotifier`-based screen or a new
/// `ConsumerWidget` screen: there is only ever one value in memory.
class ThemeModeController extends Notifier<ThemeMode> {
  AppSettingsStore get _settings => AppSettingsStore.instance;

  @override
  ThemeMode build() {
    void sync() {
      if (!ref.mounted) return;
      state = _settings.darkModeEnabled ? ThemeMode.dark : ThemeMode.light;
    }
    _settings.addListener(sync);
    ref.onDispose(() => _settings.removeListener(sync));
    return _settings.darkModeEnabled ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> setDarkMode(bool enabled) => _settings.setDarkMode(enabled);

  Future<void> toggleDark() => setDarkMode(!_settings.darkModeEnabled);
}

final themeModeControllerProvider =
    NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);
