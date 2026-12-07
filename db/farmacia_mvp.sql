-- ============================================================================
-- SISTEMA DE GESTIÓN Y AUTOMATIZACIÓN DE FARMACIA CLÍNICA - MVP
-- Motor: PostgreSQL 16+
-- Archivo: farmacia_mvp.sql
-- Descripción: Esquema relacional completo (14 tablas), restricciones CHECK,
--              claves compuestas, índices (incluyendo NULLS NOT DISTINCT y FEFO),
--              triggers de auditoría/inmutabilidad.
-- ============================================================================

-- Configuración recomendada de zona horaria de sesión
SET TIME ZONE 'America/Argentina/Buenos_Aires';

-- Zona horaria institucional persistente para TODAS las conexiones futuras
-- a esta base de datos (debe ejecutarse fuera de transacción; ajustar el
-- nombre de la base si difiere del entorno de despliegue).
ALTER DATABASE farmacia_db SET timezone TO 'America/Argentina/Buenos_Aires';

BEGIN;

-- ============================================================================
-- 1. FUNCIONES DE TRIGGER TRANSVERSALES
-- ============================================================================

-- 1.1 Actualización automática de columna updated_at
CREATE OR REPLACE FUNCTION fn_actualizar_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at := CLOCK_TIMESTAMP();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 1.2 Inmutabilidad absoluta (rechaza UPDATE, DELETE y TRUNCATE)
CREATE OR REPLACE FUNCTION fn_bloquear_modificacion()
RETURNS TRIGGER AS $$
BEGIN
    RAISE EXCEPTION 'Operación % no permitida sobre la tabla %. Los registros históricos son inmutables.',
        TG_OP, TG_TABLE_NAME
        USING ERRCODE = 'restrict_violation';
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- 2. CATÁLOGOS E INVENTARIO (5 TABLAS)
-- ============================================================================

-- 2.1 Categorías de producto
CREATE TABLE IF NOT EXISTS categorias_producto (
    id          SERIAL PRIMARY KEY,
    nombre      VARCHAR(100) NOT NULL,
    descripcion VARCHAR(255) NULL,
    activo      BOOLEAN      NOT NULL DEFAULT TRUE,
    CONSTRAINT uq_categorias_producto_nombre UNIQUE (nombre)
);

-- 2.2 Productos (medicamentos e insumos)
CREATE TABLE IF NOT EXISTS productos (
    id                      SERIAL PRIMARY KEY,
    categoria_id            INT           NOT NULL,
    codigo                  VARCHAR(50)   NOT NULL,
    nombre                  VARCHAR(150)  NOT NULL,
    principio_activo        VARCHAR(150)  NULL,
    presentacion            VARCHAR(100)  NULL,
    unidad_medida           VARCHAR(30)   NOT NULL,
    admite_fraccion         BOOLEAN       NOT NULL DEFAULT FALSE,
    requiere_lote           BOOLEAN       NOT NULL DEFAULT TRUE,
    requiere_vencimiento    BOOLEAN       NOT NULL DEFAULT TRUE,
    stock_minimo_global     NUMERIC(12,2) NOT NULL DEFAULT 0,
    dias_alerta_vencimiento INT           NOT NULL DEFAULT 30,
    activo                  BOOLEAN       NOT NULL DEFAULT TRUE,
    created_at              TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

    CONSTRAINT fk_productos_categoria
        FOREIGN KEY (categoria_id) REFERENCES categorias_producto (id) ON DELETE RESTRICT,
    CONSTRAINT uq_productos_codigo UNIQUE (codigo),
    CONSTRAINT chk_productos_stock_minimo CHECK (stock_minimo_global >= 0),
    CONSTRAINT chk_productos_dias_alerta CHECK (dias_alerta_vencimiento > 0),
    CONSTRAINT chk_productos_vencimiento_con_lote
        CHECK (NOT requiere_vencimiento OR requiere_lote)
);

