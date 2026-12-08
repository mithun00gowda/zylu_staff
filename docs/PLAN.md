# Implementation Plan

Requirements live in [SPEC.md](SPEC.md). This file covers how the app gets built.

## 1. Architecture

```
┌──────────────────────┐   HTTP/JSON    ┌──────────────────────────┐     ┌──────────┐
│ Flutter app          │ ─────────────▶ │ Laravel 13 API           │ ──▶ │ SQLite   │
│ (Android/iOS/Web)    │  /api/employees│ Route → Controller       │     │ (MySQL   │
│ UI → State → Repo    │ ◀───────────── │  → Eloquent Model        │ ◀── │ optional)│
│      → ApiClient     │                │  → EmployeeResource      │     └──────────┘
└──────────────────────┘                └──────────────────────────┘
          highlight rule is computed ONLY in the backend (Employee model accessor)
```

## 2. Repo layout

```
assesment/
├── README.md              # how to run both apps, AI workflow notes
├── CLAUDE.md              # instructions for the AI agent (points to the spec)
├── docs/
│   ├── SPEC.md
│   ├── PLAN.md
│   └── AI_WORKFLOW.md     # prompts used, what was reviewed or changed by hand
├── backend/               # Laravel
│   ├── app/Models/Employee.php            # yearsOfService, isHighlighted accessors
│   ├── app/Http/Controllers/Api/EmployeeController.php
│   ├── app/Http/Resources/EmployeeResource.php
│   ├── database/migrations/xxxx_create_employees_table.php
│   ├── database/factories/EmployeeFactory.php
│   ├── database/seeders/EmployeeSeeder.php
│   ├── routes/api.php
│   └── tests/Feature/EmployeeApiTest.php  # BR-2 edge cases
└── frontend/              # Flutter
    └── lib/
        ├── main.dart
        ├── core/config.dart  core/api_client.dart  core/theme.dart
        ├── features/employees/
        │   ├── data/employee.dart  employee_repository.dart
        │   ├── state/employee_list_controller.dart
        │   └── ui/employee_list_screen.dart  employee_card.dart
        │       employee_detail_screen.dart  summary_bar.dart
        └── test/  employee_model_test.dart  employee_card_test.dart
```

## 3. UI design and flow

Look: Material 3, clean B2B SaaS cards, in the style of a salon back office.

Colors:
- Primary: indigo/purple seed color.
- **Green is reserved for the highlight rule**: card background `#E8F5E9`, left border `#2E7D32`, badge text `#1B5E20`, so it reads clearly against the neutral cards.
- Inactive staff: greyed-out text with an "Inactive" pill.

```
Splash/Load ─▶ Employee List ──tap card──▶ Employee Detail
                 │  ├─ pull to refresh
                 │  ├─ search + filter chips
                 │  └─ error ─▶ Retry
                 └─(stretch) FAB ─▶ Add/Edit form ─▶ back to list (refresh)
```

**Employee List wireframe**
```
┌─────────────────────────────────────┐
│ Staff Directory                ⟳    │
│ [🔍 Search name, code, role      ]  │
│ (Total 20)(Active 16)(Inactive 4)(5+ yrs 7) │
│ [All] [Active] [Inactive] [5+ yrs]  │
│ ■ green = active & >5 years         │
│ ┌─────────────────────────────────┐ │
│ ┃ AR  Ananya Rao        [5+ yrs]  │ │ ← green card
│ ┃     Senior Stylist · Indiranagar│ │
│ ┃     ZY-0001 · Joined Mar 2018 · 8y│
│ └─────────────────────────────────┘ │
│ ┌─────────────────────────────────┐ │
│ │ KM  Karan Mehta       ● Active  │ │ ← normal card
│ │     Receptionist · HSR · 2y     │ │
│ └─────────────────────────────────┘ │
└─────────────────────────────────────┘
```
The layout is responsive: a single list on phones, a 2–3 column grid on tablets and web.

## 4. Tech choices

| Concern | Choice | Why |
|---|---|---|
| Backend | Laravel 13, PHP 8.3+ (built on 8.6) | Required, and it is mainstream |
| DB | SQLite (default), MySQL via `.env` | No setup for reviewers |
| API shape | `JsonResource` + `meta` counts | Clean contract |
| Flutter HTTP | `http` (or `dio`) | Simple |
| State | `provider` + `ChangeNotifier` (or Riverpod) | Easy to explain in the interview |
| Dates | `intl` | Formatting |
| Tests | Pest/PHPUnit, `flutter_test` | NFR-4 |

## 5. Build phases (each phase = one commit)

1. **Scaffold**: `git init`, folders, CLAUDE.md, spec docs.
2. **Backend data**: migration, model with accessors (BR-1/2), factory, seeder (FR-4).
3. **Backend API**: routes, controller with filters, resource with meta, CORS (FR-1–3).
4. **Backend tests**: edge cases at exactly 5y, 5y+1d, and inactive 10y.
5. **Flutter data layer**: model, ApiClient, repository, config with dart-define.
6. **Flutter UI**: list, card with green highlight, summary, search/filter, states, detail.
7. **Flutter tests**: model parse test and highlight widget test.
8. **Stretch**: CRUD endpoints and form.
9. **Docs**: README run steps, screenshots, AI_WORKFLOW.md. Push to GitHub.

## 6. Environment status (checked on the development machine)

| Tool | Status |
|---|---|
| Flutter 3.47.9 / Dart 3.13.7 | ✅ installed |
| sqlite3 | ✅ installed |
| git | ✅ installed |
| PHP 8.6 | ✅ installed (`brew install php`) |
| Composer 2.11 | ✅ installed (`brew install composer`) |
| Laravel installer | optional: `composer global require laravel/installer` (or use `composer create-project laravel/laravel backend`) |
| MySQL | not needed (SQLite default) |

## 7. Recommended skills, plugins and packages

**Skills to show in the interview:** Laravel (Eloquent, migrations, API Resources, validation, feature tests), REST design, Flutter (widgets, state management, async/error handling, responsive layout), Dart null-safety and JSON parsing, git hygiene, and spec-driven AI workflow (writing specs, reviewing AI output, explaining every file).

**Claude Code workflow (the "AI-native" part):**
- `CLAUDE.md` tells the agent to treat SPEC.md as the source of truth and cite requirement IDs.
- Plan mode: plan each phase before code is generated.
- `/code-review` on the finished diff, and `/simplify` for cleanup.
- `/run`: launch the app to verify it works.
- `docs/AI_WORKFLOW.md`: log the prompts and what was corrected by hand (reviewers check that you understand the code).

**Editor plugins (VS Code):** Flutter + Dart, PHP Intelephense, Laravel extension, SQLite Viewer, REST Client / Thunder Client.

**Packages:**
- Backend: built-in `laravel/sanctum` is not needed (no auth). Use `php artisan install:api` for API routes, and add Pest if you want.
- Flutter: `http`, `provider`, `intl`. Dev: `flutter_lints`, `mocktail` (optional).
