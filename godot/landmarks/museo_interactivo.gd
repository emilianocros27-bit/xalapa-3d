extends RefCounted
## Museo Interactivo de Xalapa (MIX), hoy Kaná, Museo de Ciencia y Tecnología,
## con su planetario y la explanada de las esferas.
##
## La planta es de OpenStreetMap; las alturas, del LiDAR de INEGI. Armadura,
## acceso, avión, esferas y planetario se modelaron a mano viendo fotografías.

const Obra := preload("res://landmarks/comun.gd")

# Eje de la entrada sobre el paño de la fachada, a la altura del suelo del museo.
# x corre hacia el suroeste y z hacia la explanada.
const ESTE := 720972.4
const NORTE := 2159544.5
const ALTURA := 1312.0
const ROTACION_Y := 3.7638
const REEMPLAZA: Array[String] = ["way/145473963", "way/439078395", "4a9e1016-ae75-4254-8532-d68a3879c06c",
	"95452b17-206d-4c91-98b5-78644cddda65", "f34ebc79-dc4d-4c84-ae12-87bee9dbfa0d", "9be48d13-cc32-44b7-a054-08a529c85d76",
]
const DESPEJA: Array[Array] = [
	[Vector2(-47.0, 0.0), Vector2(-39.0, -36.0), Vector2(-39.0, -64.0), Vector2(-12.0, -64.0), Vector2(-12.0, -69.0), Vector2(15.0, -69.0), Vector2(15.0, 0.0)],
	[Vector2(-38.0, -23.1), Vector2(-41.4, -31.3), Vector2(-49.6, -34.7), Vector2(-57.8, -31.3), Vector2(-61.2, -23.1), Vector2(-57.8, -14.9), Vector2(-49.6, -11.5), Vector2(-41.4, -14.9)],
	[Vector2(-28.0, 78.0), Vector2(-8.0, 78.0), Vector2(-8.0, 96.0), Vector2(-28.0, 96.0)],
]
const REBAJA: Array[Array] = [
	[Vector3(-50.0, 0.9, 1.0), Vector3(-14.0, 0.9, 1.0), Vector3(-14.0, 0.9, 25.0)],
	[Vector3(-14.0, 1.85, 25.0), Vector3(17.0, 1.85, 25.0), Vector3(17.0, 1.85, 71.0), Vector3(-14.0, 1.85, 71.0)],
	[Vector3(-41.0, 2.05, 34.5), Vector3(-11.0, 2.05, 34.5), Vector3(-11.0, 2.05, 65.0), Vector3(-41.0, 2.05, 65.0)],
]

const CERCA := 190.0
const CONCRETO := "placa_concreto"
const LAMINA := "moldura_blanca"
const METAL := "cortina"
const NARANJA := "muro_naranja"
const CIMIENTO := -7.0
const TECHO := 10.9
const ALAS := 7.1
const TERRAZA := 3.3
const ENTRADA := 3.75
const EXPLANADA := 2.12
const PLANETARIO := Vector3(-49.6, 0.0, 23.1)

# Cuerpos en (este, norte) locales, con su altura.
const FRENTE: Array[Vector2] = [Vector2(24.5, 0.0), Vector2(24.4, 19.4), Vector2(-26.8, 22.0), Vector2(-29.5, 22.2), Vector2(-50.8, 0.0)]
const CENTRO: Array[Vector2] = [Vector2(20.0, 19.0), Vector2(20.0, 63.5), Vector2(-20.0, 63.5), Vector2(-20.0, 19.0)]
const ALA_NORTE: Array[Vector2] = [Vector2(-33.7, 28.0), Vector2(-31.4, 63.3), Vector2(-31.4, 72.0), Vector2(-37.2, 77.9), Vector2(-59.3, 78.1), Vector2(-59.4, 63.9), Vector2(-68.8, 64.0), Vector2(-69.0, 20.6), Vector2(-40.5, 20.3)]
const ALA_SUR: Array[Vector2] = [Vector2(51.8, 24.0), Vector2(51.7, 41.0), Vector2(59.4, 41.0), Vector2(59.2, 64.2), Vector2(31.2, 64.2), Vector2(31.2, 24.0)]
const FONDO: Array[Vector2] = [Vector2(18.4, 63.0), Vector2(18.4, 69.7), Vector2(-4.4, 69.7), Vector2(-10.6, 77.4), Vector2(-26.1, 77.3), Vector2(-26.0, 63.0)]


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "MuseoInteractivo"
	for detalle: bool in [true, false]:
		var parte := MeshInstance3D.new()
		parte.name = "Cerca" if detalle else "Lejos"
		parte.mesh = construir(detalle).malla(materiales)
		# Sin márgenes: con ellos no se ve ninguna de las dos si aparece en la franja.
		if detalle:
			parte.visibility_range_end = CERCA
		else:
			parte.visibility_range_begin = CERCA
		raiz.add_child(parte)
	return raiz


