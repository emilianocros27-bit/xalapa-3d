"""Pruebas sin internet de la copia local por paños."""
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import numpy as np
import shapely

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "pipeline"))
import overture  # noqa: E402


def fila(ident, caja):
    geo = shapely.transform(shapely.box(*caja), lambda p: np.column_stack(overture.A_GEO.transform(p[:, 0], p[:, 1])))
    return {"id": ident, "geometry": shapely.to_wkb(geo).hex()}


class PruebaOverture(unittest.TestCase):
    def test_panos(self):
        filas = [fila("b", (718100, 2160100, 718110, 2160110)), fila("a", (717990, 2160500, 718010, 2160510)),
                 fila("lejos", (719500, 2161500, 719510, 2161510))]
        llamadas = []

        def bajar(tipo, caja):
            llamadas.append(tipo)
            return filas
        with tempfile.TemporaryDirectory() as d, mock.patch.object(overture, "DATOS", Path(d)):
            overture._leer.cache_clear()
            zona = (717900, 2160050, 718200, 2160600)  # cruza dos paños
            overture.preparar("building", zona, bajar)
            overture.preparar("building", zona, bajar)
            self.assertEqual(len(llamadas), 1)
            self.assertEqual([f["id"] for f in overture.descargar("building", zona)], ["a", "b"])
            overture._leer.cache_clear()


if __name__ == "__main__":
    unittest.main()
