# Revisión de entrega — 26 de octubre de 2026

**Resultado:** documentación e implementación preparadas para revisión personal. No está todo listo para enviar: falta el video y resolver la compatibilidad de la asistencia utilizada con la política académica. No se hizo envío ni se verificó una calificación oficial.

## Comparación con la consigna

| Elemento | Estado y evidencia |
|---|---|
| schema.sql comentado | Presente: 12 tablas, claves, índices y triggers. |
| queries.sql comentado | Incluye SELECT, INSERT, UPDATE y DELETE demostrativos, con transacciones revertidas. |
| DESIGN.md con secciones de la plantilla | Presente: Scope, Functional Requirements, Representation/Entities/Relationships, Optimizations y Limitations. |
| Explicación de decisiones | Incluye tipos, restricciones, relaciones, índices, alcance y límites. |
| Diagrama incorporado | Imagen PNG insertada en DESIGN.md, versión SVG ampliable y fuentes editables. |
| Autor | Nahuel Zaradnik, con usuarios y ubicación informados. |
| Video | Pendiente de grabación y publicación; guía preparada. |
| Enlace del video en DESIGN.md | Pendiente. |
| Formulario, submit50 y libro de calificaciones | Pendientes. |
| Integridad académica | Compatibilidad no confirmada; ver explicación abajo. |

La plantilla se obtuvo del ZIP oficial vinculado por la consigna. La orientación de aproximadamente 1000 palabras se entiende como guía de profundidad, no como un máximo. DESIGN.md desarrolla las decisiones por encima de esa referencia.

## Pruebas y límites

Ejecutar `python verificar_base.py` reconstruye el ejemplo en memoria y prueba reglas y operaciones, incluyendo que queries.sql completo no cambie los datos persistentes. Estas comprobaciones son locales. No equivalen a check50, submit50 ni una aprobación del proyecto por el curso.

El modelo incluye limitaciones documentadas, como una institución, un método por esterilizador, ausencia de múltiples sensores y ninguna evaluación de eficacia clínica. No se encontró en la consigna una obligación de incorporar interfaz, Python analítico, datos reales o un número mínimo de tablas. No son tareas pendientes necesarias para este alcance.

## Integridad académica: pendiente sustantivo

La política consultada exige trabajo propio y considera no permitido utilizar IA externa a CS50 que sugiera o complete respuestas o código. Este proyecto contiene código y documentación desarrollados con asistencia de Codex/ChatGPT. Por ello no se puede afirmar que sea admisible enviarlo tal como está, aunque funcione y reúna los archivos requeridos. Declarar la asistencia no sustituye una autorización del curso. El estudiante debe resolver ese punto con CS50 antes de presentar este material como su entrega. No se ha enviado ninguna consulta en su nombre.

## Cuando estén resueltos los pendientes

1. Revisar personalmente DESIGN.md y poder explicar el SQL. Completar el enlace del video.
2. Llevar los archivos a la carpeta de trabajo elegida en CS50. Los archivos actuales están localmente en `C:\Users\User\Desktop\Comit\proyecto-ingenieria-clinica`; no se copiaron a un Codespace.
3. Mantener juntos DESIGN.md, schema.sql, queries.sql y diagrama-relaciones.png. El SVG y el resto de archivos apoyan la revisión y la reproducción.
4. Para reproducir, crear una base nueva, ejecutar schema.sql, datos_ejemplo.sql y queries.sql. Las demostraciones esperan los códigos del dataset incluido.
5. Completar el formulario enlazado en la consigna y ejecutar desde la carpeta de entrega:

```text
submit50 cs50/problems/2024/sql/project
```

6. Revisar qué archivos selecciona submit50 antes de confirmar, incluyendo la imagen referenciada. Visitar el libro de calificaciones y comprobar el resultado.

No ejecutar schema.sql sobre clinica.db ya existente. No enviar respaldos ni archivos ajenos al proyecto. La publicación en GitHub no reemplaza el envío del curso.

Fuentes oficiales consultadas:

- https://cs50.harvard.edu/sql/project/
- https://cdn.cs50.net/sql/2024/x/project/project.zip
- https://cs50.harvard.edu/sql/honesty/