static func construir(detalle: bool) -> Obra:
	var o := Obra.new()
	_cuerpos(o, detalle)
	_piramides(o, detalle)
	_fachada(o, detalle)
	_armadura(o, detalle)
	_terraza(o, detalle)
	_estanque(o, detalle)
	_explanada(o, detalle)
	_planetario(o, detalle)
	_asta(o, detalle)
	o.lugar = Transform3D.IDENTITY
	return o


## Muro vertical entre dos vértices antihorarios, con x a lo largo y z hacia afuera.
static func _muro(a: Vector2, b: Vector2) -> Transform3D:
	var x := Vector3(b.x - a.x, 0, a.y - b.y).normalized()
	return Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3(a.x, 0, -a.y))


static func _cuerpo(o: Obra, planta: Array[Vector2], alto: float, detalle: bool, ventanas := true) -> void:
	var p := PackedVector2Array(planta)
	o.levantar(CONCRETO, p, CIMIENTO, alto - 0.4)
	for borde in Geometry2D.offset_polygon(p, 0.12, Geometry2D.JOIN_MITER):
		o.levantar(LAMINA, borde, alto - 0.4, alto)
	if not detalle:
		return
	# Costuras de la lámina, recortadas a la planta.
	var x := -68.0
	while x < 60.0:
		for tramo in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(x, 0.3), Vector2(x, 78.0)]), p):
			o.barra(METAL, Vector3(tramo[0].x, alto + 0.02, -tramo[0].y), Vector3(tramo[1].x, alto + 0.02, -tramo[1].y), 0.1, 0.08)
		x += 3.4
	if not ventanas:
		return
	for k in p.size():
		var a := p[k]
		var b := p[(k + 1) % p.size()]
		var largo := a.distance_to(b)
		if largo < 7.0:
			continue
		o.lugar = _muro(a, b)
		var n := int((largo - 2.0) / 3.6)
		for q in n:
			var c := largo / 2.0 + (q - (n - 1) / 2.0) * 3.6
			o.caja("vidrio", Vector3(c - 0.9, alto - 2.6, -0.1), Vector3(c + 0.9, alto - 1.4, 0.04))
			o.caja(METAL, Vector3(c - 1.0, alto - 2.72, -0.1), Vector3(c + 1.0, alto - 2.6, 0.12))
	o.lugar = Transform3D.IDENTITY


static func _cuerpos(o: Obra, detalle: bool) -> void:
	_cuerpo(o, FRENTE, TECHO, detalle, false)
	_cuerpo(o, CENTRO, TECHO + 0.04, detalle, false)
	_cuerpo(o, ALA_NORTE, ALAS, detalle)
	_cuerpo(o, ALA_SUR, ALAS, detalle)
	_cuerpo(o, FONDO, 8.0, detalle)
	# Bodega alta de atrás.
	_cuerpo(o, [Vector2(-9.5, 78.5), Vector2(-9.5, 94.0), Vector2(-26.5, 94.0), Vector2(-26.5, 78.5)] as Array[Vector2], 12.8, detalle, false)
	# Pasillos bajos entre la nave y las alas.
	o.levantar(LAMINA, Obra.rectangulo(-33.5, 45.0, -19.5, 63.0), CIMIENTO, 4.4)
	o.levantar(LAMINA, Obra.rectangulo(19.5, 20.5, 31.5, 31.0), CIMIENTO, 4.4)
	o.levantar(LAMINA, Obra.rectangulo(19.5, 42.0, 31.5, 63.5), CIMIENTO, 6.6)
	if detalle:
		# Hilera de ventanas cuadradas en la cabecera de la nave.
		o.lugar = _muro(FRENTE[0], FRENTE[1])
		for k in 7:
			o.caja("vidrio", Vector3(2.0 + k * 2.4, 6.6, -0.1), Vector3(3.1 + k * 2.4, 7.7, 0.04))
		o.lugar = Transform3D.IDENTITY


