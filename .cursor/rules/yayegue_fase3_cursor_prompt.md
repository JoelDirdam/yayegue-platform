# Yayegue — Fase 3: Servicios (Services CRUD)

> **Contexto:** Este prompt implementa la **Fase 3** del SDD v2.0. La condición de inicio es que la Fase 2 esté completa (CRUD de Business, horarios y bloqueos funcionando con tests pasando).

---

## Objetivo de la Fase

Implementar el CRUD completo del módulo **Services** (`/api/services`), protegido por el rol `specialist`, con aislamiento multi-tenant via `BelongsToBusiness`, y documentar los nuevos endpoints en **Swagger / OpenAPI**.

---

## Checklist de entregables

- [ ] Migración `services`
- [ ] Modelo `Service` con trait `BelongsToBusiness` y `HasUuids`
- [ ] Form Requests: `StoreServiceRequest`, `UpdateServiceRequest`
- [ ] `ServiceController` (solo orquesta, sin lógica de negocio)
- [ ] Rutas protegidas por `auth:sanctum` + `role:specialist`
- [ ] Tests unitarios en `tests/Unit/Services/`
- [ ] Tests de feature en `tests/Feature/Services/`
- [ ] Documentación Swagger actualizada (`openapi.yaml` o anotaciones)
- [ ] `DemoSeeder` actualizado / verificado con los 3 servicios demo

---

## 1. Migración

Crea el archivo: `database/migrations/2026_05_16_000005_create_services_table.php`

```php
<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('services', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('business_id')->constrained()->cascadeOnDelete();
            $table->string('name');
            $table->text('description')->nullable();
            $table->unsignedInteger('duration_minutes'); // define el tamaño del slot
            $table->decimal('price', 10, 2);
            $table->boolean('is_active')->default(true);
            $table->timestamps();

            // Índice obligatorio multi-tenant
            $table->index('business_id');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('services');
    }
};
```

---

## 2. Modelo `Service`

Crea: `app/Models/Service.php`

```php
<?php

declare(strict_types=1);

namespace App\Models;

use App\Models\Traits\BelongsToBusiness;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Service extends Model
{
    use HasUuids, BelongsToBusiness;

    protected $fillable = [
        'business_id',
        'name',
        'description',
        'duration_minutes',
        'price',
        'is_active',
    ];

    protected $casts = [
        'duration_minutes' => 'integer',
        'price'            => 'decimal:2',
        'is_active'        => 'boolean',
    ];

    // ─── Relaciones ───────────────────────────────────────────────

    public function business(): BelongsTo
    {
        return $this->belongsTo(Business::class);
    }

    // ─── Scopes ───────────────────────────────────────────────────

    public function scopeActive($query)
    {
        return $query->where('is_active', true);
    }
}
```

---

## 3. Form Requests

### `app/Http/Requests/Api/Services/StoreServiceRequest.php`

```php
<?php

declare(strict_types=1);

namespace App\Http\Requests\Api\Services;

use Illuminate\Foundation\Http\FormRequest;

class StoreServiceRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true; // La autorización la hace el middleware EnsureRole
    }

    public function rules(): array
    {
        return [
            'name'             => ['required', 'string', 'max:100'],
            'description'      => ['nullable', 'string', 'max:500'],
            'duration_minutes' => ['required', 'integer', 'min:5', 'max:480'],
            'price'            => ['required', 'numeric', 'min:0', 'max:99999.99'],
            'is_active'        => ['sometimes', 'boolean'],
        ];
    }

    public function messages(): array
    {
        return [
            'duration_minutes.min' => 'La duración mínima de un servicio es 5 minutos.',
            'duration_minutes.max' => 'La duración máxima de un servicio es 480 minutos (8 horas).',
        ];
    }
}
```

### `app/Http/Requests/Api/Services/UpdateServiceRequest.php`

