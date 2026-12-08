# Guía de Implementación Backend — Farmacia Clínica (MVP)

**Documento complementario de:** `specs/implementation-plan.md` (no lo reemplaza)
**Equipo:** Ignacio, Kevin y Rebeca
**Stack real verificado:** NestJS 12 · TypeScript 6 · Prisma ORM 8 (`@prisma/orm-postgres`, Database-First) · PostgreSQL 16+ · Vitest 5
**Fecha del relevamiento:** 2026-12-07

> **Cómo usar esta guía.** Primero leé la Parte 0 completa: ahí está el estado real del repositorio,
> las diferencias con el plan y los conceptos que vamos a usar en todas las fases. Después avanzá
> fase por fase, en el orden indicado. Cada tarea pendiente o parcialmente implementada tiene las
> secciones **A. Qué queremos lograr** a **J. Documentación y entrega**. Las tareas ya cerradas
> tienen un bloque de **verificación**, para que no las vuelvas a hacer y sepas qué controlar.

> **Regla de oro del proyecto.** El esquema SQL versionado (`db/*.sql`) es la única fuente de verdad.
> Prisma 8 se sincroniza con `npx prisma contract infer` y `npm run contract:emit`. **Nunca** se usan
> `prisma db push`, `prisma migrate dev`, `prisma db pull` ni `prisma generate`: el CLI de Prisma 8
> los rechaza con `CLI.V7_COMMAND` y, aunque no lo hiciera, sobrescribirían triggers y restricciones.

---

## Parte 0 — Relevamiento, reglas de trabajo y conceptos base

### 0.1 Qué se verificó realmente (evidencia)

El relevamiento se hizo **sin modificar código, archivos ni datos**. Se ejecutaron solo lecturas,
compilación sin emitir (`tsc --noEmit`), lint y tests. Esto es lo que se comprobó:

| Comprobación | Comando / método | Resultado |
| :--- | :--- | :--- |
| Repositorio limpio | `git status --short` | Sin cambios pendientes. Último commit: `9eb0b89 feat(infra): base de datos, prisma database-first e infraestructura base`. |
| Node.js | `node --version` | `v22.18.0` (cumple `^22.18`). |
| CLI de Prisma | `npx prisma --version` | `8.0.0-rc.40`. |
| Runtime Prisma | `package.json` | `@prisma/orm-postgres` `^8.0.0-rc.28`. |
| Base de datos | conexión de solo lectura a `farmacia_db` | 14 tablas en `public`, 8 sectores, 8 tipos de movimiento, 9 permisos, 4 roles, 0 productos. |
| Zona horaria | `current_setting('TimeZone')` | `America/Argentina/Buenos_Aires`. |
| Suite SQL | ejecución de `db/farmacia_mvp_tests_v2.sql` (termina en `ROLLBACK`) | **34/34 PASS, 0 FAIL**. La base quedó sin cambios. |
| TypeScript | `npx tsc --noEmit -p tsconfig.json` | Sin errores. |
| Lint | `npm run lint` | Sin errores. |
| Tests unitarios | `npm test` (Vitest) | 4 archivos, 14 tests, todos en verde. |

**Conclusión:** la infraestructura de F0 está operativa y la base desplegada cumple las reglas.
El código de negocio (auth, catálogo, stock, movimientos, alertas, reportes) **no existe todavía**.

### 0.2 Estado real tarea por tarea

| Tarea | Responsable según el plan | Estado en el plan | Estado real verificado | Qué falta concretamente |
| :--- | :--- | :--- | :--- | :--- |
| T0.1 | Fase 0 (Rebeca) | Completada | **Cumplida**: base desplegada y seeds cargados. | Nada. |
| T0.2 | Fase 0 (Rebeca) | Completada | **Cumplida**: `contract.prisma`, `contract.json` y `contract.d.ts` existen. | Nada; recordar el warning aceptado en U-08. |
| T0.3 | Rebeca (U-01) | Completada | **Cumplida**: timezone AR en la base. | Nada. |
| T0.4 | Rebeca | Completada | **Cumplida**: `main.ts` con prefijo, ValidationPipe, BigInt, Swagger y filtro PG. | Nada. |
| T0.5 | Rebeca | En progreso | **Parcial**: existen decoradores, tipos, utils, filtro, guards y validación de env. | Tests de `JwtAuthGuard` y de `env.validation`; la integración de guards es de T1.3. |
| T0.6 | Rebeca | Completada | **Cumplida**: contratos en `src/common/contracts/`. | Nada. |
| T0.7 | Ignacio | Pendiente | **La suite pasa 34/34** cuando se ejecuta. | Dejar evidencia formal y actualizar el plan (la ejecución formal es de Ignacio). |
| T1.1 | Kevin | Pendiente | No existe módulo `auth`. | Todo. |
| T1.2 | Kevin | Pendiente | No existe. | Todo. |
| T1.3 | Kevin | En progreso | **Parcial**: existen las 3 clases y tests de 2 de ellas. | Verificación JWT real, permisos desde `rol_permisos`, alcance de sector más completo y registro global. |
| T1.4 | Kevin | Pendiente | No existe. | Todo. |
| T1.5 | Kevin | Pendiente | No existe. | Todo. |
| T1.6 | Kevin | Pendiente | No existe. | Todo. |
| T1.7 | Ignacio | Pendiente | No existe. | Todo. |
| T1.8 | Ignacio | Pendiente | No existe. | Todo. |
| T1.9 | Ignacio | Pendiente | No existe (tampoco `src/common/interceptors/`). | Todo. |
| T1.10 | Rebeca | Pendiente | No existe. | Todo. |
| T1.11 | Rebeca | Pendiente | No existe. | Todo. |
| T2.1–T2.8 | Rebeca / Kevin / Ignacio | Pendientes | No existe `movements`. | Todo. |
| T3.1–T3.6 | Rebeca / Kevin / Ignacio | Pendientes | No existen `alerts` ni `reports`. | Todo. |
| T4.1–T4.5 | Los 3 | Pendientes | No hay suite de integración. | Todo. |

### 0.3 Diferencias entre el plan/documentación y el repositorio

Estas diferencias **no cambian la distribución de responsabilidades**. Son observaciones para que el
equipo las resuelva o las tenga en cuenta.

| ID | Diferencia detectada | Impacto | Qué hacer |
| :--- | :--- | :--- | :--- |
| **R-01** | El plan marca T0.7 como pendiente, pero la suite SQL pasa 34/34 en la base actual. | Bajo. | Ignacio ejecuta formalmente la suite, guarda el log y actualiza el estado del plan. No la reimplementen. |
| **R-02** | ~~`AGENTS.md` y la spec técnica hablaban de **Jest**, pero el repositorio usa **Vitest 5**~~ **Resuelto (2026-12-07):** documentación sincronizada con Vitest. | — | Usar Vitest en toda la guía: `vi.mock`, `vi.fn`, `describe/it/expect`. No instalar Jest. |
| **R-03** | `AGENTS.md` sugiere paquetes first-party de Nest; el plan fija JWT + Argon2id. | Bajo. | Mantener la decisión del plan (T1.1). No introducir otro mecanismo de autenticación. |
| **R-04** | Faltan dependencias que las tareas necesitan: `@nestjs/jwt`, `@nestjs/passport`, `passport`, `passport-jwt`, `argon2` (F1); `@nestjs/schedule` (F3); `exceljs` (F3). | Alto: sin ellas no compila. | Instalarlas en la tarea que las necesita (comandos en cada preparación). |
| **R-05** | El spec §4.4 dice insertar la cabecera en el paso 3 y calcular `genero_stock_negativo` antes del INSERT en el paso 6. Es contradictorio. | Alto: si se inserta primero, el trigger de inmutabilidad impide actualizar el flag. | Orden correcto: validar → bloquear stock y calcular saldos en memoria → insertar **una sola vez** la cabecera con el flag definitivo → insertar detalles → actualizar stock → alertas → auditoría. |
| **R-06** | BR-017 dice que DEVOLUCION va de un sector clínico al depósito, pero el trigger `fn_validar_cabecera_movimiento` prohíbe `sector_destino_id` cuando el tipo tiene `requiere_destino = FALSE` (DEVOLUCION, INGRESO, AJUSTE, DESCARTE, REGULARIZACION). | Alto: un INSERT con destino en la cabecera falla con `23514`. | El sector afectado por cada línea va en `movimiento_detalles.sector_id`. En la cabecera, `sector_origen_id` es el contexto administrativo y `sector_destino_id` solo se informa en TRANSFERENCIA y REPOSICION. Ver la matriz de F2. |
| **R-07** | El esquema no tiene tabla de refresh tokens, pero U-05 propone “refresh token con rotación”. | Medio: una rotación persistente exigiría DDL nuevo. | Decidir U-05 antes de T1.1. Opción sin DDL: access token 30 min y re-login (más seguro en terminales compartidas), o refresh JWT stateless sin revocación. Si se quiere rotación persistente, crear primero el DDL versionado y correr `contract infer` + `contract emit`. |
| **R-08** | `PrismaService` no expone `db`; los servicios probablemente importen `db` directamente. | Bajo/medio: afecta la forma de testear. | Para tests unitarios, `vi.mock('../../prisma/db')`. Si se prefiere inyección, agregar `readonly db = db` a `PrismaService` (mejora opcional, no obligatoria). |
| **R-09** | El `.env` agrega `options=-c timezone=America/Argentina/Buenos_Aires` además del timezone a nivel base. | Bajo. | Mantener el timezone de base como fuente de verdad (T0.3). No depender del connection string. |
| **R-10** | Versión del runtime (`rc.28`) distinta de la del CLI (`rc.40`). | Bajo. | Después de cada `contract emit`, revisar el diff de `contract.json`/`contract.d.ts`; si aparece ruido inesperado, avisar al equipo antes de commitear. |
| **R-11** | No existe el decorador `@Public()` ni un mecanismo para excluir `/auth/login` de la autenticación. | Medio. | Crearlo en T1.1/T1.3 dentro de `src/common/decorators/`. Es parte de la integración de guards, no una tecnología nueva. |
| **R-12** | Los rechazos de guards (401/403) ocurren **antes** de los interceptores, así que un `AuditInterceptor` no puede auditarlos. | Alto para BR-023 y T4.3. | El `AuditService` (T1.9, Ignacio) debe poder invocarse desde los guards (T1.3, Kevin) o desde un filtro global. Acordar esa interfaz en F1. |

### 0.4 Decisiones pendientes que bloquean o condicionan

| ID | Decisión | Estado | Recomendación para destrabar |
| :--- | :--- | :--- | :--- |
| **U-05** | Estrategia de sesión JWT | Pendiente | Cerrar antes de T1.1. Para terminales compartidas, la opción más simple y segura es access token de 30 min sin refresh (re-login). Si se necesita refresh, definir si es stateless o con tabla nueva (ver R-07). |
| **U-06** | ¿PDF en reportes? | Pendiente | El plan provisorio dice solo `csv|xlsx`. Implementar eso; PDF queda descartado salvo confirmación. |
| **U-07** | Convención de ramas/PR y revisor | Pendiente | Acordar una rama por fase/módulo y revisión cruzada obligatoria. No bloquea código. |
| **U-09** | Node `^22.18+` | Verificado en esta máquina (`v22.18.0`) | Cada integrante debe correr `node --version` antes de empezar. |

### 0.5 Conceptos que vamos a usar en todas las fases

#### a) Ciclo de vida de una petición en NestJS

El orden real es:

```text
Petición HTTP
  → Middleware
  → Guards            (¿puede entrar? 401 / 403)
  → Interceptors      (antes del handler; pueden transformar o medir)
  → Pipes             (validan y transforman DTOs)
  → Controller        (recibe la petición)
  → Service           (reglas de negocio y transacción)
  → Interceptors      (después del handler; acá se audita el éxito)
  → Exception Filters (si algo falló, traducen el error a HTTP)
Respuesta HTTP
```

Consecuencias prácticas:

- Un **guard** no puede ser auditado por un **interceptor**, porque corre antes. Por eso los 401/403
  se auditan desde el guard o desde un filtro global (R-12).
- Un **pipe** no debe contener reglas de negocio: solo valida forma y tipos. Las reglas van al service.
- Un **filtro** traduce errores; no decide reglas.
- Una **transacción** se abre en el service, nunca en el controller.

#### b) Prisma 8 Database-First: lo mínimo que hay que saber

En este proyecto **no** se escribe `schema.prisma` ni se genera un cliente con `prisma generate`.
El flujo es:

```text
db/farmacia_mvp.sql  (DDL + triggers + seeds)
        │
        ▼
npx prisma contract infer --output ./src/prisma/contract.prisma
        │
        ▼
npm run contract:emit   →  contract.json + contract.d.ts
        │
        ▼
src/prisma/db.ts  →  export const db = postgres({ contract, url })
```

Las dos superficies de consulta que vamos a usar:

| Superficie | Para qué | Ejemplo |
| :--- | :--- | :--- |
| `db.orm.public.<Modelo>` | Consultas declarativas simples: `where`, `orderBy`, `include`, `create`, `update`, `upsert`. | `await db.orm.public.Productos.where({ activo: true }).all()` |
| `db.sql.public.<tabla>` | `JOIN`, proyecciones calculadas, `FOR UPDATE`, `RETURNING`. Devuelve un *plan*. | `await db.query(db.sql.public.stock.select('id').forUpdate().build())` |
| `db.raw.sql\`...\`` | SQL completo que el builder no expresa (CTE, window functions, `ON CONFLICT` con índice parcial). | `` tx.raw.sql`SELECT ... FOR UPDATE`.returnsRow({...}).build() `` |

Reglas que evitan errores muy comunes:

1. En PostgreSQL, `db.orm` y `db.sql` se direccionan por **namespace**: `db.orm.public.Productos`, no
   `db.orm.Productos`.
2. `db.query(plan)` devuelve filas; `db.execute(plan)` devuelve `{ affectedRows }` y **nunca** filas.
3. Dentro de una transacción se usa **`tx`**, no `db`: `tx.orm`, `tx.sql`, `tx.raw`, `tx.query`,
   `tx.execute`. Si usás `db` adentro, la consulta queda fuera de la transacción.
4. Los modelos del contrato están en PascalCase y las tablas en snake_case: `MovimientoDetalles` ↔
   `movimiento_detalles`. Los campos también se mapean (`cantidadAnterior` ↔ `cantidad_anterior`).
5. `BigInt` se serializa a string globalmente en `main.ts`. No lo conviertas a `Number` a mano.
6. `NUMERIC(12,2)` se lee como **string decimal** (codec `pg/numeric`). No uses `Number` ni `parseFloat`
   para aritmética de stock: vas a perder exactitud.

#### c) Aritmética exacta con `NUMERIC(12,2)`

Todos los montos/cantidades del sistema tienen 2 decimales. La forma más simple y exacta de operar en
TypeScript sin dependencias nuevas es representar internamente **centésimas con `BigInt`**:

```ts
// "12.5"  → 1250n
// "0.25"  → 25n
// "-3.00" → -300n
export type Centesimas = bigint;

export function aCentesimas(valor: string | number): Centesimas {
  const texto = String(valor).trim();
  const negativo = texto.startsWith('-');
  const limpio = negativo ? texto.slice(1) : texto;
  const [entero = '0', decimal = ''] = limpio.split('.');
  const decimales = (decimal + '00').slice(0, 2);
  if (decimal.length > 2) {
    throw new Error(`Valor con más de 2 decimales: ${texto}`);
  }
  const total = BigInt(entero) * 100n + BigInt(decimales);
  return negativo ? -total : total;
}

export function aDecimal(valor: Centesimas): string {
  const negativo = valor < 0n;
  const abs = negativo ? -valor : valor;
  const entero = abs / 100n;
  const decimal = (abs % 100n).toString().padStart(2, '0');
  return `${negativo ? '-' : ''}${entero}.${decimal}`;
}

export const esEntero = (valor: Centesimas): boolean => valor % 100n === 0n;
```

Esto respeta `admite_fraccion = FALSE` (`cantidad % 1 == 0` ⇔ `esEntero(cantidad)`) y evita los
errores de `0.1 + 0.2 !== 0.3`. **No reemplaza el codec**: al leer de la base recibís un string; lo
convertís a centésimas para calcular y lo volvés a string para escribir.

#### d) Transacciones, concurrencia y `FOR UPDATE`

Una transacción ACID agrupa operaciones: o se confirman todas, o no se confirma ninguna. En el motor
de stock, además, necesitamos **serializar** el acceso a una fila de `stock` para que dos egresos
simultáneos no lean el mismo saldo y ambos descuenten (fenómeno llamado *lost update*).

El patrón es siempre el mismo:

```ts
await db.transaction(async (tx) => {
  // 1. Asegurar que la fila de stock exista (sin pisar la existente).
  // 2. Bloquearla con SELECT ... FOR UPDATE.
  // 3. Leer cantidad_anterior.
  // 4. Calcular cantidad_resultante.
  // 5. Insertar detalle + actualizar stock.
});
```

- `FOR UPDATE` deja la fila bloqueada hasta el `COMMIT` o `ROLLBACK`. La segunda transacción **espera**.
- Si dos transacciones bloquean varias filas en distinto orden, puede haber *deadlock*. Solución:
  bloquear siempre en el mismo orden (por `stock.id` ascendente).
- `INSERT ... ON CONFLICT (producto_id, sector_id, lote_id) DO NOTHING` evita duplicar la fila de stock
  cuando todavía no existe. El índice `uq_stock_producto_sector_lote` usa `NULLS NOT DISTINCT`, así que
  también funciona cuando `lote_id` es `NULL`.
- El bloqueo no reemplaza la validación de permisos: primero se valida, después se bloquea.

#### e) RBAC y alcance de sector

- **Autenticación**: ¿quién sos? Se resuelve con el JWT.
- **Autorización**: ¿podés hacer esta acción? Se resuelve con permisos (`rol_permisos`).
- **Alcance**: ¿sobre qué datos? Enfermería solo puede operar en su `sector_principal_id`.

Los 4 roles del seed y sus permisos reales son:

| Rol | Permisos |
| :--- | :--- |
| Administrador | `CONSULTAR`, `ADMIN_USUARIOS`, `VER_AUDITORIA` |
| Responsable de Farmacia | Todos menos `ADMIN_USUARIOS` |
| Personal de Farmacia | `CONSULTAR`, `CREAR_EDITAR`, `MOVER_STOCK` |
| Enfermería de Sector | `CONSULTAR`, `MOVER_STOCK`, `SOLICITAR_REPOSICION` |

> Ojo: el Administrador **no** tiene `MOVER_STOCK` en el seed. No es un error; es una decisión de
> segregación de funciones. No la “arreglen” agregando permisos sin hablarlo con el equipo.

#### f) Auditoría

`auditoria_logs` es **append-only** (un trigger bloquea `UPDATE`, `DELETE` y `TRUNCATE`). Por lo tanto:

- Se inserta un registro nuevo por cada operación relevante.
- Nunca se actualiza un log.
- `resultado` solo admite `EXITO`, `RECHAZADO` o `ERROR`.
- `usuario_id` puede ser `NULL` en acciones del sistema (cron) o en un login fallido; en ese caso se
  usa `username_intentado`.
- `entidad_id` es texto: para claves compuestas se usa algo como `rol_id:2,permiso_id:5`.
- `estado_anterior` y `estado_posterior` son `JSONB`. **Nunca** guardar contraseñas ni hashes.

#### g) Zona horaria

La base opera en `America/Argentina/Buenos_Aires`. Para cálculos de vigencia usamos
`CURRENT_DATE` en SQL y las utilidades de `src/common/utils/date-ar.util.ts` en TypeScript. No usen
`new Date().toISOString().slice(0, 10)` para “hoy”: eso devuelve UTC y puede adelantar un día.

#### h) Tests con Vitest

- Los tests unitarios viven al lado del código: `*.spec.ts` dentro de `src/`.
- Los e2e viven en `test/` con sufijo `.e2e-spec.ts`.
- Para mockear la base: `vi.mock('../../prisma/db', () => ({ db: { ... } }))`.
- Para mockear servicios: `{ provide: X, useValue: { metodo: vi.fn() } }`.
- Comandos: `npm test`, `npm run test:watch`, `npm run test:e2e`, `npm run test:cov`.

#### i) Definición de terminado (DoD) para cada tarea

Una tarea se considera terminada solo si:

1. El código compila: `npx tsc --noEmit -p tsconfig.json`.
2. El lint pasa: `npm run lint`.
3. Los tests pasan: `npm test` (y `npm run test:e2e` si aplica).
4. Los endpoints nuevos aparecen en Swagger (`/api/docs`) con DTOs y códigos de respuesta.
5. Las operaciones relevantes dejan auditoría.
6. El commit sigue Conventional Commits con scope del módulo.
7. Si se tocó el contrato: se corrieron `contract infer` y `contract emit`, y se commitearon
   `contract.prisma`, `contract.json` y `contract.d.ts` juntos.
8. Si se tocó el DDL: primero se actualizó `db/*.sql` y se volvió a correr la suite SQL.

### 0.6 Orden de ejecución recomendado

```text
Semana 1  F0: T0.5 (Rebeca) y T0.7 (Ignacio) en paralelo.
          Cierre de U-05 y U-09 por los tres.

Semana 2  F1 en tres bloques paralelos:
          Kevin   → T1.1 → T1.2 → T1.3 → T1.4 → T1.5 → T1.6
          Ignacio → T1.7 → T1.8 → T1.9
          Rebeca  → T1.10 → T1.11  (desbloquean F2)

Semana 3  F2: T2.1 → T2.2 → T2.3 → T2.4 → T2.5 → T2.6 → T2.7 → T2.8
          (Rebeca motor; Kevin FEFO; Ignacio lotes y auditoría de rechazos)

Semana 4  F3: T3.1 → T3.2 → T3.3 → T3.4 → T3.5 → T3.6
          (Rebeca alertas/reportes; Kevin consultas; Ignacio auditoría)

Semana 5  F4: T4.1 → T4.2 → T4.3 → T4.4 → T4.5
```

**Regla de avance:** no se pasa a la fase siguiente si `npm run lint`, `npx tsc --noEmit` y
`npm test` no están en verde, o si el criterio de aceptación de la fase no se cumple.

---

## Fase 0 — Cimientos, Base de Datos e Infraestructura Base

**Objetivo:** dejar operativo PostgreSQL 16+ con todas sus reglas y triggers validados, y el esqueleto
modular de NestJS conectado por Prisma 8 Database-First.

**Condiciones previas:** Node `^22.18+` (U-09) y base `farmacia_db` accesible.

**Criterio de aceptación de la fase:** base levantada, suite SQL aprobada y aplicación NestJS
iniciando sin errores con Swagger accesible.

**Estado de la fase:** T0.1, T0.2, T0.3, T0.4 y T0.6 están cumplidas. Quedan T0.5 (parcial) y T0.7
(ejecución formal pendiente, aunque la suite ya pasa en esta máquina).

### T0.1 — Despliegue de `farmacia_mvp.sql` + seeds

**Responsable:** Fase 0 (Rebeca como responsable principal de la fase; el plan no asigna una persona
distinta para esta tarea). **Estado verificado: cumplida.**

**Verificación realizada**

- `farmacia_db` existe y responde.
- Hay 14 tablas en `public` (las 14 del modelo).
- Seeds: 8 sectores (1 depósito + 7 clínicos), 8 tipos de movimiento, 9 permisos, 4 roles.
- Timezone de sesión: `America/Argentina/Buenos_Aires`.
- `productos` está vacía (correcto: todavía no hay catálogo cargado).

**Qué controlar si alguien reinstala el entorno**

1. Crear la base: `createdb farmacia_db` (o desde pgAdmin).
2. Ejecutar `db/farmacia_mvp.sql` completo, en orden. El archivo hace `BEGIN`/`COMMIT` y aplica
   `ALTER DATABASE ... SET timezone` (debe ejecutarse fuera de una transacción).
3. Ejecutar `db/seed.sql` (es idempotente por `ON CONFLICT`).
4. Verificar con:

```sql
SELECT current_database(), current_setting('TimeZone');
SELECT count(*) FROM information_schema.tables WHERE table_schema = 'public'; -- 14
SELECT count(*) FROM sectores;            -- 8
SELECT count(*) FROM tipos_movimiento;    -- 8
SELECT count(*) FROM permisos;            -- 9
SELECT count(*) FROM roles;               -- 4
```

**Errores frecuentes**

- Ejecutar el `ALTER DATABASE` dentro de una transacción: PostgreSQL lo rechaza.
- Ejecutar el SQL contra otra base: el `ALTER DATABASE farmacia_db` falla o cambia la base equivocada.
- Olvidar el seed: los endpoints de auth y movimientos fallan por falta de roles/permisos/tipos.

### T0.2 — Inferencia y emisión del contrato Prisma 8

**Responsable:** Fase 0 (Rebeca). **Estado verificado: cumplida.**

**Verificación realizada**

- `src/prisma/contract.prisma` declara los 14 modelos.
- `src/prisma/contract.json` y `src/prisma/contract.d.ts` existen y están versionados.
- `src/prisma/db.ts` instancia `postgres({ contract, url })`.

**Comando de re-sincronización (solo si cambia el DDL)**

```powershell
npx prisma contract infer --output ./src/prisma/contract.prisma
npm run contract:emit
npx tsc --noEmit -p tsconfig.json
```

**Qué revisar después de emitir**

- Que el diff de `contract.prisma` refleje **solo** el cambio esperado.
- Que `contract.json` y `contract.d.ts` se hayan actualizado juntos.
- El warning `PN_EXACT_NAME_BODY_COMPARISON` es esperado y aceptado (U-08). No migrar los `map:` a
  `name:` por este warning.

**Errores frecuentes**

- Usar `prisma db pull` o `prisma generate` (Prisma 7): el CLI responde `CLI.V7_COMMAND`.
- Editar `contract.json` o `contract.d.ts` a mano: se sobrescriben en el próximo `emit`.
- Cambiar la base con `prisma db update`: prohibido por el plan; el DDL va en `db/*.sql`.

### T0.3 — Zona horaria institucional

**Responsable:** Rebeca (U-01). **Estado verificado: cumplida.**

La base responde `America/Argentina/Buenos_Aires`. Se persiste con:

```sql
ALTER DATABASE farmacia_db SET timezone TO 'America/Argentina/Buenos_Aires';
```

**Qué controlar**

- Que `db/farmacia_mvp.sql` conserve esa línea.
- Que ninguna consulta de vigencia use la zona del proceso Node. Usar `CURRENT_DATE` o
  `date-ar.util.ts`.

### T0.4 — Configuración global de `main.ts`

**Responsable:** Rebeca. **Estado verificado: cumplida.**

**Qué hay implementado**

- Prefijo global `api/v1`.
- `ValidationPipe` con `whitelist`, `forbidNonWhitelisted` y `transform`.
- `BigInt.prototype.toJSON` → string.
- Swagger en `/api/docs` con `addBearerAuth()`.
- `PostgresExceptionFilter` global.
- `enableShutdownHooks()`.

**Verificación rápida**

```powershell
npm run start:dev
# Abrir http://localhost:3000/api/docs
# GET http://localhost:3000/api/v1 → debe responder el AppController
```

**Mapeo de errores PostgreSQL que ya funciona**

| SQLSTATE | HTTP | Código API |
| :--- | :--- | :--- |
| `23505` | 409 | `DUPLICATE_RESOURCE` |
| `23503` | 400 | `INVALID_BATCH_PRODUCT_RELATION` |
| `23514` | 422 | `BUSINESS_RULE_VIOLATION` |
| `23001` | 409 | `IMMUTABLE_RECORD_VIOLATION` |

### T0.5 — Estructura base `src/common` + validación de entorno

**Responsable:** Rebeca.
**Estado:** **Parcialmente implementada.** Ya existen:

```text
src/common/decorators/current-user.decorator.ts
src/common/decorators/require-permissions.decorator.ts
src/common/decorators/audit-action.decorator.ts
src/common/filters/postgres-exception.filter.ts
src/common/guards/jwt-auth.guard.ts
src/common/guards/permissions.guard.ts        (+ spec)
src/common/guards/sector-scope.guard.ts       (+ spec)
src/common/types/auth-user.ts
src/common/utils/date-ar.util.ts              (+ spec)
src/common/contracts/*                        (T0.6)
src/config/env.validation.ts
```

#### A. ¿Qué queremos lograr?

Cerrar la base transversal con **cobertura de tests** suficiente para que los guards y la validación
de entorno no se rompan cuando F1 los empiece a usar. No se trata de agregar funcionalidad nueva, sino
de asegurar lo que ya existe y dejar explícito qué parte se completa en T1.3.

#### B. ¿Por qué necesitamos hacerlo?

`JwtAuthGuard` y `env.validation.ts` son puntos de entrada de **todas** las peticiones. Un error ahí
no rompe un endpoint: rompe la aplicación entera o deja pasar peticiones sin autenticar. Además, el
equipo necesita una red de seguridad antes de tocar los guards en T1.3.

#### C. Conceptos que debemos conocer

- **Guard**: clase con `canActivate(context)`. Devuelve `true` para permitir o lanza una excepción
  (`UnauthorizedException`, `ForbiddenException`) para rechazar. Se ejecuta antes del controller.
- **`ExecutionContext`**: objeto que da acceso al handler, la clase y la request HTTP. En los tests se
  puede simular con un objeto mínimo, como ya hacen `permissions.guard.spec.ts` y
  `sector-scope.guard.spec.ts`.
- **Validación de entorno**: `ConfigModule.forRoot({ validate })` llama a `validateEnv` al arrancar.
  Si devuelve un objeto, ese objeto queda como configuración validada; si lanza, la app no arranca.
- **Test unitario de un guard**: no hace falta levantar Nest ni la base; se construye el guard con sus
  dependencias simuladas y se le pasa un `ExecutionContext` falso.

#### D. Preparación

- T0.4 y T0.6 terminadas (lo están).
- Leer `src/common/guards/permissions.guard.spec.ts` y `src/common/guards/sector-scope.guard.spec.ts`
  para copiar el estilo.
- Confirmar que `npm test` pasa antes de empezar (hoy: 4 archivos, 14 tests).
- **No** instalar dependencias nuevas en esta tarea.

#### E. Implementación paso a paso

**Paso 1 — Test de `JwtAuthGuard`**

- **Qué hacer:** crear `src/common/guards/jwt-auth.guard.spec.ts`.
- **Dónde:** al lado del guard.
- **Por qué:** hoy el guard solo verifica que `request.user` exista. Es el contrato que usan todos los
  endpoints protegidos; si alguien lo cambia sin test, la autenticación puede quedar abierta.
- **Cómo:** usar el mismo helper `ctx()` de los otros specs.

```ts
import { UnauthorizedException } from '@nestjs/common';
import type { ExecutionContext } from '@nestjs/common';
import type { AuthUser } from '../types/auth-user';
import { JwtAuthGuard } from './jwt-auth.guard';

function ctx(user: AuthUser | undefined): ExecutionContext {
  return {
    switchToHttp: () => ({ getRequest: () => ({ user }) }),
  } as unknown as ExecutionContext;
}

const usuario: AuthUser = {
  id: 7,
  username: 'enf.uti',
  rol: 'Enfermería de Sector',
  permisos: ['CONSULTAR', 'MOVER_STOCK'],
  sectorPrincipalId: 6,
  debeCambiarPassword: false,
};

describe('JwtAuthGuard', () => {
  it('permite cuando la request ya tiene usuario autenticado', () => {
    expect(new JwtAuthGuard().canActivate(ctx(usuario))).toBe(true);
  });

  it('rechaza con 401 cuando no hay usuario', () => {
    expect(() => new JwtAuthGuard().canActivate(ctx(undefined))).toThrow(
      UnauthorizedException,
    );
  });
});
```

- **Resultado esperado:** `npm test -- jwt-auth` pasa en verde.

