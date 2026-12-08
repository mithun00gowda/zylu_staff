# Spec: Zylu Staff Directory (Employee Management)

> Spec-driven development: this file is the source of truth. Code, tests and AI prompts all point back to the requirement IDs below (FR-x, BR-x, NFR-x). If something changes, this file changes first.

## 1. Context

Zylu (zylu.co) makes cloud software for salons, spas and wellness businesses: booking, POS, CRM, and **staff management** (staff access, commission, attendance, performance). The assessment asks for a small slice of that last part: a staff/employee list that highlights long-serving active staff.

## 2. Goal

A Flutter app shows every employee, fetched from a Laravel REST API backed by a database. **Employees who are active AND have more than 5 years of service are highlighted in green.**

## 3. Data model: `employees`

| Field | Type | Rules |
|---|---|---|
| id | bigint PK | auto |
| employee_code | string, unique | e.g. `ZY-0001` |
| name | string | required |
| email | string, unique | required, valid email |
| phone | string | nullable |
| designation | string | e.g. Senior Stylist, Spa Therapist, Receptionist, Manager |
| branch | string | nullable, e.g. "Indiranagar" (Zylu supports multiple stores) |
| joining_date | date | required, not in the future |
| is_active | boolean | default true |
| created_at / updated_at | timestamps | |

## 4. Business rules

- **BR-1 Years of service** = whole years between `joining_date` and today (server date).
- **BR-2 Highlight rule**: `is_highlighted = is_active && joining_date < (today − 5 years)`.
  - "More than 5 years" is strict: an employee who joined **exactly** 5 years ago today is **not** highlighted. One day more is.
  - Inactive employees are never highlighted, however long they served.
- **BR-3 Single source of truth**: the backend computes `years_of_service` and `is_highlighted`. Flutter displays them and does not recompute the rule.

## 5. Functional requirements

### Backend (Laravel)
- **FR-1** `GET /api/employees` returns all employees, sorted by name, with the computed fields.
- **FR-2** Optional query filters: `status=active|inactive`, `highlighted=1`, `search=` (name, code, designation).
- **FR-3** `GET /api/employees/{id}` returns one employee (404 JSON if missing).
- **FR-4** Seeder creates about 20 realistic salon staff covering every case: active >5y, active exactly 5y, active <5y, inactive >5y, inactive <5y.
- **FR-5** *(stretch)* `POST/PUT/DELETE /api/employees` with validation (422 JSON errors).

### Frontend (Flutter)
- **FR-6** The Employee List screen shows all employees: name, designation, code, branch, joining date, years of service, active/inactive status.
- **FR-7** Highlighted employees get a **green card** (light-green background, green left border, a "5+ yrs" badge). A legend explains what green means.
- **FR-8** Summary chips: Total, Active, Inactive, 5+ yrs (highlighted).
- **FR-9** Search box and filter chips (All / Active / Inactive / 5+ yrs).
- **FR-10** Loading, empty, and error states (error state has a Retry button), plus pull-to-refresh.
- **FR-11** Tapping a card opens an employee detail screen.
- **FR-12** *(stretch)* Add/Edit employee form that uses FR-5.

### v2: SaaS console (dashboard, management, charts)
- **FR-13** App shell: dark left sidebar with the Dashboard and Employees pages on wide screens (≥ 900px), and a bottom navigation bar on phones. Top bar has a page title and a primary "Add employee" action.
- **FR-14** `GET /api/dashboard` returns server-computed aggregates (BR-3 still applies, and PHP does the counting so it works on both SQLite and MySQL):
  - `kpis`: total, active, inactive, highlighted, avg_tenure_years (active staff), new_hires_90d
  - `by_branch[]`: branch, total, highlighted
  - `by_designation[]`: designation, total (largest first)
  - `tenure_buckets[]`: `<1`, `1–2`, `3–4`, `5–9`, `10+` (by whole years of service)
  - `hires_by_year[]`: the last 10 calendar years, with zero-filled years included
  - `upcoming_milestones[]`: active staff who will become highlighted within the next 90 days, with `days_until` (the first highlighted day is joining_date + 5 years + 1 day)
  - `recent_hires[]`: the 5 most recent joiners
