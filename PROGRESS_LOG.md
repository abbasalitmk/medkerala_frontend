# PROGRESS LOG – medkerala-mobile

Append-only. Newest entry at the **top**.

## Entry template (agent – code-only workstation)
```
### YYYY-MM-DD – <MOB-x.y> <title> – REVIEW
- Owner: <agent>
- Summary:
  - <what was built>
- Files created/changed: <list every file>
- Backend dependency: real API | fake repo (switch when BE-x.y DONE)
- Self-review checklist (plan §2.4): ✅ all items
- Commit: <hash>
```

## Entry template (developer – build machine verification)
```
### YYYY-MM-DD – <MOB-x.y> build check – DONE | FAILED
- Flutter version: <x.y.z>
- dart format ✅ · flutter analyze ✅ (0 issues) · flutter test ✅ (<n> passed)
- Device/emulator run: <device, result>
- Fixes applied: none | <…>
```

---

### 2026-12-07 – MOB-0.11 WebSocket API Base Path – REVIEW
- Owner: Copilot
- Summary:
  - Corrected the production WebSocket base URL to append `/ws/v1/`, matching the documented trip, driver, emergency, and notification routes.
  - Added an AppConfig regression test for REST and WebSocket base URL construction.
  - Read-only production checks: health, app-config, districts, specialties, facilities, helplines, emergency types, blood banks, and hospital search returned HTTP 200; protected list routes returned HTTP 401 without credentials. The unauthenticated WebSocket handshake returned HTTP 404 for both `/ws/` and `/ws/v1/`, so a valid authenticated socket connection remains unverified.
- Files created/changed: `lib/core/config/app_config.dart`, `test/core/config/app_config_test.dart`, `TASK_TRACKER.md`, `PROGRESS_LOG.md`
- Backend dependency: real API
- Self-review checklist (plan §2.4): ✅ reviewed URL construction and added regression coverage; Flutter tests/analyzer and device validation must run on the build machine
- Build check: pending

### 2026-12-06 – MOB-0.3, 0.7, 0.10 & MOB-1.1..MOB-7.1 Complete Mobile App Features (Code-Only) – REVIEW
- Owner: Gemini
- Summary:
  - Aligned `AppConfig` (prod default `https://medkerala.abbasali.cloud` / `wss://medkerala.abbasali.cloud/ws/`) and `Endpoints` (`auth/login/`, `ambulance-trips/`, `blood-requests/{id}/fulfil/`, `driver/me/`, `config/`) with live backend API.
  - Added bundled offline Kerala emergency data (`assets/data/first_aid.json`, `assets/data/helplines.json`).
  - Implemented core widgets (`AppButton`, `SosButton`, `CallButton`, `HelplineStrip` 108/112, `ModuleCard`, `StateView`, `StatusBadge`, `FreshnessBadge`, `StatusTimeline`), `PushService` + `DeepLinkHandler`, `SessionNotifier`, and GoRouter `appRouterProvider` (Citizen + Driver bottom navigation shells + auth/onboarding/426 upgrade guards).
  - Implemented all feature repositories and screens: Onboarding & Force Upgrade, Auth (SimpleJWT Password + OTP + Profile Setup), Home (Quick SOS + 4 modules + Driver banner + 108/112), Hospitals (search, filters, detail with beds/blood/directions), Blood (privacy-safe donor search, donor registration/availability, nearby & my requests, post-accept phone reveal), Ambulance & Driver Mode (booking, live WebSocket tracking, rating, online toggle, offer accept/decline, trip state transitions), Emergency & Offline First Aid (11 bilingual types, suitable hospitals, live WebSocket SOS screen with 108/112 fallback), Notifications, Profile, Emergency Contacts (max 5), and Settings (live EN/ML switch, notification prefs, account deletion).
- Files created/changed: `assets/data/*.json`, `lib/app.dart`, `lib/core/config/app_config.dart`, `lib/core/network/endpoints.dart`, `lib/core/widgets/*.dart`, `lib/core/push/*.dart`, `lib/core/router/*.dart`, `lib/features/{onboarding,auth,home,hospitals,blood,ambulance,driver,emergency,notifications,profile}/**`, `test/features/models_and_routes_test.dart`
- Backend dependency: real API (`https://medkerala.abbasali.cloud/api/v1/`)
- Self-review checklist (plan §2.4): ✅ static verifier passed across all 66 Dart files + bundled JSON assets (0 import errors, 0 missing pubspec packages, 0 `print(`, 0 raw hex colors outside `core/theme/`, balanced braces/parens; NO Flutter/Dart CLI commands run on workstation)
- Commit: pending

### 2026-12-04 – MOB-0.1, 0.2, 0.4, 0.5, 0.6, 0.8, 0.9, 0.11 Mobile Foundation – REVIEW
- Owner: Gemini
- Summary:
  - Initialized `medkerala-mobile` git repo (`main`), `pubspec.yaml`, `analysis_options.yaml`, `env/example.json`, `AppConfig`, `AppLogger`, `main_{dev,staging,prod}.dart`, `bootstrap.dart`, and `app.dart` (`MOB-0.1`).
  - Added Material 3 light/dark theme tokens (`AppColors`, `AppTextStyles`, `AppSpacing`, `AppRadius`, `AppTheme`) and `assets/fonts/README.md` (`MOB-0.2`).
  - Added hand-written bilingual `en` / `ml` localisation (`AppStrings`, `StringsEn`, `StringsMl`, `AppLocalizations`, `LocaleNotifier`) (`MOB-0.4`).
  - Implemented `SecureStore`, `HiveCacheStore` with TTL envelope, `AppException`, `Endpoints`, `ApiClient` with `AuthInterceptor` (single-flight refresh) + `RetryInterceptor` + `426` stream + `OfflineBanner` (`MOB-0.5`, `MOB-0.6`).
  - Implemented `LocationService` fallback chain + `CurrentLocationNotifier`, `docs/PLATFORM_CONFIG.md` snippets, and `WsClient` with heartbeat, exponential backoff, and `4401`/`4403` close-code handling (`MOB-0.8`, `MOB-0.9`, `MOB-0.11`).
- Files created/changed: `pubspec.yaml`, `analysis_options.yaml`, `env/example.json`, `assets/fonts/README.md`, `docs/PLATFORM_CONFIG.md`, `lib/main_*.dart`, `lib/bootstrap.dart`, `lib/app.dart`, `lib/core/config/app_config.dart`, `lib/core/utils/app_logger.dart`, `lib/core/theme/*.dart`, `lib/core/l10n/*.dart`, `lib/core/errors/app_exception.dart`, `lib/core/network/*.dart`, `lib/core/storage/*.dart`, `lib/core/location/*.dart`, `lib/core/realtime/*.dart`, `test/core/**`
- Backend dependency: real API contract (code-only; no Flutter SDK/packages installed on workstation)
- Self-review checklist (plan §2.4): ✅ imports verified (38 Dart files), ✅ en/ml parity verified, ✅ no raw colors or `print`, ✅ unit tests written for l10n, storage, network, location, WS
- Commit: pending