## Pirámide truncada; `arriba` es la mitad del lado de su corona.
static func _piramide(o: Obra, material: String, centro: Vector3, medio: float, alto: float, arriba: float, nervios: int) -> void:
	for k in 4:
		o.lugar = Transform3D(Basis(Vector3.UP, k * PI / 2.0), centro)
		var a := Vector3(-medio, 0, medio)
		var b := Vector3(medio, 0, medio)
		var c := Vector3(arriba, alto, arriba)
		var d := Vector3(-arriba, alto, arriba)
		o.cuadro(material, a, b, c, d)
		o.barra(METAL, a, d, 0.22, 0.14)
		# Cada nervio sube derecho hasta topar con la arista.
		for q in range(1, nervios):
			var x := lerpf(-medio, medio, float(q) / nervios)
			var t := minf(1.0, (medio - absf(x)) / (medio - arriba))
			o.barra(METAL, Vector3(x, 0.03, medio), Vector3(x, alto * t + 0.03, lerpf(medio, arriba, t)), 0.08, 0.08)
	o.lugar = Transform3D.IDENTITY


static func _piramides(o: Obra, detalle: bool) -> void:
	o.levantar(LAMINA, Obra.rectangulo(-16.8, 25.2, 16.8, 58.8), TECHO, TECHO + 0.5)
	_piramide(o, LAMINA, Vector3(0, TECHO + 0.5, -42), 16.4, 6.6, 4.4, 22 if detalle else 0)
	# Linterna: faja de vidrio y remate.
	o.caja("vidrio", Vector3(-4.0, TECHO + 7.0, -46.0), Vector3(4.0, TECHO + 7.7, -38.0))
	_piramide(o, LAMINA, Vector3(0, TECHO + 7.7, -42), 4.7, 3.4, 0.05, 7 if detalle else 0)
	# Pirámide de vidrio sobre el vestíbulo.
	o.levantar(LAMINA, Obra.rectangulo(-5.0, 7.5, 5.0, 17.5), TECHO, TECHO + 0.4)
	_piramide(o, "vidrio", Vector3(0, TECHO + 0.4, -12.5), 4.6, 4.2, 0.05, 6 if detalle else 0)
	if detalle:
		# Equipos en la azotea.
		for p: Vector2 in [Vector2(-34, 9), Vector2(-24, 14), Vector2(17, 10), Vector2(-45, 45), Vector2(44, 50), Vector2(-52, 36)]:
			var y := TECHO if p.y < 20.0 else ALAS
			o.caja(METAL, Vector3(p.x - 1.0, y, -p.y - 0.8), Vector3(p.x + 1.0, y + 1.0, -p.y + 0.8))


static func _fachada(o: Obra, detalle: bool) -> void:
	# Cristal del vestíbulo, con sus lonas de colores.
	o.caja("vidrio", Vector3(-11.0, ENTRADA - 0.4, -0.3), Vector3(11.0, 8.7, 0.08))
	o.caja(METAL, Vector3(-11.2, 7.35, 0.08), Vector3(11.2, 7.5, 0.2))
	o.caja(CONCRETO, Vector3(-4.0, 6.6, 0.08), Vector3(4.0, 7.4, 0.24))
	const LONAS := ["muro_naranja", "tela_roja", "muro_crema", "mosaico_verde", "toldo_verde", "tela_roja", "muro_crema", "muro_naranja"]
	for k in 8:
		var x := -10.9 + k * 1.7 if k < 4 else 4.1 + (k - 4) * 1.7
		o.caja(LONAS[k], Vector3(x, 6.1, 0.08), Vector3(x + 1.66, 7.3, 0.18))
		if detalle:
			o.caja(LAMINA, Vector3(x + 0.4, 6.35, 0.18), Vector3(x + 1.26, 6.47, 0.2))
			o.caja(LAMINA, Vector3(x + 0.58, 6.6, 0.18), Vector3(x + 1.08, 7.08, 0.2))
	if detalle:
		for k in 13:
			var x := -11.0 + k * 22.0 / 12.0
			o.caja(METAL, Vector3(x - 0.05, ENTRADA - 0.4, 0.08), Vector3(x + 0.05, 8.7, 0.17))
		# Juntas del concreto a los lados.
		for tramo: Vector2 in [Vector2(-50.0, -11.3), Vector2(11.3, 24.4)]:
			for y: float in [2.4, 4.8, 7.2]:
				o.caja("sombra", Vector3(tramo.x, y, 0.0), Vector3(tramo.y, y + 0.05, 0.015))
	_portal(o, detalle)


