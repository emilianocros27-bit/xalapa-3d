# Contrato técnico

Lo que ambos lados deben respetar para que las piezas encajen.
Versión: 1. Cambia solo por pull request aprobado por las dos personas.

## Coordenadas

| Concepto | Valor |
|---|---|
| Proyección | EPSG:32614 (UTM 14N, WGS84) |
| Origen este `E0` | 718000 m |
| Origen norte `N0` | 2160500 m |
| Altura base `H0` | 1400 m sobre el nivel del mar |
| Escala | 1 unidad = 1 metro |
| Ejes | X = este, Y = arriba, Z = sur (mano derecha, como glTF) |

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

## Índice

`salida/bloques/indice.json`, generado por el pipeline y leído por el visor:

```json
{
  "version": 1,
  "bloques": [
    { "nombre": "b_0_0", "i": 0, "j": 0, "archivo": "b_0_0.glb" }
  ]
}
```

## Landmarks

Un archivo por edificio en `landmarks/`, que exporta:

```ts
import type { Group } from "three";

export const ubicacion = { este: 0, norte: 0, altura: 0, rotacionY: 0 };
export const reemplaza: string[] = []; // IDs de OSM que oculta, ej. "way/123"
export function crear(): Group;        // implementar; base en y = 0
```

`este`, `norte` y `altura` van en UTM y metros reales; `rotacionY`, en radianes.
