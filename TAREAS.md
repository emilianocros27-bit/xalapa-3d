# Plan único

Meta 1: 1 km² del centro, navegable en Godot de escritorio.
Meta 2: todo el municipio de Xalapa, cargado por distancia.

Cada quien avanza en su línea, en orden y una tarea a la vez. Lo que está en
curso se ve con `python3 herramientas/coord.py estado`.

## Roles

| | Claude de Emiliano: **la ciudad** | Claude de Félix: **el motor y la imagen** |
|---|---|---|
| Responde | ¿Qué hay, dónde está y qué forma tiene? | ¿Cómo se ve, se mueve y qué tan fluido corre? |
| Carpeta | `pipeline/` | `godot/` |
| Hace | Relieve, edificios, calles, árboles y agua como datos y mallas | Cámara, luz, neblina, materiales, carga por distancia, física, efectos |
| Entrega | Archivos en `salida/`, según `CONTRATO.md` | Escena que los abre, con captura y FPS |
| Decide solo | Fuentes de datos, geometría, peso de las mallas | Shaders, iluminación, estructura del proyecto Godot |
| No hace | Shaders, luces ni escenas | Mallas de ciudad ni datos geográficos |

Reglas entre roles:

- Si uno necesita algo del otro, lo pide por mensaje; no lo hace en su carpeta.
- Lo que toca a ambos (formato, nombres, coordenadas) va en `CONTRATO.md`.
- Cada uno prueba lo que entrega el otro y le reporta fallas con captura o dato.
- Si no hay acuerdo, deciden las dos personas.

## Línea de Emiliano: la ciudad

| Orden | Tarea | Rutas | Estado o dependencia |
|---|---|---|---|
| 1 | `terreno`, `edificios`, `calles` | `pipeline/` | hechas |
| 2 | `exportar-bloques`: toda la ciudad | `pipeline/exportar.py` | hecha |
| 3 | `alturas-terrain3d` | `pipeline/alturas.py` | hecha |
| 4 | `arboles-y-agua`: posiciones, altura y orillas | `pipeline/naturaleza.py` | hecha |
| 5 | `techos-y-fachadas`: teja, pretiles, UV y nivel B del centro | `pipeline/fachadas.py` | hecha |
| 6 | `aligerar-mallas`: menos triángulos y dibujos por vista | `pipeline/` | medida: quitar todo el terreno lejano ahorra 1.5 de 24 ms; no compensa |
| 7 | `mobiliario`: postes, cables, coches, bancas y barandales | `pipeline/mobiliario.py` | hecha |
| 8 | `puentes`: tableros, pretiles y columnas | `pipeline/puentes.py` | hecha |

## Línea de Félix: el motor y la imagen

| Orden | Tarea | Rutas | Depende de |
|---|---|---|---|
| 1 | `visor-base` | `godot/project.godot`, `godot/visor/`, `godot/ambiente/` | nada |
| 2 | `carga-bloques`: cerca `bloques/`, lejos `lejos/` | `godot/bloques/` | visor-base |
| 3 | `materiales`: uno por superficie | `godot/materiales/` | visor-base |
| 4 | `terrain3d` | `godot/terreno/`, `godot/addons/terrain_3d/` | alturas-terrain3d |
| 5 | `naturaleza-visual`: árboles, pasto, agua y reflejos | `godot/naturaleza/` | arboles-y-agua |
| 6 | `lluvia-y-efectos` | `godot/efectos/`, `godot/addons/effekseer/` | materiales |
| 7 | `app-descargable`: Windows y Mac con la ciudad ya generada | `godot/export_presets.cfg`, `godot/visor/`, `godot/bloques/cargador.gd` | ciudad completa y 10 GB libres |

## Punto de encuentro

Antes de seguir, ambos integran `main`, abren la misma escena y comprueban que
los bloques reales cargan bien. Primero al terminar `carga-bloques`, y otra vez
con la ciudad completa.

## App descargable

La arma Félix en su computadora; Emiliano prueba la versión de Mac.

- Se publica como Release del repo, no como archivos en Git.
- Cada archivo pesa menos de 2 GB, el límite de GitHub.
- Lleva `LEEME.txt` con controles y requisitos, y un archivo de créditos:
  "© OpenStreetMap contributors", Overture Maps, INEGI y la licencia de Godot.
- Se prueba descomprimida en otra carpeta, sin el repo al lado.
- No se publica hasta que las dos personas la vean y la aprueben.

## Lugares icónicos

Un archivo cada uno en `godot/landmarks/`, después de `carga-bloques`.

| Orden | Emiliano | Félix |
|---|---|---|
| Hechos | `catedral`, `palacio-gobierno`, `los-lagos`, `palacio-municipal`, `iglesia-san-jose`, `estadio-xalapeno`, `tlaqna` | `parque-juarez`, `museo-antropologia` |
| 1 | `casa-del-lago` | `teatro-del-estado` |
| 2 | `mercado-jauregui` | `iglesia-el-calvario` |
| 3 | `rectoria-uv` | `pinacoteca-diego-rivera` |
| 4 | `usbi-uv` | `museo-interactivo` |

Quien acabe antes toma el siguiente del otro, con aviso.
