# pipeline

Python: descarga datos abiertos y genera terreno, calles y edificios.

```bash
python3 -m venv .venv
.venv/bin/pip install -r pipeline/requirements.txt
.venv/bin/python pipeline/terreno.py
```

Eso genera los 4 bloques del centro (1 km²) en `salida/bloques/`. Para más
zona: `--i -3 2 --j -3 2`. La primera vez descarga cerca de 10 MB por hoja.

## Módulos

| Archivo | Qué ofrece |
|---|---|
| `contrato.py` | Origen, tamaño de bloque y nombres |
| `glb.py` | `escribir_glb(ruta, {"terreno": Malla, "calles": Malla})` |
| `terreno.py` | `malla_bloque(...)` y `Terreno.altura(este, norte)` |

Calles y edificios deben apoyarse con `Terreno.altura`.

## Fuentes

| Dato | Fuente | Condiciones |
|---|---|---|
| Relieve | INEGI, MDE LiDAR de terreno, 5 m, vuelo de 2009, carta E14B27 | [Términos de libre uso](https://www.inegi.org.mx/inegi/terminos.html): citar a INEGI |

- Datum ITRF92: se usa como WGS84; la diferencia no se nota a esta escala.
- Alturas NAVD88, en metros sobre el nivel del mar.
- Es el suelo sin edificios ni árboles. INEGI también publica el modelo de
  *superficie*; restarle el terreno da la altura de los edificios.
- Solo cubre la carta E14B27. Fuera de ella el script avisa y se detiene.
