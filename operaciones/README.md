# Operaciones habituales

Ejecutar cada archivo completo, desde una conexión sin transacción abierta.
Los ejemplos usan los códigos y fechas del dataset ficticio del proyecto.

| Archivo | Operación |
|---|---|
| 01_trasladar_equipo.sql | Cierra la ubicación actual de EST-003 y abre otra en el taller. |
| 02_asignar_orden.sql | Asigna OM-002 a TEC-002 y pasa la orden a en_curso. |
| 03_cerrar_orden.sql | Cierra OM-004, con fecha y resultado, sin alterar indisponibilidades. |

Los archivos terminan en ROLLBACK: muestran el resultado y luego deshacen todos
los cambios. No se aplicaron estos escenarios a los datos permanentes.
Para confirmar una operación, ajustar sus datos y sustituir únicamente el último
ROLLBACK por COMMIT. No reemplazar los INSERT OR ROLLBACK de los controles.

BEGIN IMMEDIATE agrupa la operación y reserva la escritura. COMMIT conserva
los cambios; ROLLBACK los deshace. Así, cerrar una ubicación y abrir la siguiente
pertenece a una misma transacción.

Los controles iniciales evitan códigos inexistentes, asignar una orden ya asignada,
cerrar una orden ya cerrada o trasladar al mismo sector. Para el traslado también
se comprueba que no haya un ciclo ejecutándose en ese instante.
Ante cualquier otro error, detener la ejecución y ejecutar ROLLBACK.

Las tablas TEMP guardan argumentos y comprobaciones solo durante la demostración:
no son nuevas entidades del proyecto ni aparecen en el diagrama.

Las pruebas verifican ROLLBACK sin cambios, COMMIT en memoria, conservación del
historial y rechazo de operaciones inválidas. Al confirmar una vez un ejemplo,
sus condiciones cambian: no debe repetirse mecánicamente.

Los ejemplos ya están integrados en queries.sql, con comentarios y transacciones.
Estas copias separadas permiten estudiar cada operación individualmente.
