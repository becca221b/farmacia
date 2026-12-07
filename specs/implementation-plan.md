# Plan de Implementación Backend — Sistema de Gestión y Automatización de Farmacia Clínica (MVP)

**Proyecto:** TFI — Sistema de Gestión y Automatización de Farmacia Clínica
**Basado en:** `specs/product_brief.md`, `specs/business_rules.md` (33 reglas) y `specs/technical-spec.md.md`
**Equipo:** Ignacio (Catálogo + Auditoría + Arquitectura Base), Kevin (Auth/RBAC + Stock/FEFO), Rebeca (Motor de Movimientos + Alertas + Reportes)
**Stack:** NestJS 12 + TypeScript 6 + Prisma ORM 8 (`@prisma/orm-postgres`, Database-First) + PostgreSQL 16+

## 1. Visión General y Estrategia de Ejecución

Este documento establece el plan de trabajo técnico para el desarrollo integral del **Backend** del Sistema de Gestión y Automatización de Farmacia Clínica, basado en **NestJS + TypeScript**, **Prisma ORM (Database-First)** y **PostgreSQL 16+**.

### 1.1 Principios Rectores
* **Fuente Única de Verdad (`farmacia_mvp.sql`):** Todo el modelo de datos, restricciones (`CHECK`, `UNIQUE NULLS NOT DISTINCT`, claves foráneas compuestas) y *triggers* de inmutabilidad (`APPEND-ONLY`) se gestionan mediante scripts SQL versionados. Prisma ORM 8 se sincroniza exclusivamente mediante `npx prisma contract infer` (introspección de la base → `src/prisma/contract.prisma`) y `npx prisma contract emit` (regenera `contract.json` + `contract.d.ts`, también disponible como `npm run contract:emit`) (queda prohibido `prisma db update`, `prisma migration plan` + `prisma db migrate`, y cualquier comando de Prisma ORM 7 como `db pull`/`generate`/`migrate dev`, que el CLI rechaza con `CLI.V7_COMMAND`).
* **Integridad Transaccional y Concurrencia:** Toda modificación de existencias pasa por el motor de movimientos dentro de transacciones ACID con bloqueo pesimista (`SELECT ... FOR UPDATE` vía `db.sql`/`.forUpdate()` o `db.raw.sql` dentro de `db.transaction(...)`) y aritmética exacta mediante el codec decimal `pg/numeric` de Prisma 8.
* **Zona Horaria Institucional:** Todas las conexiones y procesos automáticos operan bajo `America/Argentina/Buenos_Aires` (resuelto con `ALTER DATABASE farmacia_db SET timezone`, persistido en `db/farmacia_mvp.sql`).
* **Auditoría Integral:** Cada operación exitosa, rechazo por regla de negocio o proceso automático deja registro inmutable en `auditoria_logs`.

---

## 2. Distribución de Responsabilidades del Equipo (3 Integrantes)

La carga de trabajo se divide equilibrando los **3 módulos núcleo del negocio** y repartiendo equitativamente los **módulos transversales de plataforma, seguridad, alertas, reportes y auditoría**:

| Integrante | Módulo Núcleo Asignado | Módulos Transversales Asignados |
| :--- | :--- | :--- |
| **Ignacio** | **Catálogo (`catalog`):** Categorías, Productos (control de fraccionamiento e inmutabilidad de trazabilidad) y Lotes (`batches` — CRUD mínimo e ingreso). | • **Auditoría (`audit`):** `AuditInterceptor` transversal (registro de `EXITO` y `RECHAZADO`) y endpoints de consulta de bitácora. |
| **Kevin** | **Stock y FEFO (`inventory` & `batches`):** Sectores (Depósito + 7 sectores clínicos), consulta tridimensional de stock, cálculo de estados derivados (`NORMAL`, `BAJO`, `NEGATIVO`), umbrales mínimos y **Servicio Selector FEFO**. | • **Seguridad y Usuarios (`auth` & `users`):** Login JWT, hashing `Argon2id`, bloqueo por 5 intentos fallidos, cambio obligatorio de clave inicial, RBAC (`PermissionsGuard`) y alcance de sector (`SectorScopeGuard`). |
| **Rebeca** | **Motor de Movimientos (`movements`):** Motor transaccional ACID, bloqueo pesimista (`FOR UPDATE`), ejecución de los **8 tipos de movimiento** (incluyendo líneas pareadas y saldos negativos) e historial inmutable. | • **Alertas (`alerts`):** Evaluador síncrono (`STOCK_BAJO`, `STOCK_NEGATIVO`), ciclo de vida (`ACTIVA` $\rightarrow$ `RECONOCIDA` $\rightarrow$ `RESUELTA`) y *Cron Job* diario de vencimientos.<br>• **Reportes (`reports`):** Los 6 reportes operativos y exportación CSV/XLSX. • **Arquitectura Base y Persistencia:** Bootstrap de NestJS, Swagger, `PrismaService` (*Database-First*), serializador de `BigInt` y `PostgresExceptionFilter`.<br>|