## Módulo blanco de la entrada, como la esclusa de una nave.
static func _portal(o: Obra, detalle: bool) -> void:
	const Y := ENTRADA
	for s: float in [-1.0, 1.0]:
		var lado := PackedVector2Array([Vector2(s * 2.9, Y), Vector2(s * 4.1, Y), Vector2(s * 4.5, Y + 0.7), Vector2(s * 4.5, Y + 2.1), Vector2(s * 3.6, Y + 3.0), Vector2(s * 2.9, Y + 3.0)])
		o.extruir(LAMINA, lado, 0.0, 2.2)
		if detalle:
			o.caja(NARANJA, Vector3(s * 3.5 - 0.35, Y + 0.6, 2.2), Vector3(s * 3.5 + 0.35, Y + 0.68, 2.23))
			o.caja(NARANJA, Vector3(s * 3.5 - 0.35, Y + 2.0, 2.2), Vector3(s * 3.5 + 0.35, Y + 2.08, 2.23))
			for k in 6:
				o.caja("sombra", Vector3(s * 3.5 - 0.3, Y + 0.85 + k * 0.17, 2.2), Vector3(s * 3.5 + 0.3, Y + 0.92 + k * 0.17, 2.22))
	o.caja(LAMINA, Vector3(-3.0, Y + 2.55, 0.0), Vector3(3.0, Y + 3.0, 2.2))
	o.caja(LAMINA, Vector3(-3.0, Y, 0.0), Vector3(3.0, Y + 2.6, 0.7))
	for s: float in [-1.0, 1.0]:
		o.caja("tela_roja", Vector3(s * 0.95 - 0.8, Y + 2.2, 0.7), Vector3(s * 0.95 + 0.8, Y + 2.45, 0.74))
		if not detalle:
			continue
		# Hoja doble con su contorno.
		for h: float in [-0.4, 0.4]:
			var x := s * 0.95 + h
			o.caja("tela_roja", Vector3(x - 0.39, Y + 0.02, 0.7), Vector3(x + 0.39, Y + 2.1, 0.72))
			o.caja(LAMINA, Vector3(x - 0.36, Y + 0.05, 0.72), Vector3(x + 0.36, Y + 2.07, 0.75))
			o.caja("vidrio", Vector3(x - 0.14, Y + 1.25, 0.75), Vector3(x + 0.14, Y + 1.75, 0.76))
			o.caja("sombra", Vector3(x - signf(h) * 0.26 - 0.03, Y + 0.85, 0.75), Vector3(x - signf(h) * 0.26 + 0.03, Y + 1.15, 0.79))
		o.letrero(LAMINA, "SALIDA" if s < 0.0 else "ENTRADA", Vector3(s * 0.95, Y + 2.32, 0.75), 0.16, 0.02)


