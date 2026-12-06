# TASK TRACKER – medkerala-mobile (`MOB-*`)

Spec: [docs/MOBILE_IMPLEMENTATION_PLAN.md](docs/MOBILE_IMPLEMENTATION_PLAN.md)
Status values: `TODO` · `IN_PROGRESS` · `REVIEW` · `BLOCKED` · `DONE` · `DROPPED`. Rules: [AGENTS.md](AGENTS.md).

> Agents write code only (no Flutter on the workstation). Agents close tasks as **`REVIEW`**. The developer runs `flutter analyze && flutter test` on the build machine, fills **Build check**, and sets **`DONE`**.

## Summary

| Phase | Total | Review | Done | Status |
|---|---|---|---|---|
| M0 Foundation | 11 | 8 | 0 | IN_PROGRESS |
| M1 Auth & onboarding | 6 | 0 | 0 | TODO |
| M2 Home & hospitals | 5 | 0 | 0 | TODO |
| M3 Blood | 7 | 0 | 0 | TODO |
| M4 Ambulance & driver | 7 | 0 | 0 | TODO |
| M5 Emergency | 5 | 0 | 0 | TODO |
| M6 Profile & settings | 4 | 0 | 0 | TODO |
| M7 Quality & release | 5 | 0 | 0 | TODO |
| **Total** | **50** | **8** | **0** | |

Backend dependencies refer to [`../backend/TASK_TRACKER.md`](../backend/TASK_TRACKER.md). If a backend dependency is not DONE, the task may proceed with a fake repository, and that must be noted in Notes ("fake repo – switch when BE-x.y done").

---

