extends RefCounted
## Escuela Primaria Enrique C. Rébsamen, en Xalapa: pórtico de columnas con
## frontón, alas de teja a la calle y patio. Se entra a pie hasta el patio.
##
## Las alas vienen de las huellas de Overture y del LiDAR de INEGI, que también
## da suelo y techos. El pórtico se modeló viendo fotografías de Wikimedia
## Commons, con medidas estimadas. Son supuestos: la galería que da al patio, las
## puertas del patio, su techo curvo de lámina y el muro del fondo.

const Obra := preload("res://landmarks/comun.gd")

# Punto de la fachada al poniente del eje, al nivel del pórtico.
const ESTE := 718383.5
const NORTE := 2160555.4
const ALTURA := 1379.3
const ROTACION_Y := 0.1152
const REEMPLAZA: Array[String] = ["5f8a0826-ea38-4fb9-a9d2-f2e8c2e433b1", "be0e966f-9939-4b4e-9268-d3efb1efcf36", "1674db1b-7d34-4ce0-a3aa-8f600754753e"]
## Pórtico, ala oriente y patio no vienen en los mapas: ahí no va nada más.
const DESPEJA: Array[Array] = [
	[Vector2(-9.8, 0.0), Vector2(27.2, 0.0), Vector2(27.2, 55.4), Vector2(-9.8, 55.4)],
	[Vector2(27.2, 0.0), Vector2(33.5, 0.0), Vector2(33.5, 12.0), Vector2(27.2, 12.0)],
	[Vector2(-2.5, -2.2), Vector2(8.5, -2.2), Vector2(8.5, 0.0), Vector2(-2.5, 0.0)],
]
## Las escalinatas entran en el terreno, y el patio es plano.
const REBAJA: Array[Array] = [
	[Vector3(-9.8, -0.4, -12.0), Vector3(15.2, -0.4, -12.0), Vector3(15.2, -0.4, -55.0), Vector3(-9.8, -0.4, -55.0)],
	[Vector3(-2.4, -1.6, 0.0), Vector3(8.4, -1.6, 0.0), Vector3(8.4, -1.6, -2.6), Vector3(-2.4, -1.6, -2.6)],
]

const BLANCO := "moldura_blanca"
const ROJO := "muro_carmin"
const GUINDA := "cupula_roja"
const LOSA := "cantera"
const REJA := "herreria"

const CIMIENTO := -4.0
const EJE := 3.0
const MEDIO := 7.5          # medio ancho del pórtico, con sus dos machones
const CLARO := 5.5          # medio ancho entre machones
const HONDO := 12.0         # fondo del pórtico y de las alas de la calle
const MURO_F := 6.5         # muro de las estatuas
const COLUMNAS: Array[float] = [-5.1, -2.39, -1.35, 1.35, 2.39, 5.1]
const DINTEL := 6.0
const CORNISA := 7.6
const CUMBRE := 9.4
const ALERO := 5.2
const PATIO_O := -9.8
const PATIO_E := 15.2
const PATIO_N := 55.0
const HACIA_FONDO := PI / 2.0
## Suelo al pie de la fachada, cada 3 m desde x = -29, según el LiDAR.
const BAJADA: Array[float] = [-0.2, -0.3, -0.4, -0.4, -0.5, -0.5, -0.6, -0.6, -0.7, -0.8, -1.0, -1.2, -1.5, -1.8, -1.9, -2.0, -2.1, -2.3, -2.4, -2.5, -2.6, -2.8]


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "EscuelaRebsamen"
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
	_alas(o, detalle)
	_portico(o, detalle)
	_fronton(o, detalle)
	_escalinatas(o, detalle)
	_muro_estatuas(o, detalle)
	_patio(o, detalle)
	_banqueta(o)
	return o


static func _en(o: Obra, x: float, y: float, z: float, giro := 0.0) -> void:
	o.lugar = Transform3D(Basis(Vector3.UP, giro), Vector3(x, y, z))


static func _libre(o: Obra) -> void:
	o.lugar = Transform3D.IDENTITY


