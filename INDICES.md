# Indices y planes de consulta

SQLite 3.53.1. Comparacion sobre clinica.db.

Los planes muestran la estrategia elegida, no miden velocidad. Con tan pocas filas no se afirma una mejora temporal significativa. Los indices requieren espacio y trabajo adicional al modificar datos.

Ya existian indices por equipo/fecha y restricciones UNIQUE que indexan los codigos. No se duplicaron. El nuevo indice de lecturas ordena por tiempo y parametro dentro de un ciclo, mientras el UNIQUE existente prioriza parametro y luego tiempo.

El indice parcial contiene solo ordenes pendientes/en_curso con fecha programada. Sin programacion no se puede afirmar que una orden esta vencida. Fecha de corte del ejemplo: 2026-10-20 12:00:00.

## Historial por equipo

```sql
SELECT codigo,tipo,estado,apertura,cierre FROM ordenes_mantenimiento WHERE equipo_id=(SELECT id FROM equipos WHERE codigo_inventario='EST-003') ORDER BY apertura;
```

Antes:
```text
SCAN ordenes_mantenimiento
SCALAR SUBQUERY 1
SEARCH equipos USING COVERING INDEX sqlite_autoindex_equipos_1 (codigo_inventario=?)
USE TEMP B-TREE FOR ORDER BY
```

Despues:
```text
SEARCH ordenes_mantenimiento USING INDEX ordenes_equipo_apertura (equipo_id=?)
SCALAR SUBQUERY 1
SEARCH equipos USING COVERING INDEX sqlite_autoindex_equipos_1 (codigo_inventario=?)
```

## Pendientes vencidos

```sql
SELECT codigo,equipo_id,estado,fecha_programada FROM ordenes_mantenimiento WHERE estado IN ('pendiente','en_curso') AND fecha_programada IS NOT NULL AND fecha_programada<'2026-10-20 12:00:00' ORDER BY fecha_programada;
```

Antes:
```text
SCAN ordenes_mantenimiento
USE TEMP B-TREE FOR ORDER BY
```

Despues:
```text
SEARCH ordenes_mantenimiento USING INDEX ordenes_abiertas_programadas (fecha_programada>? AND fecha_programada<?)
```

## Lecturas por tiempo

```sql
SELECT m.momento,p.nombre,m.valor,p.unidad FROM mediciones_ciclo m JOIN parametros p ON p.id=m.parametro_id WHERE m.ciclo_id=(SELECT id FROM ciclos_esterilizacion WHERE codigo='CIC-004') ORDER BY m.momento,m.parametro_id;
```

Antes:
```text
SEARCH m USING INDEX sqlite_autoindex_mediciones_ciclo_1 (ciclo_id=?)
SCALAR SUBQUERY 1
SEARCH ciclos_esterilizacion USING COVERING INDEX sqlite_autoindex_ciclos_esterilizacion_1 (codigo=?)
SEARCH p USING INTEGER PRIMARY KEY (rowid=?)
USE TEMP B-TREE FOR ORDER BY
```

Despues:
```text
SEARCH m USING INDEX mediciones_ciclo_momento (ciclo_id=?)
SCALAR SUBQUERY 1
SEARCH ciclos_esterilizacion USING COVERING INDEX sqlite_autoindex_ciclos_esterilizacion_1 (codigo=?)
SEARCH p USING INTEGER PRIMARY KEY (rowid=?)
```

Fuentes: [EXPLAIN QUERY PLAN](https://www.sqlite.org/eqp.html) e [indices parciales](https://www.sqlite.org/partialindex.html).
