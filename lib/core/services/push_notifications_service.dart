import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mafqud/core/navigation/root_navigator.dart';
import 'package:mafqud/core/services/app_notifications_store.dart';
import 'package:mafqud/core/services/auth_session.dart';
import 'package:mafqud/features/posts/presentation/pages/post_detail_page.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'push_notifications_web_stub.dart'
    if (dart.library.js_interop) 'push_notifications_web.dart'
    as one_signal_web;

/// Push delivery for Mafqud.
///
/// Supabase Auth is the source of identity. OneSignal v5 uses
/// the Supabase user ID as the External ID, so a single Mafqud account can be
/// associated with its push subscriptions on multiple devices.
///
/// Important: this class never contains a OneSignal REST API key. Sending
/// notifications to other users must happen from a trusted backend, not from
/// the APK.
class PushNotificationsService {
  PushNotificationsService._();
  static final PushNotificationsService instance = PushNotificationsService._();

  static const _appId = String.fromEnvironment(
    'ONESIGNAL_APP_ID',
    defaultValue: '86c98fb6-04a0-410b-ad33-ce88353c6ab7',
  );

  bool _initialized = false;
  bool _listenersRegistered = false;
  String? _loggedInUid;
  Map<String, dynamic>? _pendingNotificationData;
  bool _verificationDialogShown = false;
  OnPushSubscriptionChangeObserver? _pushSubscriptionObserver;

  bool get isConfigured => _appId.isNotEmpty;
  bool get isInitialized => _initialized;