---

## 3. Plan de Ejecución por Fases

### 3.1 Resumen de estado actual

* **Base de datos:** `farmacia_mvp.sql` desplegado en PostgreSQL local (`farmacia_db`) con seeds idempotentes (`sectores`, `tipos_movimiento`, `permisos`, `roles`, `rol_permisos`). Zona horaria institucional aplicada a nivel base de datos.
* **Prisma 8:** contrato en `src/prisma/contract.prisma` (inferido de la base real, 14 modelos), `contract.json`/`contract.d.ts` emitidos y versionables. Cliente lazy `db` en `src/prisma/db.ts` + `PrismaService`/`PrismaModule` global.
* **Documentación:** `specs/` y este plan sincronizados con el stack real (Prisma 8, NestJS 12, TS 6).
* **Código de negocio:** no hay módulos de dominio implementados (`auth`, `catalog`, `inventory`, `movements`, `alerts` ni `reports`). El código actual se limita al bootstrap de NestJS, la infraestructura transversal y guards reutilizables.
* **Infraestructura implementada:** `main.ts` configura prefijo `/api/v1`, `ValidationPipe`, Swagger en `/api/docs`, serialización de `BigInt`, shutdown hooks y `PostgresExceptionFilter`; `src/common` incluye decoradores, tipos de usuario, utilidades de fecha Argentina, el filtro PostgreSQL y los guards `JwtAuthGuard`, `PermissionsGuard` y `SectorScopeGuard` con pruebas unitarias. `@nestjs/config` valida `DATABASE_URL`, `PORT`, `NODE_ENV` y las variables opcionales de Observe.
* **Observabilidad:** `AppModule` integra `@nestjs/observe`; las credenciales se cargan desde `OBSERVE_APP_KEY` y `OBSERVE_APP_SECRET` y el módulo permanece sin telemetría hasta configurarlas.
* **Avance global estimado:** Fase 0 ~90% (T0.1–T0.4 y T0.6 completadas; T0.5 parcialmente implementada; falta la validación SQL T0.7). Fase 1 sin endpoints ni servicios de negocio; solo se adelantaron los guards transversales. Fases 2–4 sin iniciar.

### 3.2 Mapa de fases

| Fase | Contenido | Responsable principal |
| :--- | :--- | :--- |
| **F0** | Cimientos: BD + Prisma Database-First + infraestructura base |  Rebeca |
| **F1** | Seguridad RBAC + Catálogo + Stock/FEFO | Los 3 en paralelo (Kevin: auth/inventory/FEFO · Ignacio: catalog/batches/audit · Rebeca: contratos/soporte) |
| **F2** | Motor transaccional de los 8 movimientos | Rebeca (con soporte de Kevin e Ignacio) |
| **F3** | Alertas síncronas + Cron de vencimientos + 6 reportes | Rebeca (con consultas de Kevin y verificación de Ignacio) |
| **F4** | QA integral: suite SQL, concurrencia, RBAC y ciclo E2E | Los 3 |

### 3.3 Dependencias entre fases

