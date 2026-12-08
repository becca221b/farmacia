# Especificación Técnica — Sistema de Gestión y Automatización de Farmacia Clínica (MVP)

## 1. Visión General y Arquitectura

### 1.1 Propósito del Documento
Este documento define la arquitectura de software, el diseño de integración *Database-First*, los contratos de API, las reglas de transaccionalidad, la seguridad (RBAC) y los procesos en segundo plano para el **Sistema de Gestión y Automatización de Farmacia Clínica**.

### 1.2 Stack Tecnológico
* **Runtime:** Node.js (^22.18 LTS o superior, requerido por `prisma@8`)
* **Lenguaje:** TypeScript (v6.x, modo estricto `strict: true`)
* **Framework Backend:** NestJS (v12.x) — Arquitectura modular por dominio
* **ORM / Query Builder:** Prisma ORM 8 (`@prisma/orm-postgres` + `prisma@8.0.0-rc`) en modo **Database-First** (`prisma contract infer` introspecta la base → `src/prisma/contract.prisma`; `prisma contract emit` genera `contract.json`/`contract.d.ts`) + SQL builder `db.sql` / raw lane `db.raw.sql` / `db.query`/`db.execute` para operaciones críticas, proyecciones complejas y bloqueos pesimistas (`FOR UPDATE`).
* **Base de Datos:** PostgreSQL 16+ (Zona horaria configurada: `America/Argentina/Buenos_Aires`)
* **Validación y Serialización:** `class-validator`, `class-transformer`
* **Autenticación y Seguridad:** `@nestjs/jwt`, `passport-jwt`, `argon2` (o `bcrypt`)
* **Tareas Programadas (Cron):** `@nestjs/schedule`
* **Documentación API:** `@nestjs/swagger` (OpenAPI 3.0)

### 1.3 Arquitectura Lógica (Modular Monolith)
El backend se estructura como un monolito modular en NestJS dividido en capas claras:
1. **Capa de Presentación (Controllers / DTOs / Guards):** Exposición de endpoints REST, validación de esquemas de entrada, verificación de JWT, permisos RBAC y restricciones de sector (`sector_principal_id`).
2. **Capa de Aplicación / Dominio (Services / Use Cases):** Orquestación de reglas de negocio, ejecución del algoritmo FEFO, control de transacciones ACID y evaluación síncrona de alertas.
3. **Capa de Persistencia (PrismaService + PostgreSQL):** Acceso a datos introspectados desde `farmacia_mvp.sql`, aprovechamiento de *constraints*, *triggers* de inmutabilidad e índices nativos de PostgreSQL.
4. **Capa Transversal (Interceptors / Filters / Cron Jobs):** Auditoría automática de acciones y rechazos, manejo centralizado de excepciones de PostgreSQL (códigos `ERRCODE` como `23514`, `23001`, `23505`, `23503`; Prisma 8 propaga errores estructurados de PG, no códigos `P20xx`) y jobs diarios de vencimientos.

---

## 2. Estrategia Database-First con Prisma y PostgreSQL 16+

Dado que el esquema relacional (14 tablas, triggers de inmutabilidad, `UNIQUE NULLS NOT DISTINCT`, claves foráneas compuestas y datos semilla) es la **fuente única de verdad**, el flujo de trabajo con Prisma ORM 8 sigue estrictamente el patrón *Database-First*:

