# Base ficticia de ingeniería clínica

Proyecto de portfolio realizado para **CS50 SQL**. Modela el inventario de
equipamiento médico, su mantenimiento y el registro de ciclos de esterilización
en SQLite. Todos los datos son sintéticos: no representan protocolos ni
condiciones de aceptación de esterilización.

El objetivo fue diseñar una base relacional que no solo guarde datos, sino que
proteja relaciones y fechas incompatibles mediante claves foráneas, restricciones
y triggers. Incluye consultas de análisis, operaciones transaccionales y pruebas
automatizadas de integridad.

![Diagrama de relaciones del modelo](diagrama-relaciones.svg)

## Qué demuestra el proyecto

- Diseño relacional de 12 tablas para equipos, sectores, órdenes, ubicaciones,
  indisponibilidades y ciclos de esterilización.
- Validaciones de integridad temporal: evita solapamientos, ciclos durante
  indisponibilidades y lecturas fuera de un ciclo.
- Consultas SQL, índices justificados y operaciones habituales protegidas por
  transacciones.
- Pruebas reproducibles que reconstruyen la base en memoria y verifican reglas
  válidas e inválidas.

Para la entrega del curso, usar los cuatro archivos de `entrega/`. El enlace del video debe completarse en `entrega/DESIGN.md`. La preparación y los comandos están en `GUIA-VIDEO.md`; `grabacion/` contiene los ejemplos para mostrar. Los demás archivos se conservan como material de desarrollo y respaldo.

## Ejecución rápida

Requisitos: Python 3 (solo biblioteca estándar) y, de forma opcional, la consola
`sqlite3` para explorar la base manualmente.

```text
python verificar_base.py
```

La prueba crea una base temporal en memoria, carga `schema.sql` y
`datos_ejemplo.sql`, y no modifica ningún archivo local.

Para reconstruir y explorar una base desde cero con la consola SQLite:

```text
sqlite3 clinica_nueva.db
.read schema.sql
.read datos_ejemplo.sql
.read queries.sql
```

## Estructura del repositorio

- `schema.sql`: estructura completa, índices y validaciones automáticas.
- `datos_ejemplo.sql`: todos los ejemplos, incluidos vapor, óxido y calor seco.
- `queries.sql`: consultas y ejemplos integrados de INSERT, UPDATE y DELETE con ROLLBACK.
- `DESIGN.md`: documento de diseño con autor, decisiones, diagrama y limitaciones.
- `operaciones/`: traslado, asignación y cierre con transacciones de demostración.
- `DIAGRAMA.md` y `diagrama-relaciones.mmd`: diagrama completo en Mermaid.
- `diagrama-relaciones.png` y `.svg`: imagen incorporada al diseño y versión ampliable.
- `INDICES.md`: justificación y planes antes/después de los índices.
- `verificar_base.py`: pruebas en memoria; no modifica clinica.db.
- `IDEA-Y-ALCANCE.md` y `DISENO-INICIAL.md`: planificación y decisiones.

Los archivos locales generados (`clinica.db`), las copias de respaldo y los
materiales de entrega o grabación se conservan en tu computadora, pero no se
publican para mantener el repositorio enfocado en el código y la documentación
reproducible. Cada conexión SQLite debe activar `PRAGMA foreign_keys = ON`.

## Estado actual

12 tablas: modelos_equipo, equipos, sectores, ubicaciones_equipo, responsables, ordenes_mantenimiento, indisponibilidades, ciclos_esterilizacion, parametros, mediciones_ciclo, esterilizadores y parametros_metodo.

Ejemplos: 3 modelos, 4 equipos, 10 sectores, 5 permanencias, 2 responsables, 4 órdenes, 4 indisponibilidades, 7 ciclos y 21 lecturas.

| Equipo | Método | Ciclos de ejemplo |
|---|---|---|
| EST-001 | Vapor | CIC-001, CIC-002 |
| EST-002 | Vapor | CIC-003, interrumpido |
| EST-003 | Óxido de etileno | CIC-004, CIC-005 |
| EST-004 | Calor seco | CIC-006, CIC-007 |

