# Zylu Staff: Employee Management (Laravel + Flutter)

A staff directory and HR console for a multi-branch salon chain, built for the Zylu *AI-Native Full-Stack Engineer* exercise.

> **Core requirement:** list all employees, and highlight in **green** every employee who is **active** and has **more than 5 years** of service.

| | |
|---|---|
| **Backend** | Laravel 13 REST API · SQLite by default (MySQL supported) |
| **Frontend** | Flutter 3 app for iOS, Android, Web and macOS · Material 3 |
| **Spec** | [docs/SPEC.md](docs/SPEC.md): requirements, business rules, API contract |
| **Docs** | [docs/DOCUMENTATION.md](docs/DOCUMENTATION.md): architecture, backend, app, testing, AI workflow |
| **Plan** | [docs/PLAN.md](docs/PLAN.md) |

![Dashboard (web)](docs/screenshots/web-dashboard.png)

---

## Features

- **Green highlight:** active staff with **more than 5 years** of service get a green card or row, a green left bar and a "5+ yrs" badge. The rule is computed only on the server, and exactly 5 years does **not** count.
- **Dashboard:**
  - KPI tiles
  - hiring trend chart
  - headcount by branch (long-serving staff in green)
  - tenure distribution
  - staff by role
  - **upcoming 5-year milestones**
  - recent hires
- **Employee directory:**
  - search
  - status chips with counts
  - branch and role filters
  - 4 sort orders
  - data table on wide screens, cards on phones
- **Management:** add and edit (with validation and server errors shown under each field), deactivate or reactivate, delete with confirmation.
- **Responsive and accessible:** sidebar on wide screens, bottom navigation on phones. Tested at 7 screen sizes and up to XXXL text size with zero layout overflows.

## Screenshots

### Web / desktop
| Dashboard | Employees (green = active and more than 5 years) |
|---|---|
| ![](docs/screenshots/web-dashboard.png) | ![](docs/screenshots/web-employees.png) |

### iPhone (iOS simulator)
| Dashboard | Charts | Employees | "5+ yrs" filter |
|---|---|---|---|
| ![](docs/screenshots/ios-dashboard.png) | ![](docs/screenshots/ios-dashboard-charts.png) | ![](docs/screenshots/ios-employees.png) | ![](docs/screenshots/ios-filter-long-serving.png) |

| Profile | Add: validation | Add: filled | Filter menu |
|---|---|---|---|
| ![](docs/screenshots/ios-profile.png) | ![](docs/screenshots/ios-form-validation.png) | ![](docs/screenshots/ios-form-filled.png) | ![](docs/screenshots/ios-filter-menu.png) |

| Confirm deactivate | Empty search | iPhone SE, XXXL text |
|---|---|---|
| ![](docs/screenshots/ios-confirm-deactivate.png) | ![](docs/screenshots/ios-empty-state.png) | ![](docs/screenshots/ios-se-xxxl-text.png) |

### iPad
| Dashboard | Employees |
|---|---|
| ![](docs/screenshots/ipad-dashboard.png) | ![](docs/screenshots/ipad-employees.png) |

---

## Prerequisites

| Tool | Version | Check |
|---|---|---|
| PHP | 8.3 or newer, with `pdo_sqlite` | `php -v` |
| Composer | 2.x | `composer -V` |
| Flutter | 3.x (built with 3.47) | `flutter --version` |
| Xcode / Android Studio | only for the iOS / Android simulators | `flutter doctor` |

macOS: `brew install php composer`. Flutter: <https://docs.flutter.dev/get-started/install>.

## Run it

### 1. Backend (Laravel API)

```bash
cd backend
composer install
cp .env.example .env
php artisan key:generate
php artisan migrate --seed      # creates database/database.sqlite and 60 sample staff
php artisan serve               # → http://127.0.0.1:8000
```

Check that it's working: <http://127.0.0.1:8000/api/employees> and <http://127.0.0.1:8000/api/dashboard>.

To reset the data at any time: `php artisan migrate:fresh --seed`.

<details>
<summary>Use MySQL instead of SQLite</summary>

