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

  bool notificationsEnabled = true;
  bool soundVibrationEnabled = true;
  bool emailDigestEnabled = false;
  bool locationEnabled = false;
  bool darkModeEnabled = false;
  bool hideEmail = false;
  bool hidePhone = false;
  String localeCode = 'ar';

  bool _loaded = false;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    notificationsEnabled = prefs.getBool(_kNotifications) ?? false;
    soundVibrationEnabled = prefs.getBool(_kSoundVibration) ?? true;
    emailDigestEnabled = prefs.getBool(_kEmailDigest) ?? false;
    locationEnabled = prefs.getBool(_kLocation) ?? false;
    darkModeEnabled = prefs.getBool(_kDarkMode) ?? true;
    hideEmail = prefs.getBool(_kHideEmail) ?? false;
    hidePhone = prefs.getBool(_kHidePhone) ?? false;
    localeCode = prefs.getString(_kLocale) ?? 'en';
    _loaded = true;
    notifyListeners();
  }

  Future<void> setNotifications(bool value) async {
    notificationsEnabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kNotifications, value);
  }

  Future<void> setSoundVibration(bool value) async {
    soundVibrationEnabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSoundVibration, value);
  }

  Future<void> setEmailDigest(bool value) async {
    emailDigestEnabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kEmailDigest, value);
  }

  Future<void> setLocation(bool value) async {
    locationEnabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kLocation, value);
  }

  Future<void> setDarkMode(bool value) async {
    darkModeEnabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDarkMode, value);
  }

  Future<void> setLocale(String code) async {
    localeCode = code;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLocale, code);
  }

  Future<void> setHideEmail(bool value) async {
    hideEmail = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kHideEmail, value);
  }

  Future<void> setHidePhone(bool value) async {
    hidePhone = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kHidePhone, value);
  }

  bool get isArabic => localeCode == 'ar';
}