Las lecturas están dispersas y no describen curvas completas de procesos. El ejemplo de óxido contiene temperatura, humedad relativa y presión absoluta; el de calor seco, temperatura. parametros_metodo configura lo admitido por este prototipo; no enumera todos los parámetros de cada tecnología. No se incluyen consignas, concentraciones de gas, fases, material procesado ni criterios de liberación. Finalizado significa fin de ejecución, no eficacia.

## Reglas implementadas

- Relaciones con claves foráneas y códigos únicos.
- Una lectura por ciclo/parámetro/momento, con valor numérico finito.
- Fechas reales con formato YYYY-MM-DD o YYYY-MM-DD HH:MM:SS.
- Fin posterior al inicio en ubicaciones, indisponibilidades y ciclos.
- Sin solapamientos de ubicaciones, indisponibilidades o ciclos del mismo equipo.
- Sin ciclos durante períodos fuera de servicio, también al modificar registros.
- Lecturas dentro del ciclo, incluso si luego se cambian sus fechas.
- Compatibilidad entre método y esterilizador, y entre método y parámetro. Se protege el catálogo si tiene mediciones asociadas.
- No se permite reinterpretar nombre, código o unidad de un parámetro con lecturas.
- Ubicaciones, indisponibilidades y ciclos dentro de la vida del equipo; tampoco se puede alterar alta/baja invalidando ese historial.
- Órdenes cerradas con fecha y resultado, y programación/cierre no anteriores a la apertura. Pendientes pueden no tener responsable.

Las reglas usan CHECK, UNIQUE, claves foráneas y triggers. Las pruebas incluyen inserciones, modificaciones y eliminaciones inválidas, límites válidos y reconstrucción desde cero.

## Convenciones y límites

- Hora local de la institución ficticia, sin conversión de zona horaria.
- La baja se interpreta como el comienzo del día indicado.
- Intervalos [inicio, fin): períodos contiguos son válidos. Se admite una lectura al instante exacto de fin del ciclo.
- Fin NULL significa intervalo abierto. No se programan ubicaciones futuras.
- Un método y un ciclo simultáneo por esterilizador; no se modelan cámaras independientes.
- Unidades canónicas: convertir unidades de origen antes de importar.
- Una lectura ausente no equivale a cero. Los resúmenes describen solo las muestras registradas.
- La duración de una orden no equivale a horas de trabajo ni a indisponibilidad.
- Sin historial de estados, múltiples técnicos por orden ni vínculo explícito entre órdenes e indisponibilidades.
- Sin validación de rangos clínicos ni eficacia. Revisar la configuración con documentación técnica antes de incorporar equipos reales.
- La integridad temporal de órdenes respecto del alta/baja del equipo no se controla todavía; sí se controla el orden de sus propias fechas.

## Pendiente para entregar

1. Revisar personalmente DESIGN.md y el SQL, y resolver la compatibilidad de la asistencia de IA con la política del curso (ver REVISION-ENTREGA.md).
2. Grabar y publicar el video de hasta tres minutos; colocar su URL en DESIGN.md.
3. Llevar los archivos a CS50, completar formulario y submit50, y comprobar la calificación.

DESIGN.md y el diagrama incorporado ya están preparados. queries.sql contiene
las operaciones de demostración completas. Las demostraciones requieren el dataset
ficticio y terminan en ROLLBACK; no volver a ejecutar el script a ciegas contra
una base que haya evolucionado y tenga otros estados de órdenes o ubicaciones.

Las operaciones habituales están implementadas y probadas en memoria, tanto
confirmándolas como deshaciéndolas. Los archivos de ejemplo terminan en ROLLBACK.
La consulta de vencidos usa una fecha de corte explícita; OM-004 aparece vencida
al 20/10/2026 a las 12:00, mientras OM-002 sin programación no se clasifica como vencida.

Se agregaron índices de historial de órdenes por equipo, órdenes abiertas
programadas y mediciones de un ciclo por tiempo/parámetro. EXPLAIN QUERY PLAN
confirma que las consultas de ejemplo los usan. No se midió una mejora de tiempo
con este dataset pequeño; las vistas no son necesarias para estos ejemplos.

Las pruebas locales pasaron; no se realizó envío ni validación oficial de CS50.
Consigna: https://cs50.harvard.edu/sql/project/
Python analítico, stock y ocupación de camas quedan para ampliaciones futuras.
