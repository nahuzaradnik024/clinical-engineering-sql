# Base ficticia de ingeniería clínica

Desarrollé este proyecto de portfolio para **CS50 SQL**. Modela el inventario
de equipamiento médico, su mantenimiento y ciclos de esterilización con SQLite.
Todos los datos son sintéticos; el proyecto no representa protocolos ni
condiciones de aceptación de esterilización.

Mi objetivo fue diseñar una base relacional que proteja relaciones y fechas
incompatibles mediante claves foráneas, restricciones y triggers. Incluí
consultas de análisis, operaciones transaccionales y pruebas automatizadas de
integridad.

![Diagrama de relaciones del modelo](diagrama-relaciones.svg)

## Aspectos destacados

- 12 tablas para equipos, sectores, órdenes, ubicaciones, indisponibilidades y
  ciclos de esterilización.
- Validación temporal para impedir solapamientos, ciclos durante una
  indisponibilidad y lecturas fuera de su ciclo.
- Índices documentados y operaciones habituales protegidas por transacciones.
- Pruebas que reconstruyen la base en memoria y comprueban casos válidos e
  inválidos.

## Ejecución rápida

Requiere Python 3 (solo biblioteca estándar). Para ejecutar las pruebas:

```text
python verificar_base.py
```

La prueba crea una base temporal en memoria, carga el esquema y los datos de
ejemplo, y no modifica archivos locales. Para explorar el proyecto con SQLite:

```text
sqlite3 clinica_nueva.db
.read schema.sql
.read datos_ejemplo.sql
.read queries.sql
```

## Contenido

| Recurso | Propósito |
|---|---|
| `schema.sql` | Tablas, índices, restricciones y triggers. |
| `datos_ejemplo.sql` | Datos ficticios para vapor, óxido de etileno y calor seco. |
| `queries.sql` | Consultas y demostraciones de INSERT, UPDATE y DELETE con ROLLBACK. |
| `operaciones/` | Ejemplos transaccionales de traslado, asignación y cierre de órdenes. |
| `verificar_base.py` | Pruebas de integridad en memoria. |
| `DESIGN.md` | Decisiones de diseño, relaciones y límites del modelo. |
| `DIAGRAMA.md` y `diagrama-relaciones.svg` | Documentación y diagrama de relaciones. |
| `INDICES.md` | Justificación y planes de consulta de los índices. |
| `docs/` | Historial de alcance y guía breve para explicar los triggers. |

## Estado del modelo

El dataset incluye 4 equipos, 7 ciclos y 21 lecturas. Los intervalos se modelan
como `[inicio, fin)`: dos períodos contiguos son válidos, pero no pueden ocupar
el mismo instante. Las lecturas no describen curvas completas ni prueban la
eficacia de un proceso. El modelo tampoco incluye pacientes, material procesado,
criterios de liberación ni validación de rangos clínicos.

Los archivos generados localmente, respaldos y materiales de grabación no se
versionan. Cada conexión SQLite debe activar `PRAGMA foreign_keys = ON`.
