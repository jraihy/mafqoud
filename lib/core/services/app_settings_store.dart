import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettingsStore extends ChangeNotifier {
  AppSettingsStore._();
  static final AppSettingsStore instance = AppSettingsStore._();

  static const _kNotifications = 'settings_notifications';
  static const _kSoundVibration = 'settings_sound_vibration';
  static const _kEmailDigest = 'settings_email_digest';
  static const _kLocation = 'settings_location';
  static const _kDarkMode = 'settings_dark_mode';
  static const _kLocale = 'settings_locale';
  static const _kHideEmail = 'settings_hide_email';
  static const _kHidePhone = 'settings_hide_phone';
  static const _kRememberMe = 'settings_remember_me';

  bool notificationsEnabled = true;
  bool soundVibrationEnabled = true;
  bool emailDigestEnabled = false;
  bool locationEnabled = false;
  bool darkModeEnabled = false;
  bool hideEmail = false;
  bool hidePhone = false;
  bool rememberMe = true;
  String localeCode = _systemLocaleCode();

  SharedPreferences? _prefs;
  bool _loaded = false;
  bool get isLoaded => _loaded;

  Future<SharedPreferences> _getPrefs() async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<void> _persistBool(String key, bool value) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setBool(key, value);
    } catch (e) {
      debugPrint('Failed to persist setting $key: $e');
    }
  }

  Future<void> _persistString(String key, String value) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(key, value);
    } catch (e) {
      debugPrint('Failed to persist setting $key: $e');
    }
  }

  Future<void> load() async {
    final prefs = await _getPrefs();
    notificationsEnabled = prefs.getBool(_kNotifications) ?? true;
    soundVibrationEnabled = prefs.getBool(_kSoundVibration) ?? true;
    emailDigestEnabled = prefs.getBool(_kEmailDigest) ?? false;
    locationEnabled = prefs.getBool(_kLocation) ?? false;
    darkModeEnabled = prefs.getBool(_kDarkMode) ?? false;
    hideEmail = prefs.getBool(_kHideEmail) ?? false;
    hidePhone = prefs.getBool(_kHidePhone) ?? false;
    rememberMe = prefs.getBool(_kRememberMe) ?? true;
    localeCode = prefs.getString(_kLocale) ?? _systemLocaleCode();
    _loaded = true;
    notifyListeners();
  }

  Future<void> setNotifications(bool value) async {
    if (notificationsEnabled == value) return;
    notificationsEnabled = value;
    notifyListeners();
    await _persistBool(_kNotifications, value);
  }

  Future<void> setSoundVibration(bool value) async {
    if (soundVibrationEnabled == value) return;
    soundVibrationEnabled = value;
    notifyListeners();
    await _persistBool(_kSoundVibration, value);
  }

  Future<void> setEmailDigest(bool value) async {
    if (emailDigestEnabled == value) return;
    emailDigestEnabled = value;
    notifyListeners();
    await _persistBool(_kEmailDigest, value);
  }

  Future<void> setLocation(bool value) async {
    if (locationEnabled == value) return;
    locationEnabled = value;
    notifyListeners();
    await _persistBool(_kLocation, value);
  }

  Future<void> setDarkMode(bool value) async {
    if (darkModeEnabled == value) return;
    darkModeEnabled = value;
    notifyListeners();
    await _persistBool(_kDarkMode, value);
  }

  Future<void> setLocale(String code) async {
    if (localeCode == code) return;
    localeCode = code;
    notifyListeners();
    await _persistString(_kLocale, code);
  }

  Future<void> setHideEmail(bool value) async {
    if (hideEmail == value) return;
    hideEmail = value;
    notifyListeners();
    await _persistBool(_kHideEmail, value);
  }

  Future<void> setHidePhone(bool value) async {
    if (hidePhone == value) return;
    hidePhone = value;
    notifyListeners();
    await _persistBool(_kHidePhone, value);
  }

  Future<void> setRememberMe(bool value) async {
    if (rememberMe == value) return;
    rememberMe = value;
    notifyListeners();
    await _persistBool(_kRememberMe, value);
  }

  bool get isArabic =>
      localeCode.toLowerCase().split(RegExp('[_-]')).first == 'ar';

  static String _systemLocaleCode() {
    final languageCode = PlatformDispatcher.instance.locale.languageCode
        .toLowerCase();
    return languageCode == 'ar' ? 'ar' : 'en';
  }
}
