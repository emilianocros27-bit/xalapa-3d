extends Node3D
## Lluvia de Xalapa, del chipichipi al aguacero: gotas, salpicaduras, charcos y
## cielo gris.
##
##   lluvia.ambiente = $Ambiente
##   lluvia.objetivo = 1.0   # 0 es sin lluvia; cambia poco a poco
##
## Sin lluvia no dibuja nada ni cambia la imagen.

const Materiales := preload("res://materiales/materiales.gd")
const GOTAS := preload("res://efectos/gotas.gdshader")
const SALPICADURAS := preload("res://efectos/salpicaduras.gdshader")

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
## Metros que avanza la cámara antes de volver a poner las copas en el mapa.
const PASO_COPAS := 3.0
## Salpicaduras a la vez y por segundo con aguacero. Cada una cuesta un rayo.
const SALPICAN := 512
const POR_SEGUNDO := 2000.0
const ALCANCE_SALPICAN := 13.0

var ambiente: Node3D
## Opcional: con ella, bajo los árboles no llueve.
var naturaleza: Node3D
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
var _copas := PackedFloat32Array()  # altura de la copa en cada celda
var _tapas := PackedFloat32Array()  # lo más alto entre techo y copa
var _centro_copas := Vector2.INF
var _reparto := -1
var _salpicaduras: MultiMeshInstance3D
var _material_salpica: ShaderMaterial
var _reloj := 0.0
var _debe := 0.0
var _siguiente := 0
var _salpico := Vector3.INF  # punto de la última
var _azar := RandomNumberGenerator.new()


func _ready() -> void:
	_material = ShaderMaterial.new()
	_material.shader = GOTAS
	_alturas.resize(LADO * LADO)
	_alturas.fill(SIN_TECHO)
	_copas = _alturas.duplicate()
	_tapas = _alturas.duplicate()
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
	_crear_salpicaduras()
	set_physics_process(false)


func _crear_salpicaduras() -> void:
	_material_salpica = ShaderMaterial.new()
	_material_salpica.shader = SALPICADURAS
	var cuadro := ArrayMesh.new()
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3(1, 1, 0), Vector3.UP])
	datos[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	datos[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	cuadro.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	var copias := MultiMesh.new()
	copias.transform_format = MultiMesh.TRANSFORM_3D
	copias.use_custom_data = true
	copias.mesh = cuadro
	copias.instance_count = SALPICAN
	for n in SALPICAN:
		copias.set_instance_custom_data(n, Color(-10.0, 0.0, 0.0))  # ya terminadas
	_salpicaduras = MultiMeshInstance3D.new()
	_salpicaduras.name = "Salpicaduras"
	_salpicaduras.multimesh = copias
	_salpicaduras.material_override = _material_salpica
	_salpicaduras.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_salpicaduras.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	_salpicaduras.hide()
	add_child(_salpicaduras)


func _process(delta: float) -> void:
	if _gotas.visible:
		_reloj += delta
		_material_salpica.set_shader_parameter("ahora", _reloj)
	if fuerza != objetivo:
		poner(move_toward(fuerza, clampf(objetivo, 0.0, 1.0), delta / TARDA))


func _physics_process(delta: float) -> void:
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
	_poner_copas(ojo)
	var x0 := floori(ojo.x) - LADO / 2
	var z0 := floori(ojo.z) - LADO / 2
	for n in cuantas:
		var x := x0 + _turno % LADO
		var z := z0 + _turno / LADO
		_turno = (_turno + 1) % (LADO * LADO)
		rayo.from = Vector3(x + 0.5, ojo.y + SOBRE, z + 0.5)
		rayo.to = Vector3(x + 0.5, ojo.y - BAJO, z + 0.5)
		var golpe := espacio.intersect_ray(rayo)
		var celda := posmod(z, LADO) * LADO + posmod(x, LADO)
		_alturas[celda] = golpe.position.y if golpe else SIN_TECHO
		_tapas[celda] = maxf(_alturas[celda], _copas[celda])
	_imagen.set_data(LADO, LADO, false, Image.FORMAT_RF, _tapas.to_byte_array())
	_techos.update(_imagen)
	_salpicar(delta, camara, rayo, espacio)


## Marca la mitad de cada copa cercana como techo.
func _poner_copas(ojo: Vector3) -> void:
	if not naturaleza:
		return
	var aqui := Vector2(ojo.x, ojo.z)
	if naturaleza.repartos == _reparto and aqui.distance_to(_centro_copas) < PASO_COPAS:
		return
	_reparto = naturaleza.repartos
	_centro_copas = aqui
	_copas.fill(SIN_TECHO)
	var medio := LADO / 2
	var cx := floori(ojo.x)
	var cz := floori(ojo.z)
	for c: Vector4 in naturaleza.copas:  # x, altura, z y radio
		for z in range(maxi(floori(c.z - c.w), cz - medio), mini(floori(c.z + c.w), cz + medio - 1) + 1):
			for x in range(maxi(floori(c.x - c.w), cx - medio), mini(floori(c.x + c.w), cx + medio - 1) + 1):
				if Vector2(x + 0.5 - c.x, z + 0.5 - c.z).length() < c.w:
					var celda := posmod(z, LADO) * LADO + posmod(x, LADO)
					_copas[celda] = maxf(_copas[celda], c.y)
	for n in _tapas.size():
		_tapas[n] = maxf(_alturas[n], _copas[n])


## Busca con rayos dónde caen gotas cerca de la cámara y pone ahí una salpicadura.
func _salpicar(delta: float, camara: Camera3D, rayo: PhysicsRayQueryParameters3D, espacio: PhysicsDirectSpaceState3D) -> void:
	_debe = minf(_debe + delta * POR_SEGUNDO * fuerza, POR_PASO)
	var ojo := camara.global_position
	var frente := -camara.global_basis.z * ALCANCE_SALPICAN * 0.5
	while _debe >= 1.0:
		_debe -= 1.0
		var rumbo := Vector2.from_angle(_azar.randf() * TAU) * _azar.randf() * ALCANCE_SALPICAN
		var p := Vector3(ojo.x + frente.x + rumbo.x, 0.0, ojo.z + frente.z + rumbo.y)
		rayo.from = Vector3(p.x, ojo.y + SOBRE, p.z)
		rayo.to = Vector3(p.x, ojo.y - ALCANCE_SALPICAN, p.z)
		var golpe := espacio.intersect_ray(rayo)
		if not golpe or golpe.normal.y < 0.6 or golpe.position.distance_to(ojo) > ALCANCE_SALPICAN:
			continue
		if _copas[posmod(floori(p.z), LADO) * LADO + posmod(floori(p.x), LADO)] > golpe.position.y:
			continue
		var copias := _salpicaduras.multimesh
		copias.set_instance_transform(_siguiente, Transform3D(Basis.IDENTITY, golpe.position))
		copias.set_instance_custom_data(_siguiente, Color(_reloj, _azar.randf(), 0.0))
		_salpico = golpe.position
		_siguiente = (_siguiente + 1) % SALPICAN


## Altura de lo más alto en ese punto, según el mapa y sin contar árboles.
func techo(x: float, z: float) -> float:
	return _alturas[posmod(floori(z), LADO) * LADO + posmod(floori(x), LADO)]


## Cambia la lluvia de golpe, por ejemplo para una captura.
func poner(cuanta: float) -> void:
	fuerza = clampf(cuanta, 0.0, 1.0)
	if not _gotas.visible:
		_ultimo = Vector3.INF  # el mapa de techos es viejo
	_gotas.visible = fuerza > 0.0
	_salpicaduras.visible = _gotas.visible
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