- **FR-15** Dashboard page:
  - KPI tiles: Total, Active, Long-serving (5+ yrs, green), Avg tenure, New hires in the last 90 days
  - Hires per year: area chart
  - Headcount by branch: stacked horizontal bars (long-serving in green vs other staff) with a legend
  - Tenure distribution: column chart
  - Roles: meter list
  - Lists: upcoming 5-year milestones and recent hires
  - Every chart shows a tooltip on hover/tap.
- **FR-16** `GET /api/employees` also accepts `branch`, `designation`, and `sort` (`name`, `-name`, `joining_date`, `-joining_date`). `GET /api/lookups` returns branch and designation options for filters and forms.
- **FR-17** The Employees page shows a data table on wide screens (Employee, Code, Role, Branch, Joined, Tenure, Status, Actions) and cards on phones. Highlighted rows get the green treatment from FR-7. Filters: status chips, branch, role, and sort.
- **FR-18** Management: add/edit form (dialog), deactivate/reactivate, and delete with confirmation. Server 422 errors show under the matching fields. After any change, the list and dashboard refresh.
- **FR-19** Seed data: the 20 fixed edge-case rows plus 40 deterministic generated staff, so the charts have meaningful shape.

### Colour palette (v2)
| Role | Hex | Use |
|---|---|---|
| Brand / primary | `#5B3CC4` | buttons, active nav, focus |
| Sidebar | `#17142B` | navigation background |
| Page background | `#F5F4FA` | app background |
| Surface | `#FFFFFF` | cards, tables, chart surface |
| Text primary / secondary | `#191919` / `#666666` | all text (text never uses a series colour) |
| **Highlight (reserved)** | bg `#E8F5E9`, bar `#2E7D32`, text `#1B5E20` | active + more than 5 years ONLY |
| Chart series: other staff | `#6A4CE2` | single-series charts and the "other" segment |
| Chart series: long-serving | `#2E7D32` | same meaning as the highlight |
| Status | good `#0AAC23` · warning `#FBB315` · critical `#DC3C3D` | always shown with an icon and label |

## 6. API contract

`GET /api/employees` → `200`
```json
{
  "data": [
    {
      "id": 1,
      "employee_code": "ZY-0001",
      "name": "Ananya Rao",
      "email": "ananya@example.com",
      "phone": "+91 98xxxxxx01",
      "designation": "Senior Stylist",
      "branch": "Indiranagar",
      "joining_date": "2018-03-12",
      "is_active": true,
      "years_of_service": 8,
      "is_highlighted": true
    }
  ],
  "meta": { "total": 20, "active": 16, "inactive": 4, "highlighted": 7 }
}
```

`meta` counts always cover the **whole directory**, whatever filter is applied, so the summary chips stay stable while you filter.

Errors: `404 {"message": "Resource not found."}` · `422 {"message": ..., "errors": {field: [..]}}`

## 7. Non-functional requirements
- **NFR-1** Setup in 5 commands or fewer per app. Default DB is SQLite, so no DB server is needed. MySQL works by changing `.env`.
- **NFR-2** API base URL is configurable (`--dart-define=API_BASE_URL=...`). Defaults: `10.0.2.2` on the Android emulator, `127.0.0.1` on iOS/web/desktop.
- **NFR-3** CORS is enabled for Flutter web.
- **NFR-4** Tests: backend feature tests for BR-2 edge cases and FR-1/FR-2. Flutter unit test for JSON parsing and a widget test for the green highlight.
- **NFR-5** Clean layering: Controller → Resource (backend); Repository → State → UI (frontend).

## 8. Acceptance criteria
1. A fresh clone plus the README steps gives a running API and app with seeded data.
2. The list shows all seeded employees.
3. Exactly the active employees with more than 5 years are green. Exactly-5y and inactive-long-service employees are **not** green.
4. `php artisan test` and `flutter test` pass.
5. If the API is stopped, the app shows the error state with Retry.
