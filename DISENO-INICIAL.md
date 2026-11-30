# SQLite: propuesta inicial de diseño

## Cierre documental — 26 de octubre de 2026

La descripción final está en DESIGN.md, con Nahuel Zaradnik como autor indicado,
diagrama PNG/SVG incorporado y fuentes. Las operaciones están integradas en queries.sql.
GUIA-VIDEO.md prepara la presentación; falta grabar el video y completar su URL.
REVISION-ENTREGA.md contrasta los archivos con la consigna y señala que la admisibilidad
académica de la asistencia de IA no está resuelta. No se ha enviado el proyecto.
Las secciones anteriores de planificación se conservan como historial de decisiones.

## Operaciones, índices y diagrama

Ya se implementaron y probaron las operaciones de traslado, asignación y cierre
en operaciones/*.sql. Terminan en ROLLBACK para práctica; no cambian los datos
permanentes. queries.sql agrega vencidos, historial por equipo y lecturas por tiempo.
Tres índices nuevos fueron comprobados mediante EXPLAIN QUERY PLAN; INDICES.md
conserva los planes anteriores y posteriores sin afirmar un porcentaje de mejora.
DIAGRAMA.md y diagrama-relaciones.mmd muestran las 12 tablas y sus FK reales.
Se distinguen las relaciones por FK de las compatibilidades impuestas por triggers.
Estos avances reemplazan los pendientes equivalentes de las notas históricas.

## Actualización: tres métodos y validaciones

Esta sección reemplaza los pendientes de implementación mencionados en las
notas históricas de abajo. La descripción vigente y sus límites están en README.md.

Se agregaron esterilizadores (equipo y método) y parametros_metodo
(parámetros habilitados por método). Hay 12 tablas y ejemplos de vapor,
óxido de etileno y calor seco: 4 equipos, 7 ciclos y 21 mediciones.
Los equipos nuevos tienen ubicación y órdenes de mantenimiento, además de
períodos fuera de servicio separados de sus ciclos.

Se implementaron validaciones de fechas, solapamientos, mediciones dentro del
ciclo, compatibilidad método/equipo/parámetro y protección ante modificaciones
que invaliden datos existentes. Se verificó la reconstrucción y se conservaron
todos los registros anteriores, con un respaldo previo.

La configuración de parámetros es propia del ejemplo, sin rangos de aceptación
ni afirmaciones de eficacia. Se usan intervalos [inicio, fin), admitiendo lecturas
en el instante de fin. Se registra un método por equipo. Falta preparar las
operaciones habituales, DESIGN.md, diagrama y entrega oficial.

Fecha: 13 de octubre de 2026.
Estado: diseño en desarrollo. Implementadas 10 tablas: modelos_equipo, equipos, sectores, ubicaciones_equipo, responsables, ordenes_mantenimiento, indisponibilidades, ciclos_esterilizacion, parametros y mediciones_ciclo.

## Mediciones: alcance confirmado e implementado

El usuario eligió una lectura por parámetro y momento dentro de cada ciclo,
sin distinguir sensores por ahora. UNIQUE(ciclo_id, parametro_id, momento)
impide duplicar esa combinación. Un mismo parámetro puede medirse muchas veces
a lo largo del ciclo, y distintos parámetros pueden registrarse simultáneamente.

parametros guarda código, nombre y unidad canónica. mediciones_ciclo guarda
ciclo, parámetro, momento y valor numérico. Se cargaron tres parámetros y ocho
lecturas ficticias. Solo se guardan valores medidos, no consignas del programa.
Queda pendiente validar ventanas temporales y compatibilidad por método.

## Ciclos: primera implementación

Cada ciclo referencia un equipo mediante equipo_id. Se registran código único,
método (vapor, oxido_etileno, calor_seco), programa, inicio, fin, estado
(en_curso, finalizado, interrumpido) y observaciones. La duración se calcula a
partir de las fechas. Un equipo puede tener muchos ciclos históricos y uno
abierto como máximo. Finalizado no implica una validación de esterilidad.

Los tres ejemplos usan los equipos de vapor existentes. Dos ciclos de EST-001
finalizan y uno de EST-002 se interrumpe justo antes de su indisponibilidad.
Se mantienen pendientes la validación de las mediciones, la compatibilidad método/equipo,
la validación completa de fechas y los solapamientos entre ciclos o con períodos
fuera de servicio. El esquema supone una sola ejecución simultánea por equipo.

## Períodos fuera de servicio

Se implementó indisponibilidades con equipo, inicio, fin opcional y motivo.
Un índice impide más de un período abierto para el mismo equipo. La validación
de todos los solapamientos históricos sigue pendiente. Los intervalos son [inicio, fin).
No se vinculó cada período a una orden: pueden existir períodos sin orden o varias
órdenes durante una misma detención. La relación explícita se evaluará si resulta necesaria.
El ejemplo de EST-001 muestra una orden abierta durante varios días y una
indisponibilidad de dos horas. EST-002 tiene un período abierto. No se interpreta
la duración aún desconocida como cero.

## Mantenimiento: primera implementación

Se agregaron responsables con código único y órdenes asociadas a un equipo.
Cada orden tiene código, tipo (preventivo/correctivo), estado
(pendiente/en_curso/cerrada), apertura, programación opcional, cierre,
descripción y resultado. Puede tener un responsable principal o estar sin asignar.
Una orden cerrada exige fecha de cierre y resultado no vacío; una orden abierta
no admite fecha de cierre. Las consultas conservan las órdenes sin responsable
mediante LEFT JOIN.

La programación y el cierre no pueden preceder a la apertura, suponiendo el
formato de fecha/hora acordado. Se mantiene pendiente la validación completa de
fechas, el historial de estados y las intervenciones de múltiples técnicos.
No se deduce indisponibilidad a partir de una orden: se modelará por separado.

## Sectores de la institución ficticia

Se agregaron diez áreas: UTI, quirófano, central de esterilización, guardia y emergencias, internación general, neonatología, diagnóstico por imágenes, laboratorio, taller de ingeniería clínica y depósito de equipos.

Cada sector tiene un identificador interno, un código único y un nombre. Estos códigos son convenciones del proyecto. Por ahora cada área se representa como un sector, sin subdividirla en salas o camas.

Todavía no se asignaron equipos a sectores: esa relación se construirá mediante ubicaciones históricas, para conservar los traslados.

## Primer paso de implementación — 20 de octubre de 2026

- Se acordó contemplar esterilizadores de vapor, óxido de etileno y calor seco. El primer ejemplo utiliza dos unidades de vapor.
- `schema.sql` define dos tablas; `datos_ejemplo.sql` carga un modelo y dos equipos ficticios; `queries.sql` muestra cómo relacionarlos.
- El código de inventario identifica de forma única una unidad en la institución. No asumimos que el número de serie sea único entre todos los fabricantes; por ahora es opcional.
- La combinación fabricante/modelo no se puede repetir. Cada equipo debe referenciar un modelo existente.
- Las fechas se almacenan como texto YYYY-MM-DD. La comprobación de orden de fechas supone ese formato; la validación completa de fechas queda pendiente.
- La baja es opcional y no elimina el historial. No se implementó aún la ubicación.
- Estos archivos son un avance de aprendizaje, no la entrega final completa.

## Alcance confirmado — 20 de octubre de 2026

El usuario eligió equipamiento médico y mantenimiento como eje. También quiere registrar ciclos de los esterilizadores y sus parámetros de funcionamiento: duración, temperatura, humedad y otros que correspondan al método. No se incluye por ahora la trazabilidad del material procesado.

Extensión conceptual propuesta:

- `ciclos_esterilizacion`: una fila por ejecución de un ciclo, vinculada al equipo físico; inicio, fin, programa y estado de ejecución. Los parámetros y unidades se acordarán según el método elegido.
- `mediciones_ciclo` (opcional, pendiente de elección): varias lecturas fechadas por ciclo para reconstruir su evolución. Distinguir valores medidos de consignas del programa.

Un resumen por ciclo permite comparar duraciones y valores resumidos; las lecturas sucesivas permiten analizar cambios y fases. Un máximo de temperatura no describe cuánto tiempo se sostuvo esa temperatura. El fin de una ejecución no implica por sí solo que el proceso haya sido validado ni que una carga sea estéril.

Métodos elegidos: vapor, óxido de etileno y calor seco. Queda pendiente acordar los parámetros y el nivel de detalle de las mediciones para cada método.

## Problema propuesto

Una institución ficticia necesita conocer qué equipos tiene, dónde estuvieron, qué mantenimiento recibieron y durante qué períodos no estuvieron disponibles.

Alcance recomendado para la primera versión: una institución, varios sectores, inventario y mantenimiento. No es todavía un sistema hospitalario completo ni una herramienta validada para uso asistencial.

## Tablas propuestas

Cada tabla representa un concepto y cada fila un registro de ese concepto. PK significa identificador único; FK, referencia al identificador de otra tabla.

| Tabla | Qué representa una fila | Campos iniciales propuestos |
|---|---|---|
| sectores | Un sector de la institución | id (PK), codigo único, nombre |
| modelos_equipo | Un modelo comercial de equipo | id (PK), fabricante, modelo, tipo_equipo |
| equipos | Un equipo físico individual | id (PK), codigo_inventario único, modelo_id (FK), numero_serie, fecha_alta, fecha_baja opcional |
| ubicaciones_equipo | La permanencia de un equipo en un sector durante un intervalo | id (PK), equipo_id (FK), sector_id (FK), desde, hasta opcional |
| responsables | Un responsable técnico ficticio | id (PK), nombre, especialidad opcional |
| ordenes_mantenimiento | Una orden asociada a un equipo | id (PK), equipo_id (FK), responsable_id (FK, opcional mientras no se asigne), tipo, estado, apertura, fecha_programada opcional, cierre opcional, descripcion, resultado opcional |
| indisponibilidades | Un intervalo continuo durante el cual un equipo no puede utilizarse | id (PK), equipo_id (FK), inicio, fin opcional, motivo |

Las siete tablas son una propuesta de alcance, no un mínimo impuesto por CS50. Los nombres y campos deben revisarse antes de convertirlos en SQL.

## Relaciones

- Un modelo puede corresponder a muchos equipos físicos.
- Un equipo puede tener muchas ubicaciones a lo largo del tiempo.
- Un sector puede aparecer en muchas ubicaciones de equipos.
- Un equipo puede tener muchas órdenes de mantenimiento.
- Un responsable puede tener muchas órdenes; inicialmente se propone uno principal por orden.
- Un equipo puede tener varios períodos de indisponibilidad.

No se copia el fabricante y el modelo en cada registro de mantenimiento: se recuperan a través del equipo y su modelo. Esto reduce inconsistencias.

## Reglas a diseñar en SQLite

- Activar y comprobar las claves foráneas en cada conexión.
- Impedir códigos de inventario y códigos de sector duplicados.
- Acordar un formato único de fecha/hora y una convención de zona horaria.
- Una fecha final no puede ser anterior a la inicial; para intervalos temporales usar la convención [inicio, fin).
- Un equipo no debe tener ubicaciones superpuestas ni dos ubicaciones abiertas simultáneamente.
- Los períodos de indisponibilidad de un mismo equipo no deben superponerse; evitar duplicar horas al contar varias reparaciones del mismo incidente.
- Una orden abierta no equivale automáticamente a equipo indisponible: un mantenimiento programado puede no impedir el uso.
- Evitar eliminar equipos con historial; usar fecha de baja y conservar referencias.
- Acotar tipos y estados mediante restricciones o catálogos cuando se acuerden sus valores.
- Las reglas entre varias filas, como evitar solapamientos, requieren un diseño adicional; no quedan resueltas por una FK ni por un CHECK simple.

## Preguntas que debería responder la primera versión

1. ¿Qué equipos están asignados actualmente a cada sector?
2. ¿Cuál es el historial de ubicaciones y mantenimiento de un equipo?
3. ¿Qué órdenes siguen abiertas y cuáles superaron su fecha programada?
4. ¿Qué equipos acumularon más horas de indisponibilidad en un período?
5. ¿Qué modelos concentran más órdenes correctivas? Comparar también con la cantidad de equipos de cada modelo, no solo con el conteo bruto.

Para calcular disponibilidad futura hay que definir el tiempo de servicio esperado, recortar intervalos al período analizado y considerar altas y bajas. No asumir automáticamente que todos los equipos deben operar 24 horas al día.

## Vistas e índices a evaluar

- Vista de ubicación actual: basada en intervalos abiertos.
- Vista de órdenes pendientes.
- Índices para consultar historial por equipo y fecha, y órdenes por estado o programación.

Incorporarlos cuando existan consultas concretas que justifiquen su utilidad; no agregar objetos solo para aumentar la cantidad.

## Ampliaciones posteriores

| Módulo | Entidades a estudiar | Distinción importante |
|---|---|---|
| Esterilización | Instrumental o sets, composición histórica, cargas/ciclos, contenido de cada carga, controles, liberaciones y movimientos | Registrar el esterilizador como equipo no alcanza para trazar el material procesado. La unidad trazable y sus eventos deben definirse. |
| UTI | Camas, habilitación de camas, episodios ficticios y ocupaciones por intervalo | El denominador de ocupación es la capacidad habilitada en el período; no siempre es la cantidad física total de camas. |
| Medicamentos y consumibles | Artículos, unidades, lotes, vencimientos, depósitos y movimientos de entrada/salida/transferencia | Un saldo actual por sí solo no permite reconstruir el historial; las cantidades deben tener unidades coherentes. |

Estas ampliaciones comparten sectores, pero no es necesario implementarlas todas en la primera entrega. Si se prioriza esterilización, revisar el alcance antes de expandir las siete tablas propuestas.

## Próximo paso didáctico

Confirmar el problema principal. Después diseñar sectores y equipos, explicar por qué conviene separar el modelo comercial del equipo físico y recién entonces avanzar al SQL, de una o dos partes por vez.
