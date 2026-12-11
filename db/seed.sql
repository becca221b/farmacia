-- ============================================================================
-- 7. DATOS INICIALES (SEEDS IDEMPOTENTES)
-- ============================================================================
BEGIN;
-- 7.1 Sectores y depósitos iniciales (Farmacia Central + 7 sectores clínicos)
INSERT INTO sectores (codigo, nombre, tipo, descripcion) VALUES
    ('FARM-CENT', 'Farmacia Central',     'DEPOSITO',       'Depósito central principal de farmacia'),
    ('QUIR',      'Quirófano',            'SECTOR_CLINICO', 'Servicio asistencial de área quirúrgica'),
    ('SALA-2P',   'Sala Gral 2do piso',   'SECTOR_CLINICO', 'Sector de internación general - 2do piso'),
    ('SALA-3P',   'Sala Gral 3er piso',   'SECTOR_CLINICO', 'Sector de internación general - 3er piso'),
    ('UCO',       'UCO',                  'SECTOR_CLINICO', 'Unidad Coronaria'),
    ('UTI',       'UTI',                  'SECTOR_CLINICO', 'Unidad de Terapia Intensiva'),
    ('HEMO',      'Hemodinamia',          'SECTOR_CLINICO', 'Servicio de Hemodinamia y Cardiología Intervencionista'),
    ('RMN',       'RMN',                  'SECTOR_CLINICO', 'Servicio de Resonancia Magnética Nuclear')
ON CONFLICT (codigo) DO NOTHING;

-- 7.2 Tipos de movimiento (8 registros)
INSERT INTO tipos_movimiento (codigo, nombre, efecto_stock, aplica_fefo, requiere_motivo, requiere_destino) VALUES
    ('INGRESO',        'Ingreso de Stock',          1, FALSE, FALSE, FALSE),
    ('EGRESO',         'Egreso de Stock',          -1, TRUE,  FALSE, FALSE),
    ('TRANSFERENCIA',  'Transferencia entre Áreas', 0, TRUE,  FALSE, TRUE),
    ('AJUSTE',         'Ajuste de Inventario',      0, FALSE, TRUE,  FALSE),
    ('DEVOLUCION',     'Devolución Interna',        1, FALSE, TRUE,  FALSE),
    ('DESCARTE',       'Descarte / Baja de Stock', -1, FALSE, TRUE,  FALSE),
    ('REGULARIZACION', 'Regularización de Saldo',   0, FALSE, TRUE,  FALSE),
    ('REPOSICION',     'Reposición a Sector',       0, TRUE,  FALSE, TRUE)
ON CONFLICT (codigo) DO NOTHING;

-- 7.3 Permisos atómicos (9 registros)
INSERT INTO permisos (codigo) VALUES
    ('CONSULTAR'),
    ('CREAR_EDITAR'),
    ('MOVER_STOCK'),
    ('SOLICITAR_REPOSICION'),
    ('AJUSTAR_STOCK'),
    ('REGULARIZAR'),
    ('PERMITIR_NEGATIVO'),
    ('ADMIN_USUARIOS'),
    ('VER_AUDITORIA')
ON CONFLICT (codigo) DO NOTHING;

-- 7.4 Roles operativos (4 perfiles institucionales)
INSERT INTO roles (nombre) VALUES
    ('Administrador'),
    ('Responsable de Farmacia'),
    ('Personal de Farmacia'),
    ('Enfermería de Sector')
ON CONFLICT (nombre) DO NOTHING;

-- 7.5 Asignación inicial de permisos por rol
-- Administrador: gestión de usuarios, roles, permisos y auditoría del sistema
INSERT INTO rol_permisos (rol_id, permiso_id)
SELECT r.id, p.id
FROM roles r
CROSS JOIN permisos p
WHERE r.nombre = 'Administrador'
  AND p.codigo IN ('CONSULTAR', 'ADMIN_USUARIOS', 'VER_AUDITORIA')
ON CONFLICT DO NOTHING;

-- Responsable de Farmacia: supervisión integral de stock, compras/ingresos, distribución, ajustes y auditoría operativa
INSERT INTO rol_permisos (rol_id, permiso_id)
SELECT r.id, p.id
FROM roles r
CROSS JOIN permisos p
WHERE r.nombre = 'Responsable de Farmacia'
  AND p.codigo <> 'ADMIN_USUARIOS'
ON CONFLICT DO NOTHING;

-- Personal de Farmacia: ingresos, egresos y atención de solicitudes de reposición
INSERT INTO rol_permisos (rol_id, permiso_id)
SELECT r.id, p.id
FROM roles r
CROSS JOIN permisos p
WHERE r.nombre = 'Personal de Farmacia'
  AND p.codigo IN ('CONSULTAR', 'CREAR_EDITAR', 'MOVER_STOCK')
ON CONFLICT DO NOTHING;

-- Enfermería de Sector: consumos (egresos) y solicitud de reposición de su sector asignado
INSERT INTO rol_permisos (rol_id, permiso_id)
SELECT r.id, p.id
FROM roles r
CROSS JOIN permisos p
WHERE r.nombre = 'Enfermería de Sector'
  AND p.codigo IN ('CONSULTAR', 'MOVER_STOCK', 'SOLICITAR_REPOSICION')
ON CONFLICT DO NOTHING;


-- 7.6 Categorías base de ejemplo
INSERT INTO categorias_producto (nombre, descripcion) VALUES
    ('Analgésicos y Antiinflamatorios', 'Medicamentos para manejo del dolor e inflamación'),
    ('Antibióticos',                    'Antimicrobianos de uso clínico e intrahospitalario'),
    ('Soluciones Parenterales',         'Sueros y soluciones de hidratación intravenosa'),
    ('Material Descartable',            'Jeringas, agujas, gasas, guantes y descartables médicos')
ON CONFLICT (nombre) DO NOTHING;
COMMIT;