DROP TRIGGER IF EXISTS trg_productos_updated_at ON productos;
CREATE TRIGGER trg_productos_updated_at
    BEFORE UPDATE ON productos
    FOR EACH ROW
    EXECUTE FUNCTION fn_actualizar_updated_at();

-- 2.3 Sectores y depósitos físicos
CREATE TABLE IF NOT EXISTS sectores (
    id          SERIAL PRIMARY KEY,
    codigo      VARCHAR(30)  NOT NULL,
    nombre      VARCHAR(100) NOT NULL,
    tipo        VARCHAR(30)  NOT NULL,
    descripcion VARCHAR(255) NULL,
    activo      BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),

    CONSTRAINT uq_sectores_codigo UNIQUE (codigo),
    CONSTRAINT uq_sectores_nombre UNIQUE (nombre),
    CONSTRAINT chk_sectores_tipo CHECK (tipo IN ('DEPOSITO', 'SECTOR_CLINICO'))
);

DROP TRIGGER IF EXISTS trg_sectores_updated_at ON sectores;
CREATE TRIGGER trg_sectores_updated_at
    BEFORE UPDATE ON sectores
    FOR EACH ROW
    EXECUTE FUNCTION fn_actualizar_updated_at();

-- 2.4 Lotes de fabricación
CREATE TABLE IF NOT EXISTS lotes (
    id                SERIAL PRIMARY KEY,
    producto_id       INT          NOT NULL,
    numero_lote       VARCHAR(60)  NOT NULL,
    fecha_vencimiento DATE         NULL,
    fecha_ingreso     TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    observaciones     VARCHAR(255) NULL,
    activo            BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW(),

    CONSTRAINT fk_lotes_producto
        FOREIGN KEY (producto_id) REFERENCES productos (id) ON DELETE RESTRICT,
    CONSTRAINT uq_lotes_producto_numero UNIQUE (producto_id, numero_lote),
    -- Soporte técnico para FK compuestas que impiden asociar un lote a otro producto
    CONSTRAINT uq_lotes_id_producto UNIQUE (id, producto_id)
);

DROP TRIGGER IF EXISTS trg_lotes_updated_at ON lotes;
CREATE TRIGGER trg_lotes_updated_at
    BEFORE UPDATE ON lotes
    FOR EACH ROW
    EXECUTE FUNCTION fn_actualizar_updated_at();

-- 2.5 Stock actual por terna (producto + sector + lote)
CREATE TABLE IF NOT EXISTS stock (
    id                   SERIAL PRIMARY KEY,
    producto_id          INT           NOT NULL,
    sector_id            INT           NOT NULL,
    lote_id              INT           NULL,
    cantidad             NUMERIC(12,2) NOT NULL DEFAULT 0,
    stock_minimo_sector  NUMERIC(12,2) NULL,
    ultima_actualizacion TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

    CONSTRAINT fk_stock_producto
        FOREIGN KEY (producto_id) REFERENCES productos (id) ON DELETE RESTRICT,
    CONSTRAINT fk_stock_sector
        FOREIGN KEY (sector_id) REFERENCES sectores (id) ON DELETE RESTRICT,
    CONSTRAINT fk_stock_lote
        FOREIGN KEY (lote_id) REFERENCES lotes (id) ON DELETE RESTRICT,
    CONSTRAINT fk_stock_lote_producto
        FOREIGN KEY (lote_id, producto_id) REFERENCES lotes (id, producto_id) ON DELETE RESTRICT,
    CONSTRAINT uq_stock_producto_sector_lote
        UNIQUE NULLS NOT DISTINCT (producto_id, sector_id, lote_id),
    CONSTRAINT chk_stock_minimo_sector
        CHECK (stock_minimo_sector IS NULL OR stock_minimo_sector >= 0)
);

-- ============================================================================
-- 3. SEGURIDAD Y CONTROL DE ACCESO - RBAC (4 TABLAS)
-- ============================================================================

