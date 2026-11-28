import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/core/constants/app_strings.dart';
import 'package:mafqud/core/navigation/root_navigator.dart';
import 'package:mafqud/core/services/app_settings_store.dart';
import 'package:mafqud/core/services/auth_session.dart';
import 'package:mafqud/core/services/push_notifications_service.dart';
import 'package:mafqud/core/services/app_notifications_store.dart';
import 'package:mafqud/core/theme/app_theme.dart';
import 'package:mafqud/core/widgets/firebase_setup_required_page.dart';
import 'package:mafqud/features/auth/presentation/pages/email_verification_pending_page.dart';
import 'package:mafqud/features/auth/presentation/pages/login_page.dart';
import 'package:mafqud/features/posts/presentation/pages/home_page.dart';
import 'package:mafqud/features/posts/presentation/pages/post_detail_page.dart';
import 'package:mafqud/firebase_options.dart';
import 'package:mafqud/generated/l10n.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSettingsStore.instance.load();
  await AppNotificationsStore.instance.load();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // "Are you human?" without a visible CAPTCHA — Play Integrity
    // (Android) / App Attest (iOS) silently attest that requests come
    // from a real, unmodified copy of this app on a real device.
    // Enforcement itself is a Console toggle, not code — see
    // README_PHASE7.md for the exact steps and why it's off by
    // default until you flip it (turning it on before every client
    // has the SDK integrated would lock out real users).
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleAppAttestProvider(),
    );

    // OneSignal is initialized after Firebase so Firebase Auth remains the
    // source of identity while OneSignal handles push delivery.
    await PushNotificationsService.instance.initialize();
    runApp(const ProviderScope(child: MafqudApp()));
  } catch (error) {
    // Firebase isn't configured yet (placeholder firebase_options.dart).
    // Show clear setup instructions instead of a crash/white screen.
    runApp(FirebaseSetupRequiredPage(error: error));
  }
}

String? _extractPostId(String? rawRoute) {
  if (rawRoute == null || rawRoute.isEmpty) return null;
  final uri = Uri.tryParse(rawRoute);
  if (uri == null) return null;
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (uri.scheme == 'mafqud' && uri.host == 'post' && segments.isNotEmpty) {
    return segments.first.split('?').first.split('#').first;
  }
  final postIndex = segments.indexOf('post');
  if (postIndex != -1 && postIndex + 1 < segments.length) {
    return segments[postIndex + 1].split('?').first.split('#').first;
  }
  return null;
}

class MafqudApp extends StatefulWidget {
  const MafqudApp({super.key});

  @override
  State<MafqudApp> createState() => _MafqudAppState();
}

class _MafqudAppState extends State<MafqudApp> with WidgetsBindingObserver {
  final _settings = AppSettingsStore.instance;
  final _auth = AuthSession.instance;
  String? _pushInitializedForUid;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _settings.addListener(_rebuild);
    _auth.addListener(_onAuthChanged);
    _onNavigatorReady();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settings.removeListener(_rebuild);
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }

  @override
  Future<bool> didPushRouteInformation(
    RouteInformation routeInformation,
  ) async {
    final location = routeInformation.uri.toString();
    _handleIncomingRoute(location);
    return true;
  }

  @override
  Future<bool> didPushRoute(String route) async {
    _handleIncomingRoute(route);
    return true;
  }

  void _handleIncomingRoute(String rawRoute) {
    final postId = _extractPostId(rawRoute);
    if (postId != null && postId.isNotEmpty) {
      rootNavigatorKey.currentState?.push(
        MaterialPageRoute(builder: (_) => PostDetailPage(postId: postId)),
      );
    }
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _onNavigatorReady() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        PushNotificationsService.instance.onNavigatorReady();
      }
    });
  }

  void _onAuthChanged() {
    _rebuild();
    _syncPushRegistration();
  }

  /// Registers this device for push once per signed-in uid (not on
  /// every rebuild), and unregisters when signing out.
  void _syncPushRegistration() {
    final currentUid = _auth.currentUid;
    if (currentUid != null && _pushInitializedForUid != currentUid) {
      _pushInitializedForUid = currentUid;
      PushNotificationsService.instance.initializeForUser(
        currentUid,
        notificationsEnabled: _settings.notificationsEnabled,
      );
    } else if (currentUid == null && _pushInitializedForUid != null) {
      PushNotificationsService.instance.unregisterForUser();
      _pushInitializedForUid = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Locale(_settings.localeCode);

    return MaterialApp(
      navigatorKey: rootNavigatorKey,
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _settings.darkModeEnabled ? ThemeMode.dark : ThemeMode.light,
      locale: locale,
      supportedLocales: S.delegate.supportedLocales,
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return Directionality(
          textDirection: _settings.isArabic
              ? TextDirection.rtl
              : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        );
      },
      onGenerateRoute: (settings) {
        final postId = _extractPostId(settings.name);
        if (postId != null && postId.isNotEmpty) {
          return MaterialPageRoute(
            builder: (_) => PostDetailPage(postId: postId),
            settings: settings,
          );
        }
        return null;
      },
      home: !_auth.isReady
          ? const _SplashScreen()
          : (!_auth.isLoggedIn
                ? const MafqudLoginPage()
                : (_auth.emailVerified
                      ? const MafqudHomePage()
                      : const EmailVerificationPendingPage())),
    );
  }
}

/// Brief loading state shown only until the first Firebase auth-state
/// event arrives, so an already-signed-in user never sees a flash of
/// the login screen on cold start.
class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
