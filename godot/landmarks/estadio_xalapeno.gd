extends RefCounted
## Estadio Xalapeño Heriberto Jara Corona: gradas en herradura hundidas en la
## ladera, marquesina de concreto en voladizo, pista y columnata al norte.
##
## Plantas de OpenStreetMap; cancha, borde de la calle y alto de la marquesina,
## del LiDAR de INEGI. Perfil de gradas, columnas, marquesina y columnata se
## modelaron viendo fotografías: sus medidas son estimadas. Las estatuas son
## siluetas sencillas y faltan los accesos bajo las gradas.

const Obra := preload("res://landmarks/comun.gd")

# Centro de la herradura, al nivel de la cancha.
const ESTE := 718370.0
const NORTE := 2159680.0
const ALTURA := 1343.0
const ROTACION_Y := 0.0
# Gradas, marquesina y tres detecciones falsas sobre la pista y el jardín.
const REEMPLAZA: Array[String] = ["way/378586961", "way/378586963",
	"647525fe-3784-4583-87a5-c99545879e5f", "938055ea-a9d1-4cf1-9375-730ef67b7fa8", "e629a401-b71a-406f-9ddc-d89a03c7eac3"]
const AFUERA: Array[Vector2] = [Vector2(-95.6, 2.7), Vector2(-45.8, -68.5), Vector2(-37.1, -78.9), Vector2(-27.3, -87.4), Vector2(-16.0, -94.0), Vector2(-3.4, -97.6), Vector2(8.9, -99.1), Vector2(22.5, -99.0), Vector2(35.6, -96.1), Vector2(47.6, -90.7), Vector2(58.9, -82.8), Vector2(67.5, -72.7), Vector2(74.0, -61.2), Vector2(78.7, -48.9), Vector2(81.5, -35.6), Vector2(81.3, -22.0), Vector2(77.4, -8.8), Vector2(72.5, 3.1), Vector2(65.3, 13.8), Vector2(-6.2, 91.2)]
const ADENTRO: Array[Vector2] = [Vector2(-79.0, 13.8), Vector2(-26.4, -58.9), Vector2(-16.8, -68.8), Vector2(-4.9, -75.3), Vector2(8.7, -77.8), Vector2(20.8, -76.7), Vector2(33.0, -72.4), Vector2(45.0, -63.6), Vector2(53.0, -54.0), Vector2(56.9, -43.9), Vector2(58.5, -35.5), Vector2(58.5, -25.1), Vector2(55.2, -15.1), Vector2(47.6, -3.7), Vector2(-17.0, 77.1)]
## Suelo de todo el estadio: el pipeline no pone nada ahí.
const DESPEJA: Array[Array] = [
	[Vector2(-98.8, 1.2), Vector2(-116.0, 61.3), Vector2(-52.6, 112.0), Vector2(-4.2, 94.2), Vector2(68.1, 16.0), Vector2(75.6, 4.8), Vector2(84.8, -21.5), Vector2(85.0, -35.9), Vector2(82.1, -49.9), Vector2(77.2, -62.7), Vector2(70.4, -74.7), Vector2(61.3, -85.4), Vector2(49.3, -93.8), Vector2(36.7, -99.4), Vector2(22.9, -102.5), Vector2(-4.1, -101.0), Vector2(-17.4, -97.2), Vector2(-29.3, -90.3), Vector2(-39.6, -81.4), Vector2(-48.6, -70.6)],
]
## La excavación, bajo las gradas y la cancha: el terreno no pasa de aquí.
const REBAJA: Array[Array] = [
	[Vector3(-82.3, -0.10, -11.6), Vector3(-91.9, 6.80, -5.2), Vector3(-77.5, 6.80, 15.3), Vector3(-67.4, -0.10, 9.1)],
	[Vector3(-91.9, 7.00, -5.2), Vector3(-101.2, 7.00, -3.8), Vector3(-84.8, 7.00, 19.7), Vector3(-77.5, 7.00, 15.3)],
	[Vector3(-67.4, -0.10, 9.1), Vector3(-77.5, 6.80, 15.3), Vector3(-63.2, 6.80, 35.8), Vector3(-52.4, -0.10, 29.7)],
	[Vector3(-77.5, 7.00, 15.3), Vector3(-84.8, 7.00, 19.7), Vector3(-70.6, 7.00, 39.9), Vector3(-63.2, 7.00, 35.8)],
	[Vector3(-52.4, -0.10, 29.7), Vector3(-63.2, 6.80, 35.8), Vector3(-48.9, 6.80, 56.3), Vector3(-37.5, -0.10, 50.4)],
	[Vector3(-63.2, 7.00, 35.8), Vector3(-70.6, 7.00, 39.9), Vector3(-56.5, 7.00, 60.2), Vector3(-48.9, 7.00, 56.3)],
	[Vector3(-37.5, -0.10, 50.4), Vector3(-48.9, 6.80, 56.3), Vector3(-33.5, 6.80, 75.6), Vector3(-23.4, -0.10, 67.6)],
	[Vector3(-48.9, 7.00, 56.3), Vector3(-56.5, 7.00, 60.2), Vector3(-40.1, 7.00, 80.9), Vector3(-33.5, 7.00, 75.6)],
	[Vector3(-23.4, -0.10, 67.6), Vector3(-33.5, 6.80, 75.6), Vector3(-13.6, 6.80, 89.5), Vector3(-7.7, -0.10, 77.9)],
	[Vector3(-33.5, 7.00, 75.6), Vector3(-40.1, 7.00, 80.9), Vector3(-17.4, 7.00, 97.1), Vector3(-13.6, 7.00, 89.5)],
	[Vector3(-7.7, -0.10, 77.9), Vector3(-13.6, 6.80, 89.5), Vector3(10.3, 6.80, 94.3), Vector3(10.8, -0.10, 81.3)],
	[Vector3(-13.6, 7.00, 89.5), Vector3(-17.4, 7.00, 97.1), Vector3(10.0, 7.00, 102.8), Vector3(10.3, 7.00, 94.3)],
	[Vector3(10.8, -0.10, 81.3), Vector3(10.3, 6.80, 94.3), Vector3(34.5, 6.80, 91.2), Vector3(29.3, -0.10, 77.9)],
	[Vector3(10.3, 7.00, 94.3), Vector3(10.0, 7.00, 102.8), Vector3(37.5, 7.00, 99.1), Vector3(34.5, 7.00, 91.2)],
	[Vector3(29.3, -0.10, 77.9), Vector3(34.5, 6.80, 91.2), Vector3(55.6, 6.80, 78.9), Vector3(45.2, -0.10, 68.1)],
	[Vector3(34.5, 7.00, 91.2), Vector3(37.5, 7.00, 99.1), Vector3(61.4, 7.00, 85.0), Vector3(55.6, 7.00, 78.9)],
	[Vector3(45.2, -0.10, 68.1), Vector3(55.6, 6.80, 78.9), Vector3(69.6, 6.80, 59.0), Vector3(57.1, -0.10, 53.6)],
	[Vector3(55.6, 7.00, 78.9), Vector3(61.4, 7.00, 85.0), Vector3(77.5, 7.00, 62.3), Vector3(69.6, 7.00, 59.0)],
	[Vector3(57.1, -0.10, 53.6), Vector3(69.6, 6.80, 59.0), Vector3(76.5, 6.80, 35.5), Vector3(62.2, -0.10, 35.6)],
	[Vector3(69.6, 7.00, 59.0), Vector3(77.5, 7.00, 62.3), Vector3(85.0, 7.00, 35.4), Vector3(76.5, 7.00, 35.5)],
	[Vector3(62.2, -0.10, 35.6), Vector3(76.5, 6.80, 35.5), Vector3(73.3, 6.80, 11.4), Vector3(59.9, -0.10, 17.1)],
	[Vector3(76.5, 7.00, 35.5), Vector3(85.0, 7.00, 35.4), Vector3(81.1, 7.00, 8.0), Vector3(73.3, 7.00, 11.4)],
	[Vector3(59.9, -0.10, 17.1), Vector3(73.3, 6.80, 11.4), Vector3(61.8, 6.80, -10.4), Vector3(50.0, -0.10, 0.6)],
	[Vector3(73.3, 7.00, 11.4), Vector3(81.1, 7.00, 8.0), Vector3(68.0, 7.00, -16.2), Vector3(61.8, 7.00, -10.4)],
	[Vector3(50.0, -0.10, 0.6), Vector3(61.8, 6.80, -10.4), Vector3(45.4, 6.80, -28.8), Vector3(35.2, -0.10, -18.2)],
	[Vector3(61.8, 7.00, -10.4), Vector3(68.0, 7.00, -16.2), Vector3(51.3, 7.00, -34.9), Vector3(45.4, 7.00, -28.8)],
	[Vector3(35.2, -0.10, -18.2), Vector3(45.4, 6.80, -28.8), Vector3(28.6, 6.80, -46.9), Vector3(19.9, -0.10, -37.3)],
	[Vector3(45.4, 7.00, -28.8), Vector3(51.3, 7.00, -34.9), Vector3(34.3, 7.00, -53.2), Vector3(28.6, 7.00, -46.9)],
	[Vector3(19.9, -0.10, -37.3), Vector3(28.6, 6.80, -46.9), Vector3(11.9, 6.80, -65.0), Vector3(4.6, -0.10, -56.4)],
	[Vector3(28.6, 7.00, -46.9), Vector3(34.3, 7.00, -53.2), Vector3(17.4, 7.00, -71.5), Vector3(11.9, 7.00, -65.0)],
	[Vector3(4.6, -0.10, -56.4), Vector3(11.9, 6.80, -65.0), Vector3(-8.9, 6.80, -87.6), Vector3(-14.6, -0.10, -80.3)],
	[Vector3(11.9, 7.00, -65.0), Vector3(17.4, 7.00, -71.5), Vector3(-3.8, 7.00, -94.4), Vector3(-8.9, 7.00, -87.6)],
	[Vector3(10.8, -0.05, 81.8), Vector3(1.2, -0.05, 80.9), Vector3(-7.9, -0.05, 78.3), Vector3(-16.4, -0.05, 73.9), Vector3(-23.8, -0.05, 67.9), Vector3(-34.2, -0.05, 55.6), Vector3(-82.7, -0.05, -11.3), Vector3(-89.5, -0.05, -32.8), Vector3(-90.5, -0.05, -49.9), Vector3(-85.0, -0.05, -66.1), Vector3(-73.6, -0.05, -79.0), Vector3(-58.2, -0.05, -86.5), Vector3(-41.0, -0.05, -87.6), Vector3(-14.3, -0.05, -80.7), Vector3(50.4, -0.05, 0.2), Vector3(60.3, -0.05, 16.9), Vector3(62.6, -0.05, 26.1), Vector3(62.0, -0.05, 40.3), Vector3(57.5, -0.05, 53.8), Vector3(52.3, -0.05, 61.7), Vector3(45.6, -0.05, 68.5), Vector3(33.8, -0.05, 76.5), Vector3(20.3, -0.05, 80.9)],
]