### 2.1 Flujo de Sincronización
1. **DDL Maestro:** Todo cambio estructural se aplica primero mediante scripts SQL versionados sobre PostgreSQL (`farmacia_mvp.sql` + parches SQL).
2. **Introspección:** Se ejecuta `npx prisma contract infer --output ./src/prisma/contract.prisma` para regenerar el contrato PSL (`contract.prisma`) reflejando tablas, relaciones, índices y tipos nativos (`NUMERIC(12,2)`, `TIMESTAMPTZ`, `JSONB`, `BIGINT`). Es el reemplazo oficial de `prisma db pull` en Prisma 8.
3. **Emisión:** Se ejecuta `npm run contract:emit` (`prisma contract emit`) tras cada cambio del contrato para regenerar `src/prisma/contract.json` y `src/prisma/contract.d.ts`, que son los archivos que la aplicación importa en runtime (`src/prisma/db.ts`).
4. **Prohibición de migraciones gestionadas por Prisma:** No se utilizarán `prisma db update`, `prisma migration plan` + `prisma db migrate` ni comandos de Prisma ORM 7 (`db pull`, `generate`, `migrate dev`, `db push`), para evitar sobrescribir triggers PL/pgSQL (`fn_bloquear_modificacion`, `fn_validar_cabecera_movimiento`, etc.) ni cláusulas `UNIQUE NULLS NOT DISTINCT`. El CLI de Prisma 8 rechaza los comandos v7 con `CLI.V7_COMMAND`.

### 2.2 Consideraciones Técnicas de Tipos (PostgreSQL $\leftrightarrow$ Prisma/TS)
* **`BIGSERIAL` (`movimientos.id`, `movimiento_detalles.id`, `alertas.id`, `auditoria_logs.id`):** El contrato los mapea al codec `pg/int8`/BigInt. Se implementará un interceptor/serializador global para transformar `BigInt` a `string` (o `number` seguro) en las respuestas JSON.
* **`NUMERIC(12,2)` (`cantidad`, `stock_minimo_global`):** Prisma 8 los mapea al codec `pg/numeric`. Toda aritmética de stock se realizará con aritmética exacta del tipo decimal del codec (sin punto flotante binario de JavaScript).
* **`TIMESTAMPTZ`:** La zona horaria institucional se aplica de forma persistente con `ALTER DATABASE farmacia_db SET timezone TO 'America/Argentina/Buenos_Aires'` (declarado en `db/farmacia_mvp.sql` y aplicado en el entorno local), de modo que toda conexión nueva del pool hereda `America/Argentina/Buenos_Aires` y `CURRENT_DATE`/`NOW()` coinciden con la hora institucional. El factory `postgres()` de `@prisma/orm-postgres` no expone opción de timezone en `poolOptions`, por eso se resuelve a nivel base de datos.
* **Tablas `APPEND-ONLY`:** En los servicios jamás se invocarán updates ni deletes sobre `movimientos`, `movimiento_detalles` o `auditoria_logs` (además de estar bloqueados por trigger en PostgreSQL).
* **Acceso a datos (Prisma 8):** ORM en `db.orm.public.<Modelo>` (consultas declarativas con `where`/`orderBy`/`include`), SQL builder tipado en `db.sql.public.<tabla>` (proyecciones, `JOIN`, `.forUpdate()` para `SELECT ... FOR UPDATE`), raw SQL con `` db.raw.sql`...` `` (sentencias completas con `.returnsRow({...})`/`.affectedCount()`), ejecución con `db.query(plan)` (filas) y `db.execute(plan)` (`{ affectedRows }`), y transacciones interactivas con `db.transaction(async (tx) => ...)` (`tx` expone `orm`, `sql`, `raw`, `query`, `execute`; opciones de aislamiento configurables en `transactionOptions` del cliente).

---

## 3. Estructura de Directorios del Proyecto (NestJS)

