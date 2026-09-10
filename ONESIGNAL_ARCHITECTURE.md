# Mafqud — OneSignal notification architecture

Mafqud uses `onesignal_flutter` 5.6.8 and the v5 user-centric API.

## Client responsibilities

- `OneSignal.initialize(APP_ID)` once at app startup.
- `OneSignal.login(firebaseUid)` after Firebase Auth identifies the user.
- Never request OS notification permission automatically at login.
- Settings -> Notifications explicitly enables/disables the current device subscription.
- `OneSignal.logout()` when the Firebase user signs out.
- Notification click payloads use `type` + identifiers such as `postId`.
- Foreground notifications are displayed through the OneSignal foreground listener and mirrored into the app's notification badge/store.

## Backend responsibilities

The Flutter application must NOT contain a OneSignal REST API key or send push notifications to other users directly.

A trusted backend (Cloud Functions or another server) should call OneSignal using the REST API and target users by External ID. The Firebase UID is the External ID.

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

- login: no permission prompt;
- setting ON: request permission only after explicit user action;
- setting OFF: call OneSignal `optOut()`;
- if the OS permission is denied, the local setting remains OFF.