-- 3.1 Roles
CREATE TABLE IF NOT EXISTS roles (
    id         SERIAL PRIMARY KEY,
    nombre     VARCHAR(60) NOT NULL,
    activo     BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT uq_roles_nombre UNIQUE (nombre)
);

DROP TRIGGER IF EXISTS trg_roles_updated_at ON roles;
CREATE TRIGGER trg_roles_updated_at
    BEFORE UPDATE ON roles
    FOR EACH ROW
    EXECUTE FUNCTION fn_actualizar_updated_at();

-- 3.2 Permisos atómicos
CREATE TABLE IF NOT EXISTS permisos (
    id     SERIAL PRIMARY KEY,
    codigo VARCHAR(60) NOT NULL,

    CONSTRAINT uq_permisos_codigo UNIQUE (codigo)
);

-- 3.3 Relación N:M Roles - Permisos
CREATE TABLE IF NOT EXISTS rol_permisos (
    rol_id     INT NOT NULL,
    permiso_id INT NOT NULL,

    CONSTRAINT pk_rol_permisos PRIMARY KEY (rol_id, permiso_id),
    CONSTRAINT fk_rol_permisos_rol
        FOREIGN KEY (rol_id) REFERENCES roles (id) ON DELETE CASCADE,
    CONSTRAINT fk_rol_permisos_permiso
        FOREIGN KEY (permiso_id) REFERENCES permisos (id) ON DELETE CASCADE
);

-- 3.4 Usuarios operadores
CREATE TABLE IF NOT EXISTS usuarios (
    id                    SERIAL PRIMARY KEY,
    rol_id                INT          NOT NULL,
    sector_principal_id   INT          NULL,
    username              VARCHAR(50)  NOT NULL,
    email                 VARCHAR(150) NOT NULL,
    nombre_completo       VARCHAR(150) NOT NULL,
    password_hash         VARCHAR(255) NOT NULL,
    activo                BOOLEAN      NOT NULL DEFAULT TRUE,
    intentos_fallidos     SMALLINT     NOT NULL DEFAULT 0,
    bloqueado_hasta       TIMESTAMPTZ  NULL,
    debe_cambiar_password BOOLEAN      NOT NULL DEFAULT TRUE,
    ultimo_acceso         TIMESTAMPTZ  NULL,
    created_at            TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at            TIMESTAMPTZ  NOT NULL DEFAULT NOW(),

    CONSTRAINT fk_usuarios_rol
        FOREIGN KEY (rol_id) REFERENCES roles (id) ON DELETE RESTRICT,
    CONSTRAINT fk_usuarios_sector_principal
        FOREIGN KEY (sector_principal_id) REFERENCES sectores (id) ON DELETE SET NULL,
    CONSTRAINT uq_usuarios_username UNIQUE (username),
    CONSTRAINT uq_usuarios_email UNIQUE (email),
    CONSTRAINT chk_usuarios_intentos_fallidos CHECK (intentos_fallidos >= 0)
);

DROP TRIGGER IF EXISTS trg_usuarios_updated_at ON usuarios;
CREATE TRIGGER trg_usuarios_updated_at
    BEFORE UPDATE ON usuarios
    FOR EACH ROW
    EXECUTE FUNCTION fn_actualizar_updated_at();

-- ============================================================================
-- 4. MOVIMIENTOS DE INVENTARIO (3 TABLAS)
-- ============================================================================

-- 4.1 Tipos de movimiento parametrizados
CREATE TABLE IF NOT EXISTS tipos_movimiento (
    id               SERIAL PRIMARY KEY,
    codigo           VARCHAR(30) NOT NULL,
    nombre           VARCHAR(80) NOT NULL,
    efecto_stock     SMALLINT    NOT NULL,
    aplica_fefo      BOOLEAN     NOT NULL DEFAULT FALSE,
    requiere_motivo  BOOLEAN     NOT NULL DEFAULT FALSE,
    requiere_destino BOOLEAN     NOT NULL DEFAULT FALSE,

    CONSTRAINT uq_tipos_movimiento_codigo UNIQUE (codigo),
    CONSTRAINT chk_tipos_movimiento_efecto CHECK (efecto_stock IN (-1, 0, 1))
);

