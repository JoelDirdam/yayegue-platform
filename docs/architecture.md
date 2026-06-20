# Arquitectura Yayegue

Fuente de verdad compartida entre **yayegue-api**, **yayegue-app** y **yayegue-platform**.

## Stack

| Capa | Tecnología |
|------|------------|
| API | Laravel 11, PHP 8.2+, Eloquent, Sanctum |
| App | Flutter 3, BLoC, GoRouter, Dio |
| BD | PostgreSQL 16 |
| Infra local | Docker Compose (platform/docker-compose.yml) |

## Repos

```
yayegue-api/       ← Raíz Laravel (composer.json)
yayegue-app/       ← Raíz Flutter (pubspec.yaml)
yayegue-platform/  ← Docs, compose, workspace Cursor
```

## Roles (MVP)

| Rol | Código BD | Descripción |
|-----|-----------|-------------|
| Dueño de negocio | `specialist` | Gestiona negocio, servicios, agenda |
| Cliente | `client` | Reserva citas |

No hay STAFF, ADMIN ni GLOBAL_ADMIN en el MVP.

## Multi-tenant — NO NEGOCIABLE

Todo modelo de negocio tiene `business_id`. Toda query filtra por `business_id`.

Trait `BelongsToBusiness` en: `Service`, `AvailabilitySchedule`, `TimeBlock`, `Reservation`, `CustomerProfile`, `NotificationLog`.

## Modelo de datos (resumen)

Ver `.cursorrules` en platform o migraciones en `yayegue-api/database/migrations/`.

Entidades principales: `users`, `businesses`, `services`, `availability_schedules`, `time_blocks`, `customer_profiles`, `reservations`, `notification_logs`.

## Reglas de reservas

1. `ends_at` = `starts_at + service.duration_minutes` (calculado en servidor).
2. Sin traslapes de reservas `pending|confirmed` por `business_id`.
3. Transacciones DB al crear/reprogramar.
4. Cancelación = status `cancelled` + `cancelled_at`; nunca DELETE.

## Motor de disponibilidad

```
slots = horario_negocio - time_blocks - reservas (pending|confirmed)
```

Endpoint público: `GET /api/availability/slots?business_slug=&service_id=&from=&to=`

**La app Flutter NUNCA calcula slots.**

## Fases del MVP

| Fase | Contenido |
|------|-----------|
| 0 | Base técnica, Docker, migraciones |
| 1 | Auth (Sanctum, registro, email) |
| 2 | Business, horarios, bloqueos |
| 3 | CRUD servicios |
| 4 | AvailabilityService + slots |
| 5 | Reservas |
| 6 | Agenda UI Flutter |
| 7 | Notificaciones email |
| 8 | Perfil público / booking web |
| 9 | Stripe / freemium |
| 10 | iOS |

## Plan freemium

- Gratis: máx. 3 citas confirmadas/día por negocio.
- Pro: $15 USD / $300 MXN mes · ilimitado.
- Lógica en `ReservationService` (API).

## Definition of Done

1. Funciona con DemoSeeder.
2. Validación vía FormRequest.
3. Reglas críticas con test unitario en `tests/Unit/Services/`.
4. Flujo completo con test feature.
5. Sin lógica de negocio en controllers.
6. Sin queries sin `business_id` en modelos tenant.
7. Sin exponer password/tokens en JSON.
