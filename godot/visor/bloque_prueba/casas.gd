extends RefCounted
## Casas sencillas del centro: muros encalados, zócalo de color, teja y azoteas.

const Constructor := preload("res://visor/bloque_prueba/constructor.gd")

const PINTURAS: Array[Color] = [
	Color(0.90, 0.88, 0.82), Color(0.93, 0.91, 0.87), Color(0.86, 0.76, 0.58),
	Color(0.80, 0.60, 0.40), Color(0.72, 0.42, 0.32), Color(0.62, 0.70, 0.66),
	Color(0.88, 0.80, 0.64), Color(0.66, 0.72, 0.78), Color(0.85, 0.66, 0.58),
]
const MOLDURA := Color(0.88, 0.86, 0.80)
const PISO := 3.3
const HUNDIDO := 0.2

var _c: Constructor
var _azar: RandomNumberGenerator
# Marco local de la casa: `_o` esquina al frente, `_a` a lo largo, `_n` hacia la calle.
var _o: Vector3
var _a: Vector3
var _n: Vector3


func _init(constructor: Constructor, azar: RandomNumberGenerator) -> void:
	_c = constructor
	_azar = azar


## `base` es el punto más bajo del suelo y `nivel` el de la banqueta más alta.
func casa(frente: Vector2, a: Vector2, n: Vector2, ancho: float, fondo: float, base: float, nivel: float,
		esquina_inicio := false, esquina_fin := false) -> void:
	_o = Vector3(frente.x, nivel, frente.y)
	_a = Vector3(a.x, 0, a.y)
	_n = Vector3(n.x, 0, n.y)
	var pisos := 1 if _azar.randf() < 0.42 else (2 if _azar.randf() < 0.8 else 3)
	var alto := pisos * PISO + 0.35
	var hondo := base - nivel - 0.3
	var pintura: Color = PINTURAS[_azar.randi() % PINTURAS.size()]
	pintura.a = _azar.randf()  # el shader lo usa para elegir zócalo y manchas
	var con_teja := pisos < 3 and _azar.randf() < 0.68

	_fachada(ancho, pisos, hondo, alto, pintura, true)
	# Atrás y costados: muros lisos, salvo en las esquinas.
	_muro(Vector2(ancho, fondo), Vector2(0, fondo), hondo, alto, -_n, pintura)
	_costado(esquina_inicio, _p(0, 0, fondo), _n, -_a, fondo, pisos, hondo, alto, pintura)
	_costado(esquina_fin, _p(ancho, 0, 0), -_n, _a, fondo, pisos, hondo, alto, pintura)
	if con_teja:
		_techo_teja(ancho, fondo, alto, pintura)
	else:
		_azotea(ancho, fondo, alto, pintura)


func _costado(da_a_calle: bool, o: Vector3, a: Vector3, n: Vector3, largo: float, pisos: int,
		hondo: float, alto: float, color: Color) -> void:
	var marco := [_o, _a, _n]
	_o = o
	_a = a
	_n = n
	if da_a_calle:
		_fachada(largo, pisos, hondo, alto, color, false)
	else:
		_muro(Vector2.ZERO, Vector2(largo, 0), hondo, alto, _n, color)
	_o = marco[0]
	_a = marco[1]
	_n = marco[2]


func _p(u: float, y: float, w: float) -> Vector3:
	return _o + _a * u + Vector3.UP * y - _n * w


func _muro(desde: Vector2, hasta: Vector2, abajo: float, arriba: float, normal: Vector3, color: Color) -> void:
	var largo := desde.distance_to(hasta)
	_c.cara("muro", _p(desde.x, abajo, desde.y), _p(hasta.x, abajo, hasta.y),
			_p(hasta.x, arriba, hasta.y), _p(desde.x, arriba, desde.y), normal, color,
			Rect2(0, abajo, largo, arriba - abajo))


func _pano(u0: float, u1: float, y0: float, y1: float, color: Color) -> void:
	if u1 - u0 > 0.01 and y1 - y0 > 0.01:
		_c.cara("muro", _p(u0, y0, 0), _p(u1, y0, 0), _p(u1, y1, 0), _p(u0, y1, 0), _n, color,
				Rect2(u0, y0, u1 - u0, y1 - y0))


