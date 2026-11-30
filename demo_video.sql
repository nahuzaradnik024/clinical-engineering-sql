-- 1. Inventario y ubicación actual: cuatro unidades físicas.
SELECT e.codigo_inventario AS equipo, m.tipo_equipo AS tipo, s.nombre AS sector
FROM equipos e
JOIN modelos_equipo m ON m.id=e.modelo_id
LEFT JOIN ubicaciones_equipo u ON u.equipo_id=e.id AND u.hasta IS NULL
LEFT JOIN sectores s ON s.id=u.sector_id
ORDER BY e.codigo_inventario;

-- 2. Dos métricas diferentes del mismo equipo, mostradas por separado.
-- No se afirma que exista una FK entre orden e indisponibilidad.
SELECT 'Orden OM-001: apertura a cierre' AS concepto,
       ROUND((julianday(cierre)-julianday(apertura))*24,2) AS horas
FROM ordenes_mantenimiento WHERE codigo='OM-001'
UNION ALL
SELECT 'EST-001: período fuera de servicio',
       ROUND((julianday(fin)-julianday(inicio))*24,2)
FROM indisponibilidades
WHERE equipo_id=(SELECT id FROM equipos WHERE codigo_inventario='EST-001');

-- 3. Ejemplo de lecturas de un ciclo de óxido; solo datos simulados.
SELECT c.codigo AS ciclo, e.codigo_inventario AS equipo, m.momento,
       p.nombre AS parametro, m.valor, p.unidad
FROM mediciones_ciclo m
JOIN ciclos_esterilizacion c ON c.id=m.ciclo_id
JOIN equipos e ON e.id=c.equipo_id
JOIN parametros p ON p.id=m.parametro_id
WHERE c.codigo='CIC-004'
ORDER BY m.momento,m.parametro_id;
