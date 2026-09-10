# Mafqud — Backend + UI pass completed

## Backend completed
- Firebase Functions 2nd gen notification backend under `functions/`.
- OneSignal REST delivery uses External IDs (Firebase UIDs).
- No OneSignal REST API key is shipped in Flutter.
- Comment notifications.
- Like notifications with stable dedupe IDs.
- Community/specific-recipient post notifications.
- Notification outbox + delivery worker.
- Notification delivery status and error tracking.
- Firestore rules for private notification reads and read acknowledgements.
- Notification query index.
- Tightened community admin list mutation to creator-only.
- Removed invalid `commentId` reference from the parent-post rule.

## UI completed
- Notification Center now reads the real Firestore notification feed.
- Unread badge is driven by backend notifications.
- Read / mark-all-read behavior.
- Notification deep links open the related post.
- Better loading, error, retry and empty states.
- Local foreground notification history remains available for immediate feedback.
- Create-report flow already includes validation, review-before-publish and upload progress.
- Storage remains switchable; Cloudinary is the default so Firebase Storage is not required.

## Important deployment note
Cloud Functions deployment requires billing enabled on the Firebase project. The Functions code can still be developed/tested locally with the Firebase Emulator Suite without deploying it.

Required secrets before production deployment:

```bash
firebase functions:secrets:set ONESIGNAL_APP_ID
firebase functions:secrets:set ONESIGNAL_API_KEY
firebase deploy --only functions
```

Never put `ONESIGNAL_API_KEY` in the Flutter app.
