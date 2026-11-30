# Diagrama de relaciones

![Diagrama de entidades y relaciones](diagrama-relaciones.png)

[Versión SVG ampliable](diagrama-relaciones.svg). El mismo diagrama se incorpora en DESIGN.md.

Generado a partir de las 12 tablas y claves foraneas de clinica.db.

- PK: clave primaria. FK: clave foranea. UK: valor unico.
- `||`: exactamente uno; `o|` o `|o`: cero o uno; `o{`: cero o muchos.
- Un equipo puede tener cero o un registro en esterilizadores.
- Una orden puede no tener responsable; las otras referencias son obligatorias.
- En parametros_metodo la PK combina metodo y parametro_id.
- mediciones_ciclo tiene UNIQUE(ciclo_id, parametro_id, momento).
- modelos_equipo tiene UNIQUE(fabricante, modelo).

Las lineas representan FK reales. La compatibilidad esterilizador/ciclo y
metodo/parametro/medicion se controla mediante triggers, no FK adicionales.
El diagrama muestra todas las columnas; los CHECK, indices parciales y triggers
se documentan en schema.sql y README.md.

```mermaid
erDiagram
    ciclos_esterilizacion {
        INTEGER id PK
        TEXT codigo UK
        INTEGER equipo_id FK
        TEXT metodo
        TEXT programa
        TEXT inicio
        TEXT fin
        TEXT estado
        TEXT observaciones
    }
    equipos {
        INTEGER id PK
        TEXT codigo_inventario UK
        INTEGER modelo_id FK
        TEXT numero_serie
        TEXT fecha_alta
        TEXT fecha_baja
    }
    esterilizadores {
        INTEGER equipo_id PK, FK
        TEXT metodo
    }
    indisponibilidades {
        INTEGER id PK
        INTEGER equipo_id FK
        TEXT inicio
        TEXT fin
        TEXT motivo
    }
    mediciones_ciclo {
        INTEGER id PK
        INTEGER ciclo_id FK
        INTEGER parametro_id FK
        TEXT momento
        REAL valor
    }
    modelos_equipo {
        INTEGER id PK
        TEXT fabricante
        TEXT modelo
        TEXT tipo_equipo
    }
    ordenes_mantenimiento {
        INTEGER id PK
        TEXT codigo UK
        INTEGER equipo_id FK
        INTEGER responsable_id FK
        TEXT tipo
        TEXT estado
        TEXT apertura
        TEXT fecha_programada
        TEXT cierre
        TEXT descripcion
        TEXT resultado
    }
    parametros {
        INTEGER id PK
        TEXT codigo UK
        TEXT nombre
        TEXT unidad
    }
    parametros_metodo {
        TEXT metodo PK
        INTEGER parametro_id PK, FK
    }
    responsables {
        INTEGER id PK
        TEXT codigo UK
        TEXT nombre
        TEXT especialidad
    }
    sectores {
        INTEGER id PK
        TEXT codigo UK
        TEXT nombre
    }
    ubicaciones_equipo {
        INTEGER id PK
        INTEGER equipo_id FK
        INTEGER sector_id FK
        TEXT desde
        TEXT hasta
    }
    equipos ||--o{ ciclos_esterilizacion : "equipo_id"
    modelos_equipo ||--o{ equipos : "modelo_id"
    equipos ||--o| esterilizadores : "equipo_id"
    equipos ||--o{ indisponibilidades : "equipo_id"
    parametros ||--o{ mediciones_ciclo : "parametro_id"
    ciclos_esterilizacion ||--o{ mediciones_ciclo : "ciclo_id"
    responsables |o--o{ ordenes_mantenimiento : "responsable_id"
    equipos ||--o{ ordenes_mantenimiento : "equipo_id"
    parametros ||--o{ parametros_metodo : "parametro_id"
    sectores ||--o{ ubicaciones_equipo : "sector_id"
    equipos ||--o{ ubicaciones_equipo : "equipo_id"
```
