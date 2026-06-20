# Fase 1 - Agendas Virtuales (Modelo + Multi-tenant)

## Regla sagrada
- Toda entidad de negocio debe tener `businessId`.
- Toda consulta tenant debe ejecutarse con scope de `businessId`.
- El bypass global solo puede ocurrir de forma explicita y nombrada.

## Modelo de datos y relaciones
- `Business` 1..N `User`, `Service`, `AvailabilitySchedule`, `TimeBlock`, `Reservation`, `NotificationLog`, `CustomerProfile`.
- `Reservation` pertenece a `Business`, `Service`, `User` (como `specialist`) y opcionalmente `CustomerProfile`.
- `NotificationLog` pertenece a `Business` y `Reservation`.
- `User.businessId` es nullable solo para diseno de `GLOBAL_ADMIN`.

### Decisiones de integridad y borrado
- `Reservation -> Service`: `RESTRICT` para no destruir historial al eliminar servicios.
- `Reservation -> specialist(User)`: `RESTRICT` para proteger trazabilidad operativa.
- `Reservation -> CustomerProfile`: `SET NULL` para permitir anonimizar cliente sin borrar reserva.
- Dependencias directas de `Business`: `CASCADE` (si se elimina un negocio, se elimina su arbol de datos).

### Indices y unicidad tenant
- Indices por `businessId` en entidades tenant.
- Indices compuestos agregados:
  - `availability_schedules(businessId, dayOfWeek, startTime)`
  - `time_blocks(businessId, startAt)`
  - `reservations(businessId, specialistId, startAt)`
- Unicos tenant:
  - `services(businessId, name)`
  - `users(businessId, email)`
  - `customer_profiles(businessId, email)`
  - `availability_schedules(businessId, specialistId, dayOfWeek, startTime, endTime)`

## Enforcement multi-tenant en backend
Flujo:
1. `JwtAuthGuard` valida JWT y coloca `req.user`/`req.businessId`.
2. `TenantGuard` obliga contexto tenant para rutas scopiadas.
3. `@TenantBusinessId()` extrae `businessId` desde request (nunca desde body/query).
4. Capa de seguridad runtime en Prisma (`PrismaService`):
   - usa `AsyncLocalStorage` para contexto tenant.
   - bloquea consultas tenant sin contexto.
   - fuerza `businessId` en lectura/escritura tenant.
   - bloquea operaciones de alto riesgo (`findUnique`, `update`, `delete`, `upsert`) en modelos tenant.
   - habilita bypass solo con `withGlobalBypass(...)`.

Archivos clave:
- `api/src/prisma/prisma.service.ts`
- `api/src/auth/guards/jwt-auth.guard.ts`
- `api/src/common/tenant/tenant.guard.ts`
- `api/src/common/tenant/tenant-business-id.decorator.ts`
- `api/src/common/tenant/allow-global-admin.decorator.ts`

## Payload JWT esperado
```json
{
  "sub": "user-id",
  "userId": "user-id",
  "role": "ADMIN",
  "businessId": "business-id"
}
```

Global admin:
```json
{
  "sub": "user-id",
  "userId": "user-id",
  "role": "GLOBAL_ADMIN",
  "businessId": null
}
```

## Consultas permitidas vs prohibidas
Permitido (scope explicito por contexto):
```ts
return prisma.withBusinessContext(businessId, () =>
  prisma.service.findMany({ where: { isActive: true } }),
);
```

Prohibido (sin contexto tenant):
```ts
return prisma.service.findMany({ where: { isActive: true } });
```

Prohibido (tenant + `findUnique` por `id` suelto):
```ts
return prisma.service.findUnique({ where: { id } });
```

## Migraciones, seed y pruebas
Desde `api/`:
```bash
npx prisma migrate deploy
npm run prisma:seed
npm test -- tenant-prisma.spec.ts tenant-enforcement.spec.ts
```

Prueba de aislamiento API (requiere PostgreSQL disponible):
```bash
npm test -- tenant-isolation.spec.ts
```

La prueba `tenant-isolation.spec.ts` valida:
- crea Business A y Business B
- crea un servicio por negocio
- login con usuario de Business A
- `GET /api/services` y `GET /api/reservations` no exponen datos de Business B
