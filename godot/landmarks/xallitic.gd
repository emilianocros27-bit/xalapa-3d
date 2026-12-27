extends RefCounted
## Xallitic, en Xalapa: los lavaderos techados, su plaza con glifos, el muro de la
## cruz y los arcos blancos del puente que pasa encima.
##
## La planta de los lavaderos viene de OpenStreetMap; suelo y alturas, del LiDAR de
## INEGI. Lo demás se modeló viendo fotografías de Wikimedia Commons, con medidas
## estimadas. Son supuestos: la plaza a nivel, el acomodo de las piletas, el número
## de arcos y lo que no sale en las fotos. El tablero del puente lo dibuja el
## pipeline; aquí solo se viste por fuera.

const Obra := preload("res://landmarks/comun.gd")

# Esquina de los lavaderos más cercana al puente, al nivel de la plaza, que queda
# al frente (suroeste).
const ESTE := 718016.95
const NORTE := 2160954.64
const ALTURA := 1400.0
const ROTACION_Y := -0.7225
const REEMPLAZA: Array[String] = ["way/228020999"]
## Lavaderos con plaza y andador, y la franja del puente.
const DESPEJA: Array[Array] = [
	[Vector2(-10.0, 12.5), Vector2(19.5, 12.5), Vector2(19.5, 0.0), Vector2(27.0, 0.0), Vector2(27.0, -21.0), Vector2(-10.0, -21.0)],
	[Vector2(-5.9, -39.9), Vector2(0.1, -34.6), Vector2(-47.6, 18.0), Vector2(-53.6, 12.7)],
]
## La plaza es plana y el terreno del LiDAR baja en rampa.
const REBAJA: Array[Array] = [
	[Vector3(-9.0, -0.3, -12.3), Vector3(19.5, -0.3, -12.3), Vector3(19.5, -0.3, 0.0), Vector3(-9.0, -0.3, 0.0)],
	[Vector3(-9.0, -0.3, 0.0), Vector3(25.0, -0.3, 0.0), Vector3(25.0, -0.3, 20.0), Vector3(-9.0, -0.3, 20.0)],
	[Vector3(-9.0, -2.5, -9.0), Vector3(4.0, -2.5, -9.0), Vector3(4.0, -2.5, 19.5), Vector3(-9.0, -2.5, 19.5)],
]

const ROJO := "muro_almagre"
const CREMA := "moldura_blanca"
const CAL := "muro_cal"
const LOSA := "placa_concreto"
const PIEDRA := "piedra"
const PASTO := "hoja_maceta"

const CIMIENTO := -4.0
const LARGO := 19.1
const FONDO := 7.5
const BARDA := 13.4          # entre la plaza y el andador
const ORILLA := 19.6         # seto del andador
const MURO_X := -3.4         # muro de la cruz
const MURO_Z := 7.4
const HACIA_ORIENTE := PI / 2.0
## Nivel del andador en (x, altura): baja junto a la plaza.
const ANDADOR: Array[Vector2] = [Vector2(-9.0, 3.9), Vector2(-6.0, 3.3), Vector2(-2.0, 2.55), Vector2(2.0, 2.05), Vector2(6.0, 1.55), Vector2(10.0, 1.15),
	Vector2(12.4, 0.96), Vector2(14.6, 0.96), Vector2(18.0, 0.6), Vector2(22.0, 0.3), Vector2(26.5, 0.02)]
const BAJADA := Vector2(12.5, 14.5)


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Xallitic"
	for detalle: bool in [true, false]:
		var parte := MeshInstance3D.new()
		parte.name = "Cerca" if detalle else "Lejos"
		parte.mesh = construir(detalle).malla(materiales)
		if detalle:
			parte.visibility_range_end = 150.0
		else:
			parte.visibility_range_begin = 150.0
		raiz.add_child(parte)
	return raiz


