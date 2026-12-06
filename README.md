# medkerala-mobile

Flutter app for **Med Kerala – Emergency Healthcare Assistance Platform**: hospitals, blood donors, ambulance booking and live tracking, emergency guidance and one-tap SOS. Includes **driver mode** for ambulance drivers.

| | |
|---|---|
| Stack | Flutter 3.x · Dart 3 · Riverpod · go_router · Dio · Google Maps · Firebase (Auth, Messaging, Crashlytics) · WebSocket |
| Platforms | Android 8.0+ (API 26) · iOS 14+ |
| Languages | English · Malayalam |
| Package / bundle id | `com.medkerala.app` (confirm with client) |

## Docs
- Task plan: [docs/MOBILE_IMPLEMENTATION_PLAN.md](docs/MOBILE_IMPLEMENTATION_PLAN.md)
- Status: [TASK_TRACKER.md](TASK_TRACKER.md) · Log: [PROGRESS_LOG.md](PROGRESS_LOG.md)
- Contracts (workspace): `../docs/04_API_SPECIFICATION.md`, `../docs/05_UI_UX_DESIGN_SYSTEM.md`

## Development model
- **Agent workstation:** code only – no Flutter SDK, no package installs, no code generation.
- **Build machine:** runs `flutter create .` (once), `flutter pub get`, `flutter analyze`, `flutter test`, and builds.

## Layout
```
mobile/
├── lib/
│   ├── main_dev.dart  main_staging.dart  main_prod.dart  bootstrap.dart  app.dart
│   ├── core/       config, network, storage, router, theme, l10n, location, push, realtime, widgets, utils, errors
│   └── features/   auth, onboarding, home, hospitals, blood, ambulance, driver, emergency, notifications, profile, settings
│                   └── data/ + presentation/{providers,screens,widgets}
├── assets/         images, icons, fonts, data (offline first-aid + helplines JSON)
├── test/  integration_test/  env/  docs/
└── android/ ios/   ← generated on the build machine by `flutter create .`
```

## Build machine quick start
```bash
flutter create --org com.medkerala --project-name medkerala --platforms android,ios .
# apply docs/PLATFORM_CONFIG.md (permissions, Maps key, Firebase files)
cp env/example.json env/dev.json   # fill values
flutter pub get
flutter run -t lib/main_dev.dart --dart-define-from-file=env/dev.json
```

## Git
This folder is its own repository (`medkerala-mobile`). Keep it inside the `medkerala/` workspace so `../docs/` is available.
