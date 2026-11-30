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
