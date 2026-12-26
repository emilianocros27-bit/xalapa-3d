extends RefCounted
## Mercado Jáuregui: ocupa la manzana entre Altamirano, Revolución, Tamborrel y Lucio.
##
## El contorno es de OpenStreetMap y la altura de la azotea, del LiDAR de INEGI.
## Marquesina, entradas, celosía y muro verde se modelaron a mano viendo fotografías.
## Los murales son una versión geométrica propia: no copian la obra original.

const Obra := preload("res://landmarks/comun.gd")

# Esquina de Altamirano y Revolución; altura de la banqueta en Lucio, la más baja.
const ESTE := 717893.68
const NORTE := 2160821.68
const ALTURA := 1409.5
const ROTACION_Y := 0.0
# Los datos no traen edificio en esa manzana: el contorno sale del área way/299708948.
const REEMPLAZA: Array[String] = []
const DESPEJA: Array[Array] = [
	[Vector2(-0.5, -0.9), Vector2(91.6, -1.2), Vector2(92.5, 54.6), Vector2(-2.9, 51.0)],
]

const CERCA := 170.0
const CIMIENTO := -2.5
const ALTO := 9.7
const LOSA_ORIENTE := 4.9    # bajo la marquesina, en la mitad que da a Lucio
const LOSA_PONIENTE := 6.4
const MEDIO := 46.0          # donde la marquesina cambia de nivel

const SO := Vector2(0.0, 0.0)
const SE := Vector2(91.07, -0.37)
const NE := Vector2(91.96, 54.02)
const NO := Vector2(-2.23, 50.36)
## Banqueta en cada esquina, en el mismo orden.
const SUELOS := [2.6, 0.0, 1.7, 4.4]

const MURO := "moldura_blanca"
const AGUA := "mosaico_verde"
const HOJA := "toldo_verde"
const SOL := "muro_durazno"
const ORO := "muro_crema"
const BARRO := "cupula_roja"
const HONDO := 3.2           # fondo de las entradas


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "MercadoJauregui"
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
	_cuerpo(o)
	_banqueta(o)
	_marquesina(o)
	_altamirano(o, detalle)
	_lucio(o, detalle)
	_revolucion(o, detalle)
	_tamborrel(o, detalle)
	_sol(o, detalle)
	_azotea(o, detalle)
	o.lugar = Transform3D.IDENTITY
	return o


## Ejes de un muro de `a` a `b`, con x a lo largo y z hacia la calle.
static func _muro(a: Vector2, b: Vector2) -> Transform3D:
	var x := Vector3(b.x - a.x, 0, a.y - b.y).normalized()
	return Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3(a.x, 0, -a.y))


static func _en(base: Transform3D, x: float, y: float) -> Transform3D:
	return base * Transform3D(Basis.IDENTITY, Vector3(x, y, 0))


static func _cuerpo(o: Obra) -> void:
	# Cada entrada es un hueco real en la planta baja.
	var corte_s := Vector2(MEDIO, SE.y * MEDIO / SE.x)
	var corte_n := Vector2(MEDIO, lerpf(NO.y, NE.y, (MEDIO - NO.x) / (NE.x - NO.x)))
	o.levantar(MURO, PackedVector2Array([corte_s, Vector2(62, -0.25), Vector2(62, HONDO), Vector2(71, HONDO), Vector2(71, -0.29), SE,
		Vector2(91.2, 8.0), Vector2(91.2 - HONDO, 8.0), Vector2(91.4 - HONDO, 19.0), Vector2(91.4, 19.0), NE, corte_n]), CIMIENTO, LOSA_ORIENTE)
	o.levantar(MURO, PackedVector2Array([SO, Vector2(14, -0.06), Vector2(14, HONDO), Vector2(23, HONDO), Vector2(23, -0.09), corte_s, corte_n, NO,
		Vector2(-0.98, 22.0), Vector2(HONDO - 0.98, 22.0), Vector2(HONDO - 0.2, 4.5), Vector2(-0.2, 4.5)]), CIMIENTO, LOSA_PONIENTE)
	o.levantar(MURO, PackedVector2Array([corte_s, SE, NE, corte_n]), LOSA_ORIENTE, ALTO - 0.75)
	o.levantar(MURO, PackedVector2Array([SO, corte_s, corte_n, NO]), LOSA_PONIENTE, ALTO - 0.75)
	o.levantar("azotea", PackedVector2Array([SO, SE, NE, NO]), ALTO - 0.75, ALTO - 0.7)
	var esquinas: Array[Vector2] = [SO, SE, NE, NO]
	for k in 4:
		var a := esquinas[k]
		var b := esquinas[(k + 1) % 4]
		var largo := a.distance_to(b)
		o.lugar = _muro(a, b)
		o.caja(MURO, Vector3(0, ALTO - 0.75, -0.3), Vector3(largo, ALTO, 0.0))
		o.caja("cantera", Vector3(-0.06, ALTO, -0.36), Vector3(largo + 0.06, ALTO + 0.1, 0.06))
	o.lugar = Transform3D.IDENTITY