```php
<?php

declare(strict_types=1);

namespace App\Http\Requests\Api\Services;

use Illuminate\Foundation\Http\FormRequest;

class UpdateServiceRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'name'             => ['sometimes', 'string', 'max:100'],
            'description'      => ['nullable', 'string', 'max:500'],
            'duration_minutes' => ['sometimes', 'integer', 'min:5', 'max:480'],
            'price'            => ['sometimes', 'numeric', 'min:0', 'max:99999.99'],
            'is_active'        => ['sometimes', 'boolean'],
        ];
    }
}
```

---

## 4. Controller

Crea: `app/Http/Controllers/Api/Services/ServiceController.php`

**Regla:** Sin lógica de negocio. Solo: recibe request → llama modelo/service → devuelve response.

```php
<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\Services;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\Services\StoreServiceRequest;
use App\Http\Requests\Api\Services\UpdateServiceRequest;
use App\Models\Service;
use Illuminate\Http\JsonResponse;

class ServiceController extends Controller
{
    /**
     * GET /api/services
     * Lista todos los servicios del negocio autenticado (activos e inactivos).
     */
    public function index(): JsonResponse
    {
        $services = Service::orderBy('name')->get();

        return response()->json(['data' => $services, 'message' => 'ok']);
    }

    /**
     * POST /api/services
     */
    public function store(StoreServiceRequest $request): JsonResponse
    {
        $service = Service::create([
            ...$request->validated(),
            'business_id' => auth()->user()->business_id,
        ]);

        return response()->json(['data' => $service, 'message' => 'Servicio creado.'], 201);
    }

    /**
     * PUT /api/services/{id}
     */
    public function update(UpdateServiceRequest $request, Service $service): JsonResponse
    {
        // El Global Scope garantiza que $service pertenezca al negocio autenticado.
        $service->update($request->validated());

        return response()->json(['data' => $service->fresh(), 'message' => 'Servicio actualizado.']);
    }

    /**
     * DELETE /api/services/{id}
     * No elimina físicamente. Desactiva el servicio (is_active = false).
     */
    public function destroy(Service $service): JsonResponse
    {
        $service->update(['is_active' => false]);

        return response()->json(['message' => 'Servicio desactivado.']);
    }
}
```

---

## 5. Rutas

Agrega en `routes/api.php` dentro del grupo `auth:sanctum` + middleware `role:specialist`:

```php
// ─── Servicios (specialist) ───────────────────────────────────────
Route::prefix('services')->middleware(['auth:sanctum', 'role:specialist'])->group(function () {
    Route::get('/',          [ServiceController::class, 'index']);
    Route::post('/',         [ServiceController::class, 'store']);
    Route::put('/{service}', [ServiceController::class, 'update']);
    Route::delete('/{service}', [ServiceController::class, 'destroy']);
});
```

Asegúrate de importar el controller al inicio del archivo:

```php
use App\Http\Controllers\Api\Services\ServiceController;
```

---

## 6. Reglas de negocio a verificar

| Regla | Dónde se aplica |
|-------|----------------|
| Un servicio inactivo (`is_active = false`) **no debe aparecer** en el endpoint público `/api/public/businesses/{slug}/services` ni en el motor de disponibilidad | Scope `active()` en consultas públicas |
| `DELETE` no elimina físicamente, solo desactiva | `ServiceController::destroy()` |
| `business_id` siempre se toma del usuario autenticado, nunca del request body | `ServiceController::store()` |
| Ningún specialist puede ver o modificar servicios de otro negocio | `BelongsToBusiness` Global Scope |
| `duration_minutes` es el dato más crítico: define el tamaño del slot en `AvailabilityService` (Fase 4) | Validación mínimo 5 min |

---

## 7. Tests

### Unit — `tests/Unit/Services/ServiceTest.php`