static func construir(detalle: bool) -> Obra:
	var o := Obra.new()
	_plaza(o, detalle)
	_andador(o, detalle)
	_lavaderos(o, detalle)
	_jardin(o, detalle)
	_muro_cruz(o, detalle)
	_puente(o, detalle)
	return o


static func _en(o: Obra, x: float, y: float, z: float, giro := 0.0) -> void:
	o.lugar = Transform3D(Basis(Vector3.UP, giro), Vector3(x, y, z))


static func _libre(o: Obra) -> void:
	o.lugar = Transform3D.IDENTITY


## Franja de ancho `grueso` centrada en una línea del plano xy.
static func _cinta(o: Obra, material: String, linea: PackedVector2Array, grueso: float, z0: float, z1: float) -> void:
	var lados := PackedVector2Array()
	for k in linea.size():
		var rumbo := (linea[mini(k + 1, linea.size() - 1)] - linea[maxi(k - 1, 0)]).normalized()
		lados.append(Vector2(-rumbo.y, rumbo.x) * grueso / 2.0)
	for k in linea.size() - 1:
		o.extruir(material, PackedVector2Array([linea[k] - lados[k], linea[k + 1] - lados[k + 1], linea[k + 1] + lados[k + 1], linea[k] + lados[k]]), z0, z1)


static func _arco(centro: Vector2, radio: float, g0: float, g1: float, pasos: int) -> PackedVector2Array:
	var linea := PackedVector2Array()
	for k in pasos + 1:
		linea.append(centro + Vector2.from_angle(lerpf(g0, g1, float(k) / pasos)) * radio)
	return linea


## Acuesta el plano xy sobre el piso: `y` queda hacia el fondo.
static func _piso(o: Obra, x: float, y: float, z: float) -> void:
	o.lugar = Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(x, y, z))


static func _nivel(x: float) -> float:
	for k in ANDADOR.size() - 1:
		if x <= ANDADOR[k + 1].x:
			return remap(clampf(x, ANDADOR[k].x, ANDADOR[k + 1].x), ANDADOR[k].x, ANDADOR[k + 1].x, ANDADOR[k].y, ANDADOR[k + 1].y)
	return ANDADOR[-1].y


static func _plaza(o: Obra, detalle: bool) -> void:
	o.caja(LOSA, Vector3(MURO_X, CIMIENTO, -FONDO), Vector3(LARGO, 0.0, BARDA))
	o.extruir(LOSA, PackedVector2Array([Vector2(LARGO, CIMIENTO), Vector2(26.0, CIMIENTO), Vector2(26.0, -0.22), Vector2(LARGO, 0.0)]), 0.3, BARDA)
	if not detalle:
		return
	# Fajas de laja que cuadriculan el piso.
	for x: float in [1.0, 6.6, 12.2, 17.8]:
		o.caja(PIEDRA, Vector3(x - 0.3, -0.05, 0.6), Vector3(x + 0.3, 0.012, BARDA - 0.1))
	for z: float in [4.6, 9.2]:
		o.caja(PIEDRA, Vector3(MURO_X + 1.4, -0.05, z - 0.3), Vector3(LARGO, 0.016, z + 0.3))
	# Salpicadura de agua, pintada de blanco.
	_piso(o, 9.4, 0.0, 7.0)
	var mancha := PackedVector2Array()
	const PUNTAS: Array[float] = [2.6, 1.0, 1.9, 0.9, 2.9, 1.0, 1.6, 0.8, 2.7, 1.1, 2.1, 0.9, 2.4, 1.0]
	for k in PUNTAS.size() * 3:
		var u := k / 3.0
		var i := int(u)
		var r := lerpf(PUNTAS[i], PUNTAS[(i + 1) % PUNTAS.size()], smoothstep(0.0, 1.0, u - i))
		mancha.append(Vector2.from_angle(TAU * u / PUNTAS.size()) * Vector2(r, r * 0.62))
	o.extruir(CREMA, mancha, 0.0, 0.022)
	for p: Vector2 in [Vector2(-3.2, 0.9), Vector2(-3.4, -0.4), Vector2(3.4, 0.8), Vector2(3.2, -0.7), Vector2(1.2, 2.0), Vector2(-0.9, -1.9), Vector2(-1.8, 1.7)]:
		o.extruir(CREMA, _arco(p, 0.24, 0.0, TAU * 0.9, 9), 0.0, 0.022)
	# Voluta de la palabra.
	_piso(o, 16.2, 0.0, 7.2)
	var espiral := PackedVector2Array()
	for k in 19:
		var u := k / 18.0
		espiral.append(Vector2.from_angle(-1.0 + TAU * 1.4 * u) * lerpf(0.95, 0.12, u))
	_cinta(o, CREMA, espiral, 0.16, 0.0, 0.022)
	_cinta(o, CREMA, PackedVector2Array([espiral[0], Vector2(1.2, -0.75), Vector2(1.9, -0.5)]), 0.16, 0.0, 0.022)
	_libre(o)
	for p: Vector2 in [Vector2(3.2, 11.0), Vector2(20.5, 11.2), Vector2(22.5, 3.0)]:
		_farol(o, Vector3(p.x, -0.1, p.y))
	for x: float in [20.6]:
		_banca(o, Vector3(x, -0.06, 2.0))


