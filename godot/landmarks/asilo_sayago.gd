extends RefCounted
## Asilo de Ancianos Sayago, en Xalapa: fachada blanca con portada de pilastras
## jónicas, ventanas enrejadas de marco naranja y balcón corrido, más las casas de
## su manzana.
##
## El contorno viene de Overture; suelo y alturas, del LiDAR de INEGI. La fachada se
## modeló viendo tres fotografías de Wikimedia Commons, con medidas estimadas. El
## mapa trae toda la manzana en un solo contorno: aquí se parte con las alturas del
## LiDAR. Son supuestos esos cortes, el lugar exacto de la fachada (con un error de
## unos 3 m a lo largo de la calle), los colores de las casas y todo lo que no da a
## la calle.

const Obra := preload("res://landmarks/comun.gd")

# Centro de la puerta, a nivel de banqueta. La fachada mira al norte.
const ESTE := 718480.77
const NORTE := 2160707.446
const ALTURA := 1379.75
const ROTACION_Y := 3.18802
const REEMPLAZA: Array[String] = ["883d5ea7-bc30-4afa-8eef-97bd9c90c790"]

const BLANCO := "muro_cal"
const NARANJA := "muro_naranja"
const MEDIO := 8.3
const FONDO := 14.0
const BALCON := 4.78
const ALTO := 8.9
const PISO := -2.5
## Centros de los cinco ejes; el de en medio es la puerta.
const EJES: Array[float] = [-6.62, -3.32, 0.0, 3.32, 6.62]
const CORTES: Array[float] = [-8.3, -4.94, -1.7, 1.7, 4.94, 8.3]
## Suelo del LiDAR a lo largo de la calle, cada 4 m desde x = -46.
const SUELO: Array[float] = [1.31, 1.25, 1.19, 1.09, 1.02, 1.05, 1.14, 1.07, 0.99, 0.82, 0.54, 0.13, -0.16, -0.44, -0.7, -0.99]
## Casas de la manzana: material, base, altura y planta (x, fondo, x, fondo…).
const CASAS: Array[Array] = [
	["muro_perla", 0.7, 6.3, [-15.5, 0.0, -8.3, 0.0, -8.3, 9.0, -15.5, 9.0]],
	["muro_crema", 0.8, 7.1, [-23.4, 0.0, -15.5, 0.0, -15.5, 9.0, -23.4, 9.0]],
	["muro_coral", 0.8, 9.0, [-31.4, 0.0, -23.4, 0.0, -23.4, 12.9, -31.4, 12.9]],
	["muro_cal", 0.8, 10.4, [-39.9, 0.0, -31.4, 0.0, -31.4, 12.0, -39.9, 12.0]],
	["muro_durazno", 1.0, 10.5, [-46.3, 0.0, -39.9, 0.0, -39.9, 7.5, -46.3, 7.5]],
	["muro_cal", 0.2, 5.8, [-46.3, 7.5, -39.9, 7.5, -39.9, 14.0, -46.3, 14.0]],
	["muro_durazno", 0.4, 6.9, [-23.4, 9.0, -16.9, 9.0, -16.9, 16.0, -23.4, 16.0]],
	["muro_cal", 0.4, 6.1, [-16.9, 9.0, -8.3, 9.0, -8.3, 16.0, -16.9, 16.0]],
	["moldura_ladrillo", 0.0, 5.4, [-16.9, 16.0, -10.7, 16.0, -10.7, 24.5, -16.9, 24.5]],
	["muro_perla", -0.8, 5.0, [-16.9, 24.5, -10.7, 24.5, -10.7, 33.0, -16.9, 33.0]],
	["muro_ambar", -1.8, 5.0, [-22.1, 33.0, -16.9, 33.0, -16.9, 47.9, -22.1, 47.9]],
	["muro_cal", -1.8, 5.4, [-16.9, 33.0, -10.7, 33.0, -10.7, 41.0, -16.9, 41.0]],
	["muro_verde", -2.8, 4.9, [-16.9, 41.0, -10.7, 41.0, -10.7, 53.7, -15.9, 53.7, -15.9, 47.9, -16.9, 47.9]],
	["muro_cal", 0.0, 4.7, [-8.3, 14.0, -2.4, 14.0, -2.4, 24.5, -10.7, 24.5, -10.7, 16.0, -8.3, 16.0]],
	["muro_cal", -1.0, 7.2, [-10.7, 24.5, -2.4, 24.5, -2.4, 33.0, -10.7, 33.0]],
	["muro_cal", -2.0, 6.8, [-10.7, 33.0, -2.4, 33.0, -2.4, 41.0, -10.7, 41.0]],
	["muro_crema", -3.0, 5.8, [-10.7, 41.0, -2.4, 41.0, -2.4, 50.0, -10.7, 50.0]],
	["muro_durazno", -4.0, 5.0, [-10.7, 50.0, -1.6, 50.0, -1.6, 57.0, -7.2, 56.9, -7.2, 53.7, -10.7, 53.7]],
	["muro_cal", -0.6, 8.6, [-2.4, 24.5, 5.9, 24.5, 5.9, 33.0, -2.4, 33.0]],
	["muro_coral", -2.4, 8.6, [-2.4, 33.0, 5.9, 33.0, 5.9, 41.0, -2.4, 41.0]],
	["muro_perla", -3.4, 6.4, [-2.4, 41.0, 5.9, 41.0, 5.9, 47.3, -2.4, 47.3]],
	["muro_guinda", -1.0, 8.9, [8.3, 0.6, 13.9, 0.6, 13.9, 7.5, 8.3, 7.5]],
	["muro_crema", -1.2, 8.0, [8.3, 7.5, 13.9, 7.5, 13.9, 16.0, 8.3, 16.0]],
	["muro_cal", -1.6, 7.9, [5.9, 16.0, 13.9, 16.0, 13.9, 24.5, 5.9, 24.5]],
	["muro_naranja", -2.2, 9.0, [5.9, 24.5, 13.9, 24.5, 13.9, 33.0, 5.9, 33.0]],
	["muro_cal", -3.2, 7.1, [5.9, 33.0, 13.9, 33.0, 13.9, 41.0, 5.9, 41.0]],
	["muro_ambar", -4.0, 5.5, [5.9, 41.0, 13.9, 41.0, 13.9, 47.3, 5.9, 47.3]],
]


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "AsiloSayago"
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
	_cuerpo(o, detalle)
	_portada(o, detalle)
	_balcon(o, detalle)
	_vecina(o, detalle)
	_banqueta(o)
	o.casas(CASAS, detalle, _libre)
	return o


