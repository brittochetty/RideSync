# 🏍️ RideSync — Master Build Tracker
> **Stack:** Flutter (Frontend) + Node.js / Express / MongoDB (Backend — existing, unchanged)
> **Architecture:** Feature-First Clean Architecture + Riverpod
> **Last Updated:** 2026-11-13
> **Rule:** One module at a time. Discuss → Approve → Build → Log.

---

## 🔑 Legend

| Symbol | Meaning |
|---|---|
| 🔴 Not Started | |
| 🟡 In Discussion | |
| 🟠 In Progress | |
| 🟢 Complete | |
| ⚠️ Needs Clarification | |
| 🔍 Feasibility Check Needed | |

---

## 📦 Module Registry

| # | Module Name | Priority | Flutter Status | Backend Ready? | Screens | Notes |
|---|---|---|---|---|---|---|
| M1 | Auth & Security | P1 | 🟢 | ✅ | 4 | Login, Register, MPIN, Secure Storage via Riverpod |
| M2 | User Profile & Portfolio | P1 | 🟢 | ✅ | 2 | Profile edit (Address, Gender), ICE card, Portfolio, Rider QR Code |
| M3 | Home Dashboard / Cockpit | P1 | 🟢 | ✅ | 1 | Live GPS stream, stats strip, Create Vehicle + circular garage |
| M4 | Garage — Vehicle Management | P2 | 🟢 | ✅ | 3 | Add/Edit vehicle, catalog quick-pick, circular drawer, detail sheet |
| M5 | Digital Garage — Maintenance Log | P2 | 🔴 | ❌ | 2 | Service history, PUC history (manual entry) |
| M6 | Convoy / Ride Management | P2 | 🟢 | ✅ | 5 | Create + Vehicle Picker, Join 6-digit code, Lobby, Live Map, Straggler |
| M7 | In-Ride Cockpit (Live HUD) | P2 | 🟢 | ✅ | 1 | Real-time Socket.IO HUD, speedometer, 1-tap reactions, straggler banner |
| M8 | Emergency / Assist (SOS) | P3 | 🔴 | ✅ | 1 | SOS, mechanic, towing |
| M9 | Family Watch | P3 | 🟢 | ✅ | 1 | Zero-login `?watch=RIDECODE` live Socket.IO tracking |
| M10 | Alerts & Notifications | P3 | 🔴 | ❌ | — | Insurance expiry, PUC, straggler push alerts |
| M11 | RTO Violation Check | P4 | 🔴 | 🔍 | — | Feasibility check with client |
| M12 | Discover / Search Routes | P4 | 🔴 | ❌ | 1 | Community route discovery |

---

## 🖥️ Screen Inventory

| Screen | Module | Route Name | Backend Endpoint | Status |
|---|---|---|---|---|
| Splash / Onboarding | M1 | `/splash` | — | 🔴 |
| Login | M1 | `/login` | `POST /api/auth/login` | 🟢 |
| Register | M1 | `/register` | `POST /api/auth/register` | 🟢 |
| MPIN Setup / Entry | M1 | `/mpin` | `IStorageService` hardware Keystore encryption | 🟢 |
| Forgot Password | M1 | `/forgot-password` | `POST /api/auth/forgot-password` (Nodemailer) | 🟢 |
| Home Dashboard | M3 | `/home` | `GET /api/rides` + `GET /api/vehicles` | 🟢 |
| Rider Profile | M2 | `/profile` | `GET/PUT /api/auth/profile` | 🟢 |
| Rider Portfolio | M2 | `/portfolio` | `GET/PUT /api/auth/profile` | 🟢 |
| Rider QR Code | M2 | `/qr` | *(generated locally via qr_flutter)* | 🟢 |
| Garage — My Vehicles | M4 | `/garage` | `GET /api/vehicles` | 🟢 |
| Garage — Add Vehicle | M4 | `/garage/add` | `POST /api/vehicles` | 🟢 |
| Garage — Vehicle Detail | M4 | `/garage/:id` | `PUT/DELETE /api/vehicles/:id` | 🟢 |
| Digital Garage — Service Log | M5 | `/maintenance` | *(new backend route needed)* | 🔴 |
| Digital Garage — PUC History | M5 | `/puc` | *(new backend route needed)* | 🔴 |
| Create Convoy | M6 | `/convoy/create` | `POST /api/rides/create` | 🟢 |
| Join Convoy (6-digit code) | M6 | `/convoy/join` | `POST /api/rides/join` | 🟢 |
| Live Convoy Map | M6 | `/convoy/live` | Socket.IO + `GET /api/rides/:id` | 🔴 |
| In-Ride HUD (Cockpit) | M7 | `/convoy/hud` | Socket.IO | 🔴 |
| Emergency / SOS | M8 | `/assist` | `POST /api/assist` | 🔴 |
| Family Watch | M9 | `/family-watch` | *(TBD — needs client input)* | ⚠️ |
| Search / Discover | M12 | `/search` | *(TBD)* | 🔴 |

