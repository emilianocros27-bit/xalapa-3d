extends RefCounted
## USBI Xalapa: biblioteca central de la Universidad Veracruzana.
##
## La planta es de OpenStreetMap; cumbrera, faldones y alas siguen el LiDAR de INEGI.
## Vidriera, acceso, pérgolas y gradas se modelaron a mano viendo fotografías.

const Obra := preload("res://landmarks/comun.gd")

# Centro de la nave, a la altura de la terraza del acceso.
const ESTE := 718690.0
const NORTE := 2158605.0
const ALTURA := 1363.0
const ROTACION_Y := 0.0
const REEMPLAZA: Array[String] = ["way/185036247"]
const DESPEJA: Array[Array] = [
	[Vector2(-24.2, 13.2), Vector2(-45.5, -5.3), Vector2(-38.3, -19.6), Vector2(-31.8, -34.0), Vector2(-16.6, -33.8), Vector2(-2.7, -42.0), Vector2(35.2, 6.9), Vector2(30.2, 13.9), Vector2(30.3, 29.3), Vector2(9.4, 38.6), Vector2(-8.3, 41.5)],
	[Vector2(24.0, 11.0), Vector2(46.5, 11.0), Vector2(46.5, 41.0), Vector2(16.0, 52.0), Vector2(9.0, 38.0)],
]
const REBAJA: Array[Array] = [
	[Vector3(18.0, -0.25, -7.0), Vector3(36.0, -0.25, -7.0), Vector3(36.0, -0.25, -38.0), Vector3(12.0, -0.25, -44.0)],
	[Vector3(35.0, -0.5, -7.0), Vector3(47.0, -1.75, -7.0), Vector3(47.0, -1.75, -44.0), Vector3(35.0, -0.5, -44.0)],
	[Vector3(36.0, -0.8, -31.6), Vector3(41.0, -1.9, -42.5), Vector3(20.0, -1.9, -52.1), Vector3(15.0, -0.8, -41.2)],
]

const CERCA := 200.0
const CLARO := "moldura_blanca"
const METAL := "cortina"
const PIEDRA := "piedra"
const ROJO := "cupula_roja"
const CIMIENTO := -7.0
const ALA := 10.8        # borde de la azotea de las alas
const ZOCALO := 0.9
const DINTEL := 0.3      # alto del acceso, como fracción de la vidriera

# Vértices de la planta en (este, norte) locales.
const V: Array[Vector2] = [
	Vector2(-24.22, 13.22), Vector2(-45.55, -5.3), Vector2(-38.31, -19.62), Vector2(-31.77, -33.95), Vector2(-16.59, -33.76),
	Vector2(-2.71, -42.02), Vector2(35.2, 6.92), Vector2(30.17, 13.88), Vector2(30.34, 29.33), Vector2(9.39, 38.56), Vector2(-8.32, 41.5),
]
# Puntos del techo en (x, y, z). Borde alto de las vidrieras, paralelo a su
# base para que cada paño quede plano:
const T7 := Vector3(24.5, 11.5, -12.0)
const T8 := Vector3(24.5, 11.5, -26.0)
const T9 := Vector3(8.9, 11.5, -32.85)
const T1 := Vector3(-34.0, 10.5, 5.5)
const T2 := Vector3(-29.0, 10.5, 15.3)
const T3 := Vector3(-24.0, 10.5, 26.2)
## Cumbrera, del acceso hacia atrás.
const CUMBRE: Array[Vector3] = [Vector3(10.5, 19.8, -17.5), Vector3(4.5, 19.4, -6.0), Vector3(-1.5, 19.5, 1.5), Vector3(-8.5, 19.7, 9.0), Vector3(-15.0, 20.2, 16.0)]
## Limahoyas entre la nave y las alas.
const LIMA_SUR: Array[Vector3] = [T7, Vector3(16.0, 12.8, 2.0), Vector3(9.0, 13.0, 12.0), Vector3(1.0, 13.0, 22.0), Vector3(-9.0, 12.5, 31.0)]
const LIMA_NORTE: Array[Vector3] = [T9, Vector3(-5.0, 11.8, -28.0), Vector3(-14.5, 12.2, -17.0), Vector3(-23.0, 12.0, -6.5), T1]


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "UsbiUV"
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
	o.levantar(PIEDRA, PackedVector2Array(V), CIMIENTO, 0.0)
	_techo(o, detalle)
	_vidrieras(o, detalle)
	_acceso(o, detalle)
	_alas(o, detalle)
	_gradas(o, detalle)
	o.lugar = Transform3D.IDENTITY
	return o