```text
[F0: BD + Prisma 8 + Infraestructura base]
          │
          ├──► [F1: Auth/RBAC + Stock + Selector FEFO (Kevin)] ──┐
          ├──► [F1: Catálogo + Lotes + Auditoría (Ignacio)] ─────┼──► [F2: Motor Transaccional 8 Movimientos (Rebeca)]
          └──► [F1: Validaciones Decimal + Contratos (Rebeca)] ──┘              │
                                                                                    ▼
                                                                [F3: Alertas Síncronas/Cron + 6 Reportes (Rebeca)]
                                                                                    │
                                                                                    ▼
                                                                [F4: Pruebas E2E, Concurrencia y QA (Equipo)]
```

* **F1 se divide en 3 bloques paralelos** (uno por integrante); todos dependen solo de F0.
* **F2** necesita `FefoSelectorService` (Kevin), `LotesService.findOrCreateInTransaction` y auditoría de rechazos (Ignacio), y las utilidades decimales/contratos (Rebeca).
* **F3** depende del motor de movimientos (F2) para la evaluación síncrona de alertas dentro de la transacción.
* **F4** valida todo lo anterior; la suite SQL puede adelantarse en cualquier momento.

### 3.4 Flujo de trabajo por fase

1. **Ramas:** trabajar en una rama por fase/módulo (`feat/f0-infra`, `feat/f1-auth`, `feat/f2-movements`, etc.) creada desde `main`. *Convención a confirmar con el equipo (ver U-07).*
2. **Commits:** Conventional Commits con scope del módulo, por ejemplo `feat(movements): implementar motor transaccional de egresos`.
3. **Revisión:** cada fase se integra a `main` (o a una rama de integración `develop`) solo con aprobación de **otro integrante** distinto al autor.
4. **Sincronización de contrato:** cualquier cambio en `src/prisma/contract.prisma` exige correr `npm run contract:emit` y commitear `contract.json` + `contract.d.ts` en el mismo commit.
5. **Cambios de DDL:** todo cambio estructural se hace primero en `db/*.sql` versionado; nunca con comandos de migración de Prisma (ver principio 1.1).
6. **Cierre de fase:** no se pasa a la fase siguiente hasta cumplir el criterio de aceptación y las pruebas de la fase en verde (`npm run build`, `npm run lint`, `npm test`).

### 3.5 Registro de desbloqueos

Cada desbloqueo es una respuesta o decisión que falta. La columna **Depende de** de las tablas de tareas referencia estos IDs.

| ID | Qué falta | Con quién | Tareas que destraba |
| :--- | :--- | :--- | :--- |
| **U-01** | **Resuelto (2026-12-06):** zona horaria institucional aplicada con `ALTER DATABASE farmacia_db SET timezone TO 'America/Argentina/Buenos_Aires'` y persistida en `db/farmacia_mvp.sql`. | Rebeca | T0.3 |
| **U-02** | **Resuelto:** el archivo de pruebas SQL es `db/farmacia_mvp_tests_v2.sql` (los docs ya referencian el nombre correcto). | Equipo | T4.1 |
| **U-03** | **Resuelto:** los comandos Prisma 8 son `contract infer` / `contract emit` (los de Prisma 7 se rechazan con `CLI.V7_COMMAND`); docs actualizados. | Rebeca | T0.2 |
| **U-04** | **Resuelto:** `@prisma/client@7` desinstalado; el runtime es `@prisma/orm-postgres` únicamente. | Rebeca | — |
| **U-05** | **Pendiente:** estrategia de sesión JWT — la spec técnica menciona "expiración por inactividad (ej. 15m–30m con *sliding session* o *refresh token*)" sin decidir. Propongo provisorio: `access_token` JWT 30 min + refresh token con rotación. | Equipo | T1.1 |
| **U-06** | **Pendiente:** la estructura de directorios menciona exportación `CSV/XLSX/PDF` pero la spec §4.6 solo exige `csv\|xlsx`. Confirmar si PDF entra o se descarta. | Equipo | T3.4 |
| **U-07** | **Pendiente:** convención de ramas/PRs y revisor designado (el repo aún no tiene remoto definido). Propuesta en §3.4. | Equipo | Flujo de trabajo (no bloquea código) |
| **U-08** | **Resuelto (2026-12-07):** se decide mantener los `map:` con cuerpo SQL en checks e índices — el warning `PN_EXACT_NAME_BODY_COMPARISON` de `contract emit` se acepta y no se migran a `name:` (no se prevé uso de `db verify`/firmas de contrato). | Rebeca | Cierre formal de T0.2 |
| **U-09** | **Pendiente:** cada integrante debe tener Node.js `^22.18` o superior (requisito de `prisma@8`); verificar `node --version` en cada máquina. Verificado en esta máquina: `v22.18.0`. | Cada integrante | Todas las tareas |

