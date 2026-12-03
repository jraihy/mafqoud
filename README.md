# Mafqud

Mafqud is a Flutter app for reporting and finding lost items. Its backend uses
Supabase Auth, Postgres, Realtime, Storage, and Edge Functions. In-app
notifications use Supabase Realtime; OneSignal push delivery is optional.

## Run locally

Install Flutter dependencies and deploy the [Supabase schema and functions](./supabase/README.md).
The app includes the project's public URL and publishable key so regular Flutter
CLI and IDE builds are configured by default. To use a different Supabase
project, put its URL and publishable key in the ignored `supabase.local.json`
file and run:

```text
flutter pub get
flutter run --dart-define-from-file=supabase.local.json
```

The publishable key is intended for client apps and access is controlled by
RLS. Never put a service-role key or a OneSignal REST API key in this file or
pass it to the Flutter build; keep backend secrets in Supabase Edge Function
secrets.

## StormMCP for Copilot

The workspace-root `.mcp.json` configures StormMCP v0.9.8 as a local Copilot
MCP server for code navigation, context analysis, and editing. This is a
developer tool; it is not included in the Mafqud app builds.

On Windows, install the `storm-mcp-windows-x86_64.exe` asset from the
[StormMCP release](https://github.com/m4ohamed/StormMCP/releases/latest) at
`%LOCALAPPDATA%\storm-mcp\v0.9.8\storm-mcp.exe`. Verify the download against
`SHA256SUMS.txt` from the same release before running it. Then open the
workspace in VS Code and enable the `stormMcp` server in Copilot's MCP settings.
The server can edit workspace files, so review its tool requests before
approving them.

## Build an Android APK

The release build uses the configured default project. Pass the local config
only when building for another project:

```text
flutter build apk --release --split-per-abi --dart-define-from-file=supabase.local.json
```

This includes the Supabase settings in each release APK and produces separate
files for each ABI. The `armeabi-v7a` file is written as
`app-armeabi-v7a-release.apk` under `build/app/outputs/flutter-apk/`.

## Deploy the web app

Firebase Hosting serves the Flutter web build from `build/web`. Set
`https://mafqoud-81185.web.app` as the Supabase Auth site URL and add it to
the allowed redirect URLs, then build and deploy:

```text
flutter build web --release --dart-define-from-file=supabase.local.json
firebase deploy --only hosting
```

The web app uses its current origin for auth redirects. The Android app keeps
using `com.mafqud.app://auth-callback`.

## Existing Firebase data

Before switching production users, follow the [Firebase migration and
rollback checklist](./supabase/README.md#preserve-existing-firebase-data).
The Firebase project is not modified or deleted by this repository change.
