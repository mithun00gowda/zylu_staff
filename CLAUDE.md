# CLAUDE.md: instructions for AI coding agents

## Source of truth
- `docs/SPEC.md` defines the requirements. **Change the spec first**, then the code.
- Cite requirement IDs (FR-x, BR-x, NFR-x) in code comments for non-obvious decisions.
- `docs/DOCUMENTATION.md` explains the architecture. Keep it in sync when behaviour changes.

## Core rule (BR-2): never duplicate it on the client
`is_highlighted = is_active AND joining_date < today − 5 years` (strict: exactly 5 years is NOT highlighted).
It lives only in `backend/app/Models/Employee.php`, as an accessor and a matching `highlighted()` query scope.
The Flutter app displays the `is_highlighted` flag from the API.

## Layout
- `backend/`: Laravel 13 API (SQLite default). Controllers in `app/Http/Controllers/Api/`.
- `frontend/`: Flutter app. `lib/core` (API client, theme, shared widgets), `lib/features/<feature>/{data,state,ui}`.

## Commands (run before calling work done)
```bash
cd backend  && php artisan test
cd frontend && flutter analyze && flutter test
```
UI changes: also run the layout matrix (`flutter test test/layout_matrix_test.dart`). It must report zero overflows.
Device check: see README → "On-device walkthrough".

## Conventions
- Green (`AppColors.highlight*`) is reserved for the highlight rule. Don't use it for anything else.
- Text that can grow must wrap or be truncated with an ellipsis. Never put `LayoutBuilder` inside `IntrinsicHeight` rows.
- Backend responses go through `EmployeeResource`. Validation lives in Form Requests. 422 keeps Laravel's `errors` shape (the form relies on it).
