extends RefCounted
## Antigua Comisión Geográfica Exploradora, en Xalapa (en los mapas, «Hacienda
## del Estado»): casa de dos plantas en esquina, con la puerta en el chaflán.
##
## La planta viene de la huella de OpenStreetMap; suelo, techos y patio, del LiDAR
## de INEGI. Las fachadas se modelaron viendo fotografías de Wikimedia Commons, con
## medidas estimadas. Son supuestos: el número de ventanas, los muros del patio y
## los del sur y el poniente, que no salen en las fotos. No tiene interior.

const Obra := preload("res://landmarks/comun.gd")

# Centro del chaflán, al nivel de la banqueta. Mira al noreste.
const ESTE := 717983.45
const NORTE := 2160807.67
const ALTURA := 1409.2
const ROTACION_Y := 2.4016
const REEMPLAZA: Array[String] = ["way/145619656"]

const BLANCO := "moldura_blanca"
const PERLA := "moldura_perla"
const GRIS := "moldura_gris"
const MADERA := "caoba"
const REJA := "herreria"

const CIMIENTO := -4.0
const DADO := 1.25
const PISO := 5.1           # losa de los balcones
const ANTEPECHO := 5.9
const FRISO := 8.95
const TECHO := 9.9
const CHAFLAN := 2.9        # medio ancho
# Esquinas de la huella en (x, fondo): cruce de las fachadas, poniente, sur y oriente.
const CRUCE := Vector2(0.0, -2.77)
const PONIENTE := Vector2(33.52, 29.32)
const SUR := Vector2(0.31, 66.3)
const ORIENTE := Vector2(-35.14, 30.81)
## Suelo al pie de cada fachada, de izquierda a derecha y en tramos iguales (LiDAR).
const SUELO_ORIENTE: Array[float] = [-2.11, -1.69, -1.4, -1.08, -0.78, -0.53, -0.4, -0.32, -0.2]
const SUELO_NORTE: Array[float] = [0.16, 0.4, 0.5, 0.53, 0.64, 0.79, 0.95, 1.12, 1.39]
# Límites del patio, en fracción de cada lado.
const PATIO0 := 0.25
const PATIO1 := 0.77


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "ComisionGeografica"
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
	_cuerpo(o)
	_fachada(o, ORIENTE, Vector2(-CHAFLAN, 0), 10, false, detalle)
	_fachada(o, Vector2(CHAFLAN, 0), PONIENTE, 10, true, detalle)
	_banqueta(o)
	_portal(o, detalle)
	_remate(o, detalle)
	_patio(o, detalle)
	return o


## Punto de la planta: `u` hacia el poniente y `v` hacia el sur.
static func _punto(u: float, v: float) -> Vector2:
	return CRUCE.lerp(PONIENTE, u).lerp(ORIENTE.lerp(SUR, u), v)


## Pone el plano de trabajo sobre el muro que va de `a` a `b`, visto de frente.
static func _plano(o: Obra, a: Vector2, b: Vector2) -> float:
	o.lugar = Transform3D(Basis(Vector3.UP, atan2(b.y - a.y, b.x - a.x)), Vector3(a.x, 0, -a.y))
	return a.distance_to(b)


static func _mover(marco: Transform3D, x: float, y := 0.0) -> Transform3D:
	return marco * Transform3D(Basis.IDENTITY, Vector3(x, y, 0))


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


## Espiral que se cierra hacia el centro.
static func _voluta(centro: Vector2, radio: float, g0: float, vueltas: float, pasos: int) -> PackedVector2Array:
	var linea := PackedVector2Array()
	for k in pasos + 1:
		var u := float(k) / pasos
		linea.append(centro + Vector2.from_angle(g0 + TAU * vueltas * u) * radio * (1.0 - 0.75 * u))
	return linea


static func _disco(o: Obra, material: String, p: Vector3, radio: float, grueso: float, lados: int) -> void:
	var antes := o.lugar
	o.lugar = antes * Transform3D(Obra.DE_FRENTE, p)
	o.tornear(material, PackedVector2Array([Vector2(radio, 0.0), Vector2(radio, grueso), Vector2(0.0, grueso)]), Vector3.ZERO, lados, false)
	o.lugar = antes


static func _tablero(o: Obra, material: String, x0: float, y0: float, x1: float, y1: float, z: float, t := 0.05) -> void:
	for m: Array in [[x0, y0, x0 + t, y1], [x1 - t, y0, x1, y1], [x0 + t, y0, x1 - t, y0 + t], [x0 + t, y1 - t, x1 - t, y1]]:
		o.caja(material, Vector3(m[0], m[1], z - 0.05), Vector3(m[2], m[3], z + 0.04))


