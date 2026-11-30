# Proyecto de ingeniería clínica: idea y alcance

Fecha: 13 de octubre de 2026.
Estado: idea registrada y propuesta inicial; alcance detallado pendiente de elección del usuario.

## Decisión de alcance — 20 de octubre de 2026

El usuario confirmó el eje de equipamiento médico y mantenimiento y las preguntas sobre ubicación, historial de intervenciones, responsables, indisponibilidad y pendientes.

Para esterilización quiere seguir el funcionamiento del equipo mediante sus ciclos: duración, temperaturas, humedad y otros parámetros pertinentes. No prioriza la trazabilidad del material esterilizado.

La primera versión debe contemplar ese registro de ciclos asociado a los esterilizadores. Queda por definir el método de esterilización simulado y si se guardarán resúmenes por ciclo o mediciones sucesivas dentro de cada ciclo. Las propuestas anteriores se interpretan a la luz de esta decisión.

## Objetivo del usuario

Construir un proyecto propio que crezca por etapas:

1. Diseñar una base de datos SQLite de una institución de salud ficticia para el proyecto final de CS50 SQL en edX. Es la primera entrega y la prioridad actual.
2. Utilizar posteriormente esa base en un proyecto de análisis con Python.
3. Evolucionar hacia una primera aproximación a una tesis de Ingeniería Biomédica y pulirla progresivamente.
4. Incorporar datos reales de una institución cuando estén disponibles, adaptando la importación, el modelo y las consultas según sea necesario.

Intereses expresados: ingeniería clínica, trazabilidad en esterilización, ocupación de UTI, stock de medicamentos y consumibles. Todavía no se eligió un único problema de tesis ni se confirmó que todos los módulos deban entrar en la primera entrega.

## Propuesta de primera versión

Comenzar por inventario de equipamiento, ubicación histórica, mantenimiento e indisponibilidad. Usar UTI y esterilización como ejemplos de sectores donde hay equipos. Esto no implementa todavía ocupación de camas ni trazabilidad del material esterilizado.

Esta selección es una recomendación inicial del asistente, no una decisión definitiva del usuario. El diseño conceptual está en DISENO-INICIAL.md.

## Criterios para crecer

- Separar estructura de la base, generación/importación de datos y consultas.
- Usar datos simulados identificados explícitamente como tales; no presentarlos como evidencia de una institución real.
- Guardar eventos e intervalos históricos, no solamente el estado actual.
- Definir qué representa cada fila, las unidades y el significado de fechas e indicadores.
- Conservar procedencia y reglas de transformación al incorporar datos reales.
- Evitar asumir que cambiar a datos reales será solo reemplazar un archivo: puede requerir revisar relaciones, campos e indicadores.
- Mantener Python como etapa posterior; por ahora centrarse en aprender y diseñar SQLite.

## Entrega CS50 SQL a preparar progresivamente

- schema.sql: estructura comentada.
- queries.sql: operaciones y consultas habituales comentadas.
- DESIGN.md: finalidad, alcance, entidades, relaciones, decisiones, optimizaciones y limitaciones.
- Diagrama de entidades y relaciones y video de hasta tres minutos.

Fuente consultada en esta conversación: https://cs50.harvard.edu/sql/project/
Este documento es una nota de planificación; no reemplaza los archivos de entrega.

## Continuidad en otro proyecto o conversación

Compartir este archivo y DISENO-INICIAL.md con el proyecto CS50. En un proyecto local, la carpeta debe ser accesible; en un proyecto en la nube, adjuntar los archivos o agregarlos como fuentes. No asumir que otra conversación recibe automáticamente este historial ni que puede leer una ruta local.

Mensaje sugerido para retomar:

> Leé IDEA-Y-ALCANCE.md y DISENO-INICIAL.md. Quiero desarrollar paso a paso mi proyecto de CS50 SQL sobre una institución de salud ficticia, orientado a ingeniería clínica y trazabilidad. Primero trabajaremos en SQLite; Python y la tesis quedan para una etapa posterior. El diseño inicial es una propuesta que debemos revisar juntos. Explicame cada decisión y avancemos de una o dos partes por vez.

## Pendientes

1. Confirmar si la primera versión prioriza equipamiento/mantenimiento o esterilización.
2. Acordar las preguntas que la base debe responder antes de escribir SQL.
3. Diseñar y revisar las primeras entidades y relaciones, de forma incremental.
4. Verificar las condiciones vigentes de cada entrega cuando se prepare. La consigna local de Python consultada pide datos reales; el prototipo simulado no cumple por sí solo ese requisito.