### 3.6 Qué conviene cerrar primero

1. **U-09 (todos):** verificar Node `^22.18+` antes de seguir — es requisito del CLI de Prisma 8.
2. **T0.7 (Ignacio):** correr `db/farmacia_mvp_tests_v2.sql` cuanto antes — valida que el DDL desplegado realmente enforce las reglas antes de escribir código contra él. Es ahora el único bloqueo de Fase 0.
3. **T0.5 (Rebeca):** completar la cobertura e integración de la infraestructura transversal; T0.4 ya está cerrada.
4. **U-05 (equipo):** decidir la estrategia de sesión antes de implementar `POST /auth/login` (T1.1); mientras tanto se puede avanzar con el provisorio JWT + refresh. Los guards de T1.3 pueden reutilizarse una vez disponible el guard de autenticación real.
5. **T0.6 (Rebeca): ✅ Completada** — contratos compartidos en `src/common/contracts/` (`MovementContext`, `StockEvaluationEvent`, `PaginationQueryDto`/`PaginatedResponse`, `PrismaTransaction`); F1.6, F1.11 y F2.1 ya pueden avanzar.

---

## 4. Fase 0 — Cimientos, Base de Datos e Infraestructura Base

**Objetivo:** Dejar operativo el entorno PostgreSQL 16+ con todas sus reglas DDL/triggers validados y el esqueleto modular de NestJS conectado vía Prisma *Database-First*.

**Depende de:** U-09. **Criterio de aceptación:** Base de datos levantada, suite SQL de integridad aprobada y aplicación NestJS iniciando sin errores con Swagger accesible.

| ID | Tarea | Depende de | Estado | Provisorio posible |
| :--- | :--- | :--- | :--- | :--- |
| **T0.1** | Despliegue de `farmacia_mvp.sql` + datos semilla (`sectores`, `tipos_movimiento`, `permisos`, `roles`, `rol_permisos`) en PostgreSQL 16+. | — | **Completada** | — |
| **T0.2** | `npx prisma contract infer --output ./src/prisma/contract.prisma` + `npm run contract:emit`. | T0.1 | **Completada** | — |
| **T0.3** | Zona horaria institucional: `ALTER DATABASE farmacia_db SET timezone TO 'America/Argentina/Buenos_Aires'` persistida en `db/farmacia_mvp.sql`. | T0.1 | **Completada** | — |
| **T0.4** | Config global en `main.ts` (Rebeca): `ValidationPipe` estricto, serializador `BigInt -> string`, Swagger en `/api/docs` y `PostgresExceptionFilter` (mapeo PG `23505`/`23503`/`23514`/`23001` → HTTP `400`/`409`/`422`). | U-09 | **Completada** | — |
| **T0.5** | Estructura base `src/common` (decorators, guards, `utils/date-ar.util.ts`) + `@nestjs/config` con validación de env (Rebeca). | U-09 | **En progreso** | Ya existen decoradores, tipos de usuario, fecha Argentina, guards y validación de entorno; falta completar la cobertura funcional y la integración de los guards en los módulos de dominio |
| **T0.6** | Contratos compartidos entre módulos: `MovementContext`, `StockEvaluationEvent`, DTOs base de paginación (Rebeca). | U-09 | **Completada** | Implementados en `src/common/contracts/` (`prisma-transaction.ts`, `movement-context.ts`, `stock-evaluation-event.ts`, `pagination.dto.ts`, `index.ts`) |
| **T0.7** | Ejecutar y aprobar `db/farmacia_mvp_tests_v2.sql` contra la base desplegada (Ignacio). | T0.1 | **Pendiente** | — |

