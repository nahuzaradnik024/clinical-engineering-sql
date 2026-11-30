-- Base de ingeniería clínica en desarrollo. Ejecutar sobre una base nueva.
-- Activar también esta opción en cada conexión que modifique la base.
PRAGMA foreign_keys = ON;

-- Áreas donde pueden ubicarse los equipos de la institución.
CREATE TABLE sectores (
    id INTEGER PRIMARY KEY,
    codigo TEXT NOT NULL UNIQUE,
    nombre TEXT NOT NULL
);

-- Un modelo comercial puede ser compartido por varios equipos físicos.
CREATE TABLE modelos_equipo (
    id INTEGER PRIMARY KEY,
    fabricante TEXT NOT NULL,
    modelo TEXT NOT NULL,
    tipo_equipo TEXT NOT NULL,
    UNIQUE (fabricante, modelo)
);

-- Cada fila representa una unidad física de la institución.
CREATE TABLE equipos (
    id INTEGER PRIMARY KEY,
    codigo_inventario TEXT NOT NULL UNIQUE,
    modelo_id INTEGER NOT NULL,
    numero_serie TEXT,
    -- Fechas en formato YYYY-MM-DD; NULL significa que no hay baja registrada.
    fecha_alta TEXT NOT NULL,
    fecha_baja TEXT,
    FOREIGN KEY (modelo_id) REFERENCES modelos_equipo(id),
    CHECK (fecha_baja IS NULL OR fecha_baja >= fecha_alta)
);

-- Una fila representa la permanencia de un equipo en un sector.
-- Fechas y horas: YYYY-MM-DD HH:MM:SS, hora local de la institución ficticia.
-- hasta = NULL indica una ubicación abierta (actual, sin traslados futuros).
CREATE TABLE ubicaciones_equipo (
    id INTEGER PRIMARY KEY,
    equipo_id INTEGER NOT NULL,
    sector_id INTEGER NOT NULL,
    desde TEXT NOT NULL,
    hasta TEXT,
    FOREIGN KEY (equipo_id) REFERENCES equipos(id),
    FOREIGN KEY (sector_id) REFERENCES sectores(id),
    CHECK (hasta IS NULL OR hasta > desde)
);

-- Un equipo puede tener muchas ubicaciones históricas, pero solo una abierta.
CREATE UNIQUE INDEX una_ubicacion_abierta_por_equipo
ON ubicaciones_equipo (equipo_id)
WHERE hasta IS NULL;

-- Personas ficticias que pueden hacerse responsables de una orden.
CREATE TABLE responsables (
    id INTEGER PRIMARY KEY,
    codigo TEXT NOT NULL UNIQUE,
    nombre TEXT NOT NULL,
    especialidad TEXT
);

-- Una orden pertenece a un equipo y puede tener un responsable principal.
-- Una orden pendiente no implica automáticamente equipo fuera de servicio.
CREATE TABLE ordenes_mantenimiento (
    id INTEGER PRIMARY KEY,
    codigo TEXT NOT NULL UNIQUE,
    equipo_id INTEGER NOT NULL,
    responsable_id INTEGER,
    tipo TEXT NOT NULL CHECK (tipo IN ('preventivo', 'correctivo')),
    estado TEXT NOT NULL DEFAULT 'pendiente'
        CHECK (estado IN ('pendiente', 'en_curso', 'cerrada')),
    -- Fechas y horas: YYYY-MM-DD HH:MM:SS, misma convención que ubicaciones.
    apertura TEXT NOT NULL,
    fecha_programada TEXT,
    cierre TEXT,
    descripcion TEXT NOT NULL,
    resultado TEXT,
    FOREIGN KEY (equipo_id) REFERENCES equipos(id),
    FOREIGN KEY (responsable_id) REFERENCES responsables(id),
    CHECK (fecha_programada IS NULL OR fecha_programada >= apertura),
    CHECK (cierre IS NULL OR cierre >= apertura),
    CHECK (
        (estado = 'cerrada' AND cierre IS NOT NULL
            AND resultado IS NOT NULL AND length(trim(resultado)) > 0)
        OR (estado IN ('pendiente', 'en_curso') AND cierre IS NULL)
    )
);

