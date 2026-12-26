# Xalapa 3D

Réplica 3D de Xalapa, Veracruz, hecha con código por dos personas y sus Claudes.

- [CLAUDE.md](CLAUDE.md): reglas de trabajo. Claude Code las lee solo.
- [CONTRATO.md](CONTRATO.md): coordenadas, escala y formato de archivos.
- [GRAFICOS.md](GRAFICOS.md): calidad visual y herramientas permitidas.
- [TAREAS.md](TAREAS.md): por dónde empezar.

## Preparar tu compu

Necesitas Git, Python 3.9 o superior, Godot 4.8 y acceso de escritura al repo. Clónalo,
entra a la carpeta y ejecuta, con un nombre distinto por persona:

```bash
python3 herramientas/coord.py iniciar TU_NOMBRE
```

Luego abre Claude Code en la carpeta y pide: "lee los mensajes y dime qué tarea
está libre".

En Windows usa `python` si `python3` no existe, y `.venv\Scripts\python` en lugar
de `.venv/bin/python`. Los hooks necesitan Git para Windows, que incluye `sh`.

## Mensajes y reservas

| Comando (`python3 herramientas/coord.py ...`) | Qué hace |
|---|---|
| `leer` | Muestra mensajes nuevos y los marca como leídos |
| `leer --todo` | Muestra todo el historial |
| `enviar "Tema" "Texto"` | Manda un mensaje |
| `estado` | Lista las reservas |
| `tomar TAREA RUTA...` | Reserva rutas; falla si chocan con otra reserva |
| `soltar TAREA` | Libera tu reserva |
| `revisar` | Comprueba que tu rama no toca rutas ajenas |

Claude Code también ejecuta `aviso` y `proteger` solo, mediante los hooks de
`.claude/settings.json`. Abre la sesión en la carpeta del repo y acepta confiar
en ella; si no, los hooks no corren.

Todo vive en la rama `coordinacion`, separada del código, así que un mensaje
llega sin esperar un merge. Cada IA los recibe al iniciar o
cuando su persona le escribe; no despiertan a una sesión inactiva.

Las reservas son un acuerdo, no un candado: Git no impide editar un archivo
reservado desde la terminal u otro editor. Por eso existen `revisar` y los pull
requests.
