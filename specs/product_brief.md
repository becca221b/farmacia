# Product Brief — Sistema de Gestión y Automatización de Farmacia Clínica (v2)

## 1. Resumen del producto

El proyecto consiste en desarrollar un sistema para digitalizar y centralizar la gestión de inventario de una farmacia clínica que abastece a los distintos servicios asistenciales de la institución.

El alcance del proyecto (cierre formal el **31/01**, esfuerzo estimado de **630 horas-persona**) se enfoca en el núcleo operativo de la farmacia: **productos, depósitos/sectores, stock, lotes, vencimientos, movimientos, alertas, reportes, usuarios y auditoría**.

Los circuitos administrativos de **Compras y Recepción (proveedores/facturas)** e **IOSCOR y Pacientes** quedaron excluidos del alcance contractual en la revisión vigente del Acta de Constitución y se documentan únicamente como referencia de evolución futura.

---

## 2. Problema

La gestión de medicamentos e insumos involucra un depósito central y múltiples servicios asistenciales con distintos lotes y fechas de vencimiento. Cuando la información se gestiona de forma manual o distribuida, aumenta el riesgo de:

- desconocer el stock real consolidado y por servicio;
- perder trazabilidad de los movimientos y consumos por sector;
- utilizar productos próximos a vencer sin priorización FEFO;
- registrar información de manera inconsistente (como fraccionamientos inválidos en insumos unitarios);
- realizar ajustes o regularizaciones sin suficiente trazabilidad;
- detectar faltantes o vencimientos demasiado tarde;
- dificultar la generación de reportes operativos y de consumo.

El sistema busca centralizar esta información y facilitar una gestión segura, trazable y eficiente.

---

## 3. Objetivo general

Disponer de un sistema que permita gestionar de forma centralizada el inventario de la farmacia clínica y sus sectores asistenciales, manteniendo la trazabilidad completa de productos, lotes, vencimientos, consumos y movimientos de stock.

---

## 4. Objetivos específicos

- Centralizar el catálogo de medicamentos e insumos (con control de fraccionamiento, lote y vencimiento).
- Conocer el stock por producto, sector/depósito y lote.
- Registrar los 8 tipos de movimientos de inventario de forma transaccional e inmutable.
- Mantener la trazabilidad de las operaciones y consumos por servicio clínico.
- Gestionar lotes y fechas de vencimiento (admitiendo insumos con lote pero sin fecha de caducidad).
- Aplicar el criterio FEFO para priorizar productos próximos a vencer.
- Generar y gestionar alertas automáticas de stock bajo, stock negativo y próximos vencimientos.
- Facilitar consultas y reportes (incluyendo reporte de consumos por sector y período).
- Controlar el acceso mediante los 4 roles institucionales, seguridad de sesiones y permisos RBAC.
- Mantener una bitácora inmutable de auditoría (incluyendo acciones del sistema y rechazos).

---

## 5. Usuarios y Roles Operativos

El sistema contempla **4 perfiles** con responsabilidades y permisos diferenciados:

### 5.1 Administrador
Responsable técnico y de seguridad del sistema. Se encarga de la creación y gestión de cuentas de usuario, la asignación de roles y permisos, la configuración de parámetros generales y la supervisión de la auditoría del sistema.

### 5.2 Responsable de Farmacia
Responsable máximo de la gestión farmacéutica. Supervisa el stock general de toda la institución, gestiona las compras/ingresos al depósito central, administra la distribución de insumos hacia los sectores, realiza ajustes y regularizaciones de inventario y consulta reportes y auditoría operativa.

### 5.3 Personal de Farmacia
Operador del área de farmacia encargado de registrar ingresos y egresos de mercadería, gestionar lotes y vencimientos, y atender las solicitudes de reposición emitidas por los distintos sectores clínicos.

### 5.4 Enfermería de cada Sector
Personal asistencial asignado a un sector clínico específico (`sector_principal_id`). Registra los consumos (egresos) de medicamentos e insumos de su propio sector y emite solicitudes de reposición hacia la farmacia.

---

## 6. Sectores y Depósitos

El sistema opera sobre el **Depósito Central de Farmacia** y los **7 sectores clínicos asistenciales** de la institución:

- **Farmacia Central** (`DEPOSITO` — almacenamiento centralizado)
- **Quirófano** (`SECTOR_CLINICO`)
- **Sala Gral 2do piso** (`SECTOR_CLINICO`)
- **Sala Gral 3er piso** (`SECTOR_CLINICO`)
- **UCO** — Unidad Coronaria (`SECTOR_CLINICO`)
- **UTI** — Unidad de Terapia Intensiva (`SECTOR_CLINICO`)
- **Hemodinamia** (`SECTOR_CLINICO`)
- **RMN** — Resonancia Magnética Nuclear (`SECTOR_CLINICO`)

La estructura es paramétrica y permite dar de alta o inactivar sectores en el futuro sin perder el historial de movimientos.

---

## 7. Módulos del Sistema

