extends RefCounted
## Catedral Metropolitana de la Inmaculada Concepción de Xalapa.
##
## La planta es la de OpenStreetMap y la altura general, la del LiDAR de INEGI.
## Molduras, torres y portadas se modelaron a mano viendo fotografías; sus medidas
## son estimadas. No incluye el interior.

const Obra := preload("res://landmarks/comun.gd")

# Esquina suroeste de la fachada, al nivel del atrio.
const ESTE := 717932.4
const NORTE := 2160515.3
const ALTURA := 1389.0
const ROTACION_Y := 0.2271
const REEMPLAZA: Array[String] = ["way/1065969984"]

const CERCA := 150.0  # metros hasta donde se ve el modelo con todo el detalle
const CIMIENTO := -7.0
const ANCHO := 21.0
const TORRE := 6.6    # lado de las torres

const CREMA := "muro_crema"
const BLANCO := "moldura_blanca"
const ROJO := "zocalo_rojo"
const CUPULA := "cupula_roja"

# Plantas en (x, fondo), en metros desde la esquina de la fachada.
const CAPILLAS: PackedVector2Array = [Vector2(20.9, 4.1), Vector2(30.1, 12.1), Vector2(40.9, 13.1), Vector2(48.0, 13.1),
	Vector2(46.4, 24.4), Vector2(40.7, 26.0), Vector2(20.9, 26.0)]
const SACRISTIA: PackedVector2Array = [Vector2(20.9, 26.0), Vector2(40.7, 26.0), Vector2(38.1, 36.6), Vector2(29.4, 42.9),
	Vector2(28.8, 52.3), Vector2(20.9, 52.3)]
const ABSIDE: PackedVector2Array = [Vector2(3.0, 51.9), Vector2(20.9, 51.9), Vector2(16.6, 62.5), Vector2(12.0, 62.5), Vector2(7.4, 57.4)]
const ATRIO: PackedVector2Array = [Vector2(-0.6, 0.5), Vector2(-0.6, -1.8), Vector2(23.6, -1.8), Vector2(34.5, 10.6),
	Vector2(34.5, 13.0), Vector2(20.0, 13.0), Vector2(20.0, 0.5)]


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Catedral"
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
	_cuerpo(o, detalle)
	_escalinata(o, detalle)
	_torre_trunca(o, detalle)
	_campanario(o, detalle)
	_fachada(o, detalle)
	_portada_lateral(o, detalle)
	_capilla(o, detalle)
	_cupula(o, detalle, Vector3(10.5, 15.6, -44.0), 4.6)
	_cupula(o, detalle, Vector3(35.0, 8.6, -19.5), 2.7)
	return o


static func _en(o: Obra, x: float, y: float, z: float, giro := 0.0) -> void:
	o.lugar = Transform3D(Basis(Vector3.UP, giro), Vector3(x, y, z))


static func _libre(o: Obra) -> void:
	o.lugar = Transform3D.IDENTITY


static func _cuerpo(o: Obra, detalle: bool) -> void:
	# Naves laterales, nave central con techo a dos aguas, crucero y ábside.
	o.caja(CREMA, Vector3(0.2, CIMIENTO, -51.9), Vector3(20.8, 11.0, -3.0))
	o.caja(CREMA, Vector3(5.6, 11.0, -51.9), Vector3(15.4, 14.6, -1.0))
	o.extruir(CUPULA, PackedVector2Array([Vector2(5.2, 14.6), Vector2(15.8, 14.6), Vector2(10.5, 17.6)]), -51.9, -1.2)
	o.caja(CREMA, Vector3(3.4, 11.0, -50.4), Vector3(17.6, 15.6, -37.6))
	o.cornisa(BLANCO, Rect2(3.4, -50.4, 14.2, 12.8), 15.3, 0.4, 0.3, 2)
	o.levantar(CREMA, CAPILLAS, CIMIENTO, 8.6)
	o.levantar(CREMA, SACRISTIA, CIMIENTO, 11.0)
	o.levantar(CREMA, ABSIDE, CIMIENTO, 15.0)
	o.levantar(CUPULA, _encoger(CAPILLAS, 0.5), 8.6, 8.7)
	o.levantar(CUPULA, _encoger(SACRISTIA, 0.5), 11.0, 11.1)
	o.levantar(CUPULA, _encoger(ABSIDE, 0.5), 15.0, 15.1)
	o.caja(CUPULA, Vector3(0.7, 11.0, -51.4), Vector3(5.6, 11.1, -7.0))
	o.caja(CUPULA, Vector3(15.4, 11.0, -51.4), Vector3(20.3, 11.1, -7.0))
	if not detalle:
		return
	o.cornisa(BLANCO, Rect2(0.2, -51.9, 20.6, 45.0), 10.7, 0.35, 0.25, 2)
	for lado: float in [-1.0, 1.0]:
		for k in 6:
			var z := -10.0 - 7.0 * k
			# Ventanas altas de la nave y contrafuertes de los costados.
			if k < 4:
				_en(o, 10.5 + lado * 4.9, 11.9, z, lado * PI / 2.0)
				_ventana(o, 1.1, 2.1, 0.0)
			if lado < 0.0:
				_en(o, 0.2, 0.0, z - 3.0, -PI / 2.0)
				_contrafuerte(o, 0.9, 9.4, 0.7)
				_en(o, 0.2, 5.6, z + 0.4, -PI / 2.0)
				_ventana(o, 1.2, 3.2, 0.8)
	_libre(o)


