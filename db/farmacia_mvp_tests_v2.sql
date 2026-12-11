-- ============================================================================
-- SISTEMA DE GESTIÓN Y AUTOMATIZACIÓN DE FARMACIA CLÍNICA - MVP
-- Motor: PostgreSQL 16+
-- Archivo: farmacia_mvp_tests.sql
-- Descripción: Suite de 34 casos de prueba automatizados (positivos y
--              negativos) que verifican restricciones CHECK, claves únicas
--              (incluyendo NULLS NOT DISTINCT), claves foráneas compuestas,
--              triggers de actualización e inmutabilidad y consultas FEFO.
--              Sincronizado con los 8 sectores y 4 roles institucionales.
--
-- Prerrequisito: Ejecutar previamente farmacia_mvp.sql en la misma base.
-- Ejecución: psql -v ON_ERROR_STOP=1 -d <base_datos> -f farmacia_mvp_tests.sql
-- ============================================================================

SET TIME ZONE 'America/Argentina/Buenos_Aires';

-- Ejecutamos toda la suite dentro de una transacción que finaliza en ROLLBACK
-- para dejar la base limpia tras validar los 34 casos de prueba.
BEGIN;

DO $$
DECLARE
    -- IDs de catálogo y maestros
    v_cat_id          INT;
    v_prod_lote_id    INT;
    v_prod_sin_lote   INT;
    v_prod_otro_id    INT;
    v_lote_a_id       INT;
    v_lote_b_id       INT;
    v_lote_vencido_id INT;
    v_lote_sin_venc   INT;
    v_lote_otro_id    INT;
    v_farm_central_id INT;
    v_quir_id         INT;
    v_uti_id          INT;

    -- IDs de seguridad
    v_rol_admin_id    INT;
    v_rol_resp_id     INT;
    v_rol_pers_id     INT;
    v_rol_enf_id      INT;
    v_user_id         INT;

    -- IDs de movimientos y alertas
    v_tipo_ingreso_id INT;
    v_tipo_egreso_id  INT;
    v_tipo_transf_id  INT;
    v_mov_id          BIGINT;
    v_det_id          BIGINT;
    v_alerta_id       BIGINT;
    v_audit_id        BIGINT;

    -- Variables auxiliares de verificación
    v_count           INT;
    v_ts_antes        TIMESTAMPTZ;
    v_ts_despues      TIMESTAMPTZ;
    v_fefo_primer_id  INT;