static func _farol(o: Obra, p: Vector3) -> void:
	o.tornear("cortina", PackedVector2Array([Vector2(0.11, -0.3), Vector2(0.11, 0.3), Vector2(0.06, 0.36), Vector2(0.045, 5.0), Vector2(0.0, 5.0)]), p, 8)
	# Pantalla de cono invertido, con su tapa.
	o.tornear("farol", PackedVector2Array([Vector2(0.05, 5.0), Vector2(0.27, 5.42)]), p, 12)
	o.tornear("cortina", PackedVector2Array([Vector2(0.27, 5.42), Vector2(0.33, 5.44), Vector2(0.33, 5.5), Vector2(0.0, 5.56)]), p, 12)


static func _banca(o: Obra, p: Vector3) -> void:
	for k in 4:
		o.caja("hierro_verde", p + Vector3(-0.8, 0.42, -0.2 + k * 0.11), p + Vector3(0.8, 0.45, -0.11 + k * 0.11))
	for k in 3:
		o.caja("hierro_verde", p + Vector3(-0.8, 0.55 + k * 0.13, -0.29), p + Vector3(0.8, 0.64 + k * 0.13, -0.26))
	for x: float in [-0.75, 0.7]:
		o.caja("hierro_verde", p + Vector3(x, 0.0, -0.27), p + Vector3(x + 0.05, 0.9, -0.22))
		o.caja("hierro_verde", p + Vector3(x, 0.0, 0.18), p + Vector3(x + 0.05, 0.42, 0.23))
		o.caja("hierro_verde", p + Vector3(x, 0.37, -0.25), p + Vector3(x + 0.05, 0.42, 0.23))