-- 4.2 Cabecera de movimientos (inmutable)
CREATE TABLE IF NOT EXISTS movimientos (
    id                    BIGSERIAL PRIMARY KEY,
    tipo_movimiento_id    INT          NOT NULL,
    usuario_id            INT          NOT NULL,
    sector_origen_id      INT          NOT NULL,
    sector_destino_id     INT          NULL,
    movimiento_origen_id  BIGINT       NULL,
    fecha_hora            TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    motivo                VARCHAR(255) NULL,
    observaciones         TEXT         NULL,
    genero_stock_negativo BOOLEAN      NOT NULL DEFAULT FALSE,

    CONSTRAINT fk_movimientos_tipo
        FOREIGN KEY (tipo_movimiento_id) REFERENCES tipos_movimiento (id) ON DELETE RESTRICT,
    CONSTRAINT fk_movimientos_usuario
        FOREIGN KEY (usuario_id) REFERENCES usuarios (id) ON DELETE RESTRICT,
    CONSTRAINT fk_movimientos_sector_origen
        FOREIGN KEY (sector_origen_id) REFERENCES sectores (id) ON DELETE RESTRICT,
    CONSTRAINT fk_movimientos_sector_destino
        FOREIGN KEY (sector_destino_id) REFERENCES sectores (id) ON DELETE RESTRICT,
    CONSTRAINT fk_movimientos_origen
        FOREIGN KEY (movimiento_origen_id) REFERENCES movimientos (id) ON DELETE RESTRICT,
    CONSTRAINT chk_movimientos_destino_distinto
        CHECK (sector_destino_id IS NULL OR sector_destino_id <> sector_origen_id)
);

DROP TRIGGER IF EXISTS trg_movimientos_inmutable_row ON movimientos;
CREATE TRIGGER trg_movimientos_inmutable_row
    BEFORE UPDATE OR DELETE ON movimientos
    FOR EACH ROW
    EXECUTE FUNCTION fn_bloquear_modificacion();

DROP TRIGGER IF EXISTS trg_movimientos_inmutable_truncate ON movimientos;
CREATE TRIGGER trg_movimientos_inmutable_truncate
    BEFORE TRUNCATE ON movimientos
    FOR EACH STATEMENT
    EXECUTE FUNCTION fn_bloquear_modificacion();


-- 4.3 Detalles de movimiento (inmutable)
CREATE TABLE IF NOT EXISTS movimiento_detalles (
    id                  BIGSERIAL PRIMARY KEY,
    movimiento_id       BIGINT        NOT NULL,
    producto_id         INT           NOT NULL,
    lote_id             INT           NULL,
    sector_id           INT           NOT NULL,
    signo               SMALLINT      NOT NULL,
    cantidad            NUMERIC(12,2) NOT NULL,
    cantidad_anterior   NUMERIC(12,2) NOT NULL,
    cantidad_resultante NUMERIC(12,2) NOT NULL,

    CONSTRAINT fk_detalles_movimiento
        FOREIGN KEY (movimiento_id) REFERENCES movimientos (id) ON DELETE RESTRICT,
    CONSTRAINT fk_detalles_producto
        FOREIGN KEY (producto_id) REFERENCES productos (id) ON DELETE RESTRICT,
    CONSTRAINT fk_detalles_lote
        FOREIGN KEY (lote_id) REFERENCES lotes (id) ON DELETE RESTRICT,
    CONSTRAINT fk_detalles_lote_producto
        FOREIGN KEY (lote_id, producto_id) REFERENCES lotes (id, producto_id) ON DELETE RESTRICT,
    CONSTRAINT fk_detalles_sector
        FOREIGN KEY (sector_id) REFERENCES sectores (id) ON DELETE RESTRICT,
    CONSTRAINT chk_detalles_signo CHECK (signo IN (-1, 1)),
    CONSTRAINT chk_detalles_cantidad CHECK (cantidad > 0),
    CONSTRAINT chk_detalles_resultado
        CHECK (cantidad_resultante = cantidad_anterior + (signo * cantidad))
);

