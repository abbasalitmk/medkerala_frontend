# Mobile Implementation Plan – `medkerala-mobile` (Flutter)

One Flutter app for **citizens, blood donors and ambulance drivers** (driver mode by role). Status is tracked in [`../TASK_TRACKER.md`](../TASK_TRACKER.md).

Shared contracts (workspace): [`../../docs/04_API_SPECIFICATION.md`](../../docs/04_API_SPECIFICATION.md), screens in [`../../docs/05_UI_UX_DESIGN_SYSTEM.md`](../../docs/05_UI_UX_DESIGN_SYSTEM.md), architecture §3 in [`../../docs/02_SYSTEM_ARCHITECTURE.md`](../../docs/02_SYSTEM_ARCHITECTURE.md).

> **CODE-ONLY WORKSTATION.** Agents write source files only. No `flutter`/`dart` commands, no package installs, no code generation on this machine. Builds and tests run on the build machine (see AGENTS.md §1A and §3 below). Mobile tasks close as `REVIEW`; the developer moves them to `DONE` after the build-machine check.

---

## 1. Task format
Each task: **Goal · Depends on · Screens · Steps · Files · Acceptance criteria (AC)**. Pick tasks per AGENTS.md §3. Backend dependencies (`BE-*`) are in `../backend/TASK_TRACKER.md`. If the backend is not ready yet, implement against the API contract with a **fake repository** (see §2.3) and switch when the backend is ready.

## 2. Engineering rules

### 2.1 Packages (`pubspec.yaml`) – use exactly these constraints
SDK: `environment: sdk: ">=3.5.0 <4.0.0"`, Flutter ≥ 3.24.

| Package | Constraint | Use |
|---|---|---|
| flutter_riverpod | ^2.6.1 | state management (manual providers, `Notifier`/`AsyncNotifier`) |
| go_router | ^14.8.1 | navigation + guards |
| dio | ^5.8.0+1 | HTTP |
| flutter_secure_storage | ^9.2.4 | tokens |
| hive | ^2.2.3 | offline cache (store JSON strings only – **no adapters/codegen**) |
| hive_flutter | ^1.1.0 | Hive init |
| google_maps_flutter | ^2.12.1 | maps |
| geolocator | ^13.0.2 | location (incl. Android foreground service for driver mode) |
| permission_handler | ^11.4.0 | permissions |
| firebase_core | ^3.13.0 | Firebase |
| firebase_auth | ^5.5.2 | phone OTP |
| firebase_messaging | ^15.2.5 | push |
| firebase_crashlytics | ^4.3.5 | crash reports |
| flutter_local_notifications | ^19.1.0 | foreground notifications, channels |
| web_socket_channel | ^3.0.3 | realtime |
| url_launcher | ^6.3.1 | calls, maps directions |
| share_plus | ^10.1.4 | share hospital/request |
| connectivity_plus | ^6.1.4 | offline detection |
| package_info_plus | ^8.3.0 | app version header |
| device_info_plus | ^11.4.0 | device model |
| cached_network_image | ^3.4.1 | images |
| flutter_svg | ^2.1.0 | icons |
| image_picker | ^1.1.2 | avatar, SOS photo |
| audioplayers | ^6.4.0 | trip offer siren |
| wakelock_plus | ^1.2.10 | keep screen on during driver trip / SOS |
| intl | ^0.20.2 | dates/numbers |
| logger | ^2.5.0 | logging |
| equatable | ^2.0.7 | value equality in models/state |
| flutter_localizations | sdk | Material localisations |
| **dev:** flutter_test (sdk), integration_test (sdk), flutter_lints ^5.0.0, mocktail ^1.0.4 | | |

If the build machine reports a version conflict, the developer adjusts constraints and records it in `PROGRESS_LOG.md`; agents then use the updated `pubspec.yaml` as truth.