## Banqueta pegada al muro, con la pendiente de cada calle.
static func _banqueta(o: Obra) -> void:
	var esquinas: Array[Vector2] = [SO, SE, NE, NO]
	for k in 4:
		var a := esquinas[k]
		var b := esquinas[(k + 1) % 4]
		var largo := a.distance_to(b)
		o.lugar = _muro(a, b)
		o.extruir("cantera", PackedVector2Array([Vector2(-1.5, CIMIENTO), Vector2(largo + 1.5, CIMIENTO),
			Vector2(largo + 1.5, SUELOS[(k + 1) % 4] + 0.08), Vector2(-1.5, SUELOS[k] + 0.08)]), 0.0, 1.5)


## Losa volada que da sombra a la banqueta. Sube un escalón a media cuadra.
static func _marquesina(o: Obra) -> void:
	o.lugar = _muro(SO, SE)
	_losa(o, -1.5, MEDIO, LOSA_PONIENTE - 0.35)
	_losa(o, MEDIO, 92.6, LOSA_ORIENTE - 0.25)
	o.lugar = _muro(SE, NE)
	_losa(o, 0.0, 42.0, LOSA_ORIENTE - 0.25)
	o.lugar = _muro(NO, SO)
	_losa(o, 27.0, 50.4, LOSA_PONIENTE - 0.35)


static func _losa(o: Obra, x0: float, x1: float, y: float) -> void:
	o.caja(MURO, Vector3(x0, y, -0.1), Vector3(x1, y + 0.24, 1.5))
	o.caja(AGUA, Vector3(x0, y + 0.03, 1.5), Vector3(x1, y + 0.21, 1.53))


## Guardapolvo oscuro que sigue la pendiente de la calle, de `x0` a `x1`.
static func _zocalo(o: Obra, base: Transform3D, largo: float, y0: float, y1: float, x0: float, x1: float, alto := 0.75) -> void:
	o.lugar = base
	var a := lerpf(y0, y1, x0 / largo) + alto
	var b := lerpf(y0, y1, x1 / largo) + alto
	o.extruir("sombra", PackedVector2Array([Vector2(x0, CIMIENTO), Vector2(x1, CIMIENTO), Vector2(x1, b), Vector2(x0, a)]), 0.0, 0.05)


static func _azar(a: int, b: int) -> float:
	return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)


## Mosaico de cubos isométricos: tres rombos por hexágono. `densidad` recibe el
## centro (x, y) y da de 0 a 1 qué tan probable es dibujarlo.
static func _cubos(o: Obra, x0: float, x1: float, y0: float, y1: float, radio: float, tonos: Array[String], densidad: Callable, z := 0.02) -> void:
	var paso := radio * sqrt(3.0)
	for f in int((y1 - y0) / (radio * 1.5)) + 1:
		for c in int((x1 - x0) / paso) + 1:
			var p := Vector2(x0 + (c + 0.5 * (f % 2)) * paso, y0 + f * radio * 1.5)
			if p.x - paso / 2.0 < x0 or p.x + paso / 2.0 > x1 or p.y - radio < y0 or p.y + radio > y1 or _azar(c, f) > densidad.call(p.x, p.y):
				continue
			var centro := Vector3(p.x, p.y, z)
			var v: Array[Vector3] = []
			for k in 6:
				var g := PI / 6.0 + k * PI / 3.0
				v.append(centro + Vector3(cos(g), sin(g), 0) * radio * 0.97)
			var giro := int(_azar(f, c + 7) * tonos.size())
			for k in 3:
				o.cuadro(tonos[(giro + k) % tonos.size()], centro, v[(k * 2 + 5) % 6], v[k * 2], v[k * 2 + 1])