-- Cada fila es un período continuo fuera de servicio, independiente de las órdenes.
-- Mismo formato temporal que ubicaciones; fin NULL = período aún abierto.
CREATE TABLE indisponibilidades (
    id INTEGER PRIMARY KEY,
    equipo_id INTEGER NOT NULL,
    inicio TEXT NOT NULL,
    fin TEXT,
    motivo TEXT NOT NULL CHECK (length(trim(motivo)) > 0),
    FOREIGN KEY (equipo_id) REFERENCES equipos(id),
    CHECK (fin IS NULL OR fin > inicio)
);

CREATE UNIQUE INDEX una_indisponibilidad_abierta_por_equipo
ON indisponibilidades (equipo_id)
WHERE fin IS NULL;

-- Cada parámetro tiene una unidad canónica para todas sus lecturas.
CREATE TABLE parametros (
    id INTEGER PRIMARY KEY,
    codigo TEXT NOT NULL UNIQUE,
    nombre TEXT NOT NULL,
    unidad TEXT NOT NULL
);

-- Una lectura por parámetro y momento dentro de cada ciclo, sin identificar sensores.
CREATE TABLE mediciones_ciclo (
    id INTEGER PRIMARY KEY,
    ciclo_id INTEGER NOT NULL,
    parametro_id INTEGER NOT NULL,
    momento TEXT NOT NULL,
    valor REAL NOT NULL CHECK (typeof(valor) IN ('real', 'integer')),
    FOREIGN KEY (ciclo_id) REFERENCES ciclos_esterilizacion(id),
    FOREIGN KEY (parametro_id) REFERENCES parametros(id),
    UNIQUE (ciclo_id, parametro_id, momento)
);

-- Una fila representa una ejecución del equipo, no una carga de materiales.
-- Método y programa describen lo ejecutado; mediciones_ciclo almacena las lecturas.
CREATE TABLE ciclos_esterilizacion (
    id INTEGER PRIMARY KEY,
    codigo TEXT NOT NULL UNIQUE,
    equipo_id INTEGER NOT NULL,
    metodo TEXT NOT NULL
        CHECK (metodo IN ('vapor', 'oxido_etileno', 'calor_seco')),
    programa TEXT NOT NULL CHECK (length(trim(programa)) > 0),
    inicio TEXT NOT NULL,
    fin TEXT,
    estado TEXT NOT NULL DEFAULT 'en_curso'
        CHECK (estado IN ('en_curso', 'finalizado', 'interrumpido')),
    observaciones TEXT,
    FOREIGN KEY (equipo_id) REFERENCES equipos(id),
    CHECK (fin IS NULL OR fin > inicio),
    CHECK (
        (estado = 'en_curso' AND fin IS NULL)
        OR (estado IN ('finalizado', 'interrumpido') AND fin IS NOT NULL)
    )
);

-- Supuesto inicial: cada equipo ejecuta un solo ciclo a la vez.
CREATE UNIQUE INDEX un_ciclo_abierto_por_equipo
ON ciclos_esterilizacion (equipo_id)
WHERE fin IS NULL;

-- Solo los equipos registrados aquí pueden ejecutar ciclos; un método por equipo.
CREATE TABLE esterilizadores (
    equipo_id INTEGER PRIMARY KEY REFERENCES equipos(id),
    metodo TEXT NOT NULL CHECK (metodo IN ('vapor','oxido_etileno','calor_seco'))
);

-- Configuración del prototipo, no catálogo universal de parámetros clínicos.
CREATE TABLE parametros_metodo (
    metodo TEXT NOT NULL CHECK (metodo IN ('vapor','oxido_etileno','calor_seco')),
    parametro_id INTEGER NOT NULL REFERENCES parametros(id),
    PRIMARY KEY (metodo,parametro_id)
);

CREATE INDEX ubicaciones_equipo_intervalo ON ubicaciones_equipo(equipo_id,desde);
CREATE INDEX indisponibilidades_intervalo ON indisponibilidades(equipo_id,inicio);
CREATE INDEX ciclos_equipo_intervalo ON ciclos_esterilizacion(equipo_id,inicio);