static func _disco(o: Obra, material: String, p: Vector3, radio: float, grueso: float, lados: int) -> void:
	var antes := o.lugar
	o.lugar = antes * Transform3D(Obra.DE_FRENTE, p)
	o.tornear(material, PackedVector2Array([Vector2(0, 0), Vector2(radio, 0.0), Vector2(radio, grueso), Vector2(0, grueso)]), Vector3.ZERO, lados, false)
	o.lugar = antes


## Muros con rodapié de losa y guardapolvo rojo; fondos de `f0` a `f1`.
static func _muros(o: Obra, x0: float, x1: float, f0: float, f1: float, alto: float) -> void:
	o.caja(BLANCO, Vector3(x0, 1.25, -f1), Vector3(x1, alto, -f0))
	o.caja(ROJO, Vector3(x0 - 0.02, 0.25, -f1 - 0.02), Vector3(x1 + 0.02, 1.25, -f0 + 0.02))
	o.caja(LOSA, Vector3(x0 - 0.06, CIMIENTO, -f1 - 0.06), Vector3(x1 + 0.06, 0.25, -f0 + 0.06))


## Techo de teja de dos aguas a lo largo de z, con el ancho de `x0` a `x1`.
static func _tejado(o: Obra, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, vuelo: float) -> void:
	var c := (x0 + x1) / 2.0
	var m := (x1 - x0) / 2.0
	var baja := (y1 - y0) / m * vuelo
	for capa: Array in [[BLANCO, 0.0, 0.1], ["teja", 0.1, 0.24]]:
		for lado: float in [-1.0, 1.0]:
			var p := Vector2(c + lado * (m + vuelo), y0 - baja)
			o.extruir(capa[0], PackedVector2Array([p + Vector2(0, capa[1]), p + Vector2(0, capa[2]), Vector2(c, y1 + capa[2]), Vector2(c, y1 + capa[1])]), z0, z1)
	o.caja("teja", Vector3(c - 0.14, y1 + 0.16, z0), Vector3(c + 0.14, y1 + 0.34, z1))
	# Hastiales, metidos un poco para que el techo vuele.
	o.extruir(BLANCO, PackedVector2Array([Vector2(x0, y0 - 0.02), Vector2(x1, y0 - 0.02), Vector2(c, y1 + 0.02)]), z0 + 0.3, z1 - 0.3)


static func _ventana(o: Obra, detalle: bool, alto := 2.35) -> void:
	o.caja("vidrio", Vector3(-0.48, 1.27, -0.1), Vector3(0.48, 1.25 + alto, 0.02))
	if not detalle:
		return
	for m: Array in [[-0.55, 1.25, -0.47, 1.25 + alto], [0.47, 1.25, 0.55, 1.25 + alto], [-0.55, 1.2 + alto, 0.55, 1.3 + alto]]:
		o.caja(GUINDA, Vector3(m[0], m[1], -0.05), Vector3(m[2], m[3], 0.07))
	for x: float in [-0.44, -0.05, 0.36]:
		o.caja("madera", Vector3(x, 1.27, 0.0), Vector3(x + 0.08, 1.2 + alto, 0.035))
	for y: float in [1.95, 2.7]:
		o.caja("madera", Vector3(-0.44, y, 0.0), Vector3(0.44, y + 0.07, 0.035))
	for k in 8:
		var x := -0.42 + k * 0.12
		o.caja(REJA, Vector3(x - 0.01, 1.25, 0.05), Vector3(x + 0.01, 1.2 + alto, 0.07))
	for y: float in [1.45, 2.4, 3.35]:
		o.caja(REJA, Vector3(-0.47, y, 0.045), Vector3(0.47, y + 0.03, 0.075))


