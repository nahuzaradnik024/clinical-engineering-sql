# Design Document

## Ingeniería clínica: equipamiento, mantenimiento y ciclos de esterilización

By **Nahuel Zaradnik**

GitHub: `nahuzaradnik024` · edX: `walter_zaradnik` · Córdoba, Argentina

Video overview: **Agregar aquí el enlace del video**

## Scope

Esta base de datos SQLite organiza el equipamiento de una institución de salud ficticia desde la perspectiva de Ingeniería Clínica. Su propósito es responder qué equipos existen, dónde se encuentran, por qué sectores pasaron, qué mantenimiento recibieron y durante qué períodos estuvieron fuera de servicio. Para los esterilizadores incorpora además ejecuciones de ciclos y lecturas de parámetros a lo largo del tiempo. Estas preguntas relacionan el inventario con la actividad del equipo, sin convertir el proyecto en un sistema hospitalario completo.

El alcance comprende una institución con varios sectores, modelos comerciales, unidades físicas, responsables técnicos, órdenes, ubicaciones históricas e indisponibilidades. La especialización de esterilización contempla vapor, óxido de etileno y calor seco. Cada equipo de esa especialidad tiene un único método y se supone que ejecuta un solo ciclo a la vez. Los registros de temperatura, presión absoluta y humedad relativa usan unidades canónicas, y su compatibilidad se configura por método.

Quedan fuera pacientes, camas, ocupación de UTI, medicamentos, compras, facturación, instrumental procesado, trazabilidad de cargas y decisiones clínicas. Tampoco se evalúa si un ciclo produjo esterilidad. Un ciclo finalizado indica que terminó la ejecución registrada. El proyecto almacena información técnica, pero no implementa un sistema validado para controlar equipos ni autorizar su uso.

SQLite permite conservar la base en un archivo, reconstruirla mediante SQL y consultarla posteriormente desde Python. Esa futura etapa analítica motivó conservar eventos y fechas, pero no forma parte de esta entrega. El ejemplo contiene tres modelos, cuatro equipos, diez sectores, dos responsables, cuatro órdenes, cuatro indisponibilidades, siete ciclos y veintiuna mediciones.

## Functional Requirements

Una persona del área técnica debe poder registrar modelos y equipos, consultar su ubicación actual y reconstruir sus traslados. Un traslado cierra la permanencia anterior y abre la siguiente dentro de una transacción. Se conserva así el historial en lugar de reemplazar un único campo de ubicación.

La base permite abrir órdenes preventivas o correctivas, dejarlas pendientes de asignación, asignar un responsable principal y cerrarlas con fecha y resultado. Puede consultarse el historial por equipo y distinguir órdenes vencidas mediante una fecha de corte explícita. Una orden sin programación no se clasifica como vencida: no existe información suficiente para esa conclusión.

También pueden registrarse períodos fuera de servicio y calcularse sus duraciones cuando terminan. Estos intervalos son independientes de las órdenes: una solicitud puede permanecer abierta durante varios días aunque la detención dure solamente dos horas. El cierre administrativo de una orden no debe devolver automáticamente el equipo a servicio.

Para esterilización se registran ciclos, método, programa, estado y observaciones. Cada ciclo puede tener varias mediciones del mismo parámetro en momentos diferentes. Se consultan lecturas con sus unidades, duración de ejecuciones y resúmenes por método. Estos resúmenes describen las muestras almacenadas; no son promedios ponderados por tiempo ni curvas completas cuando faltan lecturas.

Las consultas y operaciones están comentadas en `queries.sql`. Sus códigos corresponden al conjunto de datos ficticios usado en la demostración; deben adaptarse para trabajar con otros registros. Las demostraciones de traslado, asignación, cierre y eliminación de un catálogo sin uso terminan en `ROLLBACK`, para poder ejecutarlas sobre los ejemplos sin alterar los registros permanentes. Para una operación real habría que revisar sus argumentos y confirmar la transacción. La interfaz gráfica, autenticación, captura directa de sensores y notificaciones automáticas están fuera de alcance.

## Representation

### Entities

La estructura contiene doce tablas persistentes. Las tablas temporales de las demostraciones solo ayudan a validar argumentos y no representan entidades del dominio.

