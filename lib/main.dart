import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:forui/forui.dart';
import 'package:mafqud/core/theme/app_theme.dart';
import 'package:mafqud/core/constants/app_strings.dart';
import 'package:mafqud/core/navigation/root_navigator.dart';
import 'package:mafqud/core/providers/online_member_count_provider.dart';
import 'package:mafqud/core/services/app_settings_store.dart';
import 'package:mafqud/core/services/auth_session.dart';
import 'package:mafqud/core/services/error_reporting_service.dart';
import 'package:mafqud/core/services/push_notifications_service.dart';
import 'package:mafqud/core/services/app_notifications_store.dart';
import 'package:mafqud/core/services/supabase_config.dart';
import 'package:mafqud/core/widgets/supabase_setup_required_page.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/auth/presentation/pages/email_verification_pending_page.dart';
import 'package:mafqud/features/auth/presentation/pages/login_page.dart';
import 'package:mafqud/features/auth/presentation/pages/password_recovery_page.dart';
import 'package:mafqud/features/posts/presentation/pages/home_page.dart';
import 'package:mafqud/features/posts/presentation/pages/post_detail_page.dart';
import 'package:mafqud/features/profile/presentation/pages/banned_account_page.dart';
import 'package:mafqud/generated/l10n.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ErrorReportingService.instance.install();
  try {
    await AppSettingsStore.instance.load();
    await AppNotificationsStore.instance.load();

    if (!SupabaseConfig.isConfigured) {
      runApp(const SupabaseSetupRequiredPage());
      return;
    }

    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
    );
    if (!AppSettingsStore.instance.rememberMe &&
        Supabase.instance.client.auth.currentSession != null) {
      await Supabase.instance.client.auth.signOut();
    }
    runApp(const ProviderScope(child: MafqudApp()));
    unawaited(
      PushNotificationsService.instance.initialize().catchError((
        Object error,
        StackTrace stackTrace,
      ) {
        debugPrint('Push notifications initialization failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      }),
    );
  } catch (error, stackTrace) {
    debugPrint('Application startup failed: $error');
    debugPrintStack(stackTrace: stackTrace);
    runApp(const _StartupFailureApp());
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
  late final StreamSubscription<AuthState> _authRouteSubscription;
  bool _passwordRecoveryPending = false;
  bool _isRecoveryPageOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _settings.addListener(_rebuild);
    _auth.addListener(_onAuthChanged);
    _authRouteSubscription = Supabase.instance.client.auth.onAuthStateChange
        .listen((state) {
          if (state.event == AuthChangeEvent.passwordRecovery &&
              !_isRecoveryPageOpen) {
            _passwordRecoveryPending = true;
            _showPasswordRecovery();
          }
        });
    if (_auth.isLoggedIn) {
      _syncPushRegistration();
    }
    _onNavigatorReady();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settings.removeListener(_rebuild);
    _auth.removeListener(_onAuthChanged);
    _authRouteSubscription.cancel();
    super.dispose();
  }

  @override
  Future<bool> didPushRouteInformation(
    RouteInformation routeInformation,
  ) async {
    final location = routeInformation.uri.toString();
    return _handleIncomingRoute(location);
  }

  @override
  Future<bool> didPushRoute(String route) async {
    return _handleIncomingRoute(route);
  }

  bool _handleIncomingRoute(String rawRoute) {
    final postId = _extractPostId(rawRoute);
    if (postId == null || postId.isEmpty) return false;
    if (_auth.isLoggedIn && _auth.emailVerified) {
      rootNavigatorKey.currentState?.push(
        MaterialPageRoute(builder: (_) => PostDetailPage(postId: postId)),
      );
    }
    return true;
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _onNavigatorReady() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        PushNotificationsService.instance.onNavigatorReady();
        _showPasswordRecovery();
      }
    });
  }

  void _showPasswordRecovery() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_passwordRecoveryPending || _isRecoveryPageOpen) return;
      final navigator = rootNavigatorKey.currentState;
      if (navigator == null) return;
      _passwordRecoveryPending = false;
      _isRecoveryPageOpen = true;
      navigator
          .push(MaterialPageRoute(builder: (_) => const PasswordRecoveryPage()))
          .whenComplete(() {
            _isRecoveryPageOpen = false;
          });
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
    final foruiTheme = _settings.darkModeEnabled
        ? FTheme.neutral.dark.touch
        : FTheme.neutral.light.touch;
    final mafqudTheme = FThemeData(
      colors: foruiTheme.colors.copyWith(
        primary: const Color(0xFF2563EB),
        primaryForeground: const Color(0xFFFFFFFF),
      ),
      touch: true,
      debugLabel: _settings.darkModeEnabled ? 'Mafqud Dark' : 'Mafqud Light',
      typography: foruiTheme.typography,
      icons: foruiTheme.icons,
      style: foruiTheme.style,
    );

    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp(
          navigatorKey: rootNavigatorKey,
          title: AppStrings.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: _settings.darkModeEnabled
              ? ThemeMode.dark
              : ThemeMode.light,
          locale: locale,
          supportedLocales: S.delegate.supportedLocales,
          localizationsDelegates: [
            S.delegate,
            ...FLocalizations.localizationsDelegates,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            return FTheme(
              data: mafqudTheme,
              child: FToaster(
                child: FTooltipGroup(
                  child: Directionality(
                    textDirection: _settings.isArabic
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
              ),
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
                          ? const _AuthenticatedHomeGate()
                          : const EmailVerificationPendingPage())),
        );
      },
    );
  }
}

/// Brief loading state shown only until the first Supabase auth-state
/// event arrives, so an already-signed-in user never sees a flash of
/// the login screen on cold start.
class _AuthenticatedHomeGate extends ConsumerWidget {
  const _AuthenticatedHomeGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(onlineMemberCountProvider);
    final profile = ref.watch(currentUserProfileProvider).asData?.value;
    if (profile != null && profile.isBannedGrace) {
      return BannedAccountPage(profile: profile);
    }
    return const MafqudHomePage();
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class _StartupFailureApp extends StatelessWidget {
  const _StartupFailureApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_rounded, size: 48),
                  const SizedBox(height: 16),
                  Text(
                    'تعذر تشغيل التطبيق',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'تحقق من اتصال الإنترنت وإعدادات Supabase ثم أعد تحميل الصفحة.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