static func _puerta(o: Obra, detalle: bool) -> void:
	o.caja("madera", Vector3(-0.6, 0.0, -0.1), Vector3(0.6, 2.6, 0.08))
	o.caja("vidrio", Vector3(-0.6, 2.7, -0.1), Vector3(0.6, 3.5, 0.08))
	if not detalle:
		return
	for m: Array in [[-0.72, 0.0, -0.6, 3.6], [0.6, 0.0, 0.72, 3.6], [-0.72, 3.5, 0.72, 3.62], [-0.6, 2.6, 0.6, 2.7]]:
		o.caja(GUINDA, Vector3(m[0], m[1], -0.05), Vector3(m[2], m[3], 0.12))
	o.caja("madera", Vector3(-0.03, 0.0, 0.05), Vector3(0.03, 2.6, 0.12))


## Vigas bajo el alero y puntas de teja, sobre el muro que mira a z.
static func _alero(o: Obra, x0: float, x1: float, baja: float, teja: bool) -> void:
	var n := maxi(1, roundi((x1 - x0) / 2.4))
	for k in n:
		var x := lerpf(x0, x1, (k + 0.5) / n)
		o.caja(GUINDA, Vector3(x - 0.1, ALERO - 0.48, -0.05), Vector3(x + 0.1, ALERO - 0.24, 0.8))
	o.caja(GUINDA, Vector3(x0, ALERO - baja, 0.88), Vector3(x1, ALERO - baja + 0.14, 0.94))
	if teja:
		n = roundi((x1 - x0) / 0.26)
		for k in n:
			_disco(o, "teja", Vector3(lerpf(x0, x1, (k + 0.5) / n), ALERO - baja + 0.24, 0.6), 0.085, 0.4, 6)


static func _alas(o: Obra, detalle: bool) -> void:
	const VUELO := 0.9
	const LOMO := 6.7
	var baja := (LOMO - ALERO) / (HONDO / 2.0) * VUELO
	for a: Array in [[-28.8, EJE - MEDIO], [EJE + MEDIO, 33.5]]:
		_muros(o, a[0], a[1], 0.0, HONDO, ALERO)
		# Con este giro, x va hacia el fondo y z hacia el oriente.
		_en(o, 0, 0, 0, HACIA_FONDO)
		_tejado(o, 0.0, HONDO, a[0], a[1], ALERO, LOMO, VUELO)
		_libre(o)
		var n := 7
		for k in n:
			_en(o, lerpf(a[0], a[1], (k + 0.5) / n), 0, 0)
			_ventana(o, detalle)
		_libre(o)
		if detalle:
			_alero(o, a[0], a[1], baja, true)
	# Alas del patio.
	for a: Array in [[-22.4, PATIO_O, 59.8], [PATIO_E, 27.2, PATIO_N]]:
		_muros(o, a[0], a[1], HONDO - 0.5, a[2], ALERO)
		_tejado(o, a[0], a[1], -a[2], -HONDO / 2.0, ALERO, 7.2, VUELO)
	baja = 2.0 / 6.15 * VUELO
	for lado: float in [-1.0, 1.0]:
		var x := PATIO_O if lado < 0.0 else PATIO_E
		for k in 12:
			var f := 14.6 + k * 3.35
			_en(o, x, 0, -f, -lado * HACIA_FONDO)
			if k % 2 == 0:
				_puerta(o, detalle)
			else:
				_ventana(o, detalle, 2.1)
		if detalle:
			_en(o, x, 0, 0, -lado * HACIA_FONDO)
			if lado < 0.0:
				_alero(o, HONDO + 0.9, PATIO_N, baja, false)
			else:
				_alero(o, -PATIO_N, -HONDO - 0.9, baja, false)
	# Las caras de las alas de la calle que dan al patio.
	for x: float in [-7.4, 12.7]:
		_en(o, x, 0, -HONDO, PI)
		_ventana(o, detalle)
	_libre(o)


