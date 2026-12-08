# Zylu Staff: Backend (Laravel 13 API)

The REST API for the Zylu Staff employee-management app.

```bash
composer install && cp .env.example .env && php artisan key:generate
php artisan migrate --seed && php artisan serve     # http://127.0.0.1:8000/api/employees
php artisan test
```

Full run instructions: [../README.md](../README.md) · API and design: [../docs/DOCUMENTATION.md](../docs/DOCUMENTATION.md#6-backend-laravel)
