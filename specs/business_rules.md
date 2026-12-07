# Business Rules — Sistema de Gestión y Automatización de Farmacia Clínica (v2)

## 1. Propósito

Este documento define las reglas de negocio que gobiernan el comportamiento del sistema, garantizando:

* consistencia transaccional del stock;
* trazabilidad completa por producto, sector y lote;
* control de fraccionamiento por unidad de medida;
* control de vencimientos y correcta aplicación de FEFO;
* segregación de funciones según los 4 roles institucionales;
* inmutabilidad del historial y auditoría integral.

---

## 2. Conceptos principales

* **Producto:** Medicamento o insumo administrado por la farmacia. Define si admite fraccionamiento, si requiere lote y si requiere fecha de vencimiento.
* **Lote:** Partida específica de fabricación de un producto. Puede tener fecha de vencimiento o carecer de ella cuando el producto no caduca.
* **Sector / Depósito:** Espacio físico donde se almacena o consume stock. Comprende el **Depósito Central de Farmacia** y los **7 sectores clínicos**: *Quirófano*, *Sala Gral 2do piso*, *Sala Gral 3er piso*, *UCO*, *UTI*, *Hemodinamia* y *RMN*.
* **Stock:** Existencia disponible de un producto en un sector determinado y, cuando corresponda, en un lote específico.
* **Movimiento:** Operación transaccional e inmutable que modifica el stock.

---

## 3. Reglas de stock

#### BR-001 — Modificación de stock solo mediante movimiento transaccional

- **Categoría:** Stock
- **Prioridad:** Crítica
- **Descripción:** El stock no debe modificarse arbitrariamente. Toda modificación de existencias debe ejecutarse mediante un **movimiento de stock** dentro de una transacción atómica (ACID).
- **Condiciones:** Toda operación que altere existencias genera un registro en `movimientos` + `movimiento_detalles`.
- **Resultado:** `Stock anterior + (Signo × Cantidad) = Stock resultante`

```text
Stock anterior  +  (Signo × Cantidad)  =  Stock resultante
```

#### BR-002 — Identificación única del stock por terna

- **Categoría:** Stock
- **Prioridad:** Crítica
- **Descripción:** El stock se determina por la terna `Producto + Sector/Depósito + Lote (opcional si el producto no usa lote)`.
- **Condiciones:** Incluso cuando un producto no requiere lote (`lote_id IS NULL`), debe existir a lo sumo un registro de stock por combinación `(producto_id, sector_id)` (`UNIQUE NULLS NOT DISTINCT`).
- **Resultado:** Una única fila de stock por combinación válida de la terna.

---

## 4. Reglas de trazabilidad (lotes)

#### BR-003 — Un lote pertenece a un único producto

- **Categoría:** Trazabilidad
- **Prioridad:** Alta
- **Descripción:** Un lote pertenece a un único producto; no puede compartirse entre productos distintos.
- **Condiciones:** Al registrar un lote, `producto_id` es inmutable y exclusivo.
- **Excepciones:** Ninguna.

#### BR-004 — Dependencia entre lote y vencimiento

- **Categoría:** Trazabilidad
- **Prioridad:** Alta
- **Descripción:** Solo un producto con `requiere_lote = TRUE` puede exigir `requiere_vencimiento = TRUE`.
- **Condiciones:** La configuración de trazabilidad del producto debe ser coherente al momento del alta y en cualquier cambio permitido.
- **Resultado:** Un producto sin exigencia de lote no puede requerir vencimiento.

#### BR-005 — Inmutabilidad de reglas de trazabilidad del producto

- **Categoría:** Trazabilidad
- **Prioridad:** Alta
- **Descripción:** Una vez que un producto posee registros en `stock` o en `movimiento_detalles`, queda prohibido modificar `requiere_lote` o `requiere_vencimiento`.
- **Condiciones:** El producto ya tiene historial transaccional (stock o detalles de movimiento).
- **Acción requerida:** Ante un cambio operativo, debe inactivarse el producto y crearse uno nuevo.

---

## 5. Reglas de fraccionamiento

#### BR-006 — Unidad de medida y fraccionamiento

