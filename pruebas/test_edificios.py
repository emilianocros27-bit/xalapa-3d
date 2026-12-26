"""Pruebas sin internet: edificios y relieves inventados."""
import sys
import unittest
from pathlib import Path

import numpy as np
from shapely.geometry import Polygon, box
from shapely.geometry.polygon import orient

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "pipeline"))
from contrato import H0  # noqa: E402
from edificios import (A_GEO, ALTO_MINIMO, CIMIENTO, Edificio, asignar_alturas,  # noqa: E402
                       leer_edificios, malla_edificios, quitar_repetidos)
from terreno import Terreno  # noqa: E402

E, N = 718100.0, 2160600.0


def rejilla(formula):
    e, n = np.meshgrid(np.arange(718002.5, 718400, 5), np.arange(2160502.5, 2160900, 5))
    return Terreno(718002.5, 2160502.5, formula(e, n) * np.ones_like(e))


def geo(poligono):
    lon, lat = A_GEO.transform(*zip(*poligono))
    return [{"lon": a, "lat": b} for a, b in zip(lon, lat)]


def cuadro(lado, x=E, y=N):
    return box(x, y, x + lado, y + lado)


def volumen(m):
    a, b, c = (m.posiciones[m.triangulos[:, k]] for k in range(3))
    return np.einsum("ij,ij->i", a, np.cross(b, c)).sum() / 6


class PruebaEdificios(unittest.TestCase):
    def altura(self, suelo, sup, contorno=None, **etiquetas):
        e = Edificio("way/1", orient(contorno or cuadro(30)), {k.replace("__", ":"): v for k, v in etiquetas.items()})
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
        self.assertEqual((lambda e: (e.origen, round(e.alto, 6)))(self.altura(plano, plano, building__levels="4")), ("osm", 12))
        self.assertEqual(self.altura(plano, plano, height="7.5 m").alto, 7.5)
        self.assertEqual(self.altura(plano, plano, building__levels="varios").origen, "estimado")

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
            e = Edificio("way/1", orient(p), base=H0, techo=H0 + 10)
            m = malla_edificios([e], 0, 0)
            self.assertAlmostEqual(volumen(m), p.area * 10, delta=1e-3)
            a, b, c = (m.posiciones[m.triangulos[:, k]] for k in range(3))
            cara = np.cross(b - a, c - a)
            self.assertTrue((np.einsum("ij,ij->i", cara, m.normales[m.triangulos[:, 0]]) > 0).all())
            np.testing.assert_allclose(m.posiciones.min(0), [100, 0, -130], atol=1e-6)

    def test_lectura_osm(self):
        ext = list(cuadro(30).exterior.coords)
        hueco = list(box(E + 10, N + 10, E + 20, N + 20).exterior.coords)
        elementos = [
            {"type": "relation", "id": 7, "tags": {"building": "yes"}, "members": [
                {"type": "way", "role": "outer", "geometry": geo(ext[:3])},
                {"type": "way", "role": "outer", "geometry": geo(ext[2:])},
                {"type": "way", "role": "inner", "geometry": geo(hueco)}]},
            {"type": "way", "id": 8, "tags": {"building": "roof"}, "geometry": geo(cuadro(20, E + 50).exterior.coords)},
            {"type": "way", "id": 9, "tags": {"building": "yes"}, "geometry": geo(ext[:3])},
        ]
        lista = leer_edificios(elementos)
        self.assertEqual([e.id for e in lista], ["relation/7"])
        self.assertAlmostEqual(lista[0].contorno.area, 800, delta=0.5)

    def test_repetidos(self):
        a, b, c = Edificio("way/1", cuadro(30)), Edificio("way/2", cuadro(28)), Edificio("way/3", cuadro(30, E + 25))
        self.assertEqual({e.id for e in quitar_repetidos([b, a, c])}, {"way/1", "way/3"})


if __name__ == "__main__":
    unittest.main()
