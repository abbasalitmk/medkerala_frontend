# AGENTS.md – medkerala-mobile

Repo-specific rules for the Med Kerala Flutter application.

## 1. What this repo is
The Flutter mobile app for Med Kerala: citizens, blood donors, and ambulance drivers (driver mode by role). It is a **separate git repository** (`medkerala_frontend`).

## 2. Architecture & Build Setup
- **No code generation**: do not add `freezed`, `json_serializable`, `riverpod_generator`, `build_runner`, or `flutter gen-l10n`. Hand-write models (`fromJson` / `toJson` / `copyWith`), plain Riverpod providers, and EN/ML strings in `lib/core/l10n/`.
- **First-time native scaffold**: run `flutter create --org com.medkerala --project-name medkerala --platforms android,ios .` and apply `docs/PLATFORM_CONFIG.md`, then `flutter pub get`.
- **Run**: `flutter run -t lib/main_prod.dart --dart-define-from-file=env/prod.json` (see [README.md](README.md) for dev/staging/release builds).
- **Verify**: `dart format --set-exit-if-changed . && flutter analyze && flutter test`.

## 3. Where to look
| Need | File |
|---|---|
| Setup, run & release build guide | `README.md` |
| Android/iOS permissions & Firebase setup | `docs/PLATFORM_CONFIG.md` |
| Task list & status | `TASK_TRACKER.md` |
| Task specs (`MOB-*`), packages, patterns | `docs/MOBILE_IMPLEMENTATION_PLAN.md` |
| API / WS / push contract | `../docs/04_API_SPECIFICATION.md` |
| Screens, routes, tokens, components | `../docs/05_UI_UX_DESIGN_SYSTEM.md` |

## 4. Workflow
1. Pick and claim a task in `TASK_TRACKER.md`.
2. Implement following the theme tokens (`core/theme/`) and reusable widgets (`core/widgets/`).
3. Add or update unit/widget tests under `test/`.
4. Verify formatting, static analysis, and tests (`dart format`, `flutter analyze`, `flutter test`).
5. Update `TASK_TRACKER.md` and `PROGRESS_LOG.md`, then commit in this repo only: `feat(<feature>): <summary> [MOB-x.y]`.

## 5. Non-negotiables
- Every emergency-related screen (SOS, ambulance, emergency hub, error states) must surface **Call 108 / Call 112**.
- No hard-coded UI strings (use `context.l10n`) and no hard-coded colours/sizes (use `AppColors`, `AppSpacing`, `AppRadius`).
- JSON keys must match the backend API contract (`https://medkerala.abbasali.cloud/api/v1/`).
- Never commit secrets (`env/dev.json`, `env/prod.json`, `google-services.json`, `GoogleService-Info.plist`, keystores).