- **Categoría:** Fraccionamiento
- **Prioridad:** Alta
- **Descripción:** Cada producto define su `unidad_medida` mínima y el indicador `admite_fraccion`.
- **Condiciones:** La `unidad_medida` es la unidad mínima operable del producto.
- **Resultado:** Las cantidades en movimientos se expresan en la unidad mínima del producto.

#### BR-007 — Cantidades enteras en productos no fraccionables

- **Categoría:** Fraccionamiento
- **Prioridad:** Alta
- **Descripción:** Si `admite_fraccion = FALSE` (ej. ampollas, comprimidos, jeringas), toda cantidad operada en movimientos debe ser un número entero (`cantidad % 1 = 0`).
- **Condiciones:** `producto.admite_fraccion = FALSE`.
- **Resultado:** Se rechaza cualquier movimiento cuya cantidad no sea entera.

---

## 6. Reglas de vencimiento

#### BR-008 — Clasificación de vigencia de lotes

- **Categoría:** Vencimientos
- **Prioridad:** Alta
- **Descripción:** El sistema clasifica los lotes activos según la fecha actual (`CURRENT_DATE`, zona horaria `America/Argentina/Buenos_Aires`) y el umbral `dias_alerta_vencimiento` del producto.
- **Condiciones:** Se evalúa la `fecha_vencimiento` del lote contra `CURRENT_DATE` y el umbral configurado.
- **Resultado:**

| Estado | Condición |
|---|---|
| **Vigente** | `fecha_vencimiento IS NULL` o `fecha_vencimiento > CURRENT_DATE + dias_alerta_vencimiento` |
| **Próximo a vencer** | `CURRENT_DATE <= fecha_vencimiento <= CURRENT_DATE + dias_alerta_vencimiento` |
| **Vencido** | `fecha_vencimiento < CURRENT_DATE` |

---

## 7. Reglas FEFO

#### BR-009 — Prioridad FEFO en operaciones de salida

- **Categoría:** Vencimientos / Movimientos
- **Prioridad:** Crítica
- **Descripción:** En operaciones que aplican FEFO (`EGRESO`, `TRANSFERENCIA`, `REPOSICION`), el sistema debe priorizar los lotes activos con saldo positivo.
- **Condiciones:** La operación es `EGRESO`, `TRANSFERENCIA` o `REPOSICION` y existen múltiples lotes con saldo.
- **Orden de prioridad:**
  1. `fecha_vencimiento ASC NULLS LAST` (primero los de vencimiento más próximo; los lotes sin fecha de caducidad quedan al final).
  2. `fecha_ingreso ASC` (criterio de desempate FIFO).
- **Resultado:** Se consumen primero los lotes más próximos a vencer.

---

## 8. Reglas de productos vencidos

#### BR-010 — Prohibición de uso de lotes vencidos

- **Categoría:** Vencimientos / Movimientos
- **Prioridad:** Crítica
- **Descripción:** Los lotes cuya `fecha_vencimiento < CURRENT_DATE` se consideran vencidos y **no pueden utilizarse** en operaciones de `EGRESO`, `TRANSFERENCIA` o `REPOSICION`.
- **Condiciones:** El lote tiene `fecha_vencimiento < CURRENT_DATE` y se intenta una operación de salida.
- **Resultado:** La operación es rechazada.

#### BR-011 — Única vía para lotes vencidos: descarte o ajuste

- **Categoría:** Vencimientos / Movimientos
- **Prioridad:** Alta
- **Descripción:** Los lotes vencidos solo pueden ser dados de baja mediante `DESCARTE` o corregidos mediante `AJUSTE` con motivo obligatorio.
- **Condiciones:** Baja de un lote vencido.
- **Resultado:** Se admite `DESCARTE` o `AJUSTE` con `motivo` obligatorio; no se admite `EGRESO`, `TRANSFERENCIA` ni `REPOSICION`.

---

## 9. Reglas de los 8 tipos de movimiento

#### BR-012 — Ingreso (`INGRESO`)

- **Categoría:** Movimientos
- **Prioridad:** Alta
- **Tipo:** `INGRESO` — efecto `+1`
- **Descripción:** Entrada de mercadería al depósito central. Si el lote es nuevo, registra su trazabilidad.
- **Condiciones:** El destino es el depósito central de farmacia.
- **Resultado:** Incrementa el stock del producto/lote en el depósito; crea el registro de lote si no existía.