```text
src/
├── main.ts                          # Bootstrap, Swagger, ValidationPipe, BigInt serializer
├── app.module.ts
├── common/
│   ├── decorators/
│   │   ├── current-user.decorator.ts
│   │   ├── require-permissions.decorator.ts
│   │   └── audit-action.decorator.ts
│   ├── filters/
│   │   └── postgres-exception.filter.ts # Traduce ERRCODE de PG (23514, 23001, 23505) a HTTP 400/409
│   ├── guards/
│   │   ├── jwt-auth.guard.ts
│   │   ├── permissions.guard.ts
│   │   └── sector-scope.guard.ts    # Restringe a Enfermería de Sector a su sector_principal_id
│   ├── interceptors/
│   │   └── audit.interceptor.ts     # Registra EXITO y RECHAZADO en auditoria_logs
│   └── utils/
│       └── date-ar.util.ts          # Utilidades de fecha en America/Argentina/Buenos_Aires
├── prisma/
│   ├── prisma.module.ts
│   ├── prisma.service.ts            # Wrapper del cliente `db` con manejo de transacciones
│   ├── contract.prisma              # Contrato PSL (Database-First, vía `contract infer`)
│   ├── contract.json                # Contrato emitido (generado, commitear)
│   ├── contract.d.ts                # Tipos del contrato (generado, commitear)
│   └── db.ts                        # Cliente lazy: postgres({ contract, url })
├── modules/
│   ├── auth/                        # Login, JWT, bloqueo por 5 intentos, cambio de clave inicial
│   ├── users/                       # CRUD usuarios, asignación de roles y sector_principal_id
│   ├── catalog/                     # Categorías, Productos (inmutabilidad trazabilidad) y Sectores
│   ├── batches/                     # Lotes, cálculo de estado de vigencia y selector FEFO
│   ├── inventory/                   # Consultas de stock tridimensional y cálculo de estado derivado
│   ├── movements/                   # Motor transaccional ACID para los 8 tipos de movimiento
│   ├── alerts/                      # Gestión de alertas y Cron Job diario de vencimientos
│   ├── reports/                     # Consultas agregadas y exportación (CSV/XLSX/PDF)
│   └── audit/                       # Consulta de bitácora inmutable (auditoria_logs)
```

---

## 4. Diseño Detallado por Módulo y Reglas de Negocio

### 4.1 Seguridad, Autenticación y RBAC (`auth` & `users`)

#### Flujo de Autenticación y Protección de Terminales Compartidas
1. **Login (`POST /api/v1/auth/login`):**
   * Busca el usuario por `username`. Si no existe o `activo = FALSE`, registra en `auditoria_logs` (`resultado = 'RECHAZADO'`, `username_intentado`) y responde `401 Unauthorized`.
   * Verifica `bloqueado_hasta > NOW()`. Si está bloqueado, rechaza con `423 Locked` y registra en auditoría.
   * Verifica `password_hash` con `Argon2id`.
   * **Si falla:** Incrementa `intentos_fallidos`. Si alcanza `5`, establece `bloqueado_hasta = NOW() + INTERVAL '15 minutes'`. Audita el rechazo.
   * **Si tiene éxito:** Reinicia `intentos_fallidos = 0`, limpia `bloqueado_hasta = NULL`, actualiza `ultimo_acceso = NOW()`, emite `access_token` (JWT con expiración corta por inactividad, ej. `15m`–`30m` con *sliding session* o *refresh token*) e indica `debe_cambiar_password`.
2. **Cambio Obligatorio de Contraseña (`POST /api/v1/auth/change-password`):**
   * Un middleware/guard bloquea el acceso a cualquier endpoint operativo mientras `debe_cambiar_password = TRUE`, permitiendo únicamente este endpoint.
3. **Matriz de Autorización (RBAC + Alcance de Sector):**
   * `PermissionsGuard` valida que el rol del usuario posea los permisos requeridos en `rol_permisos` (`CONSULTAR`, `CREAR_EDITAR`, `MOVER_STOCK`, `SOLICITAR_REPOSICION`, `AJUSTAR_STOCK`, `REGULARIZAR`, `PERMITIR_NEGATIVO`, `ADMIN_USUARIOS`, `VER_AUDITORIA`).
   * **Regla específica para `Enfermería de Sector`:** Todo endpoint de movimiento o solicitud emitido por este perfil valida que `sector_origen_id` (en `EGRESO`) o `sector_destino_id` (en solicitud de `REPOSICION`) coincida estrictamente con `user.sector_principal_id`. Caso contrario responde `403 Forbidden` y audita `RECHAZADO`.

---