| Entidad | Atributos principales y decisión de diseño |
|---|---|
| `modelos_equipo` | Fabricante, modelo y tipo. La combinación fabricante/modelo es única para evitar duplicar el catálogo. |
| `equipos` | Código de inventario único, referencia al modelo, serie y fechas de alta/baja. Distingue una unidad física de su diseño comercial. |
| `sectores` | Código único y nombre del área. No representa salas individuales ni camas. |
| `ubicaciones_equipo` | Equipo, sector, desde y hasta. Cada fila es una permanencia histórica. |
| `responsables` | Código único, nombre y especialidad opcional. Representa al responsable principal de una orden. |
| `ordenes_mantenimiento` | Código, equipo, responsable opcional, tipo, estado, apertura, programación, cierre, descripción y resultado. |
| `indisponibilidades` | Equipo, inicio, fin y motivo. Separa detención del equipo de la gestión de una orden. |
| `esterilizadores` | Identificador del equipo como clave primaria y foránea, más su método. Es una especialización opcional del inventario. |
| `ciclos_esterilizacion` | Código, equipo, método, programa, inicio, fin, estado y observaciones. Representa una ejecución, no una carga de material. |
| `parametros` | Código, nombre y unidad canónica. Evita escribir unidades distintas en cada lectura. |
| `parametros_metodo` | Método y parámetro como clave primaria compuesta. Configura las combinaciones admitidas en este prototipo. |
| `mediciones_ciclo` | Ciclo, parámetro, momento y valor. La combinación ciclo/parámetro/momento es única. |

Los identificadores usan `INTEGER PRIMARY KEY` para establecer referencias compactas y estables. Los códigos legibles son atributos independientes y únicos. El número de serie no se supone globalmente único entre fabricantes y puede faltar. Los textos descriptivos usan `TEXT`; las lecturas usan `REAL`, con comprobaciones que rechazan valores no numéricos y no finitos. No se pretende conservar una precisión metrológica certificada mediante coma flotante.

Las fechas se almacenan como texto ISO: `YYYY-MM-DD` para altas y bajas, y `YYYY-MM-DD HH:MM:SS` para eventos. Se exige formato canónico y fecha válida. Así las comparaciones textuales y las funciones de tiempo de SQLite pueden emplearse de forma coherente. Se supone hora local de una institución; no se realizan conversiones de zona horaria.

`NOT NULL`, `UNIQUE`, `CHECK` y claves foráneas expresan las reglas básicas. Cada conexión debe habilitar `PRAGMA foreign_keys = ON`. Los intervalos deben terminar después de comenzar. Un fin `NULL` representa un período abierto y no una duración de cero. Las órdenes cerradas requieren fecha y resultado no vacío; los ciclos finalizados o interrumpidos requieren fin.

Las reglas entre filas se implementan mediante triggers: impedir intervalos superpuestos de un equipo, ciclos durante indisponibilidades y mediciones fuera de su ciclo. También se protege el historial cuando se modifican fechas o catálogos utilizados. Las ubicaciones, indisponibilidades y ejecuciones deben estar dentro de la vida registrada del equipo. Cambiar alta o baja no puede dejar esos eventos fuera. Las órdenes solo validan el orden de sus propias fechas, una limitación explícita de esta versión.

### Relationships

![Diagrama de entidades y relaciones de Ingeniería Clínica](diagrama-relaciones.png)

En el diagrama, PK identifica claves primarias y FK claves foráneas. `1` significa exactamente uno, `0..1` una referencia opcional y `0..N` cero o varios registros. La clave de `parametros_metodo` combina ambos campos marcados como PK. Las restricciones de unicidad adicionales se detallan en las entidades y en `schema.sql`.

Un modelo tiene muchos equipos y cada equipo pertenece a un modelo. Un equipo tiene muchas permanencias, órdenes, indisponibilidades y ejecuciones. Cada permanencia identifica un sector; cada orden puede identificar un responsable. El vínculo opcional con responsables requiere `LEFT JOIN` en las consultas que deben conservar órdenes todavía sin asignar.