```php
<?php

declare(strict_types=1);

namespace Tests\Unit\Services;

use App\Models\Business;
use App\Models\Service;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ServiceTest extends TestCase
{
    use RefreshDatabase;

    /** @test */
    public function specialist_cannot_see_services_from_another_business(): void
    {
        $businessA = Business::factory()->create();
        $businessB = Business::factory()->create();

        $userA = User::factory()->specialist()->for($businessA)->create();

        Service::factory()->for($businessA)->count(2)->create();
        Service::factory()->for($businessB)->count(3)->create();

        $this->actingAs($userA);

        $services = Service::all();

        $this->assertCount(2, $services);
        $services->each(fn ($s) => $this->assertEquals($businessA->id, $s->business_id));
    }

    /** @test */
    public function inactive_service_is_excluded_by_active_scope(): void
    {
        $business = Business::factory()->create();
        $user = User::factory()->specialist()->for($business)->create();

        Service::factory()->for($business)->active()->count(3)->create();
        Service::factory()->for($business)->inactive()->count(2)->create();

        $this->actingAs($user);

        $this->assertCount(3, Service::active()->get());
    }
}
```

### Feature — `tests/Feature/Services/ServiceCrudTest.php`

```php
<?php

declare(strict_types=1);

namespace Tests\Feature\Services;

use App\Models\Business;
use App\Models\Service;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ServiceCrudTest extends TestCase
{
    use RefreshDatabase;

    private User $specialist;

    protected function setUp(): void
    {
        parent::setUp();

        $business = Business::factory()->create();
        $this->specialist = User::factory()->specialist()->for($business)->create();
    }

    /** @test */
    public function specialist_can_list_own_services(): void
    {
        Service::factory()->for($this->specialist->business)->count(3)->create();

        $this->actingAs($this->specialist, 'sanctum')
            ->getJson('/api/services')
            ->assertOk()
            ->assertJsonCount(3, 'data');
    }

    /** @test */
    public function specialist_can_create_service(): void
    {
        $this->actingAs($this->specialist, 'sanctum')
            ->postJson('/api/services', [
                'name'             => 'Corte de cabello',
                'duration_minutes' => 30,
                'price'            => 150.00,
            ])
            ->assertCreated()
            ->assertJsonPath('data.name', 'Corte de cabello')
            ->assertJsonPath('data.business_id', $this->specialist->business_id);
    }

    /** @test */
    public function create_service_requires_duration_and_price(): void
    {
        $this->actingAs($this->specialist, 'sanctum')
            ->postJson('/api/services', ['name' => 'Sin datos'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['duration_minutes', 'price']);
    }

    /** @test */
    public function specialist_can_update_service(): void
    {
        $service = Service::factory()->for($this->specialist->business)->create(['price' => 100]);

        $this->actingAs($this->specialist, 'sanctum')
            ->putJson("/api/services/{$service->id}", ['price' => 200])
            ->assertOk()
            ->assertJsonPath('data.price', '200.00');
    }

    /** @test */
    public function delete_deactivates_service_not_destroys(): void
    {
        $service = Service::factory()->for($this->specialist->business)->create();

        $this->actingAs($this->specialist, 'sanctum')
            ->deleteJson("/api/services/{$service->id}")
            ->assertOk();

        $this->assertDatabaseHas('services', [
            'id'        => $service->id,
            'is_active' => false,
        ]);
    }

    /** @test */
    public function specialist_cannot_access_another_business_service(): void
    {
        $otherBusiness = Business::factory()->create();
        $otherService  = Service::factory()->for($otherBusiness)->create();

        $this->actingAs($this->specialist, 'sanctum')
            ->putJson("/api/services/{$otherService->id}", ['price' => 999])
            ->assertNotFound();
    }

    /** @test */
    public function client_cannot_access_services_endpoints(): void
    {
        $client = User::factory()->client()->create();

        $this->actingAs($client, 'sanctum')
            ->getJson('/api/services')
            ->assertForbidden();
    }
}
```

---

## 8. DemoSeeder — Verificar / actualizar

Asegúrate de que `database/seeders/DemoSeeder.php` incluya los 3 servicios:

```php
// Dentro del DemoSeeder, después de crear el negocio demo:

$services = [
    [
        'business_id'      => $business->id,
        'name'             => 'Corte',
        'description'      => 'Corte de cabello básico',
        'duration_minutes' => 30,
        'price'            => 150.00,
        'is_active'        => true,
    ],
    [
        'business_id'      => $business->id,
        'name'             => 'Tinte',
        'description'      => 'Tinte completo con tono a elegir',
        'duration_minutes' => 90,
        'price'            => 350.00,
        'is_active'        => true,
    ],
    [
        'business_id'      => $business->id,
        'name'             => 'Manicure',
        'description'      => 'Manicure básico con esmalte',
        'duration_minutes' => 45,
        'price'            => 120.00,
        'is_active'        => true,
    ],
];

foreach ($services as $data) {
    \App\Models\Service::create($data);
}
```

---

## 9. Documentación Swagger — Nuevos endpoints

Agrega los siguientes paths al archivo `openapi.yaml` (o al bloque de anotaciones PHP si usas `darkaonline/l5-swagger`).

> Si no existe aún el archivo Swagger base, crea `api/storage/api-docs/openapi.yaml` con el esquema base de la API antes de agregar estos paths.

```yaml
# ──────────────────────────────────────────────
# Agregar bajo la clave `paths:` del openapi.yaml
# ──────────────────────────────────────────────

  /api/services:
    get:
      tags:
        - Services
      summary: Listar servicios del negocio
      description: Devuelve todos los servicios (activos e inactivos) del negocio autenticado.
      security:
        - sanctumAuth: []
      responses:
        '200':
          description: Lista de servicios
          content:
            application/json:
              schema:
                type: object
                properties:
                  data:
                    type: array
                    items:
                      $ref: '#/components/schemas/Service'
                  message:
                    type: string
                    example: ok
        '401':
          $ref: '#/components/responses/Unauthenticated'
        '403':
          $ref: '#/components/responses/Forbidden'

    post:
      tags:
        - Services
      summary: Crear nuevo servicio
      security:
        - sanctumAuth: []
      requestBody:
        required: true
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/ServiceCreateRequest'
      responses:
        '201':
          description: Servicio creado exitosamente
          content:
            application/json:
              schema:
                type: object
                properties:
                  data:
                    $ref: '#/components/schemas/Service'
                  message:
                    type: string
                    example: Servicio creado.
        '422':
          $ref: '#/components/responses/ValidationError'
        '401':
          $ref: '#/components/responses/Unauthenticated'
        '403':
          $ref: '#/components/responses/Forbidden'

  /api/services/{id}:
    put:
      tags:
        - Services
      summary: Actualizar servicio
      security:
        - sanctumAuth: []
      parameters:
        - in: path
          name: id
          required: true
          schema:
            type: string
            format: uuid
          description: UUID del servicio
      requestBody:
        required: true
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/ServiceUpdateRequest'
      responses:
        '200':
          description: Servicio actualizado
          content:
            application/json:
              schema:
                type: object
                properties:
                  data:
                    $ref: '#/components/schemas/Service'
                  message:
                    type: string
                    example: Servicio actualizado.
        '404':
          $ref: '#/components/responses/NotFound'
        '422':
          $ref: '#/components/responses/ValidationError'
        '401':
          $ref: '#/components/responses/Unauthenticated'
        '403':
          $ref: '#/components/responses/Forbidden'

    delete:
      tags:
        - Services
      summary: Desactivar servicio
      description: |
        No elimina físicamente el registro. Cambia `is_active` a `false`.
        Un servicio inactivo no aparece en el catálogo público ni en el motor de disponibilidad.
      security:
        - sanctumAuth: []
      parameters:
        - in: path
          name: id
          required: true
          schema:
            type: string
            format: uuid
          description: UUID del servicio
      responses:
        '200':
          description: Servicio desactivado
          content:
            application/json:
              schema:
                type: object
                properties:
                  message:
                    type: string
                    example: Servicio desactivado.
        '404':
          $ref: '#/components/responses/NotFound'
        '401':
          $ref: '#/components/responses/Unauthenticated'
        '403':
          $ref: '#/components/responses/Forbidden'

# ──────────────────────────────────────────────
# Agregar bajo `components/schemas:`
# ──────────────────────────────────────────────

  Service:
    type: object
    properties:
      id:
        type: string
        format: uuid
        example: 01961abc-1234-7000-8000-abcdef012345
      business_id:
        type: string
        format: uuid
      name:
        type: string
        example: Corte
      description:
        type: string
        nullable: true
        example: Corte de cabello básico
      duration_minutes:
        type: integer
        example: 30
        description: Tamaño del slot en minutos. Clave para el motor de disponibilidad.
      price:
        type: string
        example: "150.00"
        description: Precio en la moneda del negocio (MXN por defecto).
      is_active:
        type: boolean
        example: true
      created_at:
        type: string
        format: date-time
      updated_at:
        type: string
        format: date-time

  ServiceCreateRequest:
    type: object
    required:
      - name
      - duration_minutes
      - price
    properties:
      name:
        type: string
        maxLength: 100
        example: Corte
      description:
        type: string
        nullable: true
        maxLength: 500
        example: Corte de cabello básico
      duration_minutes:
        type: integer
        minimum: 5
        maximum: 480
        example: 30
      price:
        type: number
        format: float
        minimum: 0
        example: 150.00
      is_active:
        type: boolean
        default: true

  ServiceUpdateRequest:
    type: object
    description: Todos los campos son opcionales. Solo se actualizan los enviados.
    properties:
      name:
        type: string
        maxLength: 100
      description:
        type: string
        nullable: true
        maxLength: 500
      duration_minutes:
        type: integer
        minimum: 5
        maximum: 480
      price:
        type: number
        format: float
        minimum: 0
      is_active:
        type: boolean

# ──────────────────────────────────────────────
# Respuestas reutilizables (si no existen aún)
# Agregar bajo `components/responses:`
# ──────────────────────────────────────────────

  Unauthenticated:
    description: No autenticado
    content:
      application/json:
        schema:
          type: object
          properties:
            message:
              type: string
              example: Unauthenticated.

  Forbidden:
    description: Sin permisos para este rol
    content:
      application/json:
        schema:
          type: object
          properties:
            message:
              type: string
              example: Unauthorized.

  NotFound:
    description: Recurso no encontrado
    content:
      application/json:
        schema:
          type: object
          properties:
            message:
              type: string
              example: Not found.

  ValidationError:
    description: Error de validación
    content:
      application/json:
        schema:
          type: object
          properties:
            message:
              type: string
              example: The given data was invalid.
            errors:
              type: object
              additionalProperties:
                type: array
                items:
                  type: string
              example:
                duration_minutes:
                  - "La duración mínima de un servicio es 5 minutos."
```