#### BR-013 — Egreso / Consumo (`EGRESO`)

- **Categoría:** Movimientos
- **Prioridad:** Alta
- **Tipo:** `EGRESO` — efecto `-1`, aplica FEFO
- **Descripción:** Salida por consumo clínico en un sector o dispensa.
- **Condiciones:** Aplica la regla FEFO (BR-009) y la prohibición de vencidos (BR-010).
- **Resultado:** Decrementa el stock del producto/lote en el sector.

#### BR-014 — Transferencia (`TRANSFERENCIA`)

- **Categoría:** Movimientos
- **Prioridad:** Alta
- **Tipo:** `TRANSFERENCIA` — efecto `0`, aplica FEFO
- **Descripción:** Movimiento general entre dos sectores distintos.
- **Condiciones:** `sector_destino_id <> sector_origen_id`; aplica FEFO (BR-009) y prohibición de vencidos (BR-010).
- **Resultado:** Genera líneas pareadas (`-1` en origen y `+1` en destino) conservando el lote.

#### BR-015 — Reposición (`REPOSICION`)

- **Categoría:** Movimientos
- **Prioridad:** Alta
- **Tipo:** `REPOSICION` — efecto `0`, aplica FEFO
- **Descripción:** Abastecimiento solicitado por Enfermería de un sector y atendido por Personal/Responsable de Farmacia desde Farmacia Central (`DEPOSITO`) hacia uno de los 7 sectores clínicos (`SECTOR_CLINICO`).
- **Condiciones:** Origen `DEPOSITO`, destino `SECTOR_CLINICO`; aplica FEFO (BR-009) y prohibición de vencidos (BR-010).
- **Resultado:** Genera líneas pareadas (`-1` origen, `+1` destino) por lote.

#### BR-016 — Ajuste (`AJUSTE`)

- **Categoría:** Movimientos
- **Prioridad:** Alta
- **Tipo:** `AJUSTE` — efecto `0`, `motivo` obligatorio
- **Descripción:** Corrección tras conteo físico de inventario.
- **Condiciones:** `motivo` obligatorio; admite líneas con signo `+1` (sobrante) o `-1` (faltante).
- **Resultado:** Corrige el stock según el conteo físico sin alterar el historial.

#### BR-017 — Devolución (`DEVOLUCION`)

- **Categoría:** Movimientos
- **Prioridad:** Alta
- **Tipo:** `DEVOLUCION` — efecto `+1`, `motivo` obligatorio
- **Descripción:** Reingreso al depósito de farmacia de insumos o medicación no utilizada devuelta desde cualquiera de los 7 sectores clínicos.
- **Condiciones:** `motivo` obligatorio; origen es un `SECTOR_CLINICO`, destino es el depósito de farmacia.
- **Resultado:** Incrementa el stock en el depósito de farmacia.

#### BR-018 — Descarte (`DESCARTE`)

- **Categoría:** Movimientos
- **Prioridad:** Alta
- **Tipo:** `DESCARTE` — efecto `-1`, `motivo` obligatorio
- **Descripción:** Salida de stock por vencimiento, rotura o deterioro.
- **Condiciones:** `motivo` obligatorio.
- **Resultado:** Decrementa el stock en el sector de origen; es la vía válida para dar de baja lotes vencidos (BR-011).

#### BR-019 — Regularización (`REGULARIZACION`)

- **Categoría:** Movimientos
- **Prioridad:** Alta
- **Tipo:** `REGULARIZACION` — efecto `0`, `motivo` y `movimiento_origen_id` obligatorios
- **Descripción:** Enmienda administrativa de un movimiento erróneo previo o regularización de saldos negativos, preservando intacto el registro original.
- **Condiciones:** `motivo` y `movimiento_origen_id` obligatorios; requiere permiso `REGULARIZAR` (ver BR-023).
- **Resultado:** Genera un movimiento compensatorio vinculado al original, que permanece inalterado.

---

## 10. Reglas de stock negativo

#### BR-020 — Permiso controlado de stock negativo