## Listón ondulado, para olas y ramas.
static func _onda(o: Obra, material: String, x0: float, x1: float, y: float, alto: float, vaiven: float, vueltas: float, fase: float, z: float, detalle: bool) -> void:
	var n := maxi(4, int(absf(x1 - x0) * (2.2 if detalle else 0.6)))
	for k in n:
		var t0 := float(k) / n
		var t1 := float(k + 1) / n
		var a := Vector2(lerpf(x0, x1, t0), y + vaiven * sin(TAU * vueltas * t0 + fase))
		var b := Vector2(lerpf(x0, x1, t1), y + vaiven * sin(TAU * vueltas * t1 + fase))
		var ga := alto * (0.25 + 0.75 * sin(PI * t0))
		var gb := alto * (0.25 + 0.75 * sin(PI * t1))
		o.cuadro(material, Vector3(a.x, a.y - ga / 2, z), Vector3(b.x, b.y - gb / 2, z), Vector3(b.x, b.y + gb / 2, z), Vector3(a.x, a.y + ga / 2, z))


## Ventana en hexágono con marco; el centro, en el origen de `lugar`.
static func _hexagono(o: Obra, base: Transform3D, radio: float, detalle: bool) -> void:
	o.lugar = base
	var chico := PackedVector2Array()
	var grande := PackedVector2Array()
	for k in 6:
		var u := Vector2.from_angle(PI / 6.0 + k * PI / 3.0)
		chico.append(u * radio)
		grande.append(u * (radio + 0.12))
	if detalle:
		o.extruir("herreria", grande, -0.05, 0.06)
	o.extruir("vidrio", chico, -0.05, 0.08)


## Interior visible de una entrada: piso, fondo oscuro, cortinas, huacales y fruta.
## `x0`..`x1` a lo largo del muro; `y`, el piso; `techo`, bajo la marquesina.
static func _entrada(o: Obra, base: Transform3D, x0: float, x1: float, y: float, techo: float, detalle: bool, semilla: int) -> void:
	o.lugar = base
	o.caja("cantera", Vector3(x0, CIMIENTO, -HONDO), Vector3(x1, y, 0.05))
	o.caja("sombra", Vector3(x0 + 0.05, y, -HONDO), Vector3(x1 - 0.05, techo, -HONDO + 0.06))
	# Al fondo, puestos con mercancía y lámparas encendidas.
	var puestos := roundi((x1 - x0) / 2.2)
	for k in puestos:
		var px := lerpf(x0 + 0.1, x1 - 0.1, float(k) / puestos)
		var pw := (x1 - x0 - 0.2) / puestos
		var tono: String = [ORO, AGUA, SOL, "tela_roja", HOJA][(semilla + k * 2) % 5]
		o.caja(tono, Vector3(px + 0.06, y + 2.05, -HONDO + 0.05), Vector3(px + pw - 0.06, y + 2.45, -HONDO + 0.5))
		o.caja("madera", Vector3(px + 0.06, y, -HONDO + 0.05), Vector3(px + pw - 0.06, y + 0.85, -HONDO + 0.45))
		if detalle:
			for f in 3:
				for q in 4:
					var alto := 0.16 + 0.14 * _azar(q + k * 4, f + semilla)
					var bx := px + 0.12 + q * (pw - 0.24) / 4.0
					o.caja([BARRO, ORO, AGUA, "tela_roja", SOL, MURO][int(_azar(f + k * 3, q + semilla) * 6.0)],
						Vector3(bx, y + 0.85 + f * 0.38, -HONDO + 0.08), Vector3(bx + (pw - 0.24) / 4.0 - 0.04, y + 0.85 + f * 0.38 + alto, -HONDO + 0.32))
			o.caja("farol", Vector3(px + pw * 0.2, y + 2.6, -HONDO + 0.4), Vector3(px + pw * 0.8, y + 2.68, -HONDO + 0.52))
	var n := maxi(2, roundi((x1 - x0) / 4.3))
	for k in n + 1:
		var x := lerpf(x0 + 0.2, x1 - 0.2, float(k) / n)
		o.caja(MURO, Vector3(x - 0.2, y, -0.5), Vector3(x + 0.2, techo, 0.0))
		if k == n:
			continue
		var s := lerpf(x0 + 0.2, x1 - 0.2, float(k + 1) / n)
		# Cortina enrollada, con su cajón.
		o.caja("cortina", Vector3(x + 0.2, techo - 0.55, -0.45), Vector3(s - 0.2, techo, -0.1))
		var paso := k == n / 2  # este vano queda libre para entrar
		if paso or not detalle:
			continue
		for t in 3:
			o.caja("madera", Vector3(x + 0.45, y + 0.35 * t, -1.0 - 0.5 * t), Vector3(s - 0.45, y + 0.35 * (t + 1), -0.5 - 0.5 * t))
			var frutas := int((s - x - 1.0) / 0.32)
			var tono: String = [BARRO, HOJA, ORO, "tela_roja", AGUA][int(_azar(semilla + k, t) * 5.0)]
			for q in frutas:
				if q % 5 == 4:
					tono = [ORO, "tela_roja", HOJA, SOL, BARRO][int(_azar(semilla + q, t + k) * 5.0)]
					continue
				o.tornear(tono, PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.14, 0.1), Vector2(0.0, 0.2)]),
					Vector3(x + 0.62 + q * 0.32, y + 0.35 * (t + 1), -0.75 - 0.5 * t), 5)
		# Manteado de color bajo el cajón.
		o.cuadro([AGUA, "tela_roja", ORO][(semilla + k) % 3], Vector3(x + 0.25, techo - 0.95, 0.35), Vector3(s - 0.25, techo - 0.95, 0.35), Vector3(s - 0.25, techo - 0.5, -0.4), Vector3(x + 0.25, techo - 0.5, -0.4))
		o.cuadro("sombra", Vector3(s - 0.25, techo - 0.97, 0.35), Vector3(x + 0.25, techo - 0.97, 0.35), Vector3(x + 0.25, techo - 0.52, -0.4), Vector3(s - 0.25, techo - 0.52, -0.4))