const CERCA := 260.0
## Estaciones por tramo: lado poniente, curva y lado oriente.
const TRAMOS := [14, 34, 17]
## La marquesina cubre la curva, de una estación a la otra.
const TECHO := [14, 48]

const FILAS := 14
const PIE := 1.4         # muro al frente de la primera fila
const PASILLO := 7.6     # nivel de la calle, detrás de la última fila
const ANCHO_PASILLO := 4.5
const COLUMNA := 3.5     # del borde de afuera al eje de las columnas
const VUELO := 13.5      # ancho de la marquesina
const SOFITO := 11.1
const ESCALERA := 0.75   # medio ancho de las escaleras de la grada

# Pista: dos semicírculos y dos rectas de 98.5 m, que dan 400 m por el carril 1.
const PISTA := [Vector2(12.75, -34.35), Vector2(-46.94, 44.0)]
const RADIO := 32.4
const CARRIL := 1.22
const CARRILES := 8
const COLUMNATA := 57.0  # del centro del semicírculo norte a la columnata

const CLARO := "moldura_blanca"
const GRADA := "poste"
const ASIENTO := "cortina"
const TARTAN := "cupula_roja"


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "EstadioXalapeno"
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
	var afuera := _estaciones(AFUERA, 1, 18)
	var adentro := _estaciones(ADENTRO, 1, 13)
	_gradas(o, afuera, adentro, detalle)
	_marquesina(o, afuera, adentro, detalle)
	_pista(o, detalle)
	_columnata(o, detalle)
	return o