Edit `backend/.env`:
```
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=zylu_staff
DB_USERNAME=root
DB_PASSWORD=secret
```
Then create the database and run `php artisan migrate --seed`.
</details>

### 2. Frontend (Flutter app)

Keep the API running, then in a second terminal:

```bash
cd frontend
flutter pub get
flutter run -d chrome           # or: -d macos · an iOS simulator · an Android emulator
```

| Target | API address used | Extra step |
|---|---|---|
| Web, macOS, iOS simulator | `http://127.0.0.1:8000/api` | none |
| Android emulator | `http://10.0.2.2:8000/api` (automatic) | none |
| **Physical phone** | your Mac's LAN IP | `php artisan serve --host=0.0.0.0` and `flutter run --dart-define=API_BASE_URL=http://<your-LAN-IP>:8000/api` |

On iOS, list simulators with `flutter devices`, or open one with `open -a Simulator`, then `flutter run -d <device-id>`.

## Run the tests

```bash
# Backend: business-rule edge cases, filters, sorting, validation, dashboard (14 tests)
cd backend && php artisan test

# Frontend: unit + widget + layout matrix (7 screen sizes × 3 text sizes) (35 tests)
cd frontend && flutter analyze && flutter test
```

**On-device walkthrough** (real app + real API; visits every screen, adds and deletes an employee, fails on any layout overflow, saves a screenshot of each step):

```bash
# API must be running (step 1). Then pick a simulator id from `flutter devices`:
cd frontend
SHOTS_DIR=build/ios_shots/iphone flutter drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/layout_walkthrough_test.dart \
  -d <simulator-id> --dart-define=DEVICE=iphone
```

Results on iOS 18.4: iPhone 16 Pro, iPhone SE, iPhone SE with XXXL text and iPad Air passed with **0 layout errors** across 29 steps each.

## API quick reference

| Method | Endpoint | Purpose |
|---|---|---|
| GET | `/api/employees` | List. Optional `status=active\|inactive`, `highlighted=1`, `search=`, `branch=`, `designation=`, `sort=name\|-name\|joining_date\|-joining_date` |
| GET | `/api/employees/{id}` | One employee |
| POST | `/api/employees` | Create (422 with errors for each field) |
| PUT | `/api/employees/{id}` | Update (partial) |
| DELETE | `/api/employees/{id}` | Delete (204) |
| GET | `/api/dashboard` | KPIs, chart data, milestones, recent hires |
| GET | `/api/lookups` | Branch and role options |

Each employee includes `years_of_service` and `is_highlighted`, both computed by the server. Full details are in [DOCUMENTATION.md §6](docs/DOCUMENTATION.md#6-backend-laravel).

## Project structure

```
backend/    Laravel API: app/Models/Employee.php holds the 5-year rule
frontend/   Flutter app: lib/core, lib/features/{shell,dashboard,employees}
docs/       SPEC.md · PLAN.md · DOCUMENTATION.md · screenshots/
```

## How AI was used

The project was built with **Claude Code**, following a spec written first:
1. The agent researched zylu.co.
2. It wrote [SPEC.md](docs/SPEC.md) (rules, edge cases, API contract) before any code, and extended the spec before each new feature.
3. It built in phases, verifying each one with tests, `curl`, screenshots, a layout matrix and iOS simulator runs.

Ten bugs were found this way and fixed, each with a test that would catch it again; they're listed in [DOCUMENTATION.md §10](docs/DOCUMENTATION.md#10-bugs-found-and-fixed-during-development). Design decisions are explained in code comments that cite requirement IDs.

## Troubleshooting

| Problem | Fix |
|---|---|
| App shows "Could not reach the server" | Start the API (`php artisan serve`). On a phone, use `--host=0.0.0.0` and pass `API_BASE_URL` |
| `Address already in use` on port 8000 | `php artisan serve --port=8001`, then run the app with `--dart-define=API_BASE_URL=http://127.0.0.1:8001/api` |
| Android: requests blocked | Already handled: the `INTERNET` permission and cleartext HTTP are enabled in `AndroidManifest.xml` |
| macOS app can't connect | Already handled: the `com.apple.security.network.client` entitlement is set |
| Empty list | Run `php artisan migrate:fresh --seed` |