static func _escalinata(o: Obra, detalle: bool) -> void:
	o.levantar("piedra", ATRIO, CIMIENTO, 0.0)
	var pasos := 14 if detalle else 4
	var alto := 2.24 / pasos
	for k in range(1, pasos + 1):
		for p: PackedVector2Array in Geometry2D.offset_polygon(ATRIO, 4.6 * k / pasos, Geometry2D.JOIN_MITER):
			o.levantar("piedra", p, CIMIENTO, -alto * k)


## Fuste con remate en punta, pegado al muro (la cara del muro está en z = 0).
static func _contrafuerte(o: Obra, ancho: float, alto: float, saliente: float) -> void:
	var m := ancho / 2.0
	o.caja(ROJO, Vector3(-m - 0.08, CIMIENTO, -0.1), Vector3(m + 0.08, 1.7, saliente + 0.08))
	o.caja(BLANCO, Vector3(-m, 1.7, -0.1), Vector3(m, alto * 0.55, saliente))
	o.caja(BLANCO, Vector3(-m - 0.07, alto * 0.55, -0.1), Vector3(m + 0.07, alto * 0.55 + 0.25, saliente + 0.07))
	o.caja(BLANCO, Vector3(-m * 0.8, alto * 0.55 + 0.25, -0.1), Vector3(m * 0.8, alto - 0.9, saliente * 0.7))
	var antes := o.lugar
	o.lugar = antes * Transform3D(Basis(), Vector3(0, alto - 0.9, saliente * 0.35 - 0.05))
	o.tornear(BLANCO, PackedVector2Array([Vector2(m * 1.15, 0), Vector2(m * 1.15, 0.12), Vector2(0.0, 0.9)]), Vector3.ZERO, 4, false)
	o.lugar = antes


static func _ventana(o: Obra, ancho: float, alto: float, apuntado: float) -> void:
	o.extruir("vidrio", Obra.vano(ancho, alto, apuntado), -0.1, 0.03)
	o.marco(BLANCO, ancho, alto, apuntado, 0.18, -0.1, 0.16)
	o.caja(BLANCO, Vector3(-ancho / 2.0 - 0.28, -0.2, -0.1), Vector3(ancho / 2.0 + 0.28, 0.0, 0.24))
	o.caja("herreria", Vector3(-0.03, 0.0, 0.0), Vector3(0.03, alto - 0.05, 0.07))
	for k in range(1, int(alto / 0.6)):
		o.caja("herreria", Vector3(-ancho / 2.0, 0.6 * k - 0.02, 0.0), Vector3(ancho / 2.0, 0.6 * k + 0.02, 0.06))


static func _almenas(o: Obra, planta: Rect2, y: float, por_lado: int) -> void:
	for k in por_lado:
		var f := (k + 0.5) / por_lado
		var x := lerpf(planta.position.x, planta.end.x, f)
		var z := lerpf(planta.position.y, planta.end.y, f)
		var alto := 0.95 if k == 0 or k == por_lado - 1 else 0.6
		for p: Vector2 in [Vector2(x, planta.position.y), Vector2(x, planta.end.y), Vector2(planta.position.x, z), Vector2(planta.end.x, z)]:
			var m := planta.size.x / por_lado * 0.3
			o.caja(CREMA, Vector3(p.x - m, y, p.y - m), Vector3(p.x + m, y + alto, p.y + m))
			o.caja(BLANCO, Vector3(p.x - m - 0.05, y + alto, p.y - m - 0.05), Vector3(p.x + m + 0.05, y + alto + 0.1, p.y + m + 0.05))