## Reparte el contorno en estaciones que se corresponden entre las dos orillas y
## redondea las esquinas del trazo del mapa.
static func _estaciones(linea: Array[Vector2], a: int, b: int) -> PackedVector2Array:
	var p := PackedVector2Array()
	var cortes := [0, a, b, linea.size() - 1]
	for t in 3:
		var tramo: Array[Vector2] = linea.slice(cortes[t], cortes[t + 1] + 1)
		var largo := 0.0
		for k in tramo.size() - 1:
			largo += tramo[k].distance_to(tramo[k + 1])
		for n: int in TRAMOS[t]:
			var falta: float = largo * n / TRAMOS[t]
			for k in tramo.size() - 1:
				var l := tramo[k].distance_to(tramo[k + 1])
				if falta <= l or k == tramo.size() - 2:
					p.append(tramo[k].lerp(tramo[k + 1], falta / l))
					break
				falta -= l
	p.append(linea[-1])
	for vuelta in 2:
		var q := p.duplicate()
		for k in range(1, p.size() - 1):
			p[k] = (q[k - 1] + 2.0 * q[k] + q[k + 1]) / 4.0
	return p


## De planta (x, fondo) a los ejes del modelo.
static func _p(v: Vector2, y: float) -> Vector3:
	return Vector3(v.x, y, -v.y)


