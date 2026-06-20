# Flujo de autenticación: Cliente / Negocio y correo fake

> Stack actual: **Laravel 11 + Sanctum**. Algunas rutas de este doc pueden referir nombres del stack anterior (NestJS/Prisma); el contrato vigente está en `api-contract.md` y OpenAPI en el repo API.

## Requisitos

- PostgreSQL levantado (`cd platform && docker compose up -d`).
- Migraciones aplicadas (`cd api && php artisan migrate`).
- Variables en `api/.env` (ver `api/.env.example`).

## Arranque

**API**

```bash
cd api
composer install
php artisan migrate
php artisan serve
```

**Flutter**

```bash
cd app
flutter pub get
flutter run -d chrome
# o dispositivo / emulador; ajusta API_BASE_URL en .env.development
```

## Endpoints relevantes

| Método | Ruta | Descripción |
|--------|------|-------------|
| POST | `/api/auth/register/client` | Registro cliente |
| POST | `/api/auth/register/business` | Registro negocio + `Business` + usuario `ADMIN` |
| POST | `/api/auth/verify-email` | Verificación con token `id.secret` |
| POST | `/api/auth/login` | Login (requiere correo verificado) |
| POST | `/api/auth/forgot-password` | Respuesta genérica; envía correo vía `EmailProvider` |
| POST | `/api/auth/reset-password` | Consume token de recuperación |
| GET | `/api/dev/email-outbox` | Solo dev: listar outbox fake |

La API usa prefijo global `api`.

## Probar verificación y recuperación con correo fake

1. En `api/.env`: `EMAIL_PROVIDER=fake`, `ENABLE_DEV_EMAIL_OUTBOX_API=true`.
2. Registra un cliente o negocio desde la app (flujo onboarding).
3. Opción A: en la pantalla “Revisa tu correo”, pulsa **Bandeja fake (solo desarrollo)** (requiere `ENABLE_DEV_EMAIL_TOOLS=true` en Flutter).
4. Opción B: `GET /api/dev/email-outbox?to=usuario@ejemplo.com` (header `X-Dev-Secret` si configuraste `DEV_OUTBOX_SECRET`).
5. En el JSON, `variables.verificationUrl` o `variables.resetUrl` incluyen el query `token=...`. Cópialo y úsalo en **Verificar cuenta** o **Restablecer contraseña**.

En Flutter (solo debug), define en `.env.development`:

```env
ENABLE_DEV_EMAIL_TOOLS=true
DEV_OUTBOX_SECRET=
```

(`DEV_OUTBOX_SECRET` solo si la API lo exige.)

## Cambiar de fake a proveedor real

1. Implementa el envío real en una clase que cumpla `EmailProvider` (`src/email/interfaces/email-provider.interface.ts`).
2. Registra el provider en `EmailModule` según `EMAIL_PROVIDER` (`resend` o `ses`).
3. Añade credenciales en `.env` (placeholders ya documentados en `.env.example`).
4. Los templates siguen en `EmailTemplateBuilder`; el dominio de registro/verificación no debe cambiar.

## Tests e2e (API)

Requiere base de datos accesible con el esquema migrado:

```bash
cd api
npm run test:e2e
```

Los casos cubren registro cliente/negocio, verificación, login y forgot/reset leyendo el outbox vía Prisma.