## Armadura espacial que vuela sobre la entrada.
static func _armadura(o: Obra, detalle: bool) -> void:
	const X0 := -24.0
	const X1 := 22.0
	const ABAJO := 8.75
	const ARRIBA := 10.6
	const VUELO := 4.2
	o.caja(LAMINA, Vector3(X0, ARRIBA, 0.0), Vector3(X1, TECHO - 0.02, VUELO))
	o.caja(LAMINA, Vector3(-8.0, TECHO, -0.5), Vector3(8.0, TECHO + 0.28, VUELO + 0.7))
	var n := 20 if detalle else 7
	var paso := (X1 - X0) / n
	var g := 0.1 if detalle else 0.16
	for z: float in [1.0, 3.2]:
		o.barra(METAL, Vector3(X0, ABAJO, z), Vector3(X1, ABAJO, z), 0.13, 0.13)
	for k in n:
		var x := X0 + k * paso
		var medio := x + paso / 2.0
		for f: Array in [[3.2, VUELO - 0.1], [1.0, 2.1]]:
			o.barra(METAL, Vector3(x, ARRIBA, f[1]), Vector3(medio, ABAJO, f[0]), g, g)
			o.barra(METAL, Vector3(medio, ABAJO, f[0]), Vector3(x + paso, ARRIBA, f[1]), g, g)
			if not detalle:
				break
		if detalle:
			o.barra(METAL, Vector3(medio, ABAJO, 1.0), Vector3(medio, ABAJO, 3.2), g, g)
			o.barra(METAL, Vector3(medio, ABAJO, 3.2), Vector3(x, ARRIBA, 2.1), g, g)
			o.barra(METAL, Vector3(medio, ABAJO, 1.0), Vector3(x, ARRIBA, 0.1), g, g)
			o.barra(METAL, Vector3(x, ARRIBA - 0.05, 0.0), Vector3(x, ARRIBA - 0.05, VUELO), 0.09, 0.09)
	for x: float in [-11.3, 11.3]:
		o.caja(METAL, Vector3(x - 0.12, 0, 3.05), Vector3(x + 0.12, ABAJO, 3.35))


## Terraza de la entrada, su escalinata y los pretiles naranjas.
static func _terraza(o: Obra, detalle: bool) -> void:
	o.caja(CONCRETO, Vector3(-15.5, CIMIENTO, 0.0), Vector3(12.5, TERRAZA, 24.0))
	for k in 3:
		o.caja(CONCRETO, Vector3(-5.6, TERRAZA, 0.0), Vector3(5.6, TERRAZA + 0.15 * (3 - k), 4.4 + k * 0.42))
	var escalones := 7
	for k in escalones:
		var y := TERRAZA - (k + 1) * (TERRAZA - EXPLANADA) / (escalones + 1)
		o.caja(CONCRETO, Vector3(-15.5, CIMIENTO, 24.0), Vector3(12.5, y, 24.0 + (k + 1) * 0.45))
	# Pretiles: del portal hacia afuera y luego hasta la escalinata.
	for s: float in [-1.0, 1.0]:
		var fin := 15.3 if s < 0.0 else 12.3
		var linea: Array[Vector3] = [Vector3(s * 5.9, 0, 4.4), Vector3(s * 8.6, 0, 9.0), Vector3(s * fin, 0, 9.0), Vector3(s * fin, 0, 23.6)]
		for k in 3:
			o.barra(NARANJA, linea[k] + Vector3.UP * TERRAZA, linea[k + 1] + Vector3.UP * TERRAZA, 0.32, 1.1)
		# Jardinera entre el pretil y el cristal.
		var cama := PackedVector2Array([Vector2(s * 6.1, -4.4), Vector2(s * 8.7, -8.8), Vector2(s * fin, -8.8), Vector2(s * fin, -0.4), Vector2(s * 6.1, -0.4)])
		o.levantar("toldo_verde", cama, TERRAZA, TERRAZA + 1.0)
	if not detalle:
		return
	o.letrero("tela_roja", "COVEICYDET", Vector3(-11.6, TERRAZA + 0.55, 9.6), 0.95, 0.35)
	o.letrero(LAMINA, "KANÁ", Vector3(10.4, TERRAZA + 0.6, 9.7), 1.0, 0.4)
	# Cipreses en espiral.
	for p: Vector2 in [Vector2(-6.7, 8.2), Vector2(6.7, 8.2), Vector2(-14.6, 15.0), Vector2(11.6, 15.0), Vector2(-14.6, 22.8), Vector2(11.6, 22.8)]:
		var c := Vector3(p.x, TERRAZA, p.y)
		o.tornear("muro_crema", PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.46, 0.65), Vector2(0.52, 0.75), Vector2(0.0, 0.7)]), c, 10)
		var perfil := PackedVector2Array([Vector2(0.08, 0.7)])
		for k in 5:
			perfil.append(Vector2(0.55 - k * 0.08, 0.95 + k * 0.48))
			perfil.append(Vector2(0.22 - k * 0.03, 1.25 + k * 0.48))
		perfil.append(Vector2(0.0, 3.5))
		o.tornear("toldo_verde", perfil, c, 8)


