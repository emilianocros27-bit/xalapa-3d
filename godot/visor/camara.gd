extends CharacterBody3D
## Cámara de una persona: vuela sin chocar o camina con gravedad y colisiones.

const OJOS := 1.65
const RADIO := 0.3
const ESTATURA := 1.75
const VEL_CAMINAR := 1.6
const VEL_CORRER := 5.0
const VEL_VOLAR := 14.0
const VEL_VOLAR_RAPIDO := 70.0
const SALTO := 3.6
const GRAVEDAD := 9.8
## Metros en que busca suelo, hacia abajo y luego desde arriba.
const FONDO := 400.0
const SENSIBILIDAD := 0.0022

var volando := true
## La medición la apaga para mover la cámara por su cuenta.
var con_control := true

var _ojos: Camera3D
var _forma: CollisionShape3D


func _init() -> void:
	floor_max_angle = deg_to_rad(66.0)  # con este radio sube guarniciones de hasta 17 cm
	floor_snap_length = 0.35
	var capsula := CapsuleShape3D.new()
	capsula.radius = RADIO
	capsula.height = ESTATURA
	_forma = CollisionShape3D.new()
	_forma.shape = capsula
	_forma.position.y = ESTATURA / 2.0
	_forma.disabled = true
	add_child(_forma)
	_ojos = Camera3D.new()
	_ojos.position.y = OJOS
	_ojos.fov = 62.0
	_ojos.near = 0.08
	_ojos.far = 25000.0  # la ciudad mide unos 20 km de este a oeste
	add_child(_ojos)


## Pone los ojos en `desde`, mirando hacia `hacia`.
func colocar(desde: Vector3, hacia: Vector3) -> void:
	global_position = desde - Vector3.UP * OJOS
	velocity = Vector3.ZERO
	var d := (hacia - desde).normalized()
	rotation.y = atan2(-d.x, -d.z)
	_ojos.rotation.x = asin(d.y)


func cambiar_modo(volar: bool) -> void:
	volando = volar
	velocity = Vector3.ZERO
	_forma.set_deferred("disabled", volar)


func _unhandled_input(evento: InputEvent) -> void:
	if not con_control:
		return
	var capturado := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if evento is InputEventMouseMotion and capturado:
		rotation.y -= evento.relative.x * SENSIBILIDAD
		_ojos.rotation.x = clampf(_ojos.rotation.x - evento.relative.y * SENSIBILIDAD, -1.5, 1.5)
	elif evento is InputEventMouseButton and evento.pressed and not capturado:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif evento is InputEventKey and evento.pressed and not evento.echo:
		if evento.physical_keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif evento.physical_keycode == KEY_F:
			cambiar_modo(not volando)


func _physics_process(delta: float) -> void:
	var rumbo := Vector3.ZERO
	var rapido := false
	if con_control:
		rumbo.x = _eje(KEY_A, KEY_D)
		rumbo.z = _eje(KEY_W, KEY_S)
		rapido = Input.is_physical_key_pressed(KEY_SHIFT)
	mover(rumbo, rapido, delta)


## `rumbo` es relativo a la vista: -Z es adelante.
func mover(rumbo: Vector3, rapido: bool, delta: float) -> void:
	if volando:
		var d := _ojos.global_basis * rumbo
		if con_control:
			d.y += _eje(KEY_Q, KEY_E)
		var meta := d.limit_length() * (VEL_VOLAR_RAPIDO if rapido else VEL_VOLAR)
		velocity = velocity.lerp(meta, 1.0 - exp(-9.0 * delta))
		global_position += velocity * delta
		return
	var plano := (global_basis * rumbo).limit_length() * (VEL_CORRER if rapido else VEL_CAMINAR)
	var suave := 1.0 - exp(-12.0 * delta)
	velocity.x = lerpf(velocity.x, plano.x, suave)
	velocity.z = lerpf(velocity.z, plano.z, suave)
	if not is_on_floor():
		if not _hay_suelo():
			velocity = Vector3.ZERO  # el bloque aún no carga: espera en su lugar
			return
		velocity.y -= GRAVEDAD * delta
	elif con_control and Input.is_physical_key_pressed(KEY_SPACE):
		velocity.y = SALTO
	move_and_slide()


## Si no hay suelo debajo pero sí arriba, quedó enterrada: sale a la superficie.
func _hay_suelo() -> bool:
	for arriba: float in [ESTATURA, FONDO]:
		var desde := global_position + Vector3.UP * arriba
		var rayo := PhysicsRayQueryParameters3D.create(desde, global_position + Vector3.DOWN * FONDO, collision_mask, [get_rid()])
		var golpe := get_world_3d().direct_space_state.intersect_ray(rayo)
		if golpe:
			if golpe.position.y > global_position.y:
				global_position.y = golpe.position.y + 0.05
			return true
	return false


func _eje(negativa: Key, positiva: Key) -> float:
	return float(Input.is_physical_key_pressed(positiva)) - float(Input.is_physical_key_pressed(negativa))