static func _alto(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, -p.y)


## Cara de tres o cuatro puntos que mira hacia afuera de la nave.
static func _cara(o: Obra, material: String, puntos: Array[Vector3]) -> void:
	const DENTRO := Vector3(-3.0, 3.0, 0.0)
	for k in range(1, puntos.size() - 1):
		var a := puntos[0]
		var b := puntos[k]
		var c := puntos[k + 1]
		if (b - a).cross(c - a).dot((a + b + c) / 3.0 - DENTRO) >= 0.0:
			o.tri(material, a, b, c)
		else:
			o.tri(material, a, c, b)


## Muro vertical entre dos vértices, con x a lo largo y z hacia afuera.
static func _muro(a: Vector2, b: Vector2) -> Transform3D:
	var x := Vector3(b.x - a.x, 0, a.y - b.y).normalized()
	return Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3(a.x, 0, -a.y))


## Nervaduras de la lámina, de la orilla `a`-`b` a la orilla `c`-`d`.
static func _nervios(o: Obra, a: Vector3, b: Vector3, c: Vector3, d: Vector3, separacion: float) -> void:
	var n := maxi(1, int(maxf(a.distance_to(b), c.distance_to(d)) / separacion))
	for k in range(1, n):
		var p := a.lerp(b, float(k) / n)
		var q := c.lerp(d, float(k) / n)
		if p.distance_to(q) > 0.3:
			o.barra(METAL, p, q, 0.05, 0.07)


static func _techo(o: Obra, detalle: bool) -> void:
	# Faldones que caen hacia el acceso y hacia atrás.
	var atras := CUMBRE[4]
	for f: Array in [[CUMBRE[0], T8, T7], [CUMBRE[0], T8, T9], [atras, T1, T2], [atras, T2, T3], [atras, T3, LIMA_SUR[4]]]:
		_cara(o, CLARO, [f[0], f[1], f[2]] as Array[Vector3])
		if detalle:
			_nervios(o, f[1], f[2], f[0].lerp(f[1], 0.02), f[0].lerp(f[2], 0.02), 1.1)
	# Nave: de la cumbrera a cada limahoya.
	for k in 4:
		for lima: Array[Vector3] in [LIMA_SUR, LIMA_NORTE]:
			_cara(o, CLARO, [CUMBRE[k], lima[k], lima[k + 1]] as Array[Vector3])
			_cara(o, CLARO, [CUMBRE[k], lima[k + 1], CUMBRE[k + 1]] as Array[Vector3])
			if detalle:
				o.barra(METAL, CUMBRE[k], lima[k], 0.06, 0.08)
				o.barra(METAL, CUMBRE[k].lerp(CUMBRE[k + 1], 0.5), CUMBRE[k].lerp(lima[k + 1], 0.5), 0.06, 0.08)
		o.barra(METAL, CUMBRE[k], CUMBRE[k + 1], 0.4, 0.12)
	# Ala sur, casi plana.
	for k in 4:
		var p := _alto(V[6].lerp(V[5], k / 4.0), ALA)
		var q := _alto(V[6].lerp(V[5], (k + 1) / 4.0), ALA)
		_cara(o, CLARO, [LIMA_SUR[k], p, q, LIMA_SUR[k + 1]] as Array[Vector3])
		if detalle:
			_nervios(o, p, q, LIMA_SUR[k], LIMA_SUR[k + 1], 2.4)
	_cara(o, CLARO, [T7, _alto(V[7], ALA), _alto(V[6], ALA)] as Array[Vector3])
	_cara(o, CLARO, [LIMA_SUR[4], _alto(V[5], ALA), _alto(V[4], ALA)] as Array[Vector3])
	_cara(o, CLARO, [LIMA_SUR[4], _alto(V[4], ALA), T3] as Array[Vector3])
	# Ala norte, quebrada.
	var orilla: Array[Vector3] = [_alto(V[10], ALA), _alto(V[10].lerp(V[0], 0.5), ALA), _alto(V[0], ALA)]
	_cara(o, CLARO, [T9, _alto(V[9], ALA), orilla[0]] as Array[Vector3])
	for f: Array in [[T9, orilla[0], LIMA_NORTE[1]], [orilla[0], orilla[1], LIMA_NORTE[1]], [orilla[1], LIMA_NORTE[2], LIMA_NORTE[1]],
			[orilla[1], orilla[2], LIMA_NORTE[2]], [orilla[2], LIMA_NORTE[3], LIMA_NORTE[2]], [orilla[2], T1, LIMA_NORTE[3]]]:
		_cara(o, CLARO, [f[0], f[1], f[2]] as Array[Vector3])


