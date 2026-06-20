# Comandos de desarrollo — Yayegue

Stack: **Laravel 11 + PostgreSQL 16 + Flutter 3**

> Ejecuta Docker Compose desde `platform/`. El resto desde `api/` o `app/`.

## Setup inicial (primera vez)

### 1. Variables de entorno

**API (`api/`):**
```powershell
cd api
copy .env.example .env
php artisan key:generate
```

**App (`app/`):**
```powershell
cd app
copy .env.development.example .env.development
# API_BASE_URL=http://localhost:8000
```

### 2. PostgreSQL (Docker)

```powershell
cd platform
docker compose up -d
```

### 3. Backend

```powershell
cd api
composer install
php artisan migrate:fresh --seed
php artisan serve
```

### 4. Frontend

```powershell
cd app
flutter pub get
flutter run
```

## Desarrollo diario

### API
```powershell
cd api
php artisan serve
php artisan test
```

### App
```powershell
cd app
flutter run
flutter analyze
flutter test
```

### Docker
```powershell
cd platform
docker compose up -d
docker compose down
docker compose down -v
```

## Cursor / agentes IA

Abre `platform/yayegue.code-workspace` para contexto full-stack.