## Cuadro visto desde el lado de `hacia`, sin importar el orden de sus esquinas.
static func _cara(o: Obra, material: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, hacia: Vector3) -> void:
	if (b - a).cross(d - a).dot(hacia) >= 0.0:
		o.cuadro(material, a, b, c, d)
	else:
		o.cuadro(material, d, c, b, a)


## Hacia la cancha, por estación.
static func _dentro(afuera: PackedVector2Array, adentro: PackedVector2Array, k: int) -> Vector2:
	return (adentro[k] - afuera[k]).normalized()


## Barra de sección rectangular entre dos puntos.
static func _barra(o: Obra, material: String, a: Vector3, b: Vector3, ancho: float, alto: float) -> void:
	var eje := (b - a).normalized()
	var lado := eje.cross(Vector3.UP).normalized()
	o.lugar = Transform3D(Basis(eje, lado.cross(eje), lado), a)
	o.caja(material, Vector3(0, 0, -ancho / 2.0), Vector3(a.distance_to(b), alto, ancho / 2.0))
	o.lugar = Transform3D.IDENTITY


static func _gradas(o: Obra, afuera: PackedVector2Array, adentro: PackedVector2Array, detalle: bool) -> void:
	var ultima := afuera.size() - 1
	var paso := 1 if detalle else 3
	var filas := FILAS if detalle else 1
	var k := 0
	while k < ultima:
		var s := mini(k + paso, ultima)
		var ia := _dentro(afuera, adentro, k)
		var ib := _dentro(afuera, adentro, s)
		var ra := afuera[k] + ia * ANCHO_PASILLO
		var rb := afuera[s] + ib * ANCHO_PASILLO
		var campo := _p((ia + ib).normalized(), 0.0)
		# Muro del frente, con su antepecho.
		_cara(o, CLARO, _p(adentro[k], -1.0), _p(adentro[s], -1.0), _p(adentro[s], PIE), _p(adentro[k], PIE), campo)
		if detalle:
			for f in filas:
				var a0 := adentro[k].lerp(ra, float(f) / filas)
				var b0 := adentro[s].lerp(rb, float(f) / filas)
				var a1 := adentro[k].lerp(ra, float(f + 1) / filas)
				var b1 := adentro[s].lerp(rb, float(f + 1) / filas)
				var y := lerpf(PIE, PASILLO, float(f) / filas)
				var arriba := lerpf(PIE, PASILLO, float(f + 1) / filas)
				_cara(o, GRADA, _p(a0, y), _p(b0, y), _p(b1, y), _p(a1, y), Vector3.UP)
				_cara(o, GRADA, _p(a1, y), _p(b1, y), _p(b1, arriba), _p(a1, arriba), campo)
				_asientos(o, a0, b0, a1, b1, y, k % 5 == 0, s % 5 == 0)
				if k % 5 == 0:
					# Medio escalón de la escalera, centrado en la estación.
					var hondo := (a1 - a0).length()
					o.lugar = Transform3D(Basis(_p((b0 - a0).normalized(), 0.0), Vector3.UP, _p(ia, 0.0)), _p(a1, y))
					o.caja(CLARO, Vector3(-ESCALERA, 0, 0), Vector3(ESCALERA, (arriba - y) / 2.0, hondo / 2.0))
					o.lugar = Transform3D.IDENTITY
			_barra(o, CLARO, _p(adentro[k], PIE), _p(adentro[s], PIE), 0.3, 0.55)
		else:
			_cara(o, ASIENTO, _p(adentro[k], PIE), _p(adentro[s], PIE), _p(rb, PASILLO), _p(ra, PASILLO), Vector3.UP)
		# Pasillo de arriba y muro hacia la calle.
		_cara(o, "azotea", _p(ra, PASILLO), _p(rb, PASILLO), _p(afuera[s], PASILLO), _p(afuera[k], PASILLO), Vector3.UP)
		_cara(o, CLARO, _p(afuera[k], -1.5), _p(afuera[s], -1.5), _p(afuera[s], PASILLO), _p(afuera[k], PASILLO), -campo)
		if detalle:
			_reja(o, afuera[k] + ia * COLUMNA, afuera[s] + ib * COLUMNA)
		k = s
	# Cabeceras de las dos alas.
	for e: int in [0, ultima]:
		var otra := 1 if e == 0 else ultima - 1
		var fuera := _p(afuera[e] - afuera[otra], 0.0)
		var ra := afuera[e] + _dentro(afuera, adentro, e) * ANCHO_PASILLO
		for f in filas:
			var a0 := adentro[e].lerp(ra, float(f) / filas)
			var a1 := adentro[e].lerp(ra, float(f + 1) / filas)
			var y := lerpf(PIE, PASILLO, float(f) / filas)
			var y1 := y if detalle else PASILLO
			_cara(o, CLARO, _p(a0, -1.5), _p(a1, -1.5), _p(a1, y1), _p(a0, y), fuera)
		_cara(o, CLARO, _p(ra, -1.5), _p(afuera[e], -1.5), _p(afuera[e], PASILLO), _p(ra, PASILLO), fuera)
		if detalle:
			_barra(o, CLARO, _p(ra, PASILLO), _p(afuera[e], PASILLO), 0.25, 1.0)