DROP TRIGGER IF EXISTS trg_detalles_inmutable_row ON movimiento_detalles;
CREATE TRIGGER trg_detalles_inmutable_row
    BEFORE UPDATE OR DELETE ON movimiento_detalles
    FOR EACH ROW
    EXECUTE FUNCTION fn_bloquear_modificacion();

DROP TRIGGER IF EXISTS trg_detalles_inmutable_truncate ON movimiento_detalles;
CREATE TRIGGER trg_detalles_inmutable_truncate
    BEFORE TRUNCATE ON movimiento_detalles
    FOR EACH STATEMENT
    EXECUTE FUNCTION fn_bloquear_modificacion();

-- ============================================================================
-- PATCH SQL: BLINDAJE DE REGLAS DE NEGOCIO 5, 6 Y 10 EN POSTGRESQL 16+
-- Archivo destino: farmacia_mvp.sql
-- Descripción: Agrega funciones y triggers BEFORE INSERT / BEFORE UPDATE
--              para garantizar la inmutabilidad de trazabilidad en productos,
--              el control de fraccionamiento en detalles de movimiento y la
--              obligatoriedad condicional de motivo/destino/movimiento_origen.
-- ============================================================================

-- ============================================================================
-- 1. REGLA 5: INMUTABILIDAD DE REGLAS DE TRAZABILIDAD EN PRODUCTOS
--    Prohíbe modificar requiere_lote o requiere_vencimiento si el producto
--    ya posee historial en stock o movimiento_detalles.
-- ============================================================================
CREATE OR REPLACE FUNCTION fn_validar_inmutabilidad_trazabilidad_producto()
RETURNS TRIGGER AS $$
BEGIN
    IF (NEW.requiere_lote IS DISTINCT FROM OLD.requiere_lote)
       OR (NEW.requiere_vencimiento IS DISTINCT FROM OLD.requiere_vencimiento) THEN

        IF EXISTS (SELECT 1 FROM stock WHERE producto_id = OLD.id LIMIT 1)
           OR EXISTS (SELECT 1 FROM movimiento_detalles WHERE producto_id = OLD.id LIMIT 1) THEN
            RAISE EXCEPTION 'No se puede modificar requiere_lote ni requiere_vencimiento del producto ID % porque ya posee registros en stock o movimientos. Inactívelo y cree uno nuevo.',
                OLD.id
                USING ERRCODE = 'restrict_violation';
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_productos_inmutabilidad_trazabilidad ON productos;
CREATE TRIGGER trg_productos_inmutabilidad_trazabilidad
    BEFORE UPDATE ON productos
    FOR EACH ROW
    EXECUTE FUNCTION fn_validar_inmutabilidad_trazabilidad_producto();


-- ============================================================================
-- 2. REGLA 6: CONTROL DE FRACCIONAMIENTO Y EXIGENCIA DE LOTE EN DETALLES
--    Si productos.admite_fraccion = FALSE, exige cantidad % 1 = 0.
--    Además valida coherencia de lote_id frente a productos.requiere_lote.
-- ============================================================================
CREATE OR REPLACE FUNCTION fn_validar_detalle_producto()
RETURNS TRIGGER AS $$
DECLARE
    v_admite_fraccion BOOLEAN;
    v_requiere_lote   BOOLEAN;