> **Nota:** en T1.3 este guard va a cambiar para verificar el JWT de verdad. El test se mantiene:
> sigue exigiendo que sin usuario se responda 401. Si el guard pasa a extender `AuthGuard('jwt')`,
> el test se adapta en T1.3, no se borra.

**Paso 2 — Test de `validateEnv`**

- **Qué hacer:** crear `src/config/env.validation.spec.ts`.
- **Dónde:** al lado de `env.validation.ts`.
- **Por qué:** si `DATABASE_URL` falta, la app debe fallar al arrancar con un mensaje claro, no con un
  error críptico de conexión más tarde.
- **Cómo:** probar cuatro casos: válido, sin `DATABASE_URL`, `PORT` inválido y `PORT` por defecto.

```ts
import { validateEnv } from './env.validation';

describe('validateEnv', () => {
  it('acepta una configuración mínima y aplica PORT por defecto', () => {
    const env = validateEnv({ DATABASE_URL: 'postgresql://x:y@localhost:5432/db' });
    expect(env.DATABASE_URL).toContain('postgresql://');
    expect(env.PORT).toBe(3000);
    expect(env.NODE_ENV).toBe('development');
  });

  it('acepta PORT y NODE_ENV explícitos', () => {
    const env = validateEnv({
      DATABASE_URL: 'postgresql://x:y@localhost:5432/db',
      PORT: '4000',
      NODE_ENV: 'test',
    });
    expect(env.PORT).toBe(4000);
    expect(env.NODE_ENV).toBe('test');
  });

  it('rechaza si falta DATABASE_URL', () => {
    expect(() => validateEnv({})).toThrow(/DATABASE_URL/);
  });

  it('rechaza un PORT fuera de rango', () => {
    expect(() =>
      validateEnv({
        DATABASE_URL: 'postgresql://x:y@localhost:5432/db',
        PORT: '70000',
      }),
    ).toThrow(/PORT/);
  });
});
```

- **Resultado esperado:** los 4 tests pasan.

**Paso 3 — Documentar el límite de T0.5**

- **Qué hacer:** agregar un comentario breve en `src/common/README` no es necesario; alcanza con
  actualizar el estado del plan en el commit.
- **Por qué:** la frase “falta la integración de los guards en los módulos de dominio” del plan
  corresponde a T1.3 (Kevin) y a los endpoints de cada módulo. Si se intenta “integrar” guards antes
  de que existan módulos, no hay dónde hacerlo.
- **Resultado esperado:** T0.5 se cierra con cobertura de tests; la integración queda trazada en T1.3.

#### F. Pruebas

```powershell
npx tsc --noEmit -p tsconfig.json
npm run lint
npm test
npm run test:cov
```

- Esperado: 6 archivos de test (los 4 actuales + 2 nuevos), todos en verde.
- Revisar en el reporte de cobertura que `jwt-auth.guard.ts` y `env.validation.ts` tengan cobertura.

#### G. Criterios de aceptación

1. Existe `src/common/guards/jwt-auth.guard.spec.ts` y prueba el caso 401 y el caso permitido.
2. Existe `src/config/env.validation.spec.ts` y prueba configuración válida, falta de `DATABASE_URL`,
   `PORT` inválido y `PORT` por defecto.
3. `npm test` pasa completo.
4. `npx tsc --noEmit` y `npm run lint` pasan.
5. No se agregaron dependencias ni se modificó el comportamiento existente.
6. El commit actualiza el estado de T0.5 en `specs/implementation-plan.md` y deja constancia de que la
   integración de guards se completa en T1.3.

#### H. Errores frecuentes

- **Testear el guard con Nest completo.** No hace falta; es lento y acopla el test a la base.
- **Mockear `getRequest` sin `user`.** El guard lanza `TypeError` en vez de `UnauthorizedException`.
  Devolver siempre `{ user: undefined }` cuando no hay usuario.
- **Importar `AuthUser` como valor.** Es una interfaz: usar `import type`.
- **Probar `validateEnv` con `PORT: 0`.** `PORT=0` es inválido según la implementación actual
  (`port <= 0`); usar `70000` o `'abc'` para el caso inválido.

#### I. Resultado final

La base transversal queda cubierta por tests. `JwtAuthGuard` y `validateEnv` no pueden romperse en
silencio. Queda claro que la aplicación de guards a endpoints es parte de T1.3 y de cada módulo.

#### J. Documentación y entrega

- Actualizar en `specs/implementation-plan.md` el estado de T0.5 a “Completada” con la nota de que la
  integración se completa en T1.3.
- Commit sugerido: `test(common): cubrir JwtAuthGuard y validación de entorno (T0.5)`.

### T0.6 — Contratos compartidos entre módulos

**Responsable:** Rebeca. **Estado verificado: cumplida.**

**Qué existe y cómo se usa**

| Archivo | Contenido | Quién lo usa |
| :--- | :--- | :--- |
| `movement-context.ts` | `MovementContext { tx, usuario, ipOrigen }` | Motor de movimientos (T2.x), alertas (T3.1), auditoría (T2.7). |
| `prisma-transaction.ts` | `PrismaTransaction = PostgresTransactionContext<Contract>` | Todos los servicios que reciben una transacción. |
| `stock-evaluation-event.ts` | `StockEvaluationEvent` con `movimientoId`, `productoId`, `sectorId`, `loteId`, cantidades, `stockTotal`, `umbralMinimo` | `AlertEvaluatorService` (T1.11/T3.1) y motor (T2.3). |
| `pagination.dto.ts` | `PaginationQueryDto` (page 1, limit 20, máximo 100) y `PaginatedResponse<T>` | Todos los listados. |

**Qué controlar antes de F1**

- Que los tipos sigan compilando después de cada `contract emit` (`npx tsc --noEmit`).
- Que ningún módulo redeclare estos tipos por su cuenta. Si falta un campo, se extiende el contrato
  compartido en `src/common/contracts/`, no se crea un tipo paralelo.

### T0.7 — Ejecutar y aprobar `db/farmacia_mvp_tests_v2.sql`

**Responsable:** Ignacio.
**Estado:** el plan lo marca **Pendiente**, pero durante este relevamiento la suite se ejecutó y pasó
**34/34** (con `ROLLBACK`, sin dejar datos). La tarea sigue siendo de Ignacio: falta la ejecución
formal, la evidencia y la actualización del plan.

#### A. ¿Qué queremos lograr?

Demostrar que el DDL desplegado realmente **hace cumplir** las reglas: restricciones `CHECK`, claves
únicas con `NULLS NOT DISTINCT`, claves foráneas compuestas lote-producto, triggers de inmutabilidad,
validación de cabecera/detalle y el índice parcial de alertas. No alcanza con que las tablas existan.

#### B. ¿Por qué necesitamos hacerlo?

Todo el código de F1–F4 se apoya en que la base rechace lo inválido. Si un trigger no está, el motor
de movimientos podría aceptar un lote vencido, un fraccionamiento prohibido o un stock negativo sin
permiso. Es el único bloqueo que queda para cerrar F0 y el insumo de T4.1.

#### C. Conceptos que debemos conocer

- **Suite SQL autocontenida**: un bloque `DO $$ ... $$` con 34 casos dentro de `BEGIN ... ROLLBACK`.
  Los casos negativos esperan una excepción (`unique_violation`, `check_violation`,
  `restrict_violation`); si no se lanza, el propio test lanza `FAIL`.
- **`RAISE NOTICE`**: mensajes que el cliente recibe como notificaciones. Sirven como salida de test.
- **`ROLLBACK` final**: la suite crea productos, lotes, movimientos y alertas de prueba, y al final
  revierte todo. Por eso se puede ejecutar sobre una base de desarrollo sin “ensuciarla”.
- **`ON_ERROR_STOP`**: en `psql`, corta la ejecución ante el primer error. En un runner propio hay que
  capturar la excepción y hacer `ROLLBACK`.

#### D. Preparación

- T0.1, T0.2 y T0.3 terminadas.
- Base `farmacia_db` accesible.
- El archivo correcto es `db/farmacia_mvp_tests_v2.sql` (U-02 resuelto).
- **En esta máquina no hay `psql` instalado.** Por eso la guía ofrece dos caminos: `psql` si está
  disponible, o un runner con Node + `pg` (ya es dependencia del proyecto).

#### E. Implementación paso a paso

**Paso 1 — Ejecutar con `psql` (si está instalado)**

```powershell
psql -v ON_ERROR_STOP=1 -d farmacia_db -f db/farmacia_mvp_tests_v2.sql
```

- **Resultado esperado:** 34 líneas `PASS [NN/34]` y el mensaje
  `RESULTADO FINAL: 34 / 34 CASOS DE PRUEBA SUPERADOS EXITOSAMENTE`.
- Si aparece un `FAIL`, el mensaje indica el caso y la regla. No seguir hasta corregir el DDL.

**Paso 2 — Ejecutar con Node + `pg` (recomendado en este entorno)**

- **Qué hacer:** crear `scripts/run-sql-tests.cjs` en el repositorio (carpeta nueva `scripts/`).
- **Por qué:** permite ejecutar la suite en Windows sin `psql` y deja el comando versionado.
- **Cómo:** el script lee el archivo, se conecta con `DATABASE_URL`, escucha los `NOTICE` y ejecuta el
  contenido completo. La suite ya trae `BEGIN`/`ROLLBACK`.

```js
// scripts/run-sql-tests.cjs
const fs = require('node:fs');
const path = require('node:path');
require('dotenv').config();
const { Client } = require('pg');

const archivo = path.join(__dirname, '..', 'db', 'farmacia_mvp_tests_v2.sql');
const sql = fs.readFileSync(archivo, 'utf8');

async function main() {
  const client = new Client({ connectionString: process.env.DATABASE_URL });
  const notices = [];
  client.on('notice', (n) => {
    notices.push(n.message);
    console.log(n.message);
  });

  await client.connect();
  try {
    await client.query(sql);
    const fails = notices.filter((m) => m.startsWith('FAIL'));
    const passes = notices.filter((m) => m.startsWith('PASS'));
    console.log(`\nPASS: ${passes.length} | FAIL: ${fails.length}`);
    if (fails.length > 0) process.exitCode = 1;
  } catch (error) {
    console.error('La suite abortó:', error.message);
    process.exitCode = 1;
  } finally {
    await client.end();
  }
}

main();
```

- **Dónde:** `scripts/run-sql-tests.cjs`.
- **Por qué `cjs`:** el proyecto es CommonJS (`tsconfig.module = commonjs`) y `require` funciona sin
  configuración extra.
- **Resultado esperado:** mismos 34 `PASS` y código de salida 0.

**Paso 3 — Agregar el comando al `package.json` (opcional pero recomendado)**

```json
"db:test": "node scripts/run-sql-tests.cjs"
```

- **Por qué:** cualquier integrante puede correr la suite sin recordar la ruta.
- **Resultado esperado:** `npm run db:test` termina con `PASS: 34 | FAIL: 0`.

**Paso 4 — Guardar evidencia**

- Copiar la salida completa a `docs/evidencias/T0.7-suite-sql.txt` (o al canal del equipo).
- Anotar fecha, base, versión de PostgreSQL y commit usado.
- **Resultado esperado:** evidencia reproducible para T4.1.

#### F. Pruebas

1. **Camino feliz:** ejecutar la suite completa. Deben aparecer 34 PASS y 0 FAIL.
2. **Verificar que no deja datos:** antes y después, contar:

```sql
SELECT count(*) FROM productos;
SELECT count(*) FROM movimientos;
SELECT count(*) FROM alertas;
```

Los tres contadores deben ser iguales antes y después (la suite hace `ROLLBACK`).

3. **Probar que la suite detecta un problema (opcional, en una base descartable):** quitar
   temporalmente un trigger en una copia y confirmar que el caso correspondiente falla. **No hacerlo en
   `farmacia_db`.**

#### G. Criterios de aceptación

1. La suite se ejecuta sin abortar y reporta `34 / 34`.
2. No hay ningún `FAIL`.
3. Los conteos de `productos`, `movimientos` y `alertas` no cambian.
4. La evidencia queda guardada y referenciada en el plan.
5. El plan actualiza T0.7 a “Completada”.

#### H. Errores frecuentes

- **Ejecutar el archivo contra otra base.** El script usa `DATABASE_URL`; verificar que apunte a
  `farmacia_db`.
- **Cortar la conexión antes del `ROLLBACK`.** El script espera `client.query(sql)` completo; no
  cerrar el cliente antes.
- **No escuchar los `notice`.** `pg` los emite como evento; si no se escuchan, no se ve el resultado.
- **Interpretar un `FAIL` como error del test.** Un `FAIL` significa que la base permitió algo que
  debía rechazar: el problema está en el DDL, no en la suite.
- **Ejecutar la suite dentro de una transacción propia.** La suite ya abre y cierra la suya.

#### I. Resultado final

F0 queda cerrada: la base no solo existe, sino que **demuestra** que enforcea las reglas. Ignacio deja
la evidencia y actualiza el plan. T4.1 podrá reutilizar el mismo comando como regresión.

#### J. Documentación y entrega

- `scripts/run-sql-tests.cjs` (si se adoptó).
- `package.json` con `db:test` (opcional).
- `docs/evidencias/T0.7-suite-sql.txt`.
- `specs/implementation-plan.md`: T0.7 → Completada, con fecha y resultado.
- Commit sugerido: `test(db): ejecutar suite SQL 34/34 y dejar evidencia (T0.7)`.

### Cierre de Fase 0

Se puede avanzar a F1 cuando:

- T0.5 está cerrada con sus tests.
- T0.7 está ejecutada formalmente y con evidencia.
- `npm run lint`, `npx tsc --noEmit` y `npm test` están en verde.
- La app arranca y Swagger responde en `/api/docs`.

---

## Fase 1 — Seguridad (RBAC), Catálogo Maestro y Gestión de Stock/FEFO

**Objetivo:** autenticación segura en terminales compartidas, administración de maestros (productos,
categorías, lotes, sectores) y consulta de existencias con algoritmo FEFO.

**Depende de:** F0 (T0.4, T0.5, T0.6, T0.7) y de cerrar U-05.

**Criterio de aceptación de la fase:** usuarios autenticados según los 4 roles, gestión de
productos/lotes respetando trazabilidad, consulta de stock tridimensional y previsualización FEFO sin
errores.

### Cómo se organiza F1

F1 tiene tres bloques que pueden avanzar en paralelo, cada uno con su responsable:

| Bloque | Responsable | Tareas | Puede empezar cuando... |
| :--- | :--- | :--- | :--- |
| Seguridad y stock | **Kevin** | T1.1 → T1.2 → T1.3 → T1.4 → T1.5 → T1.6 | T0.5 cerrada y U-05 decidida. |
| Catálogo, lotes y auditoría | **Ignacio** | T1.7 → T1.8 → T1.9 | T0.4 y T0.6 listos. T1.7 y T1.8 necesitan permisos de T1.3 para proteger endpoints; pueden desarrollar el service antes y conectar el guard después. |
| Contratos y utilidades | **Rebeca** | T1.10 → T1.11 | T0.6 listo. Son la base de F2, conviene hacerlas primero. |

**Acuerdos transversales de F1 (leer antes de escribir código):**

1. **Forma de `AuthUser`** (ya existe en `src/common/types/auth-user.ts`):
   `{ id, username, rol, permisos, sectorPrincipalId, debeCambiarPassword }`.
   `rol` es el **nombre** del rol (`Roles.nombre`), no el id. `permisos` es un array de códigos.
2. **`req.user`** siempre tiene esa forma. Los guards no vuelven a consultar la base: la estrategia JWT
   carga el usuario y sus permisos una vez por request.
3. **Errores HTTP**: 400 para payload inválido, 401 para no autenticado, 403 para sin permiso o fuera
   de alcance, 409 para duplicados/inmutabilidad, 422 para regla de negocio, 423 para cuenta bloqueada.
4. **Auditoría**: las operaciones de escritura y los rechazos de seguridad deben auditarse. El
   `AuditService` lo implementa Ignacio en T1.9; Kevin lo consume desde T1.3. Para no bloquearse, la
   interfaz se acuerda al inicio de F1 (ver T1.9).
5. **DTOs**: se validan con `class-validator` y se documentan con `@ApiProperty`/`@ApiPropertyOptional`.
   El `ValidationPipe` global ya tiene `whitelist` y `forbidNonWhitelisted`: cualquier campo extra
   devuelve 400.
6. **Dinero/cantidades**: se leen como string decimal. Nunca `Number` para calcular stock.
7. **Tests**: unitarios con Vitest al lado del archivo. Para la base, `vi.mock('../../prisma/db')`.

---

### T1.1 — `POST /auth/login`

**Responsable:** Kevin.
**Estado:** Pendiente. No existe el módulo `auth`.

#### A. ¿Qué queremos lograr?

Que un usuario pueda iniciar sesión con `username` y contraseña, reciba un token JWT para usar el
resto de la API y, si es su primer ingreso, el sistema le indique que debe cambiar la contraseña.
Además, que la cuenta se bloquee temporalmente tras 5 intentos fallidos.

#### B. ¿Por qué necesitamos hacerlo?

Es la puerta de entrada de todo el sistema. Sin login no hay `req.user`, y sin `req.user` los guards de
T1.3 no pueden autorizar nada. Un login mal implementado permite enumerar usuarios, fuerza bruta o
sesiones eternas en terminales compartidas.

#### C. Conceptos que debemos conocer

- **Hash Argon2id**: las contraseñas nunca se guardan en texto plano. `argon2.hash(password)` genera un
  hash con salt incorporado; `argon2.verify(hash, password)` compara sin exponer la contraseña. Es
  resistente a fuerza bruta por CPU/memoria.
- **JWT (JSON Web Token)**: un token firmado con un secreto. Contiene un *payload* (datos) y una firma.
  El servidor no guarda sesión: valida la firma en cada request. **No** se debe poner información
  sensible en el payload (es legible, no está cifrado).
- **`401 Unauthorized` vs `423 Locked`**: 401 es “credenciales inválidas o faltantes”; 423 es “la cuenta
  está bloqueada temporalmente”.
- **Enumeración de usuarios**: si el sistema responde distinto cuando el usuario no existe, un atacante
  puede descubrir qué usernames son válidos. Por eso el mensaje de error es siempre el mismo y, si el
  usuario no existe, igual se ejecuta una verificación de hash “dummy” para igualar tiempos.
- **Transacción para los intentos**: leer `intentos_fallidos`, incrementarlo y bloquear debe ser
  atómico. Si dos intentos fallidos llegan a la vez, sin transacción se puede perder uno.

#### D. Preparación

- T0.4 y T0.5 terminadas.
- **U-05 decidida.** Mientras no se decida, se puede usar el provisorio: access token de 30 minutos.
  Si se elige refresh, definir si es stateless o con tabla nueva (R-07).
- Instalar dependencias:

```powershell
npm install @nestjs/jwt @nestjs/passport passport passport-jwt argon2
npm install --save-dev @types/passport-jwt
```

- Agregar a `.env` y `.env.example`:

```env
JWT_SECRET="cambiar-por-un-secreto-largo-y-aleatorio"
JWT_EXPIRES_IN_SECONDS=1800
```

- Extender `src/config/env.validation.ts` (coordinado con Rebeca, dueña del archivo) para exigir
  `JWT_SECRET` y aceptar `JWT_EXPIRES_IN_SECONDS` numérico. Sin secreto, la app no debe arrancar.
- Revisar `src/common/types/auth-user.ts` y `src/common/contracts/`.
- Comprobar que `npm test` pasa antes de empezar.

#### E. Implementación paso a paso

**Paso 1 — Crear la estructura del módulo**

```text
src/modules/auth/
├── auth.module.ts
├── auth.controller.ts
├── auth.service.ts
├── jwt.strategy.ts
└── dto/
    ├── login.dto.ts
    └── login-response.dto.ts
```

- **Por qué:** el spec §3 define `modules/auth/` como el módulo de dominio. No inventar otra carpeta.
- **Resultado esperado:** los archivos existen y `AppModule` todavía no los importa (se hace en el paso 6).

**Paso 2 — DTO de entrada**

```ts
// src/modules/auth/dto/login.dto.ts
import { ApiProperty } from '@nestjs/swagger';
import { IsString, MaxLength, MinLength } from 'class-validator';

export class LoginDto {
  @ApiProperty({ example: 'enf.uti' })
  @IsString()
  @MinLength(3)
  @MaxLength(50)
  username: string;

  @ApiProperty({ example: 'ClaveInicial123' })
  @IsString()
  @MinLength(1)
  @MaxLength(128)
  password: string;
}
```

- **Por qué:** `ValidationPipe` rechaza campos extra y valida longitudes. No validar el formato de la
  contraseña en el login (solo en el alta/cambio): una contraseña vieja podría no cumplir la política
  nueva y el usuario igual debe poder entrar para cambiarla.
- **Resultado esperado:** un body sin `username` devuelve 400 antes de llegar al service.

**Paso 3 — Servicio de login**

Responsabilidades del `AuthService`:

1. Buscar el usuario por `username` con su rol.
2. Si no existe o `activo = false`: auditar `RECHAZADO` y lanzar 401.
3. Si `bloqueadoHasta > ahora`: auditar `RECHAZADO` y lanzar 423.
4. Verificar el hash con Argon2id.
5. Si la contraseña es incorrecta: incrementar `intentosFallidos`; si llega a 5, setear
   `bloqueadoHasta = ahora + 15 min`; auditar y lanzar 401.
6. Si es correcta: resetear `intentosFallidos = 0`, `bloqueadoHasta = null`,
   `ultimoAcceso = ahora`; cargar permisos; firmar el token; auditar `EXITO`.

```ts
// src/modules/auth/auth.service.ts (esquema)
import { Injectable, UnauthorizedException, HttpException, HttpStatus } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import * as argon2 from 'argon2';
import { db } from '../../prisma/db';

const MAX_INTENTOS = 5;
const BLOQUEO_MS = 15 * 60 * 1000;

@Injectable()
export class AuthService {
  constructor(private readonly jwt: JwtService) {}

  async login(username: string, password: string, ip?: string) {
    return db.transaction(async (tx) => {
      const usuario = await tx.orm.public.Usuarios
        .where({ username })
        .forUpdate()
        .first();

      if (!usuario || !usuario.activo) {
        await this.auditarRechazo(tx, username, 'Usuario inexistente o inactivo', ip);
        throw new UnauthorizedException('Credenciales inválidas');
      }

      if (usuario.bloqueadoHasta && usuario.bloqueadoHasta > new Date()) {
        await this.auditarRechazo(tx, username, 'Cuenta bloqueada', ip, usuario.id);
        throw new HttpException(
          { code: 'ACCOUNT_LOCKED', message: 'La cuenta está bloqueada temporalmente' },
          HttpStatus.LOCKED,
        );
      }

      const ok = await argon2.verify(usuario.passwordHash, password);
      if (!ok) {
        const intentos = usuario.intentosFallidos + 1;
        const bloquear = intentos >= MAX_INTENTOS;
        await tx.orm.public.Usuarios.where({ id: usuario.id }).update({
          intentosFallidos: bloquear ? 0 : intentos,
          bloqueadoHasta: bloquear ? new Date(Date.now() + BLOQUEO_MS) : usuario.bloqueadoHasta,
        });
        await this.auditarRechazo(tx, username, 'Contraseña incorrecta', ip, usuario.id);
        throw new UnauthorizedException('Credenciales inválidas');
      }

      const permisos = await this.cargarPermisos(tx, usuario.rolId);
      const rol = await tx.orm.public.Roles.where({ id: usuario.rolId }).first();

      await tx.orm.public.Usuarios.where({ id: usuario.id }).update({
        intentosFallidos: 0,
        bloqueadoHasta: null,
        ultimoAcceso: new Date(),
      });

      const payload = { sub: usuario.id, username: usuario.username };
      const accessToken = await this.jwt.signAsync(payload);

      await tx.orm.public.AuditoriaLogs.create({
        usuarioId: usuario.id,
        accion: 'LOGIN',
        entidadAfectada: 'usuarios',
        entidadId: String(usuario.id),
        resultado: 'EXITO',
        ipOrigen: ip ?? null,
      });

      return {
        accessToken,
        tokenType: 'Bearer',
        expiresIn: 1800,
        usuario: {
          id: usuario.id,
          username: usuario.username,
          nombreCompleto: usuario.nombreCompleto,
          rol: rol?.nombre ?? '',
          sectorPrincipalId: usuario.sectorPrincipalId,
          permisos,
          debeCambiarPassword: usuario.debeCambiarPassword,
        },
      };
    });
  }
}
```

> **Importante sobre `expiresIn`:** usamos segundos (`1800`) y no el string `'30m'` para evitar
> problemas de tipos con `jsonwebtoken` en TypeScript estricto. El `JwtModule` se configura con el
> mismo número.

**Paso 4 — Cargar permisos y rol**

```ts
private async cargarPermisos(tx: any, rolId: number): Promise<string[]> {
  const filas = await tx.orm.public.RolPermisos
    .where({ rolId })
    .include('permiso', (p: any) => p.select('codigo'))
    .all();
  return filas.map((f: any) => f.permiso.codigo);
}
```

- **Por qué:** `PermissionsGuard` compara códigos (`CONSULTAR`, `MOVER_STOCK`, ...), no ids.
- **Resultado esperado:** un usuario de Enfermería recibe `['CONSULTAR','MOVER_STOCK','SOLICITAR_REPOSICION']`.

**Paso 5 — Estrategia JWT**

```ts
// src/modules/auth/jwt.strategy.ts
import { Injectable, UnauthorizedException } from '@nestjs/common';
import { PassportStrategy } from '@nestjs/passport';
import { ExtractJwt, Strategy } from 'passport-jwt';
import { ConfigService } from '@nestjs/config';
import { db } from '../../prisma/db';
import type { AuthUser } from '../../common/types/auth-user';

interface JwtPayload {
  sub: number;
  username: string;
}

@Injectable()
export class JwtStrategy extends PassportStrategy(Strategy) {
  constructor(config: ConfigService) {
    super({
      jwtFromRequest: ExtractJwt.fromAuthHeaderAsBearerToken(),
      ignoreExpiration: false,
      secretOrKey: config.getOrThrow<string>('JWT_SECRET'),
    });
  }

  async validate(payload: JwtPayload): Promise<AuthUser> {
    const usuario = await db.orm.public.Usuarios
      .where({ id: payload.sub })
      .first();
    if (!usuario || !usuario.activo) {
      throw new UnauthorizedException('Sesión inválida');
    }
    const rol = await db.orm.public.Roles.where({ id: usuario.rolId }).first();
    const filas = await db.orm.public.RolPermisos
      .where({ rolId: usuario.rolId })
      .include('permiso', (p: any) => p.select('codigo'))
      .all();

    return {
      id: usuario.id,
      username: usuario.username,
      rol: rol?.nombre ?? '',
      permisos: filas.map((f: any) => f.permiso.codigo),
      sectorPrincipalId: usuario.sectorPrincipalId,
      debeCambiarPassword: usuario.debeCambiarPassword,
    };
  }
}
```

- **Por qué se consulta la base en cada request:** si un administrador cambia los permisos o desactiva
  un usuario, el cambio impacta de inmediato. Un token viejo no conserva permisos obsoletos. El costo es
  una consulta por request; para el MVP es aceptable.
- **Resultado esperado:** `req.user` tiene exactamente la forma de `AuthUser`.

**Paso 6 — Módulo, controller y registro**

```ts
// src/modules/auth/auth.module.ts
import { Module } from '@nestjs/common';
import { JwtModule } from '@nestjs/jwt';
import { PassportModule } from '@nestjs/passport';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { AuthController } from './auth.controller';
import { AuthService } from './auth.service';
import { JwtStrategy } from './jwt.strategy';

@Module({
  imports: [
    PassportModule,
    JwtModule.registerAsync({
      imports: [ConfigModule],
      inject: [ConfigService],
      useFactory: (config: ConfigService) => ({
        secret: config.getOrThrow<string>('JWT_SECRET'),
        signOptions: {
          expiresIn: config.get<number>('JWT_EXPIRES_IN_SECONDS', 1800),
        },
      }),
    }),
  ],
  controllers: [AuthController],
  providers: [AuthService, JwtStrategy],
  exports: [AuthService],
})
export class AuthModule {}
```

```ts
// src/modules/auth/auth.controller.ts
import { Body, Controller, Ip, Post } from '@nestjs/common';
import { ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import { AuthService } from './auth.service';
import { LoginDto } from './dto/login.dto';

@ApiTags('auth')
@Controller('auth')
export class AuthController {
  constructor(private readonly auth: AuthService) {}

  @Post('login')
  @ApiOperation({ summary: 'Iniciar sesión y obtener un JWT' })
  @ApiResponse({ status: 201, description: 'Login correcto' })
  @ApiResponse({ status: 401, description: 'Credenciales inválidas' })
  @ApiResponse({ status: 423, description: 'Cuenta bloqueada' })
  login(@Body() dto: LoginDto, @Ip() ip: string) {
    return this.auth.login(dto.username, dto.password, ip);
  }
}
```

- **Nota:** `@Post` devuelve 201 por defecto en Nest. Si el equipo prefiere 200 para login, agregar
  `@HttpCode(HttpStatus.OK)`. Acordarlo y documentarlo en Swagger.
- Importar `AuthModule` en `AppModule`.
- **Resultado esperado:** `POST /api/v1/auth/login` aparece en Swagger.

**Paso 7 — Crear `@Public()` (necesario para T1.3)**

```ts
// src/common/decorators/public.decorator.ts
import { SetMetadata } from '@nestjs/common';

export const IS_PUBLIC_KEY = 'is_public';
export const Public = () => SetMetadata(IS_PUBLIC_KEY, true);
```

- **Por qué:** cuando el `JwtAuthGuard` sea global (T1.3), el login debe quedar excluido. El decorador
  se crea ahora y se aplica en el controller de login.
- **Resultado esperado:** `@Public()` compila y está disponible para T1.3.

#### F. Pruebas

**Unitarias (Vitest)** con `vi.mock('../../prisma/db')` y `vi.mock('argon2')`:

1. Login correcto → devuelve `accessToken`, `debeCambiarPassword` y los permisos del rol.
2. Usuario inexistente → 401 y auditoría `RECHAZADO`.
3. Usuario inactivo → 401.
4. Contraseña incorrecta → incrementa `intentosFallidos` y 401.
5. Quinto intento fallido → setea `bloqueadoHasta` y 401.
6. Usuario con `bloqueadoHasta` futuro → 423.
7. Login correcto después de fallos → resetea contadores y actualiza `ultimoAcceso`.

**Manual (con la base real, después de crear un usuario de prueba):**

```powershell
# 1. Crear un hash Argon2id para la clave de prueba (script temporal)
node -e "const a=require('argon2'); a.hash('ClaveInicial123').then(h=>console.log(h))"
```

```sql
-- 2. Insertar un usuario de prueba (ajustar el hash)
INSERT INTO usuarios (rol_id, username, email, nombre_completo, password_hash)
VALUES ((SELECT id FROM roles WHERE nombre = 'Personal de Farmacia'),
        'prueba.farmacia', 'prueba@farmacia.local', 'Usuario Prueba', '<HASH>');
```

```powershell
# 3. Login correcto
curl.exe -X POST http://localhost:3000/api/v1/auth/login `
  -H "Content-Type: application/json" `
  -d '{"username":"prueba.farmacia","password":"ClaveInicial123"}'

# 4. Login con clave incorrecta (5 veces) y luego verificar 423
```

- **Esperado:** 201/200 con token; 401 con `Credenciales inválidas`; al quinto fallo, 423.
- **Verificar en base:** `intentos_fallidos`, `bloqueado_hasta`, `ultimo_acceso` y un registro en
  `auditoria_logs` por cada intento.

#### G. Criterios de aceptación