static func _columna(o: Obra, x: float, z: float, detalle: bool) -> void:
	var c := Vector3(EJE + x, 0, z)
	if not detalle:
		o.tornear(BLANCO, PackedVector2Array([Vector2(0.34, 0.0), Vector2(0.28, DINTEL)]), c, 6)
		return
	for k in 3:
		var m := 0.5 - k * 0.04
		o.caja(ROJO, c + Vector3(-m, k * 0.1, -m), c + Vector3(m, (k + 1) * 0.1, m))
	o.tornear(ROJO, PackedVector2Array([Vector2(0.36, 0.3), Vector2(0.43, 0.35), Vector2(0.44, 0.43), Vector2(0.4, 0.5), Vector2(0.34, 0.53)]), c, 18)
	o.tornear(BLANCO, PackedVector2Array([Vector2(0.345, 0.5), Vector2(0.34, 2.2), Vector2(0.285, 5.42), Vector2(0.285, 5.46), Vector2(0.34, 5.49), Vector2(0.34, 5.58), Vector2(0.28, 5.6)]), c, 18)
	o.tornear(GUINDA, PackedVector2Array([Vector2(0.28, 5.58), Vector2(0.3, 5.7), Vector2(0.42, 5.84), Vector2(0.0, 5.84)]), c, 18)
	o.caja(GUINDA, c + Vector3(-0.46, 5.82, -0.46), c + Vector3(0.46, DINTEL, 0.46))


static func _portico(o: Obra, detalle: bool) -> void:
	const FRENTE := 0.1
	# Machones de los lados.
	for lado: float in [-1.0, 1.0]:
		var a := EJE + lado * CLARO
		var b := EJE + lado * MEDIO
		_muros(o, minf(a, b), maxf(a, b), -FRENTE, HONDO, CORNISA - 0.1)
		_en(o, (a + b) / 2.0, 0, FRENTE)
		if detalle:
			# Tablero con la flor de cuatro lóbulos, y el farol.
			for m: Array in [[-0.62, 1.4, -0.56, 4.0], [0.56, 1.4, 0.62, 4.0], [-0.56, 3.94, 0.56, 4.0]]:
				o.caja(BLANCO, Vector3(m[0], m[1], -0.02), Vector3(m[2], m[3], 0.05))
			for r: Vector2 in [Vector2(0, 0.17), Vector2(0, -0.17), Vector2(0.13, 0), Vector2(-0.13, 0), Vector2.ZERO]:
				_disco(o, GUINDA, Vector3(r.x, 2.45 + r.y, 0.0), 0.14, 0.03, 10)
			o.caja(REJA, Vector3(-0.03, 3.95, 0.0), Vector3(0.03, 4.75, 0.05))
			o.barra(REJA, Vector3(0, 4.45, 0.03), Vector3(0, 4.45, 1.0), 0.04, 0.04)
			o.barra(REJA, Vector3(0, 4.05, 0.03), Vector3(0, 4.42, 0.55), 0.03, 0.03)
			var p := Vector3(0, 4.5, 0.95)
			o.tornear("farol", PackedVector2Array([Vector2(0.09, 0.05), Vector2(0.17, 0.4)]), p, 6, false)
			o.tornear(REJA, PackedVector2Array([Vector2(0.22, 0.4), Vector2(0.12, 0.52), Vector2(0.1, 0.6), Vector2(0.0, 0.68)]), p, 6, false)
			o.tornear(REJA, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.05)]), p, 6, false)
		_libre(o)
	# Trabes de la calle y del patio, sobre las columnas.
	for f: Array in [[-0.05, 1.05], [HONDO - 0.9, HONDO]]:
		o.caja(GUINDA, Vector3(EJE - CLARO, DINTEL, -f[1]), Vector3(EJE + CLARO, CORNISA - 0.1, -f[0]))
	# Cornisas que dan la vuelta al cuerpo.
	var planta := Rect2(EJE - MEDIO, -HONDO, MEDIO * 2.0, HONDO + FRENTE)
	for c: Array in [[6.1, 6.22, 0.08], [6.22, 6.45, 0.16], [7.05, 7.2, 0.12], [7.2, 7.4, 0.26], [7.4, CORNISA, 0.38]]:
		var r := planta.grow(c[2])
		if c[0] < 7.0:
			# La de abajo no cruza el pórtico por dentro.
			for lado: float in [-1.0, 1.0]:
				var x0 := EJE + lado * (CLARO - 0.02)
				var x1: float = EJE + lado * (MEDIO + c[2])
				o.caja(GUINDA, Vector3(minf(x0, x1), c[0], r.position.y), Vector3(maxf(x0, x1), c[1], r.end.y))
			o.caja(GUINDA, Vector3(EJE - CLARO, c[0], 0.0), Vector3(EJE + CLARO, c[1], r.end.y))
		else:
			o.caja(GUINDA, Vector3(r.position.x, c[0], r.position.y), Vector3(r.end.x, c[1], r.end.y))
	# Cielo en bóveda rebajada.
	var arco := PackedVector2Array([Vector2(EJE + CLARO, 7.06), Vector2(EJE - CLARO, 7.06)])
	var pasos := 14 if detalle else 2
	for k in pasos + 1:
		var u := float(k) / pasos * 2.0 - 1.0
		arco.append(Vector2(EJE + u * CLARO, DINTEL + 0.12 + 0.82 * (1.0 - u * u)))
	o.extruir(BLANCO, arco, -HONDO + 0.85, -1.0)
	for x in COLUMNAS:
		_columna(o, x, -0.55, detalle)
	# Galería que da al patio.
	for x: float in [-1.85, 1.85]:
		o.caja(BLANCO, Vector3(EJE + x - 0.28, 0, -HONDO + 0.15), Vector3(EJE + x + 0.28, DINTEL, -HONDO + 0.71))
		o.caja(ROJO, Vector3(EJE + x - 0.32, 0, -HONDO + 0.11), Vector3(EJE + x + 0.32, 0.6, -HONDO + 0.75))