---

## 5. Fase 1 — Seguridad (RBAC), Catálogo Maestro y Gestión de Stock/FEFO

**Objetivo:** Autenticación segura en terminales compartidas, administración de maestros (productos, categorías, lotes, sectores) y consulta de existencias con algoritmo FEFO.

**Depende de:** F0. **Criterio de aceptación:** Usuarios autenticados según los 4 roles, gestión de productos/lotes respetando trazabilidad, consulta de stock tridimensional y previsualización FEFO sin errores.

| ID | Tarea | Depende de | Estado | Provisorio posible |
| :--- | :--- | :--- | :--- | :--- |
| **T1.1** | `POST /auth/login` (Kevin): `Argon2id`, `intentos_fallidos` con bloqueo 15 min al 5to intento, `ultimo_acceso`, emisión JWT e indicador `debe_cambiar_password`. | T0.4, T0.5, U-05, U-09 | **Pendiente** | JWT 30 min + refresh token con rotación |
| **T1.2** | `POST /auth/change-password` + guard que bloquea endpoints operativos mientras `debe_cambiar_password = TRUE` (Kevin). | T1.1, T0.5 | **Pendiente** | — |
| **T1.3** | Guards (Kevin): `JwtAuthGuard`, `PermissionsGuard` (contra `rol_permisos`) y `SectorScopeGuard` (Enfermería restringida a `sector_principal_id`). | T1.1, T0.5 | **En progreso** | Las tres clases y sus pruebas unitarias ya existen; falta integrar la autenticación JWT real y aplicar los guards en los endpoints de dominio |
| **T1.4** | CRUD `/usuarios` (`ADMIN_USUARIOS`) y `GET /sectores` (Kevin). | T1.3 | **Pendiente** | — |
| **T1.5** | `GET /stock` (Kevin): filtros producto/sector/lote y estado derivado `NEGATIVO`/`BAJO`/`NORMAL` según `stock_minimo_sector` o `stock_minimo_global`. | T1.3 | **Pendiente** | — |
| **T1.6** | `FefoSelectorService` + `POST /movimientos/preview-fefo` (Kevin): `FOR UPDATE`, orden `fecha_vencimiento ASC NULLS LAST, fecha_ingreso ASC`, exclusión de vencidos y partición automática de cantidades. | T0.5, T0.6 | **Pendiente** | — |
| **T1.7** | CRUD categorías y `/productos` — `GET` con búsqueda/autocompletado, `POST`, `PATCH` (Ignacio); manejo de `409` por `trg_productos_inmutabilidad_trazabilidad`. | T0.4, T1.3 | **Pendiente** | — |
| **T1.8** | `GET /lotes` con vigencia (`VIGENTE`/`PROXIMO_VENCER`/`VENCIDO`) y `POST /lotes` validando unicidad `(producto_id, numero_lote)` y coherencia lote/vencimiento (Ignacio). | T1.7 | **Pendiente** | — |
| **T1.9** | `AuditInterceptor` + `AuditService` + `GET /auditoria` (`VER_AUDITORIA`) (Ignacio): registro `EXITO`/`RECHAZADO`/`ERROR` con snapshots JSONB e IP. | T0.4, T1.3 | **Pendiente** | — |
| **T1.10** | Utilidades de validación aritmética con codec `pg/numeric` (fraccionamiento `cantidad % 1 == 0` si `admite_fraccion = FALSE`) (Rebeca). | U-09 | **Pendiente** | — |
| **T1.11** | Interfaz `AlertEvaluatorService` para evaluación síncrona dentro de la transacción de movimientos (Rebeca). | T0.6 | **Pendiente** | — |

---

## 6. Fase 2 — Motor Transaccional de Movimientos (Núcleo Crítico)

**Objetivo:** Ejecución atómica (ACID), concurrente e inmutable de los 8 tipos de movimiento de stock.

