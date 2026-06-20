# Yayegue Platform

Repositorio transversal de **Yayegue**: documentación de arquitectura, Docker Compose (PostgreSQL + pgAdmin), workspace de Cursor y scripts de setup.

Los repos de producto son independientes:

| Repo | Contenido |
|------|-----------|
| **yayegue-api** | Laravel 11 · API REST · Sanctum · PostgreSQL |
| **yayegue-app** | Flutter 3 · BLoC · GoRouter · Dio |
| **yayegue-platform** | Este repo · docs · infra local · reglas globales para IA |

## Estructura (monorepo actual)

Mientras los tres repos conviven en una sola carpeta:

```
yayegue/
├── api/          → futuro yayegue-api (raíz = composer.json)
├── app/          → futuro yayegue-app (raíz = pubspec.yaml)
└── platform/     → futuro yayegue-platform (este directorio)
```

Tras el split en GitHub, clona los tres repos como carpetas hermanas y actualiza las rutas en `yayegue.code-workspace`.

## Inicio rápido

### 1. Abrir workspace en Cursor (recomendado)

Abre `platform/yayegue.code-workspace` en Cursor. El agente de IA tendrá acceso a API, App y Platform a la vez.

### 2. Variables de entorno

```powershell
# API
cd api
copy .env.example .env
php artisan key:generate

# App
cd ..\app
copy .env.development.example .env.development
```

### 3. Base de datos

```powershell
cd platform
docker compose up -d
```

### 4. Migraciones y seed

```powershell
cd api
composer install
php artisan migrate:fresh --seed
php artisan serve
```

API en http://localhost:8000 · Swagger en `/api/documentation`

### 5. Flutter

```powershell
cd app
flutter pub get
flutter run
```

## Documentación

| Documento | Descripción |
|-----------|-------------|
| [docs/architecture.md](docs/architecture.md) | Modelo de datos, multi-tenant, fases del MVP |
| [docs/api-contract.md](docs/api-contract.md) | Contrato API ↔ App · OpenAPI |
| [docs/auth-flow.md](docs/auth-flow.md) | Flujo de registro y verificación de email |
| [COMANDOS.md](COMANDOS.md) | Comandos de desarrollo diario |

## Reglas para agentes de IA

- **Global (full-stack):** `platform/.cursorrules`
- **API:** `api/.cursorrules`
- **App:** `app/.cursorrules`
- **Prompts por fase:** `platform/.cursor/rules/`

## Split en GitHub

Ver [scripts/SPLIT-REPOS.md](scripts/SPLIT-REPOS.md) para separar el monorepo en tres repos con historial Git.

## Credenciales demo

Tras `php artisan db:seed --class=DemoSeeder`:

| Rol | Email | Password |
|-----|-------|----------|
| Specialist | specialist@yayegue.com | Specialist123! |
| Client | client@yayegue.com | Client123! |
