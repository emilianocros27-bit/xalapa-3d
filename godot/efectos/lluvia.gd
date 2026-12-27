extends Node3D
## Lluvia de Xalapa, del chipichipi al aguacero: gotas, charcos y cielo gris.
##
##   lluvia.ambiente = $Ambiente
##   lluvia.objetivo = 1.0   # 0 es sin lluvia; cambia poco a poco
##
## Sin lluvia no dibuja nada ni cambia la imagen.

const Materiales := preload("res://materiales/materiales.gd")
const GOTAS := preload("res://efectos/gotas.gdshader")

const CUANTAS := 9000
const CHIPICHIPI := 0.3
const AGUACERO := 1.0
## Segundos de seco a aguacero.
const TARDA := 8.0
## Agua del suelo sin lluvia, la de siempre (`agua` en comun.gdshaderinc).
const AGUA_NORMAL := 0.5
## Mapa de techos alrededor de la cámara, en celdas de 1 m: las gotas no los cruzan.
## Cubre la caja de gotas del shader hacia donde se mire.
const LADO := 56
const POR_PASO := 64      # rayos por paso de física; da la vuelta en menos de 1 s
const SOBRE := 60.0       # metros sobre la cámara desde donde se busca
const BAJO := 30.0
const SIN_TECHO := -10000.0
## Con un salto mayor (viajar a otro lugar) el mapa se llena de una vez.
const SALTO := 8.0

var ambiente: Node3D
## Hacia dónde va la lluvia, de 0 a 1.
var objetivo := 0.0

## Lluvia de este momento, de 0 a 1.
var fuerza := 0.0

var _gotas: MeshInstance3D
var _material: ShaderMaterial
var _alturas := PackedFloat32Array()
var _imagen: Image
var _techos: ImageTexture
var _turno := 0
var _ultimo := Vector3.INF


func _ready() -> void:
	_material = ShaderMaterial.new()
	_material.shader = GOTAS
	_alturas.resize(LADO * LADO)
	_alturas.fill(SIN_TECHO)
	_imagen = Image.create_from_data(LADO, LADO, false, Image.FORMAT_RF, _alturas.to_byte_array())
	_techos = ImageTexture.create_from_image(_imagen)
	_material.set_shader_parameter("techos", _techos)
	_gotas = MeshInstance3D.new()
	_gotas.name = "Gotas"
	_gotas.mesh = _malla(CUANTAS)
	_gotas.material_override = _material
	_gotas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# El shader las lleva a la cámara, así que nunca se descartan por posición.
	_gotas.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	_gotas.hide()
	add_child(_gotas)
	set_physics_process(false)


func _process(delta: float) -> void:
	if fuerza != objetivo:
		poner(move_toward(fuerza, clampf(objetivo, 0.0, 1.0), delta / TARDA))


func _physics_process(_delta: float) -> void:
	var camara := get_viewport().get_camera_3d()
	if not camara:
		return
	var ojo := camara.global_position
	var cuerpo := camara.get_parent() as CollisionObject3D  # quien camina
	var rayo := PhysicsRayQueryParameters3D.new()
	if cuerpo:
		rayo.exclude = [cuerpo.get_rid()]
	var espacio := get_world_3d().direct_space_state
	var cuantas := POR_PASO if ojo.distance_to(_ultimo) < SALTO else LADO * LADO
	_ultimo = ojo
	var x0 := floori(ojo.x) - LADO / 2
	var z0 := floori(ojo.z) - LADO / 2
	for n in cuantas:
		var x := x0 + _turno % LADO
		var z := z0 + _turno / LADO
		_turno = (_turno + 1) % (LADO * LADO)
		rayo.from = Vector3(x + 0.5, ojo.y + SOBRE, z + 0.5)
		rayo.to = Vector3(x + 0.5, ojo.y - BAJO, z + 0.5)
		var golpe := espacio.intersect_ray(rayo)
		_alturas[posmod(z, LADO) * LADO + posmod(x, LADO)] = golpe.position.y if golpe else SIN_TECHO
	_imagen.set_data(LADO, LADO, false, Image.FORMAT_RF, _alturas.to_byte_array())
	_techos.update(_imagen)


## Altura de lo más alto en ese punto, según el mapa.
func techo(x: float, z: float) -> float:
	return _alturas[posmod(floori(z), LADO) * LADO + posmod(floori(x), LADO)]


## Cambia la lluvia de golpe, por ejemplo para una captura.
func poner(cuanta: float) -> void:
	fuerza = clampf(cuanta, 0.0, 1.0)
	if not _gotas.visible:
		_ultimo = Vector3.INF  # el mapa de techos es viejo
	_gotas.visible = fuerza > 0.0
	set_physics_process(_gotas.visible)
	_material.set_shader_parameter("fuerza", fuerza)
	Materiales.mojar(lerpf(AGUA_NORMAL, 1.0, fuerza))
	Materiales.llover(fuerza)
	if ambiente:
		ambiente.nublar(nubes(fuerza))


## El cielo se cierra antes de que arrecie: con chipichipi ya está casi gris.
static func nubes(cuanta: float) -> float:
	return smoothstep(0.0, 0.5, cuanta)


## Pasa de seco a chipichipi, a aguacero y otra vez a seco.
func siguiente() -> void:
	if objetivo < CHIPICHIPI:
		objetivo = CHIPICHIPI
	elif objetivo < AGUACERO:
		objetivo = AGUACERO
	else:
		objetivo = 0.0


static func nombre(cuanta: float) -> String:
	return "" if cuanta <= 0.0 else "Chipichipi" if cuanta < 0.6 else "Aguacero"


static func _malla(cuantas: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var puntos := PackedVector3Array()
	var esquinas := PackedVector2Array()
	var azares := PackedVector2Array()
	var orden := PackedInt32Array()
	for n in cuantas:
		var p := Vector3(r.randf(), r.randf(), r.randf())
		var a := Vector2((n + 0.5) / cuantas, r.randf())
		for e: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			puntos.append(p)
			esquinas.append(e)
			azares.append(a)
		for k: int in [0, 1, 2, 0, 2, 3]:
			orden.append(n * 4 + k)
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = puntos
	datos[Mesh.ARRAY_TEX_UV] = esquinas
	datos[Mesh.ARRAY_TEX_UV2] = azares
	datos[Mesh.ARRAY_INDEX] = orden
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	return malla
