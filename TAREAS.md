# Tareas iniciales

Primera meta: 1 km² del centro, navegable en Godot de escritorio.
Quién hace qué se ve con `python3 herramientas/coord.py estado`, no aquí.

| Tarea | Rutas sugeridas | Depende de |
|---|---|---|
| `terreno` | `pipeline/terreno.py` | nada |
| `calles` | `pipeline/calles.py` | nada |
| `edificios` | `pipeline/edificios.py` | nada |
| `exportar-bloques` | `pipeline/exportar.py` | terreno, calles, edificios |
| `alturas-terrain3d` | `pipeline/alturas.py` | terreno |
| `visor-base` | `godot/` (solo al inicio) | nada: usar bloque de prueba |
| `terrain3d` | `godot/terreno/` | visor-base, alturas-terrain3d |
| `materiales` | `godot/materiales/` | visor-base |
| `ambiente` | `godot/ambiente/` | visor-base |
| `carga-bloques` | `godot/bloques/` | visor-base |
| `catedral` | `godot/landmarks/catedral.gd` | nada |
| `palacio-gobierno` | `godot/landmarks/palacio-gobierno.gd` | nada |
| `parque-juarez` | `godot/landmarks/parque-juarez.gd` | nada |
| `los-lagos` | `godot/landmarks/los-lagos.gd` | nada |

Cualquiera puede proponer más tareas con un pull request.