### 4.2 Catálogo de Productos y Trazabilidad (`catalog`)
* **Endpoints principales:**
  * `GET /api/v1/productos` (filtros: `search`, `categoria_id`, `activo`, paginación; optimizado para autocompletado por código o nombre).
  * `POST /api/v1/productos` (requiere `CREAR_EDITAR`). Valida `NOT requiere_vencimiento OR requiere_lote`.
  * `PATCH /api/v1/productos/:id` (requiere `CREAR_EDITAR`). Si se intenta modificar `requiere_lote` o `requiere_vencimiento` en un producto con historial, PostgreSQL dispara `trg_productos_inmutabilidad_trazabilidad` (`ERRCODE 23001`), que el filtro global convierte en `409 Conflict` con mensaje instructivo para inactivar el producto y crear uno nuevo.

---

### 4.3 Lotes, Vigencia y Motor FEFO (`batches`)

#### Clasificación de Vigencia (Calculada en consulta)
Evaluada respecto a `CURRENT_DATE` (zona horaria Argentina):
* `VENCIDO`: `fecha_vencimiento < CURRENT_DATE`
* `PROXIMO_VENCER`: `CURRENT_DATE <= fecha_vencimiento <= CURRENT_DATE + productos.dias_alerta_vencimiento`
* `VIGENTE`: `fecha_vencimiento IS NULL` o `fecha_vencimiento > CURRENT_DATE + productos.dias_alerta_vencimiento`

#### Algoritmo Selector FEFO (`FefoSelectorService`)
Cuando un movimiento tiene `aplica_fefo = TRUE` (`EGRESO`, `TRANSFERENCIA`, `REPOSICION`) y el producto tiene `requiere_lote = TRUE`:
1. Si el usuario no especifica manualmente los lotes (asignación automática FEFO), el servicio consulta dentro de la transacción con bloqueo de fila (`FOR UPDATE`):
   ```sql
   SELECT s.id AS stock_id, s.lote_id, s.cantidad, l.numero_lote, l.fecha_vencimiento
   FROM stock s
   JOIN lotes l ON l.id = s.lote_id AND l.producto_id = s.producto_id
   WHERE s.producto_id = $1
     AND s.sector_id = $2
     AND l.activo = TRUE
     AND (l.fecha_vencimiento IS NULL OR l.fecha_vencimiento >= CURRENT_DATE)
     AND s.cantidad > 0
   ORDER BY l.fecha_vencimiento ASC NULLS LAST, l.fecha_ingreso ASC
   FOR UPDATE OF s;
   ```
2. Distribuye la cantidad solicitada consumiendo secuencialmente los lotes obtenidos hasta cubrir la demanda.
3. **Caso de Stock Insuficiente / Negativo:**
   * Si la suma disponible de lotes vigentes es menor a la cantidad solicitada:
     * Verifica si el usuario posee el permiso `PERMITIR_NEGATIVO` y si el tipo de movimiento admite saldo negativo (ej. `EGRESO` de urgencia). Si no tiene permiso, aborta con `422 Unprocessable Entity` (`STOCK_INSUFICIENTE`).
     * Si tiene permiso, consume los lotes vigentes disponibles y asigna el remanente negativo al lote vigente más reciente (o al último lote operado en el sector), marcando `genero_stock_negativo = TRUE`.
4. **Si el usuario especifica un `lote_id` manualmente:** Se verifica que no esté vencido (`fecha_vencimiento >= CURRENT_DATE` o `NULL`), salvo en operaciones de `DESCARTE` o `AJUSTE`.

---

### 4.4 Motor Transaccional de Movimientos (`movements`)

Toda operación en `POST /api/v1/movimientos` se ejecuta dentro de una única transacción ACID (`db.transaction(async (tx) => ...)` de Prisma 8, con `transactionOptions.isolationLevel` configurable y bloqueo pesimista `SELECT ... FOR UPDATE` sobre las filas de `stock` involucradas —vía `.forUpdate()` del SQL builder o `` tx.raw.sql`... FOR UPDATE` ``— para evitar condiciones de carrera / *lost updates*).