### 2.2 Code patterns (no code generation)
- **Models** (`features/<f>/data/models/*.dart`): immutable classes with `final` fields, `const` constructor, `factory X.fromJson(Map<String, dynamic> json)`, `Map<String, dynamic> toJson()`, `copyWith`, extend `Equatable`. Parse defensively (`(json['distance_km'] as num?)?.toDouble()`), enums via `XEnum.fromJson(String)` with `unknown` fallback.
- **Repositories** (`features/<f>/data/<f>_repository.dart`): abstract class + `Api<F>Repository` implementation using `ApiClient`; return models or throw `AppException`. Optional `Fake<F>Repository` returning canned data for early UI work.
- **Providers:** declare in `presentation/providers/<f>_providers.dart`: `final hospitalsRepositoryProvider = Provider<HospitalsRepository>((ref) => ApiHospitalsRepository(ref.watch(apiClientProvider)));` State via `NotifierProvider`/`AsyncNotifierProvider`/`FutureProvider.family`. No `riverpod_annotation`.
- **Localisation (hand-written):** `core/l10n/app_strings.dart` abstract class with one getter/method per string; `strings_en.dart` and `strings_ml.dart` implement it; `AppLocalizationsDelegate` picks by locale; extension `context.l10n`. Add every new string to **both** files (compile error otherwise – that's the point).
- **Theme:** only use `AppColors`, `AppTextStyles`, `AppSpacing`, `AppRadius` tokens; no raw hex/sizes in features.
- **Errors:** `AppException` (`code`, `message`, `statusCode`, `details`) mapped from API error envelope; UI shows `StateView.error` with localised message by `code`; on SOS/ambulance screens always include `HelplineStrip`.
- **Logging:** `AppLogger` (wraps `logger`), never `print`.
- **Navigation:** route paths as constants in `core/router/routes.dart` (match the Route column in `05_UI_UX` §4).
- **Files:** `snake_case.dart`, one public widget per file for screens; widgets ≤ ~250 lines – extract sub-widgets.

### 2.3 Folder skeleton (already created)
```
lib/
├── main_dev.dart  main_staging.dart  main_prod.dart  bootstrap.dart  app.dart
├── core/{config,network,storage,router,theme,l10n,location,push,realtime,widgets,utils,errors}/
└── features/{auth,onboarding,home,hospitals,blood,ambulance,driver,emergency,notifications,profile,settings}/
    ├── data/                (models/, <feature>_repository.dart)
    └── presentation/{providers,screens,widgets}/
assets/{images,icons,fonts,data}/      # data/: bundled first_aid.json, helplines.json (offline)
test/{core,features}/   integration_test/
```

### 2.4 Self-review checklist (agent must tick before setting `REVIEW`)
- [ ] Every `import` resolves to a file that exists or a package in `pubspec.yaml`.
- [ ] No unused imports/variables; no `print`; no `TODO` without task ID.
- [ ] Null-safety correct; no `!` on values that can be null from JSON.
- [ ] `const` used where possible; `super.key` on widgets.
- [ ] All new strings exist in `strings_en.dart` **and** `strings_ml.dart`.
- [ ] JSON keys exactly match `04_API_SPECIFICATION.md`.
- [ ] Loading / empty / error / offline states implemented for each screen.
- [ ] Tests written for models (fromJson/toJson round-trip), repositories (mock Dio with mocktail) and notifiers.
- [ ] `async` gaps: `if (!context.mounted) return;` before using context after await.
- [ ] Code formatted to `dart format` style (2-space indent, trailing commas in widget trees).

## 3. Build machine setup (developer, once)

```bash
cd mobile
flutter create --org com.medkerala --project-name medkerala --platforms android,ios .   # generates android/ ios/ without touching lib/
flutter pub get
```
Then apply the platform config from task **MOB-0.9** (agent writes the snippets in `docs/PLATFORM_CONFIG.md`; developer pastes them into the generated Gradle/Xcode files) and add Firebase files:
- `android/app/google-services.json` (dev/staging Firebase project) – git-ignored
- `ios/Runner/GoogleService-Info.plist` – git-ignored

Run: `flutter run -t lib/main_dev.dart --dart-define-from-file=env/dev.json`.
Verify a `REVIEW` task: `dart format --set-exit-if-changed . && flutter analyze && flutter test` → record result in `PROGRESS_LOG.md` → set `DONE`.

Environments use `--dart-define-from-file=env/<env>.json` (`env/*.json` git-ignored; `env/example.json` committed):
```json
{ "ENV": "dev", "API_BASE_URL": "http://10.0.2.2:8000", "WS_BASE_URL": "ws://10.0.2.2:8000", "MAPS_API_KEY": "" }
```

---

## M0 – Foundation

### MOB-0.1 Project files & entry points
- **Goal:** Source skeleton that compiles after `flutter create .` + `pub get`.
- **Depends on:** PM-01
- **Steps:**
  1. `git init` in `mobile/` (repo `medkerala-mobile`) – developer may do this.
  2. Write `pubspec.yaml` (name `medkerala`, packages §2.1, assets folders, fonts Inter + NotoSansMalayalam families).
  3. Write `analysis_options.yaml` (include `package:flutter_lints/flutter.yaml`; enable `prefer_const_constructors`, `always_declare_return_types`, `avoid_print`, `prefer_single_quotes`, `require_trailing_commas`, `unawaited_futures`).
  4. `core/config/app_config.dart`: `AppConfig` with `env`, `apiBaseUrl`, `wsBaseUrl`, `mapsApiKey` read from `String.fromEnvironment`; `main_dev/staging/prod.dart` call `bootstrap()`.
  5. `bootstrap.dart`: `WidgetsFlutterBinding.ensureInitialized()`, `Firebase.initializeApp()` (no options file – uses native config files), Hive init, Crashlytics error handlers (`FlutterError.onError`, `PlatformDispatcher.instance.onError`), `runApp(ProviderScope(child: MedKeralaApp()))`.
  6. `app.dart`: `MaterialApp.router` with theme, locale from settings provider, localisation delegates.
  7. `env/example.json`, `.gitignore` additions (`env/*.json` except example).
- **Files:** `pubspec.yaml, analysis_options.yaml, lib/main_*.dart, lib/bootstrap.dart, lib/app.dart, lib/core/config/app_config.dart, env/example.json`
- **AC:** Build machine: `flutter analyze` clean, app launches to a placeholder screen.

### MOB-0.2 Theme & design tokens
- **Goal:** `05_UI_UX` §2 tokens in code.
- **Depends on:** MOB-0.1, DES-02
- **Steps:** pull tokens with Figma MCP `get_variable_defs` (or copy from §2 of the doc); write `app_colors.dart`, `app_text_styles.dart` (Inter + Noto Sans Malayalam fallback), `app_spacing.dart`, `app_radius.dart`, `app_theme.dart` (Material 3 `ColorScheme` light + dark, input/button/card/chip/bottom sheet themes); add font files list to `assets/fonts/README.md` for designer to drop files (`DES-10`).
- **Files:** `lib/core/theme/*`
- **AC:** No hard-coded colours outside theme folder (grep check in review).

### MOB-0.3 Core widgets
- **Goal:** Component library from `05_UI_UX` §3.
- **Depends on:** MOB-0.2, DES-03
- **Steps:** implement `AppButton, SosButton (animated pulse), CallButton, HelplineStrip, ModuleCard, AppChip (filter/status/bloodGroup/urgency), AppTextField, PhoneField, OtpField (6 boxes, paste support), AppDropdown, DateField, AppBottomSheet, StateView (loading skeleton/empty/error/offline with actions), FreshnessBadge, StatusTimeline, AppScaffold, AppBottomNav, SectionHeader, DistanceText`; use Figma MCP `get_design_context` per component.
- **Files:** `lib/core/widgets/*`
- **AC:** Widget tests for `SosButton` (tap callback, semantics label), `StateView` (renders actions), `OtpField` (paste fills 6 boxes), `CallButton` (launches `tel:` via injectable launcher).

### MOB-0.4 Localisation (en, ml)
- **Goal:** Hand-written localisation per §2.2.
- **Depends on:** MOB-0.1
- **Steps:** `app_strings.dart` (abstract), `strings_en.dart`, `strings_ml.dart` (initial ~120 common strings: navigation, buttons, errors by code, helplines, states), `app_localizations.dart` (delegate + `context.l10n` extension), `locale_provider.dart` persisted in Hive `settings` box; error code → message mapping function.
- **Files:** `lib/core/l10n/*`
- **AC:** Switching locale rebuilds app text; unit test that delegate returns ml strings for `Locale('ml')`.

### MOB-0.5 Network layer
- **Goal:** Robust API client.
- **Depends on:** MOB-0.1
- **Steps:**
  1. `api_client.dart`: Dio with base URL `/api/v1/`, timeouts (connect 10 s, receive 20 s), headers `Accept-Language`, `X-App-Version`, `X-Platform`.
  2. `auth_interceptor.dart`: attach access token; on 401 `TOKEN_INVALID` → single-flight refresh (`/auth/token/refresh/`, lock with `Completer`) → retry once; refresh failure → clear session → router to `/login`.
  3. `api_exception.dart`: `AppException.fromDioException` parsing error envelope (API spec §1.1); network errors → `code: NETWORK_ERROR`; 426 → emits `upgradeRequired` event.
  4. `endpoints.dart` with all paths from API spec as constants/functions.
  5. Retry interceptor for idempotent GETs (2 retries, backoff) on timeouts.
  6. `connectivity_provider.dart` (connectivity_plus) + global offline banner (S-47).
- **Files:** `lib/core/network/*`
- **AC:** Unit tests with mocked Dio adapter: envelope parsing, refresh single-flight with 3 concurrent 401s → one refresh call, refresh failure clears tokens.

### MOB-0.6 Storage
- **Goal:** Secure tokens and cache.
- **Depends on:** MOB-0.1
- **Steps:** `secure_store.dart` (access, refresh), `cache_store.dart` (Hive boxes `settings`, `cache` storing JSON strings with `savedAt`; helpers `put(key, json)`, `get(key, maxAge)`), keys enum.
- **Files:** `lib/core/storage/*`
- **AC:** Unit tests with in-memory fakes (abstract interfaces injected).

### MOB-0.7 Router & guards
- **Goal:** go_router with all routes from `05_UI_UX` §4.
- **Depends on:** MOB-0.3
- **Steps:** `routes.dart` constants; `app_router.dart` with `redirect`: not onboarded → `/onboarding`; not logged in → `/login`; profile incomplete → `/profile-setup`; role `ambulance_driver` → driver shell (`/driver`); citizen shell with `StatefulShellRoute` bottom nav (Home, Hospitals, Blood, Ambulance, Profile); `refreshListenable` bound to session state; placeholder screens for all routes (replaced by later tasks); deep-link parsing function used by push service.
- **Files:** `lib/core/router/*`, placeholder screens in each feature
- **AC:** Unit tests for redirect logic (table of session states → expected location).

### MOB-0.8 Location service
- **Goal:** Single source of user location.
- **Depends on:** MOB-0.1
- **Steps:** `location_service.dart`: permission flow (permission_handler/geolocator), `getCurrent()` (timeout 10 s, fallback last known, fallback district centroid), `positionStream()` for driver; `currentLocationProvider` (`AsyncNotifier`) holding `{lat, lng, address, district, source: gps|manual|district}`; push to backend `PATCH /me/location/` at most every 15 min.
- **Files:** `lib/core/location/*`
- **AC:** Unit tests for fallback chain using fake geolocator wrapper.

### MOB-0.9 Platform configuration snippets
- **Goal:** Everything the build machine must paste after `flutter create .`.
- **Depends on:** MOB-0.1
- **Steps:** write `docs/PLATFORM_CONFIG.md` containing:
  - Android `AndroidManifest.xml`: permissions (`INTERNET, ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION, ACCESS_BACKGROUND_LOCATION, FOREGROUND_SERVICE, FOREGROUND_SERVICE_LOCATION, POST_NOTIFICATIONS, CALL_PHONE (not required for dial intent – omit), VIBRATE, WAKE_LOCK, USE_FULL_SCREEN_INTENT`), Google Maps `meta-data` API key via `manifestPlaceholders`, default notification channel id `critical_alerts`, `<queries>` for `tel`, `https`, `geo` intents.
  - `android/app/build.gradle(.kts)`: `minSdk 26`, `targetSdk 35`, `google-services` plugin, `manifestPlaceholders["MAPS_API_KEY"]`, optional productFlavors `dev/staging/prod` with `applicationIdSuffix`.
  - Raw sound resource `android/app/src/main/res/raw/siren.mp3` (from DES-10).
  - iOS `Info.plist`: `NSLocationWhenInUseUsageDescription`, `NSLocationAlwaysAndWhenInUseUsageDescription`, `UIBackgroundModes` (`location`, `remote-notification`), `LSApplicationQueriesSchemes` (`tel`, `comgooglemaps`), Maps key in `AppDelegate.swift` (`GMSServices.provideAPIKey`), push capability, min iOS 14.
- **Files:** `docs/PLATFORM_CONFIG.md`
- **AC:** Developer applies snippets; app builds on Android and iOS (recorded in log).

### MOB-0.10 Firebase & push service
- **Goal:** FCM wired with channels and deep links (FR-NTF-01/03/04).
- **Depends on:** MOB-0.7, MOB-0.5
- **Steps:** `push_service.dart`: request permission, get token, `onTokenRefresh` → `POST /me/devices/`; Android channels `critical_alerts` (max importance, `siren` sound, full-screen intent for `trip_offer`), `trip_updates`, `general`; foreground messages shown via flutter_local_notifications; `onMessageOpenedApp` + `getInitialMessage` + local notification tap → `deep_link_handler.dart` maps `data.route` (API spec §9.1) to go_router locations; top-level `@pragma('vm:entry-point')` background handler; also refresh relevant providers on certain types (e.g. `trip_status` invalidates trip provider).
- **Files:** `lib/core/push/*`
- **AC:** Unit test for route mapping of every `data.type`; manual test on device recorded.

### MOB-0.11 WebSocket client
- **Goal:** Reusable realtime client (API spec §10).
- **Depends on:** MOB-0.5
- **Steps:** `ws_client.dart`: connect with `?token=`, envelope parsing to `WsEvent(type, data, ts)`, ping every 25 s, reconnect backoff (1,2,4,8…30 s), refresh token before reconnect if expired, close-code handling (4401 → refresh then retry once; 4403/4404/4409 → stop), `Stream<WsEvent>` broadcast, `send(type, data)`; `wsChannelProvider.family(path)` auto-disposed.
- **Files:** `lib/core/realtime/*`
- **AC:** Unit tests with a fake `WebSocketChannel` for reconnect/backoff and event parsing.

---

## M1 – Auth & onboarding

### MOB-1.1 Splash & bootstrap logic (S-01, S-46)
- **Goal:** Decide first screen; enforce minimum version.
- **Depends on:** MOB-0.7, BE-5.6
- **Steps:** load tokens, `GET /app-config/` (cache it; offline → use cached), compare version → S-46 force update screen with store link; prefetch districts/emergency types/helplines to cache; route via guard.
- **Files:** `features/onboarding/presentation/screens/splash_screen.dart, update_required_screen.dart`, `features/home/data/app_config_repository.dart` + model
- **AC:** Works offline (uses cache, never blocks > 3 s); unit test of version comparison.

### MOB-1.2 Onboarding & language (S-02, S-03)
- **Goal:** First-run experience.
- **Depends on:** MOB-0.4
- **Steps:** language screen first (English / മലയാളം large tiles); 3 onboarding slides (find help fast, blood donors, ambulance tracking) + disclaimer acceptance checkbox (README §6 text); persist `onboarded=true`.
- **AC:** Language choice applied immediately; disclaimer must be accepted to continue.

### MOB-1.3 Permissions screen (S-04)
- **Goal:** Explain then request location + notifications.
- **Depends on:** MOB-0.8, MOB-0.10
- **Steps:** rationale cards; request; handle permanently denied → "Open settings"; allow "Skip" (app works with manual location).
- **AC:** All permission states handled (widget test with fake permission service).

### MOB-1.4 Phone login + OTP (S-05, S-06)
- **Goal:** FR-AUTH-01/02.
- **Depends on:** MOB-0.5, MOB-0.6, BE-1.3
- **Steps:** `AuthRepository`: `verifyPhoneNumber` (Firebase; handle `codeSent`, `verificationCompleted` auto-retrieval on Android, `verificationFailed`, timeout 60 s), `signInWithCredential` → `getIdToken()` → `POST /auth/firebase/` → save tokens → session provider; resend with 30 s timer; dev flavor option "Use test OTP" calling `/auth/dev-otp/*` when `ENV != prod`; after login register device (MOB-0.10) and route to profile setup if `is_new_user` or incomplete. "Emergency? Call 108" link visible on both screens.
- **Files:** `features/auth/**`
- **AC:** Unit tests for `AuthNotifier` states with fake repository (success, invalid code, network error, too many requests).

### MOB-1.5 Profile setup (S-07)
- **Goal:** FR-AUTH-03.
- **Depends on:** MOB-1.4, BE-1.5
- **Steps:** form: full name, gender, DOB (age ≥ 13), district dropdown (from cache), language; `PATCH /me/`; option "Register as blood donor" → after save go to S-14.
- **AC:** Validation tests; success routes to home.

### MOB-1.6 Location picker (S-09)
- **Goal:** Manual location selection.
- **Depends on:** MOB-0.8, BE-4.3 (reverse geocode)
- **Steps:** map with centre pin, "Use my location", reverse geocode on camera idle (debounce 600 ms) via `/geocode/reverse/`, confirm → updates `currentLocationProvider` (`source: manual`).
- **AC:** Works without GPS permission.

---

## M2 – Home & hospitals

### MOB-2.1 Home (S-08)
- **Goal:** Hub screen per `05_UI_UX` §4.1.
- **Depends on:** MOB-0.3, MOB-0.8
- **Steps:** greeting, location chip, bell with unread count (`/notifications/unread-count/`), `SosButton` → `/emergency/sos/new`, `HelplineStrip`, module grid, contextual banners: active SOS (`/emergencies/active/`), active trip (`/ambulance-trips/active/`), nearby requests count for donors; pull-to-refresh.
- **AC:** Renders offline (no banners, helplines work); semantics labels on SOS and call buttons.

### MOB-2.2 Hospitals list & map (S-10)
- **Goal:** FR-HSP-01/03/04.
- **Depends on:** MOB-2.1, BE-2.4
- **Steps:** `HospitalsRepository.search(params)`; `HospitalSearchNotifier` (params: location, radius, filters, query; pagination infinite scroll); search bar with debounce 400 ms; list of `HospitalCard`; map view with markers (custom bitmap per type), tap marker → bottom card; toggle persists; radius selector (5/10/25/50).
- **AC:** Repository + notifier tests (pagination, filter change resets page).

### MOB-2.3 Hospital filters (S-11)
- **Goal:** FR-HSP-02.
- **Depends on:** MOB-2.2
- **Steps:** bottom sheet: type (multi), ownership, specialties (from `/specialties/`), facilities (from `/facilities/`), toggles 24×7, emergency dept, ICU available; quick chips row on list (24×7, ICU, ASV, ARV, Trauma); active filter count badge; reset.
- **AC:** Query params match API spec names exactly (unit test on params → query map).

### MOB-2.4 Hospital detail (S-12)
- **Goal:** FR-HSP-05/07.
- **Depends on:** MOB-2.2, BE-2.4
- **Steps:** header, chips, call/emergency call, directions (`https://www.google.com/maps/dir/?api=1&destination=lat,lng`), share, facility sections with `FreshnessBadge` (stale > 24 h muted), beds table, blood stock grid, specialties; "Send SOS to this hospital" not in MVP (omit).
- **AC:** Handles missing optional fields; widget test for stale badge.

### MOB-2.5 Offline hospital cache
- **Goal:** FR-HSP-08.
- **Depends on:** MOB-2.2, MOB-0.6
- **Steps:** cache last successful first page (+ details viewed) with timestamp; when offline show cached list with banner "Showing saved results from <time>".
- **AC:** Notifier test: network error → cached data state.

---

## M3 – Blood

### MOB-3.1 Blood home (S-13)
- **Goal:** Entry point for donors and requesters.
- **Depends on:** MOB-0.3, BE-3.3
- **Steps:** donor status card (`GET /donors/me/` – 404 → "Become a donor" CTA), availability toggle, actions (Request blood, Find donors, Blood banks, My requests), "Requests near you" preview (first 3 of `/blood-requests/nearby/` if donor).
- **AC:** States for non-donor, eligible donor, ineligible donor (next date shown).

### MOB-3.2 Donor registration (S-14)
- **Goal:** FR-BLD-01/02.
- **Depends on:** MOB-3.1
- **Steps:** blood group chips (8), weight, last donation date (optional), consent checkbox with DPDP text (what we store, who sees phone), location from provider; handle `NOT_ELIGIBLE` reasons with localised explanations; DOB missing → prompt to edit profile.
- **AC:** Validation + error mapping tests.

### MOB-3.3 Donor profile, availability, donations (S-15, S-16)
- **Goal:** FR-BLD-03/10.
- **Depends on:** MOB-3.2
- **Steps:** profile view with eligibility, toggle availability + note, donation history list, log donation form, withdraw as donor (confirm dialog).
- **AC:** Optimistic toggle with rollback on error (notifier test).

### MOB-3.4 Create blood request (S-17)
- **Goal:** FR-BLD-04.
- **Depends on:** MOB-3.1, MOB-2.2, BE-3.6
- **Steps:** 2-step form (patient → hospital & contact); hospital search picker (reuses hospitals repository) or manual entry + map pin; prefill contact with user's name/phone; urgency segmented control; needed-by datetime; submit → navigate to S-19; handle `DUPLICATE` (3 open) and throttle errors.
- **AC:** Request body keys match API spec (unit test of `toJson`).

### MOB-3.5 My requests & request detail (S-18, S-19)
- **Goal:** FR-BLD-08/09.
- **Depends on:** MOB-3.4, BE-3.7
- **Steps:** list with status filters; detail: summary, notified/accepted counts, accepted donors with Call buttons (`/responses/`), actions fulfil (units + select donors) / cancel (reason); refresh on `blood_request_response` push.
- **AC:** Notifier tests for fulfil/cancel state changes.

### MOB-3.6 Nearby requests & respond (S-20, S-21)
- **Goal:** FR-BLD-07.
- **Depends on:** MOB-3.3, BE-3.7
- **Steps:** feed sorted by urgency then distance; detail (donor view) with hospital, distance, time left; Accept → shows contact + "Call requester" + directions; Decline with optional reason; ineligible donors see disabled Accept with reason; deep link target for `blood_request_match`.
- **AC:** `ALREADY_RESPONDED` and closed-request errors handled.

### MOB-3.7 Find donors & blood banks (S-22, S-23)
- **Goal:** FR-BLD-11/12.
- **Depends on:** MOB-3.1, BE-3.8, BE-2.6
- **Steps:** donor search: group selector + radius → anonymised `DonorCard` list + banner "To contact donors, create a request" CTA; blood banks: list with stock for selected group/component, call/directions.
- **AC:** No phone UI on donor search (review check).

---

## M4 – Ambulance & driver mode

### MOB-4.1 Ambulance home (S-24)
- **Goal:** FR-AMB-01.
- **Depends on:** MOB-0.8, BE-4.2
- **Steps:** map with nearby ambulance markers (poll `/ambulances/nearby/` every 20 s while visible), vehicle type cards with ETA, pickup field (→ S-09), Book CTA, Call 108 secondary; if active trip → go to tracking.
- **AC:** Polling stops when screen not visible (lifecycle test).

### MOB-4.2 Book ambulance (S-25)
- **Goal:** FR-AMB-02.
- **Depends on:** MOB-4.1, BE-4.4
- **Steps:** form: pickup (prefilled), vehicle type, patient name/phone/condition, optional destination hospital picker; confirm → `POST /ambulance-trips/` → S-26; `ACTIVE_TRIP_EXISTS` → open existing.
- **AC:** Body matches spec; errors show helplines.

### MOB-4.3 Searching screen (S-26)
- **Goal:** Dispatch feedback.
- **Depends on:** MOB-4.2, MOB-0.11
- **Steps:** connect `ws/v1/trips/{id}/`; animated search UI with round info ("Looking within 10 km… expanding to 25 km"); on `accepted` → S-27; on `no_ambulance_found` → message + **Call 108** primary + retry booking; cancel button.
- **AC:** Notifier test for event-driven transitions with fake WS stream.

### MOB-4.4 Live trip tracking (S-27)
- **Goal:** FR-AMB-04.
- **Depends on:** MOB-4.3
- **Steps:** map with pickup + ambulance marker (interpolate position between updates over 1 s, rotate by heading), camera fit both points, ETA, `StatusTimeline`, driver card with call, cancel (allowed states), reconnect banner; on reconnect re-fetch `GET /ambulance-trips/{id}/`; keep screen on (wakelock) while en route.
- **AC:** Tests for `TripTrackingNotifier` applying `ambulance.location` and `trip.status` events.

### MOB-4.5 Trip completion, rating, history (S-28, S-29)
- **Goal:** FR-AMB-09.
- **Depends on:** MOB-4.4, BE-4.6
- **Steps:** completed screen with summary + 5-star rating + comment; history list with status chips; detail reuses tracking layout in read-only mode.
- **AC:** Rating only once (button disabled after success).

### MOB-4.6 Driver home & location streaming (S-42)
- **Goal:** FR-AMB-05 (online/offline + location).
- **Depends on:** MOB-0.7, MOB-0.11, BE-4.5, BE-6.3
- **Steps:** driver shell; `GET /driver/me/`; online switch → `POST /driver/status/`; `DriverLocationService`: geolocator position stream (distanceFilter 10 m, Android foreground notification "Med Kerala – On duty" via `AndroidSettings.foregroundNotificationConfig`, iOS `allowBackgroundLocationUpdates`), sends `location.update` every 5 s over `ws/v1/driver/`, HTTP fallback `/driver/location/` when WS down; battery-friendly: stop stream when offline; show today's trip count.
- **AC:** Service unit tests (throttle 5 s, drops accuracy > 100 m, fallback path).

### MOB-4.7 Driver offer & active trip (S-43, S-44, S-45)
- **Goal:** FR-AMB-05/06.
- **Depends on:** MOB-4.6
- **Steps:** on `trip.offer` (WS) or `trip_offer` push → full-screen S-43 with siren (audioplayers loop), vibration, 45 s countdown from `expires_at`; accept → `POST /driver/offers/{id}/accept/` (`OFFER_CLOSED` → "Taken by another ambulance"); reject; S-44: map with route target (pickup then destination), "Navigate" opens Google Maps navigation intent, big status button for next transition (`en_route_pickup → arrived_pickup → en_route_destination → completed`), pick destination hospital if none, call patient, cancel before pickup; `trip.cancelled` handling; S-45 history.
- **AC:** State machine notifier tests (allowed next action per status).

---

## M5 – Emergency services

### MOB-5.1 Emergency hub & offline first aid (S-30)
- **Goal:** FR-EMG-01/02, OBJ-4.
- **Depends on:** MOB-0.3, BE-5.2
- **Steps:** bundle `assets/data/first_aid.json` (export of `/emergency-types/?lang=all`) and `assets/data/helplines.json`; repository returns cached/bundled data instantly then refreshes if `content_version` higher; grid of type tiles with custom icons; helplines section.
- **AC:** Works in airplane mode (test with fake repository failing network).

### MOB-5.2 Emergency type detail (S-31)
- **Goal:** FR-EMG-03.
- **Depends on:** MOB-5.1, MOB-2.2
- **Steps:** Do/Don't lists (large readable text, icons), suitable hospitals list `/emergency-types/{code}/hospitals/` with partial-match warning banner, call/directions; sticky "Send SOS" (pre-selects type).
- **AC:** Partial match header handled (shows warning).

### MOB-5.3 SOS flow (S-32, S-33)
- **Goal:** FR-EMG-04/05/06.
- **Depends on:** MOB-5.1, MOB-0.8, BE-5.4
- **Steps:**
  1. Type picker (skip if preselected) → options (ambulance on, contacts on, for self) → 5 s countdown with cancel + haptics.
  2. Location: use current fix; if unavailable within 5 s use last known; if none → ask for manual pin but show Call 108 immediately.
  3. `POST /emergencies/`; on network failure: retry up to 3 times with 2 s backoff while showing "Sending…" and helplines; final failure → full-screen "Could not send – Call 108" (S-32 failure state). `ACTIVE_SOS_EXISTS` → open existing.
  4. S-33 active: status header, elapsed timer, first aid card, alerts list with status chips and call buttons, ambulance mini tracker → S-27, buttons Call 108/112, "I'm safe now" (resolve), cancel (reason).
  5. Wakelock on while active.
- **AC:** Notifier tests for countdown cancel, retry logic, failure state; widget test that helplines are visible in every SOS state.

### MOB-5.4 SOS realtime & contact alerts (S-33, S-34)
- **Goal:** Live hospital responses; contact alert view.
- **Depends on:** MOB-5.3, MOB-0.11, BE-6.4
- **Steps:** subscribe `ws/v1/emergencies/{id}/` → update alert statuses, show accepted hospital banner with note + call, `emergency.trip_assigned` → show tracker; S-34 for `emergency_contact_alert` push: who, type, map, call them, directions.
- **AC:** Event application tests.

### MOB-5.5 Helplines (S-35)
- **Goal:** FR-EMG-10.
- **Depends on:** MOB-5.1
- **Steps:** list by category with district-specific entries for user's district, one-tap call; available offline from bundled JSON.
- **AC:** Offline test.

---

## M6 – Profile, notifications, settings

### MOB-6.1 Profile, edit, emergency contacts (S-36 – S-38)
- **Goal:** FR-AUTH-03/04.
- **Depends on:** MOB-1.5, BE-1.6
- **Steps:** profile overview (avatar, name, phone, district, donor badge), edit profile + avatar upload (image_picker, compress ≤ 1 MB), contacts CRUD (max 5, pick primary, "App user" badge).
- **AC:** Contacts notifier tests incl. max-5 error.

### MOB-6.2 Notification centre (S-39)
- **Goal:** FR-NTF-02.
- **Depends on:** MOB-0.10, BE-6.5
- **Steps:** paginated list grouped by day, unread styling, tap → mark read + deep link, mark all read, live updates via `ws/v1/notifications/` (unread count provider shared with home bell).
- **AC:** Unread count updates on event (test).

### MOB-6.3 Settings (S-40)
- **Goal:** FR-NTF-05, FR-AUTH-05/06.
- **Depends on:** MOB-6.1
- **Steps:** language switch, notification preferences (`PATCH /me/notification-preferences/`, critical alerts not switchable), logout (`/auth/logout/` + delete device + clear storage), delete account (double confirm, `DELETE /me/`).
- **AC:** Logout clears tokens and caches with user data (test).

### MOB-6.4 About, disclaimer, privacy (S-41)
- **Goal:** Legal & trust.
- **Depends on:** MOB-0.4
- **Steps:** app version, disclaimer text, links to privacy/terms (`/app-config/` URLs), support phone, open-source licenses (`showLicensePage`).
- **AC:** Content bilingual.

---

## M7 – Quality & release

### MOB-7.1 Unit & widget test completion
- **Goal:** Coverage ≥ 70 % for `data/` and `providers/`.
- **Depends on:** M1–M6
- **Steps:** fill gaps; golden-free widget tests for critical screens (S-08, S-32, S-33, S-27, S-43).
- **AC:** Build machine `flutter test --coverage` meets target; result logged.

### MOB-7.2 Integration tests
- **Goal:** Automated UJ-1, UJ-2 (happy path) against staging.
- **Depends on:** MOB-7.1, OPS-01
- **Steps:** `integration_test/` flows using dev OTP; run on emulator from build machine.
- **AC:** Both flows pass on Android emulator; recorded in log.

### MOB-7.3 Accessibility, performance, low-network pass
- **Goal:** NFR-08/09.
- **Depends on:** MOB-7.1
- **Steps:** semantics audit, text scale 200 % on S-08/S-32/S-33, contrast check, image sizes, list performance (const, `itemExtent` where possible), throttle network (slow 3G emulator profile) test of SOS.
- **AC:** Checklist in `PROGRESS_LOG.md` all ticked.

### MOB-7.4 App identity & store assets
- **Goal:** Release-ready branding.
- **Depends on:** DES-10
- **Steps:** app icon + adaptive icon + splash config snippets (manual, no `flutter_launcher_icons` codegen required – document asset sizes in `docs/PLATFORM_CONFIG.md`), store listing text en/ml, screenshots list, privacy policy URL, Data safety form answers (location, phone, health-related: blood group).
- **AC:** Assets in repo; listing text reviewed by client.

### MOB-7.5 Release builds & submission
- **Goal:** Play Store internal testing → production; iOS TestFlight.
- **Depends on:** MOB-7.2, MOB-7.3, MOB-7.4, OPS-04
- **Steps:** (build machine) signing config (`key.properties`, git-ignored), `flutter build appbundle -t lib/main_prod.dart --dart-define-from-file=env/prod.json --obfuscate --split-debug-info=build/symbols`, upload symbols to Crashlytics; iOS archive; background-location justification text for Play (driver mode) and App Store review notes with demo driver account.
- **AC:** Internal track build available to testers; versioning `1.0.0+1` documented.