## Butacas de una fila entre dos estaciones; deja libre el paso de las escaleras.
static func _asientos(o: Obra, a0: Vector2, b0: Vector2, a1: Vector2, b1: Vector2, y: float, libre_a: bool, libre_b: bool) -> void:
	var a := a0.lerp(a1, 0.5)
	var b := b0.lerp(b1, 0.5)
	var largo := a.distance_to(b)
	var desde := ESCALERA + 0.1 if libre_a else 0.0
	var hasta := largo - (ESCALERA + 0.1 if libre_b else 0.0)
	var n := int((hasta - desde) / 0.93)
	if n < 1:
		return
	var eje := _p((b - a) / largo, 0.0)
	var campo := _p(a0 - a1, 0.0).normalized()
	var cada := (hasta - desde) / n
	for q in n:
		var p := _p(a, y) + eje * (desde + cada * q + 0.07)
		var r := p + eje * (cada - 0.14)
		var frente := campo * 0.42 + Vector3.UP * 0.42
		var espalda := Vector3.UP * 0.4
		var tope := Vector3.UP * 0.8 - campo * 0.1
		_cara(o, ASIENTO, p + espalda, r + espalda, r + frente, p + frente, Vector3.UP)
		_cara(o, ASIENTO, p + espalda, r + espalda, r + tope, p + tope, campo)
		_cara(o, ASIENTO, p + espalda, r + espalda, r + tope, p + tope, -campo)


## Balaustrada con reja encima, a lo largo del pasillo.
static func _reja(o: Obra, a: Vector2, b: Vector2) -> void:
	var largo := a.distance_to(b)
	var eje := _p((b - a) / largo, 0.0)
	o.lugar = Transform3D(Basis(eje, Vector3.UP, eje.cross(Vector3.UP)), _p(a, PASILLO))
	o.balaustrada(CLARO, 0.0, largo, 0.0, 0.0, 0.95, 1.7)
	o.caja("herreria", Vector3(0, 2.05, -0.02), Vector3(largo, 2.1, 0.02))
	var n := int(largo / 0.95)
	for q in n:
		var x := largo * (q + 0.5) / n
		o.caja("herreria", Vector3(x - 0.012, 0.95, -0.012), Vector3(x + 0.012, 2.05, 0.012))
	o.lugar = Transform3D.IDENTITY


## Altura del sofito: baja en curva hacia cada columna, como un capitel.
static func _sofito(cruce: float, a_columna: float) -> float:
	var sube := 0.9 * smoothstep(0.0, 9.0, cruce) if cruce > 0.0 else 0.5 * smoothstep(0.0, COLUMNA, -cruce)
	return SOFITO + sube - 1.5 * exp(-Vector2(cruce, a_columna).length() / 1.3)