## Desde qué altura puede haber ventanas: ninguna contra el asilo.
static func _libre(punto: Vector2) -> float:
	return ALTO + 1.0 if absf(punto.x) < MEDIO and punto.y > 0.0 and punto.y < FONDO else -10.0


static func _cinta(o: Obra, material: String, linea: PackedVector2Array, grueso: float, z0: float, z1: float) -> void:
	for k in linea.size() - 1:
		var lado := (linea[k + 1] - linea[k]).normalized().orthogonal() * grueso / 2.0
		o.extruir(material, PackedVector2Array([linea[k] - lado, linea[k + 1] - lado, linea[k + 1] + lado, linea[k] + lado]), z0, z1)


static func _en(o: Obra, x: float, y: float, z := 0.0) -> void:
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(x, y, z))


## Muro alrededor de un vano recto centrado, con base en y = 0. `resto`: lo que sigue
## a cada lado y arriba.
static func _hueco(o: Obra, material: String, vano: Vector2, resto: Vector2, z0: float, z1: float) -> void:
	var m := vano.x / 2.0
	o.caja(material, Vector3(-m - resto.x, 0, z0), Vector3(-m, vano.y + resto.y, z1))
	o.caja(material, Vector3(m, 0, z0), Vector3(m + resto.x, vano.y + resto.y, z1))
	o.caja(material, Vector3(-m, vano.y, z0), Vector3(m, vano.y + resto.y, z1))