## Base común de las dos torres: zócalo, esquinas blancas y ventana gótica.
static func _base_torre(o: Obra, x0: float, alto: float, detalle: bool) -> void:
	o.caja(CREMA, Vector3(x0, CIMIENTO, -TORRE), Vector3(x0 + TORRE, alto, 0.0))
	o.caja(ROJO, Vector3(x0 - 0.1, CIMIENTO, -TORRE - 0.1), Vector3(x0 + TORRE + 0.1, 1.6, 0.1))
	o.cornisa(BLANCO, Rect2(x0, -TORRE, TORRE, TORRE), alto - 0.1, 0.7, 0.6)
	if not detalle:
		for x: float in [x0 + 0.5, x0 + TORRE - 0.5]:
			o.caja(BLANCO, Vector3(x - 0.45, 1.6, 0.0), Vector3(x + 0.45, alto - 1.5, 0.6))
		return
	for x: float in [x0 + 0.5, x0 + TORRE - 0.5]:
		_en(o, x, 0.0, 0.0)
		_contrafuerte(o, 0.95, alto - 1.2, 0.75)
	for k in 14:
		var d := lerpf(0.3, TORRE - 0.3, k / 13.0)
		o.lugar = Transform3D.IDENTITY
		for c: Vector3 in [Vector3(x0 + d, 0, 0.12), Vector3(x0, 0, -d), Vector3(x0 + TORRE, 0, -d)]:
			o.caja(BLANCO, c + Vector3(-0.12, alto - 0.4, -0.12), c + Vector3(0.12, alto - 0.1, 0.12))
	_en(o, x0 + TORRE / 2.0, 4.0, 0.0)
	_ventana(o, 1.0, 3.2, 1.0)
	o.marco(BLANCO, 1.7, 3.9, 1.0, 0.16, -0.1, 0.26)
	_libre(o)


static func _torre_trunca(o: Obra, detalle: bool) -> void:
	_base_torre(o, 0.0, 15.0, detalle)
	var r := Rect2(0.35, -TORRE + 0.35, TORRE - 0.7, TORRE - 0.7)
	o.caja(CREMA, Vector3(r.position.x, 15.6, r.position.y), Vector3(r.end.x, 18.6, r.end.y))
	o.cornisa(BLANCO, r, 18.5, 0.45, 0.4)
	if not detalle:
		o.caja(CREMA, Vector3(r.position.x, 18.9, r.position.y), Vector3(r.end.x, 19.5, r.end.y))
		return
	_almenas(o, r.grow(-0.35), 18.95, 5)
	# Arquería ciega: tres arcos por cada mitad de la cara.
	for cara in 4:
		var giro := cara * PI / 2.0
		var centro := Vector3(r.get_center().x, 16.0, r.get_center().y) + Basis(Vector3.UP, giro) * Vector3(0, 0, r.size.x / 2.0)
		for k in 6:
			var x := (k - 2.5) * 0.78 + signf(k - 2.5) * 0.18
			_en_giro(o, centro, giro, x)
			o.extruir("sombra", Obra.vano(0.5, 1.9, 1.0, 3), -0.1, 0.02)
			o.marco(BLANCO, 0.5, 1.9, 1.0, 0.13, -0.1, 0.13, 3)
		_en_giro(o, centro, giro, 0.0)
		o.caja(BLANCO, Vector3(-2.75, -0.2, -0.1), Vector3(2.75, 0.0, 0.18))
	_libre(o)


static func _en_giro(o: Obra, centro: Vector3, giro: float, x: float) -> void:
	var b := Basis(Vector3.UP, giro)
	o.lugar = Transform3D(b, centro + b * Vector3(x, 0, 0))