#### Matriz de Procesamiento de los 8 Tipos de Movimiento

| Tipo (`codigo`) | Efecto Cabecera | FEFO | Líneas Generadas en `movimiento_detalles` | Validaciones Específicas |
| :--- | :---: | :---: | :--- | :--- |
| **`INGRESO`** | `+1` | No | 1 línea (`+1`) por ítem en `sector_origen_id` (Farmacia Central). | Crea el registro en `lotes` (`ON CONFLICT DO NOTHING`) si el producto usa lote y no existía. |
| **`EGRESO`** | `-1` | Sí | 1 o N líneas (`-1`) por ítem en `sector_origen_id` (según partición FEFO). | Prohíbe lotes vencidos. Si `Enfermería`, `sector_origen_id == user.sector_principal_id`. |
| **`TRANSFERENCIA`** | `0` | Sí | **Líneas pareadas** por cada lote consumido: `-1` en `sector_origen_id` y `+1` en `sector_destino_id`. | `sector_destino_id <> sector_origen_id`. Prohíbe lotes vencidos. |
| **`REPOSICION`** | `0` | Sí | **Líneas pareadas** por cada lote consumido: `-1` en `DEPOSITO` y `+1` en `SECTOR_CLINICO`. | Origen debe ser `DEPOSITO` y destino `SECTOR_CLINICO`. Prohíbe lotes vencidos. |
| **`AJUSTE`** | `0` | No | 1 línea por ítem con signo `+1` (sobrante) o `-1` (faltante) en `sector_origen_id`. | Requiere permiso `AJUSTAR_STOCK` y `motivo` obligatorio. Admite lotes vencidos. |
| **`DEVOLUCION`** | `+1` | No | 1 línea (`+1`) por ítem reingresado al depósito (`sector_origen_id`). | Requiere `motivo` obligatorio. |
| **`DESCARTE`** | `-1` | No | 1 línea (`-1`) por ítem dado de baja en `sector_origen_id`. | Requiere `motivo` obligatorio. Permite (y es la vía principal para) lotes vencidos. |
| **`REGULARIZACION`** | `0` | No | Líneas compensatorias (`+1` o `-1`) vinculadas a `movimiento_origen_id`. | Requiere permiso `REGULARIZAR`, `motivo` y `movimiento_origen_id` obligatorios. |

#### Secuencia Paso a Paso de una Transacción de Movimiento
1. **Validación de Cabecera y Permisos:** Verifica tipo de movimiento, obligatoriedad de `motivo`, `sector_destino_id`, `movimiento_origen_id` y permisos del usuario.
2. **Validación de Ítems:** Verifica que cada producto exista, esté `activo = TRUE`, cumpla `admite_fraccion` (si es `FALSE`, `cantidad % 1 == 0`) y coherencia de `lote_id` vs `requiere_lote`.
3. **Inserción de Cabecera (`movimientos`):** Se inserta el registro inicial (`genero_stock_negativo = FALSE` inicialmente).
4. **Resolución de Lotes y Bloqueo de Stock:**
   * Para cada línea a impactar `(producto_id, sector_id, lote_id)`:
   * Ejecuta `INSERT INTO stock (...) VALUES (..., 0) ON CONFLICT (producto_id, sector_id, lote_id) DO NOTHING;` seguido de `SELECT id, cantidad, stock_minimo_sector FROM stock WHERE ... FOR UPDATE;` para garantizar serialización estricta por terna.
5. **Cálculo e Inserción de Detalle (`movimiento_detalles`):**
   * `cantidad_anterior = stock.cantidad`
   * `cantidad_resultante = cantidad_anterior + (signo * cantidad)`
   * Si `cantidad_resultante < 0`: verifica permiso `PERMITIR_NEGATIVO`. Marca flag `hay_negativo = TRUE`.
   * Inserta en `movimiento_detalles` y actualiza `stock.cantidad = cantidad_resultante`, `stock.ultima_actualizacion = NOW()`.
