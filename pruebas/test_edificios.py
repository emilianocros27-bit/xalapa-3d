"""Pruebas sin internet: edificios y relieves inventados."""
import sys
import tempfile
import unittest
from pathlib import Path

import numpy as np
import shapely
from shapely.geometry import Polygon, box
from shapely.geometry.polygon import orient

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "pipeline"))
from contrato import H0  # noqa: E402
from edificios import (AGREGADOS, ALTO_MINIMO, CIMIENTO, Edificio, agregados, asignar_alturas,  # noqa: E402
                       despejados, leer_edificios, malla_edificios, quitar_falsos, quitar_repetidos, reemplazados)
from terreno import A_GEO, Terreno  # noqa: E402

E, N = 718100.0, 2160600.0


def rejilla(formula):
    e, n = np.meshgrid(np.arange(718002.5, 718400, 5), np.arange(2160502.5, 2160900, 5))
    return Terreno(718002.5, 2160502.5, formula(e, n) * np.ones_like(e))


def fila(ident, poligono, fuentes, **extra):
    geo = shapely.transform(poligono, lambda p: np.column_stack(A_GEO.transform(p[:, 0], p[:, 1])))
    return {"id": ident, "geometry": shapely.to_wkb(geo).hex(), "sources": fuentes, **extra}


def cuadro(lado, x=E, y=N):
    return box(x, y, x + lado, y + lado)


def volumen(m):
    a, b, c = (m.posiciones[m.triangulos[:, k]] for k in range(3))
    return np.einsum("ij,ij->i", a, np.cross(b, c)).sum() / 6


