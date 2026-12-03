# Mafqud — OneSignal notification architecture

Mafqud uses `onesignal_flutter` 5.6.10 and the v5 user-centric API on Android
and iOS. Web push uses OneSignal's JavaScript SDK and a separate service worker
on `https://mafqoud-81185.web.app`.

## Client responsibilities

- `OneSignal.initialize(APP_ID)` once at app startup. The public App ID is
  configured in `PushNotificationsService` and can be overridden at build time.
- `OneSignal.login(supabaseUid)` after Supabase Auth identifies the user.
- The web SDK uses the same Supabase UUID and the same OneSignal App ID.
- The OS permission prompt may be requested after login when the saved
  notification preference is enabled.
- Settings -> Notifications explicitly enables/disables the current device subscription.
- `OneSignal.logout()` when the Supabase user signs out.
- Notification click payloads use `type` + identifiers such as `postId`.
- Foreground notifications are displayed through the OneSignal foreground listener and mirrored into the app's notification badge/store.

## Backend responsibilities

The Flutter application must NOT contain a OneSignal REST API key or send push
notifications to other users directly.

The current app sends pushes from Supabase Edge Functions using server-only
secrets and targets users by their Supabase UUID as the External ID. Firebase
Cloud Functions that listen to Firestore are not triggered by Supabase records.
Firebase FCM credentials are configured in OneSignal as the Android delivery
provider; they are not app/backend secrets.

Recommended payload examples:

```json
{"type":"post","postId":"POST_ID"}
```

```json
{"type":"community","communityId":"COMMUNITY_ID"}
```

The current client has a deep-link handler for `type=post`. Other types are intentionally queued rather than silently ignored so their screens can be added later.

## Permission behavior

The app distinguishes the local preference from OS permission:

- Android/iOS login: if the saved preference is ON, request permission when the
  OS allows it;
- web login: link the Supabase user without prompting; users explicitly grant
  browser permission from the browser-notifications button in settings;
- setting ON: request permission and opt in;
- setting OFF: call OneSignal `optOut()`;
- if the OS permission is denied, the local setting remains OFF.

Android requires the matching `google-services.json` and Google Services Gradle
plugin. iOS requires APNs credentials and push capabilities in Xcode. Web push
requires the matching site origin and the hosted OneSignal service worker.
