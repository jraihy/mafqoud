# Supabase setup and Firebase migration

The Flutter app now uses Supabase Auth, Postgres, Realtime, Storage, and Edge
Functions. The SQL migration creates the application tables, row-level security
policies, storage bucket, counters, and database notification triggers.

## Deploy the backend

1. Install the Supabase CLI and link this directory to the existing project:

   ```text
   supabase login
   supabase link --project-ref <project-ref>
   supabase db push
   ```

   The profile details migration adds profession, address, and education fields
   to `public.profiles`. Updates remain restricted to the signed-in profile
   owner by the existing RLS policy.

2. Enable Email/Password and Google in **Authentication → Providers**. Keep email
   confirmations enabled. Add `com.mafqud.app://auth-callback` to the project's
   allowed redirect URLs. For web builds, allow the web origin and provide it
   with `SUPABASE_AUTH_REDIRECT_URL`.

3. Configure Google OAuth credentials in Google Cloud and Supabase:

   - Create a **Web application** OAuth client and configure its ID as
     `GOOGLE_WEB_CLIENT_ID`. Android uses this ID as its `serverClientId`.
   - Create an **Android** OAuth client for package `com.mafqud.app`. Add the
     SHA-1 fingerprint for every signing certificate used by the app. For the
     current local debug/release signing key, get the fingerprint with
     `android\gradlew.bat signingReport` and register its SHA-1 in Google
     Cloud. Add the Play App Signing fingerprint separately when publishing
     through Google Play.
   - In Supabase **Authentication → Providers → Google**, enable the provider
     and add the Web and Android client IDs, with the Web client ID first.
   - Supply `GOOGLE_WEB_CLIENT_ID` at build time when using a different Google
     Cloud project. Android sign-in does not need `GOOGLE_CLIENT_ID` passed as
     `clientId`; the Android package and signing fingerprint identify the app.

4. Deploy the Edge Functions used by authentication and account management:

   ```text
   supabase functions deploy check-email-eligibility
   supabase functions deploy delete-account
   ```

5. Optional: enable OneSignal push delivery by setting server-only secrets and
   deploying both notification functions:

   ```text
   supabase secrets set ONESIGNAL_APP_ID=<app-id> ONESIGNAL_REST_API_KEY=<rest-api-key> NOTIFICATION_WEBHOOK_SECRET=<random-secret>
   supabase functions deploy send-notification
   supabase functions deploy notify-new-post
   ```

   For Android delivery, configure the same Firebase project used by
   `android/app/google-services.json` in the OneSignal dashboard:

   - In Firebase **Project settings → Cloud Messaging**, enable the FCM HTTP v1
     API and generate a service-account private key.
   - In OneSignal, configure the Android platform for package
     `com.mafqud.app` and upload that key as its FCM v1 credential. Never commit
     or send the private-key file; it belongs only in OneSignal.
   - Copy the OneSignal App ID from **Settings → Keys & IDs**. It is a public
     client identifier, unlike the REST API key.

   Then, in **Database → Webhooks**, add an `INSERT` webhook for
   `public.notifications`, targeting
   `<SUPABASE_URL>/functions/v1/send-notification`. Add the
   `x-notification-secret` header with the same value as
   `NOTIFICATION_WEBHOOK_SECRET`. The same secret protects the `posts` trigger.

   Before publishing posts with the new trigger, save the project URL, its
   publishable/anon API key, and the same webhook secret in Supabase Vault.
   Run these statements once in the SQL Editor; do not add the values to a
   migration:

   ```sql
   select vault.create_secret('<SUPABASE_URL>', 'mafqud_supabase_url');
   select vault.create_secret('<SUPABASE_PUBLISHABLE_OR_ANON_KEY>', 'mafqud_supabase_api_key');
   select vault.create_secret('<NOTIFICATION_WEBHOOK_SECRET>', 'mafqud_notification_webhook_secret');
   ```

   The `posts` trigger calls `notify-new-post` through `pg_net` asynchronously.
   Public posts target all profiles except the author; community and specific
   audience posts target only their selected members. The function creates an
   in-app notification for each recipient and sends localized Arabic/English
   OneSignal pushes with `post_id`. Delivery failures are logged and do not
   roll back the post.

   To test, sign in on two test accounts/devices and grant notification
   permission on the recipient device. Publish a public missing/found report
   from the first account; the second should receive a push that opens that
   report when tapped. For a community post, verify that a member receives it
   and a non-member does not.

   `pg_net` temporarily stores request headers while dispatching. Only trusted
   database administrators should have access to its request queue; never put
   the service-role key or OneSignal REST API key in the trigger request.

   Never place the service-role key, OneSignal REST API key, or webhook secret
   in Flutter, `--dart-define`, or a checked-in file. Supabase supplies its
   project URL and service-role key to Edge Functions. The public OneSignal App
   ID is configured in `PushNotificationsService`; use `--dart-define` only to
   override it for another OneSignal app.

