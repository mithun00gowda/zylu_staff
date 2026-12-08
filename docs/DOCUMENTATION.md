# Zylu Staff: Technical Documentation

This document covers the whole system: the business rule, the Laravel backend, the Flutter app, the design system, testing, and how the project was built with an AI coding agent.

- **Requirements:** [SPEC.md](SPEC.md) is the source of truth. Requirement IDs (FR-x, BR-x, NFR-x) are cited in code comments.
- **Build plan:** [PLAN.md](PLAN.md).
- **Running it:** [README.md](../README.md).

---

## Contents
1. [Overview](#1-overview)
2. [Architecture](#2-architecture)
3. [Tech stack](#3-tech-stack)
4. [Repository layout](#4-repository-layout)
5. [Business rules](#5-business-rules)
6. [Backend (Laravel)](#6-backend-laravel)
7. [Frontend (Flutter)](#7-frontend-flutter)
8. [Design system](#8-design-system)
9. [Testing](#9-testing)
10. [Bugs found and fixed during development](#10-bugs-found-and-fixed-during-development)
11. [AI-assisted, spec-driven workflow](#11-ai-assisted-spec-driven-workflow)
12. [Known limitations and next steps](#12-known-limitations-and-next-steps)

---

## 1. Overview

[Zylu](https://zylu.co) builds cloud software for salons, spas and wellness businesses: booking, POS, CRM and staff management. This project is a small, complete slice of the staff-management side. It is a staff directory and HR console for a multi-branch salon chain.

**The core requirement:** show all employees, and highlight in green every employee who is **active** and has **more than 5 years** of service.

The project then grew into a small SaaS console:
- a **dashboard** with KPIs and charts
- an **employee directory** with search, filters and sorting
- **add / edit / deactivate / delete** for employees
- an "upcoming 5-year milestones" list that shows who becomes long-serving soon

## 2. Architecture

```
┌────────────────────────────────────┐        HTTP / JSON         ┌─────────────────────────────────────┐      ┌────────────┐
│ Flutter app (iOS/Android/Web/macOS)│  ───────────────────────▶  │ Laravel 13 REST API                 │ ───▶ │ SQLite     │
│                                    │   /api/employees           │                                     │      │ (MySQL via │
│  UI widgets                        │   /api/dashboard           │  routes/api.php                     │ ◀─── │  .env)     │
│    ▲  watch                        │   /api/lookups             │    → Controller (validate, query)   │      └────────────┘
│  ChangeNotifier controllers        │  ◀───────────────────────  │    → Eloquent model (BR-1, BR-2)    │
│    ▲  call                         │                            │    → JsonResource (response shape)  │
│  Repositories → ApiClient (http)   │                            │                                     │
└────────────────────────────────────┘                            └─────────────────────────────────────┘
```

**The key design decision is that the 5-year highlight rule lives only in the backend** (BR-3).
- The `Employee` model computes `is_highlighted` (a PHP accessor) and offers a matching query scope (SQL) for filtering and counting.
- The Flutter app only *displays* the `is_highlighted` flag it receives.

As a result, the list, the filters, the dashboard counts and the app can never disagree about who is green.

## 3. Tech stack

| Layer | Choice | Notes |
|---|---|---|
| Backend | PHP 8.3+ (built on 8.6), Laravel 13 | REST API, Eloquent ORM, Form Requests, API Resources |
| Database | SQLite (default) | MySQL works by changing `.env`; no SQL specific to either database is used |
| Frontend | Flutter 3.47 / Dart 3.13, Material 3 | One codebase for iOS, Android, Web and macOS |
| State | `provider` + `ChangeNotifier` | Small and explicit; easy to reason about |
| HTTP | `http` | Client injected into `ApiClient`, so tests swap in `MockClient` |
| Charts | `fl_chart` (line, column) + custom widgets (stacked bars, meters) | |
| Dates | `intl` | |
| Tests | PHPUnit (Laravel feature tests), `flutter_test`, `integration_test` | |

## 4. Repository layout

```
assesment/
├── README.md                      # how to run everything + screenshots
├── CLAUDE.md                      # instructions for AI coding agents working in this repo
├── docs/
│   ├── SPEC.md                    # requirements (source of truth)
│   ├── PLAN.md                    # architecture + build phases
│   ├── DOCUMENTATION.md           # this file
│   └── screenshots/
├── backend/                       # Laravel API
│   ├── app/Models/Employee.php                      # BR-1/BR-2 accessors + query scopes
│   ├── app/Http/Controllers/Api/EmployeeController.php   # list/filter/sort + CRUD
│   ├── app/Http/Controllers/Api/DashboardController.php  # aggregates for the dashboard
│   ├── app/Http/Controllers/Api/LookupController.php     # branch/role options
│   ├── app/Http/Resources/EmployeeResource.php      # JSON shape of an employee
│   ├── app/Http/Requests/{Store,Update}EmployeeRequest.php  # validation
│   ├── bootstrap/app.php                            # clean JSON 404s
│   ├── database/migrations/…_create_employees_table.php
│   ├── database/factories/EmployeeFactory.php
│   ├── database/seeders/EmployeeSeeder.php          # 20 edge-case rows + 40 generated
│   ├── routes/api.php
│   └── tests/Feature/{EmployeeApiTest,DashboardApiTest}.php
└── frontend/                      # Flutter app (package: zylu_staff)
    ├── lib/
    │   ├── main.dart                                # wiring: ApiClient → repositories → controllers
    │   ├── core/ api_client.dart · config.dart · theme.dart · widgets.dart
    │   └── features/
    │       ├── shell/app_shell.dart                 # sidebar / bottom navigation
    │       ├── dashboard/ data · state · ui (dashboard_screen, kpi_tile, charts)
    │       └── employees/ data · state · ui (employees_screen, employee_table, employee_card,
    │                                            employee_detail_screen, employee_form_dialog,
    │                                            employee_actions, summary_bar)
    ├── test/                      # unit, widget and layout-matrix tests
    ├── integration_test/          # on-device walkthrough (real app + real API)
    └── test_driver/               # host side of the walkthrough (saves screenshots)
```

## 5. Business rules

| ID | Rule |
|---|---|
| **BR-1** | `years_of_service` = whole years between `joining_date` and today (server date). |
| **BR-2** | `is_highlighted = is_active AND joining_date < (today − 5 years)`. "More than 5 years" is **strict**. |
| **BR-3** | Only the backend computes BR-1 and BR-2; clients display the result. |

**Edge cases** (all covered by tests, with "today" frozen at 2026-06-15):

| Joined | Active | Years | Highlighted | Why |
|---|---|---|---|---|
| 2021-06-15 | yes | 5 | **no** | exactly 5 years is not *more than* 5 |
| 2021-06-14 | yes | 5 | **yes** | 5 years + 1 day |
| 2021-06-16 | yes | 4 | no | one day short |
| 2016-01-01 | yes | 10 | **yes** | |
| 2016-01-01 | **no** | 10 | **no** | inactive staff are never highlighted |
| 2026-06-15 | yes | 0 | no | joined today |

Because of the strict rule, `years_of_service` can show **5** for someone who is not yet green. The first day an employee is highlighted is `joining_date + 5 years + 1 day`. The dashboard's "Upcoming 5-year milestones" list uses exactly that date (`Employee::highlightStartsOn()`).

---

## 6. Backend (Laravel)

### 6.1 Data model: `employees`

| Column | Type | Rules |
|---|---|---|
| `id` | bigint PK | auto-increment |
| `employee_code` | string, **unique** | e.g. `ZY-0001` |
| `name` | string | required |
| `email` | string, **unique** | required, valid email |
| `phone` | string, nullable | |
| `designation` | string | role, e.g. "Senior Stylist" |
| `branch` | string, nullable | e.g. "Indiranagar" |
| `joining_date` | date, indexed | required, not in the future |
| `is_active` | boolean, indexed | default `true` |
| `created_at`, `updated_at` | timestamps | |

### 6.2 The `Employee` model ([app/Models/Employee.php](../backend/app/Models/Employee.php))

| Member | Kind | Purpose |
|---|---|---|
| `HIGHLIGHT_YEARS = 5` | constant | the threshold, in one place |
| `highlightCutoff()` | static | `today − 5 years`; joining *before* this date means highlighted |
| `years_of_service` | accessor | BR-1 |
| `is_highlighted` | accessor | BR-2 in PHP (used when building responses) |
| `highlighted()` | query scope | BR-2 in SQL (used by `?highlighted=1` and the counts) |
| `highlightStartsOn()` | method | first highlighted day (milestones) |
| `search($term)` | query scope | LIKE on name, code, designation |
| `sorted($sort)` | query scope | whitelisted sort, with name as the tie-breaker |
| `$attributes['is_active'] = true` | default | mirrors the DB default so a newly created model reports `true` |

A test asserts that the accessor and the scope **agree** for every edge case, so the PHP and SQL versions of the rule cannot drift apart.

### 6.3 API reference

Base URL: `http://127.0.0.1:8000/api`. All responses are JSON.

#### `GET /employees`: list (FR-1, FR-2, FR-16)

| Query param | Values | Effect |
|---|---|---|
| `status` | `active` \| `inactive` | filter by status |
| `highlighted` | `1` | only highlighted employees (BR-2 scope) |
| `search` | text (≤ 100) | name, code or role contains the text |
| `branch` | exact branch name | filter |
| `designation` | exact role name | filter |
| `sort` | `name` (default), `-name`, `joining_date` (longest serving first), `-joining_date` (newest first) | order |

Invalid values return `422`.

```json
{
  "data": [
    {
      "id": 1, "employee_code": "ZY-0001", "name": "Ananya Rao",
      "email": "ananya.rao@example.com", "phone": "+91 9845010000",
      "designation": "Senior Stylist", "branch": "Indiranagar",
      "joining_date": "2018-09-08", "is_active": true,
      "years_of_service": 8, "is_highlighted": true
    }
  ],
  "meta": { "total": 60, "active": 48, "inactive": 12, "highlighted": 15 }
}
```

`meta` always counts the **whole directory**, not the filtered result, so the app's summary chips stay stable while you filter.

#### `GET /employees/{id}`: one employee (FR-3)
Returns `{ "data": { …employee… } }`, or `404 {"message": "Resource not found."}`.

#### `POST /employees`: create (FR-5)

| Field | Rules |
|---|---|
| `employee_code` | required, ≤ 20, unique |
| `name` | required, ≤ 255 |
| `email` | required, email, unique |
| `phone` | nullable, ≤ 30 |
| `designation` | required, ≤ 100 |
| `branch` | nullable, ≤ 100 |
| `joining_date` | required, date, `before_or_equal:today` |
| `is_active` | optional boolean (default `true`) |

Returns `201` with the created employee. Validation failures return:
`422 {"message": "...", "errors": {"email": ["The email has already been taken."]}}`

#### `PUT /employees/{id}`: update (partial)
Same rules, but every field is optional. The unique checks ignore the employee's own row. Deactivation is just `{"is_active": false}`.

#### `DELETE /employees/{id}`
Returns `204 No Content`.

#### `GET /dashboard`: aggregates (FR-14)

```json
{ "data": {
  "kpis": { "total": 60, "active": 48, "inactive": 12, "highlighted": 15,
            "avg_tenure_years": 4.0, "new_hires_90d": 6 },
  "by_branch":      [ { "branch": "Indiranagar", "total": 15, "highlighted": 5 } ],
  "by_designation": [ { "designation": "Makeup Artist", "total": 10 } ],
  "tenure_buckets": [ { "label": "<1", "count": 10 }, { "label": "1–2", "count": 15 } ],
  "hires_by_year":  [ { "year": 2017, "count": 3 } ],
  "upcoming_milestones": [ { "employee": { … }, "milestone_date": "2026-12-09", "days_until": 1 } ],
  "recent_hires":   [ { …employee… } ]
} }
```

- `avg_tenure_years` covers active staff only.
- `hires_by_year` always has 10 entries; years with no hires are included with a count of 0.
- `by_branch` and `by_designation` are sorted by count, then by name, so the order is stable.
- `upcoming_milestones` lists active, not-yet-highlighted staff whose first highlighted day falls within the next 90 days.

The aggregation runs **in PHP over the collection**, on purpose:
1. It reuses the model's BR-1/BR-2 accessors, so there is one rule, not a second SQL copy.
2. It avoids date SQL that differs between SQLite and MySQL.

For a salon chain's staff list (tens to hundreds of rows) this is cheap. For thousands of rows it would move to SQL aggregates (see §12).

#### `GET /lookups`: form and filter options (FR-16)
`{"data": {"branches": [...], "designations": [...]}}`: default options merged with the distinct values already in the database.

### 6.4 Request lifecycle (example: `GET /api/employees?highlighted=1`)
1. `routes/api.php` → `EmployeeController@index`.
2. `$request->validate()` checks `status`, `highlighted`, `search`, `branch`, `designation` and `sort`.
3. The query builder applies the `highlighted()` scope, `search()` and `sorted()`.
4. `EmployeeResource::collection()` shapes each row and calls the accessors for `years_of_service` and `is_highlighted`.
5. `->additional(['meta' => ...])` adds the directory-wide counts.

### 6.5 Error handling
- `bootstrap/app.php` renders every `api/*` error as JSON.
- Unknown records or routes return a clean `{"message":"Resource not found."}`, with no stack trace even when `APP_DEBUG=true`.
- Laravel's default 422 shape is kept, because the Flutter form maps `errors.<field>` onto the matching input.

### 6.6 Seed data ([EmployeeSeeder.php](../backend/database/seeders/EmployeeSeeder.php))
- **20 hand-written salon staff**, with dates computed **relative to today**, so every BR-2 edge case exists whenever you seed. For example, Arjun Reddy always joined *exactly* 5 years ago, and Divya Menon 5 years and 1 day ago.
- **40 generated staff** from a Faker seeded with a fixed value (`en_IN` locale), so every run produces the same people. Roles are weighted, and hiring grows over the years, so the charts have a realistic shape.
- `updateOrCreate` keyed on `employee_code` makes re-seeding safe to repeat.

### 6.7 Configuration
- **Database:** `.env` → `DB_CONNECTION=sqlite` (default; the file is `database/database.sqlite`). For MySQL set `DB_CONNECTION=mysql` plus `DB_HOST`, `DB_DATABASE`, `DB_USERNAME` and `DB_PASSWORD`, then run `php artisan migrate --seed`.
- **CORS:** Laravel's default `config/cors.php` allows `api/*` from any origin, which Flutter Web needs.
- **No authentication:** this is out of scope for the exercise (see §12).

---

## 7. Frontend (Flutter)

### 7.1 Layers

```
UI (widgets)  ──watch──▶  Controllers (ChangeNotifier)  ──call──▶  Repositories  ──▶  ApiClient (http)
```

| Layer | Files | Responsibility |
|---|---|---|
| `core/` | `api_client.dart` | GET/POST/PUT/DELETE with a 10 s timeout. Maps failures to `ApiException` and 422 responses to `ValidationException(errors)` |
| | `config.dart` | API base URL: `--dart-define=API_BASE_URL=…` override; Android emulator uses `10.0.2.2`; everything else uses `127.0.0.1` |
| | `theme.dart` | the palette (`AppColors`) and the Material 3 theme |
| | `widgets.dart` | `SectionCard`, `MessageView` (empty and error states), `EmployeeAvatar` |
| `*/data/` | `employee.dart`, `dashboard.dart` | immutable models + `fromJson`; `EmployeeInput.toJson` for the form |
| | `*_repository.dart` | maps app concepts (filters, sort) to API calls |
| `*/state/` | `employee_list_controller.dart`, `dashboard_controller.dart` | loading/ready/error state, filters, mutations |
| `*/ui/` | screens and widgets | rendering only |

### 7.2 State management details
- **Stale responses are dropped.** Each `load()` increments a request id, and a response for an older id is ignored. This means fast typing or filter changes can never show out-of-date results.
- **Search waits for a pause in typing:** 300 ms before the request is sent.
- **No full-screen spinner on refresh.** The full-screen loader appears only on first load; refreshing and filtering keep the current list visible.
- **Changes refresh everything.** After create/update/delete the controller reloads the list and the lookups, and calls `onDataChanged`. `main.dart` wires that to `DashboardController.load()`, so the dashboard updates too.
- **Errors reach the user.** Mutations rethrow `ApiException`, so the form or action can show it: errors under fields for 422, a snackbar otherwise.

### 7.3 Screens and navigation

| Screen | Requirement | Contents |
|---|---|---|
| **App shell** | FR-13 | ≥ 900 px wide: dark sidebar + top bar (Refresh, **Add employee**). Narrower: app bar, bottom `NavigationBar`, floating add button. Web deep link `/?tab=employees` |
| **Dashboard** | FR-15 | KPI tiles (Total, Active + meter, Long-serving (green), Avg tenure, New hires) · Hiring trend (area) · Headcount by branch (stacked bars) · Tenure distribution (columns) · Staff by role (meters) · Upcoming 5-year milestones · Recent hires |
| **Employees** | FR-6–10, 16, 17 | Search · branch / role / sort menus · status chips with counts (also the filters) · legend · "Showing X of Y" · **table** (≥ 1000 px) or **cards** |
| **Employee profile** | FR-11, 18 | Green header if highlighted · all fields · Edit · Deactivate/Reactivate · Delete |
| **Add / Edit dialog** | FR-18 | Validation in the app + server 422 errors under each field · role/branch dropdowns · date picker (no future dates) · Active switch · OverflowBar footer |

### 7.4 Responsive behaviour

| Width | Navigation | Employees | Dashboard |
|---|---|---|---|
| < 700 | bottom bar | 1 card column; filters scroll away with the list | KPI tiles 2 per row; cards stacked |
| 700–899 | bottom bar | 2 card columns | 3 per row; charts in pairs |
| 900–999 | sidebar | 2 card columns | 3 per row |
| ≥ 1000 / 1100 | sidebar | **data table** | 5 per row; 3-column chart rows |

**Layout robustness** (verified by tests, see §9):
- Every text that can grow either wraps or is truncated with an ellipsis.
- Equal-height rows use `IntrinsicHeight`, and the widgets inside them avoid `LayoutBuilder`.
- On phones the whole Employees page is a single `CustomScrollView`, so the filters can never squeeze the list in landscape or at large accessibility text sizes.

### 7.5 Charts
These follow the conventions from Claude Code's data-visualisation skill:
- one hue per series; green is used only to mean "long-serving"
- 2 px lines
- thin bars with 4 px rounded ends
- solid hairline gridlines
- a 2 px gap between stacked segments
- a legend whenever there are two series
- the latest point is marked; every other value appears on hover or tap
- labels use the text colours, never the series colour

The two chart colours were checked with the skill's palette validator for colour-blind separation and contrast, and passed.

---

## 8. Design system

| Role | Colour | Use |
|---|---|---|
| Brand / primary | `#5B3CC4` | buttons, selected navigation, focus |
| Brand soft | `#EDE8FB` | avatar and icon backgrounds, selected filters |
| Sidebar | `#17142B` | navigation background |
| Page / surface | `#F5F4FA` / `#FFFFFF` | background / cards |
| Border | `#E6E4EE` | card and input outlines |
| Text | `#191919` / `#666666` | primary / secondary |
| **Highlight (reserved)** | `#E8F5E9` background · `#2E7D32` bar and badge · `#1B5E20` text | **only** active staff with more than 5 years |
| Chart: other staff | `#6A4CE2` | |
| Chart: long-serving | `#2E7D32` | same meaning as the highlight |

**How a highlighted employee is shown:**
- green card or row background
- 4–6 px green left bar
- green avatar
- a "5+ yrs" badge with an award icon

The badge means the highlight never relies on colour alone, which helps colour-blind users. A legend under the filters explains what green means.

---

## 9. Testing

| Suite | Command | Count | What it proves |
|---|---|---|---|
| Backend feature tests | `cd backend && php artisan test` | 14 tests / 102 assertions | BR-1/BR-2 edge cases (accessor and SQL scope agree), list + meta, every filter and sort, 404/422 shapes, create/update/delete, dashboard aggregates (zero-filled years, milestones, tie order), lookups |
| Flutter unit | `flutter test test/employee_model_test.dart` | 5 | JSON parsing, query building, error mapping |
| Flutter widget | `flutter test test/app_test.dart` | 9 | Only the highlighted row is green · filters call the API · error + Retry · add flow (app and server validation, errors clear when fixed) · deactivate removes the highlight · delete · phone and tablet layouts |
| **Layout matrix** | `flutter test test/layout_matrix_test.dart` | 21 | Every screen at **7 sizes** (iPhone SE, 16 Pro, Pro Max, phone landscape, iPad portrait and landscape, desktop) × **3 text sizes** (1.0, 1.3, 1.6): **zero overflow errors**. Uses an in-memory fake API |
| **On-device walkthrough** | see README | 29 steps per device | Real app + real API on iOS simulators. Visits every screen, menu, dialog and state, adds and deletes an employee, records any layout error, and takes a screenshot of each step |

**Simulator results** (iOS 18.4):

| Device | Steps | Layout errors |
|---|---|---|
| iPhone 16 Pro | 29 | 0 |
| iPhone SE (3rd gen) | 29 | 0 |
| iPhone SE, XXXL accessibility text | 29 | 0 |
| iPad Air 11" | 29 | 0 |

## 10. Bugs found and fixed during development

Each bug was caught by a test or by reviewing screenshots, and each fix has a test that would catch it again.

| # | Bug | Found by | Fix |
|---|---|---|---|
| 1 | A newly created employee returned `is_active: null` (the DB default isn't loaded back onto the model) | backend test | model `$attributes` default |
| 2 | 404 responses leaked a stack trace | manual API check | JSON 404 renderer |
| 3 | Branches with equal headcount came back in random order | backend test | sort by count, then name |
| 4 | Dashboard crashed at tablet width (`IntrinsicHeight` + `LayoutBuilder`) | widget test | branch bars use `FractionallySizedBox` |
| 5 | A long email crashed the profile (`ListTile.trailing` can't shrink) | layout matrix | custom row; label above value |
| 6 | Cards used a fixed 100 px height, so larger text overflowed | layout matrix | cards take their natural height |
| 7 | Phone landscape: the filters squeezed the list to negative height | layout matrix | one scroll view on phones |
| 8 | Form buttons, filter chips, milestone rows, sidebar, badge and legend overflowed at large text sizes | layout matrix | `OverflowBar`, `Flexible` + ellipsis, `FittedBox` |
| 9 | Validation errors stayed visible after the field was fixed | simulator screenshots | live re-validation after the first submit; server errors clear on edit |
| 10 | Emails broke mid-word; the "5+ yrs" chip was cut off on phones; KPI tiles had uneven heights | simulator screenshots | stacked rows; chips wrap; equal-height rows |

## 11. AI-assisted, spec-driven workflow

The project was built with **Claude Code** (Anthropic's agentic coding CLI), driven by a written spec.

1. **Research.** The agent read zylu.co to understand the product (salon and spa SaaS with staff management) and framed the exercise as a salon staff directory.
2. **Spec first.** [SPEC.md](SPEC.md) was written *before* any code: business rules with edge cases, an API contract, numbered functional and non-functional requirements, and acceptance criteria. New features (the v2 dashboard, the palette) were added to the spec *first*, then built.
3. **Plan.** [PLAN.md](PLAN.md) set the architecture, the folder layout and the build phases.
4. **Build in phases, verifying each one:** backend → backend tests → API checked by hand with `curl` → Flutter data layer → UI → widget tests → screenshots reviewed → layout matrix → iOS simulator walkthroughs.
5. **Skills and tools used:**
   - the data-visualisation skill (chart form, mark specs, palette validation script)
   - headless Chrome screenshots for visual review
   - `flutter drive` + `xcrun simctl` for device testing
   - the toolchain checks themselves: `php artisan test`, `flutter analyze`, `flutter test`
6. **Human-checkable decisions.** Every non-obvious choice is explained in a code comment that cites its requirement ID. Examples: the strict "> 5 years" rule, computing the rule only on the server, PHP-side aggregation, meta that ignores filters, request-id dropping of stale responses.

**Understanding the code:** the parts most worth explaining in an interview are
- §5 (why exactly 5 years is not green)
- §6.2 (one rule, kept in PHP and SQL, with a test that they agree)
- §7.2 (why stale responses are dropped)
- §10 (what broke, and how it was found)

## 12. Known limitations and next steps
- **No authentication or roles.** Next would be Laravel Sanctum, with owner / manager / staff access levels (as in Zylu's product).
- **No pagination.** Fine for one salon chain; add cursor pagination plus SQL aggregates for the dashboard at larger scale.
- **No dark mode.** The palette is defined in one place (`AppColors`), so a dark theme is mostly a second set of values.
- **Server time zone defines "today".** The rule uses the server date. A multi-time-zone business would store a time zone per branch.
- **Soft delete.** Deletion is permanent; production would prefer soft deletes plus an audit log.