-- Consultas habituales: historial por equipo, pendientes vencidos y curva de un ciclo.
CREATE INDEX ordenes_equipo_apertura ON ordenes_mantenimiento(equipo_id,apertura);
CREATE INDEX ordenes_abiertas_programadas ON ordenes_mantenimiento(fecha_programada)
WHERE estado IN ('pendiente','en_curso') AND fecha_programada IS NOT NULL;
CREATE INDEX mediciones_ciclo_momento ON mediciones_ciclo(ciclo_id,momento,parametro_id);

-- Validaciones automáticas al insertar y modificar.

CREATE TRIGGER fechas_equipos_insert
AFTER INSERT ON equipos
BEGIN
    SELECT RAISE(ABORT, 'Fecha invalida: equipos.fecha_alta') WHERE NEW.fecha_alta IS NULL OR (length(NEW.fecha_alta) != 10 OR strftime('%Y-%m-%d',NEW.fecha_alta,'+0 days') IS NOT NEW.fecha_alta);
    SELECT RAISE(ABORT, 'Fecha invalida: equipos.fecha_baja') WHERE NEW.fecha_baja IS NOT NULL AND (length(NEW.fecha_baja) != 10 OR strftime('%Y-%m-%d',NEW.fecha_baja,'+0 days') IS NOT NEW.fecha_baja);
END;

CREATE TRIGGER fechas_equipos_update
AFTER UPDATE ON equipos
BEGIN
    SELECT RAISE(ABORT, 'Fecha invalida: equipos.fecha_alta') WHERE NEW.fecha_alta IS NULL OR (length(NEW.fecha_alta) != 10 OR strftime('%Y-%m-%d',NEW.fecha_alta,'+0 days') IS NOT NEW.fecha_alta);
    SELECT RAISE(ABORT, 'Fecha invalida: equipos.fecha_baja') WHERE NEW.fecha_baja IS NOT NULL AND (length(NEW.fecha_baja) != 10 OR strftime('%Y-%m-%d',NEW.fecha_baja,'+0 days') IS NOT NEW.fecha_baja);
END;

CREATE TRIGGER fechas_ubicaciones_equipo_insert
AFTER INSERT ON ubicaciones_equipo
BEGIN
    SELECT RAISE(ABORT, 'Fecha invalida: ubicaciones_equipo.desde') WHERE NEW.desde IS NULL OR (length(NEW.desde) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.desde,'+0 days') IS NOT NEW.desde);
    SELECT RAISE(ABORT, 'Fecha invalida: ubicaciones_equipo.hasta') WHERE NEW.hasta IS NOT NULL AND (length(NEW.hasta) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.hasta,'+0 days') IS NOT NEW.hasta);
END;

CREATE TRIGGER fechas_ubicaciones_equipo_update
AFTER UPDATE ON ubicaciones_equipo
BEGIN
    SELECT RAISE(ABORT, 'Fecha invalida: ubicaciones_equipo.desde') WHERE NEW.desde IS NULL OR (length(NEW.desde) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.desde,'+0 days') IS NOT NEW.desde);
    SELECT RAISE(ABORT, 'Fecha invalida: ubicaciones_equipo.hasta') WHERE NEW.hasta IS NOT NULL AND (length(NEW.hasta) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.hasta,'+0 days') IS NOT NEW.hasta);
END;

CREATE TRIGGER fechas_indisponibilidades_insert
AFTER INSERT ON indisponibilidades
BEGIN
    SELECT RAISE(ABORT, 'Fecha invalida: indisponibilidades.inicio') WHERE NEW.inicio IS NULL OR (length(NEW.inicio) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.inicio,'+0 days') IS NOT NEW.inicio);
    SELECT RAISE(ABORT, 'Fecha invalida: indisponibilidades.fin') WHERE NEW.fin IS NOT NULL AND (length(NEW.fin) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.fin,'+0 days') IS NOT NEW.fin);
END;