## Estanque triangular con el avión.
static func _estanque(o: Obra, detalle: bool) -> void:
	o.levantar(CONCRETO, PackedVector2Array([Vector2(-15.5, -0.3), Vector2(-45.0, -0.3), Vector2(-15.5, -23.0)]), CIMIENTO, 1.25)
	var orilla: Array[Vector3] = [Vector3(-15.5, 1.2, 23.0), Vector3(-45.0, 1.2, 0.4)]
	o.barra(NARANJA, orilla[0], orilla[1], 0.4, 0.75)
	# Fuselaje acostado: el eje del torneado apunta a la nariz.
	const Y := 3.5
	var lados := 14 if detalle else 7
	o.lugar = Transform3D(Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK), Vector3(-17.5, Y, 8.5))
	o.tornear(LAMINA, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.32, 0.5), Vector2(0.75, 3.0), Vector2(0.88, 5.5), Vector2(0.88, 10.2), Vector2(0.72, 11.8), Vector2(0.4, 12.9), Vector2(0.0, 13.5)]), Vector3.ZERO, lados)
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(-17.5, Y, 8.5))
	# Alas y cola, en planta (x, fondo).
	for s: float in [-1.0, 1.0]:
		o.levantar(LAMINA, PackedVector2Array([Vector2(-8.6, 0.0), Vector2(-5.2, 0.0), Vector2(-3.4, s * 6.6), Vector2(-4.8, s * 6.6)]), -0.62, -0.42)
		o.levantar(LAMINA, PackedVector2Array([Vector2(-1.9, 0.0), Vector2(-0.5, 0.0), Vector2(0.4, s * 2.6), Vector2(-0.4, s * 2.6)]), 0.45, 0.57)
	o.extruir("muro_crema", PackedVector2Array([Vector2(-2.9, 0.4), Vector2(-0.4, 0.2), Vector2(0.9, 3.1), Vector2(-0.3, 3.1)]), -0.09, 0.09)
	for x: float in [-10.8, -5.6]:
		o.caja(METAL, Vector3(x - 0.12, 1.2 - Y, -0.12), Vector3(x + 0.12, -0.6, 0.12))
	if detalle:
		for s: float in [-1.0, 1.0]:
			o.lugar = Transform3D(Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK), Vector3(-19.6, Y + 0.25, 8.5 + s * 1.15))
			o.tornear(METAL, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.26, 0.05), Vector2(0.4, 0.9), Vector2(0.36, 2.2), Vector2(0.0, 2.1)]), Vector3.ZERO, 10)
			o.lugar = Transform3D(Basis.IDENTITY, Vector3(-17.5, Y, 8.5))
			for k in 5:
				o.caja("vidrio", Vector3(-9.9 + k * 0.8, 0.22, s * 0.8 - 0.07), Vector3(-9.5 + k * 0.8, 0.55, s * 0.8 + 0.07))
			o.caja("tela_roja", Vector3(-11.0, -0.12, s * 0.84 - 0.05), Vector3(-5.5, 0.04, s * 0.84 + 0.05))
		o.caja("vidrio", Vector3(-12.05, 0.3, -0.45), Vector3(-11.4, 0.62, 0.45))
	o.lugar = Transform3D.IDENTITY


