# pipeline

Python: descarga datos abiertos y genera terreno, calles y edificios.

```bash
python3 -m venv .venv
.venv/bin/pip install -r pipeline/requirements.txt
.venv/bin/python pipeline/terreno.py
.venv/bin/python pipeline/edificios.py
.venv/bin/python pipeline/calles.py
```

`terreno.py` genera los 4 bloques del centro (1 km²) en `salida/bloques/`. Para más
zona: `--i -3 2 --j -3 2`. La primera vez descarga cerca de 10 MB por hoja.

`edificios.py` y `calles.py` generan lo suyo aparte, en `salida/edificios/` y
`salida/calles/`, con la misma posición por bloque. Unirlos en un solo `.glb` es la tarea `exportar-bloques`.
`edificios.json` lista cada edificio con su altura y el origen de ese dato.

## Módulos

| Archivo | Qué ofrece |
|---|---|
| `contrato.py` | Origen, tamaño de bloque y nombres |
| `glb.py` | `escribir_glb(ruta, {"terreno": Malla, "calles": Malla})` |
| `terreno.py` | `malla_bloque(...)` y `Terreno.altura(este, norte)` |
| `edificios.py` | `generar(...)` y `malla_edificios(...)` |
| `calles.py` | `generar(...)`: calzada, banquetas, plazas, escalinatas y pintura |
| `overture.py` | `descargar(tipo, zona, columnas)`, con versión fija |

El nodo `calles` trae un material con nombre por superficie, para asignarle su
shader en Godot: `asfalto`, `concreto`, `adoquin`, `escalones`, `andador`,
`banqueta`, `guarnicion`, `pintura_blanca`, `pintura_amarilla`. No hay UV: usar
mapeo por posición (triplanar).

Calles y edificios deben apoyarse con `Terreno.altura`.

## Fuentes

| Dato | Fuente | Condiciones |
|---|---|---|
| Relieve | INEGI, MDE LiDAR de terreno, 5 m, vuelo de 2009, carta E14B27 | [Términos de libre uso](https://www.inegi.org.mx/inegi/terminos.html): citar a INEGI |
| Contornos de edificios, calles y plazas | [Overture Maps](https://overturemaps.org), versión 2026-12-16.0: OpenStreetMap, Microsoft y Google | ODbL: mostrar "© OpenStreetMap contributors, Overture Maps Foundation, Microsoft, Google" |

- Datum ITRF92: se usa como WGS84; la diferencia no se nota a esta escala.
- Alturas NAVD88, en metros sobre el nivel del mar.
- Altura de edificio = modelo de superficie menos terreno, mediana del interior.
  Lo construido después de 2009 usa los pisos de Overture o 2 pisos estimados.
- Contornos de satélite demasiado altos para su tamaño se tratan como árbol
  encima del techo y usan altura estimada.
- Techos planos: el LiDAR de 5 m no alcanza para tejados, torres ni cúpulas.
- Km² del centro: 1,824 edificios que cubren 42 % del suelo; 1,559 con altura
  medida. Los contornos de satélite pueden fallar: revisar al hacer cada zona.
- Calles: ancho estimado según tipo y sentido; asfalto o concreto, supuesto por
  tipo. Los puentes van pegados al suelo y los túneles se omiten.
- La versión de Overture es fija (`VERSION` en `overture.py`) para que ambos
  generen lo mismo. Overture retira versiones viejas: habrá que actualizarla.
- Solo cubre la carta E14B27. Fuera de ella el script avisa y se detiene.