static func _campanario(o: Obra, detalle: bool) -> void:
	var x0 := ANCHO - TORRE
	_base_torre(o, x0, 20.6, detalle)
	var c := Vector3(x0 + TORRE / 2.0, 0, -TORRE / 2.0)
	# Cuerpo de campanas: cuatro arcos abiertos.
	var medio := 2.75
	for cara in 4:
		var giro := cara * PI / 2.0
		_en_giro(o, c + Vector3(0, 21.2, 0), giro, 0.0)
		o.muro_con_vano(CREMA, 2.0 * medio, 5.4, 2.0, 4.2, 0.0, medio - 0.7, medio)
		if detalle:
			o.marco(BLANCO, 2.0, 4.2, 0.0, 0.2, medio, medio + 0.14)
			for lado: float in [-1.0, 1.0]:
				o.caja(BLANCO, Vector3(lado * 2.2 - 0.32, 0.0, medio), Vector3(lado * 2.2 + 0.32, 4.7, medio + 0.2))
				o.caja(BLANCO, Vector3(lado * 2.2 - 0.42, 4.7, medio), Vector3(lado * 2.2 + 0.42, 4.95, medio + 0.3))
			for k in 9:
				var x := (k - 4) * 0.24
				o.caja("herreria", Vector3(x - 0.02, 0.0, medio - 0.2), Vector3(x + 0.02, 1.0, medio - 0.16))
			o.caja("herreria", Vector3(-1.0, 1.0, medio - 0.23), Vector3(1.0, 1.06, medio - 0.13))
			_en_giro(o, c + Vector3(0, 23.3, 0), giro, 0.0)
			o.tornear("bronce", PackedVector2Array([Vector2(0.62, 0), Vector2(0.5, 0.18), Vector2(0.36, 0.6), Vector2(0.3, 0.95), Vector2(0.0, 1.1)]),
				Vector3(0, 0, 1.75), 12)
			o.caja("madera", Vector3(-1.1, 1.08, 1.65), Vector3(1.1, 1.24, 1.85))
	_libre(o)
	var r := Rect2(c.x - medio, c.z - medio, 2.0 * medio, 2.0 * medio)
	o.cornisa(BLANCO, r, 26.6, 0.65, 0.55)
	# Cuerpo del reloj, remate y cruz.
	var s := 2.15
	o.caja(CREMA, c + Vector3(-s, 27.2, -s), c + Vector3(s, 31.0, s))
	o.cornisa(BLANCO, Rect2(c.x - s, c.z - s, 2.0 * s, 2.0 * s), 30.9, 0.35, 0.3, 2)
	o.tornear(CREMA, PackedVector2Array([Vector2(1.7, 31.2), Vector2(1.5, 31.9), Vector2(0.9, 32.5), Vector2(0.0, 32.8)]), c, 12 if detalle else 6)
	o.caja("herreria", c + Vector3(-0.05, 32.7, -0.05), c + Vector3(0.05, 34.4, 0.05))
	o.caja("herreria", c + Vector3(-0.45, 33.7, -0.05), c + Vector3(0.45, 33.8, 0.05))
	for cara in 4:
		_en_giro(o, c + Vector3(0, 27.4, 0), cara * PI / 2.0, 0.0)
		o.lugar = o.lugar * Transform3D(Obra.DE_FRENTE, Vector3(0, 2.5, s))
		o.tornear(BLANCO, PackedVector2Array([Vector2(0.95, 0.0), Vector2(0.95, 0.1), Vector2(0.0, 0.11)]), Vector3.ZERO, 24 if detalle else 8, false)
		if not detalle:
			continue
		o.tornear("herreria", PackedVector2Array([Vector2(1.05, 0.0), Vector2(1.05, 0.08), Vector2(0.93, 0.13)]), Vector3.ZERO, 24, false)
		_en_giro(o, c + Vector3(0, 29.9, 0), cara * PI / 2.0, 0.0)
		for k in 12:
			var g := Vector2.from_angle(TAU * k / 12.0) * 0.76
			o.caja("herreria", Vector3(g.x - 0.05, g.y - 0.05, s + 0.1), Vector3(g.x + 0.05, g.y + 0.05, s + 0.14))
		o.caja("herreria", Vector3(-0.035, 0.0, s + 0.1), Vector3(0.035, 0.62, s + 0.15))
		o.caja("herreria", Vector3(0.0, -0.04, s + 0.1), Vector3(0.42, 0.04, s + 0.15))
		for lado: float in [-1.0, 1.0]:
			_en_giro(o, c + Vector3(0, 27.45, 0), cara * PI / 2.0, lado * 0.55)
			o.extruir("sombra", Obra.vano(0.55, 1.15, 0.0, 4), s - 0.1, s + 0.02)
			o.marco(BLANCO, 0.55, 1.15, 0.0, 0.1, s - 0.1, s + 0.1, 4)
			_en_giro(o, c, cara * PI / 2.0, lado * (s - 0.18))
			o.caja(BLANCO, Vector3(-0.2, 27.2, s - 0.1), Vector3(0.2, 30.9, s + 0.12))
	_libre(o)
	if not detalle:
		return
	_almenas(o, Rect2(c.x - s, c.z - s, 2.0 * s, 2.0 * s).grow(-0.2), 31.25, 4)
	# Óculos de la torre, al frente y al costado.
	for y: float in [9.6, 13.2, 16.8]:
		for cara: int in [0, 1]:
			_en_giro(o, c + Vector3(0, y, 0), cara * PI / 2.0, 0.0)
			o.lugar = o.lugar * Transform3D(Obra.DE_FRENTE, Vector3(0, 0, TORRE / 2.0))
			o.tornear("sombra", PackedVector2Array([Vector2(0.4, -0.05), Vector2(0.4, 0.02), Vector2(0.0, 0.03)]), Vector3.ZERO, 12, false)
			_anillo(o, BLANCO, 0.4, 0.58, 0.14, 12)
	_libre(o)