## Punto de una vidriera inclinada: `u` a lo largo, `v` hacia arriba.
static func _en_vidrio(base: Array[Vector3], u: float, v: float) -> Vector3:
	return base[0].lerp(base[1], u).lerp(base[2].lerp(base[3], u), v)


## Paño inclinado de vidrio con su retícula. `u0` y `u1` limitan el acceso
## recortado abajo: su ancho en el piso y bajo el dintel.
static func _pano(o: Obra, base: Array[Vector3], columnas: int, u0: float, u1: float, detalle: bool) -> void:
	var p := func(u: float, v: float) -> Vector3: return _en_vidrio(base, u, v)
	_cara(o, "vidrio", [p.call(0.0, DINTEL), p.call(1.0, DINTEL), p.call(1.0, 1.0), p.call(0.0, 1.0)] as Array[Vector3])
	_cara(o, "vidrio", [p.call(u0, 0.0), p.call(1.0, 0.0), p.call(1.0, DINTEL), p.call(u1, DINTEL)] as Array[Vector3])
	o.barra(CLARO, base[2], base[3], 0.35, 0.22)
	if not detalle:
		return
	var fuera := (base[1] - base[0]).cross(base[2] - base[0]).normalized() * 0.06
	if fuera.dot(base[0] - base[2]) < 0.0:
		fuera = -fuera
	for k in columnas + 1:
		var u := float(k) / columnas
		var v0 := 0.0
		if u < u1:
			v0 = DINTEL
		elif u < u0:
			v0 = DINTEL * (u0 - u) / (u0 - u1)
		o.barra(METAL, p.call(u, v0) + fuera, p.call(u, 1.0) + fuera, 0.08, 0.08)
	for k in 9:
		var v := k / 9.0
		var u := lerpf(u0, u1, v / DINTEL) if v < DINTEL else 0.0
		o.barra(METAL, p.call(u, v) + fuera, p.call(1.0, v) + fuera, 0.07, 0.07)


static func _vidrieras(o: Obra, detalle: bool) -> void:
	# Proa del acceso: dos paños que se juntan en la esquina.
	_pano(o, [_alto(V[8], ZOCALO), _alto(V[9], ZOCALO), T8, T9] as Array[Vector3], 18, 0.42, 0.32, detalle)
	_pano(o, [_alto(V[8], ZOCALO), _alto(V[7], ZOCALO), T8, T7] as Array[Vector3], 12, 0.52, 0.42, detalle)
	# Fachada de atrás.
	_pano(o, [_alto(V[2], 0.0), _alto(V[1], 0.0), T2, T1] as Array[Vector3], 12, 0.0, 0.0, detalle)
	_pano(o, [_alto(V[2], 0.0), _alto(V[3], 0.0), T2, T3] as Array[Vector3], 12, 0.0, 0.0, detalle)
	# Costados que cierran entre vidriera y alas.
	_cara(o, "vidrio", [_alto(V[3], 0.0), _alto(V[4], 0.0), _alto(V[4], ALA), T3] as Array[Vector3])
	_cara(o, "vidrio", [_alto(V[0], 0.0), _alto(V[1], 0.0), T1, _alto(V[0], ALA)] as Array[Vector3])
	for f: Array in [[V[7], T7], [V[9], T9]]:
		var a := _alto(f[0], 0.0)
		# Se ve por fuera y desde el jardín: va por los dos lados.
		for c: Array in [[a, _alto(f[0], ALA), f[1]], [a, f[1], _alto(f[0], ALA)]]:
			o.tri(CLARO, c[0], c[1], c[2])
	if detalle:
		for v: float in [0.25, 0.5, 0.75]:
			o.barra(METAL, _alto(V[3], 0.0).lerp(T3, v), _alto(V[4], ALA * v), 0.06, 0.06)
			o.barra(METAL, _alto(V[1], 0.0).lerp(T1, v), _alto(V[0], ALA * v), 0.06, 0.06)