static func _cuerpo(o: Obra, detalle: bool) -> void:
	const GRUESO := 0.42
	o.caja(BLANCO, Vector3(-MEDIO, PISO, -FONDO), Vector3(MEDIO, ALTO + 0.6, -GRUESO))
	o.caja("azotea", Vector3(-MEDIO + 0.3, ALTO + 0.6, -FONDO + 0.3), Vector3(MEDIO - 0.3, ALTO + 0.64, -GRUESO - 0.3))
	for k in EJES.size():
		var ancho := CORTES[k + 1] - CORTES[k]
		var centro := (CORTES[k + 1] + CORTES[k]) / 2.0
		var puerta := k == 2
		var pie := 0.34 if puerta else 0.75
		var vano := Vector2(1.5, 3.3) if puerta else Vector2(1.4, 2.95)
		o.lugar = Transform3D.IDENTITY
		o.caja(BLANCO, Vector3(CORTES[k], PISO, -GRUESO), Vector3(CORTES[k + 1], pie, 0))
		_en(o, centro, pie)
		_hueco(o, BLANCO, vano, Vector2((ancho - vano.x) / 2.0, BALCON - pie - vano.y), -GRUESO, 0.0)
		_en(o, centro, BALCON)
		_hueco(o, BLANCO, Vector2(1.15, 2.75), Vector2((ancho - 1.15) / 2.0, ALTO - BALCON - 2.75), -GRUESO, 0.0)
		o.lugar = Transform3D.IDENTITY
		_en(o, centro, pie)
		if not puerta:
			_reja(o, vano, detalle)
		_en(o, centro, BALCON)
		_puerta_balcon(o, detalle)
	o.lugar = Transform3D.IDENTITY
	# Raya naranja y cornisa de media caña, muy volada.
	o.caja(NARANJA, Vector3(-MEDIO, ALTO - 0.38, -0.02), Vector3(MEDIO, ALTO - 0.18, 0.05))
	o.lugar = Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3.ZERO)
	var cana := PackedVector2Array([Vector2(-0.4, ALTO), Vector2(0.0, ALTO)])
	for q in range(1, 7 if detalle else 3):
		var g := q * PI / 2.0 / (6.0 if detalle else 2.0)
		cana.append(Vector2(0.95 * (1.0 - cos(g)), ALTO + 0.45 * sin(g)))
	cana.append(Vector2(-0.4, ALTO + 0.45))
	o.extruir("moldura_gris", cana, -MEDIO - 0.35, MEDIO + 0.35)
	o.extruir("muro_coral", Obra.rectangulo(-0.4, ALTO + 0.45, 1.02, ALTO + 0.72), -MEDIO - 0.42, MEDIO + 0.42)
	o.lugar = Transform3D.IDENTITY


## Ventana baja: marco ancho, hojas de madera y reja de barrotes.
static func _reja(o: Obra, vano: Vector2, detalle: bool) -> void:
	_hueco(o, NARANJA, vano, Vector2(0.3, 0.3), -0.3, 0.07)
	o.caja(NARANJA, Vector3(-vano.x / 2.0 - 0.3, -0.26, -0.3), Vector3(vano.x / 2.0 + 0.3, 0.02, 0.09))
	o.cuadro("vidrio", Vector3(-vano.x / 2.0, 0, -0.36), Vector3(vano.x / 2.0, 0, -0.36), Vector3(vano.x / 2.0, vano.y, -0.36), Vector3(-vano.x / 2.0, vano.y, -0.36))
	if not detalle:
		return
	for x: float in [-vano.x / 2.0 + 0.05, 0.0, vano.x / 2.0 - 0.05]:
		o.caja("caoba", Vector3(x - 0.06, 0, -0.36), Vector3(x + 0.06, vano.y, -0.3))
	for y: float in [0.0, 1.0, 2.1, vano.y - 0.1]:
		o.caja("caoba", Vector3(-vano.x / 2.0, y, -0.36), Vector3(vano.x / 2.0, y + 0.1, -0.31))
	for k in 11:
		var x := -vano.x / 2.0 + 0.07 + k * (vano.x - 0.14) / 10.0
		o.caja(NARANJA, Vector3(x - 0.012, 0, -0.08), Vector3(x + 0.012, vano.y, -0.056))
	for k in 6:
		var y := 0.12 + k * (vano.y - 0.24) / 5.0
		o.caja(NARANJA, Vector3(-vano.x / 2.0, y - 0.018, -0.086), Vector3(vano.x / 2.0, y + 0.018, -0.05))