static func _fronton(o: Obra, detalle: bool) -> void:
	const M := 6.1
	_en(o, EJE, 0, 0)
	o.extruir(BLANCO, PackedVector2Array([Vector2(-M, CORNISA - 0.05), Vector2(M, CORNISA - 0.05), Vector2(0, CUMBRE - 0.1)]), -HONDO + 0.2, 0.0)
	var pendiente := (CUMBRE - CORNISA) / M
	for z: Array in [[-0.6, 0.45], [-HONDO - 0.3, -HONDO + 0.5]]:
		for lado: float in [-1.0, 1.0]:
			# Cornisa inclinada, en dos gruesos.
			o.extruir(GUINDA, PackedVector2Array([Vector2(lado * (M + 0.3), CORNISA), Vector2(lado * (M + 0.3), CORNISA + 0.2), Vector2(0, CUMBRE + 0.3), Vector2(0, CUMBRE + 0.08)]), z[0], z[1])
			if detalle:
				o.extruir(GUINDA, PackedVector2Array([Vector2(lado * (M - 0.1), CORNISA), Vector2(lado * (M - 0.5), CORNISA), Vector2(0, CUMBRE - 0.12), Vector2(0, CUMBRE + 0.1)]), z[0], z[1] - 0.2 if z[1] > 0.0 else z[1])
	if detalle:
		# Triángulo realzado del tímpano.
		var a := PackedVector2Array([Vector2(-M + 1.6, CORNISA + 0.12), Vector2(M - 1.6, CORNISA + 0.12), Vector2(0, CORNISA + 0.12 + (M - 1.6) * pendiente)])
		var centro := (a[0] + a[1] + a[2]) / 3.0
		for k in 3:
			var p := a[k]
			var q := a[(k + 1) % 3]
			o.extruir(GUINDA, PackedVector2Array([p, q, q.lerp(centro, 0.16), p.lerp(centro, 0.16)]), -0.05, 0.08)
	for lado: float in [-1.0, 1.0]:
		o.extruir("teja", PackedVector2Array([Vector2(lado * M, CORNISA), Vector2(lado * M, CORNISA + 0.14), Vector2(0, CUMBRE + 0.16), Vector2(0, CUMBRE)]), -HONDO + 0.5, -0.6)
	o.tornear(REJA, PackedVector2Array([Vector2(0.05, CUMBRE), Vector2(0.03, CUMBRE + 4.2), Vector2(0.0, CUMBRE + 4.25)]), Vector3(0, 0, -2.4), 6 if detalle else 3)
	# Balaustradas de las esquinas.
	for lado: float in [-1.0, 1.0]:
		var x := lado * (MEDIO - 0.05)
		for z: float in [-0.1, -2.6]:
			o.caja(BLANCO, Vector3(x - 0.2, CORNISA, z - 0.2), Vector3(x + 0.2, CORNISA + 0.95, z + 0.2))
			o.caja(GUINDA, Vector3(x - 0.24, CORNISA + 0.85, z - 0.24), Vector3(x + 0.24, CORNISA + 0.97, z + 0.24))
			o.tornear(ROJO, PackedVector2Array([Vector2(0.06, 0.95), Vector2(0.17, 1.08), Vector2(0.17, 1.2), Vector2(0.0, 1.32)]), Vector3(x, CORNISA, z), 10 if detalle else 4)
		if detalle:
			o.lugar = Transform3D(Basis(Vector3.UP, HACIA_FONDO), Vector3(EJE + x, CORNISA, 0))
			_pretil(o, 0.3, 2.4)
			_en(o, EJE, CORNISA, -0.1)
			_pretil(o, minf(x - lado * 0.2, lado * 6.35), maxf(x - lado * 0.2, lado * 6.35))
		_en(o, EJE, 0, 0)
	_libre(o)


