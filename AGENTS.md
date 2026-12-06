# AGENTS.md – medkerala-mobile

Repo-specific rules. The workspace-level rules in `../AGENTS.md` also apply. Read both.

## 1. What this repo is
The Flutter app for Med Kerala: citizens, blood donors, and ambulance drivers (driver mode by role). It is a **separate git repository** (`medkerala-mobile`).

## 2. ⚠️ CODE-ONLY WORKSTATION
The Flutter SDK is **not installed** on the machine where agents work. Builds/tests run on a separate build machine.

- **Never run** `flutter`, `dart`, `pub`, `build_runner`, `flutter create`, `pod`, `gradle` here, and do not install anything.
- **Write source files only** (`pubspec.yaml`, `lib/**`, `test/**`, `assets/**`, `docs/**`, `env/example.json`).
- **No code generation**: no `freezed`, `json_serializable`, `riverpod_generator`, `build_runner`, `flutter gen-l10n`, `flutterfire configure` outputs. Hand-write models, providers and localisation (plan §2.2).
- `android/` and `ios/` folders are generated on the build machine by `flutter create .`; platform changes go into `docs/PLATFORM_CONFIG.md` as paste-ready snippets (MOB-0.9) unless those folders already exist in the repo.
- Close tasks as **`REVIEW`**. The developer verifies on the build machine and sets `DONE`.

## 3. Where to look
| Need | File |
|---|---|
| Your task list & status | `TASK_TRACKER.md` |
| Task specs (`MOB-*`), packages, patterns, self-review checklist | `docs/MOBILE_IMPLEMENTATION_PLAN.md` |
| API / WS / push contract | `../docs/04_API_SPECIFICATION.md` |
| Screens, routes, tokens, components | `../docs/05_UI_UX_DESIGN_SYSTEM.md` |
| Figma / Stitch MCP | `../docs/06_DESIGN_MCP_SETUP.md` |
| Conventions | `../docs/09_CONVENTIONS.md` |

## 4. Workflow
1. Pick and claim a task in `TASK_TRACKER.md` (lowest `TODO` whose deps are `DONE`; backend deps may be bypassed with a fake repository – note it).
2. For UI tasks: get the Figma frame from the mapping table, pull `get_design_context` + `get_screenshot` via Figma MCP, and build with existing `core/widgets` and theme tokens.
3. Implement + write tests (models, repositories, notifiers, critical widgets).
4. Run the **self-review checklist** (plan §2.4) – you cannot run the analyzer, so be meticulous.
5. Set `REVIEW`, fill dates, add a `PROGRESS_LOG.md` entry listing every file created/changed.
6. Commit **in this repo only**: `feat(<feature>): <summary> [MOB-x.y]`.

## 5. Non-negotiables
- Every emergency-related screen (SOS, ambulance, emergency hub, error states) shows Call 108 / Call 112.
- No hard-coded strings (use `context.l10n`) and no hard-coded colours/sizes (use theme tokens).
- JSON keys exactly as in the API spec.
- No secrets in code: Maps key and URLs come from `--dart-define-from-file=env/<env>.json`.
