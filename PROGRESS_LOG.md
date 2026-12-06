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