CREATE TRIGGER fechas_indisponibilidades_update
AFTER UPDATE ON indisponibilidades
BEGIN
    SELECT RAISE(ABORT, 'Fecha invalida: indisponibilidades.inicio') WHERE NEW.inicio IS NULL OR (length(NEW.inicio) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.inicio,'+0 days') IS NOT NEW.inicio);
    SELECT RAISE(ABORT, 'Fecha invalida: indisponibilidades.fin') WHERE NEW.fin IS NOT NULL AND (length(NEW.fin) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.fin,'+0 days') IS NOT NEW.fin);
END;

CREATE TRIGGER fechas_ciclos_esterilizacion_insert
AFTER INSERT ON ciclos_esterilizacion
BEGIN
    SELECT RAISE(ABORT, 'Fecha invalida: ciclos_esterilizacion.inicio') WHERE NEW.inicio IS NULL OR (length(NEW.inicio) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.inicio,'+0 days') IS NOT NEW.inicio);
    SELECT RAISE(ABORT, 'Fecha invalida: ciclos_esterilizacion.fin') WHERE NEW.fin IS NOT NULL AND (length(NEW.fin) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.fin,'+0 days') IS NOT NEW.fin);
END;

CREATE TRIGGER fechas_ciclos_esterilizacion_update
AFTER UPDATE ON ciclos_esterilizacion
BEGIN
    SELECT RAISE(ABORT, 'Fecha invalida: ciclos_esterilizacion.inicio') WHERE NEW.inicio IS NULL OR (length(NEW.inicio) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.inicio,'+0 days') IS NOT NEW.inicio);
    SELECT RAISE(ABORT, 'Fecha invalida: ciclos_esterilizacion.fin') WHERE NEW.fin IS NOT NULL AND (length(NEW.fin) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.fin,'+0 days') IS NOT NEW.fin);
END;

CREATE TRIGGER fechas_mediciones_ciclo_insert
AFTER INSERT ON mediciones_ciclo
BEGIN
    SELECT RAISE(ABORT, 'Fecha invalida: mediciones_ciclo.momento') WHERE NEW.momento IS NULL OR (length(NEW.momento) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.momento,'+0 days') IS NOT NEW.momento);
END;

CREATE TRIGGER fechas_mediciones_ciclo_update
AFTER UPDATE ON mediciones_ciclo
BEGIN
    SELECT RAISE(ABORT, 'Fecha invalida: mediciones_ciclo.momento') WHERE NEW.momento IS NULL OR (length(NEW.momento) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.momento,'+0 days') IS NOT NEW.momento);
END;

CREATE TRIGGER fechas_ordenes_mantenimiento_insert
AFTER INSERT ON ordenes_mantenimiento
BEGIN
    SELECT RAISE(ABORT, 'Fecha invalida: ordenes_mantenimiento.apertura') WHERE NEW.apertura IS NULL OR (length(NEW.apertura) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.apertura,'+0 days') IS NOT NEW.apertura);
    SELECT RAISE(ABORT, 'Fecha invalida: ordenes_mantenimiento.fecha_programada') WHERE NEW.fecha_programada IS NOT NULL AND (length(NEW.fecha_programada) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.fecha_programada,'+0 days') IS NOT NEW.fecha_programada);
    SELECT RAISE(ABORT, 'Fecha invalida: ordenes_mantenimiento.cierre') WHERE NEW.cierre IS NOT NULL AND (length(NEW.cierre) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.cierre,'+0 days') IS NOT NEW.cierre);
END;

CREATE TRIGGER fechas_ordenes_mantenimiento_update
AFTER UPDATE ON ordenes_mantenimiento
BEGIN
    SELECT RAISE(ABORT, 'Fecha invalida: ordenes_mantenimiento.apertura') WHERE NEW.apertura IS NULL OR (length(NEW.apertura) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.apertura,'+0 days') IS NOT NEW.apertura);
    SELECT RAISE(ABORT, 'Fecha invalida: ordenes_mantenimiento.fecha_programada') WHERE NEW.fecha_programada IS NOT NULL AND (length(NEW.fecha_programada) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.fecha_programada,'+0 days') IS NOT NEW.fecha_programada);
    SELECT RAISE(ABORT, 'Fecha invalida: ordenes_mantenimiento.cierre') WHERE NEW.cierre IS NOT NULL AND (length(NEW.cierre) != 19 OR strftime('%Y-%m-%d %H:%M:%S',NEW.cierre,'+0 days') IS NOT NEW.cierre);
