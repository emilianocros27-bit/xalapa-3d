# Tareas iniciales

Primera meta: 1 km² del centro, navegable en el navegador.
Quién hace qué se ve con `python3 herramientas/coord.py estado`, no aquí.

| Tarea | Rutas sugeridas | Depende de |
|---|---|---|
| `terreno` | `pipeline/terreno.py` | nada |
| `calles` | `pipeline/calles.py` | nada |
| `edificios` | `pipeline/edificios.py` | nada |
| `exportar-bloques` | `pipeline/exportar.py` | terreno, calles, edificios |
| `visor-base` | `web/` (solo al inicio) | nada: usar bloque de prueba |
| `ambiente` | `web/src/ambiente.ts` | visor-base |
| `carga-bloques` | `web/src/bloques.ts` | visor-base |
| `catedral` | `landmarks/catedral.ts` | nada |
| `palacio-gobierno` | `landmarks/palacio-gobierno.ts` | nada |
| `parque-juarez` | `landmarks/parque-juarez.ts` | nada |
| `los-lagos` | `landmarks/los-lagos.ts` | nada |

Cualquiera puede proponer más tareas con un pull request.