## Vestíbulo bajo la proa, con su columna en "V" y el marco blanco.
static func _acceso(o: Obra, detalle: bool) -> void:
	var norte: Array[Vector3] = [_alto(V[8], ZOCALO), _alto(V[9], ZOCALO), T8, T9]
	var sur: Array[Vector3] = [_alto(V[8], ZOCALO), _alto(V[7], ZOCALO), T8, T7]
	var pn := V[8].lerp(V[9], 0.42)
	var ps := V[8].lerp(V[7], 0.52)
	var proa := _en_vidrio(norte, 0.0, DINTEL)
	# Murete de piedra bajo el vidrio.
	o.barra(PIEDRA, _alto(pn, 0.0), _alto(V[9], 0.0), 0.7, ZOCALO)
	o.barra(PIEDRA, _alto(ps, 0.0), _alto(V[7], 0.0), 0.7, ZOCALO)
	# Marco del recorte.
	for lado: Array in [[norte, 0.42, 0.32], [sur, 0.52, 0.42]]:
		var alto := _en_vidrio(lado[0], lado[2], DINTEL)
		o.barra(CLARO, _en_vidrio(lado[0], lado[1], 0.0), alto, 0.4, 0.4)
		o.barra(CLARO, proa, alto, 0.45, 0.35)
	# Techo del vestíbulo, por debajo y por arriba.
	var an := _en_vidrio(norte, 0.32, DINTEL)
	var as_ := _en_vidrio(sur, 0.42, DINTEL)
	# El cancel va remetido, detrás del marco inclinado.
	var adentro := (ps - pn).orthogonal().normalized() * 3.0
	if adentro.x > 0.0:
		adentro = -adentro
	var cn := pn + adentro
	var cs := ps + adentro
	var fondo_n := _alto(cn, proa.y)
	var fondo_s := _alto(cs, proa.y)
	for f: Array in [[proa, an, fondo_n], [proa, fondo_n, fondo_s], [proa, fondo_s, as_]]:
		o.tri("placa_concreto", f[0], f[1], f[2])
		o.tri("placa_concreto", f[0], f[2], f[1])
	for f: Array in [[_alto(pn, 0.0), an, fondo_n, _alto(cn, 0.0)], [_alto(ps, 0.0), as_, fondo_s, _alto(cs, 0.0)]]:
		for t: Array in [[0, 1, 2], [0, 2, 3], [0, 2, 1], [0, 3, 2]]:
			o.tri("vidrio", f[t[0]], f[t[1]], f[t[2]])
	# Cancel de entrada.
	o.lugar = _muro(cs, cn)
	var largo := cs.distance_to(cn)
	o.caja("vidrio", Vector3(0, 0, -0.1), Vector3(largo, proa.y, 0.0))
	var n := 9
	for k in n + 1:
		var x := largo * k / n
		o.caja(CLARO, Vector3(x - 0.06, 0, 0.0), Vector3(x + 0.06, proa.y, 0.1))
	o.caja(CLARO, Vector3(0, 2.4, 0.0), Vector3(largo, 2.52, 0.1))
	if detalle:
		for k: int in [3, 4, 5]:
			o.caja(METAL, Vector3(largo * (k + 0.46) / n, 0.9, 0.1), Vector3(largo * (k + 0.5) / n, 1.4, 0.16))
	o.lugar = Transform3D.IDENTITY
	# Columna de la proa sobre su dado de piedra.
	var pie := V[8].lerp((pn + ps) / 2.0, 0.28)
	o.caja(PIEDRA, Vector3(pie.x - 0.9, 0, -pie.y - 0.9), Vector3(pie.x + 0.9, 0.95, -pie.y + 0.9))
	o.barra(CLARO, _alto(pie, 0.9), proa + Vector3.DOWN * 0.1, 0.32, 0.32)
	o.barra(CLARO, _alto(pie, 0.9), _alto(pie.lerp((pn + ps) / 2.0, 0.6), proa.y), 0.28, 0.28)
	if detalle:
		o.tornear(CLARO, PackedVector2Array([Vector2(0.15, 0.95), Vector2(1.0, 1.35), Vector2(1.0, 1.42), Vector2(0.0, 1.42)]), Vector3(pie.x, 0, -pie.y), 14)


