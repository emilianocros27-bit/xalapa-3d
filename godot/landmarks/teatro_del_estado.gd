extends RefCounted
## Teatro del Estado "Gral. Ignacio de la Llave": vestíbulo de vidrio con
## persianas metálicas, losa oscura con el nombre, marquesina roja y torre del foro.
##
## Planta de OpenStreetMap; alturas de techos y suelo del LiDAR de INEGI. La
## fachada se hizo a mano viendo fotografías de Wikimedia Commons, con medidas
## estimadas. Los otros tres costados y el sitio de la estatua son una suposición.

const Obra := preload("res://landmarks/comun.gd")

# Centro de la fachada: x hacia el norte, z hacia la avenida, al oriente.
const ESTE := 716789.5
const NORTE := 2161146.0
const ALTURA := 1404.6
const ROTACION_Y := 1.4925
const REEMPLAZA: Array[String] = ["way/358933871"]
## Suelo ocupado, en (x, fondo): ahí el pipeline no pone coches, faroles ni árboles.
const DESPEJA: Array[Array] = [
	[Vector2(-33.0, -6.0), Vector2(33.0, -6.0), Vector2(33.0, 60.0), Vector2(4.0, 79.0), Vector2(-21.0, 79.0), Vector2(-33.0, 60.0)],
	[Vector2(1.5, -14.5), Vector2(6.5, -14.5), Vector2(6.5, -9.5), Vector2(1.5, -9.5)],
]

const CERCA := 170.0
const PIE := -5.0
const MURO := "poste"
const LAMINA := "cortina"
const LOSA := "tinaco"
const METAL := "moldura_blanca"
## Cuerpos: x0, x1, fondo0, fondo1, techo y material.
const CUERPOS: Array[Array] = [
	[-32.0, -10.0, 3.0, 57.0, 6.9, "poste"],
	[-10.0, 28.0, 10.0, 32.0, 16.8, "cortina"],
	[-12.0, 28.0, 32.0, 58.0, 11.0, "poste"],
	[-1.0, 19.0, 32.0, 43.0, 18.2, "cortina"],
	[1.0, 18.0, 43.0, 57.5, 22.0, "cortina"],
	[-5.0, 3.0, 58.0, 77.0, 11.2, "poste"],
	[-20.0, -5.0, 57.0, 77.0, 9.2, "poste"],
]


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "TeatroDelEstado"
	for detalle: bool in [true, false]:
		var parte := MeshInstance3D.new()
		parte.name = "Cerca" if detalle else "Lejos"
		parte.mesh = construir(detalle).malla(materiales)
		if detalle:
			parte.visibility_range_end = CERCA
			parte.visibility_range_end_margin = 10.0
		else:
			parte.visibility_range_begin = CERCA
			parte.visibility_range_begin_margin = 10.0
		raiz.add_child(parte)
	return raiz


static func construir(detalle: bool) -> Obra:
	var o := Obra.new()
	for c: Array in CUERPOS:
		o.caja(c[5], Vector3(c[0], PIE, -c[3]), Vector3(c[1], c[4], -c[2]))
		o.caja("azotea", Vector3(c[0] + 0.4, c[4], -c[3] + 0.4), Vector3(c[1] - 0.4, c[4] + 0.05, -c[2] - 0.4))
	_vestibulo(o, detalle)
	_losa(o, detalle)
	_marquesina(o)
	_estatua(o, detalle)
	return o


## Ventanal con persianas horizontales y postes, de cara a la avenida.
static func _persianas(o: Obra, x0: float, x1: float, y0: float, y1: float, z: float, detalle: bool) -> void:
	o.caja("vidrio", Vector3(x0, y0, z - 0.5), Vector3(x1, y1, z - 0.12))
	var filas := int((y1 - y0) / (0.55 if detalle else 1.1))
	for k in filas + 1:
		var y := lerpf(y0, y1 - 0.1, float(k) / filas)
		o.caja(METAL, Vector3(x0, y, z - 0.1), Vector3(x1, y + 0.09, z + 0.12))
	var tramos := int((x1 - x0) / 2.6)
	for k in tramos + 1:
		var x := lerpf(x0, x1 - 0.1, float(k) / tramos)
		o.caja(METAL, Vector3(x, y0, z - 0.14), Vector3(x + 0.1, y1, z + 0.02))


static func _vestibulo(o: Obra, detalle: bool) -> void:
	# Planta baja remetida y, encima, el cuerpo de vidrio.
	o.caja("vidrio", Vector3(-10.0, 0.15, -10.0), Vector3(30.5, 3.5, -2.6))
	o.caja(MURO, Vector3(-10.5, PIE, -10.0), Vector3(31.0, 0.15, 1.6))
	o.caja(METAL, Vector3(-10.0, 3.5, -10.0), Vector3(31.0, 3.9, 0.0))
	o.caja(MURO, Vector3(-10.0, 3.9, -10.0), Vector3(31.0, 9.4, -0.5))
	o.caja("azotea", Vector3(-9.6, 9.4, -10.0), Vector3(30.6, 9.45, -0.8))
	_persianas(o, -4.0, 31.0, 3.9, 9.4, 0.0, detalle)
	o.caja(LAMINA, Vector3(-10.0, 3.9, -0.6), Vector3(-4.0, 9.8, 0.1))
	# Ala sur, más baja, con el mismo ventanal.
	_persianas(o, -31.0, -10.6, 0.6, 5.6, -2.7, detalle)
	if detalle:
		for k in 16:
			var x := -9.5 + k * 2.65
			o.caja("herreria", Vector3(x, 0.15, -2.62), Vector3(x + 0.07, 3.5, -2.52))
		for k in 5:
			o.tornear(METAL, PackedVector2Array([Vector2(0.22, 0.1), Vector2(0.22, 3.6)]), Vector3(-7.0 + k * 9.0, 0, -0.9), 12)
		# Escalones hacia la calle.
		for k in 3:
			o.caja(MURO, Vector3(-8.0, PIE, 1.6 + k * 0.35), Vector3(28.0, 0.02 - k * 0.14, 1.95 + k * 0.35))


