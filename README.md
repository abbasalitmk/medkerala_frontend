# Med Kerala – Flutter Mobile App

Flutter mobile application for **Med Kerala – Emergency Healthcare Assistance Platform**: nearby hospitals & antivenom (ASV/ARV) lookup, blood donor matching & requests, ambulance booking with live tracking, driver mode, offline-ready bilingual first-aid guides, and one-tap SOS.

| | |
|---|---|
| Stack | Flutter 3.x · Dart 3.5+ · Riverpod · go_router · Dio · Google Maps · Firebase (Auth, Messaging, Crashlytics) · WebSocket |
| Platforms | Android 8.0+ (API 26) · iOS 14+ |
| Languages | English (`en`) · Malayalam (`ml`) |
| Live Backend API | `https://medkerala.abbasali.cloud/api/v1/` |
| Package / Bundle ID | `com.medkerala.medkerala` |

---

## 1. Prerequisites

- **Flutter SDK** 3.24+ (Dart SDK `>=3.5.0 <4.0.0`) — verify with `flutter doctor`
- **Android Studio** (Android SDK API 34+, Build Tools, Emulator) for Android builds
- **Xcode 15+** & **CocoaPods** (`sudo gem install cocoapods`) for iOS builds (macOS only)

### GitHub Codespaces (Auto Setup)
This repo includes `.devcontainer/devcontainer.json` which automatically installs Flutter to `/opt/flutter`, adds it to `PATH`, runs `flutter pub get`, and generates the git-ignored `env/prod.json`.
- **In a new Codespace**: everything installs automatically.
- **In an already-running Codespace**: run once after `git pull`:
  ```bash
  bash .devcontainer/setup.sh
  export PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:$PATH"
  ```
- **Secrets (optional for Firebase/Maps)**: add `PROD_ENV_JSON` (or individual `FIREBASE_*` / `MAPS_API_KEY` keys) under **GitHub → Settings → Codespaces → Secrets**; `.devcontainer/gen_env.sh` writes them into `env/prod.json` on startup without committing secrets to Git.

---

## 2. Installation & First-Time Setup

```bash
# 1. Clone the repository
git clone https://github.com/abbasalitmk/medkerala_frontend.git
cd medkerala_frontend

# 2. Generate native android/ and ios/ folders (first time only)
flutter create --org com.medkerala --project-name medkerala --platforms android,ios .

# 3. Install Dart/Flutter packages
flutter pub get

# 4. (iOS only) Install CocoaPods dependencies
cd ios && pod install && cd ..
```

### Platform & Firebase Configuration
Follow [docs/PLATFORM_CONFIG.md](docs/PLATFORM_CONFIG.md) to:
1. Add location, phone dialer, and notification permissions to `android/app/src/main/AndroidManifest.xml` and `ios/Runner/Info.plist`.
2. Add your Google Maps API key to `AndroidManifest.xml` and `AppDelegate.swift`.
3. Place Firebase config files (git-ignored):
   - `android/app/google-services.json`
   - `ios/Runner/GoogleService-Info.plist`

---

## 3. Environment Configuration

Create environment JSON files from the template (`env/dev.json` and `env/prod.json` are git-ignored):

```bash
cp env/example.json env/dev.json
cp env/example.json env/prod.json
```

**`env/dev.json`** (local Django backend on Android emulator):
```json
{
  "ENV": "dev",
  "API_BASE_URL": "http://10.0.2.2:8000",
  "WS_BASE_URL": "ws://10.0.2.2:8000",
  "MAPS_API_KEY": "<YOUR_GOOGLE_MAPS_API_KEY>"
}
```

**`env/prod.json`** (live Hostinger production backend):
```json
{
  "ENV": "prod",
  "API_BASE_URL": "https://medkerala.abbasali.cloud",
  "WS_BASE_URL": "wss://medkerala.abbasali.cloud",
  "MAPS_API_KEY": "<YOUR_GOOGLE_MAPS_API_KEY>"
}
```

---

## 4. How to Run the App

List connected devices or emulators:
```bash
flutter devices
```

Run in **development** mode (local backend):
```bash
flutter run -t lib/main_dev.dart --dart-define-from-file=env/dev.json
```

Run against the **live production backend** (`https://medkerala.abbasali.cloud`):
```bash
flutter run -t lib/main_prod.dart --dart-define-from-file=env/prod.json
```

Run on a specific device:
```bash
flutter run -d <device_id> -t lib/main_prod.dart --dart-define-from-file=env/prod.json
```

---

## 5. Code Quality & Tests

No code generation (`build_runner`) is required — all models, Riverpod providers, and EN/ML strings are hand-written.

```bash
# Format check
dart format --set-exit-if-changed .

# Static analysis
flutter analyze

# Unit & widget tests
flutter test
```

---

## 6. How to Take Builds (Release)

### Android APK (direct install / QA sharing)
```bash
# Universal release APK
flutter build apk --release -t lib/main_prod.dart --dart-define-from-file=env/prod.json
# Output: build/app/outputs/flutter-apk/app-release.apk

# Smaller per-architecture APKs (recommended for sharing)
flutter build apk --release --split-per-abi -t lib/main_prod.dart --dart-define-from-file=env/prod.json
# Output: build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

### Android App Bundle (Google Play Store)
```bash
flutter build appbundle --release -t lib/main_prod.dart --dart-define-from-file=env/prod.json
# Output: build/app/outputs/bundle/release/app-release.aab
```

### iOS Release Build (macOS + Xcode)
```bash
# Build IPA for TestFlight / App Store
flutter build ipa --release -t lib/main_prod.dart --dart-define-from-file=env/prod.json
# Output: build/ios/ipa/*.ipa
```

*Tip: Before uploading to Play Store / App Store, configure Android release signing (`android/key.properties`) and iOS signing team in Xcode (`ios/Runner.xcworkspace`), and bump `version:` in `pubspec.yaml`.*

---

## 7. Project Layout

```text
mobile/
├── pubspec.yaml              Dependencies & asset declarations
├── env/example.json          Environment config template
├── assets/
│   ├── data/                 Offline bundled first_aid.json & helplines.json
│   ├── images/  icons/  fonts/
├── lib/
│   ├── main_dev.dart         Dev entrypoint
│   ├── main_staging.dart     Staging entrypoint
│   ├── main_prod.dart        Prod entrypoint (medkerala.abbasali.cloud)
│   ├── bootstrap.dart        Hive & Riverpod bootstrap
│   ├── app.dart              MaterialApp.router + locale + offline banner
│   ├── core/                 config, network, storage, router, theme, l10n, location, push, realtime, widgets, utils, errors
│   └── features/             auth, onboarding, home, hospitals, blood, ambulance, driver, emergency, notifications, profile, settings
├── test/                     Unit & widget tests
└── docs/                     PLATFORM_CONFIG.md & MOBILE_IMPLEMENTATION_PLAN.md
```

## Docs
- Platform setup snippets: [docs/PLATFORM_CONFIG.md](docs/PLATFORM_CONFIG.md)
- Implementation plan: [docs/MOBILE_IMPLEMENTATION_PLAN.md](docs/MOBILE_IMPLEMENTATION_PLAN.md)
- Status tracker: [TASK_TRACKER.md](TASK_TRACKER.md) · Log: [PROGRESS_LOG.md](PROGRESS_LOG.md)
