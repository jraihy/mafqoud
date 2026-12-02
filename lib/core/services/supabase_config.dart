import 'package:flutter/foundation.dart';

class SupabaseConfig {
  static const _defaultUrl = 'https://dsbfmdylkzshnprcnirv.supabase.co';
  static const _defaultAnonKey =
      'sb_publishable_Dxa8aJtdNy7xbdfR0PQY6Q_NGy_M8xw';
  static const _urlOverride = String.fromEnvironment('SUPABASE_URL');
  static const _anonKeyOverride = String.fromEnvironment('SUPABASE_ANON_KEY');

  static String get url => _urlOverride.isEmpty ? _defaultUrl : _urlOverride;
  static String get anonKey =>
      _anonKeyOverride.isEmpty ? _defaultAnonKey : _anonKeyOverride;
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue:
        '748404924837-lbqgut883ntnm9uc5ssk333dbd3oh5m0.apps.googleusercontent.com',
  );
  static const googleClientId = String.fromEnvironment('GOOGLE_CLIENT_ID');
  static const _configuredAuthRedirectUrl = String.fromEnvironment(
    'SUPABASE_AUTH_REDIRECT_URL',
  );
  static const _nativeAuthRedirectUrl = 'com.mafqud.app://auth-callback';

  static String get authRedirectUrl {
    if (_configuredAuthRedirectUrl.isNotEmpty) {
      return _configuredAuthRedirectUrl;
    }
    return kIsWeb ? Uri.base.origin : _nativeAuthRedirectUrl;
  }

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