BEGIN
    SELECT admite_fraccion, requiere_lote
      INTO v_admite_fraccion, v_requiere_lote
      FROM productos
     WHERE id = NEW.producto_id;

    -- Validación de fraccionamiento (Regla 6)
    IF NOT v_admite_fraccion AND (NEW.cantidad % 1 <> 0) THEN
        RAISE EXCEPTION 'El producto ID % no admite fraccionamiento (admite_fraccion = FALSE); la cantidad (%) debe ser un número entero.',
            NEW.producto_id, NEW.cantidad
            USING ERRCODE = 'check_violation';
    END IF;

    -- Validación complementaria de trazabilidad por lote (Regla 4 y 5)
    IF v_requiere_lote AND NEW.lote_id IS NULL THEN
        RAISE EXCEPTION 'El producto ID % exige trazabilidad por lote (requiere_lote = TRUE), pero lote_id es NULL.',
            NEW.producto_id
            USING ERRCODE = 'check_violation';
    END IF;

    IF NOT v_requiere_lote AND NEW.lote_id IS NOT NULL THEN
        RAISE EXCEPTION 'El producto ID % no utiliza lotes (requiere_lote = FALSE), pero se informó lote_id = %.',
            NEW.producto_id, NEW.lote_id
            USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_detalles_validar_producto ON movimiento_detalles;
CREATE TRIGGER trg_detalles_validar_producto
    BEFORE INSERT ON movimiento_detalles
    FOR EACH ROW
    EXECUTE FUNCTION fn_validar_detalle_producto();


-- ============================================================================
-- 3. REGLA 10: OBLIGATORIEDAD CONDICIONAL EN CABECERA DE MOVIMIENTOS
--    Valida motivo, sector_destino_id, movimiento_origen_id y tipos de sector
--    según la parametrización de tipos_movimiento y las reglas de negocio.
-- ============================================================================
CREATE OR REPLACE FUNCTION fn_validar_cabecera_movimiento()
RETURNS TRIGGER AS $$
DECLARE
    v_codigo           VARCHAR(30);
    v_requiere_motivo  BOOLEAN;
    v_requiere_destino BOOLEAN;
    v_tipo_origen      VARCHAR(30);
    v_tipo_destino     VARCHAR(30);
BEGIN
    SELECT codigo, requiere_motivo, requiere_destino
      INTO v_codigo, v_requiere_motivo, v_requiere_destino
      FROM tipos_movimiento
     WHERE id = NEW.tipo_movimiento_id;

    -- 3.1 Validación de motivo obligatorio (AJUSTE, DEVOLUCION, DESCARTE, REGULARIZACION)
    IF v_requiere_motivo AND (NEW.motivo IS NULL OR BTRIM(NEW.motivo) = '') THEN
        RAISE EXCEPTION 'El tipo de movimiento % exige un motivo obligatorio no vacío.',
            v_codigo
            USING ERRCODE = 'check_violation';
    END IF;

    -- 3.2 Validación de sector_destino_id obligatorio (TRANSFERENCIA, REPOSICION)
    IF v_requiere_destino AND NEW.sector_destino_id IS NULL THEN
        RAISE EXCEPTION 'El tipo de movimiento % exige informar sector_destino_id.',
            v_codigo
            USING ERRCODE = 'check_violation';
    END IF;

    IF NOT v_requiere_destino AND NEW.sector_destino_id IS NOT NULL THEN
        RAISE EXCEPTION 'El tipo de movimiento % no admite sector_destino_id.',
            v_codigo
            USING ERRCODE = 'check_violation';
    END IF;

    -- 3.3 Validación específica para REGULARIZACION (exige movimiento_origen_id)
    IF v_codigo = 'REGULARIZACION' AND NEW.movimiento_origen_id IS NULL THEN
        RAISE EXCEPTION 'El tipo de movimiento REGULARIZACION exige referenciar movimiento_origen_id.'
            USING ERRCODE = 'check_violation';
    END IF;

    -- 3.4 Validación específica para REPOSICION (DEPOSITO -> SECTOR_CLINICO)
    IF v_codigo = 'REPOSICION' THEN
        SELECT tipo INTO v_tipo_origen  FROM sectores WHERE id = NEW.sector_origen_id;
        SELECT tipo INTO v_tipo_destino FROM sectores WHERE id = NEW.sector_destino_id;

        IF v_tipo_origen <> 'DEPOSITO' OR v_tipo_destino <> 'SECTOR_CLINICO' THEN
            RAISE EXCEPTION 'La REPOSICION debe realizarse desde un DEPOSITO hacia un SECTOR_CLINICO (recibido: % -> %).',
                v_tipo_origen, v_tipo_destino
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_movimientos_validar_cabecera ON movimientos;
CREATE TRIGGER trg_movimientos_validar_cabecera
    BEFORE INSERT ON movimientos
    FOR EACH ROW
    EXECUTE FUNCTION fn_validar_cabecera_movimiento();


