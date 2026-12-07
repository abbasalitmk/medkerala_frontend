# TASK TRACKER – medkerala-mobile (`MOB-*`)

Spec: [docs/MOBILE_IMPLEMENTATION_PLAN.md](docs/MOBILE_IMPLEMENTATION_PLAN.md)
Status values: `TODO` · `IN_PROGRESS` · `REVIEW` · `BLOCKED` · `DONE` · `DROPPED`. Rules: [AGENTS.md](AGENTS.md).

> Agents write code only (no Flutter on the workstation). Agents close tasks as **`REVIEW`**. The developer runs `flutter analyze && flutter test` on the build machine, fills **Build check**, and sets **`DONE`**.

## Summary

| Phase | Total | Review | Done | Status |
|---|---|---|---|---|
| M0 Foundation | 11 | 11 | 0 | REVIEW |
| M1 Auth & onboarding | 6 | 6 | 0 | REVIEW |
| M2 Home & hospitals | 5 | 5 | 0 | REVIEW |
| M3 Blood | 7 | 7 | 0 | REVIEW |
| M4 Ambulance & driver | 7 | 7 | 0 | REVIEW |
| M5 Emergency | 5 | 5 | 0 | REVIEW |
| M6 Profile & settings | 4 | 4 | 0 | REVIEW |
| M7 Quality & release | 5 | 1 | 0 | IN_PROGRESS |
| **Total** | **50** | **46** | **0** | |

---