class PruebaEdificios(unittest.TestCase):
    def altura(self, suelo, sup, **datos):
        e = Edificio("way/1", orient(cuadro(30)), datos)
        asignar_alturas([e], rejilla(suelo), rejilla(sup))
        return e

    def test_altura_medida(self):
        def sup(e, n):
            return 1410 + 9 * ((e > E) & (e < E + 30) & (n > N) & (n < N + 30))
        e = self.altura(lambda e, n: 1410, sup)
        self.assertEqual(e.origen, "lidar")
        self.assertAlmostEqual(e.techo, 1419, places=6)
        self.assertAlmostEqual(e.base, 1410 - CIMIENTO, places=6)

    def test_altura_si_no_existia_en_2009(self):
        plano = lambda e, n: 1410  # noqa: E731
        self.assertEqual((lambda e: (e.origen, round(e.alto, 6)))(self.altura(plano, plano, pisos=4)), ("overture", 12))
        self.assertEqual(self.altura(plano, plano, alto=7.5).alto, 7.5)
        self.assertEqual(self.altura(plano, plano, pisos=None).origen, "estimado")

    def test_arbol_sobre_casa_chica(self):
        def alta(e, n):
            return 1410 + 50
        self.assertEqual(self.altura(lambda e, n: 1410, alta, fuente="Google Open Buildings").origen, "estimado")
        self.assertEqual(self.altura(lambda e, n: 1410, alta, fuente="OpenStreetMap").origen, "lidar")

    def test_ladera_no_entierra_el_techo(self):
        def suelo(e, n):
            return 1410 + 0.3 * (e - E)
        e = self.altura(suelo, lambda a, b: suelo(a, b) + 3)
        self.assertGreaterEqual(e.techo, 1410 + 9 + ALTO_MINIMO - 1e-6)
        self.assertLess(e.base, 1410)

    def test_malla_cerrada_hacia_afuera(self):
        # Con caras bien orientadas, el volumen firmado (sin piso) da el real.
        patio = Polygon(cuadro(30).exterior.coords, [box(E + 10, N + 10, E + 20, N + 20).exterior.coords])
        for p in (cuadro(30), patio, Polygon([(E, N), (E + 30, N), (E + 30, N + 10), (E + 10, N + 10), (E + 10, N + 30), (E, N + 30)])):
            e = Edificio("way/1", orient(p), base=H0, techo=H0 + 10, terreno=rejilla(lambda e, n: H0))
            m = malla_edificios([e], 0, 0)
            self.assertAlmostEqual(volumen(m), p.area * 10, delta=1e-3)
            a, b, c = (m.posiciones[m.triangulos[:, k]] for k in range(3))
            cara = np.cross(b - a, c - a)
            self.assertTrue((np.einsum("ij,ij->i", cara, m.normales[m.triangulos[:, 0]]) > 0).all())
            np.testing.assert_allclose(m.posiciones.min(0), [100, 0, -130], atol=1e-6)

    def test_uv_en_metros_sobre_el_suelo(self):
        def suelo(e, n):
            return 1410 + 0.2 * (e - E)
        e = self.altura(suelo, lambda a, b: suelo(a, b) + 9)
        m = malla_edificios([e], 0, 0)
        muros, techo = np.abs(m.normales[:, 1]) < 0.5, m.normales[:, 1] > 0.5
        x, y = m.posiciones[:, 0] + E - 100, m.posiciones[:, 1] + H0
        np.testing.assert_allclose(m.uv[muros, 1], y[muros] - suelo(x[muros], 0), atol=0.01)
        self.assertLess(m.uv[muros, 1].min(), 0)
        for k in range(0, muros.sum(), 4):
            largo = np.linalg.norm(m.posiciones[k + 1] - m.posiciones[k])
            np.testing.assert_allclose(m.uv[k:k + 4, 0], [0, largo, largo, 0], atol=1e-6)
            np.testing.assert_allclose(m.uv2[k:k + 4, 0], largo, atol=1e-6)
        np.testing.assert_allclose(m.uv[techo], np.column_stack([m.posiciones[techo, 0], -m.posiciones[techo, 2]]))
        self.assertTrue((m.uv2[techo, 0] == 0).all())
        clave = np.unique(m.uv2[:, 1])
        self.assertEqual(len(clave), 1)
        self.assertEqual(int(np.float32(clave[0]) + 0.001), e.pisos)

    def test_lectura_overture(self):
        patio = Polygon(cuadro(30).exterior.coords, [box(E + 10, N + 10, E + 20, N + 20).exterior.coords])
        osm = [{"property": "/properties/height", "dataset": "otro", "record_id": "w9"},
               {"property": "", "dataset": "OpenStreetMap", "record_id": "r7@3"}]
        ml = [{"property": "", "dataset": "Google Open Buildings", "record_id": None}]
        lista = leer_edificios([
            fila("a", patio, osm, names={"primary": "Palacio"}),
            fila("b", cuadro(20, E + 50), ml),
            fila("c", cuadro(20, E + 80), ml, **{"class": "roof"}),
            fila("d", cuadro(20, E + 110), ml, is_underground=True),
            fila("e", cuadro(1, E + 140), ml)])
        self.assertEqual([(e.id, e.datos["nombre"]) for e in lista], [("relation/7", "Palacio"), ("b", "")])
        self.assertAlmostEqual(lista[0].contorno.area, 800, delta=0.5)

    def test_falsos_en_plazas(self):
        satelite, osm = {"fuente": "Google Open Buildings"}, {"fuente": "OpenStreetMap"}
        lista = [Edificio("a", cuadro(5), satelite), Edificio("way/1", cuadro(5), osm), Edificio("b", cuadro(5, E + 100), satelite)]
        self.assertEqual([e.id for e in quitar_falsos(lista, [cuadro(40)])], ["way/1", "b"])

    def test_reemplazados(self):
        with tempfile.TemporaryDirectory() as d:
            (Path(d) / "a.gd").write_text('const REEMPLAZA: Array[String] = ["way/1", "relation/2"]  # nota\n', encoding="utf-8")
            (Path(d) / "b.gd").write_text("const REEMPLAZA: Array[String] = []\nconst OTRO = [\"way/9\"]\n", encoding="utf-8")
            self.assertEqual(reemplazados(Path(d)), {"way/1", "relation/2"})
        self.assertIn("way/1065969984", reemplazados())

    def test_despejados(self):
        base = "const ESTE := 718100.5\nconst NORTE := 2160600.0\nconst ALTURA := 1400.0\nconst ROTACION_Y := 1.5707963\n"
        with tempfile.TemporaryDirectory() as d:
            (Path(d) / "sin.gd").write_text(base, encoding="utf-8")
            self.assertTrue(despejados(Path(d)).is_empty)
            (Path(d) / "con.gd").write_text(base + "const DESPEJA: Array[Array] = [\n\t[Vector2(0, 0), Vector2(10, 0), Vector2(10.0, 4), Vector2(0, 4)],\n]\n", encoding="utf-8")
            # Girado un cuarto: la fachada corre al norte y el fondo queda al oeste.
            np.testing.assert_allclose(despejados(Path(d)).bounds, (718096.5, 2160600, 718100.5, 2160610), atol=1e-3)
            (Path(d) / "mal.gd").write_text(base + "const DESPEJA: Array[Array] = [\n\t[Vector2(0, 0), Vector2(ANCHO, 0), Vector2(1, 4)],\n]\n", encoding="utf-8")
            with self.assertRaises(ValueError):
                despejados(Path(d))
        despejados()

    def test_repetidos(self):
        a, b, c = Edificio("way/1", cuadro(30)), Edificio("way/2", cuadro(28)), Edificio("way/3", cuadro(30, E + 25))
        self.assertEqual({e.id for e in quitar_repetidos([b, a, c])}, {"way/1", "way/3"})

    def test_agregados(self):
        todos = agregados((717000, 2159500, 719000, 2161500))
        self.assertEqual(len({e.id for e in todos}), len(AGREGADOS))
        self.assertTrue(all(e.contorno.is_valid and e.contorno.area > 100 for e in todos))
        self.assertEqual(len(quitar_repetidos(todos)), len(todos))
        self.assertEqual(agregados((700000, 2100000, 700100, 2100100)), [])


if __name__ == "__main__":
    unittest.main()