-- ============================================================================
-- 5. ALERTAS Y AUDITORÍA (2 TABLAS)
-- ============================================================================

-- 5.1 Alertas operativas
CREATE TABLE IF NOT EXISTS alertas (
    id                        BIGSERIAL PRIMARY KEY,
    tipo_alerta               VARCHAR(30)  NOT NULL,
    severidad                 VARCHAR(15)  NOT NULL,
    estado                    VARCHAR(20)  NOT NULL DEFAULT 'ACTIVA',
    producto_id               INT          NOT NULL,
    sector_id                 INT          NULL,
    lote_id                   INT          NULL,
    usuario_reconocimiento_id INT          NULL,
    fecha_reconocimiento      TIMESTAMPTZ  NULL,
    usuario_resolucion_id     INT          NULL,
    fecha_resolucion          TIMESTAMPTZ  NULL,
    mensaje                   VARCHAR(255) NOT NULL,
    fecha_generacion          TIMESTAMPTZ  NOT NULL DEFAULT NOW(),

    CONSTRAINT fk_alertas_producto
        FOREIGN KEY (producto_id) REFERENCES productos (id) ON DELETE RESTRICT,
    CONSTRAINT fk_alertas_sector
        FOREIGN KEY (sector_id) REFERENCES sectores (id) ON DELETE RESTRICT,
    CONSTRAINT fk_alertas_lote
        FOREIGN KEY (lote_id) REFERENCES lotes (id) ON DELETE RESTRICT,
    CONSTRAINT fk_alertas_lote_producto
        FOREIGN KEY (lote_id, producto_id) REFERENCES lotes (id, producto_id) ON DELETE RESTRICT,
    CONSTRAINT fk_alertas_usuario_reconocimiento
        FOREIGN KEY (usuario_reconocimiento_id) REFERENCES usuarios (id) ON DELETE RESTRICT,
    CONSTRAINT fk_alertas_usuario_resolucion
        FOREIGN KEY (usuario_resolucion_id) REFERENCES usuarios (id) ON DELETE RESTRICT,
    CONSTRAINT chk_alertas_tipo
        CHECK (tipo_alerta IN ('STOCK_BAJO', 'STOCK_NEGATIVO', 'PROXIMO_VENCER', 'VENCIDO')),
    CONSTRAINT chk_alertas_severidad
        CHECK (severidad IN ('BAJA', 'MEDIA', 'ALTA', 'CRITICA')),
    CONSTRAINT chk_alertas_estado
        CHECK (estado IN ('ACTIVA', 'RECONOCIDA', 'RESUELTA')),
    CONSTRAINT chk_alertas_vencimiento_con_lote
        CHECK (tipo_alerta NOT IN ('PROXIMO_VENCER', 'VENCIDO') OR lote_id IS NOT NULL),
    CONSTRAINT chk_alertas_resolucion
        CHECK ((estado = 'RESUELTA' AND fecha_resolucion IS NOT NULL)
            OR (estado <> 'RESUELTA' AND fecha_resolucion IS NULL))
);