---

## 10. Definition of Done — Fase 3

La fase está terminada cuando se cumplen **todos** estos puntos:

- [ ] `php artisan migrate:fresh --seed` corre sin errores y los 3 servicios demo existen.
- [ ] `GET /api/services` con token del specialist devuelve solo los servicios del negocio demo.
- [ ] `POST /api/services` crea un servicio asignando automáticamente `business_id`.
- [ ] `PUT /api/services/{id}` devuelve 404 si el servicio pertenece a otro negocio.
- [ ] `DELETE /api/services/{id}` desactiva pero no elimina el registro.
- [ ] Un cliente (`role: client`) recibe 403 en todos los endpoints de `/api/services`.
- [ ] `php artisan test --filter=ServiceTest` → todos verdes.
- [ ] `php artisan test --filter=ServiceCrudTest` → todos verdes.
- [ ] Los paths de Swagger están documentados y el spec es válido (`npx swagger-cli validate openapi.yaml`).
- [ ] No hay lógica de negocio en `ServiceController`.
- [ ] No hay queries sin filtro de `business_id` en el modelo `Service`.

---

## Nota para Fase 4

El campo `duration_minutes` de `Service` es el **insumo más crítico** del motor de disponibilidad. En la Fase 4, `AvailabilityService::getAvailableSlots()` lo usará para calcular el tamaño de cada slot. Asegúrate de que:

1. La validación de `duration_minutes` sea estricta (entero positivo, mínimo 5 min).
2. El valor se persiste correctamente como `integer` (revisar `$casts` en el modelo).
3. Un servicio inactivo **nunca** se le calculen slots disponibles.
