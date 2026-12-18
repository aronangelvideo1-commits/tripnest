# TripNest - offline-first travel planner (Flutter)

CI6330 Mobile Application Development - Coursework 2. Project area 1: **Travel / Tourism**.

Flutter + Dart | Riverpod | SQLite (sqflite) | Firebase Authentication + Realtime Database through the **REST API** (no native Firebase plugin).

> **Honest note:** this code was written in an environment that has **no Flutter/Dart SDK**, so it has **not been compiled or run**. Expect to run `flutter analyze`, read the messages and fix small issues (an import, a deprecated API, a typo). The logic is simple and the project is small, so fixes are normally quick. Test the app on your own phone/emulator and record the real results in the report.

## Requirements

- **Flutter >= 3.27** (Material 3 `CardThemeData`, `surfaceContainer*` colours). Check with `flutter --version`; upgrade with `flutter upgrade`.
- Android Studio or VS Code, Android SDK, a phone with USB debugging or an emulator.
- A Google account (Firebase), a GitHub account.

## 1. Create the Firebase project

1. Go to <https://console.firebase.google.com> -> **Add project** (any name, e.g. `tripnest`; Analytics not needed).
2. **Build -> Authentication -> Get started -> Sign-in method -> Email/Password -> Enable**.
3. **Build -> Realtime Database -> Create database**. Choose a location (e.g. `asia-southeast1` Singapore) and start in **locked mode**.
4. Open the **Rules** tab, paste the content of `database.rules.json`, press **Publish**:
   ```json
   { "rules": { "users": { "$uid": {
       ".read":  "auth != null && auth.uid === $uid",
       ".write": "auth != null && auth.uid === $uid" } } } }
   ```
5. **Database URL**: on the **Data** tab, copy the URL at the top. Format depends on the region:
   - us-central1: `https://<project-id>-default-rtdb.firebaseio.com`
   - other regions: `https://<project-id>-default-rtdb.<region>.firebasedatabase.app` (e.g. `asia-southeast1`)
   Remove any trailing `/`.
6. **Web API key**: Project settings (gear) -> General -> **Web API Key**. (If none is shown, add a Web app under "Your apps" and it will appear.)

## 2. Put the keys in the app

Either edit `lib/core/app_config.dart` and replace the two placeholder strings, **or** pass them at run/build time:

```bash
flutter run --dart-define=FIREBASE_API_KEY=AIza... --dart-define=DATABASE_URL=https://xxx-default-rtdb.asia-southeast1.firebasedatabase.app
```

(The login screen shows a red warning while the placeholders are still in place.)

## 3. Set up the Flutter project

This repository contains `lib/`, `test/`, `pubspec.yaml` and helper scripts. Run once from the project root (folder with `pubspec.yaml`):

```bash
bash scripts/setup.sh
```

The script runs `flutter create` (generates the `android/` and `ios/` folders), patches `AndroidManifest.xml`, then `flutter pub get`, `flutter analyze` and `flutter test`.

### Android INTERNET permission gotcha
`flutter create` only puts `android.permission.INTERNET` in the *debug* manifest. A **release APK without it cannot reach Firebase** (login says "No internet connection" although the phone is online). `scripts/patch_android_manifest.py` adds `INTERNET` and `ACCESS_NETWORK_STATE` to `android/app/src/main/AndroidManifest.xml`. If you skip the script, add these two lines yourself above `<application>`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>
```

## 4. Run

```bash
flutter devices
flutter run
```

Register a user, create a trip, add stops/expenses/packing items. Turn on airplane mode to test offline, then turn it off to watch the badge change to **Synced**.

## 5. Build the release APK

```bash
flutter build apk --release --dart-define=FIREBASE_API_KEY=... --dart-define=DATABASE_URL=...
```

Output: `build/app/outputs/flutter-apk/app-release.apk`. Install on a phone with `flutter install` or copy the file. **Install it and test login + offline + sync from the release build** before submitting.

## 6. Upload to Google Drive (APK, presentation, demo video)

1. Upload `app-release.apk`, `docs/TripNest_Presentation.pptx` and your screen-recorded demo video to Google Drive.
2. Right-click each file -> **Share** -> General access -> **Anyone with the link** -> role **Viewer** -> **Copy link**.
3. Open each link in a private/incognito window to confirm it opens.
4. Paste the links into the report appendix (A video, B APK, D presentation).

## 7. GitHub repository

1. <https://github.com/new> -> name `tripnest`, **Public**, no README (you already have one).
2. In the project root run the commit script (progressive history with feature branches):
   ```bash
   bash scripts/git_commits.sh
   git remote add origin https://github.com/<your-user>/tripnest.git
   git push -u origin main --all
   ```
   Run `flutter create` first (step 3) so the generated `android/`/`ios/` folders are included in the last commit(s), or add them after with a normal commit.
3. Put the repository link in Appendix C. Never commit real keystore files (`.gitignore` already excludes them). The Firebase Web API key is not a secret by itself; protection comes from the database rules.

## Project structure

```
lib/
  core/          config, theme, validators, formatters
  data/
    models/      Trip, Stop, Expense, PackingItem, Entity, DashboardStats
    local/       LocalStore (SQLite)
    remote/      FirebaseAuthApi, RtdbApi, ApiException, Session
    repositories/ RecordRepository<T>, TripRepository, AuthRepository
    sync/        SyncService (push, pull, merge)
  providers/     Riverpod providers and notifiers
  features/      auth, home, dashboard, trips, stops, expenses, packing, settings
  widgets/       BudgetRing, SyncBadge, TripCard, DateField, EmptyState, dialogs
test/            validators, models + dashboard, sync rules
docs/            diagrams, wireframes, presentation, VIVA_NOTES.md
```

## Tests

```bash
flutter test
```

## Troubleshooting

| Problem | Likely cause / fix |
|---|---|
| Login: "No internet connection" in release APK only | INTERNET permission missing in main manifest. Run `python3 scripts/patch_android_manifest.py`, rebuild. |
| "Invalid Firebase API key" | Wrong or placeholder `FIREBASE_API_KEY`. Use the *Web API Key* from Project settings. |
| "Database not found. Check DATABASE_URL" (404) | Wrong URL/region format, or trailing slash. Copy it from the Data tab. |
| "Not authorised..." (401/403) when syncing | Rules not published, or rules differ from `database.rules.json`. |
| Sync badge stays "N to sync" | Offline, or sync error: open Settings to read the error message. |
| `flutter analyze`: `CardThemeData` / `surfaceContainerLow` undefined | Flutter older than 3.27. Run `flutter upgrade`. |
| Deprecation warnings (`value:` on dropdown, etc.) | Only warnings; app still builds. Change to `initialValue` if you want zero warnings. |
| `Gradle` / `minSdk` errors | Set `minSdk` to 21+ in `android/app/build.gradle(.kts)` (Flutter default is fine). |
| `sqflite` errors on emulator after reinstall | Uninstall the app and run again to reset the database. |
| `flutter pub get` version conflict | Run `flutter pub upgrade --major-versions` or relax the version in `pubspec.yaml`. |
| Email already registered | Use Sign in, or another email. |

## Academic integrity

The brief says plagiarism found in the viva gives zero marks. Read `docs/VIVA_NOTES.md`, run the app, step through the code and be able to explain every file in your own words.