## Andador de laja, más alto que la plaza, con su barda y sus escalones.
static func _andador(o: Obra, detalle: bool) -> void:
	var perfil := PackedVector2Array([Vector2(ANDADOR[-1].x, CIMIENTO), Vector2(ANDADOR[0].x, CIMIENTO)])
	perfil.append_array(PackedVector2Array(ANDADOR))
	o.extruir("laja", perfil, BARDA, ORILLA + 0.5)
	# Barda, cortada donde se baja a la plaza.
	for t: Vector2 in [Vector2(MURO_X, BAJADA.x), Vector2(BAJADA.y, 25.5)]:
		var pasos := 6
		for k in pasos:
			var a := lerpf(t.x, t.y, float(k) / pasos)
			var b := lerpf(t.x, t.y, float(k + 1) / pasos)
			var ya := _nivel(a) + 0.5
			var yb := _nivel(b) + 0.5
			o.extruir(CREMA, PackedVector2Array([Vector2(a, CIMIENTO), Vector2(b, CIMIENTO), Vector2(b, yb), Vector2(a, ya)]), BARDA - 0.12, BARDA + 0.12)
			o.extruir(ROJO, PackedVector2Array([Vector2(a, ya), Vector2(b, yb), Vector2(b, yb + 0.1), Vector2(a, ya + 0.1)]), BARDA - 0.17, BARDA + 0.17)
	for x: float in [BAJADA.x - 0.2, BAJADA.y + 0.2]:
		o.caja(ROJO, Vector3(x - 0.24, CIMIENTO, BARDA - 0.24), Vector3(x + 0.24, 1.75, BARDA + 0.24))
		o.caja(ROJO, Vector3(x - 0.29, 1.75, BARDA - 0.29), Vector3(x + 0.29, 1.85, BARDA + 0.29))
	for k in 6:
		o.caja(LOSA, Vector3(BAJADA.x, CIMIENTO, BARDA - 0.12 - 0.3 * (k + 1)), Vector3(BAJADA.y, 0.96 - 0.16 * (k + 1), BARDA + 0.05))
	for x: float in [BAJADA.x - 0.12, BAJADA.y + 0.12]:
		# Alfardas blancas a los lados de los escalones.
		_en(o, x, 0, BARDA, HACIA_ORIENTE)
		o.extruir(CREMA, PackedVector2Array([Vector2(0, -0.3), Vector2(2.0, -0.3), Vector2(2.0, 0.25), Vector2(0.1, 1.3), Vector2(0, 1.3)]), -0.12, 0.12)
	_libre(o)
	# Seto hacia la ladera.
	for k in ANDADOR.size() - 1:
		var a := ANDADOR[k]
		var b := ANDADOR[k + 1]
		o.extruir(PASTO, PackedVector2Array([Vector2(a.x, CIMIENTO), Vector2(b.x, CIMIENTO), Vector2(b.x, b.y + 1.0), Vector2(a.x, a.y + 1.0)]), ORILLA, ORILLA + 0.8)
	if not detalle:
		return
	for x: float in [0.5, 9.0, 19.0]:
		_farol(o, Vector3(x, _nivel(x), ORILLA - 0.5))
	# Cuadros lisos con un glifo de piedra blanca.
	for c: float in [5.0, 17.8]:
		var a := _nivel(c - 2.0)
		var b := _nivel(c + 2.0)
		var giro := atan2(b - a, 4.0)
		o.lugar = Transform3D(Basis(Vector3.BACK, giro) * Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(c, (a + b) / 2.0 + 0.005, 16.4))
		o.extruir(PIEDRA, Obra.rectangulo(-2.2, -1.9, 2.2, 1.9), -0.05, 0.012)
		o.extruir(LOSA, Obra.rectangulo(-1.9, -1.6, 1.9, 1.6), -0.05, 0.02)
		_glifo(o)
	_libre(o)


## Glifo de rueda dentada con una voluta adentro.
static func _glifo(o: Obra) -> void:
	_cinta(o, CREMA, _arco(Vector2.ZERO, 0.62, 0.5, TAU - 0.2, 16), 0.16, 0.0, 0.03)
	for k in 9:
		var r := Vector2.from_angle(0.6 + k * 0.62)
		_cinta(o, CREMA, PackedVector2Array([r * 0.68, r * 0.88]), 0.2, 0.0, 0.03)
	var espiral := PackedVector2Array()
	for k in 11:
		espiral.append(Vector2.from_angle(0.3 + k * 0.62) * lerpf(0.4, 0.06, k / 10.0))
	_cinta(o, CREMA, espiral, 0.09, 0.0, 0.03)