static func _puerta_balcon(o: Obra, detalle: bool) -> void:
	o.cuadro("vidrio", Vector3(-0.575, 0, -0.32), Vector3(0.575, 0, -0.32), Vector3(0.575, 2.75, -0.32), Vector3(-0.575, 2.75, -0.32))
	if not detalle:
		return
	for x: float in [-0.53, 0.0, 0.53]:
		o.caja("caoba", Vector3(x - 0.045, 0, -0.32), Vector3(x + 0.045, 2.75, -0.25))
	for y: float in [0.0, 0.75, 2.05, 2.66]:
		o.caja("caoba", Vector3(-0.575, y, -0.32), Vector3(0.575, y + 0.09, -0.26))
	o.caja("caoba", Vector3(-0.53, 0.05, -0.32), Vector3(0.53, 0.75, -0.28))


static func _portada(o: Obra, detalle: bool) -> void:
	const X := 1.32
	for k in 2:
		# Dos escalones de piedra.
		o.caja("cantera", Vector3(-0.98, PISO, -0.42), Vector3(0.98, 0.17 * (k + 1), 0.62 - 0.31 * k))
	o.caja("caoba", Vector3(-0.75, 0.34, -0.4), Vector3(0.75, 3.64, -0.32))
	if detalle:
		for x: float in [-0.38, 0.38]:
			for y: Array in [[0.5, 1.2], [1.3, 2.75]]:
				o.caja("madera", Vector3(x - 0.29, y[0], -0.33), Vector3(x + 0.29, y[1], -0.29))
		o.caja("madera", Vector3(-0.67, 2.95, -0.33), Vector3(0.67, 3.55, -0.29))
	for lado: float in [-1.0, 1.0]:
		var x := lado * X
		o.caja(NARANJA, Vector3(x - 0.42, PISO, -0.05), Vector3(x + 0.42, 0.62, 0.4))
		o.caja(NARANJA, Vector3(x - 0.38, 0.62, -0.05), Vector3(x + 0.38, 0.74, 0.35))
		o.caja(NARANJA, Vector3(x - 0.29, 0.74, -0.05), Vector3(x + 0.29, 3.6, 0.24))
		# Fuste con estrías y capitel jónico.
		if detalle:
			for k in 5:
				var e := x - 0.232 + k * 0.116
				o.caja(NARANJA, Vector3(e - 0.034, 0.9, 0.2), Vector3(e + 0.034, 3.45, 0.29))
			for m: float in [-1.0, 1.0]:
				for v: Array in [[0.13, 0.3], [0.07, 0.36]]:
					o.lugar = Transform3D(Obra.DE_FRENTE, Vector3(x + m * 0.27, 3.7, 0.0))
					o.tornear(NARANJA, PackedVector2Array([Vector2(v[0], 0.1), Vector2(v[0], v[1]), Vector2(0.0, v[1])]), Vector3.ZERO, 14, false)
			o.lugar = Transform3D.IDENTITY
		o.caja(NARANJA, Vector3(x - 0.32, 3.6, -0.05), Vector3(x + 0.32, 3.83, 0.29))
		o.caja(NARANJA, Vector3(x - 0.4, 3.83, -0.05), Vector3(x + 0.4, 3.92, 0.38))
	# Entablamento, que se adelanta sobre cada pilastra.
	for capa: Array in [[3.92, 4.12, 0.2], [4.12, 4.2, 0.27], [4.2, 4.46, 0.18], [4.46, 4.56, 0.32], [4.56, 4.66, 0.42], [4.66, BALCON, 0.54]]:
		var z: float = capa[2]
		o.caja(NARANJA, Vector3(-1.3, capa[0], -0.05), Vector3(1.3, capa[1], z))
		for lado: float in [-1.0, 1.0]:
			o.caja(NARANJA, Vector3(lado * X - 0.36 - z * 0.4, capa[0], -0.05), Vector3(lado * X + 0.36 + z * 0.4, capa[1], z + 0.14))
	if not detalle:
		return
	# Moldura ondulada sobre la puerta y en la ventana de arriba.
	var onda := PackedVector2Array([Vector2(-0.92, 0.4), Vector2(-0.92, 3.6), Vector2(-0.8, 3.72), Vector2(-0.62, 3.68), Vector2(-0.5, 3.78), Vector2(-0.3, 3.8), Vector2(-0.18, 3.74), Vector2(0.18, 3.74), Vector2(0.3, 3.8), Vector2(0.5, 3.78), Vector2(0.62, 3.68), Vector2(0.8, 3.72), Vector2(0.92, 3.6), Vector2(0.92, 0.4)])
	_cinta(o, NARANJA, onda, 0.11, -0.05, 0.09)
	var marco := PackedVector2Array([Vector2(0.86, BALCON), Vector2(0.86, 7.62), Vector2(1.04, 7.62), Vector2(1.04, 8.1), Vector2(0.78, 8.1), Vector2(0.76, 7.88), Vector2(0.58, 7.76), Vector2(0.42, 7.84), Vector2(0.36, 8.06), Vector2(0.0, 8.06)])
	for lado: float in [-1.0, 1.0]:
		var medio := PackedVector2Array()
		for p in marco:
			medio.append(Vector2(p.x * lado, p.y))
		_cinta(o, NARANJA, medio, 0.09, -0.02, 0.05)
	o.caja("herreria", Vector3(-0.17, 8.12, -0.02), Vector3(0.17, 8.5, 0.05))
	o.caja("azulejo_azul", Vector3(-0.13, 8.16, 0), Vector3(0.13, 8.46, 0.06))
	o.caja("moldura_blanca", Vector3(-0.06, 8.22, 0), Vector3(0.06, 8.4, 0.065))