6. Fill the ignored `supabase.local.json` file with the project's
   publishable/anon key, then build/run the app:

   ```text
   flutter run --dart-define-from-file=supabase.local.json
   ```

   The Android Google Services Gradle plugin processes the Firebase config
   during the build. iOS push delivery is separate and requires APNs credentials
   in OneSignal; Firebase FCM credentials only configure Android. Web Push uses
   the JavaScript SDK and service worker hosted by this project and must be
   enabled in OneSignal for `https://mafqoud-81185.web.app`. Configure the
   exact production origin in the OneSignal dashboard.

   The Supabase publishable/anon key is intended for client use; access is
   controlled by the migration's RLS policies. Do not use a service-role key
   here.

## In-app notifications

In-app notifications use Supabase alone. The `notifications` Database Webhook
above is optional and delivers push notifications for other in-app events; new
post pushes are sent by the `notify-new-post` Edge Function. The migration
creates `public.notifications` with `user_id`, `title`, `body`, `type`,
`report_id`, `is_read`, and `created_at` (plus delivery metadata). RLS limits
each user to their own rows and only allows them to update `is_read`.

The table is included in `supabase_realtime`. Flutter listens to the signed-in
user's notification stream, so new rows and read-state changes update the list
and unread count in real time. Database triggers create rows for comments on
the user's reports, likes, and report status changes. The `notify-new-post`
function creates rows for new public, community, and specific-audience posts.

New profiles enable nearby report alerts by default, and the app enables push
notifications by default on devices without a saved notification preference.
The app requests OS notification permission after sign-in. Nearby alerts need
the user to grant location permission and save a location in Settings; existing
notification choices are preserved.

Public reports automatically request the device's current location at publish
time when no location is attached. Reports with coordinates create a nearby
notification for each other user who enabled nearby alerts, saved a location,
and is within their chosen radius. The notification includes the distance to
the report. If location permission is denied or unavailable, the report still
publishes but nearby alerts cannot be generated for it.

## Preserve existing Firebase data

Do not delete or disable the Firebase project until the migrated data, media,
and sign-in flows have been verified. This repository does not contain a
Firebase data export or Supabase project credentials, so the migration itself
must be run locally against those projects.

- Use Supabase's [Firebase Auth migration guide](https://supabase.com/docs/guides/platform/migrating-to-supabase/firebase-auth)
  to export/import users and password hashes. Treat both service credentials
  and hash parameters as secrets; keep them outside the repository.
- Supabase user IDs are UUIDs, while Firebase UIDs are arbitrary strings. Store
  the old UID in `profiles.legacy_firebase_uid` and build an explicit old-to-new
  ID map before importing posts, memberships, comments, likes, and recipients.
- Convert Firestore timestamps and GeoPoints to Postgres timestamps and the
  `latitude`/`longitude` columns in the migration. Keep the existing Firestore
  export unchanged as a rollback source.
- Copy Firebase Storage objects to the `mafqud-media` bucket and rewrite their
  URLs in imported rows. Existing Firebase media URLs remain readable during
  the transition; deletion intentionally skips URLs outside the configured
  Supabase project.
- Run a read-only count and sample comparison for each collection before
  switching users to the Supabase build. Keep the Firebase project available
  until sign-in, media, and record counts have been verified.

Supabase also documents [Firestore data migration](https://supabase.com/docs/guides/platform/migrating-to-supabase/firebase-data)
and [Firebase Storage migration](https://supabase.com/docs/guides/platform/migrating-to-supabase/firebase-storage).