1. `POST /api/v1/auth/login` existe, está documentado y devuelve un JWT válido.
2. Contraseña correcta → 200/201; incorrecta → 401 con mensaje genérico.
3. A los 5 intentos fallidos la cuenta queda bloqueada 15 minutos y el login responde 423.
4. Un login exitoso resetea `intentos_fallidos`, limpia `bloqueado_hasta` y actualiza `ultimo_acceso`.
5. La respuesta incluye `debeCambiarPassword` y los permisos del rol.
6. Cada intento (éxito o rechazo) deja registro en `auditoria_logs`; nunca se guarda la contraseña.
7. El hash almacenado es Argon2id (`$argon2id$...`), no texto plano.
8. Los tests unitarios pasan.

#### H. Errores frecuentes

- **Comparar contraseñas con `===`.** Siempre `argon2.verify`.
- **Devolver “usuario no existe” vs “contraseña incorrecta”.** Permite enumeración. Un solo mensaje.
- **Olvidar el `forUpdate()` en el usuario.** Dos intentos simultáneos pueden perder un incremento.
- **Guardar `bloqueadoHasta` en hora local.** Usar `Date`/`TIMESTAMPTZ`; la base ya está en zona AR.
- **Poner `JWT_SECRET` en el código.** Va en `.env`; `.env.example` solo con placeholder.
- **Incluir `passwordHash` en la respuesta o en el JWT.** Nunca.
- **Usar `expiresIn: '30m'` con tipos estrictos.** Usar segundos numéricos.

#### I. Resultado final

Existe login real con Argon2id, bloqueo por intentos, auditoría y JWT. `req.user` queda disponible para
los guards. Es la base de T1.2, T1.3 y de todos los endpoints protegidos.

#### J. Documentación y entrega

- `AuthModule` importado en `AppModule`.
- `.env.example` con `JWT_SECRET` y `JWT_EXPIRES_IN_SECONDS`.
- `env.validation.ts` actualizado.
- Swagger con 201/401/423.
- Commit: `feat(auth): implementar login con Argon2id, bloqueo y JWT (T1.1)`.

---

### T1.2 — `POST /auth/change-password` + bloqueo por cambio obligatorio

**Responsable:** Kevin.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Que un usuario con `debe_cambiar_password = TRUE` pueda cambiar su contraseña y que, mientras no lo
haga, no pueda usar ningún endpoint operativo. Es una protección típica de terminales compartidas: la
clave inicial que entrega el administrador deja de ser válida después del primer uso.

#### B. ¿Por qué necesitamos hacerlo?

Sin este bloqueo, un usuario podría operar indefinidamente con la clave inicial (conocida por quien la
creó). Además, el cambio de contraseña debe validar la clave actual y volver a hashear con Argon2id.

#### C. Conceptos que debemos conocer

- **Guard de estado**: además de autenticar, verifica una condición del usuario (`debeCambiarPassword`).
- **Allowlist**: lista de rutas permitidas mientras el flag está activo: `POST /auth/change-password`,
  `GET /auth/me`, `POST /auth/logout` (si existiera) y `POST /auth/login` (público).
- **Orden de guards**: `JwtAuthGuard` debe ejecutarse antes que el guard de cambio de contraseña, porque
  este último necesita `req.user`.
- **Idempotencia**: si el usuario ya cambió la contraseña, un segundo cambio debe exigir la clave
  actual y no romper.

#### D. Preparación

- T1.1 terminada (login y `req.user`).
- T0.5 cerrada (tests de guards).
- Decidir la política mínima de contraseña (por ejemplo, 8 caracteres). **No está fijada en el plan**;
  proponerla y registrarla como decisión del equipo.

#### E. Implementación paso a paso

**Paso 1 — DTO**

```ts
// src/modules/auth/dto/change-password.dto.ts
import { ApiProperty } from '@nestjs/swagger';
import { IsString, MaxLength, MinLength } from 'class-validator';

export class ChangePasswordDto {
  @ApiProperty()
  @IsString()
  @MinLength(1)
  currentPassword: string;

  @ApiProperty({ minLength: 8 })
  @IsString()
  @MinLength(8)
  @MaxLength(128)
  newPassword: string;
}
```

**Paso 2 — Servicio `changePassword`**

1. Buscar el usuario por `req.user.id` con `forUpdate`.
2. Verificar `currentPassword` contra `passwordHash`.
3. Rechazar si `newPassword === currentPassword` (400).
4. Hashear con `argon2.hash(newPassword)`.
5. Actualizar `passwordHash` y `debeCambiarPassword = false`.
6. Auditar `EXITO` (sin guardar claves).
7. Devolver `{ message: 'Contraseña actualizada' }`.

- **Por qué no reemitir token:** la estrategia JWT consulta la base en cada request (T1.1), así que el
  flag actualizado se ve de inmediato. Si en el futuro se optimiza para no consultar la base, habrá que
  reemitir el token.
- **Resultado esperado:** después del cambio, el usuario puede llamar a cualquier endpoint permitido.

**Paso 3 — Guard `MustChangePasswordGuard`**

```ts
// src/common/guards/must-change-password.guard.ts
import {
  CanActivate, ExecutionContext, ForbiddenException, Injectable,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { IS_PUBLIC_KEY } from '../decorators/public.decorator';
import type { AuthUser } from '../types/auth-user';

const RUTAS_PERMITIDAS = new Set([
  '/api/v1/auth/change-password',
  '/api/v1/auth/me',
]);

@Injectable()
export class MustChangePasswordGuard implements CanActivate {
  constructor(private readonly reflector: Reflector) {}

  canActivate(context: ExecutionContext): boolean {
    const isPublic = this.reflector.getAllAndOverride<boolean>(IS_PUBLIC_KEY, [
      context.getHandler(),
      context.getClass(),
    ]);
    if (isPublic) return true;

    const req = context.switchToHttp().getRequest<{
      user?: AuthUser;
      originalUrl?: string;
      route?: { path?: string };
    }>();
    if (!req.user) return true; // lo resuelve JwtAuthGuard
    if (!req.user.debeCambiarPassword) return true;

    const url = (req.originalUrl ?? '').split('?')[0];
    if (RUTAS_PERMITIDAS.has(url)) return true;

    throw new ForbiddenException({
      code: 'PASSWORD_CHANGE_REQUIRED',
      message: 'Debe cambiar la contraseña inicial antes de operar',
    });
  }
}
```

- **Por qué comparar `originalUrl`:** es la URL real con prefijo global. Si se compara `route.path`, no
  incluye `/api/v1`.
- **Resultado esperado:** con `debeCambiarPassword=true`, cualquier endpoint operativo devuelve 403 con
  código `PASSWORD_CHANGE_REQUIRED`.

**Paso 4 — `GET /auth/me`**

- **Qué hacer:** agregar al `AuthController` un endpoint que devuelva `req.user` (sin datos sensibles).
- **Por qué:** el frontend necesita saber el rol, sector y permisos; además es útil para probar el
  guard.
- **Resultado esperado:** `GET /api/v1/auth/me` devuelve el perfil autenticado.

#### F. Pruebas

1. Cambio correcto → 200 y `debe_cambiar_password = FALSE`.
2. Clave actual incorrecta → 401/400 y no modifica nada.
3. Clave nueva igual a la actual → 400.
4. Con flag activo, `GET /api/v1/productos` → 403 `PASSWORD_CHANGE_REQUIRED`.
5. Con flag activo, `POST /api/v1/auth/change-password` → permitido.
6. Después del cambio, el mismo token accede a endpoints operativos.
7. Auditoría: un registro por cambio, sin hash ni claves en `estado_anterior`/`estado_posterior`.

#### G. Criterios de aceptación

1. `POST /api/v1/auth/change-password` existe y está documentado.
2. Verifica la contraseña actual con Argon2id.
3. Actualiza el hash y baja el flag en una sola operación.
4. Mientras el flag esté activo, los endpoints operativos devuelven 403 con código explícito.
5. Las rutas permitidas siguen funcionando.
6. Hay tests para el guard y para el service.

#### H. Errores frecuentes

- **Registrar el guard antes que `JwtAuthGuard`**: `req.user` es `undefined` y el guard no bloquea nada.
- **Permitir todo si no hay usuario**: el guard debe devolver `true` solo porque otro guard ya rechazó;
  no es una vía para saltear autenticación.
- **Comparar rutas sin el prefijo `/api/v1`**: el guard nunca permite el cambio y el usuario queda
  encerrado.
- **Guardar la clave nueva en el log de auditoría**: prohibido.

#### I. Resultado final

El cambio obligatorio de contraseña funciona y bloquea el resto del sistema hasta que se complete.

#### J. Documentación y entrega

- Swagger con 200/400/401/403.
- Documentar la política mínima de contraseña acordada.
- Commit: `feat(auth): cambio de contraseña y guard de cambio obligatorio (T1.2)`.

---

### T1.3 — Guards: `JwtAuthGuard`, `PermissionsGuard` y `SectorScopeGuard`

**Responsable:** Kevin.
**Estado:** **Parcialmente implementada.** Existen las tres clases y tests de `PermissionsGuard` y
`SectorScopeGuard`, pero:

- `JwtAuthGuard` solo verifica que `req.user` exista; no valida el JWT.
- `PermissionsGuard` usa `user.permisos`, que hoy nadie carga.
- `SectorScopeGuard` solo mira `req.body` y no contempla `query`/`params`.
- Ningún guard está registrado globalmente ni aplicado a endpoints.

#### A. ¿Qué queremos lograr?

Que toda la API esté protegida por defecto: sin token → 401; con token pero sin permiso → 403; con
permiso pero fuera del sector permitido → 403. Y que las excepciones (login, health) se declaren
explícitamente con `@Public()`.

#### B. ¿Por qué necesitamos hacerlo?

Es el corazón de BR-023 a BR-027. Sin esto, cualquier persona podría consultar stock de todos los
sectores o ejecutar movimientos. Además, T4.3 va a verificar la matriz RBAC completa; si los guards no
están bien integrados, esa tarea falla.

#### C. Conceptos que debemos conocer

- **Guard global**: se registra en `AppModule` con `{ provide: APP_GUARD, useClass: X }`. Se aplica a
  todos los endpoints, incluidos los de módulos que se agreguen después.
- **Metadata con `Reflector`**: `@Public()` y `@RequirePermissions()` escriben metadata; el guard la lee
  con `getAllAndOverride`.
- **`AuthGuard('jwt')`**: guard de `@nestjs/passport` que ejecuta la estrategia `JwtStrategy` y deja el
  resultado en `req.user`.
- **Alcance de sector**: no es un permiso, es un filtro de datos. Enfermería puede tener `MOVER_STOCK`,
  pero solo en su `sector_principal_id`.

#### D. Preparación

- T1.1 terminada (JWT y `JwtStrategy`).
- T1.2 terminada (guard de cambio de contraseña).
- Leer los tres guards actuales y sus tests.
- Acordar con Ignacio la interfaz de auditoría (T1.9): los guards deben poder registrar `RECHAZADO`.
- Verificar que `@Public()` existe (se crea en T1.1).

#### E. Implementación paso a paso

**Paso 1 — Reemplazar `JwtAuthGuard` por la versión con Passport**

```ts
// src/common/guards/jwt-auth.guard.ts
import {
  ExecutionContext, Injectable, UnauthorizedException,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { AuthGuard } from '@nestjs/passport';
import { IS_PUBLIC_KEY } from '../decorators/public.decorator';

@Injectable()
export class JwtAuthGuard extends AuthGuard('jwt') {
  constructor(private readonly reflector: Reflector) {
    super();
  }

  canActivate(context: ExecutionContext) {
    const isPublic = this.reflector.getAllAndOverride<boolean>(IS_PUBLIC_KEY, [
      context.getHandler(),
      context.getClass(),
    ]);
    if (isPublic) return true;
    return super.canActivate(context);
  }

  handleRequest<TUser>(err: unknown, user: TUser): TUser {
    if (err || !user) {
      throw err instanceof Error
        ? err
        : new UnauthorizedException('Token de autenticación requerido');
    }
    return user;
  }
}
```

- **Por qué:** ahora el guard valida firma y expiración, y aplica `JwtStrategy.validate`.
- **Resultado esperado:** sin `Authorization: Bearer ...` devuelve 401; con token válido, `req.user`
  tiene la forma `AuthUser`.

**Paso 2 — Mejorar `SectorScopeGuard`**

Debe revisar `body`, `query` y `params`, y cubrir estas claves:

```ts
const CLAVES_SECTOR = [
  'sector_origen_id',
  'sector_destino_id',
  'sector_id',
] as const;

function extraerSectores(req: {
  body?: Record<string, unknown>;
  query?: Record<string, unknown>;
  params?: Record<string, unknown>;
}): number[] {
  const valores: number[] = [];
  for (const fuente of [req.body, req.query, req.params]) {
    if (!fuente) continue;
    for (const clave of CLAVES_SECTOR) {
      const valor = fuente[clave];
      const numero = typeof valor === 'string' ? Number(valor) : valor;
      if (typeof numero === 'number' && Number.isInteger(numero)) {
        valores.push(numero);
      }
    }
  }
  return valores;
}
```

- **Regla:** si el usuario no es `Enfermería de Sector`, permitir. Si es Enfermería y no tiene
  `sectorPrincipalId`, 403. Si algún sector informado no coincide con su sector principal, 403.
- **Si no se informa ningún sector:** permitir; el service debe filtrar por el sector del usuario en los
  listados (esto es clave para `GET /stock` y `GET /alertas`).
- **Resultado esperado:** un body con `sector_origen_id` ajeno se rechaza; un `?sector_id=` ajeno
  también.

**Paso 3 — `PermissionsGuard` con permisos frescos**

- **Qué hacer:** dejar el guard como está (lee `user.permisos`), porque `JwtStrategy` ya carga los
  permisos desde `rol_permisos` en cada request.
- **Por qué:** evita duplicar la consulta. El guard solo compara.
- **Resultado esperado:** un usuario con `CONSULTAR` puede hacer GET; uno sin `ADMIN_USUARIOS` recibe
  403 en `/usuarios`.

**Paso 4 — Registrar los guards globalmente**

```ts
// src/app.module.ts (fragmento)
import { APP_GUARD } from '@nestjs/core';
import { JwtAuthGuard } from './common/guards/jwt-auth.guard';
import { MustChangePasswordGuard } from './common/guards/must-change-password.guard';
import { PermissionsGuard } from './common/guards/permissions.guard';
import { SectorScopeGuard } from './common/guards/sector-scope.guard';

@Module({
  // ...
  providers: [
    AppService,
    { provide: APP_GUARD, useClass: JwtAuthGuard },
    { provide: APP_GUARD, useClass: MustChangePasswordGuard },
    { provide: APP_GUARD, useClass: PermissionsGuard },
    { provide: APP_GUARD, useClass: SectorScopeGuard },
  ],
})
export class AppModule {}
```

- **Orden importa:** Nest ejecuta los `APP_GUARD` en el orden de registro. JWT primero, luego cambio de
  contraseña, luego permisos, luego sector.
- **Resultado esperado:** todos los endpoints quedan protegidos por defecto.

**Paso 5 — Marcar públicos los endpoints que corresponde**

- `AuthController.login`: `@Public()`.
- `GET /` del `AppController`: decidir si se deja público para health check o se protege. Si se deja
  público, documentarlo.
- Cualquier endpoint futuro de health: `@Public()`.
- **Resultado esperado:** el login funciona sin token; el resto responde 401 sin token.

**Paso 6 — Auditar rechazos (integración con T1.9)**

- **Qué hacer:** cuando `PermissionsGuard` o `SectorScopeGuard` rechazan, llamar al `AuditService` con
  `resultado: 'RECHAZADO'`, `accion` (`ACCESO_DENEGADO`), `entidadAfectada` (`endpoint`), y el
  `usuarioId` si existe.
- **Por qué:** BR-023 exige auditar el rechazo, y T4.3 lo verifica. Un interceptor no puede hacerlo
  (R-12).
- **Cómo:** inyectar `AuditService` en los guards. Para no bloquear T1.3 si T1.9 aún no está, definir la
  clase `AuditService` con el método `registrar(...)` en T1.9 lo antes posible; mientras tanto, dejar el
  `try/catch` preparado y un `TODO` con el número de tarea.
- **Resultado esperado:** un 403 deja una fila en `auditoria_logs` con el usuario y la acción.

#### F. Pruebas

**Unitarias (actualizar los specs existentes):**

1. `JwtAuthGuard`: ruta pública → `true` sin token; sin token → 401; token válido → usuario.
2. `PermissionsGuard`: sin permisos requeridos → `true`; sin usuario → 401; con todos → `true`; falta uno
   → 403.
3. `SectorScopeGuard`: no Enfermería → `true`; Enfermería sin sector → 403; sector en body ajeno → 403;
   sector en query ajeno → 403; sector propio → `true`.
4. `MustChangePasswordGuard`: flag activo y ruta operativa → 403; ruta permitida → `true`.

**Manuales (con dos usuarios reales, uno de Enfermería UTI y uno de Farmacia):**

```powershell
# Sin token
curl.exe -i http://localhost:3000/api/v1/stock
# Esperado: 401

# Con token de Enfermería UTI, consultando otro sector
curl.exe -i "http://localhost:3000/api/v1/stock?sector_id=1" `
  -H "Authorization: Bearer <TOKEN>"
# Esperado: 403

# Con token de Enfermería UTI, consultando su sector
curl.exe -i "http://localhost:3000/api/v1/stock?sector_id=6" `
  -H "Authorization: Bearer <TOKEN>"
# Esperado: 200
```

#### G. Criterios de aceptación

1. Los cuatro guards están registrados globalmente en el orden correcto.
2. `POST /auth/login` es público y funciona sin token.
3. Cualquier endpoint no público sin token devuelve 401.
4. Un usuario sin el permiso requerido recibe 403.
5. Enfermería solo puede operar sobre su `sector_principal_id`; un sector ajeno devuelve 403.
6. Los rechazos 401/403 de seguridad quedan auditados como `RECHAZADO` (cuando T1.9 esté disponible).
7. Los tests unitarios de los cuatro guards pasan.

#### H. Errores frecuentes

- **Registrar `JwtAuthGuard` al final**: los otros guards ven `req.user` vacío y rechazan todo (o
  permiten de más).
- **Olvidar `@Public()` en login**: nadie puede autenticarse (401 circular).
- **Leer solo `body` en el guard de sector**: un `GET /stock?sector_id=ajeno` pasa.
- **Confundir rol con permiso**: `Enfermería de Sector` es un rol; `MOVER_STOCK` es un permiso. El
  guard de sector usa el rol; el de permisos usa los códigos.
- **Consultar la base dentro de cada guard**: se duplica la carga; la estrategia JWT ya lo hace.

#### I. Resultado final

La API queda cerrada por defecto, con autenticación real, permisos por rol, alcance de sector y
auditoría de rechazos. Es la precondición de T1.4, T1.5, T1.6, T1.7, T1.8 y T1.9.

#### J. Documentación y entrega

- `AppModule` con los `APP_GUARD`.
- `@Public()` aplicado donde corresponde.
- Tests actualizados.
- Swagger con `addBearerAuth()` ya existente: verificar el botón “Authorize”.
- Commit: `feat(auth): integrar guards JWT, permisos y alcance de sector (T1.3)`.

---

### T1.4 — CRUD `/usuarios` y `GET /sectores`

**Responsable:** Kevin.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Que un Administrador pueda crear usuarios, asignarles rol y sector, activarlos/desactivarlos y
resetearles la contraseña. Y que cualquier usuario autenticado con `CONSULTAR` pueda listar los 8
sectores.

#### B. ¿Por qué necesitamos hacerlo?

Sin usuarios no se puede probar RBAC ni operar el sistema. Además, el alta debe dejar la cuenta con
`debe_cambiar_password = TRUE` para que T1.2 se active.

#### C. Conceptos que debemos conocer

- **Soft delete**: no se borra un usuario porque tiene movimientos y auditoría asociados. Se pone
  `activo = FALSE`. Un `DELETE` violaría las FKs (`23503`).
- **Reset de contraseña**: el Administrador no “ve” la clave del usuario; le asigna una nueva temporal y
  vuelve a marcar `debe_cambiar_password = TRUE`.
- **DTO de creación vs actualización**: en creación la contraseña es obligatoria; en actualización es
  opcional (solo si se resetea).
- **Rol y sector**: `rol_id` debe existir; si el rol es `Enfermería de Sector`, `sector_principal_id` es
  obligatorio y debe ser un `SECTOR_CLINICO`.

#### D. Preparación

- T1.3 terminada (guards globales).
- Revisar `Sectores`, `Roles`, `Usuarios` en `contract.prisma`.
- Probar los permisos del seed: solo Administrador tiene `ADMIN_USUARIOS`.

#### E. Implementación paso a paso

**Paso 1 — Estructura**

```text
src/modules/users/
├── users.module.ts
├── users.controller.ts
├── users.service.ts
└── dto/
    ├── create-user.dto.ts
    ├── update-user.dto.ts
    └── list-users.query.ts
```

**Paso 2 — DTOs**

```ts
// create-user.dto.ts
export class CreateUserDto {
  @IsString() @MinLength(3) @MaxLength(50)
  username: string;

  @IsEmail() @MaxLength(150)
  email: string;

  @IsString() @MinLength(3) @MaxLength(150)
  nombreCompleto: string;

  @IsString() @MinLength(8) @MaxLength(128)
  password: string;

  @IsInt() @Positive()
  rolId: number;

  @IsOptional() @IsInt() @Positive()
  sectorPrincipalId?: number;
}
```

```ts
// update-user.dto.ts
export class UpdateUserDto {
  @IsOptional() @IsEmail() @MaxLength(150)
  email?: string;

  @IsOptional() @IsString() @MinLength(3) @MaxLength(150)
  nombreCompleto?: string;

  @IsOptional() @IsInt() @Positive()
  rolId?: number;

  @IsOptional() @IsInt() @Positive()
  sectorPrincipalId?: number | null;

  @IsOptional() @IsBoolean()
  activo?: boolean;

  @IsOptional() @IsString() @MinLength(8) @MaxLength(128)
  password?: string; // reset administrativo
}
```

**Paso 3 — Service**

1. `create`: validar rol y sector; hashear `password`; insertar con `debeCambiarPassword: true`;
   auditar `EXITO` (sin hash).
2. `findAll`: paginar con `PaginationQueryDto`; filtros `activo`, `rolId`, `search` (username o
   nombre). Devolver `PaginatedResponse`.
3. `findOne`: incluir rol y sector; 404 si no existe.
4. `update`: verificar existencia; si cambia rol/sector, validar coherencia; si viene `password`,
   hashear y marcar `debeCambiarPassword: true`; auditar con `estadoAnterior`/`estadoPosterior` sin
   hash.
5. `deactivate`: `activo = false`; auditar.

- **Validación de Enfermería:** si el rol destino es `Enfermería de Sector` y no hay
  `sectorPrincipalId`, devolver 400. Si el sector no es `SECTOR_CLINICO`, 400.
- **Unicidad:** si `username` o `email` se repiten, PostgreSQL devuelve `23505`; el filtro global lo
  traduce a 409. No hace falta capturarlo a mano, pero se puede dar un mensaje más claro.
- **Resultado esperado:** crear un usuario de cada rol y listarlos.

**Paso 4 — Controller**

```ts
@ApiTags('usuarios')
@Controller('usuarios')
export class UsersController {
  @Get()
  @RequirePermissions('ADMIN_USUARIOS')
  findAll(@Query() query: ListUsersQuery) { ... }

  @Post()
  @RequirePermissions('ADMIN_USUARIOS')
  create(@Body() dto: CreateUserDto, @CurrentUser() user: AuthUser) { ... }

  @Get(':id')
  @RequirePermissions('ADMIN_USUARIOS')
  findOne(@Param('id', ParseIntPipe) id: number) { ... }

  @Patch(':id')
  @RequirePermissions('ADMIN_USUARIOS')
  update(@Param('id', ParseIntPipe) id: number, @Body() dto: UpdateUserDto, @CurrentUser() user: AuthUser) { ... }
}
```

**Paso 5 — `GET /sectores`**

- **Dónde:** `src/modules/users/sectores.controller.ts` o un módulo `catalog` (Ignacio es dueño de
  `catalog`). Para no invadir responsabilidades, Kevin expone `GET /sectores` en `users` según el plan
  T1.4; si Ignacio ya creó `catalog`, moverlo allí y dejar una nota. **El responsable sigue siendo
  Kevin.**
- **Permiso:** `CONSULTAR`.
- **Respuesta:** `[{ id, codigo, nombre, tipo, activo }]`, solo activos.
- **Resultado esperado:** Enfermería puede obtener la lista para mostrar su sector.

#### F. Pruebas

1. Administrador crea usuario → 201, hash Argon2id, `debe_cambiar_password = TRUE`.
2. Responsable de Farmacia intenta crear → 403.
3. `username` duplicado → 409 `DUPLICATE_RESOURCE`.
4. Rol inexistente → 400.
5. Enfermería sin sector → 400.
6. Crear Enfermería con sector clínico → 201.
7. `PATCH` con `password` → nuevo hash y flag en `TRUE`.
8. `PATCH` con `activo=false` → el login posterior devuelve 401.
9. `GET /sectores` con `CONSULTAR` → 200 con 8 sectores; sin token → 401.
10. Auditoría de cada alta/edición.

#### G. Criterios de aceptación

1. `POST/GET/PATCH /api/v1/usuarios` funcionan y están documentados.
2. Solo `ADMIN_USUARIOS` puede gestionar usuarios.
3. Las contraseñas se hashean y nunca se devuelven.
4. Un usuario nuevo queda con `debe_cambiar_password = TRUE`.
5. No se borran usuarios: se desactivan.
6. `GET /api/v1/sectores` lista los 8 sectores para usuarios con `CONSULTAR`.
7. Tests unitarios y manuales pasan.

#### H. Errores frecuentes

- **Hacer `DELETE FROM usuarios`**: falla por FKs y rompe la trazabilidad. Usar `activo=false`.
- **Devolver `passwordHash` en el JSON**: filtrar explícitamente.
- **Permitir crear Enfermería sin sector**: después el guard de sector no sabe a qué restringir.
- **Validar el rol por nombre en vez de por id**: usar ids y consultar el nombre para la regla de
  Enfermería.
- **Olvidar el `@RequirePermissions`**: cualquier autenticado podría administrar usuarios.

#### I. Resultado final

Hay administración de usuarios y listado de sectores. El sistema puede crear las cuentas de los 4
roles y probar RBAC de punta a punta.

#### J. Documentación y entrega

- Swagger de usuarios y sectores.
- Nota de coordinación con `catalog` por `GET /sectores`.
- Commit: `feat(users): CRUD de usuarios y listado de sectores (T1.4)`.

---

### T1.5 — `GET /stock` con estado derivado

**Responsable:** Kevin.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Consultar existencias por producto, sector y lote, y que cada fila indique si está `NORMAL`, `BAJO` o
`NEGATIVO` según el umbral correspondiente.

#### B. ¿Por qué necesitamos hacerlo?

Es la consulta operativa básica: Enfermería ve su stock, Farmacia ve el depósito y los responsables ven
todo. Además, el estado derivado alimenta las alertas de F3 y el reporte de stock de T3.4.

#### C. Conceptos que debemos conocer

- **Terna de stock**: `(producto_id, sector_id, lote_id)`. Si el producto no usa lote, `lote_id` es
  `NULL`.
- **Umbral**: si `stock.stock_minimo_sector` no es `NULL`, se usa ese valor; si es `NULL`, se usa
  `productos.stock_minimo_global`.
- **Estado por fila**:
  - `NEGATIVO` si `cantidad < 0`.
  - `BAJO` si `cantidad >= 0` y `cantidad <= umbral`.
  - `NORMAL` si `cantidad > umbral`.
- **Estado consolidado**: la suma de todas las filas de un producto en un sector (o en todos) se compara
  contra el umbral. Para el MVP, el endpoint devuelve filas y su estado; el consolidado se usa en
  reportes y alertas.

#### D. Preparación

- T1.3 terminada.
- Revisar el modelo `Stock` y la relación `producto`.
- Tener al menos un producto y stock de prueba (se puede crear con SQL o con T1.7/T2.1).

#### E. Implementación paso a paso

**Paso 1 — Query DTO**

```ts
export class StockQueryDto extends PaginationQueryDto {
  @IsOptional() @Type(() => Number) @IsInt() @Positive()
  producto_id?: number;

  @IsOptional() @Type(() => Number) @IsInt() @Positive()
  sector_id?: number;

  @IsOptional() @Type(() => Number) @IsInt() @Positive()
  lote_id?: number;
}
```

**Paso 2 — Service con SQL builder**

La consulta necesita un `JOIN` con `productos` para el umbral global y con `lotes` para el número de
lote. Usar `db.sql` o `db.raw.sql`. Ejemplo con SQL builder (los nombres de columnas son los del
contrato, en camelCase en el builder):

```ts
const stock = db.sql.public.stock;
const productos = db.sql.public.productos;
const lotes = db.sql.public.lotes;

const plan = stock
  .innerJoin(productos, (f, fns) => fns.eq(f.productoId, productos.columns.id))
  .leftJoin(lotes, (f, fns) => fns.eq(f.loteId, lotes.columns.id))
  .select('id', 'productoId', 'sectorId', 'loteId', 'cantidad', 'stockMinimoSector')
  .select('productoNombre', productos.columns.nombre)
  .select('stockMinimoGlobal', productos.columns.stockMinimoGlobal)
  .select('numeroLote', lotes.columns.numeroLote)
  .where((f, fns) => {
    const filtros = [fns.gt(f.cantidad, '0')]; // opcional: incluir ceros
    if (productoId) filtros.push(fns.eq(f.productoId, productoId));
    if (sectorId) filtros.push(fns.eq(f.sectorId, sectorId));
    if (loteId) filtros.push(fns.eq(f.loteId, loteId));
    return fns.and(...filtros);
  })
  .orderBy((f) => f.productoId, { direction: 'asc' })
  .limit(limit)
  .offset((page - 1) * limit)
  .build();

const filas = await db.query(plan);
```

> Si el builder no permite `fns.and(...)` con un array, usar la forma `fns.and(a, b, c)` o construir el
> `where` con `if` anidados. Verificar con `npx tsc --noEmit`; no adivinar la firma.

**Paso 3 — Calcular el estado en el service**

```ts
function estadoStock(cantidad: string, umbral: string | null): 'NEGATIVO' | 'BAJO' | 'NORMAL' {
  const c = aCentesimas(cantidad);
  const u = aCentesimas(umbral ?? '0');
  if (c < 0n) return 'NEGATIVO';
  if (c <= u) return 'BAJO';
  return 'NORMAL';
}
```

- **Por qué en el service y no en SQL:** mantiene una sola definición de la regla, testeable sin base.
- **Resultado esperado:** cada fila trae `estado` y `umbralAplicado`.

**Paso 4 — Alcance de Enfermería**

- Si `user.rol === 'Enfermería de Sector'`, forzar `sectorId = user.sectorPrincipalId`.
- Si el query trae otro `sector_id`, devolver 403 (el `SectorScopeGuard` mejorado de T1.3 también lo
  detecta).
- **Por qué:** un permiso `CONSULTAR` no debe permitir ver el stock de toda la institución.

**Paso 5 — Respuesta paginada**

```json
{
  "data": [
    {
      "stockId": 10,
      "productoId": 12,
      "producto": "Amoxicilina 500mg",
      "sectorId": 1,
      "sector": "Farmacia Central",
      "loteId": 88,
      "numeroLote": "L-2026-01",
      "cantidad": "30.00",
      "umbralAplicado": "100.00",
      "estado": "BAJO"
    }
  ],
  "total": 1,
  "page": 1,
  "limit": 20,
  "totalPages": 1
}
```

#### F. Pruebas