END;

CREATE TRIGGER sin_solapamientos_ubicaciones_equipo_insert
AFTER INSERT ON ubicaciones_equipo
BEGIN
    SELECT RAISE(ABORT, 'Intervalos superpuestos: ubicaciones_equipo') WHERE EXISTS (
        SELECT 1 FROM ubicaciones_equipo x WHERE x.equipo_id=NEW.equipo_id AND x.id<>NEW.id
        AND (x.hasta IS NULL OR NEW.desde < x.hasta) AND (NEW.hasta IS NULL OR x.desde < NEW.hasta)
    );
END;

CREATE TRIGGER sin_solapamientos_ubicaciones_equipo_update
AFTER UPDATE ON ubicaciones_equipo
BEGIN
    SELECT RAISE(ABORT, 'Intervalos superpuestos: ubicaciones_equipo') WHERE EXISTS (
        SELECT 1 FROM ubicaciones_equipo x WHERE x.equipo_id=NEW.equipo_id AND x.id<>NEW.id
        AND (x.hasta IS NULL OR NEW.desde < x.hasta) AND (NEW.hasta IS NULL OR x.desde < NEW.hasta)
    );
END;

CREATE TRIGGER vida_equipo_ubicaciones_equipo_insert
AFTER INSERT ON ubicaciones_equipo
BEGIN
    SELECT RAISE(ABORT, 'Intervalo fuera de la vida del equipo') WHERE NOT EXISTS (SELECT 1 FROM equipos e WHERE e.id=NEW.equipo_id
        AND NEW.desde >= e.fecha_alta || ' 00:00:00'
        AND (e.fecha_baja IS NULL OR
            (NEW.hasta IS NOT NULL AND NEW.hasta <= e.fecha_baja || ' 00:00:00')));
END;

CREATE TRIGGER vida_equipo_ubicaciones_equipo_update
AFTER UPDATE ON ubicaciones_equipo
BEGIN
    SELECT RAISE(ABORT, 'Intervalo fuera de la vida del equipo') WHERE NOT EXISTS (SELECT 1 FROM equipos e WHERE e.id=NEW.equipo_id
        AND NEW.desde >= e.fecha_alta || ' 00:00:00'
        AND (e.fecha_baja IS NULL OR
            (NEW.hasta IS NOT NULL AND NEW.hasta <= e.fecha_baja || ' 00:00:00')));
END;

CREATE TRIGGER sin_solapamientos_indisponibilidades_insert
AFTER INSERT ON indisponibilidades
BEGIN
    SELECT RAISE(ABORT, 'Intervalos superpuestos: indisponibilidades') WHERE EXISTS (
        SELECT 1 FROM indisponibilidades x WHERE x.equipo_id=NEW.equipo_id AND x.id<>NEW.id
        AND (x.fin IS NULL OR NEW.inicio < x.fin) AND (NEW.fin IS NULL OR x.inicio < NEW.fin)
    );
END;

CREATE TRIGGER sin_solapamientos_indisponibilidades_update
AFTER UPDATE ON indisponibilidades
BEGIN
    SELECT RAISE(ABORT, 'Intervalos superpuestos: indisponibilidades') WHERE EXISTS (
        SELECT 1 FROM indisponibilidades x WHERE x.equipo_id=NEW.equipo_id AND x.id<>NEW.id
        AND (x.fin IS NULL OR NEW.inicio < x.fin) AND (NEW.fin IS NULL OR x.inicio < NEW.fin)
    );
END;

CREATE TRIGGER vida_equipo_indisponibilidades_insert
AFTER INSERT ON indisponibilidades
BEGIN
    SELECT RAISE(ABORT, 'Intervalo fuera de la vida del equipo') WHERE NOT EXISTS (SELECT 1 FROM equipos e WHERE e.id=NEW.equipo_id
        AND NEW.inicio >= e.fecha_alta || ' 00:00:00'
        AND (e.fecha_baja IS NULL OR
            (NEW.fin IS NOT NULL AND NEW.fin <= e.fecha_baja || ' 00:00:00')));