static func _cuerpo(o: Obra) -> void:
	var frente := PackedVector2Array([Vector2(-CHAFLAN, 0), Vector2(CHAFLAN, 0), PONIENTE, _punto(1, PATIO0), _punto(PATIO0, PATIO0), _punto(PATIO0, 1), ORIENTE])
	var fondo := PackedVector2Array([_punto(1, PATIO0), SUR, _punto(PATIO0, 1), _punto(PATIO0, PATIO1), _punto(PATIO1, PATIO1), _punto(PATIO1, PATIO0)])
	for planta: PackedVector2Array in [frente, fondo]:
		o.levantar(BLANCO, planta, CIMIENTO, TECHO - 0.1)
		o.levantar("azotea", planta, TECHO - 0.1, TECHO)
	# Pretiles sencillos hacia los vecinos y el patio.
	for t: Array in [[PONIENTE, SUR], [SUR, ORIENTE], [_punto(PATIO0, PATIO0), _punto(PATIO1, PATIO0)], [_punto(PATIO1, PATIO0), _punto(PATIO1, PATIO1)],
		[_punto(PATIO1, PATIO1), _punto(PATIO0, PATIO1)], [_punto(PATIO0, PATIO1), _punto(PATIO0, PATIO0)]]:
		o.barra(BLANCO, Vector3(t[0].x, TECHO - 0.1, -t[0].y), Vector3(t[1].x, TECHO - 0.1, -t[1].y), 0.25, 0.75)


## Fajas que ciñen el edificio: dado, cornisas y pretil.
static func _fajas(o: Obra, x0: float, x1: float, detalle: bool) -> void:
	for f: Array in [[4.72, 4.84, 0.1], [4.84, 4.98, 0.2], [4.98, PISO, 0.32], [ANTEPECHO - 0.1, ANTEPECHO, 0.1], [FRISO - 0.12, FRISO, 0.1],
		[9.32, 9.44, 0.14], [9.44, 9.6, 0.3], [9.6, 9.76, 0.46], [9.76, TECHO + 0.02, 0.56]]:
		o.caja(PERLA, Vector3(x0, f[0], -0.05), Vector3(x1, f[1], f[2]))
	if not detalle:
		o.caja(PERLA, Vector3(x0, TECHO, 0.05), Vector3(x1, TECHO + 0.9, 0.3))


static func _suelo(alturas: Array[float], u: float) -> float:
	var k := clampf(u, 0.0, 1.0) * (alturas.size() - 1)
	var i := mini(int(k), alturas.size() - 2)
	return lerpf(alturas[i], alturas[i + 1], k - i)


## Piso entre los muros y la banqueta de la calle, que baja con ella.
static func _banqueta(o: Obra) -> void:
	for lado: Array in [[ORIENTE, Vector2(-CHAFLAN, 0), SUELO_ORIENTE, 0.9], [Vector2(CHAFLAN, 0), PONIENTE, SUELO_NORTE, 2.2]]:
		var alturas: Array[float] = lado[2]
		var paso := _plano(o, lado[0], lado[1]) / (alturas.size() - 1)
		for k in alturas.size() - 1:
			o.extruir("placa_concreto", PackedVector2Array([Vector2(k * paso, CIMIENTO), Vector2((k + 1) * paso, CIMIENTO), Vector2((k + 1) * paso, alturas[k + 1] + 0.08), Vector2(k * paso, alturas[k] + 0.08)]), 0.0, lado[3])
	o.lugar = Transform3D.IDENTITY
	# Frente al chaflán, hasta donde se cruzarían los dos muros.
	var frente := PackedVector2Array([Vector2(-CHAFLAN - 0.6, CIMIENTO), Vector2(CHAFLAN + 1.2, CIMIENTO), Vector2(CHAFLAN + 1.2, 0.28), Vector2(0.0, 0.05), Vector2(-CHAFLAN - 0.6, -0.14)])
	o.extruir("placa_concreto", frente, 0.0, 1.3)
	for k in range(2, 5):
		frente[k] -= Vector2(0, 0.01)
	frente[0].x = -1.6
	frente[1].x = 4.0
	frente[2] = Vector2(4.0, 0.26)
	frente[4] = Vector2(-1.6, -0.06)
	o.extruir("placa_concreto", frente, 1.2, 3.3)


