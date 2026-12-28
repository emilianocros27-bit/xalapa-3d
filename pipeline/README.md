# pipeline

Python: descarga datos abiertos y genera terreno, calles y edificios.

```bash
python3 -m venv .venv
.venv/bin/pip install -r pipeline/requirements.txt
.venv/bin/python pipeline/exportar.py --zona -1 -1 0 0
```

Eso genera el centro (1 km²) con terreno, calles y edificios juntos. Sin `--zona`
genera todo el municipio de Xalapa y su orilla urbana. Si se interrumpe, repetir con
`--continuar`. Deja dos versiones de cada bloque: `salida/bloques/` (completa) y
`salida/lejos/` (ligera, para verla a distancia).

Ciudad completa: 1,084 bloques (271 km²) y 169,296 edificios, 96,305 con altura
medida; el resto, estimada. Ocupa cerca de 1 GB más 0.5 GB de datos descargados.

`alturas.py` escribe el relieve en una sola rejilla para Terrain3D, en
`salida/terreno/`. Acepta el mismo `--zona`; sin él cubre toda la ciudad (46 MB).

Para trabajar una sola capa:

`terreno.py` escribe solo el relieve en `salida/bloques/` y reemplaza los bloques
completos de esa zona. Para más zona: `--i -3 2 --j -3 2`. La primera vez descarga
cerca de 10 MB por hoja.

`edificios.py` y `calles.py` generan lo suyo aparte, en `salida/edificios/` y
`salida/calles/`, con la misma posición por bloque.
`edificios.json` lista cada edificio con su altura y el origen de ese dato.

## Módulos

| Archivo | Qué ofrece |
|---|---|
| `contrato.py` | Origen, tamaño de bloque y nombres |
| `glb.py` | `escribir_glb(ruta, {"terreno": Malla, "calles": Malla})` |
| `terreno.py` | `malla_bloque(...)` y `Terreno.altura(este, norte)` |
| `edificios.py` | `generar(...)` y `malla_edificios(...)` |
| `calles.py` | `generar(...)`: calzada, banquetas, plazas, escalinatas y pintura |
| `exportar.py` | Une todo por bloque, en versión completa y lejana |
| `alturas.py` | Rejilla de alturas para Terrain3D |
| `overture.py` | `descargar(tipo, zona)`, con versión fija y copia local |

El nodo `calles` trae un material con nombre por superficie, para asignarle su
shader en Godot: `asfalto`, `concreto`, `adoquin`, `escalones`, `andador`,
`banqueta`, `guarnicion`, `pintura_blanca`, `pintura_amarilla`. No hay UV: usar
mapeo por posición (triplanar).

Los edificios se apoyan con `Terreno.altura`; las calles, con `Terreno.altura_malla`,
que da la altura exacta del triángulo del suelo.

## Fuentes

| Dato | Fuente | Condiciones |
|---|---|---|
| Relieve | INEGI, MDE LiDAR de terreno, 5 m, vuelo de 2009, cartas E14B27 y E14B37 | [Términos de libre uso](https://www.inegi.org.mx/inegi/terminos.html): citar a INEGI |
| Contornos de edificios, calles y plazas | [Overture Maps](https://overturemaps.org), versión 2026-12-16.0: OpenStreetMap, Microsoft y Google | ODbL: mostrar "© OpenStreetMap contributors, Overture Maps Foundation, Microsoft, Google" |

- Datum ITRF92: se usa como WGS84; la diferencia no se nota a esta escala.
- Alturas NAVD88, en metros sobre el nivel del mar.
- Edificios que Overture no trae: lista `AGREGADOS` de `edificios.py`, trazada a
  mano sobre el LiDAR de INEGI.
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
- Solo cubre las cartas E14B27 y E14B37. Fuera de ella el script avisa y se detiene.