-- 5.2 Logs de auditoría (inmutable)
CREATE TABLE IF NOT EXISTS auditoria_logs (
    id                 BIGSERIAL PRIMARY KEY,
    usuario_id         INT          NULL,
    username_intentado VARCHAR(50)  NULL,
    fecha_hora         TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    accion             VARCHAR(50)  NOT NULL,
    entidad_afectada   VARCHAR(60)  NOT NULL,
    entidad_id         VARCHAR(60)  NULL,
    resultado          VARCHAR(20)  NOT NULL,
    detalle_error      VARCHAR(255) NULL,
    estado_anterior    JSONB        NULL,
    estado_posterior   JSONB        NULL,
    ip_origen          VARCHAR(45)  NULL,

    CONSTRAINT fk_auditoria_usuario
        FOREIGN KEY (usuario_id) REFERENCES usuarios (id) ON DELETE RESTRICT,
    CONSTRAINT chk_auditoria_resultado
        CHECK (resultado IN ('EXITO', 'RECHAZADO', 'ERROR'))
);

DROP TRIGGER IF EXISTS trg_auditoria_inmutable_row ON auditoria_logs;
CREATE TRIGGER trg_auditoria_inmutable_row
    BEFORE UPDATE OR DELETE ON auditoria_logs
    FOR EACH ROW
    EXECUTE FUNCTION fn_bloquear_modificacion();

DROP TRIGGER IF EXISTS trg_auditoria_inmutable_truncate ON auditoria_logs;
CREATE TRIGGER trg_auditoria_inmutable_truncate
    BEFORE TRUNCATE ON auditoria_logs
    FOR EACH STATEMENT
    EXECUTE FUNCTION fn_bloquear_modificacion();

-- ============================================================================
-- 6. ÍNDICES DE RENDIMIENTO E INTEGRIDAD
-- ============================================================================

-- Catálogo de productos (búsqueda y autocompletado)
CREATE INDEX IF NOT EXISTS idx_productos_categoria
    ON productos (categoria_id);
CREATE INDEX IF NOT EXISTS idx_productos_nombre
    ON productos (nombre);

-- Selección FEFO en lotes activos
CREATE INDEX IF NOT EXISTS idx_lotes_fefo
    ON lotes (producto_id, fecha_vencimiento ASC NULLS LAST)
    WHERE activo = TRUE;

-- Consultas de stock por sector
CREATE INDEX IF NOT EXISTS idx_stock_sector
    ON stock (sector_id);

-- Consultas de movimientos e historial
CREATE INDEX IF NOT EXISTS idx_movimientos_fecha
    ON movimientos (fecha_hora DESC);
CREATE INDEX IF NOT EXISTS idx_movimientos_tipo
    ON movimientos (tipo_movimiento_id);
CREATE INDEX IF NOT EXISTS idx_detalles_movimiento
    ON movimiento_detalles (movimiento_id);
CREATE INDEX IF NOT EXISTS idx_detalles_producto_lote
    ON movimiento_detalles (producto_id, lote_id);

-- Auditoría
CREATE INDEX IF NOT EXISTS idx_auditoria_entidad
    ON auditoria_logs (entidad_afectada, entidad_id);
CREATE INDEX IF NOT EXISTS idx_auditoria_usuario_fecha
    ON auditoria_logs (usuario_id, fecha_hora DESC);

-- Índice único parcial de alertas abiertas (NULLS NOT DISTINCT evita duplicados globales/sin lote)
CREATE UNIQUE INDEX IF NOT EXISTS uq_alertas_abiertas
    ON alertas (tipo_alerta, producto_id, sector_id, lote_id)
    NULLS NOT DISTINCT
    WHERE estado <> 'RESUELTA';

COMMIT;