static func _fachada(o: Obra, a: Vector2, b: Vector2, n: int, chaflan_antes: bool, detalle: bool) -> void:
	var largo := _plano(o, a, b)
	var marco := o.lugar
	_fajas(o, 0.0, largo, detalle)
	# Junto al chaflán hay un paño liso; del otro lado empiezan las ventanas.
	var x0 := 2.7 if chaflan_antes else 0.35
	var x1 := largo - (0.35 if chaflan_antes else 2.7)
	var paso := (x1 - x0) / n
	o.caja(GRIS, Vector3(0, CIMIENTO, -0.05), Vector3(largo, 0.25, 0.1))
	o.caja(GRIS, Vector3(0, 0.25, -0.05), Vector3(largo, 0.35, 0.15))
	var tramos: Array[Vector2] = []
	var x := 0.0
	for k in n:
		var c := x0 + (k + 0.5) * paso
		tramos.append(Vector2(x, c - 0.72))
		x = c + 0.72
	tramos.append(Vector2(x, largo))
	for t in tramos:
		o.caja(GRIS, Vector3(t.x, 0.35, -0.05), Vector3(t.y, DADO, 0.06))
	if detalle:
		for t in tramos:
			_sillares(o, t.x, t.y)
		_friso(o, 0.1, largo - 0.1)
	for k in n + 1:
		o.lugar = _mover(marco, x0 + k * paso)
		_pilastra(o, detalle)
	o.lugar = _mover(marco, 0.3 if chaflan_antes else largo - 0.3)
	_pilastra(o, detalle)
	for k in n:
		o.lugar = _mover(marco, x0 + (k + 0.5) * paso)
		_ventana_baja(o, detalle, maxf(0.35, _suelo(SUELO_NORTE, (x0 + (k + 0.5) * paso) / largo) + 0.25) if chaflan_antes else 0.35)
		_ventana_alta(o, detalle)
	if detalle:
		o.lugar = marco
		for k in n:
			var p := x0 + k * paso
			o.balaustrada(PERLA, p + 0.2, p + paso - 0.2, TECHO, 0.18, 0.85, 0.7)
			# Tableros del antepecho, a los lados del balcón.
			for t: Array in [[p + 0.32, p + paso / 2.0 - 0.95], [p + paso / 2.0 + 0.95, p + paso - 0.32]]:
				_tablero(o, PERLA, t[0], PISO + 0.14, t[1], ANTEPECHO - 0.18, 0.0)
		var liso := Vector2(0.5, 2.5) if chaflan_antes else Vector2(largo - 2.5, largo - 0.5)
		_tablero(o, PERLA, liso.x, PISO + 0.14, liso.y, ANTEPECHO - 0.18, 0.0)
		o.balaustrada(PERLA, liso.x, liso.y, TECHO, 0.18, 0.85, 0.7)
	o.lugar = Transform3D.IDENTITY


## Hiladas de almohadillado entre dos vanos.
static func _sillares(o: Obra, x0: float, x1: float) -> void:
	for piso: Array in [[DADO + 0.03, 4.72, 6], [ANTEPECHO + 0.03, FRISO - 0.12, 6]]:
		var alto: float = (piso[1] - piso[0]) / piso[2]
		for k: int in piso[2]:
			var y: float = piso[0] + k * alto
			o.caja(BLANCO, Vector3(x0, y, -0.02), Vector3(x1, y + alto - 0.045, 0.04))


static func _friso(o: Obra, x0: float, x1: float) -> void:
	var n := roundi((x1 - x0) / 0.7)
	var linea := PackedVector2Array()
	for k in n * 2 + 1:
		linea.append(Vector2(lerpf(x0, x1, k / (n * 2.0)), 9.13 + 0.1 * sin(PI * k / 2.0)))
	_cinta(o, PERLA, linea, 0.06, -0.02, 0.05)
	n = roundi((x1 - x0) / 0.6)
	for k in n:
		var x := lerpf(x0, x1, (k + 0.5) / n)
		o.caja(PERLA, Vector3(x - 0.09, 9.46, 0.25), Vector3(x + 0.09, 9.59, 0.42))