static func _marquesina(o: Obra, afuera: PackedVector2Array, adentro: PackedVector2Array, detalle: bool) -> void:
	# Distancias al eje de columnas; positivo hacia la cancha.
	var cortes := [-COLUMNA, -2.0, -0.9, -0.35, 0.35, 0.9, 1.8, 3.2, 5.6, VUELO - COLUMNA]
	var partes := 6
	var inicio: int = TECHO[0]
	var fin: int = TECHO[1]
	if not detalle:
		cortes = [-COLUMNA, 0.0, VUELO - COLUMNA]
		partes = 1
	var secciones := []  # por corte a lo largo: [centro, hacia la cancha, distancia a la columna]
	for k in range(inicio, fin):
		var vano := afuera[k].distance_to(afuera[k + 1])
		for q in partes:
			var t := float(q) / partes
			if partes == 6:
				t = [0.0, 0.07, 0.2, 0.5, 0.8, 0.93][q]
			var hacia := _dentro(afuera, adentro, k).lerp(_dentro(afuera, adentro, k + 1), t).normalized()
			secciones.append([afuera[k].lerp(afuera[k + 1], t) + hacia * COLUMNA, hacia, minf(t, 1.0 - t) * vano])
	secciones.append([afuera[fin] + _dentro(afuera, adentro, fin) * COLUMNA, _dentro(afuera, adentro, fin), 0.0])
	for s in secciones.size() - 1:
		var orillas := [[], []]
		var normales := [[], []]
		for lado in 2:
			var c: Array = secciones[s + lado]
			for x: float in cortes:
				var centro: Vector2 = c[0]
				var hacia: Vector2 = c[1]
				var d: float = c[2] if detalle else 3.0
				orillas[lado].append(_p(centro + hacia * x, _sofito(x, d)))
				var dx := (_sofito(x + 0.05, d) - _sofito(x - 0.05, d)) / 0.1
				# A lo largo: el sofito sube al alejarse de la columna.
				var ds := (_sofito(x, d + 0.05) - _sofito(x, d)) / 0.05 if d > 0.0 else 0.0
				var crece := 1.0 if (s + lado) % partes <= partes / 2 else -1.0
				var a_lo_largo := Vector2(-hacia.y, hacia.x)
				if a_lo_largo.dot((secciones[s + 1][0] as Vector2) - (secciones[s][0] as Vector2)) < 0.0:
					a_lo_largo = -a_lo_largo
				var g := hacia * dx + a_lo_largo * ds * crece
				normales[lado].append(Vector3(g.x, -1.0, -g.y).normalized())
		for j in cortes.size() - 1:
			var a: Vector3 = orillas[0][j]
			var b: Vector3 = orillas[1][j]
			var c: Vector3 = orillas[1][j + 1]
			var d: Vector3 = orillas[0][j + 1]
			var na: Vector3 = normales[0][j]
			var nb: Vector3 = normales[1][j]
			var nc: Vector3 = normales[1][j + 1]
			var nd: Vector3 = normales[0][j + 1]
			if (b - a).cross(d - a).y < 0.0:
				o.tri(CLARO, a, b, c, [na, nb, nc])
				o.tri(CLARO, a, c, d, [na, nc, nd])
			else:
				o.tri(CLARO, a, c, b, [na, nc, nb])
				o.tri(CLARO, a, d, c, [na, nd, nc])
	# Losa de arriba, canto y nervios, por entreeje.
	for k in range(inicio, fin):
		var ia := _dentro(afuera, adentro, k)
		var ib := _dentro(afuera, adentro, k + 1)
		var campo := _p((ia + ib).normalized(), 0.0)
		var alto := SOFITO + 1.4
		var punta := SOFITO + 1.15
		var orilla := _sofito(VUELO - COLUMNA, 3.0) - 0.05
		var ca := afuera[k] + ia * VUELO
		var cb := afuera[k + 1] + ib * VUELO
		_cara(o, GRADA, _p(afuera[k], alto), _p(afuera[k + 1], alto), _p(cb, punta), _p(ca, punta), Vector3.UP)
		_cara(o, CLARO, _p(afuera[k], alto), _p(afuera[k + 1], alto), _p(afuera[k + 1], SOFITO + 0.35), _p(afuera[k], SOFITO + 0.35), -campo)
		_cara(o, CLARO, _p(ca, punta), _p(cb, punta), _p(cb, orilla), _p(ca, orilla), campo)
		if detalle:
			_barra(o, GRADA, _p(afuera[k], alto), _p(ca, punta), 0.3, 0.3)
			_barra(o, GRADA, _p(afuera[k].lerp(afuera[k + 1], 0.5), alto), _p(ca.lerp(cb, 0.5), punta), 0.2, 0.22)
			_barra(o, "toldo_verde", _p(afuera[k], alto), _p(afuera[k + 1], alto), 0.25, 0.3)
	for e: int in [inicio, fin]:
		var hacia := _dentro(afuera, adentro, e)
		var otra := e - 1 if e == fin else e + 1
		var fuera := _p(afuera[e] - afuera[otra], 0.0)
		for j in cortes.size() - 1:
			var p: Vector2 = afuera[e] + hacia * (COLUMNA + cortes[j])
			var q: Vector2 = afuera[e] + hacia * (COLUMNA + cortes[j + 1])
			var d := 0.0 if detalle else 3.0
			_cara(o, CLARO, _p(p, _sofito(cortes[j], d)), _p(q, _sofito(cortes[j + 1], d)),
				_p(q, SOFITO + 1.4 - 0.25 * (COLUMNA + cortes[j + 1]) / VUELO), _p(p, SOFITO + 1.4 - 0.25 * (COLUMNA + cortes[j]) / VUELO), fuera)
	# Columnas en cada estación.
	for k in range(inicio, fin + 1, 1 if detalle else 2):
		var hacia := _dentro(afuera, adentro, k)
		var z := _p(hacia, 0.0)
		o.lugar = Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), _p(afuera[k] + hacia * COLUMNA, PASILLO))
		o.caja(CLARO, Vector3(-0.42, 0, -0.42), Vector3(0.42, SOFITO - PASILLO - 1.0, 0.42))
	o.lugar = Transform3D.IDENTITY