static func _lavaderos(o: Obra, detalle: bool) -> void:
	const ALERO := 2.75
	const LOMO := 4.55
	const VUELO := 0.75
	var pendiente := (LOMO - ALERO) / (FONDO + VUELO)
	# Con este giro, x va hacia el fondo y z hacia el oriente.
	_en(o, 0, 0, 0, HACIA_ORIENTE)
	var techo := func(desde: float, hasta: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(-VUELO, ALERO + desde), Vector2(FONDO, LOMO + desde), Vector2(FONDO, LOMO + hasta), Vector2(-VUELO, ALERO + hasta)])
	o.extruir("madera", techo.call(0.0, 0.05), -0.35, LARGO + 0.35)
	o.extruir("teja", techo.call(0.05, 0.19), -0.4, LARGO + 0.4)
	# Muro del poniente, cerrado y rojo.
	o.extruir(ROJO, PackedVector2Array([Vector2(0, CIMIENTO), Vector2(FONDO, CIMIENTO), Vector2(FONDO, LOMO), Vector2(0, ALERO + VUELO * pendiente)]), 0.0, 0.4)
	# Al oriente, un pretil bajo entre el pilar y el muro del fondo.
	o.caja(ROJO, Vector3(0.7, CIMIENTO, LARGO - 0.35), Vector3(FONDO, 0.9, LARGO))
	if detalle:
		for k in 17:
			var x := 0.6 + k * (LARGO - 1.2) / 16.0
			o.extruir("madera", techo.call(-0.14, 0.02), x - 0.05, x + 0.05)
		_libre(o)
		for k in 70:
			# Bocas de las tejas en el alero.
			o.lugar = Transform3D(Obra.DE_FRENTE, Vector3(-0.3 + k * (LARGO + 0.6) / 69.0, ALERO + 0.13, VUELO - 0.15))
			o.tornear("teja", PackedVector2Array([Vector2(0.085, 0.0), Vector2(0.085, 0.2), Vector2(0.0, 0.2)]), Vector3.ZERO, 6, false)
	_libre(o)
	o.caja("madera", Vector3(0, ALERO - 0.1, -0.5), Vector3(LARGO, ALERO + 0.13, -0.24))
	o.caja(ROJO, Vector3(0, CIMIENTO, -FONDO - 0.1), Vector3(LARGO, LOMO, -FONDO + 0.15))
	o.caja(ROJO, Vector3(LARGO - 0.75, CIMIENTO, -0.75), Vector3(LARGO, ALERO + 0.12, 0.0))
	for x: float in [6.3, 12.4]:
		o.tornear(CREMA, PackedVector2Array([Vector2(0.36, 0.0), Vector2(0.33, 0.12), Vector2(0.28, 0.2), Vector2(0.22, ALERO - 0.12), Vector2(0.0, ALERO - 0.12)]), Vector3(x, 0, -0.37), 16 if detalle else 5)
	# Dos hileras de lavaderos con la pileta en medio.
	const Z0 := -2.0
	for z: float in [Z0, Z0 - 2.6]:
		o.caja(ROJO, Vector3(0.9, -0.1, z - 0.95), Vector3(LARGO - 0.9, 0.62, z))
	o.caja(ROJO, Vector3(0.9, -0.1, Z0 - 2.6), Vector3(LARGO - 0.9, 0.3, Z0 - 0.95))
	o.caja("vidrio", Vector3(1.0, 0.2, Z0 - 1.65), Vector3(LARGO - 1.0, 0.5, Z0 - 0.94))
	if detalle:
		for z: float in [Z0, Z0 - 2.6]:
			var n := 15
			for k in n:
				var x := lerpf(1.0, LARGO - 1.0, (k + 0.5) / n)
				var alto := z == Z0
				# Losa inclinada para tallar, con estrías, y sus separaciones.
				_en(o, x, 0, z, HACIA_ORIENTE)
				var frente := 0.0 if alto else 0.95
				var atras := 0.95 - frente
				o.extruir("cantera", PackedVector2Array([Vector2(minf(frente, atras), 0.6), Vector2(maxf(frente, atras), 0.6), Vector2(maxf(frente, atras), 0.66 if alto else 0.86), Vector2(minf(frente, atras), 0.86 if alto else 0.66)]), -0.42, 0.42)
				for q in 3:
					var f := 0.25 + q * 0.2
					var y := 0.86 - 0.21 * f if alto else 0.66 + 0.21 * f
					o.caja("moldura_gris", Vector3(f - 0.03, y - 0.03, -0.34), Vector3(f + 0.03, y + 0.015, 0.34))
				_libre(o)
			for k in n + 1:
				var x := lerpf(1.0, LARGO - 1.0, float(k) / n)
				o.caja(ROJO, Vector3(x - 0.06, 0.6, z - 0.95), Vector3(x + 0.06, 0.92, z))
	# Casa blanca de atrás, con su remate de tejas.
	const ATRAS := -12.6
	o.caja(CAL, Vector3(0.3, CIMIENTO, ATRAS), Vector3(LARGO - 1.4, 6.0, -FONDO - 0.05))
	o.caja("teja", Vector3(0.2, 6.0, ATRAS - 0.1), Vector3(LARGO - 1.3, 6.08, -FONDO + 0.1))
	for v: Array in [[3.6, 0.62, 0.36], [8.8, 0.34, 0.5], [12.2, 0.4, 0.62], [14.4, 0.52, 0.62]]:
		o.caja("vidrio", Vector3(v[0] - v[1] / 2.0, 5.15 - v[2] / 2.0, -FONDO - 0.1), Vector3(v[0] + v[1] / 2.0, 5.15 + v[2] / 2.0, -FONDO - 0.03))
		if detalle:
			for k in 3:
				var x: float = v[0] + (k - 1) * v[1] / 4.0
				o.caja("herreria", Vector3(x - 0.01, 5.15 - v[2] / 2.0, -FONDO - 0.05), Vector3(x + 0.01, 5.15 + v[2] / 2.0, -FONDO))
	if detalle:
		for k in 58:
			o.lugar = Transform3D(Obra.DE_FRENTE, Vector3(0.35 + k * (LARGO - 2.0) / 57.0, 6.08, -FONDO - 0.45))
			o.tornear("teja", PackedVector2Array([Vector2(0.12, 0.0), Vector2(0.1, 0.62), Vector2(0.0, 0.62)]), Vector3.ZERO, 6, false)
	_libre(o)


