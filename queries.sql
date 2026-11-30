-- Mostrar cada equipo junto con la información de su modelo.
-- Incluye consultas y operaciones con INSERT, UPDATE y DELETE.
-- Las demostraciones terminan en ROLLBACK y usan el dataset ficticio incluido.
-- Ejecutar sobre una copia de practica, con foreign_keys activado.
PRAGMA foreign_keys = ON;
SELECT
    equipos.codigo_inventario,
    equipos.numero_serie,
    modelos_equipo.fabricante,
    modelos_equipo.modelo,
    modelos_equipo.tipo_equipo
FROM equipos
JOIN modelos_equipo ON equipos.modelo_id = modelos_equipo.id
ORDER BY equipos.codigo_inventario;

-- Consultar las áreas disponibles para ubicar equipos.
SELECT id, codigo, nombre
FROM sectores
ORDER BY nombre;

-- Comparar cantidad y duración de ciclos por método y estado.
-- Las duraciones abiertas permanecen NULL y no se incluyen en el promedio.
SELECT metodo, estado, COUNT(*) AS cantidad,
       ROUND(AVG((julianday(fin)-julianday(inicio))*1440),2) AS promedio_minutos
FROM ciclos_esterilizacion
GROUP BY metodo, estado
ORDER BY metodo, estado;

-- Resumen de muestras registradas, sin validación de eficacia del proceso.
SELECT c.codigo AS ciclo, c.metodo, p.nombre AS parametro, p.unidad,
       COUNT(*) AS lecturas, MIN(m.valor) AS minimo, MAX(m.valor) AS maximo
FROM mediciones_ciclo m
JOIN ciclos_esterilizacion c ON c.id=m.ciclo_id
JOIN parametros p ON p.id=m.parametro_id
GROUP BY c.id,p.id
ORDER BY c.codigo,p.codigo;

-- Leer la evolución de los parámetros de cada ciclo con sus unidades.
SELECT ciclos_esterilizacion.codigo AS ciclo,
       equipos.codigo_inventario AS equipo,
       mediciones_ciclo.momento,
       parametros.nombre AS parametro,
       mediciones_ciclo.valor,
       parametros.unidad
FROM mediciones_ciclo
JOIN ciclos_esterilizacion ON mediciones_ciclo.ciclo_id = ciclos_esterilizacion.id
JOIN equipos ON ciclos_esterilizacion.equipo_id = equipos.id
JOIN parametros ON mediciones_ciclo.parametro_id = parametros.id
ORDER BY ciclos_esterilizacion.codigo, mediciones_ciclo.momento, parametros.codigo;

-- Relacionar cada ciclo con su equipo físico y modelo comercial.
-- La duración es calculada para no duplicarla y desincronizarla con las fechas.
SELECT ciclos_esterilizacion.codigo AS ciclo,
       equipos.codigo_inventario AS equipo,
       modelos_equipo.modelo,
       ciclos_esterilizacion.metodo,
       ciclos_esterilizacion.estado,
       ROUND(
           (julianday(ciclos_esterilizacion.fin)
            - julianday(ciclos_esterilizacion.inicio)) * 1440,
           2
       ) AS duracion_minutos
FROM ciclos_esterilizacion
JOIN equipos ON ciclos_esterilizacion.equipo_id = equipos.id
JOIN modelos_equipo ON equipos.modelo_id = modelos_equipo.id
ORDER BY ciclos_esterilizacion.inicio, ciclos_esterilizacion.id;

-- Reconstruir el historial de ubicación de cada equipo.
SELECT equipos.codigo_inventario, sectores.nombre,
       ubicaciones_equipo.desde, ubicaciones_equipo.hasta
FROM ubicaciones_equipo
JOIN equipos ON ubicaciones_equipo.equipo_id = equipos.id
JOIN sectores ON ubicaciones_equipo.sector_id = sectores.id
ORDER BY equipos.codigo_inventario, ubicaciones_equipo.desde;

-- Consultar la ubicación abierta de cada equipo que tiene una asignación.
SELECT equipos.codigo_inventario, sectores.nombre
FROM ubicaciones_equipo
JOIN equipos ON ubicaciones_equipo.equipo_id = equipos.id
JOIN sectores ON ubicaciones_equipo.sector_id = sectores.id
WHERE ubicaciones_equipo.hasta IS NULL
ORDER BY equipos.codigo_inventario;

-- Historial de órdenes. LEFT JOIN conserva las que aún no tienen responsable.
SELECT ordenes_mantenimiento.codigo AS orden,
       equipos.codigo_inventario AS equipo,
       ordenes_mantenimiento.tipo,
       ordenes_mantenimiento.estado,
       responsables.nombre AS responsable,
       ordenes_mantenimiento.apertura,
       ordenes_mantenimiento.cierre
FROM ordenes_mantenimiento
JOIN equipos ON ordenes_mantenimiento.equipo_id = equipos.id
LEFT JOIN responsables ON ordenes_mantenimiento.responsable_id = responsables.id
ORDER BY ordenes_mantenimiento.apertura, ordenes_mantenimiento.id;

