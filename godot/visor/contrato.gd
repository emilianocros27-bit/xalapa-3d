extends RefCounted
## Constantes y conversiones de CONTRATO.md.
## Los `float` de GDScript son de 64 bits: se resta el origen antes de crear un
## Vector3, que guarda 32 bits.

const E0 := 718000.0
const N0 := 2160500.0
const H0 := 1400.0
const LADO := 500.0


static func a_local(este: float, norte: float, altura: float) -> Vector3:
	return Vector3(este - E0, altura - H0, -(norte - N0))


static func bloque_de(este: float, norte: float) -> Vector2i:
	return Vector2i(floori((este - E0) / LADO), floori((norte - N0) / LADO))


static func nombre_bloque(i: int, j: int) -> String:
	return "b_%d_%d" % [i, j]


## Esquina suroeste del bloque. Dentro de él, X va de 0 a 500 y Z de 0 a -500.
static func origen_bloque(i: int, j: int) -> Vector3:
	return Vector3(i * LADO, 0.0, -j * LADO)