## Terraplén con pasto detrás del muro, y la escalera que sube junto a los lavaderos.
static func _jardin(o: Obra, detalle: bool) -> void:
	const PASO := 0.16
	const HUELLA := 0.29
	const ARRIBA := 3.2
	var perfil := PackedVector2Array([Vector2(-9.6, CIMIENTO), Vector2(MURO_X - 0.3, CIMIENTO), Vector2(MURO_X - 0.3, 2.9), Vector2(-9.6, 3.75)])
	for t: Vector2 in [Vector2(2.9, BARDA), Vector2(-12.0, -0.2)]:
		o.extruir(PASTO, perfil, t.x, t.y)
	for z: float in [0.0, 2.8]:
		# Bardas de la escalera, con remate rojo.
		var linea := PackedVector2Array([Vector2(MURO_X + 0.2, CIMIENTO), Vector2(MURO_X + 0.2, 0.9), Vector2(-9.2, 4.1), Vector2(-9.6, 4.1), Vector2(-9.6, CIMIENTO)])
		o.extruir(CREMA, linea, z - 0.14, z + 0.14)
		o.extruir(ROJO, PackedVector2Array([Vector2(MURO_X + 0.25, 0.88), Vector2(MURO_X + 0.25, 1.0), Vector2(-9.2, 4.2), Vector2(-9.65, 4.2), Vector2(-9.65, 4.08), Vector2(-9.2, 4.08)]), z - 0.19, z + 0.19)
		o.caja(ROJO, Vector3(MURO_X + 0.05, CIMIENTO, z - 0.22), Vector3(MURO_X + 0.5, 1.3, z + 0.22))
	var n := 20
	for k in n:
		var x := MURO_X + 0.1 - k * HUELLA
		o.caja(LOSA, Vector3(-9.6, CIMIENTO if k == 0 else PASO * k - 0.05, 0.1), Vector3(x, PASO * (k + 1), 2.7))
	o.caja(LOSA, Vector3(-10.2, CIMIENTO, 0.1), Vector3(-9.4, ARRIBA, 2.7))
	if detalle:
		# Matas junto a la cruz.
		for p: Vector3 in [Vector3(-5.0, 3.3, 4.0), Vector3(-5.4, 3.4, 11.2), Vector3(-7.6, 3.7, 7.0), Vector3(-6.6, 3.5, -3.5)]:
			o.tornear(PASTO, PackedVector2Array([Vector2(0.5, -0.4), Vector2(0.95, 0.1), Vector2(0.85, 0.6), Vector2(0.45, 0.95), Vector2(0.0, 1.05)]), p, 9)