1. Producto con stock 150 y umbral 100 → `NORMAL`.
2. Stock 100 y umbral 100 → `BAJO`.
3. Stock 0 y umbral 100 → `BAJO`.
4. Stock -5 → `NEGATIVO`.
5. Filtro por producto/sector/lote devuelve solo lo esperado.
6. Enfermería UTI consultando su sector → 200; otro sector → 403.
7. Paginación: `page=2&limit=10` devuelve la segunda página.

#### G. Criterios de aceptación

1. `GET /api/v1/stock` existe y está documentado.
2. Filtra por producto, sector y lote.
3. Devuelve `estado` correcto según `stock_minimo_sector` o `stock_minimo_global`.
4. Enfermería solo ve su sector.
5. Las cantidades se devuelven como string decimal, no como número flotante.
6. Tests unitarios del cálculo de estado y del filtro de sector.

#### H. Errores frecuentes

- **Comparar cantidades con `Number`**: `0.1 + 0.2` y los grandes decimales fallan.
- **Usar siempre el umbral global**: ignorar `stock_minimo_sector` da estados incorrectos.
- **No filtrar por sector para Enfermería**: fuga de información.
- **Incluir filas con cantidad 0 sin querer**: definir si se incluyen; para el MVP, incluir solo
  `cantidad <> 0` salvo que se pida explícitamente.

#### I. Resultado final

Existe la consulta tridimensional de stock con estado derivado y alcance por sector.

#### J. Documentación y entrega

- Swagger con filtros y respuesta.
- Commit: `feat(inventory): consulta de stock con estado derivado (T1.5)`.

---

### T1.6 — `FefoSelectorService` + `POST /movimientos/preview-fefo`

**Responsable:** Kevin.
**Estado:** Pendiente. Es una dependencia crítica de F2 (T2.2).

#### A. ¿Qué queremos lograr?

Dado un producto, un sector y una cantidad, obtener la lista de lotes que deben consumirse primero
(FEFO: primero lo que vence antes) y cómo se reparte la cantidad entre ellos. Además, poder
**previsualizar** esa selección sin modificar stock.

#### B. ¿Por qué necesitamos hacerlo?

Todo egreso, transferencia o reposición debe consumir primero los lotes más próximos a vencer. Si el
selector está mal, se vencen medicamentos mientras se usan lotes nuevos, y se rompe BR-009/BR-010. Es
la pieza que Rebeca invoca desde el motor (T2.2) y la que Kevin y Rebeca prueban en T2.5.

#### C. Conceptos que debemos conocer

- **FEFO** (*First Expired, First Out*): ordenar por `fecha_vencimiento ASC NULLS LAST` y desempatar por
  `fecha_ingreso ASC`.
- **Lote vencido**: `fecha_vencimiento < CURRENT_DATE`. No se puede usar en salidas (BR-010).
- **Partición**: si un producto tiene 10 en el lote A y 20 en el lote B, y se piden 15, se consumen 10 de
  A y 5 de B. Se generan dos líneas de detalle.
- **`FOR UPDATE`**: bloquea las filas de stock seleccionadas para que otra transacción no las consuma
  mientras se calcula.
- **Preview**: misma selección, pero sin bloquear ni escribir. Se ejecuta en una transacción que se
  revierte o con una consulta de solo lectura.

#### D. Preparación

- T0.5 y T0.6 terminadas.
- T1.5 terminada (para reutilizar el cálculo de umbral/estado si hace falta).
- Tener productos con lote y stock en el depósito para probar.
- Revisar el índice `idx_lotes_fefo` y la tabla `stock`.

#### E. Implementación paso a paso

**Paso 1 — Definir el contrato del servicio**

```ts
// src/modules/batches/fefo-selector.service.ts
export interface FefoAsignacion {
  stockId: number;
  loteId: number;
  numeroLote: string;
  fechaVencimiento: string | null;
  cantidadDisponible: string; // decimal
  cantidadAsignada: string;   // decimal
}

export interface FefoResultado {
  asignaciones: FefoAsignacion[];
  cantidadSolicitada: string;
  cantidadCubierta: string;
  faltante: string;
  requiereNegativo: boolean;
}

export interface FefoOpciones {
  bloquear: boolean; // true en el motor, false en preview
}
```

**Paso 2 — Consulta SQL con orden FEFO y bloqueo opcional**

```sql
SELECT s.id            AS stock_id,
       s.lote_id       AS lote_id,
       s.cantidad      AS cantidad,
       l.numero_lote   AS numero_lote,
       l.fecha_vencimiento AS fecha_vencimiento
FROM stock s
JOIN lotes l ON l.id = s.lote_id AND l.producto_id = s.producto_id
WHERE s.producto_id = $1
  AND s.sector_id = $2
  AND s.lote_id IS NOT NULL
  AND l.activo = TRUE
  AND (l.fecha_vencimiento IS NULL OR l.fecha_vencimiento >= CURRENT_DATE)
  AND s.cantidad > 0
ORDER BY l.fecha_vencimiento ASC NULLS LAST, l.fecha_ingreso ASC, s.id ASC
FOR UPDATE OF s;
```

- **Por qué `FOR UPDATE OF s`:** bloquea solo las filas de `stock`, no las de `lotes`. Es lo que
  necesitamos para serializar el consumo.
- **Por qué `s.id ASC` al final:** da un orden determinista y evita deadlocks entre transacciones.
- **Preview:** ejecutar la misma consulta **sin** `FOR UPDATE OF s`.

**Paso 3 — Implementación con `tx.raw.sql`**

```ts
import { db } from '../../prisma/db';
import type { PrismaTransaction } from '../../common/contracts';

const stock = db.sql.public.stock;
const lotes = db.sql.public.lotes;

async function consultarLotes(
  tx: PrismaTransaction,
  productoId: number,
  sectorId: number,
  bloquear: boolean,
) {
  const base = tx.raw.sql`
    SELECT s.id AS stock_id,
           s.lote_id AS lote_id,
           s.cantidad AS cantidad,
           l.numero_lote AS numero_lote,
           l.fecha_vencimiento AS fecha_vencimiento
    FROM stock s
    JOIN lotes l ON l.id = s.lote_id AND l.producto_id = s.producto_id
    WHERE s.producto_id = ${productoId}
      AND s.sector_id = ${sectorId}
      AND s.lote_id IS NOT NULL
      AND l.activo = TRUE
      AND (l.fecha_vencimiento IS NULL OR l.fecha_vencimiento >= CURRENT_DATE)
      AND s.cantidad > 0
    ORDER BY l.fecha_vencimiento ASC NULLS LAST, l.fecha_ingreso ASC, s.id ASC
  `;

  const sql = bloquear ? tx.raw.sql`${base} FOR UPDATE OF s` : base;

  return tx.query(
    sql.returnsRow({
      stockId: stock.columns.id,
      loteId: stock.columns.loteId,
      cantidad: stock.columns.cantidad,
      numeroLote: lotes.columns.numeroLote,
      fechaVencimiento: lotes.columns.fechaVencimiento,
    }).build(),
  );
}
```

> **Nota de API:** `returnsRow` recibe referencias a columnas (`stock.columns.id`), no strings. Si el
> ejemplo no compila con la versión instalada, revisar `node_modules/@prisma/orm-postgres/skills/`
> (referencia `queries.md`, sección *A raw-SQL lane*) antes de cambiar de enfoque. No inventar una API.

**Paso 4 — Distribuir la cantidad**

```ts
function distribuir(
  filas: { stockId: number; loteId: number; cantidad: string; numeroLote: string; fechaVencimiento: string | null }[],
  solicitada: string,
): FefoResultado {
  let restante = aCentesimas(solicitada);
  const asignaciones: FefoAsignacion[] = [];

  for (const fila of filas) {
    if (restante <= 0n) break;
    const disponible = aCentesimas(fila.cantidad);
    if (disponible <= 0n) continue;
    const asignada = disponible < restante ? disponible : restante;
    asignaciones.push({
      stockId: fila.stockId,
      loteId: fila.loteId,
      numeroLote: fila.numeroLote,
      fechaVencimiento: fila.fechaVencimiento,
      cantidadDisponible: aDecimal(disponible),
      cantidadAsignada: aDecimal(asignada),
    });
    restante -= asignada;
  }

  return {
    asignaciones,
    cantidadSolicitada: aDecimal(aCentesimas(solicitada)),
    cantidadCubierta: aDecimal(aCentesimas(solicitada) - restante),
    faltante: aDecimal(restante > 0n ? restante : 0n),
    requiereNegativo: restante > 0n,
  };
}
```

- **Resultado esperado:** 15 solicitadas con lotes de 10 y 20 → asignaciones 10 y 5, faltante 0.

**Paso 5 — Método público y preview**

```ts
@Injectable()
export class FefoSelectorService {
  async seleccionar(
    tx: PrismaTransaction,
    productoId: number,
    sectorId: number,
    cantidad: string,
    opciones: FefoOpciones = { bloquear: true },
  ): Promise<FefoResultado> {
    const filas = await consultarLotes(tx, productoId, sectorId, opciones.bloquear);
    return distribuir(filas, cantidad);
  }

  async preview(productoId: number, sectorId: number, cantidad: string) {
    return db.transaction(async (tx) =>
      this.seleccionar(tx, productoId, sectorId, cantidad, { bloquear: false }),
    );
  }
}
```

**Paso 6 — Endpoint de preview**

```ts
@Post('preview-fefo')
@RequirePermissions('CONSULTAR')
preview(@Body() dto: PreviewFefoDto) {
  return this.fefo.preview(dto.producto_id, dto.sector_id, dto.cantidad);
}
```

```ts
export class PreviewFefoDto {
  @IsInt() @Positive() producto_id: number;
  @IsInt() @Positive() sector_id: number;
  @IsString() @Matches(/^\d+(\.\d{1,2})?$/) cantidad: string;
}
```

- **Resultado esperado:** `POST /api/v1/movimientos/preview-fefo` devuelve las asignaciones sin tocar
  `stock`.

#### F. Pruebas

1. Un solo lote con stock suficiente → una asignación por la cantidad pedida.
2. Dos lotes (10 y 20), pedido 15 → 10 + 5.
3. Pedido 40 con 30 disponibles → faltante 10 y `requiereNegativo: true`.
4. Lote vencido con stock → no aparece.
5. Lote sin fecha de vencimiento → aparece al final (`NULLS LAST`).
6. Dos lotes con la misma fecha → ordena por `fecha_ingreso`.
7. Preview no modifica `stock` (comparar antes/después).
8. En el motor, `FOR UPDATE` serializa dos selecciones concurrentes (se prueba en T4.2).

#### G. Criterios de aceptación

1. `FefoSelectorService` existe, está tipado y es reutilizable por T2.2.
2. El orden es `fecha_vencimiento ASC NULLS LAST, fecha_ingreso ASC`.
3. Excluye lotes vencidos.
4. Particiona correctamente y devuelve faltante.
5. El preview no modifica stock.
6. Con `bloquear: true`, la consulta usa `FOR UPDATE OF s` dentro de una transacción.
7. Tests unitarios de distribución y de exclusión de vencidos.

#### H. Errores frecuentes

- **Ordenar por `fecha_vencimiento` sin `NULLS LAST`**: los lotes sin vencimiento se consumen primero,
  lo que es incorrecto.
- **Comparar fechas en JavaScript con `new Date('YYYY-MM-DD')`**: puede correrse por zona horaria. Usar
  `CURRENT_DATE` en SQL.
- **Olvidar `l.activo = TRUE`**: se consumen lotes dados de baja.
- **No bloquear en el motor**: dos egresos simultáneos leen el mismo saldo.
- **Bloquear en el preview**: bloquea filas sin necesidad y puede afectar la operación.
- **Usar `db` dentro de la transacción**: la consulta queda fuera del bloqueo.

#### I. Resultado final

El selector FEFO está listo y probado, y el preview permite mostrar al operador qué lotes se van a
consumir antes de confirmar. Habilita T2.2, T2.5 y el reporte de vencimientos.

#### J. Documentación y entrega

- Swagger del preview con ejemplo de request/response.
- Documentar el orden FEFO y la exclusión de vencidos.
- Commit: `feat(batches): selector FEFO y preview de asignación (T1.6)`.

---

### T1.7 — CRUD de categorías y `/productos`

**Responsable:** Ignacio.
**Estado:** Pendiente. No existe el módulo `catalog`.

#### A. ¿Qué queremos lograr?

Administrar el catálogo maestro: categorías de productos y productos con sus reglas de trazabilidad
(`requiere_lote`, `requiere_vencimiento`, `admite_fraccion`), búsqueda/autocompletado por código o
nombre, y protección contra cambios inválidos en productos que ya tienen historial.

#### B. ¿Por qué necesitamos hacerlo?

Todo lo demás cuelga del producto: sin catálogo no hay lotes, ni stock, ni movimientos. Además, las
reglas `admite_fraccion`, `requiere_lote` y `requiere_vencimiento` definen qué operaciones son válidas
más adelante (BR-004 a BR-007). Cambiarlas “sobre la marcha” en un producto con historial haría
incoherente la trazabilidad ya registrada, y por eso la base lo bloquea (BR-005).

#### C. Conceptos que debemos conocer

- **Catálogo maestro**: datos relativamente estables (producto, categoría) que el resto del sistema
  referencia. No cambian con cada operación.
- **Regla de coherencia de trazabilidad**: si `requiere_vencimiento = TRUE`, entonces
  `requiere_lote` debe ser `TRUE`. Lo impone `chk_productos_vencimiento_con_lote`; el DTO debe validarlo
  antes para dar un 400 claro en lugar de un 422 de base.
- **Inmutabilidad de trazabilidad**: el trigger `trg_productos_inmutabilidad_trazabilidad` impide
  modificar `requiere_lote` o `requiere_vencimiento` si el producto ya tiene movimientos/lotes
  asociados. PostgreSQL lanza `ERRCODE 23001`, que el filtro global traduce a **409
  `IMMUTABLE_RECORD_VIOLATION`**. La solución operativa es **inactivar** el producto y crear uno nuevo.
- **Soft delete**: igual que con usuarios, los productos no se borran (`activo = FALSE`), porque tienen
  stock, lotes y detalles de movimiento asociados.
- **Autocompletado**: un `GET` con `search` que busca por `codigo` o `nombre` con `ILIKE '%texto%'` y
  devuelve pocas columnas, pensado para que el frontend sugiera mientras se escribe.

#### D. Preparación

- T0.4 y T0.6 terminadas (lo están).
- T1.3 con guards globales funcionando (o al menos `@RequirePermissions` disponible).
- Revisar en `contract.prisma` los modelos `Productos` y `CategoriasProducto`.
- Tener claro que el `category` del endpoint es `CategoriasProducto` y el campo `categoriaId`.
- `npm test` en verde antes de empezar.

#### E. Implementación paso a paso

**Paso 1 — Estructura del módulo**

```text
src/modules/catalog/
├── catalog.module.ts
├── categorias.controller.ts
├── categorias.service.ts
├── productos.controller.ts
├── productos.service.ts
└── dto/
    ├── create-categoria.dto.ts
    ├── update-categoria.dto.ts
    ├── create-producto.dto.ts
    ├── update-producto.dto.ts
    └── list-productos.query.ts
```

- **Por qué:** el spec §3 define `modules/catalog/`. No crear `products/` ni `productos/` paralelos.
- **Resultado esperado:** el módulo compila y `AppModule` lo importa.

**Paso 2 — DTOs de producto**

```ts
// create-producto.dto.ts
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsBoolean, IsInt, IsNumberString, IsOptional, IsPositive,
  IsString, MaxLength, MinLength, Min,
} from 'class-validator';

export class CreateProductoDto {
  @ApiProperty() @IsInt() @IsPositive()
  categoriaId: number;

  @ApiProperty() @IsString() @MinLength(1) @MaxLength(50)
  codigo: string;

  @ApiProperty() @IsString() @MinLength(2) @MaxLength(150)
  nombre: string;

  @ApiPropertyOptional() @IsOptional() @IsString() @MaxLength(150)
  principioActivo?: string;

  @ApiPropertyOptional() @IsOptional() @IsString() @MaxLength(100)
  presentacion?: string;

  @ApiProperty({ example: 'comprimido' })
  @IsString() @MinLength(1) @MaxLength(30)
  unidadMedida: string;

  @ApiPropertyOptional({ default: false }) @IsOptional() @IsBoolean()
  admiteFraccion?: boolean;

  @ApiPropertyOptional({ default: true }) @IsOptional() @IsBoolean()
  requiereLote?: boolean;

  @ApiPropertyOptional({ default: true }) @IsOptional() @IsBoolean()
  requiereVencimiento?: boolean;

  @ApiPropertyOptional({ example: '0.00' })
  @IsOptional() @IsNumberString()
  stockMinimoGlobal?: string;

  @ApiPropertyOptional({ default: 30 }) @IsOptional() @IsInt() @Min(1)
  diasAlertaVencimiento?: number;
}
```

- `UpdateProductoDto`: los mismos campos, todos opcionales, **sin** `codigo` (el código identifica al
  producto; cambiarlo rompe referencias externas) o permitiéndolo solo con criterio del equipo.
- `ListProductosQuery`: `search?`, `categoria_id?`, `activo?` (default `true`), `page`, `limit`.
- **Por qué `IsNumberString` para el stock mínimo:** el decimal viaja como string; validar con
  `IsNumberString` evita que `class-transformer` lo convierta a `number` y pierda precisión.

**Paso 3 — Validaciones de negocio en el service**

```ts
function validarCoherencia(dto: {
  requiereLote?: boolean;
  requiereVencimiento?: boolean;
  diasAlertaVencimiento?: number;
}) {
  if (dto.requiereVencimiento === true && dto.requiereLote === false) {
    throw new BadRequestException({
      code: 'INVALID_TRACEABILITY_RULE',
      message: 'Si requiere vencimiento, debe requerir lote',
    });
  }
  if (dto.diasAlertaVencimiento !== undefined && dto.diasAlertaVencimiento <= 0) {
    throw new BadRequestException('diasAlertaVencimiento debe ser mayor a 0');
  }
}
```

- **Por qué validar también en update:** el cambio puede venir solo (`requiereVencimiento: true`) y
  dejar una combinación inválida con el valor actual de `requiereLote`. Cargar el producto, fusionar y
  validar el resultado antes de escribir.
- **Resultado esperado:** nunca se llega al `422`/`23514` por esta regla.

**Paso 4 — Crear y actualizar con `db.orm`**

```ts
async create(dto: CreateProductoDto) {
  validarCoherencia(dto);
  await this.verificarCategoria(dto.categoriaId);
  return db.orm.public.Productos.create({
    categoriaId: dto.categoriaId,
    codigo: dto.codigo,
    nombre: dto.nombre,
    principioActivo: dto.principioActivo ?? null,
    presentacion: dto.presentacion ?? null,
    unidadMedida: dto.unidadMedida,
    admiteFraccion: dto.admiteFraccion ?? false,
    requiereLote: dto.requiereLote ?? true,
    requiereVencimiento: dto.requiereVencimiento ?? true,
    stockMinimoGlobal: dto.stockMinimoGlobal ?? '0',
    diasAlertaVencimiento: dto.diasAlertaVencimiento ?? 30,
  });
}
```

- **Sobre `stockMinimoGlobal`:** se pasa el **string** tal como llegó; el codec `pg/numeric` lo convierte
  a `NUMERIC(12,2)`. No hacer `Number(dto.stockMinimoGlobal)`.
- **Código duplicado:** `uq_productos_codigo` lanza `23505`; el filtro global responde 409
  `DUPLICATE_RESOURCE`. No hace falta capturarlo, pero se puede mejorar el mensaje.
- **Update de trazabilidad:** si el producto tiene historial, el trigger lanza `23001` y el filtro
  responde 409. El service **no** intenta evitarlo consultando historial: la fuente de verdad es la base.

**Paso 5 — Búsqueda/autocompletado con SQL builder**

```ts
const productos = db.sql.public.productos;

const plan = productos
  .select('id', 'codigo', 'nombre', 'principioActivo', 'requiereLote', 'requiereVencimiento')
  .where((f, fns) => {
    const filtros = [fns.eq(f.activo, activo)];
    if (categoriaId) filtros.push(fns.eq(f.categoriaId, categoriaId));
    if (search) {
      filtros.push(
        fns.or(
          fns.ilike(f.codigo, `%${search}%`),
          fns.ilike(f.nombre, `%${search}%`),
        ),
      );
    }
    return fns.and(...filtros);
  })
  .orderBy((f) => f.nombre, { direction: 'asc' })
  .limit(limit)
  .offset((page - 1) * limit)
  .build();

const filas = await db.query(plan);
```

- **Nota de API:** verificar la firma exacta de `fns.ilike`, `fns.or` y `fns.and` con
  `npx tsc --noEmit`. Si el builder no las expone, usar `db.raw.sql` con parámetros; **no** concatenar
  texto en SQL (inyección).
- **Por qué `ILIKE`:** la búsqueda debe ser insensible a mayúsculas.
- **Resultado esperado:** `GET /productos?search=amox` devuelve las coincidencias por código o nombre.

**Paso 6 — Categorías**

- `GET /categorias`: lista activas, permiso `CONSULTAR`.
- `POST /categorias` y `PATCH /categorias/:id`: permiso `CREAR_EDITAR`.
- Nombre único (`uq_categorias_producto_nombre`) → 409 si se repite.
- No borrar categorías con productos: `activo = false` (hay `onDelete: Restrict`).

**Paso 7 — Controllers y permisos**

```ts
@ApiTags('productos')
@Controller('productos')
export class ProductosController {
  @Get()
  @RequirePermissions('CONSULTAR')
  findAll(@Query() query: ListProductosQuery) { return this.service.findAll(query); }

  @Post()
  @RequirePermissions('CREAR_EDITAR')
  create(@Body() dto: CreateProductoDto, @CurrentUser() user: AuthUser) {
    return this.service.create(dto, user);
  }

  @Patch(':id')
  @RequirePermissions('CREAR_EDITAR')
  update(@Param('id', ParseIntPipe) id: number, @Body() dto: UpdateProductoDto) {
    return this.service.update(id, dto);
  }
}
```

- **Resultado esperado:** `GET/POST/PATCH /api/v1/productos` y `/api/v1/categorias` en Swagger.

#### F. Pruebas

1. Crear producto con `requiereVencimiento: true` y `requiereLote: false` → 400.
2. Crear producto válido → 201 con `stockMinimoGlobal` como string.
3. `codigo` duplicado → 409 `DUPLICATE_RESOURCE`.
4. `categoriaId` inexistente → 400/409 (FK).
5. Producto con historial + `PATCH requiereLote` → 409 `IMMUTABLE_RECORD_VIOLATION`.
6. `GET /productos?search=` filtra por código y por nombre.
7. `GET /productos?categoria_id=` y `activo=false` filtran correctamente.
8. Usuario sin `CREAR_EDITAR` → 403.
9. Paginación devuelve `total`, `page`, `limit`, `totalPages`.

#### G. Criterios de aceptación

1. CRUD de categorías y productos funciona y está documentado.
2. Se valida `NOT requiereVencimiento OR requiereLote` antes de llegar a la base.
3. El 409 por inmutabilidad de trazabilidad se propaga con el código de error correcto.
4. La búsqueda cubre código y nombre, sin distinguir mayúsculas.
5. Los productos no se borran: se inactivan.
6. El decimal se maneja como string de punta a punta.
7. Tests unitarios del service y de la validación de coherencia.

#### H. Errores frecuentes

- **Convertir `stockMinimoGlobal` a `number`:** pierde exactitud y rompe el tipo esperado por el codec.
- **Validar solo el DTO en update:** hay que fusionar con el valor actual antes de validar coherencia.
- **Intentar “arreglar” el 409 de inmutabilidad con un `UPDATE` condicional:** la base lo bloquea; la
  salida correcta es inactivar y crear otro producto.
- **Concatenar `search` en SQL:** inyección. Usar parámetros o las funciones del builder.
- **Borrar categorías:** falla por `Restrict`.

#### I. Resultado final

Existe el catálogo maestro con categorías, productos, autocompletado y respeto de la trazabilidad. Es la
precondición de T1.8, T1.9 y de todo F2.

#### J. Documentación y entrega

- Swagger de productos y categorías con 200/201/400/403/409.
- Nota sobre la regla de inactivar en lugar de modificar trazabilidad.
- Commit: `feat(catalog): CRUD de categorías y productos con trazabilidad (T1.7)`.

---

### T1.8 — `GET /lotes` con vigencia y `POST /lotes`

**Responsable:** Ignacio.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Listar lotes por producto con su clasificación de vigencia (`VIGENTE`, `PROXIMO_VENCER`, `VENCIDO`) y
dar de alta lotes validando que `(producto_id, numero_lote)` sea único y que la relación lote/vencimiento
sea coherente con el producto.

#### B. ¿Por qué necesitamos hacerlo?

El vencimiento es la variable central de FEFO y de las alertas. Si un lote se da de alta con un número
duplicado o sin la fecha que el producto exige, el motor FEFO y el cron de vencimientos trabajan sobre
datos ambiguos. La clasificación de vigencia es, además, lo que ven los operadores en pantalla.

#### C. Conceptos que debemos conocer

- **Vigencia calculada, no almacenada**: no existe una columna “estado”; se deriva en la consulta con
  `CURRENT_DATE` (zona Argentina), según BR-008 y el spec §4.3:
  - `VENCIDO`: `fecha_vencimiento < CURRENT_DATE`.
  - `PROXIMO_VENCER`: `fecha_vencimiento BETWEEN CURRENT_DATE AND CURRENT_DATE + dias_alerta_vencimiento`.
  - `VIGENTE`: `fecha_vencimiento IS NULL` o posterior a esa ventana.
- **`dias_alerta_vencimiento`** es un atributo del producto, no del lote.
- **Unicidad compuesta**: `uq_lotes_producto_numero (producto_id, numero_lote)`. El mismo número de lote
  puede existir para otro producto, pero no para el mismo.
- **Coherencia lote/vencimiento** (BR-004): si el producto tiene `requiere_vencimiento = TRUE`, el lote
  debe traer `fecha_vencimiento`. Si el producto tiene `requiere_lote = FALSE`, no debería crearse un
  lote, y los movimientos usan `lote_id = NULL`.

#### D. Preparación

- T1.7 terminada (productos y categorías).
- Revisar `idx_lotes_fefo (producto_id, fecha_vencimiento) WHERE activo = true`.
- Tener al menos un producto con `requiere_lote` y uno sin lote para probar ambos caminos.

#### E. Implementación paso a paso

**Paso 1 — DTOs**

```ts
// create-lote.dto.ts
export class CreateLoteDto {
  @IsInt() @IsPositive()
  producto_id: number;

  @IsString() @MinLength(1) @MaxLength(60)
  numero_lote: string;

  @IsOptional() @IsISO8601()
  fecha_vencimiento?: string; // 'YYYY-MM-DD'

  @IsOptional() @IsString() @MaxLength(255)
  observaciones?: string;
}
```

- `ListLotesQuery`: `producto_id?`, `estado?` (`VIGENTE|PROXIMO_VENCER|VENCIDO`), `activo?`,
  paginación.
- **Por qué `IsISO8601` y no `@IsDate`:** la fecha llega como texto `YYYY-MM-DD`; no queremos que el
  pipe la convierta a `Date` con hora y zona.

**Paso 2 — Consulta con vigencia calculada**

```ts
const lotes = db.sql.public.lotes;
const productos = db.sql.public.productos;

const dias = productos.columns.diasAlertaVencimiento;

const plan = lotes
  .innerJoin(productos, (f, fns) => fns.eq(f.productoId, productos.columns.id))
  .select('id', 'productoId', 'numeroLote', 'fechaVencimiento', 'fechaIngreso', 'activo')
  .select('diasAlerta', dias)
  .select('estado', (f, fns) =>
    fns.raw`CASE
      WHEN ${f.fechaVencimiento} IS NULL THEN 'VIGENTE'
      WHEN ${f.fechaVencimiento} < CURRENT_DATE THEN 'VENCIDO'
      WHEN ${f.fechaVencimiento} <= CURRENT_DATE + ${dias} THEN 'PROXIMO_VENCER'
      ELSE 'VIGENTE'
    END`.returns('pg/text@1'),
  )
  .where((f, fns) => {
    const filtros = [];
    if (productoId) filtros.push(fns.eq(f.productoId, productoId));
    if (activo !== undefined) filtros.push(fns.eq(f.activo, activo));
    return filtros.length ? fns.and(...filtros) : undefined;
  })
  .orderBy((f) => f.fechaVencimiento, { direction: 'asc', nulls: 'last' })
  .build();

const filas = await db.query(plan);
```

- **Nota de API:** el fragmento `fns.raw` dentro de `.select(...)` es la forma documentada de expresar
  SQL que el builder no cubre; termina con `.returns(codecId)`. Verificar la firma exacta en
  `node_modules/@prisma/orm-postgres/skills/prisma-8/references/queries*.md` antes de codificar. Si
  resulta más simple, usar `db.raw.sql` con un `CASE` completo y `.returnsRow({...})`.
- **Filtro por estado:** aplicar `WHERE` sobre la expresión calculada o filtrar en el service. Para el
  MVP, filtrar en el service es aceptable si el volumen es bajo; dejar anotado que a mayor volumen
  conviene filtrar en SQL.
- **Resultado esperado:** cada lote trae `estado` y `diasAlerta`.

**Paso 3 — Alta de lote**

1. Cargar el producto. Si no existe o `activo = false` → 400/404.
2. Si `requiere_vencimiento = true` y no viene `fecha_vencimiento` → 400
   `INVALID_BATCH_TRACEABILITY`.
3. Si `requiere_lote = false` → 400: el producto no usa lotes.
4. Crear con `db.orm.public.Lotes.create(...)`.
5. `(producto_id, numero_lote)` duplicado → 23505 → 409; el filtro global ya lo traduce.

```ts
const lote = await db.orm.public.Lotes.create({
  productoId: dto.producto_id,
  numeroLote: dto.numero_lote,
  fechaVencimiento: dto.fecha_vencimiento ?? null,
  observaciones: dto.observaciones ?? null,
});
```

- **Sobre `fechaVencimiento`:** es `Date` en el contrato (`@db.Date`); pasar el string `YYYY-MM-DD`
  funciona a través del codec de fecha. No construir `new Date('2026-01-01')` y luego formatear, porque
  la conversión a UTC puede correr el día.
- **Resultado esperado:** `POST /lotes` devuelve 201 o 409 si se repite el número.

**Paso 4 — Permisos**

- `GET /lotes`: `CONSULTAR`.
- `POST /lotes`: `CREAR_EDITAR`.
- **Resultado esperado:** Enfermería puede consultar pero no dar de alta.

#### F. Pruebas

1. Producto con `requiere_vencimiento=true` y alta sin fecha → 400.
2. Producto con `requiere_lote=false` y alta de lote → 400.
3. Lote duplicado `(producto, número)` → 409.
4. Mismo número de lote para otro producto → 201.
5. `GET /lotes?producto_id=` devuelve `VENCIDO`, `PROXIMO_VENCER` y `VIGENTE` según corresponda.
6. `GET /lotes?estado=VENCIDO` filtra correctamente.
7. Lote con `fecha_vencimiento = NULL` → `VIGENTE`.
8. Sin permiso `CREAR_EDITAR` → 403.

#### G. Criterios de aceptación

1. `GET /api/v1/lotes` y `POST /api/v1/lotes` existen y están documentados.
2. La vigencia se calcula contra `CURRENT_DATE` y `dias_alerta_vencimiento`.
3. Se valida unicidad y coherencia lote/vencimiento.
4. Las fechas se manejan sin corrimiento por zona horaria.
5. Tests unitarios de clasificación de vigencia (los tres casos y el `NULL`).

#### H. Errores frecuentes

