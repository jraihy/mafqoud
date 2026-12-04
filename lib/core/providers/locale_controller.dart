import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/core/services/app_settings_store.dart';

class LocaleController extends Notifier<Locale> {
  AppSettingsStore get _settings => AppSettingsStore.instance;

  @override
  Locale build() {
    void sync() {
      if (!ref.mounted) return;
      state = Locale(_settings.localeCode);
    }
    _settings.addListener(sync);
    ref.onDispose(() => _settings.removeListener(sync));
    return Locale(_settings.localeCode);
  }

  Future<void> setLocale(String code) => _settings.setLocale(code);
}

final localeControllerProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

final isArabicProvider = Provider<bool>(
  (ref) => ref.watch(localeControllerProvider).languageCode == 'ar',
);