## Local con cortina metálica cerrada.
static func _cortina(o: Obra, base: Transform3D, x: float, y: float, ancho: float, alto: float, detalle: bool) -> void:
	o.lugar = _en(base, x, y)
	o.caja("cortina", Vector3(-ancho / 2, 0, -0.05), Vector3(ancho / 2, alto, 0.07))
	if detalle:
		for k in int(alto / 0.2):
			o.caja("cortina", Vector3(-ancho / 2, k * 0.2, 0.05), Vector3(ancho / 2, k * 0.2 + 0.04, 0.095))
		o.caja("herreria", Vector3(-ancho / 2 - 0.08, 0, 0), Vector3(-ancho / 2, alto + 0.25, 0.13))
		o.caja("herreria", Vector3(ancho / 2, 0, 0), Vector3(ancho / 2 + 0.08, alto + 0.25, 0.13))
		o.caja("herreria", Vector3(-ancho / 2, alto, 0), Vector3(ancho / 2, alto + 0.25, 0.13))


static func _altamirano(o: Obra, detalle: bool) -> void:
	var base := _muro(SO, SE)
	var largo := SO.distance_to(SE)
	for t: Vector2 in [Vector2(0, 14), Vector2(23, 62), Vector2(71, largo)]:
		_zocalo(o, base, largo, SUELOS[0], SUELOS[1], t.x, t.y)
	_entrada(o, base, 14, 23, 2.35, LOSA_PONIENTE - 0.35, detalle, 3)
	_entrada(o, base, 62, 71, 0.95, LOSA_ORIENTE - 0.25, detalle, 11)
	for x: float in [30.0, 35.5, 41.0]:
		_cortina(o, base, x, lerpf(SUELOS[0], SUELOS[1], x / largo) + 0.1, 3.4, 2.7, detalle)
	for x: float in [50.0, 56.0]:
		_cortina(o, base, x, lerpf(SUELOS[0], SUELOS[1], x / largo) + 0.1, 3.4, 2.5, detalle)
	for k in 13:
		var x := 6.0 + k * 5.9
		_hexagono(o, _en(base, x, 8.1), 0.5, detalle)
		if k % 3 == 1:
			_hexagono(o, _en(base, x + 1.0, 8.1), 0.5, detalle)
	o.lugar = base
	var lejos := 1.0 if detalle else 0.0
	var radio := 0.42 if detalle else 1.1
	var tonos: Array[String] = [AGUA, HOJA, "vidrio"]
	# Cubos que trepan hacia las dos esquinas.
	_cubos(o, 72.0, 90.9, 0.9, LOSA_ORIENTE - 0.3, radio, tonos, func(x: float, y: float) -> float: return clampf(1.75 - absf(x - 83.0) / 9.0 - (y - 0.9) / 9.0, 0.0, 1.0))
	_cubos(o, 0.3, 13.6, 3.5, LOSA_PONIENTE - 0.4, radio, tonos, func(x: float, _y: float) -> float: return clampf(1.4 - x / 11.0, 0.0, 1.0))
	_cubos(o, 0.3, 24.0, 6.4, ALTO - 0.1, radio, tonos, func(x: float, y: float) -> float: return clampf(1.0 - x / 17.0 - (y - 6.4) / 9.0, 0.0, 1.0) if absf(y - 8.1) > 0.9 or fposmod(x - 6.0 + 2.95, 5.9) < 1.6 else 0.0)
	if lejos > 0.0:
		_onda(o, AGUA, 58.0, 89.0, 6.4, 0.5, 0.45, 2.4, 0.4, 0.03, detalle)
		_onda(o, HOJA, 66.0, 90.0, 6.0, 0.32, 0.35, 2.0, 2.0, 0.04, detalle)


