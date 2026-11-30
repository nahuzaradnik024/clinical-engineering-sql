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