**Depende de:** F1. **Criterio de aceptación:** Los 8 tipos funcionan end-to-end bajo concurrencia, respetando `Stock anterior + (Signo × Cantidad) = Stock resultante`, FEFO e inmutabilidad estricta.

| ID | Tarea | Depende de | Estado | Provisorio posible |
| :--- | :--- | :--- | :--- | :--- |
| **T2.1** | `POST /api/v1/movimientos` (Rebeca): validación de cabecera (`motivo`, `sector_destino_id`, `movimiento_origen_id`) y permisos por tipo (`MOVER_STOCK`, `AJUSTAR_STOCK`, `REGULARIZAR`, `SOLICITAR_REPOSICION`). | T1.3, T1.10, T0.6 | **Pendiente** | — |
| **T2.2** | Integración FEFO en el motor (Rebeca + Kevin): invocar `FefoSelectorService` en `EGRESO`/`TRANSFERENCIA`/`REPOSICION` sin lote manual; validar vigencia del lote manual informado. | T1.6, T2.1 | **Pendiente** | — |
| **T2.3** | Implementación de los 8 tipos (Rebeca): `INGRESO`, `EGRESO`, `TRANSFERENCIA`, `REPOSICION`, `AJUSTE`, `DEVOLUCION`, `DESCARTE`, `REGULARIZACION` con líneas pareadas y reglas de la spec §4.4 / BR-012 a BR-019. | T2.1, T2.2, T1.8 | **Pendiente** | — |
| **T2.4** | Serialización y saldo negativo (Rebeca): `INSERT ... ON CONFLICT DO NOTHING` + `SELECT ... FOR UPDATE` en `stock`; si `cantidad_resultante < 0` exigir `PERMITIR_NEGATIVO` y setear `genero_stock_negativo = TRUE` antes del INSERT de cabecera. | T2.3, T1.10 | **Pendiente** | — |
| **T2.5** | Casos borde FEFO (Kevin + Rebeca): agotamiento parcial multi-lote en una línea y asignación del remanente negativo al lote vigente más reciente. | T1.6, T2.4 | **Pendiente** | — |
| **T2.6** | `LotesService.findOrCreateInTransaction(tx, ...)` (Ignacio): alta/reutilización de lote atómica para `INGRESO`. | T1.8, T2.1 | **Pendiente** | — |
| **T2.7** | Auditoría de rechazos transaccionales (Ignacio): eventos `RECHAZADO` en `auditoria_logs` fuera de la transacción revertida (stock insuficiente, lote vencido, falta de permiso). | T1.9, T2.1 | **Pendiente** | — |
| **T2.8** | Historial: `GET /movimientos` y `GET /movimientos/:id` con líneas y trazabilidad por lote (Rebeca). | T2.3 | **Pendiente** | — |

---

## 7. Fase 3 — Alertas Automáticas, Cron Jobs y Reportes Operativos

**Objetivo:** Alertas en tiempo real, tareas programadas de vencimiento y los 6 reportes institucionales con exportación.

**Depende de:** F2. **Criterio de aceptación:** Alertas disparadas/resueltas automática y manualmente, cron job con auditoría y los 6 reportes exportando datos precisos.