- **Guardar el estado de vigencia en una columna:** se desactualiza todos los días.
- **Comparar con `new Date()` en JavaScript:** usar `CURRENT_DATE` en SQL.
- **Olvidar `dias_alerta_vencimiento`:** un producto con 60 días de alerta se trataría como 30.
- **Convertir `YYYY-MM-DD` con `new Date(...)` y `toISOString()`:** corrimiento de un día.
- **Permitir lotes para productos sin lote:** rompe la terna de stock.

#### I. Resultado final

El catálogo de lotes está operativo, con vigencia correcta y validaciones de unicidad y trazabilidad.
Habilita T2.6 (alta/reutilización de lote en INGRESO) y T3.3 (cron de vencimientos).

#### J. Documentación y entrega

- Swagger con filtros y ejemplos de los tres estados.
- Documentar la regla de coherencia lote/vencimiento.
- Commit: `feat(batches): lotes con vigencia calculada y validaciones (T1.8)`.

---

### T1.9 — `AuditService` + `AuditInterceptor` + `GET /auditoria`

**Responsable:** Ignacio.
**Estado:** Pendiente. No existe `src/common/interceptors/` ni servicio de auditoría.

#### A. ¿Qué queremos lograr?

Registrar en `auditoria_logs` las operaciones relevantes (`EXITO`, `RECHAZADO`, `ERROR`) con usuario,
acción, entidad, snapshots JSONB e IP, y exponer una consulta filtrable protegida por `VER_AUDITORIA`.

#### B. ¿Por qué necesitamos hacerlo?

Es un requisito institucional (BR-033) y una herramienta de investigación: quién movió stock, quién
intentó algo sin permiso, qué falló. Además, T2.7 y T3.6 dependen de esta pieza para auditar rechazos y
procesos automáticos.

#### C. Conceptos que debemos conocer

- **`auditoria_logs` es append-only**: un trigger bloquea `UPDATE`, `DELETE` y `TRUNCATE`. Solo se
  insertan filas.
- **`resultado`** admite `EXITO`, `RECHAZADO`, `ERROR`.
- **`estado_anterior` / `estado_posterior`**: `JSONB`. Sirven para guardar un *snapshot* del recurso
  antes y después. **Nunca** contraseñas ni hashes.
- **Interceptors**: envuelven al handler. `intercept` recibe un `Observable`; se puede usar `tap` para
  registrar el éxito y `catchError` para registrar errores.
- **Límite importante**: los guards corren **antes** que los interceptors. Un 401/403 de guard **no**
  pasa por el interceptor. Por eso el `AuditService` debe ser invocable desde los guards (ver R-12). El
  interceptor cubre el éxito y los errores lanzados dentro del handler.
- **IP**: `request.ip` o `x-forwarded-for` si hay proxy. Guardar en `ip_origen` (varchar 45).

#### D. Preparación

- T0.4 (filtro global) y T1.3 (guards) listos o en curso.
- Revisar `AuditoriaLogs` en `contract.prisma`.
- Acordar con Kevin la forma de invocar `AuditService` desde los guards (interfaz y parámetros).
- `npm test` en verde.

#### E. Implementación paso a paso

**Paso 1 — Interfaz y servicio**

```ts
// src/common/audit/audit.types.ts
export type AuditResultado = 'EXITO' | 'RECHAZADO' | 'ERROR';

export interface AuditRegistro {
  usuarioId?: number | null;
  usernameIntentado?: string | null;
  accion: string;
  entidadAfectada: string;
  entidadId?: string | null;
  resultado: AuditResultado;
  detalleError?: string | null;
  estadoAnterior?: unknown;
  estadoPosterior?: unknown;
  ipOrigen?: string | null;
}

export interface AuditActor {
  id: number | null;
  username: string | null;
}
```

```ts
// src/common/audit/audit.service.ts
import { Injectable, Logger } from '@nestjs/common';
import { db } from '../../prisma/db';
import type { AuditRegistro } from './audit.types';

@Injectable()
export class AuditService {
  private readonly logger = new Logger(AuditService.name);

  async registrar(registro: AuditRegistro): Promise<void> {
    try {
      await db.orm.public.AuditoriaLogs.create({
        usuarioId: registro.usuarioId ?? null,
        usernameIntentado: registro.usernameIntentado ?? null,
        accion: registro.accion,
        entidadAfectada: registro.entidadAfectada,
        entidadId: registro.entidadId ?? null,
        resultado: registro.resultado,
        detalleError: registro.detalleError ?? null,
        estadoAnterior: registro.estadoAnterior ?? null,
        estadoPosterior: registro.estadoPosterior ?? null,
        ipOrigen: registro.ipOrigen ?? null,
      });
    } catch (error) {
      // La auditoría nunca debe tumbar la operación principal.
      this.logger.error(
        `No se pudo registrar auditoría: ${(error as Error).message}`,
        (error as Error).stack,
      );
    }
  }
}
```

- **Por qué no propaga el error:** si falla la auditoría, la transacción de negocio no debe revertirse
  por eso. Se registra en el logger como respaldo. (En un entorno con requisitos más estrictos, se
  podría decidir lo contrario; documentarlo.)
- **`entidadId` es string:** para claves compuestas usar `rol_id:2,permiso_id:5`.
- **Resultado esperado:** cualquier módulo puede inyectar `AuditService` y registrar.

**Paso 2 — Interceptor**

```ts
// src/common/interceptors/audit.interceptor.ts
import {
  CallHandler, ExecutionContext, Injectable, NestInterceptor,
} from '@nestjs/common';
import { Observable, tap, catchError, throwError } from 'rxjs';
import { AuditService } from '../audit/audit.service';
import type { AuthUser } from '../types/auth-user';

@Injectable()
export class AuditInterceptor implements NestInterceptor {
  constructor(private readonly audit: AuditService) {}

  intercept(context: ExecutionContext, next: CallHandler): Observable<unknown> {
    const req = context.switchToHttp().getRequest<{
      user?: AuthUser; method: string; originalUrl: string; ip?: string;
    }>();
    const inicio = Date.now();

    return next.handle().pipe(
      tap((data) => {
        void this.audit.registrar({
          usuarioId: req.user?.id ?? null,
          accion: `${req.method} ${req.originalUrl}`,
          entidadAfectada: 'endpoint',
          resultado: 'EXITO',
          estadoPosterior: { duracionMs: Date.now() - inicio },
          ipOrigen: req.ip ?? null,
        });
      }),
      catchError((error: unknown) => {
        void this.audit.registrar({
          usuarioId: req.user?.id ?? null,
          accion: `${req.method} ${req.originalUrl}`,
          entidadAfectada: 'endpoint',
          resultado: 'ERROR',
          detalleError: error instanceof Error ? error.message.slice(0, 255) : 'Error desconocido',
          ipOrigen: req.ip ?? null,
        });
        return throwError(() => error);
      }),
    );
  }
}
```

- **Advertencia de diseño:** auditar **todos** los endpoints con un interceptor global genera mucho
  ruido y puede duplicar lo que ya registra el service (movimientos, login, usuarios). Para el MVP, hay
  dos opciones:
  1. Aplicarlo solo a controladores seleccionados con `@UseInterceptors(AuditInterceptor)`.
  2. Aplicarlo global y que cada service evite duplicar.
- **Recomendación:** usar `@AuditAction('ACCION')` (el decorador ya existe en
  `src/common/decorators/audit-action.decorator.ts`) para que el interceptor lea la acción y solo audite
  cuando el endpoint lo declare. Revisar ese decorador antes de implementar y coordinar con Rebeca.
- **Resultado esperado:** un endpoint marcado deja una fila `EXITO`; un error del handler deja `ERROR`.

**Paso 3 — Errores y rechazos de guard**

- El interceptor **no** captura lo que lanzan los guards. Para cumplir BR-023:
  - En T1.3, `PermissionsGuard` y `SectorScopeGuard` llaman a `AuditService.registrar({ resultado:
    'RECHAZADO', accion: 'ACCESO_DENEGADO', entidadAfectada: 'endpoint', ... })` antes de lanzar 403.
  - Alternativamente, un `ExceptionFilter` global puede registrar cualquier `HttpException` de
    seguridad. Si se elige esta vía, coordinar con Rebeca (dueña del filtro PG) para no duplicar.
- **Resultado esperado:** un 403 queda auditado aunque el interceptor no se ejecute.

**Paso 4 — `GET /auditoria`**

```ts
// src/modules/audit/auditoria.controller.ts
@ApiTags('auditoria')
@Controller('auditoria')
export class AuditoriaController {
  @Get()
  @RequirePermissions('VER_AUDITORIA')
  findAll(@Query() query: ListAuditoriaQuery) {
    return this.service.findAll(query);
  }
}
```

- Filtros: `usuario_id`, `accion`, `entidad_afectada`, `entidad_id`, `resultado`, `desde`, `hasta`,
  paginación.
- Orden descendente por `fecha_hora` (lo más reciente primero).
- Incluir `usuario` (username) para que el operador sepa quién fue.
- **Resultado esperado:** solo Administrador y Responsable de Farmacia (`VER_AUDITORIA`) pueden
  consultar.

**Paso 5 — Registro en `AppModule`**

- `AuditService` como provider global (o exportado por un `AuditModule`).
- Si se aplica el interceptor global: `{ provide: APP_INTERCEPTOR, useClass: AuditInterceptor }`.
- **Resultado esperado:** el servicio está disponible para guards y services.

#### F. Pruebas

1. `AuditService.registrar` inserta una fila con los campos correctos.
2. Si la base falla, el servicio no propaga y la operación principal continúa.
3. El interceptor registra `EXITO` en un handler exitoso y `ERROR` en uno que lanza.
4. Un 403 de guard queda `RECHAZADO` (integración con T1.3).
5. `GET /auditoria` filtra por usuario, acción, resultado y rango de fechas.
6. Sin `VER_AUDITORIA` → 403.
7. `UPDATE`/`DELETE` sobre `auditoria_logs` es rechazado por la base (verificar en T4.1).

#### G. Criterios de aceptación

1. Existe `AuditService` con `registrar(...)` y es reutilizable por guards y services.
2. Existe un mecanismo de auditoría automática para endpoints declarados.
3. `GET /api/v1/auditoria` filtra y pagina, protegido por `VER_AUDITORIA`.
4. Nunca se guardan contraseñas ni hashes.
5. Los rechazos de seguridad quedan auditados como `RECHAZADO`.
6. La auditoría no rompe la operación si falla su propia escritura.
7. Tests unitarios del servicio y del interceptor.

#### H. Errores frecuentes

- **Auditar todo globalmente sin criterio:** ruido y duplicados.
- **Guardar el body completo como snapshot:** puede contener contraseñas. Elegir campos explícitos.
- **Asumir que el interceptor captura 401/403 de guards:** no ocurre.
- **Propagar el error de auditoría:** tumba operaciones válidas.
- **Actualizar un log:** la base lo bloquea.
- **Guardar `usuarioId` de un login fallido:** usar `usernameIntentado` (puede no existir el usuario).

#### I. Resultado final

La bitácora es confiable, consultable y append-only. Habilita T2.7 (rechazos transaccionales), T3.6
(procesos automáticos) y T4.3 (RBAC auditado).

#### J. Documentación y entrega

- `AuditService`, interceptor y módulo `audit`.
- Convención de `accion` y `entidadAfectada` documentada.
- Swagger de `GET /auditoria`.
- Commit: `feat(audit): servicio, interceptor y consulta de auditoría (T1.9)`.

---

### T1.10 — Utilidades de validación aritmética (`pg/numeric`)

**Responsable:** Rebeca.
**Estado:** Pendiente. La guía ya propone una implementación de referencia en la sección 0.5.c; esta
tarea la formaliza en el repositorio con tests.

#### A. ¿Qué queremos lograr?

Tener un módulo único de utilidades para: convertir decimales `NUMERIC(12,2)` a una representación
exacta, operar sin pérdida, volver a string decimal y validar fraccionamiento según
`admite_fraccion = FALSE`.

#### B. ¿Por qué necesitamos hacerlo?

El stock se calcula como `cantidad_anterior + (signo * cantidad)`. Si se usa `number`, `0.1 + 0.2`
produce `0.30000000000000004` y el `CHECK chk_detalles_resultado` puede fallar o aceptar diferencias.
Además, BR-006/BR-007 exigen que un producto no fraccionable solo admita cantidades enteras. Todo el
motor de F2 depende de esta utilidad.

#### C. Conceptos que debemos conocer

- **`pg/numeric`**: el codec de Prisma 8 devuelve el valor como **string** (por ejemplo `"12.50"`).
- **Centesimal**: representar el valor como `BigInt` de centésimas. `"12.50"` → `1250n`.
- **`admite_fraccion = FALSE`**: la cantidad debe ser múltiplo de 1; en centésimas, `valor % 100n === 0n`.
- **Redondeo**: no se redondea silenciosamente. Si llega un valor con más de 2 decimales, se rechaza
  con error de validación. La base también lo rechazaría por escala.

#### D. Preparación

- Node `^22.18` (BigInt disponible).
- `src/common/utils/` existente.
- Acordar el nombre del archivo con el equipo: se propone `src/common/utils/decimal.util.ts`.

#### E. Implementación paso a paso

**Paso 1 — Crear `decimal.util.ts`**

Incluir exactamente las funciones de la sección 0.5.c (`aCentesimas`, `aDecimal`, `esEntero`) y agregar:

```ts
export class DecimalInvalidoError extends Error {}

export function validarFraccionamiento(
  cantidad: string,
  admiteFraccion: boolean,
): void {
  let centesimas: bigint;
  try {
    centesimas = aCentesimas(cantidad);
  } catch {
    throw new DecimalInvalidoError(`Cantidad inválida: ${cantidad}`);
  }
  if (centesimas <= 0n) {
    throw new DecimalInvalidoError('La cantidad debe ser mayor a 0');
  }
  if (!admiteFraccion && !esEntero(centesimas)) {
    throw new DecimalInvalidoError(
      'El producto no admite fraccionamiento: la cantidad debe ser entera',
    );
  }
}

export function sumar(a: string, b: string): string {
  return aDecimal(aCentesimas(a) + aCentesimas(b));
}

export function restar(a: string, b: string): string {
  return aDecimal(aCentesimas(a) - aCentesimas(b));
}

export function multiplicarPorSigno(cantidad: string, signo: 1 | -1): string {
  const c = aCentesimas(cantidad);
  return aDecimal(signo === 1 ? c : -c);
}

export function comparar(a: string, b: string): -1 | 0 | 1 {
  const ca = aCentesimas(a);
  const cb = aCentesimas(b);
  if (ca < cb) return -1;
  if (ca > cb) return 1;
  return 0;
}
```

- **Por qué `comparar` y no `a < b`:** los strings se comparan lexicográficamente (`"10" < "9"` es
  `true`). Siempre convertir a centésimas.
- **Resultado esperado:** utilidades sin dependencias externas, testeables sin base.

**Paso 2 — Dónde se usa**

| Uso | Función |
| :--- | :--- |
| Validar ítems de movimiento | `validarFraccionamiento` |
| Calcular `cantidad_resultante` | `sumar` / `restar` / `multiplicarPorSigno` |
| Comparar con el umbral | `comparar` |
| Estado de stock (`<0`, `<= umbral`) | `comparar` |
| FEFO: repartir cantidades | `aCentesimas` / `aDecimal` |

- **Resultado esperado:** ningún módulo hace aritmética de stock con `number`.

**Paso 3 — Integración con validación de DTO**

- Los DTOs de cantidad usan `@IsNumberString()` y una validación de formato `^\d+(\.\d{1,2})?$`.
- La regla de fraccionamiento se aplica en el service, porque necesita el producto
  (`admite_fraccion`). El DTO no puede saberlo.
- **Resultado esperado:** un producto no fraccionable con `cantidad: 1.5` devuelve 400/422 con mensaje
  claro, sin llegar a la base.

#### F. Pruebas

1. `aCentesimas('12.5') === 1250n`, `aCentesimas('0.25') === 25n`, `aCentesimas('-3.00') === -300n`.
2. `aDecimal(1250n) === '12.50'`, `aDecimal(-25n) === '-0.25'`.
3. `aCentesimas('1.234')` lanza error (más de 2 decimales).
4. `sumar('100.10', '0.20') === '100.30'` (no `100.30000000000001`).
5. `validarFraccionamiento('1.5', false)` lanza; `('2', false)` no.
6. `validarFraccionamiento('1.5', true)` no lanza.
7. `comparar('10', '9') === 1` (no comparación lexicográfica).
8. `multiplicarPorSigno('5.00', -1) === '-5.00'`.

#### G. Criterios de aceptación

1. Existe `decimal.util.ts` con tests completos.
2. Ninguna operación de stock usa `number`.
3. El fraccionamiento se valida contra `admite_fraccion`.
4. Los errores de formato son claros y no llegan a la base.
5. El módulo es importable desde `movements`, `stock`, `alerts` y `reports`.

#### H. Errores frecuentes

- **Usar `parseFloat` “solo para comparar”:** es la misma pérdida de precisión.
- **Redondear con `toFixed(2)`:** oculta un dato inválido en lugar de rechazarlo.
- **Comparar strings decimales con `<`/`>`:** error silencioso.
- **Validar fraccionamiento en el DTO:** no hay acceso al producto.
- **Aceptar cantidades negativas en el DTO:** la cantidad del detalle siempre es positiva; el signo es
  un campo aparte.

#### I. Resultado final

Existe una única forma correcta de operar con decimales en todo el backend. Es la base de T2.3/T2.4 y
de los reportes.

#### J. Documentación y entrega

- `src/common/utils/decimal.util.ts` + `.spec.ts`.
- Nota en el README o en `src/common/README.md` sobre “no usar `number` para stock”.
- Commit: `feat(common): utilidades decimales exactas para stock (T1.10)`.

---

### T1.11 — Interfaz `AlertEvaluatorService`

**Responsable:** Rebeca.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Definir el contrato y una primera implementación del servicio que, **dentro de la transacción de un
movimiento**, evalúa el stock resultante y crea o resuelve alertas de `STOCK_NEGATIVO` y `STOCK_BAJO`.

#### B. ¿Por qué necesitamos hacerlo?

BR-029 exige que las alertas de stock se evalúen en la misma transacción del movimiento: si el
movimiento se revierte, la alerta también. Si se evaluara “después”, podría quedar una alerta de un
movimiento que nunca existió, o faltar la de uno confirmado. Es la interfaz que T2.3 invocará y que T3.1
completará con la lógica de resolución.

#### C. Conceptos que debemos conocer

- **Evaluación síncrona**: se ejecuta en el mismo `tx` que el movimiento, antes del `COMMIT`.
- **`StockEvaluationEvent`** (ya existe en `src/common/contracts/stock-evaluation-event.ts`): contiene
  `movimientoId`, `productoId`, `sectorId`, `loteId`, cantidades, `stockTotal` y `umbralMinimo`.
- **Umbral**: `stock.stock_minimo_sector` si no es `NULL`; si no, `productos.stock_minimo_global`.
- **Stock global consolidado**: suma de `stock.cantidad` de todas las ternas del producto (todos los
  sectores y lotes). Es lo que decide `STOCK_BAJO` global.
- **Idempotencia**: el índice parcial `uq_alertas_abiertas` impide dos alertas abiertas iguales. Se usa
  `INSERT ... ON CONFLICT DO NOTHING`.
- **Resolución automática**: cuando el stock vuelve a estar por encima del umbral, la alerta abierta se
  marca `RESUELTA` con `usuario_resolucion_id = NULL`.

#### D. Preparación

- T0.6 terminada (contratos) — lo está.
- Revisar `Alertas` en `contract.prisma` y los `CHECK` de estado/tipo/severidad.
- Revisar `uq_alertas_abiertas` (índice parcial único con `NULLS NOT DISTINCT`).
- Coordinar con T2.3 el momento exacto de la invocación.

#### E. Implementación paso a paso

**Paso 1 — Interfaz**

```ts
// src/common/contracts/alert-evaluator.ts
import type { PrismaTransaction } from './prisma-transaction';
import type { StockEvaluationEvent } from './stock-evaluation-event';

export interface AlertEvaluator {
  evaluarStock(
    tx: PrismaTransaction,
    evento: StockEvaluationEvent,
  ): Promise<void>;
}
```

- **Resultado esperado:** T2.3 depende de la interfaz, no de la implementación concreta.

**Paso 2 — Esqueleto del servicio**

```ts
// src/modules/alerts/alert-evaluator.service.ts
import { Injectable } from '@nestjs/common';
import type { AlertEvaluator } from '../../common/contracts/alert-evaluator';
import type { PrismaTransaction } from '../../common/contracts/prisma-transaction';
import type { StockEvaluationEvent } from '../../common/contracts/stock-evaluation-event';

@Injectable()
export class AlertEvaluatorService implements AlertEvaluator {
  async evaluarStock(tx: PrismaTransaction, evento: StockEvaluationEvent): Promise<void> {
    // Implementación completa en T3.1.
    // Contrato: no lanzar por alertas duplicadas; usar ON CONFLICT DO NOTHING.
  }
}
```

- **Por qué el esqueleto ahora:** permite que T2.3 lo inyecte y que las pruebas del motor usen un
  *stub*. En T3.1 se completa la lógica.
- **Resultado esperado:** el motor compila contra la interfaz.

**Paso 3 — Definir el comportamiento esperado (documentar en el código)**

| Situación | Acción |
| :--- | :--- |
| `cantidad_resultante < 0` en la terna | Crear/mantener `STOCK_NEGATIVO`, severidad `CRITICA`. |
| `cantidad_resultante >= 0` en la terna | Resolver alertas abiertas `STOCK_NEGATIVO` de esa terna. |
| `stockTotal <= umbralMinimo` | Crear/mantener `STOCK_BAJO`, severidad `ALTA`. |
| `stockTotal > umbralMinimo` | Resolver alertas abiertas `STOCK_BAJO`. |
| Ya existe alerta abierta igual | No duplicar (`ON CONFLICT DO NOTHING`). |

- **Resultado esperado:** T3.1 implementa exactamente esta tabla.

**Paso 4 — Pruebas con stub en T2.3**

- En los tests del motor, reemplazar `AlertEvaluatorService` por un doble que registre las llamadas.
- Verificar que se invoca una vez por terna afectada y dentro de la transacción.
- **Resultado esperado:** el motor se prueba sin depender de la lógica de alertas.

#### F. Pruebas

1. La interfaz compila y `AlertEvaluatorService` la implementa.
2. El stub recibe el `StockEvaluationEvent` con los campos correctos.
3. (En T3.1) se crean y resuelven alertas según la tabla.
4. (En T3.1) dos evaluaciones seguidas no duplican alertas abiertas.

#### G. Criterios de aceptación

1. Existe la interfaz `AlertEvaluator` en `src/common/contracts/`.
2. `AlertEvaluatorService` la implementa y está registrado en un módulo.
3. El contrato deja explícito que se ejecuta dentro de la transacción.
4. T2.3 puede inyectarlo y testearlo con un stub.
5. La lógica completa queda trazada a T3.1.

#### H. Errores frecuentes

- **Evaluar alertas fuera de la transacción:** alertas huérfanas o faltantes.
- **Lanzar por duplicado:** el `ON CONFLICT DO NOTHING` lo evita; no convertir el duplicado en error.
- **Usar solo el stock de la terna para `STOCK_BAJO`:** el umbral global se compara contra el
  consolidado del producto.
- **Olvidar `usuario_resolucion_id = NULL`:** una resolución automática no tiene usuario humano.

#### I. Resultado final

El contrato de evaluación de alertas existe y el motor puede integrarse sin esperar la lógica completa.

#### J. Documentación y entrega

- Interfaz + esqueleto + registro en módulo.
- Nota de que la implementación es T3.1.
- Commit: `feat(alerts): contrato de evaluación síncrona de stock (T1.11)`.

### Cierre de Fase 1

Se puede avanzar a F2 cuando:

- Los cuatro guards están globalizados y el login funciona (T1.1–T1.3).
- Existen usuarios, sectores, productos, lotes, stock y auditoría consultables (T1.4–T1.9).
- Las utilidades decimales tienen tests (T1.10) y el contrato de alertas existe (T1.11).
- `npm test`, `npm run lint` y `npx tsc --noEmit` están en verde.

---

## Fase 2 — Motor Transaccional de Movimientos (Núcleo Crítico)

**Objetivo:** ejecutar de forma atómica, concurrente e inmutable los 8 tipos de movimiento de stock.

**Depende de:** F1 completo (especialmente T1.3, T1.6, T1.8, T1.10 y T1.11).

**Criterio de aceptación de la fase:** los 8 tipos funcionan end-to-end, bajo concurrencia, respetando
`cantidad_resultante = cantidad_anterior + (signo × cantidad)`, FEFO e inmutabilidad estricta.

### Antes de escribir una línea: el orden correcto de la transacción

El spec §4.4 tiene una contradicción (R-05): dice insertar la cabecera en el paso 3 y calcular el flag
`genero_stock_negativo` en el paso 6. Como `movimientos` es append-only (un trigger bloquea `UPDATE`),
**no se puede** insertar primero y corregir después. El orden que hay que implementar es:

```text
1. Validar cabecera, permisos y tipo de movimiento.
2. Validar ítems (producto activo, fraccionamiento, coherencia lote/tipo).
3. Resolver lotes (FEFO o manual) y bloquear cada fila de stock con FOR UPDATE,
   creando la fila con INSERT ... ON CONFLICT DO NOTHING si no existe.
4. Calcular EN MEMORIA, para cada línea, cantidad_anterior y cantidad_resultante.
5. Determinar si alguna línea queda negativa y si el usuario puede (PERMITIR_NEGATIVO).
6. Insertar UNA sola vez la cabecera con genero_stock_negativo definitivo.
7. Insertar todos los detalles.
8. Actualizar stock (cantidad = cantidad_resultante, ultima_actualizacion = NOW()).
9. Evaluar alertas dentro de la transacción (AlertEvaluator).
10. Auditar EXITO dentro de la transacción.
11. COMMIT.
```

Si cualquier paso lanza una excepción, Prisma hace `ROLLBACK` de todo. El registro `RECHAZADO` se
escribe **fuera** de la transacción revertida (T2.7).

### La matriz de los 8 movimientos (resumen operativo)

| Tipo | Cabecera | FEFO | Líneas | Reglas clave |
| :--- | :---: | :---: | :--- | :--- |
| `INGRESO` | `+1` | No | `+1` por ítem en `sector_origen_id` (depósito) | Crea/reutiliza lote si el producto lo requiere. |
| `EGRESO` | `-1` | Sí | `-1` por lote consumido en `sector_origen_id` | Prohíbe vencidos; Enfermería solo en su sector. |
| `TRANSFERENCIA` | `0` | Sí | Pares `-1` origen / `+1` destino por lote | `sector_destino_id <> sector_origen_id`; prohíbe vencidos. |
| `REPOSICION` | `0` | Sí | Pares `-1` depósito / `+1` sector clínico | Origen `DEPOSITO`, destino `SECTOR_CLINICO`. |
| `AJUSTE` | `0` | No | `+1` o `-1` en `sector_origen_id` | Permiso `AJUSTAR_STOCK`, `motivo` obligatorio; admite vencidos. |
| `DEVOLUCION` | `+1` | No | `+1` en `sector_origen_id` | `motivo` obligatorio. |
| `DESCARTE` | `-1` | No | `-1` en `sector_origen_id` | `motivo` obligatorio; vía válida para vencidos. |
| `REGULARIZACION` | `0` | No | Compensatorias `+1`/`-1` | Permiso `REGULARIZAR`, `motivo` y `movimiento_origen_id`. |

> **Recordatorio de R-06:** el trigger `fn_validar_cabecera_movimiento` prohíbe `sector_destino_id`
> cuando el tipo tiene `requiere_destino = FALSE` (INGRESO, DEVOLUCION, AJUSTE, DESCARTE,
> REGULARIZACION). El sector **afectado por cada línea** va en `movimiento_detalles.sector_id`; en la
> cabecera, `sector_origen_id` es el contexto administrativo. Solo `TRANSFERENCIA` y `REPOSICION`
> informan `sector_destino_id`.

---

### T2.1 — `POST /api/v1/movimientos`: cabecera y permisos

**Responsable:** Rebeca.
**Estado:** Pendiente. No existe el módulo `movements`.

#### A. ¿Qué queremos lograr?

Exponer el endpoint único que recibe un movimiento con su cabecera y sus ítems, valida lo que depende
de la cabecera y del tipo (motivo, destino, movimiento de origen, permiso específico) y delega en el
motor transaccional.

#### B. ¿Por qué necesitamos hacerlo?

Es la puerta de entrada de toda modificación de stock (BR-001: el stock solo cambia mediante un
movimiento). Si la validación de cabecera es débil, un `DESCARTE` sin motivo o una `REGULARIZACION` sin
movimiento de origen llega a la base y el trigger responde 422 en lugar de un 400 claro y temprano.

#### C. Conceptos que debemos conocer

- **Cabecera vs detalle**: la cabecera describe *qué* movimiento y *quién*; los detalles describen
  *qué producto, lote, sector, cantidad y signo*.
- **Permiso por tipo**: además de `MOVER_STOCK`, cada tipo puede exigir uno específico:
  `AJUSTAR_STOCK` (AJUSTE), `REGULARIZAR` (REGULARIZACION), `PERMITIR_NEGATIVO` (solo si el resultado
  queda negativo). `SOLICITAR_REPOSICION` aplica a la solicitud de reposición de Enfermería.
- **Validación temprana**: el DTO y el service validan lo que se puede saber sin tocar stock; la base
  sigue siendo la última defensa.
- **`tipo_codigo`**: el cliente envía el código (`EGRESO`, `REPOSICION`, ...), no el id. El service lo
  resuelve contra `tipos_movimiento`.

#### D. Preparación

- T1.3 (guards), T1.10 (decimales) y T0.6 (contratos) terminadas.
- Revisar la tabla `tipos_movimiento` sembrada (8 filas) y sus flags `aplica_fefo`,
  `requiere_motivo`, `requiere_destino`.
- Revisar `Movimientos` y `MovimientoDetalles` en `contract.prisma`.
- Definir con el equipo el formato final del payload (ver paso 1) y congelarlo en Swagger.

#### E. Implementación paso a paso

**Paso 1 — DTOs**

```ts
// src/modules/movements/dto/create-movimiento.dto.ts
import { Type } from 'class-transformer';
import {
  ArrayMinSize, IsArray, IsEnum, IsInt, IsNumberString, IsOptional,
  IsPositive, IsString, MaxLength, ValidateNested,
} from 'class-validator';

export enum TipoMovimientoCodigo {
  INGRESO = 'INGRESO',
  EGRESO = 'EGRESO',
  TRANSFERENCIA = 'TRANSFERENCIA',
  REPOSICION = 'REPOSICION',
  AJUSTE = 'AJUSTE',
  DEVOLUCION = 'DEVOLUCION',
  DESCARTE = 'DESCARTE',
  REGULARIZACION = 'REGULARIZACION',
}

export class MovimientoItemDto {
  @IsInt() @IsPositive()
  producto_id: number;

  @IsOptional() @IsInt() @IsPositive()
  lote_id?: number;

  @IsNumberString()
  cantidad: string;

  // Solo AJUSTE y REGULARIZACION: 1 = sobrante, -1 = faltante.
  @IsOptional() @IsEnum({ '1': 1, '-1': -1 })
  signo?: 1 | -1;
}

export class CreateMovimientoDto {
  @IsEnum(TipoMovimientoCodigo)
  tipo_codigo: TipoMovimientoCodigo;

  @IsInt() @IsPositive()
  sector_origen_id: number;

  @IsOptional() @IsInt() @IsPositive()
  sector_destino_id?: number;

  @IsOptional() @IsInt() @IsPositive()
  movimiento_origen_id?: number;

  @IsOptional() @IsString() @MaxLength(255)
  motivo?: string;

  @IsOptional() @IsString()
  observaciones?: string;

  @IsArray() @ArrayMinSize(1) @ValidateNested({ each: true }) @Type(() => MovimientoItemDto)
  items: MovimientoItemDto[];
}
```

