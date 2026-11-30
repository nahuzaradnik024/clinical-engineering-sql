-- Datos completamente ficticios para comprobar el diseño progresivo.
-- Cargar una sola vez, después de schema.sql.
PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;

INSERT INTO sectores (codigo, nombre)
VALUES
    ('UTI', 'Unidad de Terapia Intensiva'),
    ('QUI', 'Quirófano'),
    ('EST', 'Central de Esterilización'),
    ('URG', 'Guardia y Emergencias'),
    ('INT', 'Internación General'),
    ('NEO', 'Neonatología'),
    ('IMG', 'Diagnóstico por Imágenes'),
    ('LAB', 'Laboratorio'),
    ('IC', 'Taller de Ingeniería Clínica'),
    ('DEP', 'Depósito de Equipos');

INSERT INTO modelos_equipo (id, fabricante, modelo, tipo_equipo)
VALUES (1, 'Fabricante Alfa', 'V100', 'Esterilizador de vapor');

-- Dos unidades distintas comparten el modelo 1.
INSERT INTO equipos (
    codigo_inventario, modelo_id, numero_serie, fecha_alta
)
VALUES
    ('EST-001', 1, 'ABC123', '2026-01-10'),
    ('EST-002', 1, 'ABC456', '2026-02-15');

-- Historial ficticio: EST-001 estuvo en depósito y pasó a esterilización.
INSERT INTO ubicaciones_equipo (equipo_id, sector_id, desde, hasta)
VALUES (
    (SELECT id FROM equipos WHERE codigo_inventario = 'EST-001'),
    (SELECT id FROM sectores WHERE codigo = 'DEP'),
    '2026-01-10 09:00:00',
    '2026-01-12 10:00:00'
);

INSERT INTO ubicaciones_equipo (equipo_id, sector_id, desde)
VALUES
    (
        (SELECT id FROM equipos WHERE codigo_inventario = 'EST-001'),
        (SELECT id FROM sectores WHERE codigo = 'EST'),
        '2026-01-12 10:00:00'
    ),
    (
        (SELECT id FROM equipos WHERE codigo_inventario = 'EST-002'),
        (SELECT id FROM sectores WHERE codigo = 'EST'),
        '2026-02-15 09:00:00'
    );

-- Personal y órdenes ficticias; no constituyen procedimientos técnicos.
INSERT INTO responsables (codigo, nombre, especialidad)
VALUES
    ('TEC-001', 'Ana Pérez', 'Equipamiento de esterilización'),
    ('TEC-002', 'Luis Gómez', 'Electromedicina');

INSERT INTO ordenes_mantenimiento (
    codigo, equipo_id, responsable_id, tipo, estado,
    apertura, fecha_programada, cierre, descripcion, resultado
)
VALUES (
    'OM-001',
    (SELECT id FROM equipos WHERE codigo_inventario = 'EST-001'),
    (SELECT id FROM responsables WHERE codigo = 'TEC-001'),
    'preventivo', 'cerrada',
    '2026-03-01 09:00:00', '2026-03-05 09:00:00', '2026-03-05 11:00:00',
    'Revisión preventiva programada del equipo.',
    'Intervención preventiva registrada en este ejemplo ficticio.'
);

-- Sin responsable ni fecha de cierre mientras espera asignación.
INSERT INTO ordenes_mantenimiento (
    codigo, equipo_id, tipo, apertura, descripcion
)
VALUES (
    'OM-002',
    (SELECT id FROM equipos WHERE codigo_inventario = 'EST-002'),
    'correctivo', '2026-10-20 08:00:00',
    'Revisar una anomalía informada en el registro de un ciclo.'
);

-- La orden preventiva estuvo abierta varios días, pero el equipo se detuvo 2 horas.
INSERT INTO indisponibilidades (equipo_id, inicio, fin, motivo)
VALUES (
    (SELECT id FROM equipos WHERE codigo_inventario = 'EST-001'),
    '2026-03-05 09:00:00', '2026-03-05 11:00:00',
    'Equipo retirado temporalmente de servicio para mantenimiento preventivo.'
);

-- Ejemplo de equipo que continúa fuera de servicio.
INSERT INTO indisponibilidades (equipo_id, inicio, motivo)
VALUES (
    (SELECT id FROM equipos WHERE codigo_inventario = 'EST-002'),
    '2026-10-20 07:30:00',
    'Equipo fuera de servicio mientras se investiga la anomalía informada.'
);


INSERT INTO esterilizadores (equipo_id,metodo)
SELECT id,'vapor' FROM equipos WHERE codigo_inventario IN ('EST-001','EST-002');