func _fachada(ancho: float, pisos: int, hondo: float, alto: float, color: Color, con_puerta: bool) -> void:
	var vanos := maxi(2, roundi(ancho / 2.9))
	var paso := ancho / vanos
	var puerta := _azar.randi() % vanos if con_puerta else -1
	_pano(0, ancho, hondo, 0, color)
	for piso in pisos:
		var y := piso * PISO
		var tope := alto if piso == pisos - 1 else y + PISO
		var balcones := piso > 0 and _azar.randf() < 0.55
		for v in vanos:
			var u := v * paso
			var es_puerta := piso == 0 and v == puerta
			var medio := 0.62 if es_puerta else 0.52
			var abajo := y + (0.02 if es_puerta else (0.12 if balcones else 0.85))
			var arriba := y + (2.55 if es_puerta else 2.45)
			var i := u + paso / 2.0 - medio
			var d := u + paso / 2.0 + medio
			_pano(u, i, y, tope, color)
			_pano(d, u + paso, y, tope, color)
			_pano(i, d, y, abajo, color)
			_pano(i, d, arriba, tope, color)
			_vano(i, d, abajo, arriba, es_puerta, color)
			if balcones:
				_balcon(i - 0.25, d + 0.25, y + 0.02)
	# Cornisa corrida al tope del muro.
	_c.caja("liso", _p(0, alto - 0.2, 0), _a * ancho, Vector3.UP * 0.2, _n * 0.14, MOLDURA)


func _vano(i: float, d: float, y0: float, y1: float, es_puerta: bool, color: Color) -> void:
	var capa := "madera" if es_puerta else "vidrio"
	var h := HUNDIDO
	_c.cara(capa, _p(i, y0, h), _p(d, y0, h), _p(d, y1, h), _p(i, y1, h), _n,
			Color(_azar.randf(), _azar.randf(), 0, 1))
	_c.cara("muro", _p(i, y0, 0), _p(i, y0, h), _p(i, y1, h), _p(i, y1, 0), _a, color, Rect2(i, y0, h, y1 - y0))
	_c.cara("muro", _p(d, y0, 0), _p(d, y0, h), _p(d, y1, h), _p(d, y1, 0), -_a, color, Rect2(d, y0, h, y1 - y0))
	_c.cara("muro", _p(i, y1, 0), _p(d, y1, 0), _p(d, y1, h), _p(i, y1, h), Vector3.DOWN, color, Rect2(i, y1, d - i, h))
	_c.cara("liso", _p(i, y0, 0), _p(d, y0, 0), _p(d, y0, h), _p(i, y0, h), Vector3.UP, MOLDURA)
	# Moldura: jambas, dintel y repisa.
	_c.caja("liso", _p(i - 0.13, y0, 0), _a * 0.13, Vector3.UP * (y1 - y0), _n * 0.05, MOLDURA)
	_c.caja("liso", _p(d, y0, 0), _a * 0.13, Vector3.UP * (y1 - y0), _n * 0.05, MOLDURA)
	_c.caja("liso", _p(i - 0.2, y1, 0), _a * (d - i + 0.4), Vector3.UP * 0.18, _n * 0.08, MOLDURA)
	if not es_puerta:
		_c.caja("liso", _p(i - 0.18, y0 - 0.1, 0), _a * (d - i + 0.36), Vector3.UP * 0.1, _n * 0.11, MOLDURA)


func _balcon(i: float, d: float, y: float) -> void:
	const SALE := 0.55
	const NEGRO := Color(0.05, 0.05, 0.055)
	_c.caja("liso", _p(i, y - 0.1, 0), _a * (d - i), Vector3.UP * 0.12, _n * SALE, MOLDURA)
	_c.caja("hierro", _p(i, y + 0.92, -SALE + 0.05), _a * (d - i), Vector3.UP * 0.04, _n * 0.04, NEGRO)
	var barras := int((d - i) / 0.14)
	for b in barras + 1:
		_c.caja("hierro", _p(i + (d - i - 0.02) * b / barras, y + 0.02, -SALE + 0.06),
				_a * 0.018, Vector3.UP * 0.9, _n * 0.018, NEGRO)