- **Por qué `cantidad` como string:** el decimal nunca pasa por `number`.
- **Por qué `signo` opcional:** solo AJUSTE y REGULARIZACION lo usan. El resto deriva el signo del tipo
  y del rol de la línea (origen/destino).
- **Resultado esperado:** un payload sin `items` devuelve 400 antes del service.

**Paso 2 — Resolver el tipo y validar la cabecera**

```ts
const tipo = await db.orm.public.TiposMovimiento
  .where({ codigo: dto.tipo_codigo })
  .first();
if (!tipo) throw new BadRequestException('Tipo de movimiento inexistente');

if (tipo.requiereMotivo && !dto.motivo?.trim()) {
  throw new BadRequestException({
    code: 'MOTIVO_REQUERIDO',
    message: 'Este tipo de movimiento requiere motivo',
  });
}
if (tipo.requiereDestino && !dto.sector_destino_id) {
  throw new BadRequestException({
    code: 'DESTINO_REQUERIDO',
    message: 'Este tipo de movimiento requiere sector destino',
  });
}
if (!tipo.requiereDestino && dto.sector_destino_id) {
  throw new BadRequestException({
    code: 'DESTINO_NO_PERMITIDO',
    message: 'Este tipo de movimiento no admite sector destino en la cabecera',
  });
}
if (dto.sector_destino_id === dto.sector_origen_id) {
  throw new BadRequestException('Origen y destino deben ser distintos');
}
if (dto.tipo_codigo === 'REGULARIZACION' && !dto.movimiento_origen_id) {
  throw new BadRequestException({
    code: 'MOVIMIENTO_ORIGEN_REQUERIDO',
    message: 'La regularización requiere el movimiento que la origina',
  });
}
```

- **Por qué validar `!requiereDestino && sector_destino_id`:** evita el 422 del trigger y da un mensaje
  claro (R-06).
- **Resultado esperado:** un `DESCARTE` sin motivo devuelve 400 `MOTIVO_REQUERIDO`.

**Paso 3 — Validar permisos por tipo**

```ts
function permisosRequeridos(tipo: TipoMovimientoCodigo): string[] {
  switch (tipo) {
    case 'AJUSTE': return ['AJUSTAR_STOCK'];
    case 'REGULARIZACION': return ['REGULARIZAR'];
    default: return ['MOVER_STOCK'];
  }
}
```

- **Dónde validar:** el `PermissionsGuard` global no conoce el tipo (viene en el body). Se puede:
  1. Usar `@RequirePermissions('MOVER_STOCK')` en el controller para el piso común.
  2. Validar el permiso específico en el service, leyendo `user.permisos`.
- **Por qué no solo el guard:** el permiso depende de un dato del body; un guard genérico no lo ve sin
  lógica adicional. Mantener la regla en el service es explícito y testeable.
- **Resultado esperado:** un usuario sin `AJUSTAR_STOCK` que intenta un AJUSTE recibe 403.

**Paso 4 — Validar sectores y alcance**

- Cargar `sector_origen_id` y, si existe, `sector_destino_id`; ambos deben existir y estar activos.
- Para `REPOSICION`: origen `DEPOSITO`, destino `SECTOR_CLINICO`.
- Para Enfermería (`rol === 'Enfermería de Sector'`):
  - En `EGRESO`, `sector_origen_id` debe ser su `sectorPrincipalId`.
  - En solicitud de `REPOSICION`, `sector_destino_id` debe ser su `sectorPrincipalId`.
- **Resultado esperado:** un sector ajeno devuelve 403 (y el guard de T1.3 también lo detecta).

**Paso 5 — Controller**

```ts
@ApiTags('movimientos')
@Controller('movimientos')
export class MovimientosController {
  constructor(private readonly movimientos: MovimientosService) {}

  @Post()
  @RequirePermissions('MOVER_STOCK')
  @ApiResponse({ status: 201, description: 'Movimiento registrado' })
  @ApiResponse({ status: 409, description: 'Conflicto de unicidad o inmutabilidad' })
  @ApiResponse({ status: 422, description: 'Regla de negocio violada' })
  create(@Body() dto: CreateMovimientoDto, @CurrentUser() user: AuthUser, @Ip() ip: string) {
    return this.movimientos.ejecutar(dto, user, ip);
  }
}
```

- **Orden de rutas:** `@Post('preview-fefo')` (T1.6) debe declararse **antes** que cualquier
  `@Get(':id')`, y no colisiona con `@Post()`.
- **Resultado esperado:** el endpoint aparece en Swagger.

#### F. Pruebas

1. Tipo inexistente → 400.
2. `DESCARTE` sin motivo → 400 `MOTIVO_REQUERIDO`.
3. `INGRESO` con `sector_destino_id` → 400 `DESTINO_NO_PERMITIDO`.
4. `TRANSFERENCIA` con origen = destino → 400.
5. `REGULARIZACION` sin `movimiento_origen_id` → 400.
6. Usuario sin `AJUSTAR_STOCK` en AJUSTE → 403.
7. Enfermería con `sector_origen_id` ajeno en EGRESO → 403.
8. `REPOSICION` con origen clínico → 400.
9. Payload válido llega al motor (se prueba con el motor mockeado en T2.1).

#### G. Criterios de aceptación

1. `POST /api/v1/movimientos` existe y está documentado.
2. Valida motivo, destino y movimiento de origen según el tipo.
3. Valida permisos comunes y específicos.
4. Valida coherencia de sectores y alcance de Enfermería.
5. Ninguna validación de cabecera llega a la base.
6. Tests unitarios de cada regla.

#### H. Errores frecuentes

- **Enviar `sector_destino_id` siempre:** los tipos sin destino fallan con 422.
- **Validar permisos solo con el guard genérico:** no cubre los permisos por tipo.
- **Resolver el tipo por nombre en lugar de código:** usar `codigo`.
- **Aceptar `cantidad` numérica:** rompe la precisión.
- **Confundir el sector de la cabecera con el de la línea:** ver R-06.

#### I. Resultado final

La cabecera y los permisos están validados antes de tocar stock. El motor puede asumir datos coherentes.

#### J. Documentación y entrega

- Swagger con el payload de ejemplo del spec y los códigos 400/401/403/409/422.
- Tabla de permisos por tipo documentada.
- Commit: `feat(movements): endpoint y validación de cabecera (T2.1)`.

---

### T2.2 — Integración FEFO en el motor

**Responsable:** Rebeca + Kevin.
**Estado:** Pendiente. Depende de T1.6.

#### A. ¿Qué queremos lograr?

Que en `EGRESO`, `TRANSFERENCIA` y `REPOSICION`, cuando el ítem no trae `lote_id`, el motor use
`FefoSelectorService` para elegir los lotes; y que cuando el ítem **sí** trae `lote_id`, se valide que el
lote pertenezca al producto, esté activo y no esté vencido (salvo `DESCARTE`/`AJUSTE`).

#### B. ¿Por qué necesitamos hacerlo?

Es BR-009/BR-010. Sin esta integración, cada servicio reimplementaría el orden FEFO y las validaciones
de vencimiento, con riesgo de inconsistencias. Kevin construyó el selector (T1.6); acá se conecta.

#### C. Conceptos que debemos conocer

- **`aplica_fefo`** es un flag de `tipos_movimiento`; no hardcodear los tres códigos, pero sí validar
  que los que lo tienen sean los esperados.
- **Línea manual vs automática**: si viene `lote_id`, no se reparte; se usa ese lote. Si no viene, se
  reparte por FEFO.
- **Producto sin lote** (`requiere_lote = false`): el ítem no debe traer `lote_id` y se opera con
  `lote_id = NULL`.
- **Stock insuficiente**: el selector devuelve `faltante` y `requiereNegativo`. El motor decide si
  puede continuar (T2.4/T2.5).

#### D. Preparación

- T1.6 terminada y testeada.
- T2.1 terminada.
- Tener stock con varios lotes del mismo producto y al menos un lote vencido para probar.

#### E. Implementación paso a paso

**Paso 1 — Decidir la estrategia por ítem**

```ts
function usaFefo(tipo: TipoMovimiento, producto: public_Productos, item: MovimientoItemDto) {
  if (!tipo.aplicaFefo) return false;
  if (!producto.requiereLote) return false;
  return item.lote_id === undefined;
}
```

- **Resultado esperado:** un ítem con `lote_id` no dispara FEFO; uno sin `lote_id` en EGRESO sí.

**Paso 2 — Validar lote manual**

```ts
const lote = await tx.orm.public.Lotes.where({ id: item.lote_id }).first();
if (!lote || lote.productoId !== producto.id || !lote.activo) {
  throw new UnprocessableEntityException({
    code: 'INVALID_BATCH',
    message: 'El lote no pertenece al producto o está inactivo',
  });
}
const permiteVencido = tipo.codigo === 'DESCARTE' || tipo.codigo === 'AJUSTE';
if (!permiteVencido && lote.fechaVencimiento && esVencido(lote.fechaVencimiento)) {
  throw new UnprocessableEntityException({
    code: 'EXPIRED_BATCH',
    message: 'No se puede operar con un lote vencido en este movimiento',
  });
}
```

- **`esVencido`** debe comparar contra “hoy” en Argentina. La forma simple y segura es pedir la fecha a
  la base (`SELECT CURRENT_DATE`) o comparar con `date-ar.util.ts`. No usar `new Date()` crudo.
- **Resultado esperado:** un EGRESO con lote vencido devuelve 422 `EXPIRED_BATCH`.

**Paso 3 — Invocar el selector**

```ts
if (usaFefo(tipo, producto, item)) {
  const resultado = await this.fefo.seleccionar(
    tx,
    producto.id,
    item.sector_id ?? dto.sector_origen_id,
    item.cantidad,
    { bloquear: true },
  );
  // resultado.asignaciones → una línea de detalle por lote
}
```

- **Por qué `bloquear: true`:** el motor necesita serializar el consumo.
- **Resultado esperado:** un pedido de 15 con lotes de 10 y 20 genera dos líneas.

**Paso 4 — Líneas pareadas**

- `TRANSFERENCIA` y `REPOSICION` generan, por cada asignación FEFO, **dos** detalles: `-1` en el sector
  de origen y `+1` en el de destino, con el mismo `producto_id` y `lote_id`.
- `EGRESO` genera solo la línea `-1`.
- **Resultado esperado:** la suma de signos por par es cero y el stock total del sistema no cambia en
  una transferencia.

#### F. Pruebas

1. `EGRESO` sin `lote_id` con dos lotes → dos líneas FEFO.
2. `EGRESO` con `lote_id` válido → una línea con ese lote.
3. `EGRESO` con lote vencido → 422.
4. `DESCARTE` con lote vencido → permitido.
5. Producto sin lote → `lote_id = NULL`, sin FEFO.
6. `REPOSICION` genera pares origen/destino por cada lote.
7. Lote de otro producto → 422/400.

#### G. Criterios de aceptación

1. FEFO se aplica en los tres tipos con `aplica_fefo`.
2. El lote manual se valida (pertenencia, estado, vigencia).
3. Los pares de transferencia/reposición comparten lote.
4. Los vencidos se rechazan salvo en `DESCARTE`/`AJUSTE`.
5. Tests de integración del selector con el motor.

#### H. Errores frecuentes

- **Hardcodear los tres tipos:** usar `aplica_fefo` para respetar el seed.
- **Ignorar el `lote_id` manual:** el operador lo informó por algo; validarlo, no descartarlo.
- **Comparar vencimiento con la hora del servidor:** usar la fecha de la base.
- **No generar el par destino:** la transferencia restaría stock sin sumarlo.

#### I. Resultado final

El motor consume lotes por FEFO de forma consistente y respeta la selección manual válida.

#### J. Documentación y entrega

- Documentar la precedencia “lote manual > FEFO”.
- Commit: `feat(movements): integración FEFO y validación de lote (T2.2)`.

---

### T2.3 — Implementación de los 8 tipos

**Responsable:** Rebeca.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Implementar la lógica específica de cada uno de los 8 tipos: qué líneas genera, en qué sector impacta
cada línea, qué validaciones extra aplica y qué permisos exige.

#### B. ¿Por qué necesitamos hacerlo?

Es el corazón del sistema. Un error acá descuadra el stock, rompe la trazabilidad o permite operaciones
prohibidas. La matriz del spec §4.4 y las BR-012 a BR-019 son el contrato funcional.

#### C. Conceptos que debemos conocer

- **`efecto_stock`** de `tipos_movimiento`: `+1` (entra), `-1` (sale), `0` (neutro, con líneas
  compensatorias).
- **Signo de línea** (`movimiento_detalles.signo`): `+1` suma stock en esa terna, `-1` resta. Es
  independiente del `efecto_stock` de la cabecera.
- **Detalle inmutable**: el `CHECK chk_detalles_resultado` exige
  `cantidad_resultante = cantidad_anterior + signo * cantidad`; si el cálculo está mal, la base rechaza.
- **Motivo obligatorio** según `requiere_motivo` del tipo.
- **`movimiento_origen_id`** solo en REGULARIZACION (y opcionalmente para enlazar otros movimientos).

#### D. Preparación

- T2.1 y T2.2 terminadas.
- T1.10 (decimales) y T1.8 (lotes) terminadas.
- Tener claro el DDL: triggers de cabecera/detalle y checks.

#### E. Implementación paso a paso

Se propone un **patrón por estrategia**: un método por tipo que devuelve las “intenciones de línea”
antes de tocar la base.

**Paso 1 — Definir una intención de línea**

```ts
interface IntencionLinea {
  productoId: number;
  loteId: number | null;
  sectorId: number;
  signo: 1 | -1;
  cantidad: string; // positiva
}
```

- **Por qué:** separar “qué líneas habría que generar” de “aplicarlas” permite testear cada tipo sin
  base y reutilizar el mismo aplicador transaccional.

**Paso 2 — Estrategia por tipo**

```ts
function construirLineas(
  tipo: TipoMovimientoCodigo,
  dto: CreateMovimientoDto,
  producto: public_Productos,
  asignaciones: FefoAsignacion[] | null,
  item: MovimientoItemDto,
): IntencionLinea[] {
  const sectorOrigen = dto.sector_origen_id;
  const sectorDestino = dto.sector_destino_id!;
  const loteId = item.lote_id ?? null;

  switch (tipo) {
    case 'INGRESO':
    case 'DEVOLUCION':
      return [{ productoId: producto.id, loteId, sectorId: sectorOrigen, signo: 1, cantidad: item.cantidad }];

    case 'EGRESO':
    case 'DESCARTE':
      return (asignaciones ?? [{ loteId, cantidadAsignada: item.cantidad }]).map((a) => ({
        productoId: producto.id, loteId: a.loteId, sectorId: sectorOrigen, signo: -1,
        cantidad: a.cantidadAsignada,
      }));

    case 'TRANSFERENCIA':
    case 'REPOSICION':
      return (asignaciones ?? [{ loteId, cantidadAsignada: item.cantidad }]).flatMap((a) => [
        { productoId: producto.id, loteId: a.loteId, sectorId: sectorOrigen, signo: -1 as const, cantidad: a.cantidadAsignada },
        { productoId: producto.id, loteId: a.loteId, sectorId: sectorDestino, signo: 1 as const, cantidad: a.cantidadAsignada },
      ]);

    case 'AJUSTE':
    case 'REGULARIZACION':
      if (item.signo !== 1 && item.signo !== -1) {
        throw new BadRequestException(`${tipo} requiere signo 1 o -1`);
      }
      return [{ productoId: producto.id, loteId, sectorId: sectorOrigen, signo: item.signo, cantidad: item.cantidad }];
  }
}
```

- **INGRESO / DEVOLUCION**: `efecto_stock +1`, una línea `+1` en el sector de origen (depósito).
- **EGRESO / DESCARTE**: `-1` en el sector de origen. DESCARTE no usa FEFO y permite vencidos.
- **TRANSFERENCIA / REPOSICION**: par por cada lote.
- **AJUSTE / REGULARIZACION**: el signo lo decide el operador; el tipo es neutro.
- **Resultado esperado:** cada tipo produce las líneas de la matriz.

**Paso 3 — Validaciones específicas**

| Tipo | Validación extra |
| :--- | :--- |
| `INGRESO` | Producto activo; si `requiere_lote`, lote informado o creado (T2.6). |
| `EGRESO` | FEFO; vencidos prohibidos; Enfermería en su sector. |
| `TRANSFERENCIA` | Destino distinto y activo; vencidos prohibidos. |
| `REPOSICION` | Origen `DEPOSITO`; destino `SECTOR_CLINICO`; vencidos prohibidos. |
| `AJUSTE` | `motivo`; permiso `AJUSTAR_STOCK`; permite vencidos. |
| `DEVOLUCION` | `motivo`; sector de origen es el contexto. |
| `DESCARTE` | `motivo`; permite vencidos. |
| `REGULARIZACION` | `motivo`; `movimiento_origen_id`; permiso `REGULARIZAR`. |

**Paso 4 — Aplicar las líneas**

- Recorrer las intenciones en un orden determinista (`producto_id`, `sector_id`, `lote_id`) para evitar
  deadlocks.
- Para cada terna: `INSERT ... ON CONFLICT DO NOTHING` + `SELECT ... FOR UPDATE` (T2.4).
- Calcular `cantidad_anterior` y `cantidad_resultante` con las utilidades decimales.
- Insertar detalle y actualizar stock.
- **Resultado esperado:** la suma de todos los detalles coincide con el cambio de stock.

**Paso 5 — Inmutabilidad**

- Insertar la cabecera **una vez**, con el flag definitivo.
- No emitir ningún `UPDATE`/`DELETE` sobre `movimientos`, `movimiento_detalles` ni `auditoria_logs`.
- **Resultado esperado:** ningún 23001 por operación normal.

#### F. Pruebas

1. Un caso por tipo con datos válidos → stock esperado.
2. `INGRESO` aumenta stock y crea/reutiliza lote.
3. `EGRESO` descuenta y particiona.
4. `TRANSFERENCIA` deja el total del sistema igual y mueve entre sectores.
5. `REPOSICION` mueve de depósito a clínico.
6. `AJUSTE` con signo `-1` reduce; con `+1` aumenta.
7. `DEVOLUCION` aumenta en el sector de origen.
8. `DESCARTE` permite lote vencido.
9. `REGULARIZACION` exige movimiento origen y compensa.
10. Verificar `cantidad_resultante = cantidad_anterior + signo * cantidad` en cada detalle.

#### G. Criterios de aceptación

1. Los 8 tipos están implementados según la matriz.
2. Cada tipo respeta sus validaciones y permisos.
3. Los cálculos son exactos y el `CHECK` de resultado nunca falla.
4. No se emite ningún `UPDATE`/`DELETE` sobre tablas append-only.
5. Hay tests por tipo, con y sin lote.

#### H. Errores frecuentes

- **Confundir `efecto_stock` con el signo de la línea:** en transferencia la cabecera es `0` y las
  líneas son `-1`/`+1`.
- **Generar una sola línea en transferencia:** descuadra el stock.
- **Permitir `AJUSTE` sin motivo:** el trigger lo rechaza.
- **Calcular el resultado en la cabecera:** el resultado vive en el detalle.
- **Ordenar las líneas por el orden del request:** puede generar deadlocks.

#### I. Resultado final

Los 8 movimientos funcionan según contrato. Es la base de T3.1, T4.4 y de los reportes.

#### J. Documentación y entrega

- Tabla de tipos y líneas en la documentación del módulo.
- Tests por tipo.
- Commit: `feat(movements): implementar los 8 tipos de movimiento (T2.3)`.

---

### T2.4 — Serialización y saldo negativo

**Responsable:** Rebeca.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Garantizar que dos movimientos concurrentes sobre la misma terna no se pisen (*lost update*) y que un
saldo negativo solo se permita con `PERMITIR_NEGATIVO`, marcando la cabecera con
`genero_stock_negativo = TRUE` desde su inserción.

#### B. ¿Por qué necesitamos hacerlo?

Sin bloqueo, dos egresos de 10 sobre un stock de 10 podrían leer “10” ambos y dejar −10 cuando debía
fallar el segundo. Es el riesgo central de un sistema de stock. Además, BR-020/BR-021 exigen que el
negativo sea explícito y regularizable.

#### C. Conceptos que debemos conocer

- **`FOR UPDATE`**: bloquea la fila hasta el `COMMIT`/`ROLLBACK`; la segunda transacción espera.
- **Upsert de la terna**: la fila de `stock` puede no existir. Se crea con `INSERT ... ON CONFLICT DO
  NOTHING` y luego se bloquea.
- **`uq_stock_producto_sector_lote` con `NULLS NOT DISTINCT`**: el `ON CONFLICT` funciona también
  cuando `lote_id` es `NULL`.
- **Orden de bloqueo**: siempre por `(producto_id, sector_id, lote_id)` ascendente para evitar
  deadlocks.
- **Flag inmutable**: `genero_stock_negativo` se decide **antes** del `INSERT` de cabecera (R-05).

#### D. Preparación

- T2.3 y T1.10 terminadas.
- Revisar el índice único de `stock` y el `CHECK` del detalle.
- Preparar un escenario con concurrencia (T4.2 lo formaliza).

#### E. Implementación paso a paso

**Paso 1 — Asegurar y bloquear la terna**

```ts
async function bloquearStock(
  tx: PrismaTransaction,
  productoId: number,
  sectorId: number,
  loteId: number | null,
) {
  await tx.execute(
    tx.sql.public.stock
      .insert({ productoId, sectorId, loteId, cantidad: '0' })
      .onConflictDoNothing()
      .build(),
  );

  const plan = tx.sql.public.stock
    .select('id', 'cantidad', 'stockMinimoSector')
    .where((f, fns) =>
      fns.and(
        fns.eq(f.productoId, productoId),
        fns.eq(f.sectorId, sectorId),
        loteId === null ? fns.isNull(f.loteId) : fns.eq(f.loteId, loteId),
      ),
    )
    .forUpdate()
    .build();

  const [fila] = await tx.query(plan);
  if (!fila) throw new Error('No se pudo bloquear la fila de stock');
  return fila;
}
```

- **Nota de API:** verificar `.insert(...).onConflictDoNothing()` y `.forUpdate()` en la referencia de
  Prisma 8. Si el builder no expone `onConflictDoNothing`, usar `tx.raw.sql` con
  `ON CONFLICT (producto_id, sector_id, lote_id) DO NOTHING`. **No** usar `SELECT` seguido de `INSERT`
  sin manejar la carrera.
- **Resultado esperado:** la fila existe y queda bloqueada.

**Paso 2 — Calcular en memoria**

```ts
const anterior = fila.cantidad; // string
const resultado = sumar(anterior, multiplicarPorSigno(intencion.cantidad, intencion.signo));
const esNegativo = comparar(resultado, '0') < 0;
```

- **Por qué en memoria:** para decidir el flag de cabecera antes de insertarla.
- **Resultado esperado:** `resultado` exacto y `esNegativo` correcto.

**Paso 3 — Validar negativo**

```ts
if (esNegativo && !user.permisos.includes('PERMITIR_NEGATIVO')) {
  throw new UnprocessableEntityException({
    code: 'STOCK_INSUFICIENTE',
    message: 'Stock insuficiente y el usuario no puede generar saldo negativo',
  });
}
```

- **Resultado esperado:** 422 `STOCK_INSUFICIENTE` sin tocar stock.

**Paso 4 — Insertar cabecera una sola vez**

```ts
const movimiento = await tx.orm.public.Movimientos.create({
  tipoMovimientoId: tipo.id,
  usuarioId: user.id,
  sectorOrigenId: dto.sector_origen_id,
  sectorDestinoId: dto.sector_destino_id ?? null,
  movimientoOrigenId: dto.movimiento_origen_id ?? null,
  motivo: dto.motivo ?? null,
  observaciones: dto.observaciones ?? null,
  generoStockNegativo: hayNegativo,
});
```

- **Resultado esperado:** la cabecera nace con el flag correcto y nunca se actualiza.

**Paso 5 — Insertar detalles y actualizar stock**

```ts
await tx.orm.public.MovimientoDetalles.create({
  movimientoId: movimiento.id,
  productoId,
  loteId,
  sectorId,
  signo,
  cantidad,
  cantidadAnterior: anterior,
  cantidadResultante: resultado,
});

await tx.orm.public.Stock.where({ id: fila.id }).update({
  cantidad: resultado,
  ultimaActualizacion: new Date(),
});
```

- **Resultado esperado:** el `CHECK chk_detalles_resultado` se cumple siempre.

#### F. Pruebas

1. Stock 10 + egreso 10 → resultado 0.
2. Stock 10 + egreso 15 sin permiso → 422.
3. Stock 10 + egreso 15 con `PERMITIR_NEGATIVO` → −5 y flag `TRUE`.
4. Dos egresos concurrentes de 10 sobre stock 10 → uno pasa y el otro falla (T4.2).
5. Terna inexistente → se crea y opera.
6. `lote_id NULL` → el `ON CONFLICT` no duplica.
7. El detalle cumple la fórmula exacta.

#### G. Criterios de aceptación

1. Toda terna se bloquea con `FOR UPDATE` antes de leer.
2. El negativo exige `PERMITIR_NEGATIVO`.
3. El flag se decide antes de insertar la cabecera.
4. No hay *lost updates* en pruebas concurrentes.
5. Los decimales se operan como strings exactos.

#### H. Errores frecuentes

- **Leer sin bloquear:** *lost update*.
- **Actualizar la cabecera después:** el trigger lo impide.
- **Usar `UPDATE stock SET cantidad = cantidad - X` y leer aparte:** el detalle necesita
  `cantidad_anterior`; hacerlo en dos pasos sin bloqueo es inseguro.
- **Insertar el detalle antes de bloquear:** el saldo anterior puede cambiar.
- **Bloquear en distinto orden:** deadlocks.

#### I. Resultado final

El motor es seguro bajo concurrencia y el saldo negativo es explícito y auditable.

#### J. Documentación y entrega

- Documentar el patrón upsert + `FOR UPDATE` + orden de bloqueo.
- Commit: `feat(movements): serialización de stock y control de negativo (T2.4)`.

---

### T2.5 — Casos borde FEFO

**Responsable:** Kevin + Rebeca.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Cubrir los casos en que la cantidad pedida supera lo disponible en lotes vigentes: repartir todo lo
posible entre lotes y, si hay permiso, asignar el remanente negativo al lote vigente más reciente (o al
último lote operado).

#### B. ¿Por qué necesitamos hacerlo?

Es el punto donde FEFO, permisos y negativo se cruzan. Sin una regla explícita, el remanente podría
quedar sin lote, romper la terna o generar un negativo “silencioso”. BR-009 y BR-020 lo exigen.

#### C. Conceptos que debemos conocer

- **Agotamiento parcial multi-lote**: una línea del request puede originar N detalles.
- **Remanente negativo**: la parte no cubierta. Se asigna a un lote **vigente** y **reciente**, para que
  la regularización posterior sea clara.
- **`requiereNegativo`** que devuelve el selector: indica que faltó stock.
- **Criterio de “más reciente”**: mayor `fecha_vencimiento` entre los vigentes; si no hay, mayor
  `fecha_ingreso`; como último recurso, mayor `stock.id` (determinista).

#### D. Preparación

- T1.6 y T2.4 terminadas.
- Escenario: producto con lotes A (10), B (20) y pedido de 40.

#### E. Implementación paso a paso

**Paso 1 — Repartir lo disponible**

- El selector devuelve `asignaciones` cubriendo 30 y `faltante = 10`.
- Generar una línea por cada asignación.

**Paso 2 — Decidir el remanente**

```ts
if (resultado.requiereNegativo) {
  if (!user.permisos.includes('PERMITIR_NEGATIVO')) {
    throw new UnprocessableEntityException({
      code: 'STOCK_INSUFICIENTE',
      message: `Faltan ${resultado.faltante} unidades y no puede generar negativo`,
    });
  }
  const loteRemanente = elegirLoteRemanente(filas); // vigente más reciente
  lineas.push({
    productoId,
    loteId: loteRemanente.loteId,
    sectorId,
    signo: -1,
    cantidad: resultado.faltante,
  });
}
```

**Paso 3 — Elegir el lote del remanente**

```ts
function elegirLoteRemanente(filas: FilaFefo[]): FilaFefo {
  const vigentes = filas.filter((f) => !esVencido(f.fechaVencimiento));
  const ordenados = [...vigentes].sort((a, b) => {
    const fv = (b.fechaVencimiento ?? '').localeCompare(a.fechaVencimiento ?? '');
    if (fv !== 0) return fv;
    return b.stockId - a.stockId;
  });
  if (ordenados.length === 0) {
    throw new UnprocessableEntityException({
      code: 'NO_ACTIVE_BATCH',
      message: 'No hay lote vigente para imputar el negativo',
    });
  }
  return ordenados[0];
}
```

- **Por qué no usar un lote vencido:** el negativo debe poder regularizarse contra stock real vigente.
- **Resultado esperado:** 10 en A + 20 en B + 10 negativos en el lote más reciente.

**Paso 4 — Marcar el flag**

- Cualquier línea negativa hace `hayNegativo = true` y la cabecera se inserta con el flag (T2.4).
- **Resultado esperado:** el reporte de saldos negativos puede encontrar el origen.

#### F. Pruebas

1. A=10, B=20, pedido 15 → 10+5, sin negativo.
2. A=10, B=20, pedido 40 con permiso → 10+20+10 negativo en el lote más reciente.
3. Pedido 40 sin permiso → 422.
4. Solo lotes vencidos + pedido → 422 `NO_ACTIVE_BATCH` (o lo que defina el equipo).
5. Tres lotes, pedido que agota dos y parte del tercero.
6. El negativo queda en un lote vigente.

#### G. Criterios de aceptación

1. El reparto cubre todo lo disponible antes de ir a negativo.
2. El negativo exige permiso.
3. El remanente se imputa a un lote vigente y determinista.
4. La cabecera queda con `genero_stock_negativo = TRUE`.
5. Tests de los escenarios multi-lote.

#### H. Errores frecuentes

- **Asignar el remanente a `NULL`:** rompe la trazabilidad por lote.
- **Usar un lote vencido:** no se puede regularizar.
- **No ser determinista:** dos ejecuciones eligen lotes distintos.
- **Olvidar el permiso:** se genera negativo no autorizado.

#### I. Resultado final

Los casos borde de FEFO están cubiertos y auditables.

#### J. Documentación y entrega

- Documentar la regla del remanente.
- Commit: `feat(movements): casos borde FEFO y remanente negativo (T2.5)`.

---

### T2.6 — `LotesService.findOrCreateInTransaction`

**Responsable:** Ignacio.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Que un `INGRESO` pueda dar de alta un lote nuevo o reutilizar uno existente de forma atómica, sin
duplicados bajo concurrencia.

#### B. ¿Por qué necesitamos hacerlo?

El ingreso de mercadería suele traer un número de lote que puede existir o no. Hacer “buscar y si no
está, crear” en dos pasos permite que dos ingresos simultáneos creen el mismo lote dos veces (o fallen
por unicidad). Además, el alta debe compartir la transacción del movimiento: si el movimiento se
revierte, el lote no debe quedar huérfano.

#### C. Conceptos que debemos conocer

- **`findOrCreate` atómico**: `INSERT ... ON CONFLICT (producto_id, numero_lote) DO NOTHING` seguido de
  `SELECT`.
- **Transacción compartida**: recibe `tx`, no abre una nueva.
- **Coherencia**: si el producto `requiere_vencimiento`, el lote debe traer fecha; si el producto no
  requiere lote, no se crea.
- **Normalización**: comparar `numero_lote` tal cual (la base es case-sensitive salvo que se defina
  otra cosa).

#### D. Preparación

- T1.8 y T2.1 terminadas.
- Revisar `uq_lotes_producto_numero` y `fk_lotes_producto`.

#### E. Implementación paso a paso