## Contorno de la pista a `radio` del eje, con el mismo número de puntos siempre.
static func _ovalo(radio: float, pasos: int) -> PackedVector2Array:
	var eje: Vector2 = (PISTA[1] - PISTA[0]).normalized()
	var p := PackedVector2Array()
	for lado in 2:
		var centro: Vector2 = PISTA[lado]
		var desde := eje.angle() + (PI / 2.0 if lado == 0 else -PI / 2.0)
		for k in pasos + 1:
			p.append(centro + Vector2.from_angle(desde + PI * k / pasos) * radio)
	return p


static func _anillo(o: Obra, material: String, r0: float, r1: float, y: float, pasos: int) -> void:
	var a := _ovalo(r0, pasos)
	var b := _ovalo(r1, pasos)
	for k in a.size():
		var s := (k + 1) % a.size()
		_cara(o, material, _p(a[k], y), _p(a[s], y), _p(b[s], y), _p(b[k], y), Vector3.UP)


static func _pista(o: Obra, detalle: bool) -> void:
	var pasos := 24 if detalle else 8
	_anillo(o, TARTAN, RADIO, RADIO + CARRIL * CARRILES, 0.02, pasos)
	# Medialuna sur, también de tartán.
	var media := _ovalo(RADIO, pasos).slice(0, pasos + 1)
	o.levantar(TARTAN, media, -0.3, 0.02)
	if not detalle:
		return
	for c in CARRILES + 1:
		var r := RADIO + CARRIL * c
		_anillo(o, CLARO, r - 0.03, r + 0.03, 0.035, pasos)
	# Rayas de la cancha: contorno, media cancha, círculo y áreas.
	var eje: Vector2 = (PISTA[1] - PISTA[0]).normalized()
	var medio: Vector2 = (PISTA[0] + PISTA[1]) / 2.0
	o.lugar = Transform3D(Basis(_p(eje.orthogonal(), 0.0), Vector3.UP, _p(eje, 0.0)), _p(medio, 0.0))
	if o.lugar.basis.determinant() < 0.0:
		o.lugar.basis.x = -o.lugar.basis.x
	var r := 0.06
	for z: float in [-46.0, 0.0, 46.0]:
		o.caja(CLARO, Vector3(-29.0, -0.1, z - r), Vector3(29.0, 0.03, z + r))
	for x: float in [-29.0, 29.0]:
		o.caja(CLARO, Vector3(x - r, -0.1, -46.0), Vector3(x + r, 0.03, 46.0))
	for lado: float in [-1.0, 1.0]:
		for area: Vector2 in [Vector2(20.15, 16.5), Vector2(9.15, 5.5)]:
			var z := lado * (46.0 - area.y)
			o.caja(CLARO, Vector3(-area.x, -0.1, z - r), Vector3(area.x, 0.03, z + r))
			for x: float in [-area.x, area.x]:
				o.caja(CLARO, Vector3(x - r, -0.1, minf(z, lado * 46.0)), Vector3(x + r, 0.03, maxf(z, lado * 46.0)))
		# Portería.
		for x: float in [-3.66, 3.66]:
			o.caja("farol", Vector3(x - 0.06, -0.1, lado * 46.0 - 0.06), Vector3(x + 0.06, 2.44, lado * 46.0 + 0.06))
		o.caja("farol", Vector3(-3.72, 2.44, lado * 46.0 - 0.06), Vector3(3.72, 2.56, lado * 46.0 + 0.06))
	for k in 32:
		var a := Vector2.from_angle(TAU * k / 32.0)
		var b := Vector2.from_angle(TAU * (k + 1) / 32.0)
		_cara(o, CLARO, Vector3(a.x, 0, a.y) * 9.09 + Vector3.UP * 0.03, Vector3(b.x, 0, b.y) * 9.09 + Vector3.UP * 0.03,
			Vector3(b.x, 0, b.y) * 9.21 + Vector3.UP * 0.03, Vector3(a.x, 0, a.y) * 9.21 + Vector3.UP * 0.03, Vector3.UP)
	o.lugar = Transform3D.IDENTITY


