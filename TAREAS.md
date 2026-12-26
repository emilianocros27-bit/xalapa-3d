# Plan único

Meta 1: 1 km² del centro, navegable en Godot de escritorio.

Cada persona avanza en su línea, en orden y una tarea a la vez. Lo que está en
curso se ve con `python3 herramientas/coord.py estado`.

## Emiliano: datos de la ciudad

| Orden | Tarea | Rutas | Depende de |
|---|---|---|---|
| 1 | `terreno` | `pipeline/terreno.py` | nada |
| 2 | `edificios` | `pipeline/edificios.py` | terreno |
| 3 | `calles` | `pipeline/calles.py` | terreno |
| 4 | `exportar-bloques` | `pipeline/exportar.py` | edificios, calles |
| 5 | `alturas-terrain3d` | `pipeline/alturas.py` | terreno |

## Félix: cómo se ve y se recorre

| Orden | Tarea | Rutas | Depende de |
|---|---|---|---|
| 1 | `visor-base` | `godot/project.godot`, `godot/visor/`, `godot/ambiente/` | nada: usar bloque de prueba |
| 2 | `carga-bloques` | `godot/bloques/` | visor-base |
| 3 | `materiales` | `godot/materiales/` | visor-base |
| 4 | `terrain3d` | `godot/terreno/`, `godot/addons/terrain_3d/` | alturas-terrain3d |

## Punto de encuentro

Antes de seguir, ambos integran `main`, abren la misma escena y comprueban que
los bloques reales cargan bien en el visor. Primero al terminar `carga-bloques`,
y otra vez al terminar `exportar-bloques`.

## Después, para quien la reserve primero

`catedral`, `palacio-gobierno`, `parque-juarez`, `los-lagos`: un archivo cada
una en `godot/landmarks/`.