static func _pilastra(o: Obra, detalle: bool) -> void:
	o.caja(GRIS, Vector3(-0.27, CIMIENTO, -0.05), Vector3(0.27, DADO, 0.18))
	o.caja(PERLA, Vector3(-0.18, DADO, -0.05), Vector3(0.18, 4.4, 0.09))
	o.caja(PERLA, Vector3(-0.27, 4.4, -0.05), Vector3(0.27, 4.72, 0.18))
	o.caja(PERLA, Vector3(-0.27, PISO, -0.05), Vector3(0.27, ANTEPECHO, 0.17))
	o.caja(PERLA, Vector3(-0.16, ANTEPECHO, -0.05), Vector3(0.16, 8.5, 0.08))
	o.caja(PERLA, Vector3(-0.26, 8.5, -0.05), Vector3(0.26, 8.83, 0.17))
	if not detalle:
		return
	for k in 7:
		var y := 1.36 + k * 0.425
		o.caja(PERLA, Vector3(-0.22, y, 0.0), Vector3(0.22, y + 0.27, 0.14))
	for k in 5:
		var y := 6.02 + k * 0.5
		o.caja(PERLA, Vector3(-0.21, y, 0.0), Vector3(0.21, y + 0.28, 0.12))
		for u: float in [-0.1, 0.1]:
			o.caja(PERLA, Vector3(u - 0.05, y + 0.05, 0.1), Vector3(u + 0.05, y + 0.23, 0.155))
	# Dado del pretil.
	o.caja(PERLA, Vector3(-0.2, TECHO, 0.0), Vector3(0.2, TECHO + 0.95, 0.36))
	o.caja(PERLA, Vector3(-0.25, TECHO + 0.88, -0.05), Vector3(0.25, TECHO + 1.0, 0.41))


static func _ventana_baja(o: Obra, detalle: bool, pie: float) -> void:
	o.caja("vidrio", Vector3(-0.55, pie + 0.1, -0.1), Vector3(0.55, 4.1, 0.015))
	if not detalle:
		return
	for lado: float in [-1.0, 1.0]:
		o.caja(BLANCO, Vector3(lado * 0.63 - 0.09, pie, -0.05), Vector3(lado * 0.63 + 0.09, 4.2, 0.12))
		o.extruir(PERLA, PackedVector2Array([Vector2(lado * 0.63 - 0.07, 4.2), Vector2(lado * 0.63 + 0.07, 4.2), Vector2(lado * 0.63 + 0.11, 4.6), Vector2(lado * 0.63 - 0.11, 4.6)]), -0.05, 0.22)
	o.caja(BLANCO, Vector3(-0.54, 4.08, -0.05), Vector3(0.54, 4.3, 0.12))
	o.caja(PERLA, Vector3(-0.8, 4.6, -0.05), Vector3(0.8, 4.72, 0.28))
	o.caja(PERLA, Vector3(-0.72, pie, -0.05), Vector3(0.72, pie + 0.1, 0.18))
	for m: Array in [[-0.54, pie + 0.1, -0.46, 4.08], [0.46, pie + 0.1, 0.54, 4.08], [-0.05, pie + 0.1, 0.05, 4.08], [-0.46, pie + 0.1, 0.46, pie + 0.85], [-0.46, 3.2, 0.46, 3.3]]:
		o.caja(MADERA, Vector3(m[0], m[1], 0.0), Vector3(m[2], m[3], 0.04))
	for k in 7:
		var x := -0.48 + k * 0.16
		o.caja(REJA, Vector3(x - 0.01, pie + 0.1, 0.08), Vector3(x + 0.01, 4.08, 0.1))
	for y: float in [pie + 0.25, 2.4, 3.3, 3.95]:
		o.caja(REJA, Vector3(-0.54, y, 0.075), Vector3(0.54, y + 0.03, 0.105))
	for lado: float in [-1.0, 1.0]:
		_cinta(o, REJA, _voluta(Vector2(lado * 0.24, 1.95), 0.2, PI / 2.0, lado * 1.0, 5), 0.02, 0.1, 0.12)