static func _explanada(o: Obra, detalle: bool) -> void:
	o.caja("cantera", Vector3(-11.6, CIMIENTO, 27.0), Vector3(14.0, EXPLANADA, 69.0))
	o.caja(CONCRETO, Vector3(-38.0, CIMIENTO, 37.0), Vector3(-12.2, 2.3, 62.5))
	if not detalle:
		return
	for x: float in [-11.4, 13.8]:
		o.caja(CONCRETO, Vector3(x - 0.2, EXPLANADA, 28.0), Vector3(x + 0.2, EXPLANADA + 0.02, 69.0))
	# Esferas de piedra y registros oscuros en cuadrícula.
	var azar := RandomNumberGenerator.new()
	azar.seed = 1992
	for i in 6:
		for j in 6:
			var c := Vector3(-35.5 + i * 4.2, 2.3, 39.5 + j * 4.1)
			if (i + j) % 2 == 0:
				o.caja("piedra", c + Vector3(-0.55, 0, -0.55), c + Vector3(0.55, 0.012, 0.55))
			c += Vector3(azar.randf_range(-1.3, 1.3), 0, azar.randf_range(-1.3, 1.3))
			var r := azar.randf_range(0.36, 0.55)
			var perfil := PackedVector2Array()
			for k in 8:
				var t := -PI / 2.0 + PI * k / 7.0
				perfil.append(Vector2(maxf(0.0, cos(t) * r), r * 0.94 + sin(t) * r))
			o.tornear("moldura_gris", perfil, c, 12)
	# Faroles verdes de globo.
	for p: Vector2 in [Vector2(-11.9, 30.0), Vector2(-11.9, 46.0), Vector2(-11.9, 62.0), Vector2(14.3, 30.0), Vector2(14.3, 46.0), Vector2(14.3, 62.0), Vector2(-38.3, 36.5), Vector2(-38.3, 62.8)]:
		o.tornear("toldo_verde", PackedVector2Array([Vector2(0.16, 0.0), Vector2(0.07, 0.4), Vector2(0.05, 4.2), Vector2(0.16, 4.3), Vector2(0.0, 4.35)]), Vector3(p.x, 1.4, p.y), 8)
		o.tornear("farol", PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.24, 0.1), Vector2(0.3, 0.3), Vector2(0.24, 0.5), Vector2(0.0, 0.6)]), Vector3(p.x, 5.72, p.y), 10)
	# Astas junto a la escalinata.
	for k in 5:
		o.tornear(METAL, PackedVector2Array([Vector2(0.07, 0.0), Vector2(0.04, 8.5), Vector2(0.0, 8.6)]), Vector3(13.3, EXPLANADA, 31.5 + k * 1.7), 7)