## Losa oscura inclinada en los extremos, con el nombre en letras claras.
static func _losa(o: Obra, detalle: bool) -> void:
	o.extruir(LOSA, PackedVector2Array([Vector2(-8.0, 9.0), Vector2(24.5, 9.0), Vector2(23.6, 17.4), Vector2(-7.0, 15.6)]), -9.9, 0.25)
	o.caja(METAL, Vector3(18.6, 12.3, 0.25), Vector3(22.0, 15.7, 0.33))
	if not detalle:
		return
	o.lugar = Transform3D(Obra.DE_FRENTE, Vector3(20.3, 14.0, 0.33))
	o.tornear("piedra", PackedVector2Array([Vector2(1.2, 0.0), Vector2(1.2, 0.05), Vector2(0.95, 0.05), Vector2(0.95, 0.0)]), Vector3.ZERO, 20)
	o.lugar = Transform3D.IDENTITY
	_letrero(o, "TEATRO DEL ESTADO", Vector3(8.2, 14.1, 0.28), 1.25)
	_letrero(o, "\"GRAL. IGNACIO DE LA LLAVE\"", Vector3(9.6, 12.7, 0.28), 0.8)
	_letrero(o, "GOBIERNO DEL ESTADO DE VERACRUZ", Vector3(8.6, 11.6, 0.28), 0.8)


static func _letrero(o: Obra, texto: String, centro: Vector3, alto: float) -> void:
	var letras := TextMesh.new()
	letras.text = texto
	letras.font_size = 32
	letras.pixel_size = alto / 23.0
	letras.depth = 0.08
	letras.curve_step = 3.0
	var a := letras.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var i: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for k in range(0, i.size(), 3):
		o.tri(METAL, centro + v[i[k]], centro + v[i[k + 2]], centro + v[i[k + 1]])


static func _marquesina(o: Obra) -> void:
	# De perfil: se levanta hacia la calle.
	o.lugar = Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(-1.0, 0, 0))
	o.extruir("tela_roja", PackedVector2Array([Vector2(-0.4, 3.7), Vector2(5.2, 4.7), Vector2(5.2, 5.0), Vector2(-0.4, 4.6)]), -11.0, 0.0)
	o.lugar = Transform3D.IDENTITY


## El general, de pie sobre su pedestal.
static func _estatua(o: Obra, detalle: bool) -> void:
	var lados := 14 if detalle else 6
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(4.0, 0.0, 12.0))
	o.caja(MURO, Vector3(-1.3, -1.5, -1.3), Vector3(1.3, 0.35, 1.3))
	o.caja("piedra", Vector3(-0.8, 0.35, -0.8), Vector3(0.8, 2.1, 0.8))
	var base := o.lugar
	for x: float in [-0.17, 0.17]:
		o.tornear("bronce", PackedVector2Array([Vector2(0.17, 2.1), Vector2(0.13, 2.3), Vector2(0.16, 2.9), Vector2(0.2, 3.35)]), Vector3(x, 0, 0), lados)
	# Casaca, hombros, cuello y cabeza, más anchos que gruesos.
	o.lugar = base * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.68)), Vector3.ZERO)
	o.tornear("bronce", PackedVector2Array([Vector2(0.0, 2.95), Vector2(0.46, 3.0), Vector2(0.38, 3.45), Vector2(0.4, 3.7), Vector2(0.5, 4.2), Vector2(0.42, 4.42), Vector2(0.14, 4.52), Vector2(0.13, 4.68)]), Vector3.ZERO, lados)
	o.lugar = base
	o.tornear("bronce", PackedVector2Array([Vector2(0.0, 4.6), Vector2(0.14, 4.63), Vector2(0.2, 4.8), Vector2(0.19, 4.98), Vector2(0.1, 5.1), Vector2(0.0, 5.12)]), Vector3(0, 0, 0.03), lados)
	for lado: float in [-1.0, 1.0]:
		o.lugar = base * Transform3D(Basis(Vector3.BACK, lado * 0.16), Vector3(lado * 0.56, 3.2, 0.0))
		o.tornear("bronce", PackedVector2Array([Vector2(0.0, -0.12), Vector2(0.1, 0.0), Vector2(0.12, 0.5), Vector2(0.15, 1.05), Vector2(0.0, 1.15)]), Vector3.ZERO, lados)
	if detalle:
		o.lugar = base * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0.68, 2.2, 0.1))
		o.caja("bronce", Vector3(-0.02, 0.0, -0.03), Vector3(0.02, 1.15, 0.03))
	o.lugar = Transform3D.IDENTITY