static func _lucio(o: Obra, detalle: bool) -> void:
	var base := _muro(SE, NE)
	var largo := SE.distance_to(NE)
	for t: Vector2 in [Vector2(0, 8.35), Vector2(19.4, largo)]:
		_zocalo(o, base, largo, SUELOS[1], SUELOS[2], t.x, t.y)
	_entrada(o, base, 8.4, 19.35, 0.5, LOSA_ORIENTE - 0.25, detalle, 23)
	for x: float in [23.0, 28.0, 33.0]:
		_cortina(o, base, x, lerpf(SUELOS[1], SUELOS[2], x / largo) + 0.1, 3.4, 2.7, detalle)
	for x: float in [11.0, 12.1, 13.2, 24.0, 25.1]:
		_hexagono(o, _en(base, x, 6.6), 0.5, detalle)
	o.lugar = base
	var radio := 0.42 if detalle else 1.1
	var calidos: Array[String] = [SOL, BARRO, ORO]
	_cubos(o, 0.3, 8.0, 0.85, LOSA_ORIENTE - 0.3, radio, calidos, func(x: float, y: float) -> float: return clampf(1.7 - absf(x - 5.0) / 6.0 - (y - 0.8) / 9.0, 0.0, 1.0))
	_cubos(o, 5.0, 31.0, 5.3, 6.1, radio * 0.9, calidos, func(_x: float, _y: float) -> float: return 0.7)
	# Al norte, un amanecer: abanico de rayos sobre franjas de color.
	var c := Vector3(44.5, 3.0, 0.03)
	var rayos := 26 if detalle else 10
	for k in rayos:
		var g0 := PI * k / rayos
		var g1 := PI * (k + 1) / rayos
		var a := _borde(c, g0, 36.0, largo - 0.2, ALTO - 0.15)
		var b := _borde(c, g1, 36.0, largo - 0.2, ALTO - 0.15)
		o.tri([SOL, ORO, "tela_roja", ORO][k % 4], c, a, b)
	var disco := 20 if detalle else 8
	for anillo: Array in [[2.1, BARRO, 0.05], [1.5, ORO, 0.06], [0.9, "tela_roja", 0.07]]:
		for k in disco:
			var g0 := PI * k / disco
			var g1 := PI * (k + 1) / disco
			var d := Vector3(c.x, c.y, anillo[2])
			o.tri(anillo[1], d, d + Vector3(cos(g0), sin(g0), 0) * anillo[0], d + Vector3(cos(g1), sin(g1), 0) * anillo[0])
	_cubos(o, 36.2, largo - 0.2, 1.9, 3.0, minf(radio, 0.36), calidos, func(_x: float, _y: float) -> float: return 1.0, 0.055)


## Punto donde un rayo desde `c` sale del recuadro.
static func _borde(c: Vector3, g: float, x0: float, x1: float, y1: float) -> Vector3:
	var u := Vector2(cos(g), sin(g))
	var t := INF
	if absf(u.x) > 1e-4:
		t = ((x1 if u.x > 0.0 else x0) - c.x) / u.x
	if u.y > 1e-4:
		t = minf(t, (y1 - c.y) / u.y)
	return c + Vector3(u.x, u.y, 0) * t