## Anillo plano en el plano local xz, con altura hacia y.
static func _anillo(o: Obra, material: String, adentro: float, afuera: float, alto: float, lados: int) -> void:
	o.tornear(material, PackedVector2Array([Vector2(afuera, 0.0), Vector2(afuera, alto), Vector2(adentro, alto), Vector2(adentro, 0.0)]),
		Vector3.ZERO, lados, false)


static func _fachada(o: Obra, detalle: bool) -> void:
	var c := ANCHO / 2.0
	var m := c - TORRE
	var z := -0.5
	o.extruir(CREMA, PackedVector2Array([Vector2(c - m, CIMIENTO), Vector2(c + m, CIMIENTO), Vector2(c + m, 15.4), Vector2(c, 20.0), Vector2(c - m, 15.4)]), -1.4, z)
	o.caja(ROJO, Vector3(c - m, CIMIENTO, -1.0), Vector3(c + m, 1.6, z + 0.1))
	# Cornisa inclinada del frontón.
	for lado: float in [-1.0, 1.0]:
		o.extruir(BLANCO, PackedVector2Array([Vector2(c + lado * m, 15.0), Vector2(c + lado * m, 15.6), Vector2(c, 20.4), Vector2(c, 19.8)]), -1.5, z + 0.35)
	# Rosetón.
	o.lugar = Transform3D(Obra.DE_FRENTE, Vector3(c, 15.4, z))
	o.tornear("vidrio", PackedVector2Array([Vector2(1.6, 0.0), Vector2(1.6, 0.05), Vector2(0.0, 0.06)]), Vector3.ZERO, 32 if detalle else 12, false)
	_anillo(o, BLANCO, 1.55, 2.0, 0.3, 32 if detalle else 12)
	if detalle:
		_anillo(o, BLANCO, 2.12, 2.3, 0.2, 32)
		_anillo(o, BLANCO, 0.32, 0.46, 0.2, 16)
		var base := o.lugar
		for k in 12:
			o.lugar = base * Transform3D(Basis(Vector3.UP, TAU * k / 12.0), Vector3.ZERO)
			o.caja(BLANCO, Vector3(0.42, 0.0, -0.045), Vector3(1.56, 0.17, 0.045))
			o.lugar = base * Transform3D(Basis(), Vector3(1.24, 0, 0).rotated(Vector3.UP, TAU * (k + 0.5) / 12.0))
			_anillo(o, BLANCO, 0.2, 0.29, 0.16, 10)
	_libre(o)
	# Galería de arcos apuntados, entre dos molduras.
	o.caja(BLANCO, Vector3(c - m, 8.6, z - 0.1), Vector3(c + m, 8.9, z + 0.35))
	o.caja(BLANCO, Vector3(c - m, 12.2, z - 0.1), Vector3(c + m, 12.5, z + 0.35))
	if detalle:
		for k in 8:
			_en(o, c + (k - 3.5) * 0.94, 9.6, z)
			o.extruir("sombra", Obra.vano(0.6, 2.3, 1.0, 4), -0.1, 0.02)
			o.marco(BLANCO, 0.6, 2.3, 1.0, 0.15, -0.1, 0.22, 4)
			o.caja(BLANCO, Vector3(-0.47, -0.7, 0.0), Vector3(0.47, -0.62, 0.2))
			for b: float in [-0.3, 0.0, 0.3]:
				o.tornear(BLANCO, PackedVector2Array([Vector2(0.05, -0.62), Vector2(0.09, -0.4), Vector2(0.04, -0.2), Vector2(0.06, -0.08)]), Vector3(b, 0, 0.12), 6)
			o.caja(BLANCO, Vector3(-0.47, -0.08, -0.1), Vector3(0.47, 0.0, 0.24))
	# Pórtico: puerta, columnillas y gablete calado.
	_en(o, c, 0.0, z)
	o.extruir("madera", Obra.vano(2.2, 4.6, 1.0), -0.1, 0.05)
	o.marco(BLANCO, 2.2, 4.6, 1.0, 0.35, -0.1, 0.35)
	var frente := 2.0
	o.caja("piedra", Vector3(-2.4, -0.3, 0.0), Vector3(2.4, 0.02, frente + 0.5))
	var arco := Obra.vano(2.9, 6.6, 1.0, 8)
	var gablete := PackedVector2Array([Vector2(1.45, 4.2), Vector2(2.2, 4.2), Vector2(2.2, 5.0), Vector2(0.0, 11.4), Vector2(-2.2, 5.0), Vector2(-2.2, 4.2), Vector2(-1.45, 4.2)])
	var borde := PackedVector2Array()
	for p in arco.slice(2):
		if p.y > 4.2:
			borde.append(p)
	borde.reverse()
	gablete.append_array(borde)
	o.extruir(BLANCO, gablete, frente - 0.25, frente + 0.1)
	# Techo del pórtico, dos faldones que bajan del gablete.
	for lado: float in [-1.0, 1.0]:
		o.extruir(CUPULA, PackedVector2Array([Vector2(lado * 2.3, 4.7), Vector2(lado * 2.3, 5.0), Vector2(0.0, 8.0), Vector2(0.0, 7.7)]), -0.1, frente - 0.25)
	if detalle:
		for lado: float in [-1.0, 1.0]:
			for q: Vector2 in [Vector2(1.55, frente), Vector2(2.05, frente), Vector2(1.8, frente - 0.45), Vector2(1.8, 0.35)]:
				o.tornear(BLANCO, PackedVector2Array([Vector2(0.22, 0.0), Vector2(0.22, 0.3), Vector2(0.13, 0.4), Vector2(0.12, 3.75), Vector2(0.2, 3.95), Vector2(0.22, 4.2)]),
					Vector3(lado * q.x, 0.0, q.y - 0.08), 10)
			o.tornear(BLANCO, PackedVector2Array([Vector2(0.3, 4.2), Vector2(0.3, 6.4), Vector2(0.36, 6.5), Vector2(0.0, 7.8)]), Vector3(lado * 2.15, 0.0, frente - 0.08), 4, false)
			# Hojas talladas sobre el borde del gablete.
			for k in 8:
				var p := Vector2(lado * 2.2, 5.0).lerp(Vector2(0, 11.4), (k + 0.7) / 8.5)
				o.caja(BLANCO, Vector3(p.x + lado * 0.08 - 0.09, p.y, frente - 0.15), Vector3(p.x + lado * 0.08 + 0.09, p.y + 0.26, frente))
		o.lugar = Transform3D(Obra.DE_FRENTE, Vector3(c, 7.5, z + frente + 0.1))
		o.tornear("sombra", PackedVector2Array([Vector2(0.42, -0.05), Vector2(0.42, 0.02), Vector2(0.0, 0.03)]), Vector3.ZERO, 16, false)
		_anillo(o, CREMA, 0.42, 0.55, 0.1, 16)
		_en(o, c, 0.0, z)
		o.caja("herreria", Vector3(-0.02, 0.0, 0.0), Vector3(0.02, 4.4, 0.08))
		o.caja(BLANCO, Vector3(-0.06, 11.3, frente - 0.13), Vector3(0.06, 12.1, frente - 0.01))
		o.caja(BLANCO, Vector3(-0.28, 11.7, frente - 0.13), Vector3(0.28, 11.82, frente - 0.01))
	else:
		for lado: float in [-1.0, 1.0]:
			o.caja(BLANCO, Vector3(lado * 1.8 - 0.3, 0.0, frente - 0.4), Vector3(lado * 1.8 + 0.3, 4.2, frente))
	_libre(o)