**Paso 1 — Firma**

```ts
async findOrCreateInTransaction(
  tx: PrismaTransaction,
  productoId: number,
  numeroLote: string,
  fechaVencimiento: string | null,
): Promise<public_Lotes> { ... }
```

**Paso 2 — Implementación**

```ts
await tx.execute(
  tx.sql.public.lotes
    .insert({
      productoId,
      numeroLote,
      fechaVencimiento,
    })
    .onConflictDoNothing()
    .build(),
);

const lote = await tx.orm.public.Lotes
  .where({ productoId, numeroLote })
  .first();
if (!lote) throw new Error('No se pudo crear ni recuperar el lote');
return lote;
```

- **Por qué no `upsert`:** un `upsert` podría sobrescribir la fecha de vencimiento de un lote existente,
  que es un dato histórico. `DO NOTHING` conserva el original.
- **Validación previa:** si `fechaVencimiento` es obligatoria y no viene, 400 antes de insertar.
- **Resultado esperado:** el lote existe una sola vez y el movimiento lo referencia.

**Paso 3 — Uso en INGRESO**

- Si el producto `requiere_lote` y el ítem no trae `lote_id`, invocar `findOrCreateInTransaction` con el
  `numero_lote` y `fecha_vencimiento` del ítem.
- Si el ítem trae `lote_id`, validar pertenencia (T2.2) y usarlo.
- **Resultado esperado:** un ingreso crea el lote y suma stock en la misma transacción.

#### F. Pruebas

1. Lote inexistente → se crea y se usa.
2. Lote existente → se reutiliza sin modificar fecha.
3. Dos ingresos concurrentes del mismo lote → uno crea, el otro reutiliza.
4. Producto que requiere vencimiento sin fecha → 400.
5. Rollback del movimiento → no queda lote creado.

#### G. Criterios de aceptación

1. El método es atómico y recibe `tx`.
2. No duplica lotes bajo concurrencia.
3. No sobrescribe datos históricos.
4. Respeta la coherencia lote/vencimiento.
5. Tiene tests unitarios y de concurrencia.

#### H. Errores frecuentes

- **Abrir una transacción propia:** rompe la atomicidad del movimiento.
- **Usar `upsert` con `update`:** pisa la fecha de vencimiento.
- **No manejar el `ON CONFLICT`:** dos requests fallan con 409 en el flujo normal.
- **Crear el lote antes de validar el producto:** deja huérfanos.

#### I. Resultado final

El ingreso puede crear o reutilizar lotes de forma segura.

#### J. Documentación y entrega

- Método exportado por `BatchesModule`.
- Commit: `feat(batches): alta atómica de lote en ingreso (T2.6)`.

---

### T2.7 — Auditoría de rechazos transaccionales

**Responsable:** Ignacio.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Que todo movimiento rechazado (stock insuficiente, lote vencido, falta de permiso, error inesperado)
deje un registro en `auditoria_logs` con `resultado = 'RECHAZADO'` o `'ERROR'`, **fuera** de la
transacción que se revierte.

#### B. ¿Por qué necesitamos hacerlo?

Si el registro de auditoría se escribe dentro de la transacción y esta hace `ROLLBACK`, el rechazo
desaparece. Pero BR-023/BR-033 exigen poder investigar los intentos fallidos. Es la pieza que evita que
los rechazos sean invisibles.

#### C. Conceptos que debemos conocer

- **Transacción revertida**: todo lo escrito dentro se pierde.
- **Auditoría fuera de la transacción**: se usa la conexión `db` normal (o una transacción nueva) después
  de capturar el error.
- **Datos del rechazo**: usuario, acción (`MOVIMIENTO_RECHAZADO`), entidad (`movimientos`), motivo,
  IP y, si aplica, el payload saneado.
- **No filtrar secretos**: no guardar el body completo si puede contener datos sensibles.

#### D. Preparación

- T1.9 (auditoría) y T2.1 terminadas.
- Definir con Kevin la convención de `accion` para rechazos.

#### E. Implementación paso a paso

**Paso 1 — Envolver la ejecución**

```ts
async ejecutar(dto: CreateMovimientoDto, user: AuthUser, ip: string) {
  try {
    return await db.transaction(async (tx) => {
      // ... validaciones y motor ...
    });
  } catch (error) {
    await this.audit.registrar({
      usuarioId: user.id,
      accion: 'MOVIMIENTO_RECHAZADO',
      entidadAfectada: 'movimientos',
      resultado: this.esReglaDeNegocio(error) ? 'RECHAZADO' : 'ERROR',
      detalleError: (error as Error).message.slice(0, 255),
      estadoPosterior: {
        tipo: dto.tipo_codigo,
        sectorOrigen: dto.sector_origen_id,
        sectorDestino: dto.sector_destino_id ?? null,
        items: dto.items.length,
      },
      ipOrigen: ip,
    });
    throw error;
  }
}
```

- **`esReglaDeNegocio`**: devuelve `true` para `UnprocessableEntityException`, `ForbiddenException`,
  `BadRequestException`; `false` para errores inesperados (se auditan como `ERROR`).
- **Importante:** la auditoría debe ejecutarse **después** de que la transacción se revirtió. El `catch`
  está fuera del callback, así que es seguro.
- **Resultado esperado:** un 422 deja una fila `RECHAZADO` con el motivo.

**Paso 2 — Casos a cubrir**

| Caso | Resultado |
| :--- | :--- |
| Stock insuficiente sin permiso | `RECHAZADO`, detalle `STOCK_INSUFICIENTE` |
| Lote vencido | `RECHAZADO`, detalle `EXPIRED_BATCH` |
| Enfermería fuera de sector | `RECHAZADO` |
| Sin permiso específico | `RECHAZADO` |
| Error de conexión / bug | `ERROR` |

**Paso 3 — Coordinación con el filtro global**

- El `PostgresExceptionFilter` ya traduce errores de base. Si el motor deja escapar un `23514`, el
  `catch` lo audita como `ERROR` y el filtro responde 422. Es aceptable, pero lo ideal es validar antes.
- **Resultado esperado:** no hay rechazos sin traza.

#### F. Pruebas

1. Movimiento con stock insuficiente → 422 + fila `RECHAZADO`.
2. Movimiento con lote vencido → 422 + fila `RECHAZADO`.
3. Error simulado de conexión → 500 + fila `ERROR`.
4. El rechazo no deja cabecera ni detalles.
5. No se guardan datos sensibles en el snapshot.

#### G. Criterios de aceptación

1. Todo rechazo del motor deja auditoría.
2. La auditoría sobrevive al `ROLLBACK`.
3. Se distingue `RECHAZADO` de `ERROR`.
4. No se duplica la auditoría de éxito.
5. Tests de los tres caminos.

#### H. Errores frecuentes

- **Auditar dentro de la transacción:** se pierde con el rollback.
- **Auditar y volver a lanzar mal:** perder la excepción original; usar `throw error`.
- **Guardar el body completo:** riesgo de secretos.
- **Auditar el éxito dos veces:** una en el motor y otra en un interceptor.

#### I. Resultado final

Los rechazos son investigables y la auditoría de éxito sigue intacta.

#### J. Documentación y entrega

- Convención de acciones de rechazo.
- Commit: `feat(movements): auditar rechazos transaccionales (T2.7)`.

---

### T2.8 — Historial: `GET /movimientos` y `GET /movimientos/:id`

**Responsable:** Rebeca.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Consultar el historial paginado de movimientos con filtros y ver un movimiento con sus líneas y la
trazabilidad por lote.

#### B. ¿Por qué necesitamos hacerlo?

Es la forma de auditar operaciones desde la API y la base del reporte de movimientos (T3.4). También
permite verificar en T4.4 que el ciclo completo quedó registrado.

#### C. Conceptos que debemos conocer

- **Cabecera + detalles**: una consulta de cabeceras y otra de detalles, o un `include` de la relación.
- **Filtros**: rango de fechas, tipo, producto, lote, sector origen/destino, usuario.
- **Paginación**: `PaginationQueryDto` y `PaginatedResponse<T>` (T0.6).
- **BigInt**: `movimientos.id` es `BigInt`; `main.ts` ya lo serializa a string. En los filtros de ruta,
  parsear con `BigInt`.

#### D. Preparación

- T2.3 terminada (hay movimientos para consultar).
- Revisar las relaciones `movimientoDetalles`, `tipoMovimiento`, `usuario`.

#### E. Implementación paso a paso

**Paso 1 — Query DTO**

```ts
export class ListMovimientosQuery extends PaginationQueryDto {
  @IsOptional() @IsISO8601() fecha_desde?: string;
  @IsOptional() @IsISO8601() fecha_hasta?: string;
  @IsOptional() @IsEnum(TipoMovimientoCodigo) tipo_codigo?: TipoMovimientoCodigo;
  @IsOptional() @Type(() => Number) @IsInt() @IsPositive() producto_id?: number;
  @IsOptional() @Type(() => Number) @IsInt() @IsPositive() lote_id?: number;
  @IsOptional() @Type(() => Number) @IsInt() @IsPositive() sector_origen_id?: number;
  @IsOptional() @Type(() => Number) @IsInt() @IsPositive() sector_destino_id?: number;
  @IsOptional() @Type(() => Number) @IsInt() @IsPositive() usuario_id?: number;
}
```

**Paso 2 — Listado**

- Si se filtra por `producto_id` o `lote_id`, hay que unir con `movimiento_detalles` (`EXISTS` o
  `DISTINCT`). Usar SQL builder o `raw` para evitar duplicados.
- Orden descendente por `fecha_hora`.
- Devolver cabecera con `tipo` (código), `usuario` (username), sectores y cantidad de líneas.
- **Resultado esperado:** `GET /movimientos?tipo_codigo=EGRESO&fecha_desde=...` devuelve lo esperado.

**Paso 3 — Detalle**

```ts
@Get(':id')
@RequirePermissions('CONSULTAR')
async findOne(@Param('id') id: string) {
  return this.service.findOne(BigInt(id));
}
```

- Incluir:
  - cabecera con tipo, usuario y sectores;
  - detalles con producto (código, nombre), lote (número, vencimiento), sector, signo, cantidades;
  - `generoStockNegativo`.
- 404 si no existe.
- **Resultado esperado:** la respuesta permite reconstruir el movimiento completo.

**Paso 4 — Alcance de Enfermería**

- Si el usuario es Enfermería, filtrar por su sector (origen o destino) salvo que tenga un permiso
  explícito de ver todo.
- **Resultado esperado:** no ve movimientos de otros sectores.

#### F. Pruebas

1. Listado vacío → `data: []`, `total: 0`.
2. Filtro por tipo, fechas, producto, lote, sectores y usuario.
3. Paginación correcta.
4. Detalle existente → cabecera + líneas + lote.
5. Detalle inexistente → 404.
6. Enfermería solo ve su sector.
7. `id` inválido (no numérico) → 400.

#### G. Criterios de aceptación

1. `GET /api/v1/movimientos` y `GET /api/v1/movimientos/:id` existen y están documentados.
2. Filtros y paginación funcionan.
3. El detalle incluye trazabilidad por lote.
4. Enfermería respeta su alcance.
5. Los `BigInt` se serializan correctamente.

#### H. Errores frecuentes

- **Duplicar filas al unir detalles:** usar `DISTINCT`/`EXISTS`.
- **Parsear el id con `Number`:** pierde precisión en `BigInt`.
- **Fechas sin zona:** interpretar el rango en zona Argentina.
- **No filtrar por sector para Enfermería:** fuga de información.

#### I. Resultado final

El historial es consultable y trazable, y alimenta los reportes.

#### J. Documentación y entrega

- Swagger con filtros y ejemplo de detalle.
- Commit: `feat(movements): historial y detalle con trazabilidad (T2.8)`.

### Cierre de Fase 2

Se puede avanzar a F3 cuando:

- Los 8 tipos funcionan y tienen tests.
- La concurrencia está cubierta al menos manualmente (T4.2 la formaliza).
- No hay `UPDATE`/`DELETE` sobre tablas append-only.
- El historial y los rechazos auditados funcionan.
- `npm test`, `npm run lint` y `npx tsc --noEmit` en verde.

---

## Fase 3 — Alertas Automáticas, Cron Jobs y Reportes Operativos

**Objetivo:** alertas en tiempo real, tareas programadas de vencimiento y los 6 reportes institucionales
con exportación.

**Depende de:** F2 completo.

**Criterio de aceptación de la fase:** alertas disparadas y resueltas automática y manualmente, cron
con auditoría y los 6 reportes exportando datos precisos.

---

### T3.1 — Alertas síncronas en la transacción de movimientos

**Responsable:** Rebeca.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Completar `AlertEvaluatorService` para que, dentro de la transacción del movimiento, cree o resuelva
`STOCK_NEGATIVO` y `STOCK_BAJO` de forma idempotente.

#### B. ¿Por qué necesitamos hacerlo?

BR-029: si la alerta se generara después del commit, podría no coincidir con el stock real. Además, la
resolución automática evita que un operador tenga que cerrar alertas que el sistema ya sabe obsoletas.

#### C. Conceptos que debemos conocer

- **`uq_alertas_abiertas`**: índice único parcial sobre `(tipo_alerta, producto_id, sector_id, lote_id)
  WHERE estado <> 'RESUELTA'`, con `NULLS NOT DISTINCT`. Se usa `ON CONFLICT DO NOTHING`.
- **Resolución**: `estado = 'RESUELTA'`, `fecha_resolucion = NOW()`, `usuario_resolucion_id = NULL`.
- **Umbral**: `stock_minimo_sector` si no es `NULL`; si no, `stock_minimo_global`.
- **Consolidado**: para `STOCK_BAJO` se compara el total del producto (todos los sectores/lotes) contra
  el umbral. Para `STOCK_NEGATIVO` se evalúa la terna.
- **Severidades**: `STOCK_NEGATIVO` → `CRITICA`; `STOCK_BAJO` → `ALTA`.

#### D. Preparación

- T1.11 (interfaz) y T2.3 (motor) terminadas.
- Revisar los `CHECK` de `alertas` (tipo, severidad, estado, coherencia de fecha de resolución).
- Tener claro que `lote_id` debe ser no nulo para alertas de vencimiento, pero puede ser nulo para stock.

#### E. Implementación paso a paso

**Paso 1 — Resolver alertas obsoletas**

```ts
async function resolverAbiertas(
  tx: PrismaTransaction,
  tipo: 'STOCK_BAJO' | 'STOCK_NEGATIVO',
  productoId: number,
  sectorId: number | null,
  loteId: number | null,
) {
  await tx.execute(
    tx.sql.public.alertas
      .update({ estado: 'RESUELTA', fechaResolucion: new Date(), usuarioResolucionId: null })
      .where((f, fns) =>
        fns.and(
          fns.eq(f.tipoAlerta, tipo),
          fns.eq(f.productoId, productoId),
          sectorId === null ? fns.isNull(f.sectorId) : fns.eq(f.sectorId, sectorId),
          loteId === null ? fns.isNull(f.loteId) : fns.eq(f.loteId, loteId),
          fns.neq(f.estado, 'RESUELTA'),
        ),
      )
      .build(),
  );
}
```

- **Por qué no se puede hacer con `db.orm...update` masivo sin `where`:** cerraría alertas de otras
  ternas. El `where` debe ser exacto.
- **Resultado esperado:** al normalizarse el stock, las alertas abiertas de esa terna se cierran.

**Paso 2 — Crear alerta si corresponde**

```ts
async function crearAlerta(
  tx: PrismaTransaction,
  tipo: 'STOCK_BAJO' | 'STOCK_NEGATIVO',
  severidad: 'ALTA' | 'CRITICA',
  productoId: number,
  sectorId: number | null,
  loteId: number | null,
  mensaje: string,
) {
  await tx.execute(
    tx.sql.public.alertas
      .insert({ tipoAlerta: tipo, severidad, estado: 'ACTIVA', productoId, sectorId, loteId, mensaje })
      .onConflictDoNothing()
      .build(),
  );
}
```

- **Nota de API:** el builder debe permitir `ON CONFLICT` contra un índice parcial. Si no lo expresa,
  usar `tx.raw.sql` con `ON CONFLICT DO NOTHING` (sin columnas, para que tome cualquier conflicto único).
- **Resultado esperado:** no se duplican alertas abiertas.

**Paso 3 — Implementar `evaluarStock`**

```ts
async evaluarStock(tx: PrismaTransaction, evento: StockEvaluationEvent): Promise<void> {
  const negativo = comparar(evento.cantidadResultante, '0') < 0;

  if (negativo) {
    await crearAlerta(tx, 'STOCK_NEGATIVO', 'CRITICA', evento.productoId, evento.sectorId, evento.loteId,
      `Stock negativo: ${evento.cantidadResultante}`);
  } else {
    await resolverAbiertas(tx, 'STOCK_NEGATIVO', evento.productoId, evento.sectorId, evento.loteId);
  }

  const bajo = comparar(evento.stockTotal, evento.umbralMinimo) <= 0;
  if (bajo) {
    await crearAlerta(tx, 'STOCK_BAJO', 'ALTA', evento.productoId, evento.sectorId, null,
      `Stock total ${evento.stockTotal} por debajo del umbral ${evento.umbralMinimo}`);
  } else {
    await resolverAbiertas(tx, 'STOCK_BAJO', evento.productoId, evento.sectorId, null);
  }
}
```

- **`sectorId` en `STOCK_BAJO`:** si el umbral es del sector, la alerta debe ser por sector; si es el
  global, usar `sectorId = null`. Acordar la convención y documentarla. La guía usa el sector de la línea
  afectada, que es el caso más útil para el operador.
- **Resultado esperado:** cada movimiento deja el estado de alertas coherente.

**Paso 4 — Invocar desde el motor**

- Después de actualizar stock, y antes del `COMMIT`, por cada terna afectada:
  `await this.alertEvaluator.evaluarStock(tx, evento)`.
- **Resultado esperado:** si el movimiento falla después, no quedan alertas.

#### F. Pruebas

1. Egreso que deja cantidad 0 con umbral 100 → `STOCK_BAJO` creada.
2. Egreso que deja la terna negativa → `STOCK_NEGATIVO` creada.
3. Reposición que supera el umbral → alertas resueltas.
4. Dos egresos seguidos → una sola alerta abierta (no duplica).
5. Rollback del movimiento → no quedan alertas.
6. La resolución automática deja `usuario_resolucion_id = NULL` y `fecha_resolucion` no nula.
7. `STOCK_NEGATIVO` se resuelve al volver a `>= 0`.

#### G. Criterios de aceptación

1. La evaluación corre dentro de la transacción.
2. Se crean y resuelven ambos tipos de alerta.
3. No hay duplicados abiertos.
4. Las severidades son las definidas.
5. La resolución automática cumple los `CHECK` de la tabla.
6. Tests unitarios con `tx` simulado o base de prueba.

#### H. Errores frecuentes

- **Evaluar después del commit:** alertas desincronizadas.
- **Usar `upsert` sobre el índice parcial:** no es posible; usar `ON CONFLICT DO NOTHING`.
- **Cerrar todas las alertas del producto:** el `where` debe incluir la terna.
- **Comparar el stock de la terna contra el umbral global:** el consolidado es la suma.
- **Fechas de resolución inconsistentes:** el `CHECK` exige que `RESUELTA` tenga fecha y el resto no.

#### I. Resultado final

Las alertas reflejan el stock real en todo momento y se cierran solas cuando corresponde.

#### J. Documentación y entrega

- Documentar la regla de umbral y consolidado.
- Commit: `feat(alerts): evaluación síncrona de stock (T3.1)`.

---

### T3.2 — Gestión manual de alertas

**Responsable:** Rebeca.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Listar alertas con filtros y permitir reconocerlas y resolverlas manualmente, manteniendo separados los
campos de reconocimiento y resolución.

#### B. ¿Por qué necesitamos hacerlo?

BR-032: reconocer (“ya la vi”) y resolver (“ya está solucionada”) son actos distintos y deben quedar
atribuidos a usuarios distintos si corresponde. El operador necesita una bandeja de trabajo.

#### C. Conceptos que debemos conocer

- **Estados**: `ACTIVA` → `RECONOCIDA` → `RESUELTA`.
- **Reconocer**: setea `usuario_reconocimiento_id` y `fecha_reconocimiento`; no toca la resolución.
- **Resolver**: setea `usuario_resolucion_id` y `fecha_resolucion`; **preserva** el reconocimiento.
- **Idempotencia**: reconocer dos veces no debe romper; resolver una resuelta devuelve 409 o 200 según
  se decida (documentarlo).

#### D. Preparación

- T3.1 terminada.
- Revisar los `CHECK` de `alertas`.

#### E. Implementación paso a paso

**Paso 1 — Listado**

- `GET /alertas` con filtros `tipo_alerta`, `estado`, `severidad`, `producto_id`, `sector_id`, `lote_id`,
  rango de fechas y paginación.
- Para Enfermería, filtrar por su sector.
- Devolver producto, sector, lote y los datos de reconocimiento/resolución.
- **Resultado esperado:** bandeja filtrable.

**Paso 2 — Reconocer**

```ts
@Patch(':id/reconocer')
@RequirePermissions('CONSULTAR')
reconocer(@Param('id') id: string, @CurrentUser() user: AuthUser) {
  return this.service.reconocer(BigInt(id), user);
}
```

```ts
async reconocer(id: bigint, user: AuthUser) {
  const alerta = await db.orm.public.Alertas.where({ id }).first();
  if (!alerta) throw new NotFoundException('Alerta inexistente');
  if (alerta.estado === 'RESUELTA') {
    throw new ConflictException('La alerta ya está resuelta');
  }
  return db.orm.public.Alertas.where({ id }).update({
    estado: 'RECONOCIDA',
    usuarioReconocimientoId: user.id,
    fechaReconocimiento: new Date(),
  });
}
```

- **Resultado esperado:** estado `RECONOCIDA` con usuario y fecha.

**Paso 3 — Resolver**

- Permiso `MOVER_STOCK` o `AJUSTAR_STOCK` (spec).
- Setear `estado = 'RESUELTA'`, `usuarioResolucionId`, `fechaResolucion`.
- **No** tocar `usuarioReconocimientoId` ni `fechaReconocimiento`.
- **Resultado esperado:** la alerta sale de la bandeja y conserva la traza de reconocimiento.

**Paso 4 — Auditoría**

- Auditar reconocimiento y resolución con `EXITO` y la acción correspondiente.
- **Resultado esperado:** trazabilidad completa.

#### F. Pruebas

1. Listado con filtros.
2. Reconocer una `ACTIVA` → `RECONOCIDA`.
3. Reconocer una `RESUELTA` → 409.
4. Resolver una `RECONOCIDA` → `RESUELTA`, conserva reconocimiento.
5. Resolver sin permiso → 403.
6. Enfermería solo ve alertas de su sector.
7. Auditoría de ambas acciones.

#### G. Criterios de aceptación

1. Los tres endpoints existen y están documentados.
2. Los campos de reconocimiento y resolución son independientes.
3. Se respetan los `CHECK` de estado y fecha.
4. Enfermería respeta su alcance.
5. Hay tests y auditoría.

#### H. Errores frecuentes

- **Reconocer sobrescribiendo la resolución:** no.
- **Resolver sin fecha:** el `CHECK` falla.
- **Permitir reconocer una resuelta:** estado incoherente.
- **No filtrar por sector:** fuga de información.

#### I. Resultado final

La bandeja de alertas es operable y trazable.

#### J. Documentación y entrega

- Swagger de los tres endpoints.
- Commit: `feat(alerts): gestión manual de alertas (T3.2)`.

---

### T3.3 — Cron diario de vencimientos

**Responsable:** Rebeca.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Una tarea programada que cada día a las 01:00 (hora Argentina) detecte lotes con stock vencidos y
próximos a vencer, genere o resuelva las alertas correspondientes y deje auditoría con `usuario_id =
NULL`.

#### B. ¿Por qué necesitamos hacerlo?

Nadie va a revisar vencimientos a mano todos los días. BR-030 exige el proceso diario. Además, las
alertas de vencimiento no se generan en la transacción de un movimiento porque dependen del paso del
tiempo.

#### C. Conceptos que debemos conocer

- **`@nestjs/schedule`**: se instala aparte; `ScheduleModule.forRoot()` habilita los decoradores.
- **`@Cron('0 1 * * *', { timeZone: 'America/Argentina/Buenos_Aires' })`**: la zona es explícita; no
  depender de la del servidor.
- **Idempotencia**: el índice parcial evita duplicados; el cron puede correr dos veces sin daño.
- **Auditoría de sistema**: `usuario_id = NULL`, `accion = 'JOB_ALERTAS_VENCIMIENTO'`.
- **Resolución por agotamiento**: si un lote ya no tiene stock > 0, sus alertas de vencimiento se
  resuelven.

#### D. Preparación

- T1.8 y U-09.
- Instalar:

```powershell
npm install @nestjs/schedule
```

- Importar `ScheduleModule.forRoot()` en `AppModule`.
- Definir si el job puede dispararse manualmente (endpoint administrativo). El spec lo sugiere; si se
  implementa, protegerlo con `ADMIN_USUARIOS` o `REGULARIZAR`.

#### E. Implementación paso a paso

**Paso 1 — Servicio del job**

```ts
@Injectable()
export class VencimientosJob {
  private readonly logger = new Logger(VencimientosJob.name);

  constructor(
    private readonly alertas: AlertasService,
    private readonly audit: AuditService,
  ) {}

  @Cron('0 1 * * *', { timeZone: 'America/Argentina/Buenos_Aires' })
  async ejecutar(): Promise<void> {
    this.logger.log('Iniciando job de vencimientos');
    const resumen = await this.alertas.procesarVencimientos();
    await this.audit.registrar({
      usuarioId: null,
      accion: 'JOB_ALERTAS_VENCIMIENTO',
      entidadAfectada: 'alertas',
      resultado: 'EXITO',
      estadoPosterior: resumen,
      ipOrigen: null,
    });
  }
}
```

- **Por qué `usuarioId: null`:** es un proceso del sistema.
- **Resultado esperado:** el job aparece registrado al arrancar.

**Paso 2 — Detectar vencidos**

```sql
-- lotes con stock físico y vencidos
SELECT s.id AS stock_id, s.producto_id, s.sector_id, s.lote_id, s.cantidad
FROM stock s
JOIN lotes l ON l.id = s.lote_id
WHERE l.activo = TRUE
  AND s.cantidad > 0
  AND l.fecha_vencimiento < CURRENT_DATE;
```

- Para cada fila: crear alerta `VENCIDO` (`CRITICA`, `lote_id` obligatorio) y resolver cualquier
  `PROXIMO_VENCER` abierta de esa terna.

**Paso 3 — Detectar próximos a vencer**

```sql
SELECT s.id, s.producto_id, s.sector_id, s.lote_id, s.cantidad
FROM stock s
JOIN lotes l ON l.id = s.lote_id
JOIN productos p ON p.id = s.producto_id
WHERE l.activo = TRUE
  AND s.cantidad > 0
  AND l.fecha_vencimiento >= CURRENT_DATE
  AND l.fecha_vencimiento <= CURRENT_DATE + p.dias_alerta_vencimiento;
```

- Crear `PROXIMO_VENCER` (`MEDIA` o `ALTA` según criterio; documentarlo).
- Resolver `VENCIDO` si el lote ya no está vencido (caso raro, pero posible si se corrigió la fecha).

**Paso 4 — Resolver por agotamiento**

```sql
SELECT a.id
FROM alertas a
WHERE a.tipo_alerta IN ('PROXIMO_VENCER', 'VENCIDO')
  AND a.estado <> 'RESUELTA'
  AND NOT EXISTS (
    SELECT 1 FROM stock s
    WHERE s.producto_id = a.producto_id
      AND s.lote_id = a.lote_id
      AND (a.sector_id IS NULL OR s.sector_id = a.sector_id)
      AND s.cantidad > 0
  );
```

- Resolver esas alertas con `usuario_resolucion_id = NULL`.
- **Resultado esperado:** no quedan alertas de lotes agotados.

**Paso 5 — Transacción y errores**

- Ejecutar cada fase en su propia transacción o una sola, según volumen. Si una fase falla, auditar
  `ERROR` y no tumbar el proceso del servidor.
- **Resultado esperado:** el job es robusto y deja traza.

#### F. Pruebas

1. Ejecutar el job con un lote vencido y stock > 0 → alerta `VENCIDO`.
2. Lote próximo a vencer → `PROXIMO_VENCER`.
3. Lote con stock 0 → alerta resuelta.
4. Ejecutar dos veces → sin duplicados.
5. Auditoría con `usuario_id = NULL`.
6. La zona horaria es Argentina (verificar con un mock de reloj o ejecución manual).

#### G. Criterios de aceptación

1. El job corre a las 01:00 de Argentina.
2. Genera y resuelve alertas según las reglas.
3. Es idempotente.
4. Audita la ejecución con `usuario_id = NULL`.
5. Los errores no tumban la aplicación.
6. Hay tests del servicio (sin depender del scheduler real).

#### H. Errores frecuentes

- **Usar la zona del servidor:** el job corre a otra hora.
- **No filtrar `cantidad > 0`:** alerta lotes que ya no existen físicamente.
- **Duplicar alertas:** usar el `ON CONFLICT`.
- **Auditar con un usuario:** es un proceso del sistema.
- **Hacer todo en una transacción gigante:** bloqueos largos.

#### I. Resultado final

Los vencimientos se detectan y comunican todos los días sin intervención.

#### J. Documentación y entrega

- Documentar horario, zona y criterios de severidad.
- Commit: `feat(alerts): cron diario de vencimientos (T3.3)`.

---

### T3.4 — Módulo `reports` con los 6 endpoints

**Responsable:** Rebeca.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Exponer los 6 reportes del spec §4.6 con paginación JSON y exportación `?format=csv|xlsx`.

#### B. ¿Por qué necesitamos hacerlo?

Es lo que la institución usa para gestionar: stock, consumos, ingresos, vencimientos y saldos negativos.
Sin exportación, el uso real queda limitado a mirar pantalla.

#### C. Conceptos que debemos conocer

- **Reportes**: `stock`, `movimientos`, `consumos`, `ingresos`, `vencimientos`, `saldos-negativos`.
- **Formato**: por defecto JSON; `csv` y `xlsx` como descarga.
- **U-06**: PDF está descartado salvo confirmación. Implementar solo `csv|xlsx`.
- **Filtros comunes**: rango de fechas, sector, producto, lote, tipo.
- **Fechas**: el rango se interpreta en zona Argentina.
- **Streaming**: para exportaciones grandes, generar el archivo por streaming en lugar de cargar todo en
  memoria (Nest puede devolver un `ReadableStream`).

#### D. Preparación

- T2.8 y U-06.
- Instalar la librería de Excel:

```powershell
npm install exceljs
```

- (No se necesita nada para CSV: se puede generar a mano respetando el escape de comas y comillas.)
- Acordar con Kevin las consultas de T3.5.

#### E. Implementación paso a paso

**Paso 1 — Estructura**

```text
src/modules/reports/
├── reports.module.ts
├── reports.controller.ts
├── reports.service.ts
├── exporters/
│   ├── csv.exporter.ts
│   └── xlsx.exporter.ts
└── dto/
    ├── stock-report.query.ts
    ├── movimientos-report.query.ts
    ├── consumos-report.query.ts
    ├── ingresos-report.query.ts
    ├── vencimientos-report.query.ts
    └── saldos-negativos-report.query.ts
```

**Paso 2 — Controller único**

```ts
@ApiTags('reportes')
@Controller('reportes')
export class ReportsController {
  @Get('stock')
  @RequirePermissions('CONSULTAR')
  stock(@Query() q: StockReportQuery, @Res({ passthrough: true }) res: Response) {
    return this.reports.stock(q, res);
  }
  // ... un método por reporte
}
```