static func _pretil(o: Obra, x0: float, x1: float) -> void:
	o.caja(GUINDA, Vector3(x0, 0.0, -0.12), Vector3(x1, 0.12, 0.12))
	o.caja(GUINDA, Vector3(x0, 0.74, -0.14), Vector3(x1, 0.86, 0.14))
	var n := maxi(1, roundi((x1 - x0) / 0.36))
	for k in n:
		o.tornear(BLANCO, PackedVector2Array([Vector2(0.06, 0.12), Vector2(0.12, 0.3), Vector2(0.05, 0.56), Vector2(0.09, 0.74)]), Vector3(lerpf(x0, x1, (k + 0.5) / n), 0, 0), 7)


static func _escalinatas(o: Obra, detalle: bool) -> void:
	const PASO := 0.165
	const HUELLA := 0.3
	const FONDO := 2.4
	# Dados de losa bajo las columnas.
	for d: Array in [[-CLARO, -4.62], [-2.87, -0.87], [0.87, 2.87], [4.62, CLARO]]:
		o.caja(LOSA, Vector3(EJE + d[0], CIMIENTO, -FONDO), Vector3(EJE + d[1], 0.0, 0.0))
	o.caja("piedra", Vector3(EJE - CLARO, CIMIENTO, -HONDO), Vector3(EJE + CLARO, 0.0, -FONDO))
	for c: float in [-3.745, 0.0, 3.745]:
		for k in 8:
			o.caja("piedra", Vector3(EJE + c - 0.9, CIMIENTO, -FONDO), Vector3(EJE + c + 0.9, -PASO * (k + 1), -FONDO + HUELLA * (k + 1)))
		if detalle:
			# Barandal de la banqueta, que sigue la bajada de la calle.
			_en(o, EJE + c, -1.17 - c * 0.055, 1.35)
			o.barandal(-1.1, 1.1, 0.0, 0.0, 0.95, 0.16)
			for x: float in [-1.1, 1.1]:
				o.caja(REJA, Vector3(x - 0.03, -0.4, -0.03), Vector3(x + 0.03, 0.95, 0.03))
			_libre(o)