## Portada barroca en el muro diagonal, junto al campanario.
static func _portada_lateral(o: Obra, detalle: bool) -> void:
	var a := CAPILLAS[0]
	var b := CAPILLAS[1]
	var d := b - a
	var centro := (a + b) / 2.0
	_en(o, centro.x, 0.0, -centro.y, d.angle())
	o.caja(ROJO, Vector3(-d.length() / 2.0, CIMIENTO, -0.2), Vector3(d.length() / 2.0, 1.4, 0.1))
	o.caja(BLANCO, Vector3(-3.6, 0.0, -0.2), Vector3(3.6, 7.4, 0.25))
	o.extruir("madera", Obra.vano(2.8, 5.0, 0.0, 8), 0.0, 0.3)
	o.marco(CREMA, 2.8, 5.0, 0.0, 0.4, 0.2, 0.5, 8)
	o.caja(BLANCO, Vector3(-3.9, 7.0, -0.2), Vector3(3.9, 7.5, 0.75))
	# Remate con perfil ondulado y tres nichos.
	var perfil := PackedVector2Array([Vector2(-3.4, 7.5), Vector2(3.4, 7.5), Vector2(3.4, 9.4)])
	for k in 13:
		var t := k / 12.0
		perfil.append(Vector2(lerpf(3.0, -3.0, t), 9.9 + 1.5 * sin(PI * t) + (0.22 * sin(PI * t * 6.0) if detalle else 0.0)))
	perfil.append(Vector2(-3.4, 9.4))
	o.extruir(BLANCO, perfil, -0.4, 0.2)
	if not detalle:
		_libre(o)
		return
	for lado: float in [-1.0, 1.0]:
		for x: float in [2.2, 3.15]:
			o.caja(CREMA, Vector3(lado * x - 0.34, 0.0, 0.2), Vector3(lado * x + 0.34, 1.3, 0.85))
			o.tornear(BLANCO, PackedVector2Array([Vector2(0.27, 1.3), Vector2(0.27, 1.45), Vector2(0.21, 1.6), Vector2(0.18, 6.3), Vector2(0.28, 6.6), Vector2(0.3, 7.0)]),
				Vector3(lado * x, 0.0, 0.52), 12)
		for x: float in [0.95, 3.1]:
			o.tornear(BLANCO, PackedVector2Array([Vector2(0.15, 7.5), Vector2(0.11, 9.2), Vector2(0.2, 9.4)]), Vector3(lado * x, 0.0, 0.36), 10)
		o.tornear(BLANCO, PackedVector2Array([Vector2(0.22, 9.4), Vector2(0.3, 9.8), Vector2(0.12, 10.1), Vector2(0.2, 10.4), Vector2(0.0, 11.0)]), Vector3(lado * 3.2, 0.0, -0.1), 10)
	for x: float in [-2.0, 0.0, 2.0]:
		_en(o, centro.x, 0.0, -centro.y, d.angle())
		o.lugar = o.lugar * Transform3D(Basis(), Vector3(x, 7.75, 0.2))
		o.extruir(CUPULA, Obra.vano(0.95, 1.8, 0.0), -0.1, 0.03)
		o.marco(CREMA, 0.95, 1.8, 0.0, 0.14, -0.1, 0.2)
		o.tornear(BLANCO, PackedVector2Array([Vector2(0.24, 0.0), Vector2(0.2, 0.7), Vector2(0.24, 1.0), Vector2(0.1, 1.15), Vector2(0.13, 1.3), Vector2(0.0, 1.45)]), Vector3(0, 0, 0.2), 8)
	_en(o, centro.x, 0.0, -centro.y, d.angle())
	o.caja(BLANCO, Vector3(-0.06, 11.3, -0.15), Vector3(0.06, 12.3, -0.03))
	o.caja(BLANCO, Vector3(-0.3, 11.8, -0.15), Vector3(0.3, 11.92, -0.03))
	for k in 5:
		for lado: float in [-1.0, 1.0]:
			o.caja("madera", Vector3(lado * 0.68 - 0.46, 0.35 + 0.7 * k, 0.28), Vector3(lado * 0.68 + 0.46, 0.9 + 0.7 * k, 0.36))
	_libre(o)