6. **Actualización de Flag Negativo (Nota sobre Inmutabilidad):**
   * Dado que `movimientos` tiene trigger `BEFORE UPDATE` que prohíbe modificaciones, el cálculo de `genero_stock_negativo` debe realizarse **antes** de ejecutar el `INSERT INTO movimientos` (en memoria tras bloquear y calcular los saldos resultantes). De este modo, `movimientos` se inserta una única vez con su valor definitivo de `genero_stock_negativo`, respetando al 100% la inmutabilidad `APPEND-ONLY` desde el instante de inserción.
7. **Evaluación Síncrona de Alertas (`AlertEvaluatorService`):**
   * Evalúa stock resultante por `(producto_id, sector_id, lote_id)` y stock global consolidado del producto:
     * Si `cantidad_resultante < 0`: crea/mantiene alerta `STOCK_NEGATIVO` (`severidad = 'CRITICA'`).
     * Si `cantidad_resultante >= 0`: resuelve automáticamente (`estado = 'RESUELTA'`, `fecha_resolucion = NOW()`, `usuario_resolucion_id = NULL`) cualquier alerta abierta de `STOCK_NEGATIVO` para esa terna.
     * Si `stock_total <= umbral_minimo` (usando `stock_minimo_sector` si existe, o `stock_minimo_global`): crea/mantiene alerta `STOCK_BAJO` (`severidad = 'ALTA'`).
     * Si `stock_total > umbral_minimo`: resuelve automáticamente cualquier alerta abierta de `STOCK_BAJO`.
8. **Auditoría (`auditoria_logs`):** Inserta registro `EXITO` con el snapshot del movimiento en `estado_posterior`.
9. **Commit:** Confirma la transacción ACID. Ante cualquier excepción, ejecuta `ROLLBACK` completo y registra un log de auditoría fuera de la transacción revertida con `resultado = 'RECHAZADO'` o `'ERROR'`.

---

### 4.5 Alertas y Procesos Automáticos (`alerts`)

* **Unicidad de Alertas Abiertas:** Se apoya en el índice único parcial `uq_alertas_abiertas` (`UNIQUE NULLS NOT DISTINCT (tipo_alerta, producto_id, sector_id, lote_id) WHERE estado <> 'RESUELTA'`), utilizando `INSERT ... ON CONFLICT DO NOTHING` para garantizar idempotencia.
* **Reconocimiento Manual (`PATCH /api/v1/alertas/:id/reconocer`):**
  * Cambia `estado` de `'ACTIVA'` a `'RECONOCIDA'`, asignando `usuario_reconocimiento_id` y `fecha_reconocimiento = NOW()`.
* **Resolución Manual (`PATCH /api/v1/alertas/:id/resolver`):**
  * Cambia `estado` a `'RESUELTA'`, asignando `usuario_resolucion_id` y `fecha_resolucion = NOW()`, preservando intactos los datos de reconocimiento previo.
* **Cron Job Diario de Vencimientos (`@Cron('0 1 * * *', { timeZone: 'America/Argentina/Buenos_Aires' })`):**
  * Se ejecuta todos los días a las 01:00 AM (y puede dispararse manualmente por un Administrador/Responsable).
  * **Paso 1:** Busca lotes activos con `stock.cantidad > 0` y `fecha_vencimiento < CURRENT_DATE`. Inserta alertas `VENCIDO` (`severidad = 'CRITICA'`) y resuelve cualquier alerta previa `PROXIMO_VENCER` sobre ese lote/sector.
  * **Paso 2:** Busca lotes activos con `stock.cantidad > 0` y `CURRENT_DATE <= fecha_vencimiento <= CURRENT_DATE + dias_alerta_vencimiento`. Inserta alertas `PROXIMO_VENCER` (`severidad = 'MEDIA'` o `'ALTA'`).
  * **Paso 3:** Resuelve alertas `PROXIMO_VENCER` o `VENCIDO` de lotes cuyo stock en el sector haya llegado a `0` (por `EGRESO`, `DESCARTE` o `AJUSTE`).
  * Registra la ejecución en `auditoria_logs` con `usuario_id = NULL`, `accion = 'JOB_ALERTAS_VENCIMIENTO'`.