## Prócer de bronce con toga, sobre su dado.
static func _estatua(o: Obra, p: Vector3, lado: float) -> void:
	o.caja(ROJO, p + Vector3(-0.32, 0.0, -0.2), p + Vector3(0.32, 0.22, 0.2))
	o.caja(ROJO, p + Vector3(-0.24, 0.22, -0.18), p + Vector3(0.24, 0.36, 0.18))
	var c := p + Vector3(0, 0.36, 0)
	o.tornear("bronce", PackedVector2Array([Vector2(0.21, 0.0), Vector2(0.17, 0.35), Vector2(0.18, 0.7), Vector2(0.2, 1.0), Vector2(0.19, 1.15), Vector2(0.07, 1.25), Vector2(0.06, 1.3)]), c, 10)
	o.tornear("bronce", PackedVector2Array([Vector2(0.0, 1.27), Vector2(0.075, 1.32), Vector2(0.09, 1.42), Vector2(0.06, 1.52), Vector2(0.0, 1.55)]), c, 9)
	# Brazos y paños cruzados.
	o.barra("bronce", c + Vector3(lado * 0.2, 1.08, 0.0), c + Vector3(lado * 0.23, 0.78, 0.05), 0.1, 0.09)
	o.barra("bronce", c + Vector3(lado * 0.23, 0.78, 0.05), c + Vector3(0.0, 0.88, 0.2), 0.09, 0.08)
	o.barra("bronce", c + Vector3(-lado * 0.2, 1.08, 0.0), c + Vector3(-lado * 0.22, 0.75, 0.08), 0.1, 0.09)
	o.barra("bronce", c + Vector3(-lado * 0.18, 1.1, 0.1), c + Vector3(lado * 0.14, 0.5, 0.17), 0.12, 0.05)
	for x: float in [-0.12, -0.02, 0.09]:
		o.barra("bronce", c + Vector3(x, 0.03, 0.17), c + Vector3(x * 0.8, 0.6, 0.15), 0.035, 0.05)
	o.caja("bronce", c + Vector3(-lado * 0.22 - 0.08, 0.72, 0.06), c + Vector3(-lado * 0.22 + 0.08, 0.8, 0.24))


## Muro del fondo del pórtico: puerta con abanico entre dos nichos.
static func _muro_estatuas(o: Obra, detalle: bool) -> void:
	_en(o, EJE, 0, -MURO_F)
	o.muro_con_vano(BLANCO, CLARO * 2.0, 6.9, 1.9, 3.5, 0.0, -0.6, 0.0)
	if not detalle:
		_libre(o)
		return
	for x: float in [-5.25, -2.72, -1.6, 1.6, 2.72, 5.25]:
		o.caja(GUINDA, Vector3(x - 0.25, 0.0, -0.02), Vector3(x + 0.25, 5.6, 0.1))
	o.caja(GUINDA, Vector3(-CLARO, 5.55, -0.02), Vector3(CLARO, 5.75, 0.12))
	o.caja(GUINDA, Vector3(-CLARO, 5.75, -0.02), Vector3(CLARO, 6.05, 0.2))
	for t: Array in [[-5.0, -2.97], [-2.47, -1.85], [-1.35, 1.35], [1.85, 2.47], [2.97, 5.0]]:
		o.caja(GUINDA, Vector3(t[0], 3.78, -0.02), Vector3(t[1], 3.95, 0.09))
		if t[0] != -1.35:
			o.caja(GUINDA, Vector3(t[0], 0.0, -0.02), Vector3(t[1], 0.3, 0.07))
	# Tableros altos, con las esquinas de abajo colgadas.
	for x: float in [-3.985, 0.0, 3.985]:
		o.caja(GUINDA, Vector3(x - 0.68, 4.5, -0.02), Vector3(x + 0.68, 5.3, 0.05))
		for lado: float in [-1.0, 1.0]:
			o.caja(GUINDA, Vector3(x + lado * 0.59 - 0.09, 4.3, -0.02), Vector3(x + lado * 0.59 + 0.09, 4.5, 0.05))
	for lado: float in [-1.0, 1.0]:
		var x := lado * 3.985
		_en(o, EJE + x, 0.95, -MURO_F)
		o.extruir("moldura_gris", Obra.vano(1.24, 2.5, 0.0, 8), -0.05, 0.02)
		o.marco(ROJO, 1.24, 2.5, 0.0, 0.2, -0.05, 0.42, 8)
		o.caja(ROJO, Vector3(-0.82, -0.45, -0.05), Vector3(0.82, 0.0, 0.42))
		_estatua(o, Vector3(0, 0, 0.21), lado)
		o.barandal(-0.62, 0.62, 0.0, 0.4, 0.95, 0.15)
	# Reja: abanico fijo y dos hojas abiertas hacia el patio.
	_en(o, EJE, 0, -MURO_F)
	o.caja(REJA, Vector3(-0.95, 2.5, -0.35), Vector3(0.95, 2.58, -0.28))
	for k in 13:
		var r := Vector2.from_angle(PI * k / 12.0)
		o.barra(REJA, Vector3(r.x * 0.2, 2.56 + r.y * 0.2, -0.32), Vector3(r.x * 0.94, 2.56 + r.y * 0.92, -0.32), 0.025, 0.025)
	for lado: float in [-1.0, 1.0]:
		_en(o, EJE + lado * 0.92, 0, -MURO_F - 0.6, HACIA_FONDO)
		o.barandal(0.0, 0.92, 0.05, 0.0, 2.4, 0.13)
		o.caja(REJA, Vector3(0.0, 1.15, -0.02), Vector3(0.92, 1.2, 0.02))
	# Avisos de la escuela junto a la puerta.
	_en(o, EJE, 0, -MURO_F)
	for x: float in [-1.6, 1.6]:
		o.caja("moldura_gris", Vector3(x - 0.2, 1.1, 0.08), Vector3(x + 0.2, 1.85, 0.12))
	_libre(o)


