# Mafqud – UI/UX & Functional Improvement Pass

This build contains the first production-hardening pass focused on the existing UI and flows rather than adding unrelated features.

## Main changes

- Added Firebase Storage security rules with authenticated, path-scoped image uploads.
- Tightened Firestore authorization for private/specific posts and community posts.
- Restricted community membership writes to the caller and made member-count changes transaction-aware.
- Restricted comment reads/writes to users who can access the parent post.
- Prevented comment-count increments unless the matching comment is created in the same transaction.
- Disabled comment deletion until a transactional counter decrement is implemented, preventing counter drift.
- Improved post upload cleanup when Firestore publishing fails.
- Removed stale post images when editing a post.
- Added client-side post title/body/image-count validation.
- Added community name/description validation and cleanup for partially-created communities.
- Added profile-avatar cleanup when replacing an old avatar or when an upload fails.
- Fixed the notification badge so it only appears when unread notifications actually exist.
- Improved empty-state messaging when search/filters return no results.
- Prevented unauthorized users from attempting to subscribe to private community report feeds.
- Improved comment controller error-state handling.
- Removed a duplicated upload-progress assignment.

## Verification limitation

The provided environment does not contain the Flutter/Dart SDK or Firebase CLI, so this archive has not been compiled or deployed here. The changes were reviewed statically and should be run through `flutter analyze`, `flutter test`, and a Firebase Emulator rules test suite before release.

## Phase 2 — Media + Push + UX

- Added a provider-agnostic `MediaStorageService` with build-time selection: Cloudinary (default) or Firebase Storage.
- Cloudinary direct unsigned image uploads are used by posts, communities and profile avatars.
- Firebase Storage remains available through `--dart-define=MAFQUD_STORAGE=firebase`.
- Added `SETUP_PHASE2.md` with provider configuration and security guidance.
- Replaced Firebase Messaging/Flutter Local Notifications runtime code with OneSignal Flutter SDK 5.6.8.
- OneSignal uses the Firebase UID as External ID and handles notification permission/subscription state.
- OneSignal notification clicks can deep-link to a Mafqud post through `postId` Additional Data.
- Added OneSignal opt-in/opt-out behavior to the in-app notification setting.
- Added a review/confirmation step before publishing a report.
- Added actionable Retry states to Home and search failures.

## Verification limitation

Flutter/Dart SDK is not installed in this execution environment, so `flutter analyze`, `flutter test`, and a real Android build could not be executed here. The project must run `flutter pub get` after these dependency changes before local compilation.

## OneSignal correction (Phase 2 follow-up)
- Removed automatic notification permission request during Firebase login.
- Settings toggle now requests permission only after explicit user action.
- Added OneSignal foreground display listener and app notification-store integration.
- Added cold-start notification deep-link queue.
- Added OneSignal logout/login state tracking per Firebase UID.
- Removed obsolete FCM token storage APIs from AppUser/AuthRepository.
- Added ONESIGNAL_ARCHITECTURE.md documenting client/backend responsibilities.