## Puerta de balcón con su copete.
static func _ventana_alta(o: Obra, detalle: bool, alto := 2.75, medio := 0.55) -> void:
	var y1 := PISO + alto
	o.caja("vidrio", Vector3(-medio, PISO, -0.1), Vector3(medio, y1, 0.015))
	o.caja(PERLA, Vector3(-medio - 0.35, y1 + 0.3, -0.05), Vector3(medio + 0.35, y1 + 0.42, 0.26))
	if not detalle:
		return
	for lado: float in [-1.0, 1.0]:
		var x := lado * (medio + 0.08)
		o.caja(BLANCO, Vector3(x - 0.09, PISO, -0.05), Vector3(x + 0.09, y1 + 0.1, 0.11))
		# Ménsula alargada con hoja y flor.
		x = lado * (medio + 0.24)
		o.caja(PERLA, Vector3(x - 0.07, y1 - 0.75, -0.05), Vector3(x + 0.07, y1 + 0.3, 0.14))
		o.extruir(PERLA, PackedVector2Array([Vector2(x - 0.08, y1 - 0.02), Vector2(x + 0.08, y1 - 0.02), Vector2(x + 0.1, y1 + 0.3), Vector2(x - 0.1, y1 + 0.3)]), 0.0, 0.22)
		_disco(o, PERLA, Vector3(x, y1 - 0.8, 0.0), 0.09, 0.17, 7)
		# Roleos del copete.
		_cinta(o, PERLA, _voluta(Vector2(lado * (medio - 0.02), y1 + 0.55), 0.13, -PI / 2.0, lado * 0.9, 6), 0.055, -0.02, 0.15)
	o.caja(BLANCO, Vector3(-medio, y1 - 0.02, -0.05), Vector3(medio, y1 + 0.12, 0.11))
	_cinta(o, PERLA, _arco(Vector2(0, y1 + 0.02), medio + 0.12, 0.78, PI - 0.78, 5), 0.09, -0.02, 0.2)
	for k in 3:
		var g := lerpf(0.6, PI - 0.6, k / 2.0)
		var r := Vector2(0, y1 + 0.42) + Vector2.from_angle(g) * 0.13
		_cinta(o, PERLA, PackedVector2Array([Vector2(0, y1 + 0.42), r]), 0.06, -0.02, 0.19)
	for m: Array in [[-medio, PISO, -medio + 0.09, y1], [medio - 0.09, PISO, medio, y1], [-0.05, PISO, 0.05, y1 - 0.5], [-medio, y1 - 0.5, medio, y1 - 0.4], [-medio, PISO, medio, PISO + 0.6]]:
		o.caja(MADERA, Vector3(m[0], m[1], 0.0), Vector3(m[2], m[3], 0.045))
	if medio < 0.6:
		o.caja(PERLA, Vector3(-0.9, PISO - 0.12, 0.0), Vector3(0.9, PISO, 0.62))
		for lado: float in [-1.0, 1.0]:
			o.extruir(PERLA, PackedVector2Array([Vector2(lado * 0.7 - 0.06, 4.72), Vector2(lado * 0.7 + 0.06, 4.72), Vector2(lado * 0.7 + 0.09, 4.98), Vector2(lado * 0.7 - 0.09, 4.98)]), 0.0, 0.5)
			o.caja(REJA, Vector3(lado * 0.85 - 0.015, PISO + 0.88, 0.0), Vector3(lado * 0.85 + 0.015, PISO + 0.92, 0.58))
			for z: float in [0.18, 0.37]:
				o.caja(REJA, Vector3(lado * 0.85 - 0.01, PISO, z), Vector3(lado * 0.85 + 0.01, PISO + 0.9, z + 0.02))
		o.barandal(-0.85, 0.85, PISO, 0.57, 0.92, 0.2)


## Columna de tambores estriados entre anillos, sobre su pedestal.
static func _columna(o: Obra, x: float, detalle: bool) -> void:
	var c := Vector3(x, 0, 0.42)
	o.caja(GRIS, Vector3(x - 0.42, CIMIENTO, -0.05), Vector3(x + 0.42, 0.22, 0.84))
	o.caja(GRIS, Vector3(x - 0.36, 0.22, -0.05), Vector3(x + 0.36, DADO, 0.78))
	o.caja(GRIS, Vector3(x - 0.42, DADO, -0.05), Vector3(x + 0.42, DADO + 0.12, 0.84))
	o.caja(PERLA, Vector3(x - 0.38, 4.55, -0.05), Vector3(x + 0.38, 4.72, 0.8))
	if not detalle:
		o.tornear(PERLA, PackedVector2Array([Vector2(0.27, DADO), Vector2(0.24, 4.6)]), c, 6)
		return
	_tablero(o, GRIS, x - 0.23, 0.36, x + 0.23, 1.1, 0.78)
	o.tornear(PERLA, PackedVector2Array([Vector2(0.36, 1.37), Vector2(0.36, 1.45), Vector2(0.31, 1.5), Vector2(0.33, 1.57), Vector2(0.27, 1.62)]), c, 16)
	for k in 4:
		var y := 1.62 + k * 0.7
		var perfil := PackedVector2Array()
		# Tambor con hojas abajo y arriba, y estrías en medio.
		for p: Vector2 in [Vector2(0.27, 0.0), Vector2(0.31, 0.04), Vector2(0.3, 0.12), Vector2(0.25, 0.16), Vector2(0.245, 0.54), Vector2(0.29, 0.6), Vector2(0.27, 0.7)]:
			perfil.append(p + Vector2(0.0, y))
		o.tornear(PERLA, perfil, c, 16)
		for q in 9:
			var g := PI * (q + 0.5) / 9.0
			var r := c + Vector3(cos(g) * 0.25, 0, sin(g) * 0.25)
			o.tornear(PERLA, PackedVector2Array([Vector2(0.024, y + 0.15), Vector2(0.024, y + 0.56)]), r, 3, false)
			if q % 2 == 0:
				r = c + Vector3(cos(g) * 0.29, 0, sin(g) * 0.29)
				o.tornear(PERLA, PackedVector2Array([Vector2(0.0, y + 0.01), Vector2(0.05, y + 0.07), Vector2(0.0, y + 0.13)]), r, 4, false)
	o.tornear(PERLA, PackedVector2Array([Vector2(0.27, 4.4), Vector2(0.3, 4.44), Vector2(0.35, 4.55)]), c, 16)