END;

CREATE TRIGGER vida_equipo_indisponibilidades_update
AFTER UPDATE ON indisponibilidades
BEGIN
    SELECT RAISE(ABORT, 'Intervalo fuera de la vida del equipo') WHERE NOT EXISTS (SELECT 1 FROM equipos e WHERE e.id=NEW.equipo_id
        AND NEW.inicio >= e.fecha_alta || ' 00:00:00'
        AND (e.fecha_baja IS NULL OR
            (NEW.fin IS NOT NULL AND NEW.fin <= e.fecha_baja || ' 00:00:00')));
END;

CREATE TRIGGER sin_solapamientos_ciclos_esterilizacion_insert
AFTER INSERT ON ciclos_esterilizacion
BEGIN
    SELECT RAISE(ABORT, 'Intervalos superpuestos: ciclos_esterilizacion') WHERE EXISTS (
        SELECT 1 FROM ciclos_esterilizacion x WHERE x.equipo_id=NEW.equipo_id AND x.id<>NEW.id
        AND (x.fin IS NULL OR NEW.inicio < x.fin) AND (NEW.fin IS NULL OR x.inicio < NEW.fin)
    );
END;

CREATE TRIGGER sin_solapamientos_ciclos_esterilizacion_update
AFTER UPDATE ON ciclos_esterilizacion
BEGIN
    SELECT RAISE(ABORT, 'Intervalos superpuestos: ciclos_esterilizacion') WHERE EXISTS (
        SELECT 1 FROM ciclos_esterilizacion x WHERE x.equipo_id=NEW.equipo_id AND x.id<>NEW.id
        AND (x.fin IS NULL OR NEW.inicio < x.fin) AND (NEW.fin IS NULL OR x.inicio < NEW.fin)
    );
END;

CREATE TRIGGER vida_equipo_ciclos_esterilizacion_insert
AFTER INSERT ON ciclos_esterilizacion
BEGIN
    SELECT RAISE(ABORT, 'Intervalo fuera de la vida del equipo') WHERE NOT EXISTS (SELECT 1 FROM equipos e WHERE e.id=NEW.equipo_id
        AND NEW.inicio >= e.fecha_alta || ' 00:00:00'
        AND (e.fecha_baja IS NULL OR
            (NEW.fin IS NOT NULL AND NEW.fin <= e.fecha_baja || ' 00:00:00')));
END;

CREATE TRIGGER vida_equipo_ciclos_esterilizacion_update
AFTER UPDATE ON ciclos_esterilizacion
BEGIN
    SELECT RAISE(ABORT, 'Intervalo fuera de la vida del equipo') WHERE NOT EXISTS (SELECT 1 FROM equipos e WHERE e.id=NEW.equipo_id
        AND NEW.inicio >= e.fecha_alta || ' 00:00:00'
        AND (e.fecha_baja IS NULL OR
            (NEW.fin IS NOT NULL AND NEW.fin <= e.fecha_baja || ' 00:00:00')));
END;

CREATE TRIGGER proteger_historial_equipo
AFTER UPDATE ON equipos
BEGIN
    SELECT RAISE(ABORT, 'Cambio de alta/baja incompatible con historial') WHERE EXISTS (SELECT 1 FROM ubicaciones_equipo x WHERE x.equipo_id=NEW.id
        AND (x.desde < NEW.fecha_alta || ' 00:00:00'
        OR (NEW.fecha_baja IS NOT NULL AND
           (x.hasta IS NULL OR x.hasta > NEW.fecha_baja || ' 00:00:00'))));
    SELECT RAISE(ABORT, 'Cambio de alta/baja incompatible con historial') WHERE EXISTS (SELECT 1 FROM indisponibilidades x WHERE x.equipo_id=NEW.id
        AND (x.inicio < NEW.fecha_alta || ' 00:00:00'
        OR (NEW.fecha_baja IS NOT NULL AND
           (x.fin IS NULL OR x.fin > NEW.fecha_baja || ' 00:00:00'))));
    SELECT RAISE(ABORT, 'Cambio de alta/baja incompatible con historial') WHERE EXISTS (SELECT 1 FROM ciclos_esterilizacion x WHERE x.equipo_id=NEW.id
        AND (x.inicio < NEW.fecha_alta || ' 00:00:00'
        OR (NEW.fecha_baja IS NOT NULL AND
           (x.fin IS NULL OR x.fin > NEW.fecha_baja || ' 00:00:00'))));