| ID | Tarea | Depende de | Estado | Provisorio posible |
| :--- | :--- | :--- | :--- | :--- |
| **T3.1** | Alertas síncronas (Rebeca): integrar `AlertEvaluatorService` en la transacción de movimientos — `STOCK_BAJO`/`STOCK_NEGATIVO` con `ON CONFLICT DO NOTHING` sobre `uq_alertas_abiertas` y resolución automática (`RESUELTA`, `usuario_resolucion_id = NULL`). | T1.11, T2.3 | **Pendiente** | — |
| **T3.2** | Gestión manual de alertas (Rebeca): `GET /alertas`, `PATCH /alertas/:id/reconocer`, `PATCH /alertas/:id/resolver` con campos de reconocimiento/resolución separados (BR-032). | T3.1 | **Pendiente** | — |
| **T3.3** | Cron diario de vencimientos (Rebeca): `@Cron('0 1 * * *')` en zona Argentina con `@nestjs/schedule` — `PROXIMO_VENCER`/`VENCIDO` sobre lotes con `stock > 0`, resolución de alertas de lotes agotados y auditoría con `usuario_id = NULL`. | T1.8, U-09 | **Pendiente** | — |
| **T3.4** | Módulo `reports` (Rebeca): los 6 endpoints `/api/v1/reportes/*` (stock consolidado/sector/lote, movimientos, consumos por sector y período, ingresos, vencimientos, saldos negativos) con `?format=csv\|xlsx`. | T2.8, U-06 | **Pendiente** | Solo `csv\|xlsx` según spec §4.6 (PDF descartado salvo confirmación) |
| **T3.5** | Consultas de soporte para reportes (Kevin): vistas/agregaciones SQL de stock por sector y umbrales mínimos. | T1.5 | **Pendiente** | — |
| **T3.6** | Verificación de auditoría de procesos automáticos (Ignacio): `usuario_id = NULL` en cron y acciones con claves compuestas en `auditoria_logs`. | T1.9, T3.3 | **Pendiente** | — |

---

## 8. Fase 4 — Pruebas Integrales (QA), Concurrencia y Hardening

**Objetivo:** Validar el cumplimiento de las reglas de negocio mediante pruebas unitarias, integración y estrés concurrente.

**Depende de:** F0–F3. **Criterio de aceptación:** suite SQL aprobada, concurrencia serializada correctamente, matriz RBAC verificada y ciclo operativo completo auditado.

| ID | Tarea | Depende de | Estado | Provisorio posible |
| :--- | :--- | :--- | :--- | :--- |
| **T4.1** | Ejecutar y validar `db/farmacia_mvp_tests_v2.sql` (Ignacio): inmutabilidad APPEND-ONLY, inmutabilidad de trazabilidad, FKs compuestas lote-producto. | T0.7, U-02 | **Pendiente** | — |
| **T4.2** | Prueba de concurrencia (Rebeca + Kevin): 10 peticiones simultáneas de `EGRESO` sobre mismo producto/lote verificando serialización `FOR UPDATE` sin lost updates ni negativos no autorizados. | T2.4, T2.5 | **Pendiente** | — |
| **T4.3** | Matriz RBAC + sector scope (Kevin): permisos por rol y aislamiento de Enfermería (`403 Forbidden` auditado como `RECHAZADO`). | T1.3, T1.4 | **Pendiente** | — |
| **T4.4** | Ciclo E2E completo (Rebeca): `INGRESO` → `REPOSICION` (FEFO multi-lote) → `EGRESO` (`STOCK_BAJO`/`STOCK_NEGATIVO`) → `REGULARIZACION` con cierre automático de alertas. | T3.1 | **Pendiente** | — |
| **T4.5** | Documentación y entrega (Todos): revisión OpenAPI/Swagger, colección Postman/Insomnia y checklist de cierre. | T3.4 | **Pendiente** | — |

---

## 9. Resumen de Dependencias Críticas entre Módulos

```text
[F0: BD + Prisma 8 + Infraestructura base (~90%; T0.5 en progreso, T0.7 pendiente)]
          │
          ├──► [F1: Auth/RBAC + Stock + Selector FEFO (Kevin)] ──┐
          ├──► [F1: Catálogo + Lotes + Auditoría (Ignacio)] ─────┼──► [F2: Motor Transaccional 8 Movimientos (Rebeca)]
          └──► [F1: Validaciones Decimal + Contratos (Rebeca)] ──┘              │
                                                                                    ▼
                                                                [F3: Alertas Síncronas/Cron + 6 Reportes (Rebeca)]
                                                                                    │
                                                                                    ▼
                                                                [F4: Pruebas E2E, Concurrencia y QA (Equipo)]
```

**Cuello de botella principal:** T0.7 (validación SQL); T0.6 (contratos compartidos) ya está cerrada en `src/common/contracts/` y T0.5 conserva trabajo pendiente de integración. T0.4 ya está cerrada, y los guards base de T1.3 están parcialmente implementados, pero dependen de la autenticación JWT y de los endpoints de dominio.
