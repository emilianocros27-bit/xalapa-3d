extends SceneTree
## godot --headless --path godot -s res://landmarks/pruebas.gd

const Obra := preload("res://landmarks/comun.gd")
const MAX_CERCA := 60000
const MAX_LEJOS := 6000
const Lugares := preload("res://landmarks/lugares.gd")
const Camara := preload("res://visor/camara.gd")
## Caminatas en los ejes de cada lugar: pies al salir, hacia dónde y [altura, z]
## donde debe acabar: arriba de la escalera y sin atravesar el muro.
const CAMINATAS := {
	"catedral": [Vector3(0, -2.24, 14), Vector3(0, 0, -20), Vector2(0.0, 1.13)],
	"palacio_municipal": [Vector3(25.1, -1.53, 6), Vector3(25.1, 0, -20), Vector2(0.0, -3.85)],
	"iglesia_el_calvario": [Vector3(2.6, -0.15, 22), Vector3(2.6, 0, -20), Vector2(0.0, 0.45)],
	"iglesia_san_jose": [Vector3(8.7, -2.9, 24), Vector3(8.7, 0, -20), Vector2(0.0, 0.5)],
	"el_beaterio": [Vector3(22.5, -0.32, 4), Vector3(22.5, 0, -20), Vector2(0.0, 0.45)],
	"escuela_rebsamen": [Vector3(3, -1.32, 0.8), Vector3(3, 0, -30), Vector2(-0.03, -37.7)],
	"xallitic": [Vector3(13.5, 0, 8), Vector3(13.5, 0, 30), Vector2(0.96, 19.2)],
	"escalinata_xallitic": [Vector3(-2.2, 5.76, -32.5), Vector3(-2.2, 0, -120), Vector2(13.6, -64.5)],
	"pinacoteca_diego_rivera": [Vector3(1.875, -0.6, 9), Vector3(1.875, 0, -30), Vector2(0.0, -20.2)],
	"centro_recreativo": [Vector3(27.2, -0.85, 3), Vector3(27.2, 0, -30), Vector2(0.0, -23.2)],
	"colegio_preparatorio": [Vector3(24.4, -0.5, 4), Vector3(24.4, 0, -30), Vector2(0.0, -12.7)],
	"parque_los_berros": [Vector3(0, 0.25, 22), Vector3(0, 0, -20), Vector2(0.25, 4.5)],
	"tlaqna": [Vector3(10, -4.4, 22.4), Vector3(10, 0, -20), Vector2(0.0, -7.7)],
	"casa_del_lago": [Vector3(-16.7, 0.0, 4.8), Vector3(-34.65, 0, -7.2), Vector2(5.5, -7.0)],
	"rectoria_uv": [Vector3(-18, -0.25, -45), Vector3(0, 0, -45), Vector2(1.5, -45.0)],
	"usbi_uv": [Vector3(49, -1.3, -39.6), Vector3(11.9, 0, -12.5), Vector2(0.0, -22.8)],
	"museo_interactivo": [Vector3(0, 2.12, 33), Vector3(0, 0, -20), Vector2(3.75, 1.1)],
}

var _fallas := 0


func _initialize() -> void:
	_piezas()
	for nombre: String in Lugares.LUGARES:
		_lugar(nombre, Lugares.LUGARES[nombre])
	await _caminar()
	print("Todo bien" if _fallas == 0 else "FALLAS: %d" % _fallas)
	quit(mini(_fallas, 1))


func _revisar(nombre: String, bien: bool, dato: Variant = "") -> void:
	print("%s %s %s" % ["ok   " if bien else "FALLA", nombre, dato])
	_fallas += 0 if bien else 1


## Volumen con signo: solo sale positivo y exacto si las caras miran afuera.
func _volumen(o: Obra) -> float:
	var v := 0.0
	for puntos: PackedVector3Array in o._puntos.values():
		for k in range(0, puntos.size(), 3):
			v += puntos[k].dot(puntos[k + 2].cross(puntos[k + 1])) / 6.0
	return v