## Alas laterales: fajas delgadas, vidrio corrido y pérgola roja en el borde.
static func _alas(o: Obra, detalle: bool) -> void:
	for lado: Array in [[5, 6, 0], [6, 7, 0], [9, 10, 1], [10, 0, 1], [4, 5, 0]]:
		var a := V[lado[0]]
		var b := V[lado[1]]
		var largo := a.distance_to(b)
		o.lugar = _muro(a, b)
		for p in range(-lado[2], 4):
			var y: float = p * 3.6
			o.caja(CLARO, Vector3(0, y - 0.45, -0.3), Vector3(largo, y + (0.0 if p == 3 else 0.35), 0.18))
			if p == 3:
				continue
			o.caja("vidrio", Vector3(0, y + 0.35, -0.3), Vector3(largo, y + 3.15, 0.0))
			if detalle:
				var n := maxi(1, roundi(largo / 2.2))
				for k in n + 1:
					o.caja(METAL, Vector3(largo * k / n - 0.04, y + 0.35, 0.0), Vector3(largo * k / n + 0.04, y + 3.15, 0.07))
				o.caja(METAL, Vector3(0, y + 1.75, 0.0), Vector3(largo, y + 1.81, 0.06))
		# Pérgola volada.
		for z: float in [0.25, 1.2, 2.15]:
			o.caja(ROJO, Vector3(-0.1, ALA - 0.25, z), Vector3(largo + 0.1, ALA, z + 0.14))
		var vigas := maxi(2, roundi(largo / (2.4 if detalle else 7.0)))
		for k in vigas + 1:
			var x := largo * k / vigas
			o.caja(CLARO, Vector3(x - 0.06, ALA - 0.4, 0.0), Vector3(x + 0.06, ALA - 0.24, 2.3))
	o.lugar = Transform3D.IDENTITY


## Terraza y gradas que siguen la proa.
static func _gradas(o: Obra, detalle: bool) -> void:
	var terraza := PackedVector2Array([Vector2(24.0, 11.0), Vector2(34.5, 11.0), Vector2(34.8, 32.0), Vector2(15.0, 41.0), Vector2(9.0, 37.5)])
	var corte := PackedVector2Array([Vector2(24.0, 11.0), Vector2(60.0, 11.0), Vector2(60.0, 52.0), Vector2(15.0, 52.0), Vector2(9.0, 37.5)])
	o.levantar("placa_concreto", terraza, CIMIENTO, 0.02)
	for k: int in (range(1, 9) if detalle else [1, 4, 8]):
		# A media bajada hay un descanso.
		var ancho := k * 0.95 + (2.2 if k > 4 else 0.0)
		for figura in Geometry2D.offset_polygon(terraza, ancho, Geometry2D.JOIN_MITER):
			for pieza in Geometry2D.intersect_polygons(figura, corte):
				o.levantar("placa_concreto", pieza, CIMIENTO + 0.05 * k, -0.16 * k)
	# Letrero negro sobre murete de piedra, a la derecha del acceso.
	var u := (V[9] - V[8]).normalized()
	var fuera := Vector2(-u.y, u.x)
	if fuera.y < 0.0:
		fuera = -fuera
	var p := V[8].lerp(V[9], 0.62) + fuera * 1.9
	o.lugar = _muro(p - u * -1.8, p + u * -1.8) if (_muro(p + u * -1.8, p + u * 1.8).basis.z.dot(_alto(fuera, 0.0)) < 0.0) else _muro(p + u * -1.8, p + u * 1.8)
	o.caja(PIEDRA, Vector3(-0.3, 0, -0.45), Vector3(3.9, 0.75, 0.3))
	o.caja("herreria", Vector3(0.0, 0.75, -0.12), Vector3(3.6, 1.85, 0.1))
	if detalle:
		o.letrero("farol", "USBI", Vector3(1.8, 1.42, 0.12), 0.62, 0.05)
		o.letrero("farol", "Universidad Veracruzana", Vector3(1.8, 0.95, 0.12), 0.2, 0.03)
	o.lugar = Transform3D.IDENTITY
	if not detalle:
		return
	# Macetas en el descanso.
	for k in 5:
		var m := Vector3(40.0, -0.8, -14.0 - k * 4.0)
		o.tornear(ROJO, PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.32, 0.4), Vector2(0.36, 0.46), Vector2(0.0, 0.44)]), m, 9)
		o.tornear("toldo_verde", PackedVector2Array([Vector2(0.1, 0.44), Vector2(0.34, 0.66), Vector2(0.28, 0.9), Vector2(0.0, 1.02)]), m, 7)
