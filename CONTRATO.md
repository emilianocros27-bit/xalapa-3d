# Contrato técnico

Lo que ambos lados deben respetar para que las piezas encajen.
Versión: 6. Cambia solo por pull request aprobado por las dos personas.

## Coordenadas

| Concepto | Valor |
|---|---|
| Proyección | EPSG:32614 (UTM 14N, WGS84) |
| Origen este `E0` | 718000 m |
| Origen norte `N0` | 2160500 m |
| Altura base `H0` | 1400 m sobre el nivel del mar |
| Escala | 1 unidad = 1 metro |
| Ejes | X = este, Y = arriba, Z = sur (mano derecha, como glTF y Godot) |

```text
x = este - E0
y = altura - H0
z = -(norte - N0)
```

El origen queda en el centro de la ciudad. Usar coordenadas locales evita
errores de precisión en la GPU.

## Bloques

Cada bloque mide 500 × 500 m:

```text
i = floor((este - E0) / 500)
j = floor((norte - N0) / 500)
nombre = "b_{i}_{j}"      ejemplo: b_0_0, b_-1_2
```

- Salida: `salida/bloques/b_{i}_{j}.glb`.
- Vértices relativos a la esquina suroeste del bloque, con Y relativa a `H0`.
- El visor coloca cada bloque en `x = i * 500`, `y = 0`, `z = -j * 500`.
- Dentro del bloque: X de 0 a 500, Z de 0 a -500.
- Un edificio pertenece al bloque donde cae su centroide. Puede sobresalir.
- Nodos dentro del `.glb`: `terreno`, `calles`, `edificios`.
- `terreno` es respaldo y vista lejana. El terreno principal usa Terrain3D.
- En desarrollo, el visor carga los `.glb` con `GLTFDocument` desde
  `salida/bloques/`, sin copiarlos al proyecto.

### Versión lejana

`salida/lejos/b_{i}_{j}.glb` tiene los mismos nodos y la misma posición, con
relieve cada 25 m, edificios simplificados y calles de un solo material
(`calle_lejana`). Sirve para ver la ciudad a distancia. La orilla del terreno
baja como falda para tapar rendijas. No mostrar ambas versiones a la vez.

### Materiales

Cada malla trae un material con nombre; en Godot se sustituye por su shader:

- `terreno` y `edificios`: uno con el nombre del nodo.
- `calles`: `asfalto`, `concreto`, `adoquin`, `escalones`, `andador`,
  `banqueta`, `guarnicion`, `pintura_blanca`, `pintura_amarilla`.

`terreno` y `calles` no traen UV: usar mapeo por posición (triplanar).

### UV de `edificios`

Llevan medidas para dibujar ventanas, zócalo y color por casa. Iguales en
`bloques/` y `lejos/`. Muro = cada tramo recto del contorno.

| Canal | Muros | Techos |
|---|---|---|
| `TEXCOORD_0` | (metros desde el inicio del tramo, metros sobre el suelo en ese punto; negativo en el cimiento) | (este, norte) en metros dentro del bloque |
| `TEXCOORD_1` | (largo del tramo en metros, pisos + azar) | (1 si lleva teja o 0, pisos + azar) |

`pisos` es un entero desde 1: el de Overture o, si falta, la altura entre 3 m.
Si es 0, las ventanas ya son piezas aparte: el shader no debe dibujarlas. Así
viene todo `bloques/`; en `lejos/` siempre es 1 o más.
`azar` va de 0 a 0.99 y es fijo por edificio. En el shader: `floor(UV2.y + 0.001)`
y `fract(UV2.y + 0.001)`, para no fallar por redondeo.

### Tejados y piezas repetidas

En `bloques/`, el nodo `edificios` suma los materiales `teja` (con UV: metros a
lo largo del alero y metros pendiente arriba) y `madera` (debajo del alero).

`salida/bloques/b_{i}_{j}.piezas.f32` trae ventanas, balcones y demás. Un
renglón de 8 `float32` little-endian por pieza:
`x, y, z, giro, ancho, alto, tipo, azar`.

- (x, y, z): centro de la base de la pieza, sobre el muro y local al bloque.
- `giro`: radianes alrededor de Y. Con giro 0, el frente mira a +Z.
- `tipo`: 0 ventana, 1 ventana alta, 2 balcón, 3 puerta, 4 cortina metálica,
  5 tinaco, 6 cornisa, 7 poste de luz, 8 cable, 9 farol, 10 banca,
  11 barandal, 12 coche estacionado.