## Fachada del letrero: a la izquierda, muro verde y celosía; a la derecha, la entrada.
static func _revolucion(o: Obra, detalle: bool) -> void:
	var base := _muro(NO, SO)
	var largo := NO.distance_to(SO)
	const VERDE := 27.0
	_zocalo(o, base, largo, SUELOS[3], SUELOS[0], 0.0, 28.3, 0.3)
	_zocalo(o, base, largo, SUELOS[3], SUELOS[0], 45.95, largo, 0.75)
	_entrada(o, base, 28.4, 45.9, 3.35, LOSA_PONIENTE - 0.35, detalle, 41)
	o.lugar = base
	# Letrero al frente de la marquesina.
	o.caja(AGUA, Vector3(30.0, LOSA_PONIENTE - 0.45, 1.45), Vector3(47.5, LOSA_PONIENTE + 0.95, 1.65))
	o.caja(HOJA, Vector3(30.0, LOSA_PONIENTE + 0.95, 1.4), Vector3(47.5, LOSA_PONIENTE + 1.05, 1.7))
	if detalle:
		o.letrero("farol", "MERCADO JÁUREGUI", Vector3(38.7, LOSA_PONIENTE + 0.25, 1.68), 0.85, 0.08)
	# Celosía de barro vidriado sobre fondo oscuro.
	o.caja("sombra", Vector3(0.4, 5.6, 0.0), Vector3(VERDE, 7.3, 0.03))
	if detalle:
		for k in 80:
			var x := lerpf(0.4, VERDE - 0.12, k / 79.0)
			o.caja(AGUA, Vector3(x, 5.6, 0.02), Vector3(x + 0.12, 7.3, 0.12))
		for k in 6:
			o.caja(AGUA, Vector3(0.4, 5.6 + k * 0.316, 0.02), Vector3(VERDE, 5.72 + k * 0.316, 0.11))
	else:
		for k in 5:
			o.caja(AGUA, Vector3(0.4, 5.6 + k * 0.38, 0.02), Vector3(VERDE, 5.78 + k * 0.38, 0.11))
	# Árbol pintado a media celosía.
	o.extruir(BARRO, PackedVector2Array([Vector2(18.6, 5.2), Vector2(20.4, 5.2), Vector2(19.8, 6.2), Vector2(21.6, 7.25), Vector2(20.9, 7.3), Vector2(19.6, 6.7), Vector2(19.3, 7.3), Vector2(18.9, 7.3), Vector2(19.0, 6.6), Vector2(17.3, 7.3), Vector2(16.8, 7.1), Vector2(18.9, 6.1)]), 0.0, 0.15)
	# Hexágonos grandes abajo.
	var radio := 0.55 if detalle else 0.6
	var franja: Array[String] = [ORO, AGUA, HOJA]
	_cubos(o, 0.2, VERDE + 1.2, 3.9, 5.6, radio, franja, func(x: float, y: float) -> float: return 1.0 if y - radio > lerpf(SUELOS[3], SUELOS[0], x / largo) - 0.4 else 0.0)
	# Muro verde: macetones de follaje de distinto grueso.
	o.caja("madera", Vector3(0.2, 7.35, 0.0), Vector3(VERDE, ALTO - 0.05, 0.06))
	var columnas := 60 if detalle else 14
	var filas := 5 if detalle else 2
	for c in columnas:
		for f in filas:
			var w := (VERDE - 0.4) / columnas
			var h := (ALTO - 7.5) / filas
			var x := 0.3 + c * w
			var y := 7.4 + f * h
			var g := 0.1 + 0.28 * _azar(c, f)
			var p := Vector3(x + w * (0.3 + 0.4 * _azar(f, c)), y + h * 0.35, g + 0.06)
			var hojas: String = HOJA if _azar(c + 5, f) < 0.72 else ("muro_verde" if _azar(c, f + 9) < 0.7 else "madera")
			var q: Array[Vector3] = [Vector3(x, y - h * 0.15, 0.06), Vector3(x + w, y - h * 0.15, 0.06), Vector3(x + w, y + h, 0.06), Vector3(x, y + h, 0.06)]
			for k in 4:
				o.tri(hojas, q[k], q[(k + 1) % 4], p)
	# Olas cálidas arriba de la entrada.
	_onda(o, SOL, 27.5, 50.0, 8.6, 1.3, 0.35, 1.5, 0.0, 0.02, detalle)
	_onda(o, ORO, 28.0, 49.5, 8.3, 0.7, 0.5, 2.0, 1.4, 0.035, detalle)
	_onda(o, AGUA, 29.0, 49.8, 8.9, 0.45, 0.45, 2.5, 3.0, 0.05, detalle)
	_onda(o, BARRO, 30.0, 48.0, 7.9, 0.4, 0.3, 3.0, 0.7, 0.065, detalle)