static func _portal(o: Obra, detalle: bool) -> void:
	const ANCHO := 2.2
	const ALTO := 4.3
	o.lugar = Transform3D.IDENTITY
	_fajas(o, -CHAFLAN - 0.12, CHAFLAN + 0.12, detalle)
	for lado: float in [-1.0, 1.0]:
		var x0 := minf(lado * 1.42, lado * CHAFLAN)
		var x1 := maxf(lado * 1.42, lado * CHAFLAN)
		o.caja(GRIS, Vector3(x0, CIMIENTO, -0.05), Vector3(x1, DADO, 0.06))
		if detalle:
			_sillares(o, x0, x1)
		_columna(o, lado * 2.15, detalle)
		# Pilastra alta de bloques, sobre la columna.
		var antes := o.lugar
		o.lugar = Transform3D(Basis.IDENTITY.scaled(Vector3(1.35, 1, 2.2)), Vector3(lado * 2.15, 0, 0))
		o.caja(PERLA, Vector3(-0.27, PISO, -0.02), Vector3(0.27, ANTEPECHO, 0.17))
		o.caja(PERLA, Vector3(-0.16, ANTEPECHO, -0.02), Vector3(0.16, 8.5, 0.08))
		o.caja(PERLA, Vector3(-0.26, 8.5, -0.02), Vector3(0.26, 8.83, 0.17))
		o.lugar = antes
		if detalle:
			_tablero(o, PERLA, lado * 2.15 - 0.24, PISO + 0.14, lado * 2.15 + 0.24, ANTEPECHO - 0.14, 0.37)
			for k in 5:
				var y := 6.02 + k * 0.5
				o.caja(PERLA, Vector3(lado * 2.15 - 0.29, y, 0.0), Vector3(lado * 2.15 + 0.29, y + 0.28, 0.27))
				for u: float in [-0.18, -0.06, 0.06, 0.18]:
					o.caja(PERLA, Vector3(lado * 2.15 + u - 0.03, y + 0.04, 0.25), Vector3(lado * 2.15 + u + 0.03, y + 0.24, 0.32))
	# Hojas de madera bajo un arco de medio punto.
	o.extruir(MADERA, Obra.vano(ANCHO, ALTO, 0.0, 10 if detalle else 4), -0.1, 0.03)
	o.marco(PERLA, ANCHO, ALTO, 0.0, 0.16, -0.05, 0.22, 12 if detalle else 4)
	o.marco(PERLA, ANCHO + 0.3, ALTO + 0.15, 0.0, 0.16, -0.05, 0.12, 12 if detalle else 4)
	# Losa del balcón, que vuela sobre la puerta.
	o.caja(PERLA, Vector3(-2.75, 4.84, 0.0), Vector3(2.75, 4.98, 0.86))
	o.caja(PERLA, Vector3(-2.85, 4.98, 0.0), Vector3(2.85, PISO, 1.0))
	o.caja("cantera", Vector3(-1.4, CIMIENTO, 0.0), Vector3(1.4, 0.06, 0.35))
	if detalle:
		o.caja(MADERA, Vector3(-0.04, 0.06, 0.0), Vector3(0.04, ALTO - 0.02, 0.1))
		o.caja(MADERA, Vector3(-ANCHO / 2.0, 3.15, 0.0), Vector3(ANCHO / 2.0, 3.27, 0.09))
		for lado: float in [-1.0, 1.0]:
			for f: Array in [[0.2, 1.15], [1.3, 3.0]]:
				_tablero(o, MADERA, minf(lado * 0.12, lado * 1.0), f[0], maxf(lado * 0.12, lado * 1.0), f[1], 0.05, 0.07)
			# Óvalo de vidrio con su guirnalda.
			var marco := o.lugar
			o.lugar = Transform3D(Basis.IDENTITY.scaled(Vector3(0.72, 1, 1)), Vector3(lado * 0.56, 2.15, 0))
			_disco(o, MADERA, Vector3.ZERO, 0.42, 0.1, 18)
			_disco(o, "vidrio", Vector3.ZERO, 0.32, 0.115, 18)
			o.lugar = marco
			for y: float in [1.62, 2.7]:
				for u: float in [-0.14, 0.0, 0.14]:
					_disco(o, MADERA, Vector3(lado * 0.56 + u, y - absf(u) * 0.4, 0.0), 0.085, 0.11, 6)
			_cinta(o, MADERA, _voluta(Vector2(lado * 0.56, 0.68), 0.26, PI / 2.0, lado * 1.3, 9), 0.06, 0.0, 0.09)
			_cinta(o, MADERA, _arco(Vector2(0, 3.2), 0.85, PI / 2.0 - lado * 0.2, PI / 2.0 - lado * 1.35, 7), 0.06, 0.0, 0.09)
			_disco(o, "laton", Vector3(lado * 0.1, 1.22, 0.05), 0.04, 0.09, 8)
		# Barandal panzón del balcón.
		var tramo := 13
		for k in tramo + 1:
			var x := lerpf(-1.45, 1.45, float(k) / tramo)
			for s: Array in [[0.0, 0.72, 0.3, 0.92], [0.3, 0.92, 0.62, 0.8], [0.62, 0.8, 0.95, 0.82]]:
				o.barra(REJA, Vector3(x, PISO + s[0], s[1]), Vector3(x, PISO + s[2], s[3]), 0.025, 0.025)
		for lado: float in [-1.0, 1.0]:
			for z: float in [0.05, 0.25, 0.45, 0.65]:
				o.caja(REJA, Vector3(lado * 1.45 - 0.012, PISO, z), Vector3(lado * 1.45 + 0.012, PISO + 0.95, z + 0.024))
			o.caja(REJA, Vector3(lado * 1.45 - 0.025, PISO + 0.93, 0.0), Vector3(lado * 1.45 + 0.025, PISO + 0.98, 0.84))
			_cinta(o, REJA, _voluta(Vector2(lado * 0.5, PISO + 0.42), 0.24, PI / 2.0, lado * 1.3, 9), 0.03, 0.9, 0.93)
		o.caja(REJA, Vector3(-1.45, PISO + 0.93, 0.8), Vector3(1.45, PISO + 0.98, 0.86))
		o.caja(REJA, Vector3(-1.45, PISO + 0.06, 0.73), Vector3(1.45, PISO + 0.09, 0.78))
		_friso(o, -CHAFLAN, CHAFLAN)
		# Placa del edificio, junto a la puerta.
		o.caja("sombra", Vector3(-2.72, 1.75, 0.03), Vector3(-2.6, 2.7, 0.07))
	_ventana_alta(o, detalle, 2.9, 0.72)