## Balcón corrido sobre canes de madera, con barandal de óvalos de hierro.
static func _balcon(o: Obra, detalle: bool) -> void:
	const VUELO := 0.92
	const LARGO := 8.1
	o.caja(NARANJA, Vector3(-LARGO, BALCON - 0.02, -0.02), Vector3(LARGO, BALCON + 0.1, VUELO))
	o.caja(NARANJA, Vector3(-LARGO - 0.05, BALCON + 0.1, -0.02), Vector3(LARGO + 0.05, BALCON + 0.2, VUELO + 0.06))
	const Y0 := BALCON + 0.2
	const Y1 := BALCON + 1.12
	for y: Array in [[Y0 + 0.06, 0.025], [Y1, 0.045]]:
		o.caja(NARANJA, Vector3(-LARGO, y[0], VUELO - 0.05), Vector3(LARGO, y[0] + y[1], VUELO - 0.01))
		for x: float in [-LARGO, LARGO - 0.04]:
			o.caja(NARANJA, Vector3(x, y[0], 0), Vector3(x + 0.04, y[0] + y[1], VUELO - 0.01))
	if not detalle:
		return
	for k in 32:
		var x := -LARGO + 0.15 + k * (2.0 * LARGO - 0.3) / 31.0
		if absf(x) < 1.9:
			continue
		o.lugar = Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(x, BALCON - 0.02, 0))
		o.extruir("madera", PackedVector2Array([Vector2(0, -0.22), Vector2(0.62, -0.2), Vector2(0.78, -0.09), Vector2(0.78, 0), Vector2(0, 0)]), -0.06, 0.06)
	var n := 36
	for k in n:
		_ovalo(o, Transform3D(Basis.IDENTITY, Vector3(-LARGO + (k + 0.5) * 2.0 * LARGO / n, (Y0 + Y1) / 2.0 + 0.04, VUELO - 0.03)), 2.0 * LARGO / n)
	for x: float in [-LARGO + 0.02, LARGO - 0.02]:
		for k in 2:
			_ovalo(o, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x, (Y0 + Y1) / 2.0 + 0.04, 0.23 + k * 0.44)), 0.44)
	o.lugar = Transform3D.IDENTITY