---

### 4.6 Reportes y Consultas Operativas (`reports`)

Todos los reportes soportan paginación JSON y parámetro `?format=csv|xlsx` para exportación:

1. **Stock Consolidado, por Sector y por Lote (`GET /api/v1/reportes/stock`):**
   * Agrupable por `producto`, `sector` o `lote`. Incluye estado derivado (`NORMAL`, `BAJO`, `NEGATIVO`) y días restantes al vencimiento.
2. **Historial de Movimientos y Trazabilidad por Lote (`GET /api/v1/reportes/movimientos`):**
   * Filtros por rango de fechas, `tipo_movimiento`, `producto_id`, `lote_id`, `sector_origen_id`, `sector_destino_id`, `usuario_id`.
3. **Consumos por Sector Clínico y Período (`GET /api/v1/reportes/consumos`):**
   * Agrega `movimiento_detalles` donde `tipos_movimiento.codigo = 'EGRESO'` (neto de devoluciones si aplica el filtro), agrupado por `sector_id` (los 7 sectores clínicos) y `producto_id` en el rango `[fecha_desde, fecha_hasta]`.
4. **Ingresos de Mercadería (`GET /api/v1/reportes/ingresos`):**
   * Listado detallado de movimientos tipo `INGRESO` con lotes incorporados y fechas de vencimiento.
5. **Próximos a Vencer y Vencidos (`GET /api/v1/reportes/vencimientos`):**
   * Lotes con existencia física (`cantidad > 0`) filtrados por estado `PROXIMO_VENCER` o `VENCIDO`.
6. **Saldos Negativos Pendientes de Regularización (`GET /api/v1/reportes/saldos-negativos`):**
   * Consulta sobre `stock WHERE cantidad < 0` cruzada con el último movimiento que originó el saldo bajo cero (`genero_stock_negativo = TRUE`).

---

## 5. Contrato de API REST (Endpoints Principales)

Todos los endpoints están prefijados con `/api/v1` y protegidos por `JwtAuthGuard` (excepto `/auth/login`).

| Método | Ruta | Permiso Requerido | Descripción |
| :--- | :--- | :--- | :--- |
| `POST` | `/auth/login` | Público | Autenticación y emisión de JWT. |
| `POST` | `/auth/change-password` | Autenticado | Cambio obligatorio/voluntario de contraseña. |
| `GET` | `/auth/me` | Autenticado | Perfil, rol, sector asignado y lista de permisos. |
| `GET/POST/PATCH` | `/usuarios` | `ADMIN_USUARIOS` | Gestión de usuarios, bloqueo y asignación de roles/sectores. |
| `GET` | `/sectores` | `CONSULTAR` | Listado de Farmacia Central y los 7 sectores clínicos. |
| `GET/POST/PATCH` | `/productos` | `CONSULTAR` / `CREAR_EDITAR` | Catálogo de productos y autocompletado. |
| `GET/POST` | `/lotes` | `CONSULTAR` / `CREAR_EDITAR` | Consulta de lotes por producto y estado FEFO. |
| `GET` | `/stock` | `CONSULTAR` | Consulta de existencias tridimensionales. |
| `POST` | `/movimientos` | `MOVER_STOCK` (+ específicos) | Ejecución transaccional de cualquiera de los 8 movimientos. |
| `POST` | `/movimientos/preview-fefo` | `CONSULTAR` | Simula qué lotes seleccionará FEFO antes de confirmar un egreso/reposición. |
| `GET` | `/movimientos` | `CONSULTAR` | Historial paginado de cabeceras y detalles. |
| `GET` | `/alertas` | `CONSULTAR` | Listado de alertas activas, reconocidas y resueltas. |
| `PATCH` | `/alertas/:id/reconocer` | `CONSULTAR` | Marca alerta como `RECONOCIDA` por el operador. |
| `PATCH` | `/alertas/:id/resolver` | `MOVER_STOCK` / `AJUSTAR_STOCK` | Cierra manualmente una alerta operativa. |
| `GET` | `/reportes/:tipo` | `CONSULTAR` | Ejecución y exportación de los 6 reportes operativos. |
| `GET` | `/auditoria` | `VER_AUDITORIA` | Consulta de bitácora inmutable con filtros y diff JSONB. |

