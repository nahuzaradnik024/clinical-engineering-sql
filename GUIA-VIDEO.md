# Guía paso a paso para grabar y preparar el envío

Esta guía es para vos; no va dentro de la carpeta entrega.

## 1. Ubicar los archivos

En tu computadora están en:

`C:\Users\User\Desktop\Comit\proyecto-ingenieria-clinica`

- **entrega/**: DESIGN.md, schema.sql, queries.sql y diagrama-relaciones.png.
- **grabacion/**: datos ficticios, portada y consultas cortas para mostrar.
- **para-codespace.zip**: ambas carpetas y esta guía, para trasladarlas juntas.

El material de desarrollo y la revisión anterior permanecen fuera de entrega.
La carpeta que se usará para enviar es **entrega**, no la carpeta general.

## 2. Preparar CS50 antes de grabar

Estos comandos son para la terminal Linux del Codespace de CS50, **no para PowerShell de Windows**. No se detectó sqlite3 en el PATH local, por eso la guía usa el entorno del curso.

1. Abrí https://cs50.dev/ e ingresá con tu cuenta.
2. En la terminal ejecutá:

```bash
mkdir -p ~/clinica-cs50
cd ~/clinica-cs50
```

3. En el explorador de archivos del Codespace, abrí esa carpeta y cargá allí `para-codespace.zip` desde tu computadora. Podés usar la opción de carga de archivos del explorador. Comprobá que quedó en esa carpeta:

```bash
ls para-codespace.zip
```

4. Descomprimí y comprobá la estructura:

```bash
unzip -n para-codespace.zip
ls entrega
ls grabacion
sqlite3 --version
```

`unzip -n` no reemplaza archivos existentes. Si ya habías extraído una versión anterior, usá una carpeta nueva y trabajá desde allí para evitar mezclar versiones.

## 3. Crear la base de práctica

En la terminal, estando en `~/clinica-cs50`, escribí:

```bash
sqlite3 :memory:
```

Ahora el indicador cambia a `sqlite>`. Los siguientes comandos se escriben allí:

```text
.bail on
PRAGMA foreign_keys = ON;
.read entrega/schema.sql
.read grabacion/datos_ejemplo.sql
PRAGMA integrity_check;
PRAGMA foreign_key_check;
.read entrega/queries.sql
.headers on
.mode column
```

Resultados esperados:

- Las primeras dos lecturas crean la base y cargan ejemplos sin errores.
- integrity_check devuelve `ok`.
- foreign_key_check no devuelve filas.
- queries.sql muestra consultas y operaciones de prueba; los cambios se revierten al terminar cada operación.

Si hay un error inesperado, detenete y revisalo antes de grabar. No lo confundas con la prueba opcional de rechazo del paso 6.

La base existe solo en memoria. Al salir con `.quit` desaparece. Para ensayar de nuevo, abrí otra sesión con `sqlite3 :memory:` y repetí la carga. No ejecutes schema.sql dos veces dentro de la misma sesión.

## 4. Preparar la pantalla

1. Abrí `grabacion/PORTADA.md` y reemplazá la fecha por el día real de grabación.
2. Mostrá la vista previa de ese Markdown. En VS Code podés usar el comando **Markdown: Open Preview** desde la paleta de comandos.
3. Abrí `entrega/diagrama-relaciones.png` en otra pestaña. Ampliá la parte que vayas a explicar; no hace falta leer todas las columnas.
4. Dejá la terminal con la sesión SQLite ya cargada y aumentá la letra hasta que se lea cómodamente.
5. Cerrá notificaciones y ventanas personales que puedan aparecer en el área grabada.
6. No grabes la preparación, la descarga ni la carga completa de datos: el video es una presentación breve del resultado.

## 5. Empezar a grabar en Windows 11

1. Presioná **Windows + Shift + R** para abrir la grabación de Recortes. También podés abrir Recortes desde Inicio y elegir el modo de video.
2. Seleccioná el área que contiene el Codespace y las pestañas que vas a mostrar.
3. Activá el micrófono y comprobá que está seleccionado el correcto. Si no ves esas opciones, comprobá la versión de Recortes; estas indicaciones corresponden a Windows 11 actualizado.
4. Hacé primero una prueba de diez segundos, hablá y detenela. Reproducila para comprobar audio y letra.
5. Volvé a la portada y comenzá la grabación definitiva.

## 6. Qué mostrar y qué comando ejecutar

Apuntá a **2:45 minutos**, dejando margen hasta tres. Las frases son ideas para explicar con tus palabras, no un texto que tengas que memorizar.

### 0:00–0:15 — Presentación

Mostrá PORTADA.md con título, nombre, usuarios, ciudad/país y fecha real.

Explicá: “El proyecto organiza el equipamiento de una institución ficticia, su mantenimiento y los ciclos de los esterilizadores”.

### 0:15–0:40 — Diseño

Mostrá el diagrama. Señalá modelos_equipo, equipos y ubicaciones_equipo.

Explicá que dos unidades pueden compartir modelo, pero tienen historias distintas. Los traslados no reemplazan la ubicación anterior: guardan períodos.

### 0:40–1:05 — Inventario

Volvé a la terminal `sqlite>`. Para limpiar la pantalla, podés usar `.shell clear`. Después:

```text
.read grabacion/01_inventario.sql
```

Deben aparecer cuatro equipos, dos de vapor, uno de óxido y uno de calor seco, todos actualmente en esterilización.

### 1:05–1:30 — Mantenimiento e indisponibilidad

```text
.read grabacion/02_mantenimiento.sql
```

Deben verse **98 horas** entre apertura y cierre de OM-001 y **2 horas** de indisponibilidad de EST-001.

Explicá que la duración administrativa de la orden no equivale al tiempo que el equipo no pudo usarse.

### 1:30–2:00 — Lecturas del ciclo

```text
.read grabacion/03_mediciones.sql
```

Deben aparecer cinco lecturas de CIC-004, perteneciente a EST-003: temperatura, presión absoluta y humedad, con momentos y unidades.

Explicá: “Hay una lectura por parámetro y momento. Los datos son simulados; el registro no certifica esterilidad”.

### 2:00–2:25 — Índice

```text
.read grabacion/04_indice.sql
```

Buscá `USING INDEX ordenes_abiertas_programadas` en el resultado.

Explicá que ese índice ayuda a localizar órdenes abiertas con fecha programada. No afirmes un porcentaje de mejora: lo verificado es el uso del índice, no una medición de velocidad.

### 2:25–2:45 — Cierre

Volvé al diagrama. Mencioná que las restricciones comprueban fechas y relaciones, y que el proyecto puede ampliarse posteriormente con análisis en Python. Detené la grabación.

### Prueba opcional para ensayar fuera del video

Para ver una regla rechazar datos incoherentes:

```text
.bail off
.read grabacion/05_validacion.sql
SELECT COUNT(*) AS lecturas FROM mediciones_ciclo;
.bail on
```

El INSERT debe fallar con un mensaje que incluya **Medicion fuera del ciclo**. El conteo debe seguir siendo **21**. Este error es intencional; no lo uses como ejemplo de que el script completo de entrega falla. Para el video, si querés mostrarlo, reemplazá la parte del índice en lugar de exceder tres minutos.

## 7. Guardar y publicar

1. Detené Recortes y guardá el video en una ubicación que reconozcas.
2. Reproducilo entero: audio claro, texto legible y duración máxima de tres minutos.
3. Subilo a YouTube como **no listado** o público, no privado.
4. Comprobá que el enlace abra en una ventana sin sesión iniciada.
5. En **entrega/DESIGN.md**, reemplazá “Agregar aquí el enlace del video” por la URL real y guardá. Esa es la copia que vas a enviar.

## 8. ¿Con el video ya termina?

El video y su URL completan el contenido técnico pendiente. Todavía faltan el formulario, el envío y la comprobación de la calificación. Además, sigue sin estar resuelta la admisibilidad de la asistencia de IA que recibió este proyecto según la política de CS50; editar su estilo o quitar notas de revisión no cambia ese antecedente.

Cuando corresponda enviar:

1. Abrí la consigna y completá el formulario que enlaza en “How to Submit”.
2. Salí de SQLite con `.quit` si seguís dentro.
3. Desde la terminal Linux:

```bash
cd ~/clinica-cs50/entrega
ls
submit50 cs50/problems/2024/sql/project
```

4. Revisá la lista de archivos antes de confirmar, incluida la imagen usada por DESIGN.md.
5. Visitá https://cs50.me/cs50sql y comprobá el resultado.

No se realizó ninguno de esos pasos externos por vos. No se debe subir esta guía ni los respaldos como parte de la documentación solicitada. grabacion contiene recursos auxiliares para la demostración; entrega contiene los archivos del proyecto solicitados y la imagen necesaria.

## Fuentes

- Consigna: https://cs50.harvard.edu/sql/project/
- Política académica: https://cs50.harvard.edu/sql/honesty/
- Recortes: https://support.microsoft.com/en-us/windows/apps/use-snipping-tool-to-capture-screenshots
- Grabación y micrófono: https://www.microsoft.com/en-us/windows/learning-center/how-to-use-snipping-tool-on-windows-screenshots-shortcuts-and-screen-recordings
