"""Pruebas de integridad en memoria: no modifica clinica.db."""
from pathlib import Path
import sqlite3
import unittest

ROOT = Path(__file__).resolve().parent


class Integridad(unittest.TestCase):
    def setUp(self):
        self.db = sqlite3.connect(":memory:")
        self.db.executescript((ROOT / "schema.sql").read_text(encoding="utf-8"))
        self.db.executescript((ROOT / "datos_ejemplo.sql").read_text(encoding="utf-8"))

    def tearDown(self):
        self.db.close()

    def test_casos_invalidos(self):
        cases = [
            ("lectura anterior", "UPDATE mediciones_ciclo SET momento='2026-10-18 08:00:00' WHERE id=1"),
            ("lectura posterior", "UPDATE mediciones_ciclo SET momento='2026-10-19 09:00:01' WHERE id=1"),
            ("insertar lectura fuera", """INSERT INTO mediciones_ciclo(ciclo_id,parametro_id,momento,valor)
                VALUES(1,1,'2026-10-19 09:00:01',25)"""),
            ("reducir ciclo", "UPDATE ciclos_esterilizacion SET fin='2026-10-19 08:01:00' WHERE id=1"),
            ("mover inicio", "UPDATE ciclos_esterilizacion SET inicio='2026-10-19 08:01:00' WHERE id=1"),
            ("metodo del ciclo", "UPDATE ciclos_esterilizacion SET metodo='calor_seco' WHERE id=1"),
            ("metodo del equipo", "UPDATE esterilizadores SET metodo='calor_seco' WHERE equipo_id=1"),
            ("quitar esterilizador", "DELETE FROM esterilizadores WHERE equipo_id=1"),
            ("parametro incompatible", """INSERT INTO mediciones_ciclo(ciclo_id,parametro_id,momento,valor)
                SELECT c.id,p.id,c.inicio,50 FROM ciclos_esterilizacion c CROSS JOIN parametros p
                WHERE c.codigo='CIC-006' AND p.codigo='HR'"""),
            ("eliminar compatibilidad", """DELETE FROM parametros_metodo
                WHERE metodo='vapor' AND parametro_id=1"""),
            ("editar compatibilidad", """UPDATE parametros_metodo SET metodo='calor_seco'
                WHERE metodo='oxido_etileno' AND parametro_id=3"""),
            ("reinterpretar unidad", "UPDATE parametros SET unidad='F' WHERE codigo='TEMP'"),
            ("ciclo durante indisponibilidad", """INSERT INTO ciclos_esterilizacion
                (codigo,equipo_id,metodo,programa,inicio,fin,estado)
                VALUES('MALO',2,'vapor','Prueba','2026-10-20 08:00:00','2026-10-20 09:00:00','finalizado')"""),
            ("indisponibilidad durante ciclo", """INSERT INTO indisponibilidades(equipo_id,inicio,fin,motivo)
                VALUES(1,'2026-10-19 08:15:00','2026-10-19 08:30:00','Prueba')"""),
            ("modificar indisponibilidad", """UPDATE indisponibilidades SET inicio='2026-10-19 08:00:00',
                fin='2026-10-19 08:30:00' WHERE id=1"""),
            ("ciclos superpuestos", """INSERT INTO ciclos_esterilizacion
                (codigo,equipo_id,metodo,programa,inicio,fin,estado)
                VALUES('MALO',1,'vapor','Prueba','2026-10-19 08:30:00','2026-10-19 09:30:00','finalizado')"""),
            ("actualizar ciclo superpuesto", """UPDATE ciclos_esterilizacion
                SET inicio='2026-10-19 08:30:00' WHERE codigo='CIC-002'"""),
            ("ubicaciones superpuestas", """INSERT INTO ubicaciones_equipo(equipo_id,sector_id,desde,hasta)
                VALUES(1,1,'2026-01-11 09:00:00','2026-01-11 10:00:00')"""),
            ("editar ubicacion superpuesta", """UPDATE ubicaciones_equipo
                SET hasta='2026-01-12 10:01:00' WHERE id=1"""),
            ("indisponibilidades superpuestas", """INSERT INTO indisponibilidades(equipo_id,inicio,fin,motivo)
                VALUES(1,'2026-03-05 10:00:00','2026-03-05 12:00:00','Prueba')"""),
            ("antes de alta", """INSERT INTO indisponibilidades(equipo_id,inicio,fin,motivo)
                VALUES(1,'2025-01-01 10:00:00','2025-01-01 12:00:00','Prueba')"""),
            ("alterar alta historica", "UPDATE equipos SET fecha_alta='2026-02-01' WHERE id=1"),
            ("baja con historial abierto", "UPDATE equipos SET fecha_baja='2026-11-01' WHERE id=1"),
            ("fecha imposible", "UPDATE mediciones_ciclo SET momento='2026-02-30 08:00:00' WHERE id=1"),
            ("hora imposible", "UPDATE mediciones_ciclo SET momento='2026-10-19 24:00:00' WHERE id=1"),
            ("fecha abreviada", "UPDATE equipos SET fecha_alta='2026-1-1' WHERE id=1"),
            ("fecha nula", "UPDATE mediciones_ciclo SET momento=NULL WHERE id=1"),
            ("lectura duplicada", """INSERT INTO mediciones_ciclo(ciclo_id,parametro_id,momento,valor)
                SELECT ciclo_id,parametro_id,momento,valor FROM mediciones_ciclo LIMIT 1"""),
            ("infinito", "UPDATE mediciones_ciclo SET valor=1e999 WHERE id=1"),
        ]
        for name, sql in cases:
            with self.subTest(name=name):
                self.db.execute("SAVEPOINT caso")
                try:
                    with self.assertRaises(sqlite3.IntegrityError):
                        self.db.execute(sql)
                finally:
                    self.db.execute("ROLLBACK TO caso")
                    self.db.execute("RELEASE caso")

    def test_limites_validos_y_nulos(self):
        # Se admite lectura al fin del ciclo; contigüidad no es solapamiento.
        self.db.execute("""INSERT INTO mediciones_ciclo(ciclo_id,parametro_id,momento,valor)
            VALUES(1,1,'2026-10-19 09:00:00',30)""")
        self.db.execute("""INSERT INTO ciclos_esterilizacion
            (codigo,equipo_id,metodo,programa,inicio,fin,estado)
            VALUES('CONTIGUO',1,'vapor','Prueba','2026-10-19 09:00:00','2026-10-19 10:00:00','finalizado')""")
        self.db.execute("""INSERT INTO ciclos_esterilizacion
            (codigo,equipo_id,metodo,programa,inicio)
            VALUES('ABIERTO',1,'vapor','Prueba','2026-10-21 08:00:00')""")
        ciclo = self.db.execute("SELECT id FROM ciclos_esterilizacion WHERE codigo='ABIERTO'").fetchone()[0]
        self.db.execute("INSERT INTO mediciones_ciclo(ciclo_id,parametro_id,momento,valor) VALUES(?,1,?,25)",
                        (ciclo, "2026-10-21 08:01:00"))
        self.db.execute("UPDATE ciclos_esterilizacion SET fin='2026-10-21 08:02:00',estado='finalizado' WHERE id=?", (ciclo,))
        self.assertFalse(self.db.execute("PRAGMA foreign_key_check").fetchall())

    def test_datos_y_consultas(self):
        self.assertEqual(self.db.execute("SELECT count(*) FROM equipos").fetchone()[0], 4)
        self.assertEqual(self.db.execute("SELECT count(*) FROM ciclos_esterilizacion").fetchone()[0], 7)
        self.assertEqual(self.db.execute("SELECT count(*) FROM mediciones_ciclo").fetchone()[0], 21)
        self.assertEqual(self.db.execute("PRAGMA integrity_check").fetchone()[0], "ok")
        self.assertFalse(self.db.execute("PRAGMA foreign_key_check").fetchall())
        # El archivo final incluye lecturas y operaciones demostrativas con ROLLBACK.
        original = list(self.db.iterdump())
        self.db.executescript((ROOT / "queries.sql").read_text(encoding="utf-8"))
        self.assertEqual(list(self.db.iterdump()), original)
        self.assertFalse(self.db.in_transaction)
        self.assertEqual(self.db.execute("SELECT count(*) FROM sqlite_temp_master").fetchone()[0], 0)

    def test_operaciones_demostracion_no_modifican_datos(self):
        original = list(self.db.iterdump())
        for path in sorted((ROOT / "operaciones").glob("*.sql")):
            with self.subTest(archivo=path.name):
                self.db.executescript(path.read_text(encoding="utf-8"))
                self.assertEqual(list(self.db.iterdump()), original)
                self.assertFalse(self.db.in_transaction)
                self.assertEqual(self.db.execute("SELECT count(*) FROM sqlite_temp_master").fetchone()[0], 0)

    def test_operaciones_confirmadas(self):
        for path in sorted((ROOT / "operaciones").glob("*.sql")):
            script = path.read_text(encoding="utf-8")
            head, end = script.rsplit("ROLLBACK;", 1)
            self.db.executescript(head + "COMMIT;" + end)
        actual = self.db.execute("""SELECT s.codigo FROM ubicaciones_equipo u
            JOIN equipos e ON e.id=u.equipo_id JOIN sectores s ON s.id=u.sector_id
            WHERE e.codigo_inventario='EST-003' AND u.hasta IS NULL""").fetchone()
        self.assertEqual(actual, ("IC",))
        history = self.db.execute("""SELECT count(*) FROM ubicaciones_equipo
            WHERE equipo_id=(SELECT id FROM equipos WHERE codigo_inventario='EST-003')""").fetchone()[0]
        self.assertEqual(history, 2)
        self.assertEqual(self.db.execute("""SELECT o.estado,r.codigo FROM ordenes_mantenimiento o
            JOIN responsables r ON r.id=o.responsable_id WHERE o.codigo='OM-002'""").fetchone(),
            ("en_curso", "TEC-002"))
        self.assertEqual(self.db.execute("SELECT estado,cierre FROM ordenes_mantenimiento WHERE codigo='OM-004'").fetchone(),
                         ("cerrada", "2026-10-20 11:00:00"))
        self.assertFalse(self.db.execute("PRAGMA foreign_key_check").fetchall())
        # Volver a asignar/cerrar y trasladar al mismo sector debe fallar sin cambios parciales.
        baseline = list(self.db.iterdump())
        for path in sorted((ROOT / "operaciones").glob("*.sql")):
            with self.subTest(repeticion=path.name):
                with self.assertRaises(sqlite3.IntegrityError):
                    self.db.executescript(path.read_text(encoding="utf-8"))
                self.assertFalse(self.db.in_transaction)
                self.assertEqual(list(self.db.iterdump()), baseline)

    def test_destino_inexistente_no_cierra_ubicacion(self):
        script = (ROOT / "operaciones/01_trasladar_equipo.sql").read_text(encoding="utf-8")
        original = list(self.db.iterdump())
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.executescript(script.replace("'IC'", "'NO-EXISTE'"))
        self.assertFalse(self.db.in_transaction)
        self.assertEqual(list(self.db.iterdump()), original)

    def test_vencidos(self):
        rows = self.db.execute("""SELECT codigo FROM ordenes_mantenimiento
            WHERE estado IN ('pendiente','en_curso') AND fecha_programada IS NOT NULL
            AND fecha_programada<'2026-10-20 12:00:00' ORDER BY fecha_programada""").fetchall()
        self.assertEqual(rows, [("OM-004",)])


if __name__ == "__main__":
    unittest.main(verbosity=2)