## Cilindro verde con la tapa inclinada, tras un muro curvo de placas.
static func _planetario(o: Obra, detalle: bool) -> void:
	const R := 7.0
	const FRENTE_P := Vector2(0.64, 0.77)   # hacia la explanada
	var lados := 32 if detalle else 16
	var borde := func(s: int, r: float, y0: float, y1: float) -> Vector3:
		var a := TAU * s / lados
		var v := Vector2(cos(a), sin(a))
		return PLANETARIO + Vector3(v.x * r, lerpf(y0, y1, (v.dot(FRENTE_P.rotated(-0.6)) + 1.0) / 2.0), v.y * r)
	for s in lados:
		var t := s + 1
		var a0: Vector3 = borde.call(s, R, CIMIENTO, CIMIENTO)
		var b0: Vector3 = borde.call(t, R, CIMIENTO, CIMIENTO)
		var a1: Vector3 = borde.call(s, R, 5.2, 8.0)
		var b1: Vector3 = borde.call(t, R, 5.2, 8.0)
		o.cuadro("mosaico_verde", b0, a0, a1, b1)
		var a2: Vector3 = borde.call(s, R - 0.3, 5.2, 8.0)
		var b2: Vector3 = borde.call(t, R - 0.3, 5.2, 8.0)
		o.cuadro("mosaico_verde", b1, a1, a2, b2)
		o.tri("azotea", PLANETARIO + Vector3.UP * 6.5, b2 + Vector3.DOWN * 0.1, a2 + Vector3.DOWN * 0.1)
		o.cuadro("mosaico_verde", a2 + Vector3.DOWN * 0.1, b2 + Vector3.DOWN * 0.1, b2, a2)
		if detalle and s % 2 == 0:
			o.barra("sombra", borde.call(s, R + 0.01, 0.0, 0.0), borde.call(s, R + 0.01, 5.2, 8.0), 0.05, 0.05)
	# Muro de placas alrededor, abierto en la entrada.
	var centro := FRENTE_P.angle()
	var n := 14
	for k in n:
		if k == 7 or k == 6:
			continue
		var a := centro - 1.75 + 3.5 * k / n
		var b := centro - 1.75 + 3.5 * (k + 1) / n
		var p := PLANETARIO + Vector3(cos(a) * 10.6, -3.0, sin(a) * 10.6)
		var q := PLANETARIO + Vector3(cos(b) * 10.6, -3.0, sin(b) * 10.6)
		o.barra(CONCRETO, p, q, 0.3, 7.2)
		if detalle:
			o.tornear(CONCRETO, PackedVector2Array([Vector2(0.28, 0.0), Vector2(0.28, 7.6), Vector2(0.0, 7.6)]), p, 8)
	# Portal verde.
	var z := Vector3(FRENTE_P.x, 0, FRENTE_P.y).normalized()
	o.lugar = Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), PLANETARIO)
	for s: float in [-1.0, 1.0]:
		o.caja("mosaico_verde", Vector3(s * 1.75 - 0.45, -3.0, 5.5), Vector3(s * 1.75 + 0.45, 4.6, 10.9))
	o.caja("mosaico_verde", Vector3(-1.4, 3.4, 5.5), Vector3(1.4, 4.6, 10.9))
	o.caja("vidrio", Vector3(-1.4, -3.0, 9.6), Vector3(1.4, 3.4, 9.8))
	o.caja(CONCRETO, Vector3(-3.0, -3.0, 9.8), Vector3(3.0, 0.95, 14.5))
	if detalle:
		o.caja(METAL, Vector3(-0.05, 0.95, 9.8), Vector3(0.05, 3.4, 9.88))
		# Letras una por una para que sigan la curva.
		var texto := "PLANETARIO"
		for k in texto.length():
			var giro := (k - 4.5) * 0.105
			o.lugar = Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), PLANETARIO) * Transform3D(Basis(Vector3.UP, giro), Vector3.ZERO)
			o.letrero("muro_crema", texto[k], Vector3(0, 5.75, R + 0.12), 0.7, 0.12)
	o.lugar = Transform3D.IDENTITY
	# Cápsula espacial en el jardín.
	var c := Vector3(-35.0, 0.9, 29.0)
	o.tornear(LAMINA, PackedVector2Array([Vector2(1.5, 0.0), Vector2(1.95, 0.5), Vector2(0.75, 2.9), Vector2(0.6, 3.1), Vector2(0.0, 3.1)]), c, 16 if detalle else 8)
	if detalle:
		o.lugar = Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, -0.46), c + Basis(Vector3.UP, 0.5) * Vector3(0, 1.7, 1.36))
		o.caja("sombra", Vector3(-0.42, -0.4, 0.0), Vector3(0.42, 0.4, 0.07))
		o.lugar = Transform3D.IDENTITY


## Asta monumental de la glorieta, con la bandera caída.
static func _asta(o: Obra, detalle: bool) -> void:
	var p := Vector3(-22.7, 1.2, 87.9)
	o.tornear("piedra", PackedVector2Array([Vector2(3.0, 0.0), Vector2(3.0, 1.2), Vector2(2.4, 1.2), Vector2(2.4, 1.6), Vector2(0.0, 1.6)]), p, 16 if detalle else 8)
	o.tornear(LAMINA, PackedVector2Array([Vector2(0.42, 1.6), Vector2(0.16, 34.0), Vector2(0.0, 34.4)]), p, 12 if detalle else 6)
	# Tres franjas que ondulan en pliegues.
	var pliegues := 6 if detalle else 2
	const FRANJAS := ["toldo_verde", LAMINA, "tela_roja"]
	for f in 3:
		for k in pliegues:
			var puntos: Array[Vector3] = []
			for u: float in [float(k) / pliegues, float(k + 1) / pliegues]:
				var v := (f + u) / 3.0
				var x := 0.2 + v * 6.0
				var caida := v * v * 5.5
				var z := sin(v * 11.0) * 0.55 * v
				puntos.append(p + Vector3(x, 33.6 - caida, z))
				puntos.append(p + Vector3(x * 0.9, 25.6 - caida, z * 1.4))
			o.cuadro(FRANJAS[f], puntos[1], puntos[3], puntos[2], puntos[0])
			o.cuadro(FRANJAS[f], puntos[3], puntos[1], puntos[0], puntos[2])