static func _patio(o: Obra, detalle: bool) -> void:
	o.caja("placa_concreto", Vector3(PATIO_O - 0.1, CIMIENTO, -PATIO_N), Vector3(PATIO_E + 0.1, -0.03, -HONDO + 0.1))
	_muros(o, PATIO_O - 0.1, PATIO_E + 0.1, PATIO_N, PATIO_N + 0.3, 2.8)
	# Techo curvo de lámina sobre postes.
	const F0 := 26.5
	const F1 := 47.7
	const X0 := -7.9
	const X1 := 12.5
	var pasos := 12 if detalle else 6
	var c := (X0 + X1) / 2.0
	var m := (X1 - X0) / 2.0
	var arriba := PackedVector2Array()
	for k in pasos + 1:
		var u := float(k) / pasos * 2.0 - 1.0
		arriba.append(Vector2(c + u * m, 6.0 + 1.9 * (1.0 - u * u)))
	for k in pasos:
		o.extruir("cortina", PackedVector2Array([arriba[k], arriba[k + 1], arriba[k + 1] + Vector2(0, 0.07), arriba[k] + Vector2(0, 0.07)]), -F1, -F0)
	for q in 5:
		var f := lerpf(F0 + 0.4, F1 - 0.4, q / 4.0)
		for x: float in [X0 + 0.25, X1 - 0.25]:
			o.caja("poste", Vector3(x - 0.1, -0.1, -f - 0.1), Vector3(x + 0.1, 6.1, -f + 0.1))
		if detalle:
			for k in pasos:
				o.barra("poste", Vector3(arriba[k].x, arriba[k].y - 0.14, -f), Vector3(arriba[k + 1].x, arriba[k + 1].y - 0.14, -f), 0.1, 0.13)
			o.barra("poste", Vector3(X0 + 0.25, 6.0, -f), Vector3(X1 - 0.25, 6.0, -f), 0.07, 0.07)


## Franja que une el muro con la banqueta de la calle y baja con ella.
static func _banqueta(o: Obra) -> void:
	for k in BAJADA.size() - 1:
		var x := -29.0 + k * 3.0
		o.extruir("placa_concreto", PackedVector2Array([Vector2(x, CIMIENTO), Vector2(x + 3.0, CIMIENTO), Vector2(x + 3.0, BAJADA[k + 1] + 0.1), Vector2(x, BAJADA[k] + 0.1)]), 0.0, 1.5)