## Muro de las capillas, con zócalo rojo, ventana y remate de ondas blancas.
static func _capilla(o: Obra, detalle: bool) -> void:
	for tramo: int in [1, 2]:
		var a := CAPILLAS[tramo]
		var b := CAPILLAS[tramo + 1]
		var d := b - a
		var centro := (a + b) / 2.0
		var m := d.length() / 2.0
		_en(o, centro.x, 0.0, -centro.y, d.angle())
		o.caja(ROJO, Vector3(-m, CIMIENTO, -0.2), Vector3(m, 0.6, 0.1))
		var ondas := 5 if tramo == 1 else 4
		var figura := PackedVector2Array([Vector2(-m, 8.4), Vector2(m, 8.4)])
		var pasos := ondas * (6 if detalle else 2)
		for k in pasos + 1:
			var t := float(k) / pasos
			figura.append(Vector2(lerpf(m, -m, t), 8.75 + (1.5 if tramo == 2 else 0.5) * sin(PI * t) + 0.35 * absf(sin(PI * t * ondas))))
		o.extruir(CREMA, figura, -0.5, 0.0)
		var franja := figura.slice(2)
		var arriba := PackedVector2Array()
		for p in franja:
			arriba.append(p + Vector2(0, 0.2))
		arriba.reverse()
		franja.append_array(arriba)
		o.extruir(BLANCO, franja, -0.55, 0.12)
		if not detalle:
			continue
		for k in range(1, ondas):
			var t := float(k) / ondas
			o.tornear(BLANCO, PackedVector2Array([Vector2(0.16, 0.0), Vector2(0.24, 0.25), Vector2(0.0, 0.8)]),
				Vector3(lerpf(m, -m, t), 8.95 + (1.5 if tramo == 2 else 0.5) * sin(PI * t), -0.22), 8)
		if tramo == 2:
			o.lugar = o.lugar * Transform3D(Basis(), Vector3(-1.0, 3.6, 0.0))
			_ventana(o, 1.7, 3.6, 0.0)
	_libre(o)