---

## 🔌 Backend API Registry (Existing — Node.js)

| Method | Endpoint | Description | Auth Required | Flutter Status |
|---|---|---|---|---|
| POST | `/api/auth/register` | Create new rider account | ❌ | 🔴 |
| POST | `/api/auth/login` | Login, returns JWT token | ❌ | 🔴 |
| GET | `/api/auth/profile` | Get logged-in user profile | ✅ | 🔴 |
| PUT | `/api/auth/profile` | Update profile + emergency contact | ✅ | 🔴 |
| GET | `/api/vehicles` | List user's vehicles | ✅ | 🔴 |
| POST | `/api/vehicles` | Add new vehicle | ✅ | 🔴 |
| PUT | `/api/vehicles/:id` | Update vehicle | ✅ | 🔴 |
| DELETE | `/api/vehicles/:id` | Remove vehicle | ✅ | 🔴 |
| PUT | `/api/vehicles/:id/primary` | Set primary vehicle | ✅ | 🔴 |
| POST | `/api/rides` | Create convoy ride | ✅ | 🔴 |
| POST | `/api/rides/join` | Join ride by 6-digit code | ✅ | 🔴 |
| GET | `/api/rides` | List active rides | ✅ | 🔴 |
| GET | `/api/rides/:id` | Get ride details | ✅ | 🔴 |
| POST | `/api/assist` | Trigger SOS / assist request | ✅ | 🔴 |
| — | Socket.IO events | Real-time GPS location sharing | ✅ | 🔴 |

> **New backend routes needed:** Forgot Password, Digital Garage (service/PUC logs), Family Watch

---

## 🤔 Decision Log

| # | Date | Decision | Reasoning | Status |
|---|---|---|---|---|
| D1 | 2026-11-13 | Flutter for frontend | Native performance, great UI, client liked it | ✅ Locked |
| D2 | 2026-11-13 | Keep Node.js/Express/MongoDB backend | Backend is solid and working — no need to rebuild | ✅ Locked |
| D3 | 2026-11-13 | Feature-First Clean Architecture | Each module = one folder, easy to explain to client | ✅ Locked |
| D4 | 2026-11-13 | Riverpod for state management | Simpler than BLoC, more scalable than Provider | ✅ Locked |
| D5 | 2026-11-13 | MPIN stored locally (not on server) | Security — PIN never leaves the device | 🟡 Proposed |
| D6 | 2026-11-13 | Rider QR generated locally from profile data | No backend dependency for QR | 🟡 Proposed |
| D7 | 2026-11-13 | RTO Violation — feasibility check with client | Third-party API availability uncertain in India | ⚠️ Pending |
| D8 | 2026-11-13 | Family Watch — needs client definition | Unclear if it means live location share to family or alerts | ⚠️ Pending |
| D9 | 2026-11-15 | Caterpillar Yellow Cockpit Theme | Client requested CAT Yellow (`#FFCD00`); centralized in `app_colors.dart` for <15 min future re-theming | ✅ Locked |

---

## ⚠️ Open Questions (For Client Meeting)