BEGIN
    RAISE NOTICE '================================================================';
    RAISE NOTICE 'INICIANDO SUITE DE 34 CASOS DE PRUEBA - FARMACIA CLÍNICA MVP';
    RAISE NOTICE '================================================================';

    -- Obtener IDs semilla creados por farmacia_mvp.sql (actualizados)
    -- Asegurar que exista al menos una categoría para las pruebas
    INSERT INTO categorias_producto (nombre, descripcion)
    VALUES ('Categoría Test', 'Categoría generada por la suite de pruebas')
    ON CONFLICT (nombre) DO NOTHING;

    SELECT id INTO v_cat_id FROM categorias_producto LIMIT 1;
    SELECT id INTO v_farm_central_id FROM sectores WHERE codigo = 'FARM-CENT';
    SELECT id INTO v_quir_id         FROM sectores WHERE codigo = 'QUIR';
    SELECT id INTO v_uti_id          FROM sectores WHERE codigo = 'UTI';

    SELECT id INTO v_rol_admin_id    FROM roles WHERE nombre = 'Administrador';
    SELECT id INTO v_rol_resp_id     FROM roles WHERE nombre = 'Responsable de Farmacia';
    SELECT id INTO v_rol_pers_id     FROM roles WHERE nombre = 'Personal de Farmacia';
    SELECT id INTO v_rol_enf_id      FROM roles WHERE nombre = 'Enfermería de Sector';

    SELECT id INTO v_tipo_ingreso_id FROM tipos_movimiento WHERE codigo = 'INGRESO';
    SELECT id INTO v_tipo_egreso_id  FROM tipos_movimiento WHERE codigo = 'EGRESO';
    SELECT id INTO v_tipo_transf_id  FROM tipos_movimiento WHERE codigo = 'TRANSFERENCIA';

    -- ------------------------------------------------------------------------
    -- BLOQUE 1: CATÁLOGOS, PRODUCTOS, SECTORES Y LOTES (Casos 01 a 10)
    -- ------------------------------------------------------------------------

    -- CASO 01 [POSITIVO]: Alta válida de producto con lote y vencimiento
    INSERT INTO productos (categoria_id, codigo, nombre, unidad_medida, admite_fraccion, requiere_lote, requiere_vencimiento, stock_minimo_global, dias_alerta_vencimiento)
    VALUES (v_cat_id, 'TEST-MED-01', 'Amoxicilina 500mg Test', 'Comprimido', FALSE, TRUE, TRUE, 100, 30)
    RETURNING id INTO v_prod_lote_id;
    RAISE NOTICE 'PASS [01/34]: Alta válida de producto con lote y vencimiento.';

    -- CASO 02 [POSITIVO]: Alta válida de insumo sin lote ni vencimiento
    INSERT INTO productos (categoria_id, codigo, nombre, unidad_medida, admite_fraccion, requiere_lote, requiere_vencimiento, stock_minimo_global)
    VALUES (v_cat_id, 'TEST-INS-02', 'Gasa Estéril Test', 'Unidad', FALSE, FALSE, FALSE, 50)
    RETURNING id INTO v_prod_sin_lote;
    RAISE NOTICE 'PASS [02/34]: Alta válida de insumo sin lote ni vencimiento.';

    -- Producto adicional para pruebas cruzadas de FK compuestas
    INSERT INTO productos (categoria_id, codigo, nombre, unidad_medida, requiere_lote, requiere_vencimiento)
    VALUES (v_cat_id, 'TEST-MED-03', 'Ibuprofeno 400mg Test', 'Comprimido', TRUE, FALSE)
    RETURNING id INTO v_prod_otro_id;

    -- CASO 03 [NEGATIVO]: Rechazar código de producto duplicado (uq_productos_codigo)
    BEGIN
        INSERT INTO productos (categoria_id, codigo, nombre, unidad_medida)
        VALUES (v_cat_id, 'TEST-MED-01', 'Duplicado', 'Comprimido');
        RAISE EXCEPTION 'FAIL [03/34]: Permitió código de producto duplicado.';
    EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'PASS [03/34]: Rechazó código de producto duplicado.';
    END;

    -- CASO 04 [NEGATIVO]: Rechazar requiere_vencimiento = TRUE cuando requiere_lote = FALSE
    BEGIN
        INSERT INTO productos (categoria_id, codigo, nombre, unidad_medida, requiere_lote, requiere_vencimiento)
        VALUES (v_cat_id, 'TEST-ERR-04', 'Producto Inválido', 'Unidad', FALSE, TRUE);
        RAISE EXCEPTION 'FAIL [04/34]: Permitió vencimiento sin lote.';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS [04/34]: Rechazó requiere_vencimiento=TRUE con requiere_lote=FALSE.';
    END;

    -- CASO 05 [NEGATIVO]: Rechazar stock_minimo_global negativo y dias_alerta_vencimiento <= 0
    BEGIN
        INSERT INTO productos (categoria_id, codigo, nombre, unidad_medida, stock_minimo_global, dias_alerta_vencimiento)
        VALUES (v_cat_id, 'TEST-ERR-05', 'Umbral Inválido', 'Unidad', -5, 0);
        RAISE EXCEPTION 'FAIL [05/34]: Permitió stock mínimo negativo o días de alerta cero.';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS [05/34]: Rechazó umbrales negativos/cero en productos.';
    END;

    -- CASO 06 [POSITIVO]: Trigger trg_productos_updated_at actualiza fecha al modificar
    SELECT updated_at INTO v_ts_antes FROM productos WHERE id = v_prod_lote_id;
    PERFORM pg_sleep(0.01);
    UPDATE productos SET nombre = 'Amoxicilina 500mg Test Modificado' WHERE id = v_prod_lote_id;
    SELECT updated_at INTO v_ts_despues FROM productos WHERE id = v_prod_lote_id;
    IF v_ts_despues <= v_ts_antes THEN
        RAISE EXCEPTION 'FAIL [06/34]: Trigger updated_at no actualizó la marca temporal.';
    END IF;
    RAISE NOTICE 'PASS [06/34]: Trigger updated_at funcionó correctamente en productos.';

    -- CASO 07 [NEGATIVO]: Rechazar tipo de sector inválido (chk_sectores_tipo)
    BEGIN
        INSERT INTO sectores (codigo, nombre, tipo)
        VALUES ('SEC-ERR', 'Sector Inválido', 'DEPOSITO_EXTERNO');
        RAISE EXCEPTION 'FAIL [07/34]: Permitió tipo de sector inválido.';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS [07/34]: Rechazó tipo de sector fuera de catálogo.';
    END;

    -- CASO 08 [POSITIVO]: Alta válida de lotes (vigentes, vencido y sin fecha de vencimiento)
    INSERT INTO lotes (producto_id, numero_lote, fecha_vencimiento)
    VALUES (v_prod_lote_id, 'LOTE-2027-B', CURRENT_DATE + INTERVAL '180 days')
    RETURNING id INTO v_lote_b_id;

    INSERT INTO lotes (producto_id, numero_lote, fecha_vencimiento)
    VALUES (v_prod_lote_id, 'LOTE-2027-A', CURRENT_DATE + INTERVAL '30 days')
    RETURNING id INTO v_lote_a_id;

    INSERT INTO lotes (producto_id, numero_lote, fecha_vencimiento)
    VALUES (v_prod_lote_id, 'LOTE-2025-VENC', CURRENT_DATE - INTERVAL '10 days')
    RETURNING id INTO v_lote_vencido_id;

    INSERT INTO lotes (producto_id, numero_lote, fecha_vencimiento)
    VALUES (v_prod_otro_id, 'LOTE-SIN-VENC', NULL)
    RETURNING id INTO v_lote_sin_venc;

    INSERT INTO lotes (producto_id, numero_lote, fecha_vencimiento)
    VALUES (v_prod_otro_id, 'LOTE-2027-A', CURRENT_DATE + INTERVAL '90 days')
    RETURNING id INTO v_lote_otro_id;
    RAISE NOTICE 'PASS [08/34]: Alta válida de lotes (mismo numero_lote en productos distintos).';

    -- CASO 09 [NEGATIVO]: Rechazar numero_lote duplicado dentro del mismo producto
    BEGIN
        INSERT INTO lotes (producto_id, numero_lote, fecha_vencimiento)
        VALUES (v_prod_lote_id, 'LOTE-2027-A', CURRENT_DATE + INTERVAL '60 days');
        RAISE EXCEPTION 'FAIL [09/34]: Permitió lote duplicado para el mismo producto.';
    EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'PASS [09/34]: Rechazó numero_lote duplicado en el mismo producto.';
    END;

    -- CASO 10 [POSITIVO]: Verificar datos semilla (Farmacia Central + 7 sectores, 8 tipos, 9 permisos, 4 roles)
    SELECT COUNT(*) INTO v_count
    FROM sectores
    WHERE codigo IN ('FARM-CENT', 'QUIR', 'SALA-2P', 'SALA-3P', 'UCO', 'UTI', 'HEMO', 'RMN');
    IF v_count <> 8 THEN RAISE EXCEPTION 'FAIL [10/34]: Faltan sectores semilla oficiales (obtenidos %).', v_count; END IF;

    SELECT COUNT(*) INTO v_count FROM tipos_movimiento;
    IF v_count <> 8 THEN RAISE EXCEPTION 'FAIL [10/34]: Cantidad incorrecta de tipos_movimiento.'; END IF;

    SELECT COUNT(*) INTO v_count FROM permisos;
    IF v_count <> 9 THEN RAISE EXCEPTION 'FAIL [10/34]: Cantidad incorrecta de permisos.'; END IF;

    IF v_rol_admin_id IS NULL OR v_rol_resp_id IS NULL OR v_rol_pers_id IS NULL OR v_rol_enf_id IS NULL THEN
        RAISE EXCEPTION 'FAIL [10/34]: Faltan roles institucionales semilla.';
    END IF;
    RAISE NOTICE 'PASS [10/34]: Catálogos semilla (8 sectores y 4 roles) verificados correctamente.';

    -- ------------------------------------------------------------------------
    -- BLOQUE 2: STOCK, INTEGRIDAD REFERENCIAL COMPUESTA Y FEFO (Casos 11 a 16)
    -- ------------------------------------------------------------------------

    -- CASO 11 [POSITIVO]: Alta de stock con lote y sin lote (lote_id NULL)
    INSERT INTO stock (producto_id, sector_id, lote_id, cantidad, stock_minimo_sector)
    VALUES (v_prod_lote_id, v_farm_central_id, v_lote_b_id, 50, 20);

    INSERT INTO stock (producto_id, sector_id, lote_id, cantidad, stock_minimo_sector)
    VALUES (v_prod_lote_id, v_farm_central_id, v_lote_a_id, 20, 20);

    INSERT INTO stock (producto_id, sector_id, lote_id, cantidad)
    VALUES (v_prod_sin_lote, v_farm_central_id, NULL, 100);
    RAISE NOTICE 'PASS [11/34]: Alta válida de stock con lote y sin lote.';

    -- CASO 12 [NEGATIVO]: Rechazar duplicado en stock cuando lote_id es NULL (NULLS NOT DISTINCT)
    BEGIN
        INSERT INTO stock (producto_id, sector_id, lote_id, cantidad)
        VALUES (v_prod_sin_lote, v_farm_central_id, NULL, 25);
        RAISE EXCEPTION 'FAIL [12/34]: Permitió duplicar fila de stock con lote_id NULL.';
    EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'PASS [12/34]: NULLS NOT DISTINCT evitó duplicados de stock sin lote.';
    END;

    -- CASO 13 [NEGATIVO]: Rechazar lote que pertenece a otro producto (fk_stock_lote_producto)
    BEGIN
        INSERT INTO stock (producto_id, sector_id, lote_id, cantidad)
        VALUES (v_prod_lote_id, v_quir_id, v_lote_otro_id, 10);
        RAISE EXCEPTION 'FAIL [13/34]: Permitió asociar un lote de otro producto en stock.';
    EXCEPTION WHEN foreign_key_violation THEN
        RAISE NOTICE 'PASS [13/34]: FK compuesta bloqueó lote de otro producto en stock.';
    END;

    -- CASO 14 [POSITIVO]: Admite stock negativo según Regla de Negocio
    INSERT INTO stock (producto_id, sector_id, lote_id, cantidad)
    VALUES (v_prod_sin_lote, v_uti_id, NULL, -5);
    RAISE NOTICE 'PASS [14/34]: Tabla stock admite saldos negativos (Regla 16).';

    -- CASO 15 [POSITIVO]: Consulta FEFO selecciona primero el lote de vencimiento más próximo
    SELECT l.id INTO v_fefo_primer_id
    FROM lotes l
    JOIN stock s ON s.lote_id = l.id AND s.producto_id = l.producto_id
    WHERE l.producto_id = v_prod_lote_id
      AND s.sector_id = v_farm_central_id
      AND l.activo = TRUE
      AND (l.fecha_vencimiento IS NULL OR l.fecha_vencimiento >= CURRENT_DATE)
      AND s.cantidad > 0
    ORDER BY l.fecha_vencimiento ASC NULLS LAST, l.fecha_ingreso ASC
    LIMIT 1;

    IF v_fefo_primer_id <> v_lote_a_id THEN
        RAISE EXCEPTION 'FAIL [15/34]: Orden FEFO incorrecto (esperado %, obtenido %).', v_lote_a_id, v_fefo_primer_id;
    END IF;
    RAISE NOTICE 'PASS [15/34]: Consulta FEFO priorizó correctamente el lote más próximo a vencer.';

    -- CASO 16 [POSITIVO]: Consulta FEFO incluye lotes con fecha_vencimiento NULL (NULLS LAST)
    INSERT INTO stock (producto_id, sector_id, lote_id, cantidad)
    VALUES (v_prod_otro_id, v_farm_central_id, v_lote_sin_venc, 40);

    SELECT l.id INTO v_fefo_primer_id
    FROM lotes l
    JOIN stock s ON s.lote_id = l.id AND s.producto_id = l.producto_id
    WHERE l.producto_id = v_prod_otro_id
      AND s.sector_id = v_farm_central_id
      AND l.activo = TRUE
      AND (l.fecha_vencimiento IS NULL OR l.fecha_vencimiento >= CURRENT_DATE)
      AND s.cantidad > 0
    ORDER BY l.fecha_vencimiento ASC NULLS LAST, l.fecha_ingreso ASC
    LIMIT 1;

    IF v_fefo_primer_id <> v_lote_sin_venc THEN
        RAISE EXCEPTION 'FAIL [16/34]: Consulta FEFO excluyó lote sin fecha de vencimiento.';
    END IF;
    RAISE NOTICE 'PASS [16/34]: Consulta FEFO incluyó correctamente lotes sin vencimiento.';

    -- ------------------------------------------------------------------------
    -- BLOQUE 3: SEGURIDAD, USUARIOS Y RBAC (Casos 17 a 19)
    -- ------------------------------------------------------------------------

    -- CASO 17 [POSITIVO]: Alta válida de usuario operador (Responsable de Farmacia)
    INSERT INTO usuarios (rol_id, sector_principal_id, username, email, nombre_completo, password_hash)
    VALUES (v_rol_resp_id, v_farm_central_id, 'test_resp_farmacia', 'responsable@farmacia.local', 'Responsable Prueba', '$2b$12$hash_ejemplo_seguro')
    RETURNING id INTO v_user_id;
    RAISE NOTICE 'PASS [17/34]: Alta válida de usuario operador.';

    -- CASO 18 [NEGATIVO]: Rechazar username duplicado e intentos_fallidos negativos
    BEGIN
        INSERT INTO usuarios (rol_id, username, email, nombre_completo, password_hash, intentos_fallidos)
        VALUES (v_rol_admin_id, 'test_resp_farmacia', 'otro@farmacia.local', 'Duplicado', '$2b$12$hash', -1);
        RAISE EXCEPTION 'FAIL [18/34]: Permitió usuario duplicado / intentos negativos.';
    EXCEPTION WHEN unique_violation OR check_violation THEN
        RAISE NOTICE 'PASS [18/34]: Rechazó username duplicado / intentos negativos.';
    END;

    -- CASO 19 [NEGATIVO]: Rechazar asignación duplicada en rol_permisos (PK compuesta)
    BEGIN
        INSERT INTO rol_permisos (rol_id, permiso_id)
        SELECT rol_id, permiso_id FROM rol_permisos LIMIT 1;
        RAISE EXCEPTION 'FAIL [19/34]: Permitió permiso duplicado para el mismo rol.';
    EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'PASS [19/34]: PK compuesta bloqueó permiso duplicado en rol_permisos.';
    END;

    -- ------------------------------------------------------------------------
    -- BLOQUE 4: MOVIMIENTOS E INMUTABILIDAD (Casos 20 a 26)
    -- ------------------------------------------------------------------------

    -- CASO 20 [POSITIVO]: Registro válido de movimiento (Farmacia Central -> Quirófano)
    INSERT INTO movimientos (tipo_movimiento_id, usuario_id, sector_origen_id, sector_destino_id, motivo)
    VALUES (v_tipo_transf_id, v_user_id, v_farm_central_id, v_quir_id, 'Reposición de prueba a Quirófano')
    RETURNING id INTO v_mov_id;

    INSERT INTO movimiento_detalles (movimiento_id, producto_id, lote_id, sector_id, signo, cantidad, cantidad_anterior, cantidad_resultante)
    VALUES (v_mov_id, v_prod_lote_id, v_lote_a_id, v_farm_central_id, -1, 5, 20, 15)
    RETURNING id INTO v_det_id;
    RAISE NOTICE 'PASS [20/34]: Alta válida de cabecera y detalle de movimiento.';

    -- CASO 21 [NEGATIVO]: Rechazar transferencia con sector_destino_id = sector_origen_id
    BEGIN
        INSERT INTO movimientos (tipo_movimiento_id, usuario_id, sector_origen_id, sector_destino_id)
        VALUES (v_tipo_transf_id, v_user_id, v_farm_central_id, v_farm_central_id);
        RAISE EXCEPTION 'FAIL [21/34]: Permitió transferencia al mismo sector de origen.';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS [21/34]: CHECK bloqueó destino igual al origen en movimientos.';
    END;

    -- CASO 22 [NEGATIVO]: Rechazar movimiento_detalles con saldo resultante matemáticamente inconsistente
    BEGIN
        INSERT INTO movimiento_detalles (movimiento_id, producto_id, lote_id, sector_id, signo, cantidad, cantidad_anterior, cantidad_resultante)
        VALUES (v_mov_id, v_prod_lote_id, v_lote_a_id, v_farm_central_id, -1, 5, 15, 12);
        RAISE EXCEPTION 'FAIL [22/34]: Permitió cantidad_resultante incoherente con la operación.';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS [22/34]: CHECK chk_detalles_resultado validó cierre matemático.';
    END;

    -- CASO 23 [NEGATIVO]: Rechazar cantidad <= 0 o signo distinto de {-1, 1}
    BEGIN
        INSERT INTO movimiento_detalles (movimiento_id, producto_id, lote_id, sector_id, signo, cantidad, cantidad_anterior, cantidad_resultante)
        VALUES (v_mov_id, v_prod_lote_id, v_lote_a_id, v_farm_central_id, 0, 0, 15, 15);
        RAISE EXCEPTION 'FAIL [23/34]: Permitió cantidad cero o signo inválido.';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS [23/34]: CHECK bloqueó cantidad <= 0 y signo inválido.';
    END;

    -- CASO 24 [NEGATIVO]: Rechazar lote de otro producto en movimiento_detalles (FK compuesta)
    BEGIN
        INSERT INTO movimiento_detalles (movimiento_id, producto_id, lote_id, sector_id, signo, cantidad, cantidad_anterior, cantidad_resultante)
        VALUES (v_mov_id, v_prod_lote_id, v_lote_otro_id, v_farm_central_id, 1, 5, 0, 5);
        RAISE EXCEPTION 'FAIL [24/34]: Permitió lote de otro producto en movimiento_detalles.';
    EXCEPTION WHEN foreign_key_violation THEN
        RAISE NOTICE 'PASS [24/34]: FK compuesta bloqueó lote cruzado en movimiento_detalles.';
    END;

    -- CASO 25 [NEGATIVO]: Trigger de inmutabilidad rechaza UPDATE y DELETE en movimientos
    BEGIN
        UPDATE movimientos SET motivo = 'Alterado' WHERE id = v_mov_id;
        RAISE EXCEPTION 'FAIL [25/34]: Trigger permitió UPDATE en movimientos.';
    EXCEPTION WHEN restrict_violation THEN
        NULL;
    END;
    BEGIN
        DELETE FROM movimientos WHERE id = v_mov_id;
        RAISE EXCEPTION 'FAIL [25/34]: Trigger permitió DELETE en movimientos.';
    EXCEPTION WHEN restrict_violation THEN
        RAISE NOTICE 'PASS [25/34]: Trigger de inmutabilidad bloqueó UPDATE y DELETE en movimientos.';
    END;

    -- CASO 26 [NEGATIVO]: Trigger de inmutabilidad rechaza UPDATE y DELETE en movimiento_detalles
    BEGIN
        UPDATE movimiento_detalles SET cantidad = 999 WHERE id = v_det_id;
        RAISE EXCEPTION 'FAIL [26/34]: Trigger permitió UPDATE en movimiento_detalles.';
    EXCEPTION WHEN restrict_violation THEN
        NULL;
    END;
    BEGIN
        DELETE FROM movimiento_detalles WHERE id = v_det_id;
        RAISE EXCEPTION 'FAIL [26/34]: Trigger permitió DELETE en movimiento_detalles.';
    EXCEPTION WHEN restrict_violation THEN
        RAISE NOTICE 'PASS [26/34]: Trigger de inmutabilidad bloqueó UPDATE y DELETE en movimiento_detalles.';
    END;

    -- ------------------------------------------------------------------------
    -- BLOQUE 5: ALERTAS Y AUDITORÍA (Casos 27 a 34)
    -- ------------------------------------------------------------------------

    -- CASO 27 [POSITIVO]: Alta válida de alerta global STOCK_BAJO (sector_id NULL, lote_id NULL)
    INSERT INTO alertas (tipo_alerta, severidad, estado, producto_id, sector_id, lote_id, mensaje)
    VALUES ('STOCK_BAJO', 'ALTA', 'ACTIVA', v_prod_sin_lote, NULL, NULL, 'Stock global bajo mínimo')
    RETURNING id INTO v_alerta_id;
    RAISE NOTICE 'PASS [27/34]: Alta válida de alerta global STOCK_BAJO.';

    -- CASO 28 [NEGATIVO]: Índice único parcial con NULLS NOT DISTINCT evita duplicar alerta global abierta
    BEGIN
        INSERT INTO alertas (tipo_alerta, severidad, estado, producto_id, sector_id, lote_id, mensaje)
        VALUES ('STOCK_BAJO', 'ALTA', 'ACTIVA', v_prod_sin_lote, NULL, NULL, 'Alerta duplicada');
        RAISE EXCEPTION 'FAIL [28/34]: Permitió duplicar alerta abierta con valores NULL.';
    EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'PASS [28/34]: uq_alertas_abiertas con NULLS NOT DISTINCT evitó duplicados.';
    END;

    -- CASO 29 [NEGATIVO]: Rechazar alerta de vencimiento sin lote_id (chk_alertas_vencimiento_con_lote)
    BEGIN
        INSERT INTO alertas (tipo_alerta, severidad, estado, producto_id, lote_id, mensaje)
        VALUES ('PROXIMO_VENCER', 'MEDIA', 'ACTIVA', v_prod_lote_id, NULL, 'Vencimiento sin lote');
        RAISE EXCEPTION 'FAIL [29/34]: Permitió alerta de vencimiento sin lote_id.';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS [29/34]: CHECK exigió lote_id en alertas de vencimiento.';
    END;

    -- CASO 30 [NEGATIVO]: Rechazar estado RESUELTA sin fecha_resolucion (chk_alertas_resolucion)
    BEGIN
        UPDATE alertas SET estado = 'RESUELTA', fecha_resolucion = NULL WHERE id = v_alerta_id;
        RAISE EXCEPTION 'FAIL [30/34]: Permitió estado RESUELTA sin fecha_resolucion.';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS [30/34]: CHECK exigió fecha_resolucion al resolver alerta.';
    END;

    -- CASO 31 [POSITIVO]: Trazabilidad separada de reconocimiento humano y resolución automática
    UPDATE alertas
    SET estado = 'RECONOCIDA',
        usuario_reconocimiento_id = v_user_id,
        fecha_reconocimiento = NOW()
    WHERE id = v_alerta_id;

    UPDATE alertas
    SET estado = 'RESUELTA',
        usuario_resolucion_id = NULL,
        fecha_resolucion = NOW()
    WHERE id = v_alerta_id;

    SELECT COUNT(*) INTO v_count
    FROM alertas
    WHERE id = v_alerta_id
      AND usuario_reconocimiento_id = v_user_id
      AND usuario_resolucion_id IS NULL
      AND fecha_reconocimiento IS NOT NULL
      AND fecha_resolucion IS NOT NULL;
    IF v_count <> 1 THEN
        RAISE EXCEPTION 'FAIL [31/34]: Se perdió trazabilidad entre reconocimiento y resolución.';
    END IF;
    RAISE NOTICE 'PASS [31/34]: Trazabilidad independiente de reconocimiento y resolución verificada.';

    -- CASO 32 [POSITIVO]: Auditoría admite eventos de SISTEMA (usuario_id NULL) y claves compuestas
    INSERT INTO auditoria_logs (usuario_id, accion, entidad_afectada, entidad_id, resultado, estado_posterior)
    VALUES (NULL, 'JOB_ALERTAS_VENCIMIENTO', 'alertas', 'rol_id:1,permiso_id:2', 'EXITO', '{"generadas": 1}'::jsonb)
    RETURNING id INTO v_audit_id;
    RAISE NOTICE 'PASS [32/34]: Auditoría registró proceso de sistema e ID compuesto.';

    -- CASO 33 [NEGATIVO]: Rechazar resultado inválido en auditoria_logs (chk_auditoria_resultado)
    BEGIN
        INSERT INTO auditoria_logs (usuario_id, accion, entidad_afectada, resultado)
        VALUES (v_user_id, 'LOGIN', 'usuarios', 'PARCIAL');
        RAISE EXCEPTION 'FAIL [33/34]: Permitió resultado inválido en auditoria_logs.';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS [33/34]: CHECK bloqueó resultado inválido en auditoria_logs.';
    END;

    -- CASO 34 [NEGATIVO]: Trigger de inmutabilidad rechaza UPDATE y DELETE en auditoria_logs
    BEGIN
        UPDATE auditoria_logs SET resultado = 'RECHAZADO' WHERE id = v_audit_id;
        RAISE EXCEPTION 'FAIL [34/34]: Trigger permitió UPDATE en auditoria_logs.';
    EXCEPTION WHEN restrict_violation THEN
        NULL;
    END;
    BEGIN
        DELETE FROM auditoria_logs WHERE id = v_audit_id;
        RAISE EXCEPTION 'FAIL [34/34]: Trigger permitió DELETE en auditoria_logs.';
    EXCEPTION WHEN restrict_violation THEN
        RAISE NOTICE 'PASS [34/34]: Trigger de inmutabilidad bloqueó UPDATE y DELETE en auditoria_logs.';
    END;

    RAISE NOTICE '================================================================';
    RAISE NOTICE 'RESULTADO FINAL: 34 / 34 CASOS DE PRUEBA SUPERADOS EXITOSAMENTE';
    RAISE NOTICE '================================================================';
END $$;

-- Revertimos todos los datos sintéticos generados durante las pruebas
ROLLBACK;