## Cúpula con tambor de ventanas, nervios y linterna. `base` es el pie del tambor.
static func _cupula(o: Obra, detalle: bool, base: Vector3, radio: float) -> void:
	var lados := 16 if detalle else 8
	var tambor := radio * 0.55
	o.lugar = Transform3D(Basis(), base)
	o.tornear(CREMA, PackedVector2Array([Vector2(radio * 1.06, 0.0), Vector2(radio * 1.06, tambor)]), Vector3.ZERO, 8, false)
	o.tornear(BLANCO, PackedVector2Array([Vector2(radio * 1.06, tambor - 0.1), Vector2(radio * 1.16, tambor + 0.05), Vector2(radio * 1.16, tambor + 0.25), Vector2(radio * 0.95, tambor + 0.3)]), Vector3.ZERO, 8, false)
	var perfil := PackedVector2Array()
	var pasos := 8 if detalle else 4
	for k in pasos + 1:
		var g := PI / 2.0 * k / pasos
		perfil.append(Vector2(radio * cos(g), tambor + 0.25 + radio * 0.85 * sin(g)))
	o.tornear(CUPULA, perfil, Vector3.ZERO, lados)
	var cima := tambor + 0.2 + radio * 0.85
	var l := radio * 0.17
	o.tornear(CREMA, PackedVector2Array([Vector2(l * 1.3, cima - 0.3), Vector2(l * 1.3, cima), Vector2(l, cima + 0.05), Vector2(l, cima + l * 2.2),
		Vector2(l * 1.35, cima + l * 2.4), Vector2(l * 0.9, cima + l * 3.1), Vector2(0.0, cima + l * 3.6)]), Vector3.ZERO, 8, false)
	o.caja("herreria", Vector3(-0.04, cima + l * 3.4, -0.04), Vector3(0.04, cima + l * 3.4 + 1.2, 0.04))
	o.caja("herreria", Vector3(-0.3, cima + l * 3.4 + 0.75, -0.04), Vector3(0.3, cima + l * 3.4 + 0.83, 0.04))
	if detalle:
		for k in 8:
			var giro := TAU * k / 8.0
			var b := Basis(Vector3.UP, giro)
			# Ventana en cada cara del tambor. El octágono tiene caras a cos(22.5°).
			o.lugar = Transform3D(b, base + b * Vector3(0, tambor * 0.2, radio * 1.06 * cos(PI / 8.0)))
			o.extruir("vidrio", Obra.vano(radio * 0.24, tambor * 0.62, 0.0, 4), -0.1, 0.03)
			o.marco(BLANCO, radio * 0.24, tambor * 0.62, 0.0, 0.12, -0.1, 0.14, 4)
			var e := Basis(Vector3.UP, giro + PI / 8.0)
			o.lugar = Transform3D(e, base)
			o.tornear(BLANCO, PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.13, 0.35), Vector2(0.2, 0.6), Vector2(0.0, 1.1)]), Vector3(0, tambor + 0.25, radio * 1.05), 8)
			for n in pasos:
				var p := perfil[n]
				var q := perfil[n + 1]
				for lado: float in [-1.0, 1.0]:
					var x := 0.09 * lado
					var alto := 0.09
					var v := [Vector3(0, p.y + alto, p.x + alto), Vector3(x, p.y, p.x + 0.01), Vector3(x, q.y, q.x + 0.01), Vector3(0, q.y + alto, q.x + alto)]
					if lado > 0.0:
						o.cuadro(BLANCO, v[0], v[1], v[2], v[3])
					else:
						o.cuadro(BLANCO, v[3], v[2], v[1], v[0])
	_libre(o)


static func _encoger(planta: PackedVector2Array, cuanto: float) -> PackedVector2Array:
	return Geometry2D.offset_polygon(planta, -cuanto, Geometry2D.JOIN_MITER)[0]