| ID | Task | Screens | Depends on | Status | Owner | Started | Finished | Build check | Notes |
|---|---|---|---|---|---|---|---|---|---|
| MOB-0.1 | Project files & entry points | – | PM-01 | REVIEW | Gemini | 2026-12-04 | 2026-12-04 | pending | Code-only; local `git init` done |
| MOB-0.2 | Theme & design tokens | – | MOB-0.1, DES-02 | REVIEW | Gemini | 2026-12-04 | 2026-12-04 | pending | Tokens copied from `05_UI_UX_DESIGN_SYSTEM.md` §2 |
| MOB-0.3 | Core widgets | – | MOB-0.2, DES-03 | TODO | | | | | |
| MOB-0.4 | Localisation (en, ml) | – | MOB-0.1 | REVIEW | Gemini | 2026-12-04 | 2026-12-04 | pending | Code-only; en + ml parity verified |
| MOB-0.5 | Network layer + offline banner | S-47 | MOB-0.1 | REVIEW | Gemini | 2026-12-04 | 2026-12-04 | pending | Code-only; unit tests written |
| MOB-0.6 | Storage | – | MOB-0.1 | REVIEW | Gemini | 2026-12-04 | 2026-12-04 | pending | Code-only; unit tests written |
| MOB-0.7 | Router & guards | all | MOB-0.3 | TODO | | | | | |
| MOB-0.8 | Location service | – | MOB-0.1 | REVIEW | Gemini | 2026-12-04 | 2026-12-04 | pending | Code-only; fallback tests written |
| MOB-0.9 | Platform configuration snippets | – | MOB-0.1 | REVIEW | Gemini | 2026-12-04 | 2026-12-04 | pending | Snippets in `docs/PLATFORM_CONFIG.md` |
| MOB-0.10 | Firebase & push service | – | MOB-0.7, MOB-0.5 | TODO | | | | | |
| MOB-0.11 | WebSocket client | – | MOB-0.5 | REVIEW | Gemini | 2026-12-04 | 2026-12-04 | pending | Code-only; fake channel tests written |
| MOB-1.1 | Splash & bootstrap, force update | S-01, S-46 | MOB-0.7, BE-5.6 | TODO | | | | | |
| MOB-1.2 | Onboarding & language | S-02, S-03 | MOB-0.4 | TODO | | | | | |
| MOB-1.3 | Permissions screen | S-04 | MOB-0.8, MOB-0.10 | TODO | | | | | |
| MOB-1.4 | Phone login + OTP | S-05, S-06 | MOB-0.5, MOB-0.6, BE-1.3 | TODO | | | | | |
| MOB-1.5 | Profile setup | S-07 | MOB-1.4, BE-1.5 | TODO | | | | | |
| MOB-1.6 | Location picker | S-09 | MOB-0.8, BE-4.3 | TODO | | | | | |
| MOB-2.1 | Home | S-08 | MOB-0.3, MOB-0.8 | TODO | | | | | |
| MOB-2.2 | Hospitals list & map | S-10 | MOB-2.1, BE-2.4 | TODO | | | | | |
| MOB-2.3 | Hospital filters | S-11 | MOB-2.2 | TODO | | | | | |
| MOB-2.4 | Hospital detail | S-12 | MOB-2.2, BE-2.4 | TODO | | | | | |
| MOB-2.5 | Offline hospital cache | – | MOB-2.2, MOB-0.6 | TODO | | | | | |
| MOB-3.1 | Blood home | S-13 | MOB-0.3, BE-3.3 | TODO | | | | | |
| MOB-3.2 | Donor registration | S-14 | MOB-3.1 | TODO | | | | | |
| MOB-3.3 | Donor profile, availability, donations | S-15, S-16 | MOB-3.2 | TODO | | | | | |
| MOB-3.4 | Create blood request | S-17 | MOB-3.1, MOB-2.2, BE-3.6 | TODO | | | | | |
| MOB-3.5 | My requests & detail | S-18, S-19 | MOB-3.4, BE-3.7 | TODO | | | | | |
| MOB-3.6 | Nearby requests & respond | S-20, S-21 | MOB-3.3, BE-3.7 | TODO | | | | | |
| MOB-3.7 | Find donors & blood banks | S-22, S-23 | MOB-3.1, BE-3.8, BE-2.6 | TODO | | | | | |
| MOB-4.1 | Ambulance home | S-24 | MOB-0.8, BE-4.2 | TODO | | | | | |
| MOB-4.2 | Book ambulance | S-25 | MOB-4.1, BE-4.4 | TODO | | | | | |
| MOB-4.3 | Searching screen | S-26 | MOB-4.2, MOB-0.11 | TODO | | | | | |
| MOB-4.4 | Live trip tracking | S-27 | MOB-4.3 | TODO | | | | | |
| MOB-4.5 | Trip completion, rating, history | S-28, S-29 | MOB-4.4, BE-4.6 | TODO | | | | | |
| MOB-4.6 | Driver home & location streaming | S-42 | MOB-0.7, MOB-0.11, BE-4.5, BE-6.3 | TODO | | | | | |
| MOB-4.7 | Driver offer & active trip | S-43, S-44, S-45 | MOB-4.6 | TODO | | | | | |
| MOB-5.1 | Emergency hub & offline first aid | S-30 | MOB-0.3, BE-5.2 | TODO | | | | | |
| MOB-5.2 | Emergency type detail | S-31 | MOB-5.1, MOB-2.2 | TODO | | | | | |
| MOB-5.3 | SOS flow | S-32, S-33 | MOB-5.1, MOB-0.8, BE-5.4 | TODO | | | | | |
| MOB-5.4 | SOS realtime & contact alerts | S-33, S-34 | MOB-5.3, MOB-0.11, BE-6.4 | TODO | | | | | |
| MOB-5.5 | Helplines | S-35 | MOB-5.1 | TODO | | | | | |
| MOB-6.1 | Profile, edit, emergency contacts | S-36 – S-38 | MOB-1.5, BE-1.6 | TODO | | | | | |
| MOB-6.2 | Notification centre | S-39 | MOB-0.10, BE-6.5 | TODO | | | | | |
| MOB-6.3 | Settings | S-40 | MOB-6.1 | TODO | | | | | |
| MOB-6.4 | About, disclaimer, privacy | S-41 | MOB-0.4 | TODO | | | | | |
| MOB-7.1 | Unit & widget test completion | – | M1 … M6 | TODO | | | | | |
| MOB-7.2 | Integration tests | – | MOB-7.1, OPS-01 | TODO | | | | | |
| MOB-7.3 | Accessibility, performance, low-network | – | MOB-7.1 | TODO | | | | | |
| MOB-7.4 | App identity & store assets | – | DES-10 | TODO | | | | | |
| MOB-7.5 | Release builds & submission | – | MOB-7.2, MOB-7.3, MOB-7.4, OPS-04 | TODO | | | | | |