-- Vencidos a una fecha de corte explícita y reproducible.
-- Una orden sin fecha programada no se considera vencida por falta de información.
SELECT codigo, equipo_id, estado, fecha_programada
FROM ordenes_mantenimiento
WHERE estado IN ('pendiente','en_curso')
  AND fecha_programada IS NOT NULL
  AND fecha_programada < '2026-10-20 12:00:00'
ORDER BY fecha_programada;

-- Historial de mantenimiento de un equipo, aprovechando equipo_id y apertura.
SELECT codigo, tipo, estado, apertura, cierre
FROM ordenes_mantenimiento
WHERE equipo_id = (SELECT id FROM equipos WHERE codigo_inventario='EST-003')
ORDER BY apertura;

-- Lecturas de un ciclo por tiempo, independientemente del parámetro.
SELECT m.momento, p.nombre, m.valor, p.unidad
FROM mediciones_ciclo m
JOIN parametros p ON p.id=m.parametro_id
WHERE m.ciclo_id=(SELECT id FROM ciclos_esterilizacion WHERE codigo='CIC-004')
ORDER BY m.momento,m.parametro_id;

-- Duración de cada período cerrado: julianday expresa la fecha en días.
-- Multiplicamos la diferencia por 24 para obtener horas.
-- Un período abierto conserva NULL: todavía no tiene duración final.
SELECT equipos.codigo_inventario,
       indisponibilidades.inicio, indisponibilidades.fin,
       ROUND(
           (julianday(indisponibilidades.fin) - julianday(indisponibilidades.inicio)) * 24,
           2
       ) AS horas_finales,
       indisponibilidades.motivo
FROM indisponibilidades
JOIN equipos ON indisponibilidades.equipo_id = equipos.id
ORDER BY equipos.codigo_inventario, indisponibilidades.inicio;

-- Equipos con un período fuera de servicio todavía abierto.
SELECT equipos.codigo_inventario, indisponibilidades.inicio, indisponibilidades.motivo
FROM indisponibilidades
JOIN equipos ON indisponibilidades.equipo_id = equipos.id
WHERE indisponibilidades.fin IS NULL
ORDER BY equipos.codigo_inventario;

-- Órdenes pendientes o en curso, incluidas las que no tienen asignación.
SELECT ordenes_mantenimiento.codigo AS orden,
       equipos.codigo_inventario AS equipo,
       ordenes_mantenimiento.estado,
       responsables.nombre AS responsable
FROM ordenes_mantenimiento
JOIN equipos ON ordenes_mantenimiento.equipo_id = equipos.id
LEFT JOIN responsables ON ordenes_mantenimiento.responsable_id = responsables.id
WHERE ordenes_mantenimiento.estado IN ('pendiente', 'en_curso')
ORDER BY ordenes_mantenimiento.apertura, ordenes_mantenimiento.id;

-- OPERACIONES INTEGRADAS
-- Son ejemplos completos para la entrega; las copias didacticas siguen en operaciones/.

-- Archivo de origen: 01_trasladar_equipo.sql
-- DEMOSTRACIÓN: trasladar EST-003 al taller, conservando el historial.
-- Ejecutar este archivo completo. ROLLBACK final deshace el ejemplo.
-- Solo para aplicar un traslado real: ajustar datos y cambiar el último ROLLBACK
-- por COMMIT. Ante cualquier error inesperado, ejecutar ROLLBACK y detenerse.
PRAGMA foreign_keys = ON;
BEGIN IMMEDIATE;

CREATE TEMP TABLE traslado (
    equipo TEXT, destino TEXT, momento TEXT
);
INSERT INTO traslado VALUES ('EST-003','IC','2026-10-20 10:00:00');
CREATE TEMP TABLE control_traslado (valido INTEGER CHECK(valido=1));

-- Debe existir equipo, sector y una ubicación actual anterior al traslado.
-- No se permite "trasladar" al mismo sector ni durante un ciclo.
INSERT OR ROLLBACK INTO control_traslado
SELECT EXISTS (
    SELECT 1 FROM traslado t
    JOIN equipos e ON e.codigo_inventario=t.equipo
    JOIN sectores s ON s.codigo=t.destino
    JOIN ubicaciones_equipo u ON u.equipo_id=e.id AND u.hasta IS NULL
    WHERE u.desde<t.momento AND u.sector_id<>s.id
      AND NOT EXISTS (
        SELECT 1 FROM ciclos_esterilizacion c WHERE c.equipo_id=e.id
        AND c.inicio<=t.momento AND (c.fin IS NULL OR c.fin>t.momento)
      )
);

UPDATE ubicaciones_equipo
SET hasta=(SELECT momento FROM traslado)
WHERE equipo_id=(SELECT id FROM equipos WHERE codigo_inventario=(SELECT equipo FROM traslado))
  AND hasta IS NULL;
INSERT OR ROLLBACK INTO control_traslado VALUES (changes()=1);