## Escudo entre roleos que corona el chaflán.
static func _remate(o: Obra, detalle: bool) -> void:
	for lado: float in [-1.0, 1.0]:
		o.caja(PERLA, Vector3(lado * 2.45 - 0.24, TECHO, -0.05), Vector3(lado * 2.45 + 0.24, TECHO + 1.1, 0.42))
		o.caja(PERLA, Vector3(lado * 2.45 - 0.3, TECHO + 1.1, -0.1), Vector3(lado * 2.45 + 0.3, TECHO + 1.24, 0.48))
	var silueta := PackedVector2Array([Vector2(-1.85, TECHO), Vector2(1.85, TECHO), Vector2(1.7, TECHO + 0.45), Vector2(1.1, TECHO + 0.8), Vector2(0.75, TECHO + 1.7),
		Vector2(0.0, TECHO + 2.05), Vector2(-0.75, TECHO + 1.7), Vector2(-1.1, TECHO + 0.8), Vector2(-1.7, TECHO + 0.45)])
	o.extruir(PERLA, silueta, 0.0, 0.2)
	if not detalle:
		return
	for lado: float in [-1.0, 1.0]:
		_cinta(o, PERLA, _voluta(Vector2(lado * 1.42, TECHO + 0.42), 0.42, PI / 2.0, -lado * 1.4, 14), 0.13, -0.05, 0.36)
		_cinta(o, PERLA, _voluta(Vector2(lado * 0.8, TECHO + 1.35), 0.32, -PI / 2.0, lado * 1.3, 12), 0.11, -0.05, 0.34)
		_cinta(o, PERLA, PackedVector2Array([Vector2(lado * 1.3, TECHO + 0.85), Vector2(lado * 1.0, TECHO + 0.75), Vector2(lado * 0.72, TECHO + 0.3), Vector2(lado * 0.2, TECHO + 0.16)]), 0.12, 0.0, 0.32)
	_disco(o, BLANCO, Vector3(0, TECHO + 1.05, 0.1), 0.62, 0.2, 20)
	_cinta(o, PERLA, _arco(Vector2(0, TECHO + 1.05), 0.66, 0.0, TAU, 20), 0.1, 0.1, 0.38)
	# Águila: cuerpo, alas, cabeza de perfil y nopal.
	const TINTA := GRIS
	o.extruir(TINTA, PackedVector2Array([Vector2(-0.12, TECHO + 0.75), Vector2(0.12, TECHO + 0.75), Vector2(0.17, TECHO + 1.1), Vector2(0.0, TECHO + 1.4), Vector2(-0.17, TECHO + 1.1)]), 0.28, 0.4)
	for lado: float in [-1.0, 1.0]:
		for k in 4:
			var g := lerpf(0.75, -0.95, k / 3.0)
			var r := Vector2(cos(g) * lado, sin(g))
			_cinta(o, TINTA, PackedVector2Array([Vector2(lado * 0.08, TECHO + 1.12), Vector2(0, TECHO + 1.1) + r * 0.48]), 0.12, 0.28, 0.36)
		_disco(o, PERLA, Vector3(lado * 0.2, TECHO + 0.62, 0.28), 0.09, 0.08, 8)
	_disco(o, TINTA, Vector3(-0.05, TECHO + 1.42, 0.28), 0.1, 0.12, 9)
	_cinta(o, TINTA, PackedVector2Array([Vector2(-0.1, TECHO + 1.42), Vector2(-0.24, TECHO + 1.36)]), 0.06, 0.28, 0.38)
	o.tornear(PERLA, PackedVector2Array([Vector2(0.16, TECHO + 1.95), Vector2(0.24, TECHO + 2.1), Vector2(0.0, TECHO + 2.3)]), Vector3(0, 0, 0.12), 10)