-- Ejemplos de registro, no programas ni duraciones recomendadas de esterilización.
-- Los dos equipos disponibles son de vapor; no se les asignan otros métodos.
INSERT INTO ciclos_esterilizacion (
    codigo, equipo_id, metodo, programa, inicio, fin, estado, observaciones
)
VALUES
    (
        'CIC-001',
        (SELECT id FROM equipos WHERE codigo_inventario = 'EST-001'),
        'vapor', 'Programa ficticio A',
        '2026-10-19 08:00:00', '2026-10-19 09:00:00', 'finalizado',
        'Ejemplo de ejecución finalizada; sin evaluación de eficacia.'
    ),
    (
        'CIC-002',
        (SELECT id FROM equipos WHERE codigo_inventario = 'EST-001'),
        'vapor', 'Programa ficticio A',
        '2026-10-19 10:00:00', '2026-10-19 11:10:00', 'finalizado',
        'Segunda ejecución del mismo equipo.'
    ),
    (
        'CIC-003',
        (SELECT id FROM equipos WHERE codigo_inventario = 'EST-002'),
        'vapor', 'Programa ficticio A',
        '2026-10-20 07:00:00', '2026-10-20 07:30:00', 'interrumpido',
        'Anomalía ficticia; luego se registra la indisponibilidad del equipo.'
    );

-- Unidades canónicas: no mezclar presión absoluta con manométrica.
INSERT INTO parametros (codigo, nombre, unidad)
VALUES
    ('TEMP', 'Temperatura', '°C'),
    ('PRES_ABS', 'Presión absoluta', 'kPa'),
    ('HR', 'Humedad relativa', '%');


-- Parámetros habilitados en este prototipo; no son requisitos de un protocolo.
INSERT INTO parametros_metodo (metodo,parametro_id)
SELECT 'vapor',id FROM parametros WHERE codigo IN ('TEMP','PRES_ABS');
INSERT INTO parametros_metodo (metodo,parametro_id)
SELECT 'oxido_etileno',id FROM parametros WHERE codigo IN ('TEMP','PRES_ABS','HR');
INSERT INTO parametros_metodo (metodo,parametro_id)
SELECT 'calor_seco',id FROM parametros WHERE codigo='TEMP';

-- Lecturas ficticias para probar relaciones; no describen un proceso validado.
-- Una lectura ausente se representa sin fila, no con un cero inventado.
WITH lecturas (ciclo, parametro, momento, valor) AS (
    VALUES
        ('CIC-001', 'TEMP', '2026-10-19 08:00:00', 25.0),
        ('CIC-001', 'TEMP', '2026-10-19 08:05:00', 80.0),
        ('CIC-001', 'TEMP', '2026-10-19 08:10:00', 120.0),
        ('CIC-001', 'PRES_ABS', '2026-10-19 08:00:00', 101.0),
        ('CIC-001', 'PRES_ABS', '2026-10-19 08:10:00', 200.0),
        ('CIC-002', 'TEMP', '2026-10-19 10:00:00', 24.0),
        ('CIC-003', 'TEMP', '2026-10-20 07:00:00', 25.0),
        ('CIC-003', 'TEMP', '2026-10-20 07:10:00', 70.0)
)
INSERT INTO mediciones_ciclo (ciclo_id, parametro_id, momento, valor)
SELECT ciclos_esterilizacion.id, parametros.id, lecturas.momento, lecturas.valor
FROM lecturas
JOIN ciclos_esterilizacion ON ciclos_esterilizacion.codigo = lecturas.ciclo
JOIN parametros ON parametros.codigo = lecturas.parametro;

-- Ampliación de datos ficticios. Se carga después de los ejemplos iniciales.
-- No contiene consignas ni condiciones de aceptación de procesos reales.
INSERT INTO modelos_equipo (fabricante, modelo, tipo_equipo) VALUES
('Fabricante Beta', 'OE-Demo', 'Esterilizador de óxido de etileno'),
('Fabricante Gamma', 'CS-Demo', 'Esterilizador de calor seco');

INSERT INTO equipos (codigo_inventario, modelo_id, numero_serie, fecha_alta)
SELECT 'EST-003', id, 'OE-003', '2026-04-01' FROM modelos_equipo
WHERE fabricante = 'Fabricante Beta' AND modelo = 'OE-Demo';
INSERT INTO equipos (codigo_inventario, modelo_id, numero_serie, fecha_alta)
SELECT 'EST-004', id, 'CS-004', '2026-04-01' FROM modelos_equipo
WHERE fabricante = 'Fabricante Gamma' AND modelo = 'CS-Demo';

INSERT INTO esterilizadores (equipo_id, metodo)
SELECT id, CASE codigo_inventario
    WHEN 'EST-003' THEN 'oxido_etileno' ELSE 'calor_seco' END