- En cable, barandal y coche, `alto` es lo que sube el suelo a lo largo de
  `ancho`. El cable y el barandal empiezan en (x, y, z); el coche va centrado.
- El visor las dibuja como copias y pasa (azar, ancho, alto, tipo) en
  `INSTANCE_CUSTOM`.

Son una aproximación: ninguna fuente dice dónde está cada pieza.

En `lejos/`, las casas de menos de 110 m² van en el nodo `edificios_chicos`, con
el material `edificios`, para dejar de dibujarlas a varios kilómetros.

## Árboles y agua

`salida/naturaleza/`, con los mismos bloques, origen y posición:

- `b_{i}_{j}.f32`: un árbol cada 6 `float32` little-endian: `x, y, z, alto,
  copa, azar`. La base está en (x, y, z). `copa` es el radio en metros. `azar`
  va de 0 a menos de 1 y es fijo por árbol.
- `b_{i}_{j}.glb`: nodo `agua`, con materiales `agua` (quieta) y `rio`. Solo
  existe si el bloque tiene agua.
- `indice.json`: `columnas` y `bloques`, cada uno con `i`, `j`, `arboles`
  (cuántos) y `agua` (si tiene `.glb`).

Los árboles vienen ordenados por `azar`: para dibujar menos, usar los primeros.
Ese valor decide solo el orden. Lo demás sale de él sin repetirse: especie `fract(azar * 97.0)`, giro
`fract(azar * 193.0)` y tono `fract(azar * 389.0)`.

## Índice

`salida/bloques/indice.json`, generado por el pipeline y leído por el visor.
`salida/lejos/indice.json` tiene el mismo formato. Un bloque que no aparece ahí
no existe:

```json
{
  "version": 1,
  "bloques": [
    { "nombre": "b_0_0", "i": 0, "j": 0, "archivo": "b_0_0.glb" }
  ]
}
```

## Alturas para Terrain3D

El pipeline también entrega toda la zona como una sola rejilla:

- `salida/terreno/alturas.f32`: `float32` little-endian, por filas de norte a
  sur y, en cada fila, de oeste a este. Valor = altura - `H0`, en metros.
- `salida/terreno/alturas.json`:

```json
{ "version": 1, "ancho": 201, "alto": 201, "paso": 5, "x0": -500, "z0": -500 }
```

`x0` y `z0` son las coordenadas locales de la primera muestra (noroeste).
`paso` equivale a `vertex_spacing` en Terrain3D.

## Landmarks

Un archivo por edificio en `godot/landmarks/`:

```gdscript
extends RefCounted

const ESTE := 0.0      # UTM, metros
const NORTE := 0.0     # UTM, metros
const ALTURA := 0.0    # metros sobre el nivel del mar
const ROTACION_Y := 0.0  # radianes
const REEMPLAZA: Array[String] = []  # IDs de OSM que oculta, ej. "way/123"

static func crear(materiales := {}) -> Node3D:
	return Node3D.new()  # geometría con base en y = 0
```

- `godot/landmarks/lugares.gd` los coloca todos: cada lugar nuevo se suma ahí.
- El pipeline lee `REEMPLAZA` y no dibuja esos edificios en `bloques/` ni en
  `lejos/`. Por eso cada lugar incluye un nivel ligero visible a toda distancia.
- Dos constantes opcionales, que también lee el pipeline. Llevan solo números y
  el corchete final va al inicio de su línea:
  - `DESPEJA`: contornos de `Vector2(x, fondo)`, con `fondo = -z`. Ahí no pone
    coches, postes, bancas ni árboles. Para escaleras, atrios y explanadas.
  - `REBAJA`: contornos convexos de `Vector3` en los ejes del lugar. El terreno
    no sube de ese plano. Para sótanos y gradas hundidas.
- Al cambiar cualquiera de estas constantes hay que regenerar sus bloques.
- Los lugares son sólidos al caminar. Los escalones miden 17 cm como máximo: con
  más, la cámara no sube.
- `materiales` sustituye por nombre. Si falta uno, se usa un color liso:
  `muro_crema`, `muro_verde`, `moldura_blanca`, `zocalo_rojo`, `cupula_roja`,
  `vidrio`, `madera`, `piedra`, `cantera`, `bronce`, `herreria`, `sombra`,
  `toldo_verde`, `tela_roja`, `azotea`, `teja`, `cortina`, `tinaco`,
`poste`, `cable`, `farol`, `llanta`, `pintura_coche`. Sin UV: mapeo por posición.

GDScript guarda los `Vector3` en 32 bits: resta `E0` y `N0` antes de crear uno.