- **`format`**: `@IsIn(['json', 'csv', 'xlsx'])`, default `json`.
- Si el formato es de descarga, setear `Content-Type` y `Content-Disposition` y devolver el buffer/stream.
- **Resultado esperado:** `GET /reportes/stock?format=csv` descarga el archivo.

**Paso 3 — Reportes**

1. **Stock**: `stock` + `productos` + `sectores` + `lotes`, agrupable por producto/sector/lote, con
   estado derivado y días al vencimiento. Reutilizar `estadoStock` de T1.5.
2. **Movimientos**: cabeceras + detalles con los filtros del spec; reutilizar la consulta de T2.8.
3. **Consumos**: detalles `-1` de movimientos `EGRESO`, agrupados por sector clínico y producto en el
   rango; neto de devoluciones si el filtro lo pide.
4. **Ingresos**: movimientos `INGRESO` con lote y vencimiento.
5. **Vencimientos**: lotes con `cantidad > 0` y estado `PROXIMO_VENCER` o `VENCIDO`.
6. **Saldos negativos**: `stock WHERE cantidad < 0` + último movimiento con
   `genero_stock_negativo = TRUE` que lo originó.

- **Resultado esperado:** cada endpoint devuelve datos coherentes con F2.

**Paso 4 — Exportadores**

```ts
export function aCsv(filas: Record<string, unknown>[], columnas: string[]): string {
  const escapar = (v: unknown) => {
    const s = v === null || v === undefined ? '' : String(v);
    return /[",\n;]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
  };
  const encabezado = columnas.map(escapar).join(',');
  const cuerpo = filas.map((f) => columnas.map((c) => escapar(f[c])).join(','));
  return [encabezado, ...cuerpo].join('\r\n');
}
```

- Para XLSX, usar `exceljs` con `Workbook`/`Worksheet` y devolver `workbook.xlsx.writeBuffer()`.
- **Resultado esperado:** el CSV abre correctamente en Excel (BOM UTF-8 si hay acentos) y el XLSX
  también.

#### F. Pruebas

1. Cada reporte con datos devuelve las filas esperadas.
2. `format=json` (default) devuelve JSON paginado.
3. `format=csv` devuelve `text/csv` con encabezados y escape correcto.
4. `format=xlsx` devuelve un archivo válido.
5. Filtros de fecha/sector/producto se aplican.
6. Sin `CONSULTAR` → 403.
7. Enfermería solo ve su sector (si aplica al reporte).

#### G. Criterios de aceptación

1. Los 6 endpoints existen y están documentados.
2. Exportan `csv` y `xlsx` correctamente.
3. Los datos respetan los filtros y la zona horaria.
4. Los decimales se exportan con 2 decimales.
5. Hay tests de las consultas y de los exportadores.

#### H. Errores frecuentes

- **CSV sin escapar comas/comillas:** columnas corridas.
- **Excel con números como texto o al revés:** definir formato por columna.
- **Cargar millones de filas en memoria:** usar streaming.
- **Fechas en UTC:** corrimiento de un día.
- **Implementar PDF sin decisión:** U-06 pendiente.

#### I. Resultado final

Los reportes están disponibles en pantalla y como archivo, con datos consistentes.

#### J. Documentación y entrega

- Swagger con `format` y ejemplos.
- Commit: `feat(reports): seis reportes con exportación csv/xlsx (T3.4)`.

---

### T3.5 — Consultas de soporte para reportes

**Responsable:** Kevin.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Tener consultas SQL reutilizables (vistas o funciones) que resuelvan las agregaciones de stock por
sector, umbrales y consumos, para que los reportes no dupliquen lógica.

#### B. ¿Por qué necesitamos hacerlo?

Los reportes de T3.4 necesitan agregaciones complejas. Si cada reporte arma su propio SQL, las cifras
pueden diferir entre pantallas. Centralizar las consultas garantiza una sola definición de “stock
consolidado”, “umbral” y “consumo”.

#### C. Conceptos que debemos conocer

- **Vista vs consulta en el servicio**: una vista versionada en `db/` es más fácil de auditar; una
  consulta en el servicio es más flexible. Para el MVP, se recomienda **consulta en SQL builder/raw**
  dentro de un módulo `inventory`, y dejar la vista para más adelante.
- **`stock_minimo_sector` o `stock_minimo_global`**: `COALESCE(s.stock_minimo_sector, p.stock_minimo_global)`.
- **Consolidado**: `SUM(s.cantidad)` por producto y sector.
- **Índices**: las consultas deben usar `idx_stock_sector` y los de `movimiento_detalles`.
- **Si se crea una vista**: va en `db/` y requiere `contract infer` + `contract emit`.

#### D. Preparación

- T1.5 terminada.
- Acordar con Rebeca la interfaz (métodos y tipos de retorno).

#### E. Implementación paso a paso

**Paso 1 — Definir las consultas**

| Consulta | Salida |
| :--- | :--- |
| `stockPorSector(productoId?)` | producto, sector, cantidad, umbral, estado |
| `stockConsolidado(productoId?)` | producto, total, umbral global, estado |
| `consumosPorSector(desde, hasta)` | sector, producto, cantidad consumida |
| `umbralAplicado(productoId, sectorId)` | umbral |

**Paso 2 — Implementar con SQL builder o raw**

```ts
const stock = db.sql.public.stock;
const productos = db.sql.public.productos;

const plan = stock
  .innerJoin(productos, (f, fns) => fns.eq(f.productoId, productos.columns.id))
  .select('productoId', 'sectorId')
  .select('cantidad', (f, fns) => fns.sum(f.cantidad))
  .select('umbral', (f, fns) =>
    fns.raw`COALESCE(${f.stockMinimoSector}, ${productos.columns.stockMinimoGlobal})`.returns('pg/numeric@1'))
  .groupBy('productoId', 'sectorId')
  .build();
```

- **Nota de API:** verificar `fns.sum`, `groupBy` y `fns.raw(...).returns(...)` en la referencia de
  Prisma 8. Si el builder no lo cubre, usar `db.raw.sql` con `.returnsRow({...})`.
- **Resultado esperado:** una sola definición de umbral y consolidado.

**Paso 3 — Exponer como servicio**

- `InventoryQueriesService` con métodos tipados.
- Sin controlador propio (o uno interno), para que solo los reportes lo consuman.
- **Resultado esperado:** T3.4 lo inyecta y no escribe SQL de agregación.

#### F. Pruebas

1. `stockPorSector` devuelve una fila por producto/sector con umbral correcto.
2. Con `stock_minimo_sector` nulo usa el global.
3. `stockConsolidado` suma todos los lotes del producto.
4. `consumosPorSector` agrupa solo `EGRESO` y en el rango.
5. Comparar resultados con una consulta SQL manual de control.

#### G. Criterios de aceptación

1. Las consultas están centralizadas y tipadas.
2. Usan el umbral correcto.
3. Coinciden con SQL de control.
4. No duplican lógica en los reportes.
5. Tienen tests.

#### H. Errores frecuentes

- **Duplicar el `COALESCE` en cada reporte:** una sola definición.
- **Sumar lotes vencidos como disponibles:** decidir y documentar si se excluyen.
- **No agrupar bien:** filas duplicadas.
- **Olvidar el `WHERE` de sector:** totales globales donde se esperaba por sector.

#### I. Resultado final

Los reportes comparten consultas confiables.

#### J. Documentación y entrega

- Documentar las fórmulas de umbral y consolidado.
- Commit: `feat(inventory): consultas de soporte para reportes (T3.5)`.

---

### T3.6 — Verificación de auditoría de procesos automáticos

**Responsable:** Ignacio.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Confirmar y dejar probado que los procesos automáticos (cron, resoluciones automáticas) auditan con
`usuario_id = NULL`, y que las acciones con claves compuestas se registran correctamente en
`auditoria_logs`.

#### B. ¿Por qué necesitamos hacerlo?

BR-033 y la trazabilidad institucional: si un proceso automático no deja rastro, no se puede explicar
por qué cambió el estado de una alerta. Si una clave compuesta se guarda mal, la auditoría no permite
reconstruir el hecho.

#### C. Conceptos que debemos conocer

- **`usuario_id` nullable**: procesos del sistema no tienen usuario.
- **`username_intentado`**: para logins fallidos de usuarios inexistentes.
- **`entidad_id` string**: para claves compuestas.
- **`estado_posterior` JSONB**: resumen del resultado del proceso.

#### D. Preparación

- T1.9 y T3.3 terminadas.
- Tener un entorno con el job ejecutable manualmente.

#### E. Implementación paso a paso

**Paso 1 — Revisar cada escritura automática**

| Proceso | `usuario_id` | `accion` | `entity_id` |
| :--- | :--- | :--- | :--- |
| Cron de vencimientos | `NULL` | `JOB_ALERTAS_VENCIMIENTO` | `null` |
| Resolución automática de alerta | `NULL` | `ALERTA_RESUELTA_AUTO` | id de la alerta |
| Cambio de rol-permiso | usuario admin | `ROL_PERMISO_ACTUALIZADO` | `rol_id:X,permiso_id:Y` |

**Paso 2 — Corregir lo que falte**

- Si una resolución automática no audita, agregarla en `AlertEvaluatorService` (T3.1).
- Si una clave compuesta se guarda como `[rolId, permisoId]`, cambiarla a string legible.
- **Resultado esperado:** todas las acciones del sistema quedan trazadas.

**Paso 3 — Prueba de verificación**

- Ejecutar el job manualmente y consultar `GET /auditoria?accion=JOB_ALERTAS_VENCIMIENTO`.
- Verificar `usuario_id = NULL` y un `estado_posterior` con el resumen.
- **Resultado esperado:** evidencia reproducible.

#### F. Pruebas

1. Cron → fila con `usuario_id = NULL`.
2. Resolución automática → fila con `usuario_id = NULL` y el id de la alerta.
3. Acción con clave compuesta → `entidad_id` legible.
4. Acción humana → `usuario_id` no nulo.
5. Login fallido de usuario inexistente → `username_intentado` y `usuario_id = NULL`.

#### G. Criterios de aceptación

1. Todos los procesos automáticos auditan.
2. `usuario_id = NULL` cuando no hay usuario.
3. Las claves compuestas son legibles.
4. No se guardan datos sensibles.
5. Hay evidencia de la verificación.

#### H. Errores frecuentes

- **Auditar con un usuario “sistema” inventado:** debe ser `NULL`.
- **Guardar un array en `entidad_id`:** la columna es varchar.
- **No auditar resoluciones automáticas:** se pierde la causa del cambio.
- **Duplicar auditoría del job:** una fila por ejecución.

#### I. Resultado final

La auditoría cubre también lo que hace el sistema sin intervención humana.

#### J. Documentación y entrega

- Documentar la tabla de acciones automáticas.
- Commit: `test(audit): verificar auditoría de procesos automáticos (T3.6)`.

### Cierre de Fase 3

Se puede avanzar a F4 cuando:

- Las alertas se crean y resuelven en la transacción.
- El cron corre y audita.
- Los 6 reportes exportan.
- La auditoría de procesos automáticos está verificada.
- Todo en verde (`test`, `lint`, `tsc`).

---

## Fase 4 — Pruebas Integrales (QA), Concurrencia y Hardening

**Objetivo:** validar el cumplimiento de las reglas mediante pruebas unitarias, de integración y de
estrés concurrente, y dejar el sistema listo para entregar.

**Depende de:** F0–F3.

**Criterio de aceptación de la fase:** suite SQL aprobada, concurrencia serializada correctamente,
matriz RBAC verificada y ciclo operativo completo auditado.

---

### T4.1 — Ejecutar y validar `db/farmacia_mvp_tests_v2.sql`

**Responsable:** Ignacio.
**Estado:** Pendiente en el plan; la suite ya pasó 34/34 en el relevamiento (R-01).

#### A. ¿Qué queremos lograr?

Repetir formalmente la suite SQL como regresión de la fase, verificando inmutabilidad append-only,
inmutabilidad de trazabilidad y FKs compuestas lote-producto, y dejar evidencia.

#### B. ¿Por qué necesitamos hacerlo?

Es la última red de seguridad antes de entregar. En F4 ya hay código que escribe en la base: si un
trigger se perdió o un índice cambió, la suite lo detecta. Además, cierra formalmente T0.7.

#### C. Conceptos que debemos conocer

- La suite se ejecuta dentro de `BEGIN ... ROLLBACK`; no deja datos.
- 34 casos: restricciones, triggers, FKs compuestas, alertas.
- Un `FAIL` es un problema de la base, no del test.
- `RAISE NOTICE` es la salida de cada caso.

#### D. Preparación

- `scripts/run-sql-tests.cjs` de T0.7 (o `psql`).
- Base `farmacia_db` accesible.
- Commit congelado.

#### E. Implementación paso a paso

1. Ejecutar `npm run db:test` (o `psql -v ON_ERROR_STOP=1 -d farmacia_db -f db/farmacia_mvp_tests_v2.sql`).
2. Confirmar `PASS: 34 | FAIL: 0`.
3. Contar `productos`, `movimientos`, `alertas` antes y después: deben coincidir.
4. Guardar la salida en `docs/evidencias/T4.1-suite-sql.txt`.
5. Actualizar T4.1 en el plan.

#### F. Pruebas

- Ejecución completa.
- Verificación de no persistencia.
- (Opcional, en base descartable) quitar un trigger y confirmar que el caso falla.

#### G. Criterios de aceptación

1. 34/34 sin FAIL.
2. Sin cambios de datos.
3. Evidencia guardada.
4. Plan actualizado.

#### H. Errores frecuentes

- Ejecutar contra otra base.
- Cerrar la conexión antes del `ROLLBACK`.
- Confundir `FAIL` con error de infraestructura.

#### I. Resultado final

La base demuestra que enforcea las reglas.

#### J. Documentación y entrega

- Evidencia y actualización del plan.
- Commit: `test(db): regresión SQL 34/34 en F4 (T4.1)`.

---

### T4.2 — Prueba de concurrencia

**Responsable:** Rebeca + Kevin.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Demostrar que 10 egresos simultáneos sobre la misma terna se serializan: no hay *lost updates* y no
aparecen negativos no autorizados.

#### B. ¿Por qué necesitamos hacerlo?

Es el riesgo más caro del sistema. Una prueba de concurrencia real (no simulada) es la única forma de
confiar en `FOR UPDATE`. T2.4 lo implementa; acá se verifica.

#### C. Conceptos que debemos conocer

- **`Promise.all`** de 10 requests HTTP o de 10 llamadas al service con conexiones independientes.
- **Resultado esperado**: si el stock es 100 y cada egreso es 10, los 10 pasan y el stock queda 0; si el
  stock es 50, 5 pasan y 5 fallan con 422 (sin permiso de negativo).
- **Sin permisos de negativo** para que el fallo sea determinista.
- **Aislamiento**: cada request debe usar su propia conexión/transacción.

#### D. Preparación

- T2.4 y T2.5 terminadas.
- Un producto, un lote, stock conocido.
- Un usuario con `MOVER_STOCK` pero sin `PERMITIR_NEGATIVO`.

#### E. Implementación paso a paso

**Paso 1 — Preparar el escenario**

```sql
-- Ejemplo de control; ajustar ids reales
INSERT INTO stock (producto_id, sector_id, lote_id, cantidad)
VALUES (1, 1, 1, 50.00)
ON CONFLICT (producto_id, sector_id, lote_id) DO UPDATE SET cantidad = 50.00;
```

**Paso 2 — Script de prueba**

```ts
// test/concurrency.e2e-spec.ts (esquema)
const peticiones = Array.from({ length: 10 }, (_, i) =>
  request(app.getHttpServer())
    .post('/api/v1/movimientos')
    .set('Authorization', `Bearer ${token}`)
    .send({
      tipo_codigo: 'EGRESO',
      sector_origen_id: 1,
      items: [{ producto_id: 1, lote_id: 1, cantidad: '10.00' }],
      motivo: `Concurrencia ${i}`,
    }),
);

const respuestas = await Promise.all(peticiones);
const exitos = respuestas.filter((r) => r.status === 201).length;
const rechazos = respuestas.filter((r) => r.status === 422).length;
expect(exitos).toBe(5);
expect(rechazos).toBe(5);
```

- **Verificar el stock final**: debe ser `0.00`, nunca negativo.
- **Verificar la suma de detalles**: `SUM(signo * cantidad)` de los movimientos exitosos debe ser `-50`.
- **Resultado esperado:** serialización correcta.

**Paso 3 — Repetir con permiso de negativo**

- Con `PERMITIR_NEGATIVO`, los 10 pasan y el stock queda `-50`; la cabecera con negativo tiene
  `genero_stock_negativo = TRUE`.
- **Resultado esperado:** el negativo es explícito y auditable.

#### F. Pruebas

1. 10 egresos sobre stock 50 → 5 OK, 5 rechazos, stock 0.
2. 10 egresos sobre stock 100 → 10 OK, stock 0.
3. Con negativo → 10 OK, stock −50, flag `TRUE`.
4. Sin *lost update*: el stock coincide con la suma de detalles.
5. No hay deadlocks (o se reintentan correctamente).

#### G. Criterios de aceptación

1. La prueba es reproducible y determinista.
2. No hay negativos no autorizados.
3. El stock final coincide con la contabilidad de detalles.
4. Se documenta el resultado.

#### H. Errores frecuentes

- **Reutilizar una sola conexión:** las transacciones se serializan por accidente.
- **Permitir negativo sin querer:** el test deja de ser determinista.
- **No resetear el stock entre corridas:** resultados falsos.
- **Asumir orden de respuestas:** con `Promise.all` el orden no importa.

#### I. Resultado final

La serialización está demostrada con evidencia.

#### J. Documentación y entrega

- Test e2e o script versionado.
- Evidencia en `docs/evidencias/T4.2-concurrencia.txt`.
- Commit: `test(movements): prueba de concurrencia sin lost updates (T4.2)`.

---

### T4.3 — Matriz RBAC + alcance de sector

**Responsable:** Kevin.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Verificar, rol por rol y endpoint por endpoint, que los permisos del seed se respetan y que Enfermería
solo opera en su sector, con los 403 auditados como `RECHAZADO`.

#### B. ¿Por qué necesitamos hacerlo?

Es la garantía de seguridad del sistema. Un permiso mal aplicado puede permitir que Enfermería ajuste
stock o que un administrativo mueva mercadería sin ser su función.

#### C. Conceptos que debemos conocer

- **Matriz**: filas = roles, columnas = acciones; cada celda = permitido/denegado.
- **Seed real** (ver 0.5.e): el Administrador **no** tiene `MOVER_STOCK`.
- **Alcance**: no es un permiso; es un filtro por `sector_principal_id`.
- **Auditoría de rechazo**: el 403 debe dejar `RECHAZADO`.

#### D. Preparación

- T1.3 y T1.4 terminadas.
- Un usuario por rol, con contraseña conocida.
- T1.9 (auditoría) operativa.

#### E. Implementación paso a paso

**Paso 1 — Construir la matriz**

| Acción | Administrador | Responsable Farmacia | Personal Farmacia | Enfermería |
| :--- | :---: | :---: | :---: | :---: |
| Login / me | Sí | Sí | Sí | Sí |
| `GET /productos`, `/stock`, `/lotes` | Sí | Sí | Sí | Sí (su sector) |
| `POST/PATCH /productos` | No | Sí | Sí | No |
| `POST /lotes` | No | Sí | Sí | No |
| `POST /movimientos` EGRESO | No | Sí | Sí | Sí (su sector) |
| `POST /movimientos` AJUSTE | No | Sí | No | No |
| `POST /movimientos` REGULARIZACION | No | Sí | No | No |
| `POST /movimientos` con negativo | No | Sí | No | No |
| `GET/POST/PATCH /usuarios` | Sí | No | No | No |
| `GET /auditoria` | Sí | Sí | No | No |
| `GET /sectores` | Sí | Sí | Sí | Sí |

- **Aclaración:** la columna del Administrador refleja el seed; si el equipo decide cambiar la matriz,
  primero se cambia el seed y se documenta.
- **Resultado esperado:** la matriz es la referencia de las pruebas.

**Paso 2 — Automatizar los casos**

- Test e2e parametrizado: por cada (rol, endpoint, método) hacer la request y comparar el status.
- Para Enfermería, probar su sector (200) y uno ajeno (403).
- **Resultado esperado:** una tabla de resultados en la salida del test.

**Paso 3 — Verificar auditoría de rechazos**

- Después de un 403, consultar `GET /auditoria?resultado=RECHAZADO` y confirmar la fila.
- **Resultado esperado:** cada rechazo tiene traza.

#### F. Pruebas

1. Cada celda “Sí” devuelve 2xx.
2. Cada celda “No” devuelve 403.
3. Enfermería con sector propio → 200; ajeno → 403.
4. Sin token → 401 en todo excepto login.
5. Los 403 quedan auditados.
6. `debe_cambiar_password = TRUE` bloquea endpoints operativos (T1.2).

#### G. Criterios de aceptación

1. La matriz está documentada y probada.
2. No hay accesos cruzados.
3. Los rechazos se auditan.
4. Los tests son reproducibles y cubren los 4 roles.

#### H. Errores frecuentes

- **Asumir que el Administrador puede mover stock:** el seed dice que no.
- **Probar solo el rol “feliz”:** faltan los negativos.
- **Olvidar el 401 sin token:** es parte de la matriz.
- **No limpiar tokens entre casos:** se mezclan identidades.

#### I. Resultado final

La seguridad está verificada de punta a punta.

#### J. Documentación y entrega

- Matriz en la documentación.
- Test e2e parametrizado.
- Commit: `test(auth): matriz RBAC y alcance de sector (T4.3)`.

---

### T4.4 — Ciclo E2E completo

**Responsable:** Rebeca.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Ejecutar el ciclo operativo completo: `INGRESO` → `REPOSICION` (FEFO multi-lote) → `EGRESO` (genera
alertas) → `REGULARIZACION` (cierra la alerta), verificando stock, alertas y auditoría en cada paso.

#### B. ¿Por qué necesitamos hacerlo?

Es la prueba que integra todas las fases. Un sistema que pasa tests unitarios pero no completa el ciclo
no está listo para operar. Además, valida la resolución automática de alertas y el flag negativo.

#### C. Conceptos que debemos conocer

- **Secuencia**: cada paso depende del anterior y del stock resultante.
- **Datos de prueba**: producto, lotes con vencimientos distintos, sectores depósito y clínico.
- **Asserts**: stock por terna, estado de alertas, filas de auditoría.

#### D. Preparación

- F0–F3 completas.
- Base limpia o datos de prueba identificables.
- Usuarios con permisos suficientes (Responsable de Farmacia).

#### E. Implementación paso a paso

**Paso 1 — `INGRESO`**

- Ingresar en el depósito un producto con dos lotes (A vence antes, B después).
- Verificar stock `+cantidad` por lote y creación de lotes si no existían.

**Paso 2 — `REPOSICION` a un sector clínico**

- Pedir una cantidad que obligue a usar ambos lotes.
- Verificar líneas pareadas, consumo FEFO (primero A), y stock del sector.

**Paso 3 — `EGRESO` que genera alerta**

- Egresar hasta dejar el stock del sector por debajo del umbral.
- Verificar `STOCK_BAJO` (y `STOCK_NEGATIVO` si se fuerza con permiso).

**Paso 4 — `REGULARIZACION`**

- Regularizar el saldo (o reponer) y verificar que la alerta se resuelve automáticamente si el stock
  vuelve por encima del umbral.
- Verificar `usuario_resolucion_id = NULL` en la resolución automática.

**Paso 5 — Verificación global**

- `GET /movimientos` muestra los 4 movimientos con sus líneas.
- `GET /alertas` muestra el historial.
- `GET /auditoria` muestra los éxitos y la resolución.
- La suma de stock coincide con la contabilidad de detalles.

#### F. Pruebas

1. Ciclo completo en verde.
2. Stock final esperado en cada terna.
3. Alertas en el estado correcto en cada paso.
4. Auditoría de cada operación.
5. FEFO respetado en la reposición.
6. Repetir el ciclo en una base limpia para confirmar reproducibilidad.

#### G. Criterios de aceptación

1. El ciclo completo funciona sin intervención manual en la base.
2. Las alertas se crean y resuelven según corresponde.
3. La trazabilidad por lote es completa.
4. La evidencia queda documentada.

#### H. Errores frecuentes

- **No reiniciar datos:** el segundo intento falla por stock acumulado.
- **Asumir un solo lote:** la reposición multi-lote es el caso crítico.
- **No verificar alertas intermedias:** solo el estado final.
- **Olvidar la auditoría:** es parte del criterio.

#### I. Resultado final

El sistema completa el ciclo operativo real con evidencia.

#### J. Documentación y entrega

- Test e2e del ciclo.
- Evidencia en `docs/evidencias/T4.4-ciclo-e2e.txt`.
- Commit: `test(e2e): ciclo operativo completo con alertas (T4.4)`.

---

### T4.5 — Documentación y entrega

**Responsable:** Todos.
**Estado:** Pendiente.

#### A. ¿Qué queremos lograr?

Cerrar el proyecto con documentación usable: OpenAPI/Swagger revisado, colección de Postman/Insomnia,
checklist de cierre y guía de operación.

#### B. ¿Por qué necesitamos hacerlo?

Quien reciba el sistema necesita poder probarlo y operarlo sin leer el código. Una API sin colección ni
documentación verificada genera soporte eterno.

#### C. Conceptos que debemos conocer

- **OpenAPI**: Swagger se genera desde los decoradores; hay que revisar que los DTOs estén completos.
- **Colección**: requests con variables de entorno (`baseUrl`, `token`), ordenadas por flujo.
- **Checklist**: lista verificable de lo que debe estar antes de entregar.
- **Versionado**: tag o release con el commit exacto.

#### D. Preparación

- T3.4 terminada (reportes documentados).
- Todos los endpoints implementados.

#### E. Implementación paso a paso

**Paso 1 — Revisar Swagger**

- Abrir `/api/docs` y verificar:
  - todos los endpoints presentes;
  - DTOs con ejemplos y campos requeridos;
  - respuestas 200/201/400/401/403/404/409/422/423 documentadas;
  - `Authorize` con Bearer funciona.

**Paso 2 — Colección**

- Carpetas: Auth, Usuarios/Sectores, Catálogo, Lotes, Stock, Movimientos, Alertas, Reportes, Auditoría.
- Variables: `baseUrl`, `token`, ids de prueba.
- Requests de ejemplo para cada flujo, incluidos los negativos (403, 409, 422).

**Paso 3 — Checklist de cierre**

- [ ] `npm test`, `npm run test:e2e`, `npm run lint`, `npx tsc --noEmit` en verde.
- [ ] Suite SQL 34/34.
- [ ] Concurrencia verificada.
- [ ] Matriz RBAC verificada.
- [ ] Ciclo E2E verificado.
- [ ] Swagger completo.
- [ ] `.env.example` actualizado (sin secretos).
- [ ] `README` con pasos de instalación, migración/contract y ejecución.
- [ ] Plan actualizado con todas las tareas cerradas.
- [ ] Tag/release creado.

**Paso 4 — README**

- Requisitos (Node, PostgreSQL).
- Cómo crear la base y correr `db/*.sql` + seeds.
- Cómo sincronizar el contrato (`contract infer` + `contract emit`).
- Cómo correr la app, tests y lint.
- Variables de entorno.
- Enlace a esta guía y al plan.

#### F. Pruebas

1. Un integrante externo sigue el README y levanta el entorno.
2. La colección corre de punta a punta con un usuario real.
3. Swagger permite autenticarse y ejecutar un endpoint.
4. El checklist se completa sin ítems pendientes.

#### G. Criterios de aceptación

1. Swagger completo y correcto.
2. Colección importable y funcional.
3. README reproducible.
4. Checklist completo.
5. Release/tag creado.

#### H. Errores frecuentes

- **Documentar DTOs incompletos:** Swagger muestra campos que no existen o faltan.
- **Colección con tokens hardcodeados:** expira y no sirve.
- **README desactualizado:** no menciona `contract emit`.
- **Entregar sin tag:** no se sabe qué commit es la entrega.

#### I. Resultado final

El sistema queda entregable, documentado y reproducible.

#### J. Documentación y entrega

- Swagger, colección, README y checklist.
- Commit: `docs: documentación y entrega final (T4.5)`.

### Cierre de Fase 4 y del proyecto

El proyecto se considera cerrado cuando los cinco criterios de la fase están verificados y el checklist
de T4.5 está completo.

---

## Apéndices

### A. Mapa rápido de reglas de negocio a tareas

| Regla | Dónde se implementa |
| :--- | :--- |
| BR-001 (stock solo por movimiento) | T2.1, T2.3 |
| BR-002 (terna única) | T2.4 (`uq_stock_producto_sector_lote`) |
| BR-003/BR-004 (lote único, lote-vencimiento) | T1.8, T2.6 |
| BR-005 (inmutabilidad de trazabilidad) | T1.7 (409) |
| BR-006/BR-007 (fraccionamiento) | T1.10, T2.1 |
| BR-008 (vigencia) | T1.8 |
| BR-009/BR-010/BR-011 (FEFO, vencidos) | T1.6, T2.2, T2.5 |
| BR-012 a BR-019 (8 tipos) | T2.3 |
| BR-020/BR-021 (negativo y regularización) | T2.4, T2.5, T3.4 |
| BR-022 (append-only) | T2.3, T4.1 |
| BR-023 a BR-027 (RBAC) | T1.3, T1.4, T4.3 |
| BR-028 (terminales compartidas) | T1.1, T1.2 |
| BR-029 (alertas síncronas) | T1.11, T3.1 |
| BR-030 (alertas de vencimiento) | T3.3 |
| BR-031 (unicidad de alertas) | T3.1 |
| BR-032 (reconocer/resolver separados) | T3.2 |
| BR-033 (auditoría) | T1.9, T2.7, T3.6 |

### B. Glosario mínimo

- **Terna**: `(producto_id, sector_id, lote_id)` que identifica una fila de stock.
- **FEFO**: primero lo que vence antes.
- **Append-only**: solo se inserta; no se actualiza ni borra.
- **Upsert**: insertar o no hacer nada si ya existe (`ON CONFLICT DO NOTHING`).
- **Lost update**: dos transacciones leen el mismo valor y ambas escriben, perdiendo una.
- **Codec**: componente de Prisma 8 que convierte entre el tipo PostgreSQL y el tipo de TS.
- **Guard / Interceptor / Pipe / Filter**: etapas del ciclo de vida de una request en Nest.
- **DTO**: objeto que describe y valida el payload de entrada/salida.

### C. Comandos de referencia

```powershell
# Entorno
node --version                 # ^22.18
npx prisma --version           # 8.x

# Contrato (solo si cambia el DDL)
npx prisma contract infer --output ./src/prisma/contract.prisma
npm run contract:emit
npx tsc --noEmit -p tsconfig.json

# Calidad
npm run lint
npm test
npm run test:cov
npm run test:e2e

# Suite SQL (T0.7 / T4.1)
npm run db:test

# Aplicación
npm run start:dev
# Swagger: http://localhost:3000/api/docs
```

### D. Convención de commits

```text
feat(modulo): descripción breve (Tarea)
fix(modulo): descripción breve
test(modulo): descripción breve
docs: descripción breve
chore: descripción breve
```

Ejemplos: `feat(auth): login con Argon2id (T1.1)`, `fix(movements): evitar deadlock en bloqueo (T2.4)`.

### E. Recordatorios finales

1. **No** usar `prisma db push`, `db pull`, `migrate` ni `generate`. El DDL vive en `db/*.sql`.
2. **No** operar stock con `number`. Usar `decimal.util.ts`.
3. **No** actualizar ni borrar filas de `movimientos`, `movimiento_detalles` o `auditoria_logs`.
4. **No** auditar contraseñas ni hashes.
5. **Sí** correr `contract infer` + `contract emit` juntos y commitear los tres archivos.
6. **Sí** dejar evidencia de las pruebas de F4.