## Muro rojo de perfil ondulado, con la cruz y un nicho.
static func _muro_cruz(o: Obra, detalle: bool) -> void:
	_en(o, MURO_X, 0, MURO_Z, HACIA_ORIENTE)
	var medio: Array[Vector2] = [Vector2(4.35, CIMIENTO), Vector2(4.35, 1.75)]
	if detalle:
		# Curva hacia adentro y luego hacia afuera, hasta la punta.
		for p in _arco(Vector2(4.35, 3.35), 1.6, -PI / 2.0, -PI + 0.1, 8):
			medio.append(p)
		for p in _arco(Vector2(1.25, 3.45), 1.3, 0.1, PI / 2.0 - 0.25, 7):
			medio.append(p)
		medio.append_array([Vector2(1.1, 4.95), Vector2(0.62, 5.0), Vector2(0.0, 5.45)])
	else:
		medio.append_array([Vector2(2.8, 3.2), Vector2(2.2, 4.4), Vector2(0.0, 5.45)])
	var contorno := PackedVector2Array(medio)
	for k in range(medio.size() - 2, -1, -1):
		contorno.append(Vector2(-medio[k].x, medio[k].y))
	o.extruir(ROJO, contorno, -0.35, 0.0)
	o.caja(CREMA, Vector3(-4.35, CIMIENTO, 0.0), Vector3(4.2, 0.42, 1.3))
	o.caja(PASTO, Vector3(-4.2, 0.42, 0.02), Vector3(4.05, 0.5, 1.15))
	const PIEZA := "muro_arena"
	o.caja(PIEZA, Vector3(-0.17, 3.45, -0.05), Vector3(0.17, 4.95, 0.12))
	o.caja(PIEZA, Vector3(-0.55, 4.25, -0.05), Vector3(0.55, 4.6, 0.12))
	if detalle:
		_en(o, MURO_X, 1.5, MURO_Z, HACIA_ORIENTE)
		o.extruir("azulejo_azul", Obra.vano(0.72, 1.35, 0.0, 8), -0.05, 0.02)
		o.marco(PIEZA, 0.72, 1.35, 0.0, 0.18, -0.05, 0.2, 8)
		_cinta(o, PIEZA, _arco(Vector2(0, 0.99), 0.72, 0.15, PI - 0.15, 10), 0.14, -0.05, 0.3)
		for lado: float in [-1.0, 1.0]:
			o.caja(PIEZA, Vector3(lado * 0.72 - 0.16, 0.95, -0.05), Vector3(lado * 0.72 + 0.16, 1.1, 0.3))
			o.caja(PIEZA, Vector3(lado * 0.62 - 0.1, -0.05, -0.05), Vector3(lado * 0.62 + 0.1, 0.95, 0.2))
		o.caja(PIEZA, Vector3(-0.78, -0.2, -0.05), Vector3(0.78, -0.05, 0.42))
		# Virgen con manto azul.
		o.tornear("azulejo_azul", PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.15, 0.3), Vector2(0.17, 0.55), Vector2(0.08, 0.74), Vector2(0.0, 0.8)]), Vector3(0, -0.05, 0.16), 10)
		o.tornear("moldura_blanca", PackedVector2Array([Vector2(0.09, 0.0), Vector2(0.07, 0.5), Vector2(0.05, 0.6), Vector2(0.055, 0.68), Vector2(0.0, 0.73)]), Vector3(0, -0.03, 0.27), 8)
		# Repisa curva de abajo.
		o.tornear(ROJO, PackedVector2Array([Vector2(0.55, -1.3), Vector2(0.5, -0.75), Vector2(0.78, -0.6), Vector2(0.78, -0.45), Vector2(0.0, -0.45)]), Vector3(0, 0, 0.1), 14)
		o.tornear(PASTO, PackedVector2Array([Vector2(0.6, -0.45), Vector2(0.5, -0.3), Vector2(0.0, -0.25)]), Vector3(0, 0, 0.1), 9)
	_libre(o)