static func _patio(o: Obra, detalle: bool) -> void:
	var a := _punto(PATIO0, PATIO0)
	var b := _punto(PATIO1, PATIO0)
	var c := _punto(PATIO1, PATIO1)
	var d := _punto(PATIO0, PATIO1)
	o.levantar("placa_concreto", PackedVector2Array([a, b, c, d]), CIMIENTO, 0.35)
	for lado: Array in [[b, a], [a, d], [d, c], [c, b]]:
		var largo := _plano(o, lado[0], lado[1])
		var marco := o.lugar
		for f: Array in [[4.84, PISO, 0.15], [9.5, TECHO, 0.25]]:
			o.caja(PERLA, Vector3(0, f[0], -0.05), Vector3(largo, f[1], f[2]))
		o.caja(GRIS, Vector3(0, 0.3, -0.05), Vector3(largo, DADO, 0.05))
		for k in 6:
			o.lugar = _mover(marco, largo * (k + 0.5) / 6.0)
			for y: Array in [[0.35, 3.3], [PISO, 7.8]]:
				o.caja("vidrio", Vector3(-0.55, y[0], -0.05), Vector3(0.55, y[1], 0.07))
				if not detalle:
					continue
				for m: Array in [[-0.67, y[0], -0.55, y[1] + 0.12], [0.55, y[0], 0.67, y[1] + 0.12], [-0.55, y[1], 0.55, y[1] + 0.12]]:
					o.caja(PERLA, Vector3(m[0], m[1], -0.05), Vector3(m[2], m[3], 0.12))
				for m: Array in [[-0.55, -0.46], [-0.045, 0.045], [0.46, 0.55]]:
					o.caja(MADERA, Vector3(m[0], y[0], 0.0), Vector3(m[1], y[1], 0.1))
				o.caja(MADERA, Vector3(-0.55, y[0], 0.0), Vector3(0.55, y[0] + 0.7, 0.09))
			if detalle:
				for q in 5:
					o.caja(REJA, Vector3(-0.6 + q * 0.295, PISO, 0.19), Vector3(-0.58 + q * 0.295, PISO + 0.88, 0.21))
				o.caja(REJA, Vector3(-0.6, PISO + 0.88, 0.18), Vector3(0.6, PISO + 0.92, 0.22))
	o.lugar = Transform3D.IDENTITY