- **Categoría:** Stock
- **Prioridad:** Alta
- **Descripción:** El sistema contempla saldos negativos (`cantidad < 0`) para no interrumpir urgencias clínicas, marcando el movimiento con `genero_stock_negativo = TRUE` y disparando una alerta `STOCK_NEGATIVO`.
- **Condiciones:** Solo los roles con permiso explícito (`PERMITIR_NEGATIVO`) pueden generar un saldo bajo cero.
- **Resultado:** El movimiento se registra con `genero_stock_negativo = TRUE` y se genera/actualiza la alerta `STOCK_NEGATIVO`.

#### BR-021 — Obligación de regularizar saldos negativos

- **Categoría:** Stock
- **Prioridad:** Alta
- **Descripción:** Todo saldo negativo debe regularizarse posteriormente mediante `INGRESO`, `AJUSTE` o `REGULARIZACION` con permiso `REGULARIZAR`.
- **Condiciones:** Existe un stock con `cantidad < 0`.
- **Resultado:** El saldo negativo no puede permanecer indefinidamente; debe compensarse con una de las operaciones permitidas.

---

## 11. Reglas de inmutabilidad del historial

#### BR-022 — Historial append-only

- **Categoría:** Auditoría / Inmutabilidad
- **Prioridad:** Crítica
- **Descripción:** Las tablas `movimientos`, `movimiento_detalles` y `auditoria_logs` son estrictamente inmutables (`APPEND-ONLY`).
- **Condiciones:** Cualquier intento de `UPDATE`, `DELETE` o `TRUNCATE` sobre estas tablas.
- **Resultado:** El motor de base de datos bloquea la operación mediante triggers; toda corrección se realiza mediante un nuevo movimiento compensatorio.

---

## 12. Reglas de acceso (RBAC)

#### BR-023 — Autorización por rol y permiso

- **Categoría:** Seguridad / RBAC
- **Prioridad:** Crítica
- **Descripción:** Un usuario solo puede ejecutar una acción si posee el permiso asignado a su rol institucional.
- **Condiciones:** Toda operación sujeta a control de acceso.
- **Resultado:** Acciones sin permiso asignado son rechazadas y auditadas como `RECHAZADO`.

#### BR-024 — Rol Administrador

- **Categoría:** Seguridad / RBAC
- **Prioridad:** Alta
- **Descripción:** Perfil encargado de la administración de seguridad y configuración del sistema.
- **Permisos/funciones:** Crea y gestiona cuentas de usuario, asigna roles y permisos (`ADMIN_USUARIOS`), configura parámetros y consulta la bitácora de auditoría (`VER_AUDITORIA`).

#### BR-025 — Rol Responsable de Farmacia

- **Categoría:** Seguridad / RBAC
- **Prioridad:** Alta
- **Descripción:** Supervisión integral de la farmacia clínica.
- **Permisos/funciones:** Supervisa el stock general de toda la institución, registra compras/ingresos, gestiona la distribución e inventario, ejecuta ajustes (`AJUSTAR_STOCK`) y regularizaciones (`REGULARIZAR`), y consulta reportes y auditoría operativa.

#### BR-026 — Rol Personal de Farmacia

- **Categoría:** Seguridad / RBAC
- **Prioridad:** Alta
- **Descripción:** Operación diaria de farmacia.
- **Permisos/funciones:** Registra ingresos, egresos y atiende las solicitudes de reposición hacia los sectores clínicos (`CONSULTAR`, `CREAR_EDITAR`, `MOVER_STOCK`).

#### BR-027 — Rol Enfermería de Sector

- **Categoría:** Seguridad / RBAC
- **Prioridad:** Alta
- **Descripción:** Operación acotada a su servicio clínico asignado (`sector_principal_id` dentro de los 7 sectores: *Quirófano*, *Sala Gral 2do piso*, *Sala Gral 3er piso*, *UCO*, *UTI*, *Hemodinamia* o *RMN*).
- **Permisos/funciones:** Registra consumos (egresos) de su sector y emite solicitudes de reposición de insumos hacia farmacia (`CONSULTAR`, `MOVER_STOCK` en su sector y `SOLICITAR_REPOSICION`).

#### BR-028 — Seguridad de cuentas en terminales compartidas