Un equipo puede tener cero o una fila en `esterilizadores`. Los ciclos referencian físicamente a `equipos`, mientras un trigger exige que el equipo figure como esterilizador del método correspondiente. Esta condición no se dibuja como una clave foránea adicional porque no existe tal clave en el esquema.

Cada medición pertenece a un ciclo y a un parámetro. La admisibilidad del par método/parámetro se comprueba mediante triggers contra `parametros_metodo`, incluida la protección de modificaciones posteriores. El diagrama representa relaciones declaradas por FK; las compatibilidades y restricciones temporales requieren además leer las reglas de `schema.sql`.

## Optimizations

Los códigos únicos y las claves compuestas ya generan estructuras de búsqueda en SQLite. No se añadieron índices redundantes sobre esos mismos campos. Los índices parciales de ubicaciones, indisponibilidades y ciclos abiertos garantizan como máximo un registro abierto por equipo. Sus versiones por equipo y fecha apoyan el historial y las comprobaciones de solapamiento.

Se añadieron tres índices para consultas concretas: `ordenes_equipo_apertura` resuelve el historial de mantenimiento por equipo; `ordenes_abiertas_programadas` indexa solo órdenes pendientes o en curso que tienen programación; y `mediciones_ciclo_momento` permite ordenar las lecturas de un ciclo por momento y parámetro. Este último tiene un orden diferente del índice único de mediciones, que prioriza parámetro antes de momento. Cuando varias lecturas comparten hora, el parámetro actúa como desempate estable.

La comparación de planes con `EXPLAIN QUERY PLAN` muestra que las consultas utilizan los índices previstos y mantienen sus resultados. No se afirma una reducción porcentual de tiempo: el conjunto ficticio es demasiado pequeño para una conclusión de rendimiento realista. Cada índice consume espacio y añade trabajo a las escrituras, por lo que deberá reevaluarse con datos representativos. No se crearon vistas porque las consultas actuales siguen siendo comprensibles y no requieren otra capa de abstracción.

## Limitations

El modelo es un prototipo de una institución y no un producto clínico. No incluye permisos, auditoría completa de modificaciones, sincronización de dispositivos ni importación de datos reales. Las pruebas comprueban las reglas y los ejemplos utilizados, pero no cubren todos los escenarios de una institución real.

Se supone un método y una ejecución simultánea por esterilizador. No hay cámaras independientes, fases, configuración versionada del programa, consignas, concentración de gas ni identificación de múltiples sensores. La configuración de parámetros es deliberadamente limitada. Todas las magnitudes deben convertirse a su unidad canónica antes de importarlas. Una lectura ausente no se reemplaza por cero y una temperatura máxima aislada no demuestra un tiempo de exposición.

Los intervalos de actividad se interpretan como `[inicio, fin)`, permitiendo períodos contiguos. Se admite una lectura en el instante exacto de cierre del ciclo. La fecha de baja comienza a medianoche; dar de baja un equipo exige cerrar antes sus intervalos abiertos. No se implementan reservas futuras ni cambios de zona horaria. La política de hora local deberá revisarse si se integran varias instituciones.

No se conserva cada transición de estado de las órdenes ni varios técnicos por intervención. Las órdenes e indisponibilidades no tienen un vínculo explícito, porque una detención puede involucrar varias órdenes o no surgir de una orden. Tampoco se impide toda contradicción operacional posible: por ejemplo, la consistencia entre todos los traslados históricos y las ejecuciones requiere una revisión adicional; la operación de traslado comprueba el instante solicitado.

Se favorece conservar el historial de equipos mediante fecha de baja en lugar de borrarlos. El ejemplo de `DELETE` se limita a un sector sin referencias y se revierte al terminar. No existe un mecanismo general de borrado lógico ni un registro de correcciones. Para convertir esta base en una herramienta real habría que definir esas políticas, validar el modelo con personal técnico y sustituir datos simulados por fuentes documentadas.

## References

- [SQLite: triggers](https://www.sqlite.org/lang_createtrigger.html).
- [SQLite: funciones de fecha y hora](https://www.sqlite.org/lang_datefunc.html).
- [SQLite: planes de consulta](https://www.sqlite.org/eqp.html).
- [SQLite: índices parciales](https://www.sqlite.org/partialindex.html).