END;

CREATE TRIGGER ciclo_metodo_equipo_insert
AFTER INSERT ON ciclos_esterilizacion
BEGIN
    SELECT RAISE(ABORT, 'Metodo incompatible con el equipo') WHERE NOT EXISTS (SELECT 1 FROM esterilizadores e WHERE e.equipo_id=NEW.equipo_id AND e.metodo=NEW.metodo);
END;

CREATE TRIGGER ciclo_metodo_equipo_update
AFTER UPDATE ON ciclos_esterilizacion
BEGIN
    SELECT RAISE(ABORT, 'Metodo incompatible con el equipo') WHERE NOT EXISTS (SELECT 1 FROM esterilizadores e WHERE e.equipo_id=NEW.equipo_id AND e.metodo=NEW.metodo);
END;

CREATE TRIGGER proteger_esterilizador_update
AFTER UPDATE ON esterilizadores
BEGIN
    SELECT RAISE(ABORT, 'No se puede invalidar el metodo de ciclos existentes') WHERE EXISTS (SELECT 1 FROM ciclos_esterilizacion c WHERE c.equipo_id=OLD.equipo_id) AND (NEW.equipo_id<>OLD.equipo_id OR NEW.metodo<>OLD.metodo);
END;

CREATE TRIGGER proteger_esterilizador_delete
AFTER DELETE ON esterilizadores
BEGIN
    SELECT RAISE(ABORT, 'No se puede invalidar el metodo de ciclos existentes') WHERE EXISTS (SELECT 1 FROM ciclos_esterilizacion c WHERE c.equipo_id=OLD.equipo_id);
END;

CREATE TRIGGER disponibilidad_ciclos_esterilizacion_insert
AFTER INSERT ON ciclos_esterilizacion
BEGIN
    SELECT RAISE(ABORT, 'Ciclo e indisponibilidad superpuestos') WHERE EXISTS (
        SELECT 1 FROM indisponibilidades x WHERE x.equipo_id=NEW.equipo_id
        AND (x.fin IS NULL OR NEW.inicio < x.fin) AND (NEW.fin IS NULL OR x.inicio < NEW.fin)
    );
END;

CREATE TRIGGER disponibilidad_ciclos_esterilizacion_update
AFTER UPDATE ON ciclos_esterilizacion
BEGIN
    SELECT RAISE(ABORT, 'Ciclo e indisponibilidad superpuestos') WHERE EXISTS (
        SELECT 1 FROM indisponibilidades x WHERE x.equipo_id=NEW.equipo_id
        AND (x.fin IS NULL OR NEW.inicio < x.fin) AND (NEW.fin IS NULL OR x.inicio < NEW.fin)
    );
END;

CREATE TRIGGER disponibilidad_indisponibilidades_insert
AFTER INSERT ON indisponibilidades
BEGIN
    SELECT RAISE(ABORT, 'Ciclo e indisponibilidad superpuestos') WHERE EXISTS (
        SELECT 1 FROM ciclos_esterilizacion x WHERE x.equipo_id=NEW.equipo_id
        AND (x.fin IS NULL OR NEW.inicio < x.fin) AND (NEW.fin IS NULL OR x.inicio < NEW.fin)
    );
END;

CREATE TRIGGER disponibilidad_indisponibilidades_update
AFTER UPDATE ON indisponibilidades
BEGIN
    SELECT RAISE(ABORT, 'Ciclo e indisponibilidad superpuestos') WHERE EXISTS (
        SELECT 1 FROM ciclos_esterilizacion x WHERE x.equipo_id=NEW.equipo_id
        AND (x.fin IS NULL OR NEW.inicio < x.fin) AND (NEW.fin IS NULL OR x.inicio < NEW.fin)
    );
END;