### 7.1 Gestión de productos
Administra el catálogo centralizado de medicamentos e insumos:
- Alta, modificación, consulta, búsqueda y autocompletado por código o nombre.
- Clasificación por categorías farmacológicas/funcionales.
- Control de fraccionamiento (`admite_fraccion`), exigencia de lote (`requiere_lote`) y vencimiento (`requiere_vencimiento`), con bloqueo de modificación de trazabilidad si el producto ya posee historial.
- Gestión de productos activos/inactivos.

### 7.2 Gestión de depósitos y stock
Permite conocer las existencias tridimensionales (Producto + Sector + Lote):
- Consulta de stock global, por sector y por lote.
- Cálculo automático de estado derivado (`NORMAL`, `BAJO`, `NEGATIVO`) según umbrales globales o específicos por sector.
- Soporte controlado de stock negativo sujeto a permisos y posterior regularización.

### 7.3 Movimientos de stock
Registra de forma atómica (ACID) e inmutable las 8 operaciones de inventario:
- **Ingreso** (`+1`)
- **Egreso / Consumo** (`-1`)
- **Transferencia** (`0` — movimiento general entre áreas)
- **Reposición** (`0` — abastecimiento desde Farmacia Central hacia un sector clínico)
- **Ajuste** (`0` — corrección por conteo físico)
- **Devolución** (`+1` — reingreso de medicación no utilizada desde un sector clínico hacia farmacia)
- **Descarte** (`-1` — baja por vencimiento o deterioro)
- **Regularización** (`0` — enmienda administrativa vinculada a un movimiento previo)

### 7.4 Gestión de lotes y vencimientos
Controla la trazabilidad por partida de fabricación:
- Registro de número de lote, fecha de ingreso y fecha de vencimiento (opcional si el insumo no caduca).
- Clasificación automática de vigencia (`VIGENTE`, `PROXIMO_VENCER`, `VENCIDO`).
- Motor de selección FEFO (*First Expired, First Out*) que prioriza vencimientos más próximos y ubica los lotes sin vencimiento al final.

### 7.5 Alertas y notificaciones
Informa situaciones operativas críticas en el tablero principal:
- Alertas de `STOCK_BAJO` y `STOCK_NEGATIVO` evaluadas en tiempo real dentro de la transacción de cada movimiento, con cierre automático al normalizarse el saldo.
- Alertas de `PROXIMO_VENCER` y `VENCIDO` generadas mediante un proceso automático diario (*cron job*).
- Ciclo de vida con trazabilidad independiente entre el reconocimiento por un operador (`RECONOCIDA`) y su cierre manual o automático (`RESUELTA`).

### 7.6 Reportes y tablero
Provee información consolidada y tableros operativos:
- Stock actual consolidado, por sector y por lote.
- Historial de movimientos y trazabilidad por lote.
- **Reporte de consumos** agrupado por sector clínico, producto y período.
- Reporte de ingresos y pendientes de regularización (saldos negativos).
- Productos próximos a vencer y productos vencidos.

### 7.7 Usuarios, autenticación y permisos
Controla el acceso y la seguridad operativa en terminales compartidas:
- Autenticación segura con contraseñas hasheadas (`Argon2id` / `bcrypt`).
- Cierre de sesión por inactividad, bloqueo temporal tras intentos fallidos repetidos y cambio obligatorio de contraseña en el primer acceso.
- Control de acceso basado en los 4 perfiles institucionales (*Administrador*, *Responsable de Farmacia*, *Personal de Farmacia* y *Enfermería de Sector*).

### 7.8 Auditoría
Bitácora inmutable de acciones relevantes:
- Registra usuario (o proceso automático del sistema), fecha/hora con zona horaria, acción, entidad afectada, identificador (simple o compuesto), desenlace (`EXITO`, `RECHAZADO`, `ERROR`), estado anterior/posterior (`JSONB`) e IP de origen.

---

## 8. Alcance y Ciclo Operativo

```text
Producto (con reglas de fraccionamiento, lote y vencimiento)
   ↓
Lote + Vencimiento (opcional según producto)
   ↓
Stock por Sector (Farmacia Central + 7 Sectores Clínicos)
   ↓
Movimiento Transaccional Inmutable (8 tipos)
   ↓
Nuevo Stock + Alertas Síncronas
   ↓
Tablero / Reportes de Consumo e Inventario
```

---

## 9. Evolución Futura (Fuera del Alcance del Proyecto)

De acuerdo con la versión vigente del Acta de Constitución (cierre 31/01), los siguientes módulos quedan fuera del alcance del proyecto y podrán abordarse como evolución posterior:
- **Compras y recepción administrativa:** gestión de proveedores, órdenes de compra, recepción parcial y facturas.
- **IOSCOR y pacientes:** padrón de pacientes, recetas, autorizaciones, entregas y seguimiento de trámites con obra social.

---

## 10. Criterios de éxito

El sistema se considerará validado cuando permita:
- gestionar productos, lotes y vencimientos respetando las reglas de fraccionamiento y trazabilidad;
- consultar stock actualizado en Farmacia Central y en los 7 sectores clínicos;
- ejecutar los 8 tipos de movimiento con integridad ACID, inmutabilidad y aplicación de FEFO;
- gestionar el ciclo completo de alertas automáticas y reportes (incluyendo consumos por sector);
- garantizar el control de acceso según los 4 roles definidos y auditar tanto operaciones exitosas como rechazos.