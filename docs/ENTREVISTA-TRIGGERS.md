# Triggers: respuesta para una entrevista

## Guion de un minuto

Usé restricciones declarativas cuando la regla depende de una sola fila:
`PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE` y `CHECK` cubren identidad, referencias,
valores obligatorios y el orden básico de las fechas. Los triggers aparecen
cuando la regla necesita consultar otras filas o tablas, algo que un `CHECK` de
SQLite no puede resolver por sí solo.

El caso principal es el solapamiento de intervalos. Una ubicación, una
indisponibilidad o un ciclo no puede superponerse con otro período del mismo
equipo. El trigger busca un registro existente con este criterio: el inicio
nuevo es anterior al fin existente y el inicio existente es anterior al fin
nuevo. Si se cumple, detiene la operación con `RAISE(ABORT, ...)`.

Uso intervalos `[inicio, fin)`, es decir, incluyo el inicio y excluyo el fin.
Así, un período puede terminar exactamente cuando empieza el siguiente sin ser
un solapamiento. También considero los finales `NULL` como intervalos abiertos.
Con la misma idea, otros triggers impiden ejecutar un ciclo durante una
indisponibilidad, registrar mediciones fuera del ciclo o cambiar un historial
de forma incompatible.

La ventaja es que la integridad vive en la base y se mantiene aunque un futuro
programa cliente olvide validarla. Las pruebas automatizadas cubren inserciones
y actualizaciones inválidas, además de límites que sí deben aceptarse.

## Idea clave

Las restricciones cubren reglas locales; los triggers protegen reglas de
negocio que comparan filas o relacionan tablas.