CREATE TRIGGER validar_medicion_insert
AFTER INSERT ON mediciones_ciclo
BEGIN
    SELECT RAISE(ABORT, 'Medicion fuera del ciclo') WHERE NOT EXISTS (SELECT 1 FROM ciclos_esterilizacion c WHERE c.id=NEW.ciclo_id
        AND NEW.momento>=c.inicio AND (c.fin IS NULL OR NEW.momento<=c.fin));
    SELECT RAISE(ABORT, 'Parametro no configurado para el metodo') WHERE NOT EXISTS (SELECT 1 FROM ciclos_esterilizacion c JOIN parametros_metodo p
        ON p.metodo=c.metodo WHERE c.id=NEW.ciclo_id AND p.parametro_id=NEW.parametro_id);
    SELECT RAISE(ABORT, 'Valor no finito') WHERE abs(NEW.valor)>1.7976931348623157e308;
END;

CREATE TRIGGER validar_medicion_update
AFTER UPDATE ON mediciones_ciclo
BEGIN
    SELECT RAISE(ABORT, 'Medicion fuera del ciclo') WHERE NOT EXISTS (SELECT 1 FROM ciclos_esterilizacion c WHERE c.id=NEW.ciclo_id
        AND NEW.momento>=c.inicio AND (c.fin IS NULL OR NEW.momento<=c.fin));
    SELECT RAISE(ABORT, 'Parametro no configurado para el metodo') WHERE NOT EXISTS (SELECT 1 FROM ciclos_esterilizacion c JOIN parametros_metodo p
        ON p.metodo=c.metodo WHERE c.id=NEW.ciclo_id AND p.parametro_id=NEW.parametro_id);
    SELECT RAISE(ABORT, 'Valor no finito') WHERE abs(NEW.valor)>1.7976931348623157e308;
END;

CREATE TRIGGER proteger_mediciones_del_ciclo
AFTER UPDATE ON ciclos_esterilizacion
BEGIN
    SELECT RAISE(ABORT, 'Cambio de ciclo deja mediciones fuera') WHERE EXISTS (SELECT 1 FROM mediciones_ciclo m WHERE m.ciclo_id=NEW.id
        AND (m.momento<NEW.inicio OR (NEW.fin IS NOT NULL AND m.momento>NEW.fin)));
    SELECT RAISE(ABORT, 'Cambio de metodo incompatible con mediciones') WHERE EXISTS (SELECT 1 FROM mediciones_ciclo m WHERE m.ciclo_id=NEW.id
        AND NOT EXISTS (SELECT 1 FROM parametros_metodo p
        WHERE p.metodo=NEW.metodo AND p.parametro_id=m.parametro_id));
END;

CREATE TRIGGER proteger_parametros_metodo_update
AFTER UPDATE ON parametros_metodo
BEGIN
    SELECT RAISE(ABORT, 'Configuracion utilizada por mediciones') WHERE EXISTS (SELECT 1 FROM mediciones_ciclo m JOIN ciclos_esterilizacion c
        ON c.id=m.ciclo_id WHERE c.metodo=OLD.metodo AND m.parametro_id=OLD.parametro_id) AND (NEW.metodo<>OLD.metodo OR NEW.parametro_id<>OLD.parametro_id);
END;

CREATE TRIGGER proteger_parametros_metodo_delete
AFTER DELETE ON parametros_metodo
BEGIN
    SELECT RAISE(ABORT, 'Configuracion utilizada por mediciones') WHERE EXISTS (SELECT 1 FROM mediciones_ciclo m JOIN ciclos_esterilizacion c
        ON c.id=m.ciclo_id WHERE c.metodo=OLD.metodo AND m.parametro_id=OLD.parametro_id);
END;

CREATE TRIGGER proteger_unidades
AFTER UPDATE ON parametros
BEGIN
    SELECT RAISE(ABORT, 'No reinterpretar parametros con mediciones existentes') WHERE (NEW.unidad<>OLD.unidad OR NEW.codigo<>OLD.codigo OR NEW.nombre<>OLD.nombre)
    AND EXISTS (SELECT 1 FROM mediciones_ciclo m WHERE m.parametro_id=OLD.id);
END;