func _techo_teja(ancho: float, fondo: float, alto: float, color: Color) -> void:
	const VUELO := 0.55
	const PENDIENTE := 0.42
	var medio := fondo / 2.0
	var cumbre := alto + medio * PENDIENTE
	var alero := alto - VUELO * PENDIENTE
	for lado in [-1.0, 1.0]:
		var w: float = -VUELO if lado < 0.0 else fondo + VUELO
		var hacia: Vector3 = _n * -lado
		var normal := (Vector3.UP + hacia * PENDIENTE).normalized()
		var largo := Vector2(medio + VUELO, cumbre - alero).length()
		_c.cara("teja", _p(0, alero + 0.12, w), _p(ancho, alero + 0.12, w),
				_p(ancho, cumbre + 0.12, medio), _p(0, cumbre + 0.12, medio), normal, color, Rect2(0, 0, ancho, largo))
		_c.cara("madera", _p(0, alero, w), _p(ancho, alero, w), _p(ancho, cumbre, medio), _p(0, cumbre, medio),
				-normal, Color(0.3, 0.3, 0, 1), Rect2(0, 0, ancho, largo))
		_c.cara("teja", _p(0, alero, w), _p(ancho, alero, w), _p(ancho, alero + 0.12, w), _p(0, alero + 0.12, w),
				hacia, color, Rect2(0, 0, ancho, 0.12))
		# Canto de los costados, para que no se vea el hueco entre teja y viga.
		for u in [0.0, ancho]:
			_c.cara("teja", _p(u, alero, w), _p(u, cumbre, medio), _p(u, cumbre + 0.12, medio), _p(u, alero + 0.12, w),
					-_a if u == 0.0 else _a, color, Rect2(0, 0, largo, 0.12))
	for u in [0.0, ancho]:
		var normal: Vector3 = -_a if u == 0.0 else _a
		_c.triangulo("muro", _p(u, alto, 0), _p(u, alto, fondo), _p(u, cumbre, medio), normal, color,
				Vector2(0, alto), Vector2(fondo, alto), Vector2(medio, cumbre))
	# Caballete.
	_c.caja("teja", _p(0, cumbre + 0.05, medio + 0.11), _a * ancho, Vector3.UP * 0.16, _n * 0.22, color)


func _azotea(ancho: float, fondo: float, alto: float, color: Color) -> void:
	const PRETIL := 0.75
	const GROSOR := 0.18
	_c.cara("azotea", _p(0, alto, 0), _p(ancho, alto, 0), _p(ancho, alto, fondo), _p(0, alto, fondo),
			Vector3.UP, color, Rect2(0, 0, ancho, fondo))
	_c.caja("muro", _p(0, alto, GROSOR), _a * ancho, Vector3.UP * PRETIL, _n * GROSOR, color)
	_c.caja("muro", _p(0, alto, fondo), _a * ancho, Vector3.UP * PRETIL, _n * GROSOR, color)
	_c.caja("muro", _p(0, alto, fondo), _a * GROSOR, Vector3.UP * PRETIL, _n * fondo, color)
	_c.caja("muro", _p(ancho - GROSOR, alto, fondo), _a * GROSOR, Vector3.UP * PRETIL, _n * fondo, color)
	# Tinaco sobre su base.
	var u := _azar.randf_range(1.5, ancho - 1.5)
	var w := _azar.randf_range(fondo * 0.5, fondo - 1.5)
	_c.caja("liso", _p(u - 0.6, alto, w + 0.6), _a * 1.2, Vector3.UP * 0.8, _n * 1.2, Color(0.5, 0.49, 0.46))
	_cilindro(_p(u, alto + 0.8, w), 0.52, 1.25, Color(0.035, 0.035, 0.04))


func _cilindro(centro: Vector3, radio: float, alto: float, color: Color) -> void:
	const LADOS := 14
	var arriba := centro + Vector3.UP * alto
	var punta := arriba + Vector3.UP * 0.22
	for k in LADOS:
		var r0 := Vector3(cos(TAU * k / LADOS), 0, sin(TAU * k / LADOS))
		var r1 := Vector3(cos(TAU * (k + 1) / LADOS), 0, sin(TAU * (k + 1) / LADOS))
		var medio := (r0 + r1).normalized()
		_c.cara("hierro", centro + r0 * radio, centro + r1 * radio, arriba + r1 * radio, arriba + r0 * radio, medio, color)
		_c.triangulo("hierro", arriba + r0 * radio, arriba + r1 * radio, punta, (medio + Vector3.UP * 2.0).normalized(),
				color, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE)