INSERT INTO ubicaciones_equipo(equipo_id,sector_id,desde)
SELECT e.id,s.id,t.momento FROM traslado t
JOIN equipos e ON e.codigo_inventario=t.equipo
JOIN sectores s ON s.codigo=t.destino;
INSERT OR ROLLBACK INTO control_traslado VALUES (changes()=1);

SELECT e.codigo_inventario,s.nombre,u.desde,u.hasta
FROM ubicaciones_equipo u
JOIN equipos e ON e.id=u.equipo_id
JOIN sectores s ON s.id=u.sector_id
WHERE e.codigo_inventario=(SELECT equipo FROM traslado)
ORDER BY u.desde;

DROP TABLE control_traslado;
DROP TABLE traslado;
ROLLBACK;


-- Archivo de origen: 02_asignar_orden.sql
-- DEMOSTRACIÓN: asignar una orden pendiente y sin responsable.
-- ROLLBACK final deshace el ejemplo. Revisar antes de sustituirlo por COMMIT.
-- Ante cualquier error inesperado, ejecutar ROLLBACK y detenerse.
PRAGMA foreign_keys = ON;
BEGIN IMMEDIATE;
CREATE TEMP TABLE asignacion (orden TEXT, tecnico TEXT);
INSERT INTO asignacion VALUES ('OM-002','TEC-002');
CREATE TEMP TABLE control_asignacion (valido INTEGER CHECK(valido=1));

INSERT OR ROLLBACK INTO control_asignacion
SELECT EXISTS (
    SELECT 1 FROM asignacion a
    JOIN ordenes_mantenimiento o ON o.codigo=a.orden
    JOIN responsables r ON r.codigo=a.tecnico
    WHERE o.estado='pendiente' AND o.responsable_id IS NULL
);

UPDATE ordenes_mantenimiento
SET responsable_id=(SELECT id FROM responsables WHERE codigo=(SELECT tecnico FROM asignacion)),
    estado='en_curso'
WHERE codigo=(SELECT orden FROM asignacion)
  AND estado='pendiente' AND responsable_id IS NULL;
INSERT OR ROLLBACK INTO control_asignacion VALUES (changes()=1);

SELECT o.codigo,o.estado,r.nombre
FROM ordenes_mantenimiento o JOIN responsables r ON r.id=o.responsable_id
WHERE o.codigo=(SELECT orden FROM asignacion);

DROP TABLE control_asignacion;
DROP TABLE asignacion;
ROLLBACK;


-- Archivo de origen: 03_cerrar_orden.sql
-- DEMOSTRACIÓN independiente: cerrar OM-004, que ya tiene responsable.
-- El cierre de la orden no cierra automáticamente una indisponibilidad.
-- ROLLBACK final deshace el ejemplo. Revisar antes de sustituirlo por COMMIT.
-- Ante cualquier error inesperado, ejecutar ROLLBACK y detenerse.
PRAGMA foreign_keys = ON;
BEGIN IMMEDIATE;
CREATE TEMP TABLE cierre_orden (orden TEXT, momento TEXT, resultado TEXT);
INSERT INTO cierre_orden VALUES
('OM-004','2026-10-20 11:00:00','Revisión ficticia completada y documentada.');
CREATE TEMP TABLE control_cierre (valido INTEGER CHECK(valido=1));

INSERT OR ROLLBACK INTO control_cierre
SELECT EXISTS (
    SELECT 1 FROM cierre_orden x JOIN ordenes_mantenimiento o ON o.codigo=x.orden
    WHERE o.estado IN ('pendiente','en_curso') AND o.responsable_id IS NOT NULL
      AND x.momento>=o.apertura
      AND strftime('%Y-%m-%d %H:%M:%S',x.momento,'+0 days')=x.momento
      AND length(trim(x.resultado))>0
);

UPDATE ordenes_mantenimiento
SET estado='cerrada',cierre=(SELECT momento FROM cierre_orden),
    resultado=(SELECT resultado FROM cierre_orden)
WHERE codigo=(SELECT orden FROM cierre_orden)
  AND estado IN ('pendiente','en_curso') AND responsable_id IS NOT NULL;
INSERT OR ROLLBACK INTO control_cierre VALUES (changes()=1);

SELECT codigo,estado,cierre,resultado
FROM ordenes_mantenimiento WHERE codigo=(SELECT orden FROM cierre_orden);

DROP TABLE control_cierre;
DROP TABLE cierre_orden;
ROLLBACK;


-- DELETE justificado: retirar un sector de prueba que nunca se utilizo.
-- No se borran equipos ni historiales. La demostracion completa se revierte.
BEGIN IMMEDIATE;
INSERT INTO sectores (codigo,nombre)
VALUES ('DEMO-ELIMINAR','Sector temporal para demostrar DELETE');
DELETE FROM sectores
WHERE codigo='DEMO-ELIMINAR'
  AND NOT EXISTS (
      SELECT 1 FROM ubicaciones_equipo u WHERE u.sector_id=sectores.id
  );
SELECT changes() AS sectores_de_prueba_eliminados;
ROLLBACK;