- **Categoría:** Seguridad
- **Prioridad:** Alta
- **Descripción:** Reglas de protección de credenciales y sesiones.
- **Condiciones y resultados:**
  - Las contraseñas se almacenan hasheadas (`Argon2id` / `bcrypt`) y requieren cambio obligatorio en el primer inicio de sesión (`debe_cambiar_password = TRUE`).
  - Tras 5 intentos fallidos consecutivos, la cuenta se bloquea temporalmente (`bloqueado_hasta`).
  - Las sesiones expiran automáticamente tras un período de inactividad.

---

## 13. Reglas de alertas operativas

#### BR-029 — Alertas de stock evaluadas en la transacción del movimiento

- **Categoría:** Alertas
- **Prioridad:** Alta
- **Descripción:** Las alertas de stock (`STOCK_BAJO`, `STOCK_NEGATIVO`) se evalúan dentro de la misma transacción del movimiento.
- **Condiciones:** Se ejecuta un movimiento que afecta el stock de un producto/lote/sector.
- **Resultado:** Si un ingreso o ajuste restablece el nivel mínimo, la alerta abierta se resuelve automáticamente (`estado = 'RESUELTA'`, `usuario_resolucion_id = NULL`).

#### BR-030 — Alertas de vencimiento por proceso diario

- **Categoría:** Alertas
- **Prioridad:** Media
- **Descripción:** Las alertas de vencimiento (`PROXIMO_VENCER`, `VENCIDO`) se evalúan diariamente mediante un proceso automático programado.
- **Condiciones:** Ejecución del proceso programado diario.
- **Resultado:** Se generan las alertas correspondientes según la clasificación de vigencia (BR-008).

#### BR-031 — Unicidad de alertas abiertas

- **Categoría:** Alertas
- **Prioridad:** Alta
- **Descripción:** No puede existir más de una alerta abierta (`estado <> 'RESUELTA'`) para la misma combinación `(tipo_alerta, producto_id, sector_id, lote_id)` usando `NULLS NOT DISTINCT`.
- **Condiciones:** Se intenta crear o actualizar una alerta.
- **Resultado:** Se reutiliza/actualiza la alerta abierta existente en lugar de duplicarla.

#### BR-032 — Trazabilidad independiente de reconocimiento y resolución

- **Categoría:** Alertas
- **Prioridad:** Media
- **Descripción:** El reconocimiento manual de una alerta (`usuario_reconocimiento_id`, `fecha_reconocimiento`) se conserva separado de su resolución posterior (`usuario_resolucion_id`, `fecha_resolucion`).
- **Condiciones:** Un operador reconoce una alerta; luego la alerta se resuelve (manualmente o automáticamente).
- **Resultado:** Ambos eventos quedan registrados de forma independiente en la alerta.

---

## 14. Reglas de auditoría

#### BR-033 — Registro integral de operaciones relevantes

- **Categoría:** Auditoría
- **Prioridad:** Crítica
- **Descripción:** Toda operación relevante (altas, ediciones, movimientos, cambios de permisos, inicios de sesión exitosos o fallidos y procesos automáticos del sistema) se registra en `auditoria_logs`.
- **Datos registrados:**
  - quién la ejecutó (`usuario_id`, o `NULL` + `username_intentado` en acciones de sistema/login fallido);
  - cuándo ocurrió (`TIMESTAMPTZ` en zona `America/Argentina/Buenos_Aires`);
  - qué acción y sobre qué entidad/identificador actuó (incluyendo claves compuestas);
  - desenlace (`EXITO`, `RECHAZADO` o `ERROR`) y estado anterior/posterior (`JSONB`).
- **Inmutabilidad:** Se rige por BR-022 (append-only).

---

## 15. Reglas de reportes operativos

#### BR-034 — Disponibilidad de consultas y exportación operativa

- **Categoría:** Reportes
- **Prioridad:** Media
- **Descripción:** El sistema debe proveer consultas y exportación de:
  - stock actual consolidado, por sector y por lote;
  - historial completo de movimientos y trazabilidad por lote;
  - **consumos por sector clínico, producto y período**;
  - ingresos de mercadería;
  - lotes próximos a vencer y productos vencidos;
  - saldos negativos pendientes de regularización.

---

## 16. Principio rector

> **BR-000 — Regla de oro:**
> **El stock actual debe ser siempre el resultado exacto e inmutable de las operaciones transaccionales registradas, y toda operación debe poder ser explicada, auditada y trazada hasta su origen.**
