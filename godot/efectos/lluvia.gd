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
## Hasta dónde se busca un techo sobre la cámara, y cuánto se despeja debajo.
const ALTO_TECHO := 25.0
const DESPEJE := 3.5

var ambiente: Node3D
## Hacia dónde va la lluvia, de 0 a 1.
var objetivo := 0.0

## Lluvia de este momento, de 0 a 1.
var fuerza := 0.0

var _gotas: MeshInstance3D
var _material: ShaderMaterial
var _resguardo := 0.0


func _ready() -> void:
	_material = ShaderMaterial.new()
	_material.shader = GOTAS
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


func _physics_process(delta: float) -> void:
	var camara := get_viewport().get_camera_3d()
	if not camara:
		return
	var ojo := camara.global_position
	var rayo := PhysicsRayQueryParameters3D.create(ojo, ojo + Vector3.UP * ALTO_TECHO)
	var cuerpo := camara.get_parent() as CollisionObject3D  # quien camina
	if cuerpo:
		rayo.exclude = [cuerpo.get_rid()]
	var techo := not get_world_3d().direct_space_state.intersect_ray(rayo).is_empty()
	var nuevo := move_toward(_resguardo, DESPEJE if techo else 0.0, delta * DESPEJE * 2.0)
	if nuevo != _resguardo:
		_resguardo = nuevo
		_material.set_shader_parameter("resguardo", _resguardo)


## Cambia la lluvia de golpe, por ejemplo para una captura.
func poner(cuanta: float) -> void:
	fuerza = clampf(cuanta, 0.0, 1.0)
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