## Módulo del barandal: un óvalo alto con otro chico adentro.
static func _ovalo(o: Obra, lugar: Transform3D, ancho: float) -> void:
	o.lugar = lugar
	for r: Vector2 in [Vector2(ancho * 0.52, 0.42), Vector2(ancho * 0.2, 0.2)]:
		var linea := PackedVector2Array()
		for k in 11:
			linea.append(Vector2.from_angle(TAU * k / 10.0) * r)
		_cinta(o, NARANJA, linea, 0.022, -0.009, 0.009)


## Une el muro con la banqueta de la calle, que empieza a un metro.
static func _banqueta(o: Obra) -> void:
	o.lugar = Transform3D.IDENTITY
	for k in SUELO.size() - 1:
		var x := -46.0 + k * 4.0
		o.extruir("placa_concreto", PackedVector2Array([Vector2(x, SUELO[k] - 1.0), Vector2(x + 4.0, SUELO[k + 1] - 1.0), Vector2(x + 4.0, SUELO[k + 1] + 0.1), Vector2(x, SUELO[k] + 0.1)]), -0.05, 1.8)


## La casa verde limón de al lado, con pilastras moradas y alero de teja.
static func _vecina(o: Obra, detalle: bool) -> void:
	const X0 := 8.3
	const X1 := 13.9
	const VERDE := "muro_limon"
	const MORADO := "moldura_morada"
	o.lugar = Transform3D.IDENTITY
	o.caja(VERDE, Vector3(X0, PISO - 1.0, -0.65), Vector3(X1, 4.9, 0.02))
	o.caja(MORADO, Vector3(X0, 4.05, 0.0), Vector3(X1, 4.25, 0.12))
	o.caja(MORADO, Vector3(X0, 4.75, 0.0), Vector3(X1, 4.9, 0.12))
	for x: float in [X0 + 0.45, X1 - 0.45]:
		o.caja(MORADO, Vector3(x - 0.24, PISO - 1.0, 0.0), Vector3(x + 0.24, 3.75, 0.12))
		o.caja(MORADO, Vector3(x - 0.3, 3.75, 0.0), Vector3(x + 0.3, 4.05, 0.18))
	o.lugar = Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3.ZERO)
	o.extruir("teja", PackedVector2Array([Vector2(-0.65, 5.35), Vector2(0.75, 4.95), Vector2(0.75, 5.07), Vector2(-0.65, 5.5)]), -X1, -X0)
	o.lugar = Transform3D.IDENTITY
	for x: float in [10.0, 12.2]:
		o.caja(MORADO, Vector3(x - 0.72, -0.75, 0.0), Vector3(x + 0.72, 2.75, 0.09))
		o.caja("caoba", Vector3(x - 0.56, -1.6, 0.0), Vector3(x + 0.56, 2.6, 0.12))
		if detalle:
			for m: float in [-0.27, 0.27]:
				for y: Array in [[-0.6, 0.6], [0.75, 2.4]]:
					o.caja("madera", Vector3(x + m - 0.2, y[0], 0.1), Vector3(x + m + 0.2, y[1], 0.15))
	if detalle:
		for k in 10:
			var x := X0 + 0.3 + k * (X1 - X0 - 0.6) / 9.0
			o.caja("madera", Vector3(x - 0.06, 4.88, 0.0), Vector3(x + 0.06, 5.0, 0.6))
