# pipeline

Python: descarga datos abiertos y genera terreno, calles y edificios.

```bash
python3 -m venv .venv
.venv/bin/pip install -r pipeline/requirements.txt
.venv/bin/python pipeline/terreno.py
.venv/bin/python pipeline/edificios.py
```

`terreno.py` genera los 4 bloques del centro (1 km²) en `salida/bloques/`. Para más
zona: `--i -3 2 --j -3 2`. La primera vez descarga cerca de 10 MB por hoja.

`edificios.py` genera los edificios aparte, en `salida/edificios/`, con la misma
posición por bloque. Unirlos en un solo `.glb` es la tarea `exportar-bloques`.
`edificios.json` lista cada edificio con su altura y el origen de ese dato.

## Módulos

| Archivo | Qué ofrece |
|---|---|
| `contrato.py` | Origen, tamaño de bloque y nombres |
| `glb.py` | `escribir_glb(ruta, {"terreno": Malla, "calles": Malla})` |
| `terreno.py` | `malla_bloque(...)` y `Terreno.altura(este, norte)` |
| `edificios.py` | `generar(...)` y `malla_edificios(...)` |

Calles y edificios deben apoyarse con `Terreno.altura`.

## Fuentes

| Dato | Fuente | Condiciones |
|---|---|---|
| Relieve | INEGI, MDE LiDAR de terreno, 5 m, vuelo de 2009, carta E14B27 | [Términos de libre uso](https://www.inegi.org.mx/inegi/terminos.html): citar a INEGI |
| Contornos de edificios | OpenStreetMap, vía Overpass | [ODbL](https://www.openstreetmap.org/copyright): mostrar "© OpenStreetMap contributors" |

- Datum ITRF92: se usa como WGS84; la diferencia no se nota a esta escala.
- Alturas NAVD88, en metros sobre el nivel del mar.
- Altura de edificio = modelo de superficie menos terreno, mediana del interior.
  Lo construido después de 2009 usa etiquetas de OSM o 2 pisos estimados.
- Techos planos: el LiDAR de 5 m no alcanza para tejados, torres ni cúpulas.
- En el km² del centro, OSM solo tiene 254 edificios útiles (13 % del suelo).
  El 85 % de las celdas que el LiDAR ve a más de 2.5 m no tiene contorno; ahí
  se mezclan árboles y edificios faltantes.
- Solo cubre la carta E14B27. Fuera de ella el script avisa y se detiene.