### Ejemplo de Payload: `POST /api/v1/movimientos` (Reposición FEFO)
```json
{
  "tipo_codigo": "REPOSICION",
  "sector_origen_id": 1,
  "sector_destino_id": 6,
  "observaciones": "Reposición diaria solicitada por Enfermería UTI",
  "items": [
    {
      "producto_id": 12,
      "cantidad": 30
    },
    {
      "producto_id": 45,
      "lote_id": 88,
      "cantidad": 10
    }
  ]
}
```
*Nota:* Para `producto_id: 12` (sin `lote_id` especificado), el motor FEFO particiona automáticamente los `30` requeridos entre los lotes vigentes con vencimiento más próximo en `sector_origen_id: 1`, generando las líneas pareadas (`-1` en Farmacia Central, `+1` en UTI) para cada lote utilizado.

---

## 6. Manejo de Errores y Mapeo de Excepciones PostgreSQL

El filtro global `PostgresExceptionFilter` intercepta errores lanzados por los *constraints* y *triggers* de PostgreSQL 16+ (Prisma 8 propaga errores estructurados con el `ERRCODE` nativo de PG) y los traduce a respuestas HTTP estándar:

| Código PG | Origen en Base de Datos | HTTP Status | Código de Error API |
| :--- | :--- | :---: | :--- |
| `23505` | `uq_productos_codigo`, `uq_lotes_producto_numero`, `uq_stock_producto_sector_lote`, `uq_alertas_abiertas` | `409 Conflict` | `DUPLICATE_RESOURCE` |
| `23503` | `fk_stock_lote_producto`, `fk_detalles_lote_producto` (lote de otro producto) | `400 Bad Request` | `INVALID_BATCH_PRODUCT_RELATION` |
| `23514` | `chk_detalles_resultado`, `chk_productos_vencimiento_con_lote`, triggers de fraccionamiento/motivo | `422 Unprocessable Entity` | `BUSINESS_RULE_VIOLATION` |
| `23001` | `fn_bloquear_modificacion` (intento de `UPDATE`/`DELETE` en historial) o `fn_validar_inmutabilidad_trazabilidad_producto` | `409 Conflict` | `IMMUTABLE_RECORD_VIOLATION` |

---

## 7. Estrategia de Pruebas y Criterios de Validación

1. **Pruebas de Integridad de Base de Datos (SQL):** Ejecución obligatoria de `db/farmacia_mvp_tests_v2.sql` (casos de prueba positivos y negativos) en el pipeline CI/CD sobre PostgreSQL 16+ tras cada cambio de DDL y antes de ejecutar `prisma contract infer`.
2. **Pruebas Unitarias (Vitest):** Cobertura sobre el algoritmo de partición FEFO, cálculo de vigencias, validaciones de fraccionamiento (`Decimal`) y reglas de permisos por rol/sector.
3. **Pruebas E2E (Supertest + PostgreSQL Testcontainers):**
   * Simulación de concurrencia: 10 peticiones simultáneas de `EGRESO` sobre un mismo producto/lote verificando que el bloqueo `FOR UPDATE` impida saldos inconsistentes y respete `cantidad_resultante = cantidad_anterior + (signo * cantidad)`.
   * Ciclo completo de `INGRESO` $\rightarrow$ `REPOSICION` (FEFO) $\rightarrow$ `EGRESO` $\rightarrow$ `STOCK_NEGATIVO` $\rightarrow$ `REGULARIZACION` y verificación de cierre automático de alertas e inmutabilidad en `auditoria_logs`.