  Future<void> initialize() async {
    if (_initialized || !isConfigured) return;

    try {
      if (kIsWeb) {
        await one_signal_web.initialize(_appId);
        _initialized = true;
        return;
      }

      await OneSignal.initialize(_appId);
      _registerListeners();
      _registerPushSubscriptionVerificationObserver();
      _initialized = true;
    } catch (error, stackTrace) {
      debugPrint('OneSignal initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  /// Associates the currently authenticated Supabase user with OneSignal.
  ///
  /// Requests OS permission on sign-in when the in-app preference is enabled.
  Future<void> initializeForUser(
    String uid, {
    required bool notificationsEnabled,
  }) async {
    await initialize();
    if (!isConfigured || uid.isEmpty) return;

    try {
      if (kIsWeb) {
        if (_loggedInUid != uid) {
          await one_signal_web.login(uid);
          _loggedInUid = uid;
        }
        await one_signal_web.syncPreference(notificationsEnabled);
        return;
      }

      if (_loggedInUid != uid) {
        await OneSignal.login(uid);
        _loggedInUid = uid;
      }

      if (!notificationsEnabled) {
        await OneSignal.User.pushSubscription.optOut();
        return;
      }

      if (OneSignal.Notifications.permission) {
        await OneSignal.User.pushSubscription.optIn();
      } else {
        await OneSignal.User.pushSubscription.optOut();
      }
    } catch (error, stackTrace) {
      debugPrint('OneSignal user initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  /// Enables/disables push notifications after an explicit user action.
  ///
  /// Returns the effective state. This prevents the UI from storing `true`
  /// when Android/iOS has actually denied the permission.
  Future<bool> setEnabled(bool enabled) async {
    await initialize();
    if (!isConfigured) return enabled;

    try {
      if (kIsWeb) {
        return await one_signal_web.setEnabled(enabled);
      }

      if (!enabled) {
        await OneSignal.User.pushSubscription.optOut();
        return false;
      }

      if (!OneSignal.Notifications.permission) {
        return false;
      }

      await OneSignal.User.pushSubscription.optIn();
      return OneSignal.User.pushSubscription.optedIn ?? true;
    } catch (error, stackTrace) {
      debugPrint('OneSignal notification preference update failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      return false;
    }
  }

  /// Logs the Supabase user out of the OneSignal user model as well.
  Future<void> unregisterForUser() async {
    if (!isConfigured || !_initialized) return;

    try {
      if (_loggedInUid != null) {
        if (kIsWeb) {
          await one_signal_web.logout();
        } else {
          await OneSignal.logout();
        }
      }
    } catch (error, stackTrace) {
      debugPrint('OneSignal logout failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _loggedInUid = null;
    }
  }

  /// Called once the Flutter Navigator exists. This handles a notification
  /// opened while the application was cold-starting.
  void onNavigatorReady() {
    final data = _pendingNotificationData;
    _pendingNotificationData = null;
    if (data != null) {
      _handleNotificationData(data);
    }
  }

  void _registerPushSubscriptionVerificationObserver() {
    if (_pushSubscriptionObserver != null) return;

    _pushSubscriptionObserver =
        (OSPushSubscriptionChangedState stateChanges) {
      _handlePushSubscriptionId(stateChanges.current.id);
    };

    OneSignal.User.pushSubscription.addObserver(_pushSubscriptionObserver!);
    _handlePushSubscriptionId(
      OneSignal.User.pushSubscription.id,
    );
  }

  void _handlePushSubscriptionId(String? id) {
    final subscriptionId = id?.trim();
    if (_verificationDialogShown ||
        subscriptionId == null ||
        subscriptionId.isEmpty ||
        subscriptionId.startsWith('local-')) {
      return;
    }

    _verificationDialogShown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = rootNavigatorKey.currentContext;
      if (context == null || !context.mounted) return;

      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text(
            'Your OneSignal SDK integration is complete!',
          ),
          content: const Text(
            'You can now send Push Notifications & In-App Messages through '
            'OneSignal. Tap below to enable push notifications.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                unawaited(
                  OneSignal.Notifications.requestPermission(false),
                );
              },
              child: const Text('Got it'),
            ),
          ],
        ),
      );
    });
  }

  void _registerListeners() {
    if (_listenersRegistered) return;

    OneSignal.Notifications.addClickListener(_onNotificationClicked);
    OneSignal.Notifications.addForegroundWillDisplayListener(
      _onForegroundNotification,
    );
    _listenersRegistered = true;
  }

  void _onNotificationClicked(OSNotificationClickEvent event) {
    final data = event.notification.additionalData;
    if (data == null || data.isEmpty) return;
    _handleNotificationData(Map<String, dynamic>.from(data));
  }

  void _onForegroundNotification(OSNotificationWillDisplayEvent event) {
    final notification = event.notification;
    final title = notification.title?.trim() ?? '';
    final body = notification.body?.trim() ?? '';
    final message = title.isNotEmpty && body.isNotEmpty
        ? '$title — $body'
        : (title.isNotEmpty ? title : body);
    if (message.isNotEmpty) {
      unawaited(
        AppNotificationsStore.instance
            .push(
              message,
              type:
                  notification.additionalData?['type']?.toString() ?? 'system',
              data: notification.additionalData ?? const {},
            )
            .catchError(
              (Object e) => debugPrint('Local notification store failed: $e'),
            ),
      );
    }

    // OneSignal v5 requires explicitly displaying the notification when using
    // the foreground will-display listener.
    notification.display();
  }

  void _handleNotificationData(Map<String, dynamic> data) {
    final type = data['type']?.toString().trim().toLowerCase();
    final postId = (data['post_id'] ?? data['postId'])?.toString().trim();

    if (type == 'post' && postId != null && postId.isNotEmpty) {
      _navigateToPost(postId);
    }
  }

  void _navigateToPost(String postId) {
    final auth = AuthSession.instance;
    final navigator = rootNavigatorKey.currentState;
    if (navigator == null || !auth.isLoggedIn || !auth.emailVerified) {
      _pendingNotificationData = <String, dynamic>{
        'type': 'post',
        'postId': postId,
      };
      return;
    }

    navigator.push(
      MaterialPageRoute(builder: (_) => PostDetailPage(postId: postId)),
    );
  }
}