static func _tamborrel(o: Obra, detalle: bool) -> void:
	var base := _muro(NE, NO)
	var largo := NE.distance_to(NO)
	_zocalo(o, base, largo, SUELOS[2], SUELOS[3], 0.0, largo)
	o.lugar = base
	o.caja(ORO, Vector3(0.0, 7.6, 0.0), Vector3(largo, 8.6, 0.03))
	for k in 15:
		var x := 5.0 + k * 6.0
		_cortina(o, base, x, lerpf(SUELOS[2], SUELOS[3], x / largo) + 0.1, 4.0, 2.7, detalle)
	if detalle:
		o.lugar = base
		_onda(o, SOL, 2.0, 46.0, 8.1, 0.5, 0.2, 5.0, 0.0, 0.045, true)
		_onda(o, BARRO, 48.0, 92.0, 8.1, 0.5, 0.2, 5.0, 1.0, 0.045, true)


## Sol en espiral que dobla la esquina de Altamirano y Lucio.
static func _sol(o: Obra, detalle: bool) -> void:
	var largo := SO.distance_to(SE)
	var lados := [[_muro(SO, SE), largo, -1.0], [_muro(SE, NE), 0.0, 1.0]]
	var pasos := 14 if detalle else 5
	for dato: Array in lados:
		o.lugar = dato[0]
		var c := Vector3(dato[1], 7.35, 0)
		var s: float = dato[2]
		# Anillos, del grande al chico.
		for anillo: Array in [[2.15, SOL, 0.03], [1.62, MURO, 0.04], [1.35, SOL, 0.05], [0.85, AGUA, 0.06], [0.5, ORO, 0.07]]:
			for k in pasos:
				var g0 := -PI / 2.0 + PI * k / pasos
				var g1 := -PI / 2.0 + PI * (k + 1) / pasos
				var d := c + Vector3(0, 0, anillo[2])
				_cara(o, anillo[1], d, d + Vector3(s * cos(g0), sin(g0), 0) * anillo[0], d + Vector3(s * cos(g1), sin(g1), 0) * anillo[0], s)
		if not detalle:
			continue
		# Rayos y flecos de agua alrededor.
		for k in 9:
			var g := -PI / 2.0 + PI * (k + 0.5) / 9.0
			var u := Vector3(s * cos(g), sin(g), 0)
			var v := Vector3(-s * sin(g), cos(g), 0)
			var d := c + Vector3(0, 0, 0.055)
			_cara(o, BARRO, d + u * 1.68 - v * 0.14, d + u * 1.68 + v * 0.14, d + u * 2.1, s)
			var fuera := d + u * 2.2
			fuera.y = clampf(fuera.y, 5.3, ALTO - 0.1)
			var punta := c + u * (3.4 + 0.8 * _azar(k, 3)) + Vector3(0, 0, 0.055)
			punta.y = clampf(punta.y, 5.2, ALTO - 0.05)
			_cara(o, AGUA if k % 2 else HOJA, fuera - v * 0.3, punta, fuera + v * 0.3, s)


## Triángulo visible desde la calle sin importar en qué lado de la esquina va.
static func _cara(o: Obra, material: String, a: Vector3, b: Vector3, c: Vector3, _s: float) -> void:
	if (b - a).cross(c - a).z >= 0.0:
		o.tri(material, a, b, c)
	else:
		o.tri(material, a, c, b)


static func _azotea(o: Obra, detalle: bool) -> void:
	o.lugar = Transform3D.IDENTITY
	if not detalle:
		return
	for k in 6:
		var x := 9.0 + k * 14.5
		var z := -(16.0 + 20.0 * _azar(k, 1))
		o.caja("cantera", Vector3(x - 0.7, ALTO - 0.7, z - 0.7), Vector3(x + 0.7, ALTO - 0.45, z + 0.7))
		o.tornear("tinaco", PackedVector2Array([Vector2(0.55, ALTO - 0.45), Vector2(0.58, ALTO + 0.5), Vector2(0.35, ALTO + 0.75), Vector2(0.2, ALTO + 0.8), Vector2(0.0, ALTO + 0.8)]), Vector3(x, 0, z), 10)
