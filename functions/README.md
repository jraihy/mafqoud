# Mafqud notification backend

This backend is prepared for Firebase Functions 2nd gen and OneSignal REST delivery.

## Local development

1. Install dependencies inside `functions/` with Node 22.
2. Run Firestore + Functions emulators.
3. Create test `posts`, `comments`, and `notifications` documents through the emulator.

The code does not require Blaze for local emulator development.

## Production deployment

Cloud Functions deployment requires a Firebase project with billing enabled.

Set secrets:

```bash
firebase functions:secrets:set ONESIGNAL_APP_ID
firebase functions:secrets:set ONESIGNAL_API_KEY
```

Then:

```bash
firebase deploy --only functions
```

Never place `ONESIGNAL_API_KEY` in Flutter, assets, or source distributed to users.