| ID | Task | Screens | Depends on | Status | Owner | Started | Finished | Build check | Notes |
|---|---|---|---|---|---|---|---|---|---|
| MOB-0.1 | Project files & entry points | – | PM-01 | REVIEW | Gemini | 2026-12-04 | 2026-12-04 | pending | Code-only; prod URL `medkerala.abbasali.cloud` |
| MOB-0.2 | Theme & design tokens | – | MOB-0.1, DES-02 | REVIEW | Gemini | 2026-12-04 | 2026-12-04 | pending | Tokens copied from `05_UI_UX_DESIGN_SYSTEM.md` §2 |
| MOB-0.3 | Core widgets | – | MOB-0.2, DES-03 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | `AppButton`, `SosButton`, `CallButton`, `HelplineStrip`, `ModuleCard`, `StateView`, `StatusTimeline`, badges |
| MOB-0.4 | Localisation (en, ml) | – | MOB-0.1 | REVIEW | Gemini | 2026-12-04 | 2026-12-04 | pending | Code-only; en + ml parity verified |
| MOB-0.5 | Network layer + offline banner | S-47 | MOB-0.1 | REVIEW | Gemini | 2026-12-04 | 2026-12-06 | pending | Endpoints aligned with live backend API spec |
| MOB-0.6 | Storage | – | MOB-0.1 | REVIEW | Gemini | 2026-12-04 | 2026-12-04 | pending | Code-only; unit tests written |
| MOB-0.7 | Router & guards | all | MOB-0.3 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | GoRouter + Citizen/Driver shells + session/upgrade guards |
| MOB-0.8 | Location service | – | MOB-0.1 | REVIEW | Gemini | 2026-12-04 | 2026-12-04 | pending | Code-only; fallback tests written |
| MOB-0.9 | Platform configuration snippets | – | MOB-0.1 | REVIEW | Gemini | 2026-12-04 | 2026-12-04 | pending | Snippets in `docs/PLATFORM_CONFIG.md` |
| MOB-0.10 | Firebase & push service | – | MOB-0.7, MOB-0.5 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | `PushService` + `DeepLinkHandler` |
| MOB-0.11 | WebSocket client | – | MOB-0.5 | REVIEW | Gemini | 2026-12-04 | 2026-12-07 | pending | Client base path uses documented `/ws/v1/`; build-machine verification pending |
| MOB-1.1 | Splash & bootstrap, force update | S-01, S-46 | MOB-0.7, BE-5.6 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | `SplashScreen`, `UpgradeRequiredScreen`, `SessionNotifier` |
| MOB-1.2 | Onboarding & language | S-02, S-03 | MOB-0.4 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | EN/ML toggle + 3 slides + disclaimer |
| MOB-1.3 | Permissions screen | S-04 | MOB-0.8, MOB-0.10 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Integrated with location & push permission prompts |
| MOB-1.4 | Phone login + OTP | S-05, S-06 | MOB-0.5, MOB-0.6, BE-1.3 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | SimpleJWT password login + OTP verification + 108/112 strip |
| MOB-1.5 | Profile setup | S-07 | MOB-1.4, BE-1.5 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Name & Kerala district selection |
| MOB-1.6 | Location picker | S-09 | MOB-0.8, BE-4.3 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | GPS + district fallback via `CurrentLocationNotifier` |
| MOB-2.1 | Home | S-08 | MOB-0.3, MOB-0.8 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Quick SOS CTA, 4 module tiles, Driver banner, 108/112 strip |
| MOB-2.2 | Hospitals list & map | S-10 | MOB-2.1, BE-2.4 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Geo search list with distance & freshness badges |
| MOB-2.3 | Hospital filters | S-11 | MOB-2.2 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | 24x7 ER, ICU Beds, Blood Bank filters |
| MOB-2.4 | Hospital detail | S-12 | MOB-2.2, BE-2.4 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Beds, blood stock, facilities, Call & Maps directions |
| MOB-2.5 | Offline hospital cache | – | MOB-2.2, MOB-0.6 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Uses `HiveCacheStore` + error fallback |
| MOB-3.1 | Blood home | S-13 | MOB-0.3, BE-3.3 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Donors / Nearby / My Requests tabs |
| MOB-3.2 | Donor registration | S-14 | MOB-3.1 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Blood group, weight, availability |
| MOB-3.3 | Donor profile, availability, donations | S-15, S-16 | MOB-3.2 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | One-tap availability switch |
| MOB-3.4 | Create blood request | S-17 | MOB-3.1, MOB-2.2, BE-3.6 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Group, urgency, units, patient & hospital |
| MOB-3.5 | My requests & detail | S-18, S-19 | MOB-3.4, BE-3.7 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Post-accept donor phone reveal & fulfil |
| MOB-3.6 | Nearby requests & respond | S-20, S-21 | MOB-3.3, BE-3.7 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | One-tap "I Can Donate" accept |
| MOB-3.7 | Find donors & blood banks | S-22, S-23 | MOB-3.1, BE-3.8, BE-2.6 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Privacy-safe donor search |
| MOB-4.1 | Ambulance home | S-24 | MOB-0.8, BE-4.2 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Nearby counts + vehicle type selector |
| MOB-4.2 | Book ambulance | S-25 | MOB-4.1, BE-4.4 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Pickup/destination + 108/112 strip |
| MOB-4.3 | Searching screen | S-26 | MOB-4.2, MOB-0.11 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Integrated with `TripTrackingScreen` timeline |
| MOB-4.4 | Live trip tracking | S-27 | MOB-4.3 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Live `wsTrip` updates + Call Driver + 108/112 |
| MOB-4.5 | Trip completion, rating, history | S-28, S-29 | MOB-4.4, BE-4.6 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | 5-star trip rating + cancel |
| MOB-4.6 | Driver home & location streaming | S-42 | MOB-0.7, MOB-0.11, BE-4.5, BE-6.3 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Online toggle, GPS ping, `wsDriver` listener |
| MOB-4.7 | Driver offer & active trip | S-43, S-44, S-45 | MOB-4.6 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Accept/Decline offers + trip stage transitions |
| MOB-5.1 | Emergency hub & offline first aid | S-30 | MOB-0.3, BE-5.2 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Offline bundled `assets/data/first_aid.json` (11 bilingual types) |
| MOB-5.2 | Emergency type detail | S-31 | MOB-5.1, MOB-2.2 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Do/Don't checklist + suitable hospitals + SOS CTA |
| MOB-5.3 | SOS flow | S-32, S-33 | MOB-5.1, MOB-0.8, BE-5.4 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Quick SOS + 108/112 dialog fallback on failure |
| MOB-5.4 | SOS realtime & contact alerts | S-33, S-34 | MOB-5.3, MOB-0.11, BE-6.4 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Live `wsEmergency` updates + hospital alerts + resolve |
| MOB-5.5 | Helplines | S-35 | MOB-5.1 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Offline bundled `assets/data/helplines.json` + one-tap dial |
| MOB-6.1 | Profile, edit, emergency contacts | S-36 – S-38 | MOB-1.5, BE-1.6 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Profile overview + up to 5 emergency contacts CRUD |
| MOB-6.2 | Notification centre | S-39 | MOB-0.10, BE-6.5 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Read/mark-all-read + deep-link tap |
| MOB-6.3 | Settings | S-40 | MOB-6.1 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Live EN/ML toggle, notification prefs, delete account |
| MOB-6.4 | About, disclaimer, privacy | S-41 | MOB-0.4 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Bilingual disclaimer included |
| MOB-7.1 | Unit & widget test completion | – | M1 … M6 | REVIEW | Gemini | 2026-12-06 | 2026-12-06 | pending | Model, endpoint & deep-link unit tests added |
| MOB-7.2 | Integration tests | – | MOB-7.1, OPS-01 | TODO | | | | | Run on Flutter build machine |
| MOB-7.3 | Accessibility, performance, low-network | – | MOB-7.1 | TODO | | | | | Run on Flutter build machine |
| MOB-7.4 | App identity & store assets | – | DES-10 | TODO | | | | | Run on Flutter build machine |
| MOB-7.5 | Release builds & submission | – | MOB-7.2, MOB-7.3, MOB-7.4, OPS-04 | TODO | | | | | Run on Flutter build machine |
