# Reglas gráficas y herramientas

Obligatorio para las dos IAs en todo lo que se vea en pantalla. Es la ciudad de
Xalapa: clima húmedo, neblina, chipichipi, vegetación densa y piedra. Nada de
nieve ni montañismo.

## Especificaciones

| # | Técnica | Cómo se aplica en Xalapa |
|---|---|---|
| 1 | Ruido procedural | Variar asfalto, muros, teja, pasto y neblina sin repetición visible |
| 2 | Normal mapping | Adoquín, piedra, grietas, teja, corteza, costuras de la ropa |
| 3 | Roughness map | Muro mate, pavimento mojado brillante, vidrio liso, metal rayado |
| 4 | Ambient occlusion | Aleros, portales, grietas, unión de edificios y objetos con el suelo |
| 5 | Sombras direccionales suaves | Un solo sol, con cascadas; luz baja al amanecer |
| 6 | Subsurface scattering | Hojas y pasto a contraluz, piel. Tono cálido o verde, no azul |
| 7 | Reflexión planar | Solo Los Lagos y charcos grandes, con cámara espejo. Una activa a la vez |
| 8 | Cáusticas | Solo en agua poco profunda, sutiles |
| 9 | Fresnel rim light | Contorno fino para separar personas de la neblina |
| 10 | Niebla volumétrica | Neblina de densidad variable y haces de luz |
| 11 | Tone mapping ACES | Exposición que no queme cielo, neblina ni muros blancos |

## Niveles de detalle

El detalle se gasta donde se mira. Cada zona tiene un nivel:

| Nivel | Dónde | Qué lleva | Presupuesto |
|---|---|---|---|
| A | Lugares icónicos | Modelo propio: molduras, balcones, torres | Hasta 60 mil triángulos de cerca (unos 150 m) y 6 mil de lejos |
| B | Toda la ciudad, a menos de unos 170 m de la cámara | Ventanas, balcones, puertas y tinacos con relieve, como copias; tejados, aleros y pretiles | Hasta 500 triángulos por pieza |
| C | De 170 a unos 420 m | Las mismas piezas en un solo cuadro con imagen | 2 triángulos por pieza |
| D | A más de unos 420 m | Color y silueta, sin ruido ni relieve de textura | Mallas de `lejos/` |

Metas de fluidez con toda la ciudad cargada:

- Apple M2 a 2560 × 1438: 30 FPS o más en todas las vistas de prueba.
- RTX 2050 a 1920 × 1080: 60 FPS o más.

Un cambio que baje de la meta no se une hasta compensarlo. Al medir en Mac, la
ventana debe estar a la vista: tapada, Godot no dibuja y los FPS no valen.

## Perfiles

Desarrollar primero en **Forward+** (escritorio). El perfil móvil usa el
renderizador Mobile, que no admite todo. Según la documentación de Godot:

| Técnica | Forward+ | Sustituto en Mobile |
|---|---|---|
| Niebla volumétrica | Sí | Niebla de profundidad y altura, con planos de neblina |
| SSAO | Sí | Mapa de AO en la textura |
| Subsurface scattering | Sí | Transmisión simple por shader |
| Suavizado PCSS del sol | Sí | Filtro de sombras normal |
| Reflexión planar | Cámara espejo propia | `ReflectionProbe` |

Godot no trae reflexión planar ni cáusticas: se hacen con `SubViewport` y shader.

## Herramientas

Revisado el 2026-12-25. "Móvil" es lo que declara cada proyecto; aquí aún no se
ha probado en un teléfono.

| Herramienta | Versión | Licencia | Móvil | Uso |
|---|---|---|---|---|
| [Godot](https://godotengine.org) | 4.8 | MIT | Sí | Motor |
| Mallas y shaders de Godot | Integrados | MIT | Sí | Lluvia y ondas en los charcos |
| Jolt Physics | Integrado en Godot | MIT | Sí | Física; es el predeterminado en proyectos nuevos |
| [Terrain3D](https://github.com/TokisanGames/Terrain3D) | 1.1.0 | MIT | Experimental | Terreno principal. Admite Godot 4.5 a 4.8 |
| [Effekseer](https://github.com/effekseer/EffekseerForGodot4) | 1.80.5.1 | MIT | Compila para Android e iOS | Hojas y humo. Falta probarlo en Godot 4.8 |
| Navegación de Godot (Recast) | Integrada | MIT | Sí | Peatones |
| [ambientCG](https://ambientcg.com), [Poly Haven](https://polyhaven.com) | n/a | CC0 | n/a | Texturas |
| [Mixamo](https://www.mixamo.com) | n/a | Términos de Adobe | n/a | Animación de peatones: caminar, pendiente, escaleras |
| [Blender](https://www.blender.org) | n/a | GPL | n/a | Reducir polígonos y LOD, siempre con script de Python |

**Descartado: godot_voxel.** Era solo para grietas y hielo, que aquí no hay. Su
versión 1.7 publica una compilación propia de Godot 4.7, sin plantillas móviles.

## Reglas de uso

- Fijar la versión exacta de cada complemento e incluir su licencia.
- Si una herramienta falla, avisar a las personas y proponer reemplazo. No
  cambiarla por cuenta propia.
- Texturas: descargarlas con script y registrar nombre, fuente y licencia. No
  subir originales de 4K o más.
- No subir archivos originales de Mixamo: sus términos no permiten
  redistribuirlos sueltos.
- Modelos ligeros pero realistas, con LOD para edificios, árboles y personas.
- En cada pull request visual: captura, FPS, resolución y equipo usado.
