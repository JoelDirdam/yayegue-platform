# Contrato API ↔ App

## Fuente de verdad

El contrato OpenAPI vive en el repo **yayegue-api**:

```
storage/api-docs/api-docs.json
```

Swagger UI (dev): `http://localhost:8000/api/documentation`

## URL base

| Entorno | App (`API_BASE_URL`) | Dio añade |
|---------|----------------------|-----------|
| Local | `http://localhost:8000` | `/api` |
| Android emulator | `http://10.0.2.2:8000` | `/api` |

## Formato de respuestas

**Éxito:**
```json
{ "data": {}, "message": "ok" }
```

**Validación (422):**
```json
{ "message": "...", "errors": { "campo": ["..."] } }
```

**Auth (401/403):**
```json
{ "message": "Unauthorized" }
```

## Autenticación

- Sanctum bearer token en header: `Authorization: Bearer {token}`
- Login: `POST /api/auth/login`
- Logout: `POST /api/auth/logout`

## Endpoints principales

Ver `routes/api.php` en yayegue-api o OpenAPI. Resumen:

| Área | Rutas |
|------|-------|
| Auth | `/api/auth/register/specialist`, `/register/client`, `/login`, `/logout` |
| Specialist | `/api/business`, `/api/services`, `/api/availability/*`, `/api/reservations` |
| Client | `/api/my/reservations` |
| Público | `/api/public/businesses/{slug}`, `/api/availability/slots` |

## Reglas para la app

1. No calcular slots en el cliente; usar `GET /api/availability/slots`.
2. No enviar `ends_at` al crear reservas; el servidor lo calcula.
3. Manejar 401 renovando sesión o redirigiendo a login.
4. Versionar contra tags de API cuando cambie el contrato OpenAPI.

## Repos relacionados

- API: `yayegue-api`
- App: `yayegue-app`
- Arquitectura: `yayegue-platform/docs/architecture.md`