func _piezas() -> void:
	var o := Obra.new()
	o.caja("piedra", Vector3(1, 2, 3), Vector3(3, 5, 7))
	_revisar("caja", is_equal_approx(_volumen(o), 24.0), _volumen(o))
	o = Obra.new()
	o.levantar("piedra", PackedVector2Array([Vector2(0, 1), Vector2(4, 1), Vector2(4, 3), Vector2(0, 3)]), 2.0, 5.0)
	var m := o.malla({})
	_revisar("levantar", is_equal_approx(_volumen(o), 24.0) and m.get_aabb().is_equal_approx(AABB(Vector3(0, 2, -3), Vector3(4, 3, 2))), m.get_aabb())
	o = Obra.new()
	o.tornear("piedra", PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 2), Vector2(0, 2)]), Vector3.ZERO, 64)
	_revisar("tornear", absf(_volumen(o) - TAU) < 0.02, _volumen(o))
	for apuntado: float in [0.0, 1.0]:
		o = Obra.new()
		o.muro_con_vano("piedra", 4.0, 5.0, 2.0, 3.0, apuntado, 0.0, 1.0)
		var hueco := Obra.new()
		hueco.extruir("piedra", Obra.vano(2.0, 3.0, apuntado), 0.0, 1.0)
		_revisar("muro con vano", absf(_volumen(o) + _volumen(hueco) - 20.0) < 0.001, _volumen(o))
		o = Obra.new()
		o.marco("piedra", 2.0, 3.0, apuntado, 0.3, 0.0, 1.0)
		_revisar("marco", _volumen(o) > 1.5, _volumen(o))


func _lugar(nombre: String, guion: GDScript) -> void:
	var cerca: Obra = guion.construir(true)
	var lejos: Obra = guion.construir(false)
	_revisar(nombre + " cerca", cerca.triangulos() <= MAX_CERCA, cerca.triangulos())
	_revisar(nombre + " lejos", lejos.triangulos() <= MAX_LEJOS, lejos.triangulos())
	var finitos := true
	for lista: PackedVector3Array in cerca._puntos.values() + lejos._puntos.values() + cerca._normales.values():
		for p in lista:
			finitos = finitos and p.is_finite()
	_revisar(nombre + " finito", finitos)
	var a := cerca.malla({}).get_aabb()
	var b := lejos.malla({}).get_aabb()
	_revisar(nombre + " misma silueta", a.position.distance_to(b.position) < 1.5 and a.end.distance_to(b.end) < 1.5, [a, b])
	var nodo: Node3D = guion.crear()
	_revisar(nombre + " crear", nodo.get_child_count() == 2 and (not guion.REEMPLAZA.is_empty() or "DESPEJA" in guion))
	nodo.free()


## Los lugares son sólidos y sus escaleras se suben a pie.
func _caminar() -> void:
	var lugares := Lugares.new()
	root.add_child(lugares)
	await process_frame
	for nombre: String in CAMINATAS:
		var datos: Array = CAMINATAS[nombre]
		var lugar: Node3D = lugares.get_child(Lugares.LUGARES.keys().find(nombre))
		var desde: Vector3 = datos[0]
		var hacia: Vector3 = datos[1]
		var meta: Vector2 = datos[2]
		var suelo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		forma.shape = BoxShape3D.new()
		forma.shape.size = Vector3(200, 1, 200)
		suelo.add_child(forma)
		suelo.position = lugar.transform * Vector3(0, desde.y - 0.5, 0)
		root.add_child(suelo)
		var persona := Camara.new()
		persona.con_control = false
		root.add_child(persona)
		var ojos := Vector3.UP * (Camara.OJOS + 0.1)
		persona.colocar(lugar.transform * desde + ojos, lugar.transform * Vector3(hacia.x, desde.y, hacia.z) + ojos)
		persona.cambiar_modo(false)
		for k in 3:
			await physics_frame
		for k in 60 * 25:
			persona.mover(Vector3.FORWARD, false, 1.0 / 60.0)
		var fin: Vector3 = lugar.transform.affine_inverse() * persona.position
		_revisar(nombre + " a pie", absf(fin.y - meta.x) < 0.1 and absf(fin.z - meta.y) < 0.3, fin)
		persona.free()
		suelo.free()
	lugares.free()
