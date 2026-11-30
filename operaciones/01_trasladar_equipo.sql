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
