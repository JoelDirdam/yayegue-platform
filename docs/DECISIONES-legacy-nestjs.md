# Decisiones de Arquitectura y Diseño

> **Documento legacy:** describe decisiones del stack anterior (NestJS + Prisma). El stack actual es Laravel 11 + Eloquent. Ver `architecture.md` para la fuente de verdad vigente.

## 🎯 Decisiones Principales

### Backend (NestJS)

#### 1. **Estructura Modular**
- **Decisión**: Cada dominio tiene su propio módulo (auth, users, business, etc.)
- **Razón**: Facilita escalabilidad, mantenimiento y separación de responsabilidades
- **Beneficio**: Cada módulo puede evolucionar independientemente

#### 2. **Prisma como ORM**
- **Decisión**: Prisma 5.7.1 (versión específica requerida)
- **Razón**: Type-safe, migraciones versionadas, excelente DX
- **Beneficio**: Código más seguro y menos propenso a errores

#### 3. **Validación Global**
- **Decisión**: ValidationPipe global con `whitelist: true` y `forbidNonWhitelisted: true`
- **Razón**: Seguridad por defecto, previene inyección de datos no deseados
- **Beneficio**: Validación consistente en toda la aplicación

#### 4. **Swagger desde el Día 1**
- **Decisión**: Documentación automática con Swagger/OpenAPI
- **Razón**: Facilita desarrollo frontend y testing
- **Beneficio**: Documentación siempre actualizada

#### 5. **Filtro Global de Excepciones**
- **Decisión**: `AllExceptionsFilter` para respuestas de error consistentes
- **Razón**: Formato uniforme de errores (statusCode, timestamp, path, message)
- **Beneficio**: Mejor experiencia de debugging y consumo de API

### Frontend (Flutter)

#### 1. **BLoC Pattern (no Riverpod)**
- **Decisión**: Mantener BLoC en lugar de migrar a Riverpod
- **Razón**: El proyecto ya usa BLoC, mantener consistencia
- **Beneficio**: No rompe código existente, menor refactor

#### 2. **Arquitectura por Features**
- **Decisión**: Estructura `features/health/` con data/domain/presentation
- **Razón**: Separación clara de responsabilidades, escalable
- **Beneficio**: Fácil agregar nuevas features siguiendo el mismo patrón

#### 3. **http package (no Dio)**
- **Decisión**: Usar `http` en lugar de `dio`
- **Razón**: Ya está en el proyecto, menos dependencias
- **Beneficio**: Menor complejidad, suficiente para necesidades actuales

#### 4. **Configuración por Ambientes**
- **Decisión**: Soporte para `.env.development` y `--dart-define`
- **Razón**: Flexibilidad para diferentes entornos
- **Beneficio**: Fácil cambiar entre dev/staging/prod

#### 5. **GoRouter**
- **Decisión**: Mantener GoRouter (ya existente)
- **Razón**: Routing moderno, declarativo, ya implementado
- **Beneficio**: No requiere cambios en routing existente

## 📐 Estructura de Datos

### Modelos Prisma

#### User
- **Roles**: ADMIN, SPECIALIST, CLIENT
- **Relación con Business**: Opcional (especialistas pueden pertenecer a un negocio)
- **Razón**: Flexibilidad para usuarios que no pertenecen a un negocio específico

#### Business
- **Relaciones**: users, services, reservations, availabilities
- **Razón**: Un negocio es el centro del sistema de reservas

#### Service
- **Duración en minutos**: Int (no DateTime)
- **Precio**: Decimal para precisión monetaria
- **Razón**: Simplicidad y precisión

#### Availability
- **dayOfWeek**: Int (0-6) en lugar de enum
- **startTime/endTime**: String (HH:mm)
- **Razón**: Flexibilidad para diferentes horarios por día

#### Reservation
- **Status**: PENDING, CONFIRMED, CANCELLED, COMPLETED
- **Relaciones**: user, service, business (todas requeridas)
- **Razón**: Trazabilidad completa de quién reservó qué y dónde

## 🔧 Configuraciones

### Docker Compose
- **PostgreSQL**: Puerto 5432 (estándar)
- **pgAdmin**: Comentado por defecto (opcional)
- **Volúmenes nombrados**: Para persistencia
- **Healthcheck**: Para verificar que PostgreSQL esté listo

### Variables de Entorno
- **Separación**: `.env.development` y `.env.production`
- **Seguridad**: Passwords en variables, no hardcodeados
- **Flexibilidad**: Fácil cambiar entre ambientes

## 🚧 Lo que NO se Implementó (Fase 0)

### Backend
- ❌ Autenticación JWT completa (solo stub)
- ❌ Guards y decoradores de autorización
- ❌ CRUD completo de entidades (solo skeletons)
- ❌ Validación de reglas de negocio
- ❌ Sistema de notificaciones en tiempo real

### Frontend
- ❌ Pantallas completas de CRUD
- ❌ Autenticación real (solo estructura)
- ❌ Navegación completa entre features
- ❌ Manejo de errores avanzado

## ✅ Lo que SÍ se Implementó (Fase 0)

### Backend
- ✅ Estructura modular completa
- ✅ Prisma schema con todos los modelos
- ✅ Migraciones funcionando
- ✅ Seed con datos demo
- ✅ Health check funcional
- ✅ Swagger configurado
- ✅ Validación global
- ✅ Manejo de errores consistente

### Frontend
- ✅ Arquitectura por features
- ✅ Health check feature completa
- ✅ Configuración de ambientes
- ✅ Integración con API
- ✅ Routing configurado

## 🎓 Patrones y Buenas Prácticas

### Backend
- **Dependency Injection**: NestJS lo maneja automáticamente
- **Service Layer**: Lógica de negocio en services
- **Repository Pattern**: Prisma actúa como repository
- **DTOs**: Preparado para usar (class-validator instalado)

### Frontend
- **BLoC Pattern**: Separación de lógica y UI
- **Repository Pattern**: HealthRepository abstrae la fuente de datos
- **Feature-first**: Cada feature es independiente
- **Configuración centralizada**: AppConfig singleton

## 📝 Notas para Fase 1

1. **Autenticación**: Implementar JWT completo con guards
2. **Validaciones**: Agregar reglas de negocio (ej: no reservar en el pasado)
3. **Tests**: Agregar tests unitarios y e2e
4. **Error Handling**: Mejorar manejo de errores en Flutter
5. **State Management**: Considerar si BLoC sigue siendo suficiente o migrar a Riverpod
6. **Performance**: Agregar caching, paginación, etc.