FROM equipos WHERE codigo_inventario IN ('EST-003', 'EST-004');

INSERT INTO ubicaciones_equipo (equipo_id, sector_id, desde)
SELECT equipos.id, sectores.id, '2026-04-01 09:00:00'
FROM equipos CROSS JOIN sectores
WHERE equipos.codigo_inventario IN ('EST-003', 'EST-004') AND sectores.codigo = 'EST';

-- Tiempos ilustrativos; no describen un protocolo operativo.
WITH ejemplos(codigo, equipo, metodo, inicio, fin) AS (
VALUES
('CIC-004', 'EST-003', 'oxido_etileno', '2026-10-18 08:00:00', '2026-10-18 16:00:00'),
('CIC-005', 'EST-003', 'oxido_etileno', '2026-10-19 08:00:00', '2026-10-19 16:30:00'),
('CIC-006', 'EST-004', 'calor_seco', '2026-10-18 09:00:00', '2026-10-18 12:00:00'),
('CIC-007', 'EST-004', 'calor_seco', '2026-10-19 09:00:00', '2026-10-19 12:15:00')
)
INSERT INTO ciclos_esterilizacion (codigo,equipo_id,metodo,programa,inicio,fin,estado,observaciones)
SELECT ejemplos.codigo, equipos.id, ejemplos.metodo, 'Demostración sintética',
       ejemplos.inicio, ejemplos.fin, 'finalizado', 'Datos simulados; sin evaluación de eficacia.'
FROM ejemplos JOIN equipos ON equipos.codigo_inventario = ejemplos.equipo;

WITH lecturas(ciclo,parametro,momento,valor) AS (
VALUES
('CIC-004','TEMP','2026-10-18 08:00:00',24.0),
('CIC-004','TEMP','2026-10-18 08:05:00',28.0),
('CIC-004','HR','2026-10-18 08:00:00',40.0),
('CIC-004','HR','2026-10-18 08:05:00',43.0),
('CIC-004','PRES_ABS','2026-10-18 08:00:00',101.0),
('CIC-005','TEMP','2026-10-19 08:00:00',25.0),
('CIC-005','TEMP','2026-10-19 08:05:00',29.0),
('CIC-005','HR','2026-10-19 08:00:00',42.0),
('CIC-005','HR','2026-10-19 08:05:00',44.0),
('CIC-006','TEMP','2026-10-18 09:00:00',23.0),
('CIC-006','TEMP','2026-10-18 09:05:00',45.0),
('CIC-007','TEMP','2026-10-19 09:00:00',24.0),
('CIC-007','TEMP','2026-10-19 09:05:00',47.0)
)
INSERT INTO mediciones_ciclo(ciclo_id,parametro_id,momento,valor)
SELECT c.id,p.id,l.momento,l.valor FROM lecturas l
JOIN ciclos_esterilizacion c ON c.codigo=l.ciclo
JOIN parametros p ON p.codigo=l.parametro;

-- Mantenimiento e indisponibilidad también quedan representados en ambos métodos.
INSERT INTO ordenes_mantenimiento
(codigo,equipo_id,responsable_id,tipo,estado,apertura,fecha_programada,cierre,descripcion,resultado)
SELECT 'OM-003',e.id,r.id,'preventivo','cerrada','2026-10-10 09:00:00',
'2026-10-12 09:00:00','2026-10-12 10:00:00','Revisión ficticia de equipo de óxido.',
'Revisión registrada en el ejemplo.'
FROM equipos e CROSS JOIN responsables r
WHERE e.codigo_inventario='EST-003' AND r.codigo='TEC-001';

INSERT INTO ordenes_mantenimiento
(codigo,equipo_id,responsable_id,tipo,apertura,fecha_programada,descripcion)
SELECT 'OM-004',e.id,r.id,'preventivo','2026-10-10 09:00:00',
'2026-10-15 09:00:00','Revisión ficticia pendiente de equipo de calor seco.'
FROM equipos e CROSS JOIN responsables r
WHERE e.codigo_inventario='EST-004' AND r.codigo='TEC-002';

INSERT INTO indisponibilidades(equipo_id,inicio,fin,motivo)
SELECT id,'2026-10-12 09:00:00','2026-10-12 10:00:00','Revisión ficticia.'
FROM equipos WHERE codigo_inventario='EST-003';
INSERT INTO indisponibilidades(equipo_id,inicio,fin,motivo)
SELECT id,'2026-10-13 09:00:00','2026-10-13 09:30:00','Inspección ficticia.'
FROM equipos WHERE codigo_inventario='EST-004';

COMMIT;