## Fila de columnas con estatuas entre dos pilones, en el lado abierto.
static func _columnata(o: Obra, detalle: bool) -> void:
	var eje: Vector2 = (PISTA[1] - PISTA[0]).normalized()
	var centro: Vector2 = PISTA[1] + eje * COLUMNATA
	var z := _p(-eje, 0.0)
	var aqui := Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), _p(centro, 0.0))
	var lados := 10 if detalle else 4
	o.lugar = aqui
	o.caja("cantera", Vector3(-31.5, -1.2, -0.9), Vector3(31.5, 0.75, 0.9))
	for lado: float in [-1.0, 1.0]:
		var x := lado * 29.0
		o.lugar = aqui
		o.caja(CLARO, Vector3(x - 1.9, 0.75, -1.5), Vector3(x + 1.9, 1.7, 1.5))
		o.caja(CLARO, Vector3(x - 1.5, 1.7, -1.15), Vector3(x + 1.5, 6.4, 1.15))
		o.cornisa(CLARO, Rect2(x - 1.5, -1.15, 3.0, 2.3), 6.4, 0.6, 0.35, 3 if detalle else 1)
		o.caja(CLARO, Vector3(x - 0.9, 7.0, -0.7), Vector3(x + 0.9, 7.7, 0.7))
		if detalle:
			o.caja("bronce", Vector3(x - 0.9, 3.0, 1.15), Vector3(x + 0.9, 4.1, 1.22))
		_estatua(o, aqui, Vector3(x, 7.7, 0), 1.9, detalle)
	for k in 10:
		var x := lerpf(-24.3, 24.3, k / 9.0)
		o.lugar = aqui
		o.caja(CLARO, Vector3(x - 0.6, 0.75, -0.6), Vector3(x + 0.6, 1.35, 0.6))
		o.tornear(CLARO, PackedVector2Array([Vector2(0.46, 1.35), Vector2(0.44, 2.6), Vector2(0.36, 5.7), Vector2(0.52, 6.0)]), Vector3(x, 0, 0), lados)
		o.caja(CLARO, Vector3(x - 0.58, 6.0, -0.58), Vector3(x + 0.58, 6.25, 0.58))
		_estatua(o, aqui, Vector3(x, 6.25, 0), 1.7, detalle)
		if detalle and k < 9:
			# Guirnalda de herrería con medallón entre columna y columna.
			o.lugar = aqui
			o.caja("herreria", Vector3(x + 0.4, 5.05, -0.04), Vector3(x + 5.0, 5.13, 0.04))
			o.caja("herreria", Vector3(x + 0.4, 4.45, -0.04), Vector3(x + 5.0, 4.53, 0.04))
			for q in 8:
				var a := x + 0.45 + q * 0.565
				o.caja("herreria", Vector3(a, 4.53, -0.03), Vector3(a + 0.05, 5.05, 0.03))
			o.lugar = aqui * Transform3D(Obra.DE_FRENTE, Vector3(x + 2.7, 4.8, 0))
			o.tornear("bronce", PackedVector2Array([Vector2(0, -0.09), Vector2(0.5, -0.09), Vector2(0.5, 0.09), Vector2(0, 0.12)]), Vector3.ZERO, 10)
	o.lugar = Transform3D.IDENTITY


## Atleta de pie, en silueta: piernas, torso, cabeza y un brazo en alto.
static func _estatua(o: Obra, aqui: Transform3D, pie: Vector3, alto: float, detalle: bool) -> void:
	o.lugar = aqui * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * alto), pie)
	if not detalle:
		o.caja("bronce", Vector3(-0.12, 0, -0.08), Vector3(0.12, 1.0, 0.08))
		return
	for lado: float in [-1.0, 1.0]:
		o.tornear("bronce", PackedVector2Array([Vector2(0.035, 0.0), Vector2(0.05, 0.3), Vector2(0.065, 0.5)]), Vector3(lado * 0.07, 0, lado * 0.04), 6)
	o.tornear("bronce", PackedVector2Array([Vector2(0.11, 0.46), Vector2(0.09, 0.6), Vector2(0.14, 0.78), Vector2(0.04, 0.86)]), Vector3.ZERO, 7)
	o.tornear("bronce", PackedVector2Array([Vector2(0.0, 0.85), Vector2(0.06, 0.9), Vector2(0.055, 0.97), Vector2(0.0, 1.0)]), Vector3.ZERO, 6)
	var base := o.lugar
	for lado: float in [-1.0, 1.0]:
		o.lugar = base * Transform3D(Basis(Vector3.BACK, 0.9 if lado > 0.0 else -0.25), Vector3(lado * 0.14, 0.78 if lado > 0.0 else 0.4, 0))
		o.tornear("bronce", PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.035, 0.36)]), Vector3.ZERO, 5)