## Arcos y muros blancos por fuera del tablero que ya dibuja el pipeline.
static func _puente(o: Obra, detalle: bool) -> void:
	const RADIO := 4.65
	const CENTROS: Array[float] = [29.15, 41.15]      # el andador pasa por el primero
	const LARGO_P := 69.8
	const MITAD := 3.06                                # medio ancho del tablero, con pretiles
	const BAJO := 1.0
	# Bajo el tablero, del extremo sur al norte: sube 97 cm.
	var abajo := func(x: float) -> float: return 8.8 + 0.0139 * x
	# De la esquina sur del puente hacia el norte; la cara de enfrente ve al oriente.
	_en(o, -2.52, 0.0, 36.49, PI / 2.0 + 0.0129 - ROTACION_Y)
	var pasos := 20 if detalle else 7
	var perfil := PackedVector2Array([Vector2(0, abajo.call(0.0)), Vector2(0, BAJO)])
	for c in CENTROS:
		var y: float = abajo.call(c) - 0.55 - RADIO
		perfil.append(Vector2(c - RADIO, BAJO))
		var arco := _arco(Vector2(c, y), RADIO, PI, 0.0, pasos)
		perfil.append_array(arco)
		perfil.append(Vector2(c + RADIO, BAJO))
	perfil.append_array(PackedVector2Array([Vector2(LARGO_P, BAJO), Vector2(LARGO_P, abajo.call(LARGO_P))]))
	o.extruir(CAL, perfil, -MITAD, MITAD)
	for lado: float in [-1.0, 1.0]:
		var z0 := minf(lado * (MITAD - 0.04), lado * (MITAD + 0.06))
		var z1 := maxf(lado * (MITAD - 0.04), lado * (MITAD + 0.06))
		for f: Array in [[-0.05, 1.8, 0.0], [0.62, 0.78, 0.07], [0.78, 0.9, 0.12], [1.76, 1.86, 0.08]]:
			# Cara del pretil, moldura a la altura de la calle y remate.
			var s: float = f[2]
			o.extruir(CAL, PackedVector2Array([Vector2(0, abajo.call(0.0) + f[0]), Vector2(LARGO_P, abajo.call(LARGO_P) + f[0]), Vector2(LARGO_P, abajo.call(LARGO_P) + f[1]), Vector2(0, abajo.call(0.0) + f[1])]),
				z0 - (s if lado < 0.0 else (0.3 if f[0] > 1.5 else 0.0)), z1 + (s if lado > 0.0 else (0.3 if f[0] > 1.5 else 0.0)))
		if detalle:
			for c in CENTROS:
				# Boquilla del arco, apenas realzada.
				_cinta(o, CAL, _arco(Vector2(c, abajo.call(c) - 0.55 - RADIO), RADIO + 0.2, PI, 0.0, pasos), 0.4, z0 - (0.03 if lado < 0.0 else 0.0), z1 + (0.03 if lado > 0.0 else 0.0))
	_libre(o)