| # | Question | Module | Priority |
|---|---|---|---|
| OQ1 | What exactly is "Family Watch"? Live location sharing with non-rider family? Alert system? | M9 | High |
| OQ2 | Forgot Password — via email OTP or SMS OTP? Do we have an email/SMS service? | M1 | High |
| OQ3 | RTO Violation check — which API or data source? Is client providing this? | M11 | Medium |
| OQ4 | Insurance Expiry Alert — manual date entry or auto-check via external API? | M10 | Medium |
| OQ5 | "Rider QR generation" — what data should the QR encode? (Profile link? Emergency info? Rider ID?) | M2 | High |
| OQ6 | MPIN — 4-digit or 6-digit? Biometric fallback (fingerprint)? | M1 | Medium |
| OQ7 | Real road routing (3.5) — which maps API? Google Maps or OpenStreetMap? Client providing API key? | M6 | High |
| OQ8 | Google Maps API key — who is providing/paying for it? | M6 | High |
| OQ9 | Turn-by-turn navigation (3.6) — full nav or just directional arrows? | M6 | Medium |
| OQ10 | "Resources" column in sheet — Britto chatty is assigned to UI. Any other team members? | All | Low |
| OQ11 | "No of Days" column — are we estimating or is client providing timeline? | All | High |

---

## 🏗️ Proposed Build Order (Module by Module)

> Each phase is discussed and approved before starting. ✅

| Phase | Module | Why This Order |
|---|---|---|
| **Phase 0** | Flutter project setup + folder architecture | Foundation — nothing works without this |
| **Phase 1** | M1 — Auth (Login, Register) | Can't test anything without being logged in |
| **Phase 2** | M3 — Home Dashboard / Cockpit UI | First thing client/user sees |
| **Phase 3** | M2 — Profile + Portfolio + QR | Rider identity layer |
| **Phase 4** | M4 — Garage (Vehicle Management) | Core differentiator of RideSync |
| **Phase 5** | M5 — Digital Garage (Maintenance Log) | Extension of Garage |
| **Phase 6** | M6 — Convoy / Ride Management | Core product feature |
| **Phase 7** | M7 — In-Ride Live HUD | Real-time layer on top of M6 |
| **Phase 8** | M8 — Emergency / SOS | Safety feature |
| **Phase 9** | M9 — Family Watch | After client clarifies requirements |
| **Phase 10** | M10 — Alerts & Notifications | Polish layer |
| **Phase 11** | M11, M12 — RTO Check, Discover | Nice-to-have / feasibility pending |

---

## 📐 Flutter Folder Architecture (Decided, Not Yet Built)

```
ridesync_flutter/
├── lib/
│   ├── main.dart
│   ├── app.dart                    ← MaterialApp, theme, routing
│   ├── core/
│   │   ├── theme/                  ← Colors, text styles, dark theme
│   │   ├── network/                ← Dio/http client, interceptors, JWT
│   │   ├── storage/                ← Secure local storage (flutter_secure_storage)
│   │   ├── utils/                  ← Date formatters, validators, helpers
│   │   └── widgets/                ← Shared UI components (buttons, cards, loaders)
│   └── features/
│       ├── auth/                   ← M1
│       │   ├── data/
│       │   ├── domain/
│       │   └── presentation/
│       ├── profile/                ← M2
│       ├── home/                   ← M3
│       ├── garage/                 ← M4 + M5
│       ├── convoy/                 ← M6 + M7
│       ├── assist/                 ← M8
│       └── family_watch/           ← M9
├── assets/
│   ├── images/
│   ├── icons/
│   └── fonts/
└── pubspec.yaml
```

---

## 🎨 Design System (CAT Yellow Cockpit Theme)

| Token | Value | Usage |
|---|---|---|
| Primary Accent | `#FFCD00` | Caterpillar Yellow — primary CTA, badges, active elements, speed dials |
| Secondary Accent | `#E59B00` | Amber Orange — alerts, warnings, straggler notification |
| Background | `#121216` | Asphalt Dark — app background (optimal for outdoor glare/contrast) |
| Card Surface | `#1B1B22` | Industrial Dark — cards, vehicle drawer, containers |
| Surface Subtle | `#24242E` | Input fields, search bars, secondary surfaces |
| Border | `#2C2C38` | Gunmetal dividers, card outlines |
| Text Primary | `#FFFFFF` | Headings, primary text |
| Text Secondary | `#9E9EB2` | Subtitles, hints, meta information |
| Success | `#2ECC71` | Online status, connected, safe state |
| Danger / SOS | `#E63946` | Emergency SOS trigger button |

