extends RefCounted
## Casa del Lago UV, antigua fábrica textil frente a Los Lagos. Da al sur, al agua.
##
## La planta es de OpenStreetMap; alturas y pisos salen del LiDAR de INEGI. Arcos,
## balcón, foro techado, aleros y escalera se modelaron a mano viendo fotografías;
## sus medidas y el reparto de los techos son estimados. No incluye el interior.

const Obra := preload("res://landmarks/comun.gd")

# Esquina del ala poniente con el patio, al nivel del patio.
const ESTE := 717798.57
const NORTE := 2160130.88
const ALTURA := 1347.2
const ROTACION_Y := 0.0
const REEMPLAZA: Array[String] = ["way/659791584"]
## Patio, explanada de la entrada y escalera, en (x, fondo).
const DESPEJA: Array[Array] = [
	[Vector2(-21.5, -7.0), Vector2(18.5, -7.0), Vector2(18.5, 15.0), Vector2(-21.5, 0.0)],
	[Vector2(-37.9, 2.4), Vector2(-34.0, 8.2), Vector2(-25.3, 2.5), Vector2(-29.2, -3.4)],
	[Vector2(-25.3, 2.5), Vector2(-26.8, 0.3), Vector2(-18.8, -5.1), Vector2(-17.3, -2.9)],
]
const REBAJA: Array[Array] = [
	[Vector3(-27.0, -0.1, 11.0), Vector3(22.0, -0.1, 11.0), Vector3(22.0, -0.1, -20.0), Vector3(-6.0, -0.1, -20.0), Vector3(-26.0, -0.1, 2.5)],
	[Vector3(-41.5, 5.4, -2.4), Vector3(-33.1, 5.4, -14.9), Vector3(-21.5, 5.4, -7.1), Vector3(-29.8, 5.4, 5.4)],
	[Vector3(-22.9, 5.3, -6.8), Vector3(-13.7, -0.3, -0.7), Vector3(-19.3, -0.3, 7.6), Vector3(-28.4, 5.3, 1.5)],
]

const CERCA := 170.0
const CIMIENTO := -3.0
const PISO := 5.5        # piso alto, al nivel de la explanada de la entrada
const ALERO := 8.7
const CUMBRE := 10.9

const MURO := "moldura_blanca"
const PIEDRA := "piedra"
const LOSA := "cantera"
const FIERRO := "poste"

# Planta en (x, fondo). El fachadón de la entrada va en diagonal.
const NOROESTE := Vector2(-30.22, 12.4)
const PONIENTE := Vector2(-33.14, 7.66)
const QUIEBRE := Vector2(-20.8, -0.56)
const LARGO_ENTRADA := 14.83
const PATIO := 17.43     # ancho del patio, entre las dos alas
const FORO := 14.9       # fondo del patio
const TERRAZA := 19.4    # muro detrás de la terraza alta
const NAVES := 45.0      # donde acaban las naves y sigue el patio central
const NORTE_MURO := 57.7

const ORIENTE := 30.7
const ALERO_ORIENTE := 10.8
const CUMBRE_ORIENTE := 13.6


## Obra con teja. Su material necesita UV en metros: a lo largo del alero y
## pendiente arriba, que salen de la normal de cada triángulo.
class ConTeja extends Obra:
	func malla(materiales: Dictionary) -> ArrayMesh:
		var v: PackedVector3Array = _puntos["teja"]
		var n: PackedVector3Array = _normales["teja"]
		_puntos.erase("teja")
		var m := super(materiales)
		_puntos["teja"] = v
		var uv := PackedVector2Array()
		for k in v.size():
			var alero := (Vector3.UP.cross(n[k]) if absf(n[k].y) < 0.999 else Vector3.RIGHT).normalized()
			uv.append(Vector2(v[k].dot(alero), v[k].dot(n[k].cross(alero))))
		var arreglos := []
		arreglos.resize(Mesh.ARRAY_MAX)
		arreglos[Mesh.ARRAY_VERTEX] = v
		arreglos[Mesh.ARRAY_NORMAL] = n
		arreglos[Mesh.ARRAY_TEX_UV] = uv
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arreglos)
		if not materiales.has("teja"):
			var liso := StandardMaterial3D.new()
			liso.resource_name = "teja"
			liso.albedo_color = Color("74483a")
			liso.roughness = 0.9
			materiales["teja"] = liso
		m.surface_set_material(m.get_surface_count() - 1, materiales["teja"])
		return m


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "CasaDelLago"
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
	var o := ConTeja.new()
	_cuerpos(o)
	_techos(o)
	_patio(o, detalle)
	_foro(o, detalle)
	_ala_poniente(o, detalle)
	_entrada(o, detalle)
	_ala_oriente(o, detalle)
	_traseros(o, detalle)
	return o


static func _libre(o: Obra) -> void:
	o.lugar = Transform3D.IDENTITY


## Ejes de un muro de `a` a `b`, con x a lo largo y z hacia afuera.
static func _muro(a: Vector2, b: Vector2) -> Transform3D:
	var x := Vector3(b.x - a.x, 0, a.y - b.y).normalized()
	return Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3(a.x, 0, -a.y))


static func _planta(x0: float, f0: float, x1: float, f1: float) -> PackedVector2Array:
	return Obra.rectangulo(x0, f0, x1, f1)


static func _cuerpos(o: Obra) -> void:
	# Ala poniente: abajo completa; arriba deja abierto el balcón de la esquina.
	o.levantar(MURO, PackedVector2Array([NOROESTE, PONIENTE, QUIEBRE, Vector2.ZERO, Vector2(0.1, FORO), Vector2(-14.21, 16.32), Vector2(-16.84, 12.8)]), CIMIENTO, PISO)
	o.levantar(MURO, PackedVector2Array([NOROESTE, PONIENTE, QUIEBRE, Vector2(-5.2, -0.14), Vector2(-5.2, 5.0), Vector2(0.05, 5.0), Vector2(0.1, FORO), Vector2(-14.21, 16.32), Vector2(-16.84, 12.8)]), PISO, ALERO)
	# Naves de atrás.
	o.levantar(MURO, PackedVector2Array([Vector2(-14.21, 16.32), Vector2(0.1, FORO), Vector2(0.1, NORTE_MURO), Vector2(-14.79, NORTE_MURO)]), CIMIENTO, ALERO + 0.3)
	o.levantar(MURO, _planta(0.1, FORO, PATIO, TERRAZA), CIMIENTO, PISO)
	o.levantar(MURO, _planta(0.1, TERRAZA, PATIO, NAVES), CIMIENTO, ALERO)
	o.levantar(MURO, _planta(PATIO, 0.85, ORIENTE, 44.8), CIMIENTO, ALERO_ORIENTE)
	# Patio central, hundido entre las naves, y el cuerpo largo del norte.
	o.levantar(LOSA, _planta(0.1, NAVES, 18.0, NORTE_MURO), 2.0, 6.35)
	o.levantar(MURO, _planta(0.1, NORTE_MURO - 0.3, 18.4, NORTE_MURO), 2.0, 9.3)
	o.levantar(MURO, PackedVector2Array([Vector2(17.6, 44.8), Vector2(24.8, 45.5), Vector2(25.5, 72.0), Vector2(18.9, 72.0), Vector2(18.39, 57.94)]), 2.0, 10.3)
	o.levantar(MURO, PackedVector2Array([Vector2(18.9, 72.0), Vector2(25.5, 72.0), Vector2(26.16, 92.39), Vector2(25.9, 104.31), Vector2(20.22, 103.69)]), 2.0, 12.2)
	o.levantar("azotea", PackedVector2Array([Vector2(17.9, 45.0), Vector2(24.6, 45.7), Vector2(25.3, 72.0), Vector2(19.1, 72.0), Vector2(18.6, 57.94)]), 10.3, 10.32)
	o.levantar("azotea", PackedVector2Array([Vector2(19.1, 72.2), Vector2(25.3, 72.2), Vector2(25.96, 92.39), Vector2(25.7, 104.1), Vector2(20.42, 103.5)]), 12.2, 12.22)


## Faldón de teja: cara de arriba, tabla por abajo y canto en el alero, que son
## los dos primeros puntos. El orden es antihorario visto desde arriba.
static func _faldon(o: Obra, p: Array[Vector3]) -> void:
	for k in range(1, p.size() - 1):
		o.tri("teja", p[0], p[k], p[k + 1])
		o.tri("madera", p[0] + Vector3.DOWN * 0.16, p[k + 1] + Vector3.DOWN * 0.16, p[k] + Vector3.DOWN * 0.16)
	o.cuadro("teja", p[0] + Vector3.DOWN * 0.16, p[1] + Vector3.DOWN * 0.16, p[1], p[0])


## Techo a dos aguas. La cumbrera corre en x si `a_lo_ancho`; si no, hacia el fondo.
static func _dos_aguas(o: Obra, x0: float, f0: float, x1: float, f1: float, alero: float, cumbre: float, a_lo_ancho: bool, vuelo := 0.55) -> void:
	var antes := o.lugar
	var largo := x1 - x0
	var claro := f1 - f0
	o.lugar = antes * Transform3D(Basis.IDENTITY, Vector3(x0, 0, -f0))
	if not a_lo_ancho:
		o.lugar = antes * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x1, 0, -f0))
		largo = f1 - f0
		claro = x1 - x0
	var m := claro / 2.0
	var baja := (cumbre - alero) / m * vuelo
	var y := alero - baja + 0.17
	var alto := cumbre + 0.17
	_faldon(o, [Vector3(-vuelo, y, vuelo), Vector3(largo + vuelo, y, vuelo), Vector3(largo + vuelo, alto, -m), Vector3(-vuelo, alto, -m)] as Array[Vector3])
	_faldon(o, [Vector3(largo + vuelo, y, -claro - vuelo), Vector3(-vuelo, y, -claro - vuelo), Vector3(-vuelo, alto, -m), Vector3(largo + vuelo, alto, -m)] as Array[Vector3])
	for x: float in [0.0, largo]:
		var a := Vector3(x, alero, 0)
		var b := Vector3(x, alero, -claro)
		var c := Vector3(x, cumbre, -m)
		if x == 0.0:
			o.tri(MURO, b, a, c)
		else:
			o.tri(MURO, a, b, c)
	# Caballete de teja.
	o.caja("cupula_roja", Vector3(-vuelo, alto - 0.05, -m - 0.14), Vector3(largo + vuelo, alto + 0.1, -m + 0.14))
	o.lugar = antes


static func _techos(o: Obra) -> void:
	# Ala poniente: sigue el quiebre de la fachada y remata en faldón sobre el balcón.
	var a := Vector3(-34.3, ALERO, -7.45)
	var b := Vector3(-20.95, ALERO, 1.4)
	var c := Vector3(0.85, ALERO, 0.85)
	var d := Vector3(0.85, ALERO, -FORO)
	var e := Vector3(-14.8, ALERO, -16.6)
	var f := Vector3(-17.0, ALERO, -13.5)
	var g := Vector3(-30.6, ALERO, -13.1)
	var c1 := Vector3(-28.0, CUMBRE - 0.4, -8.6)
	var c2 := Vector3(-16.5, CUMBRE, -7.3)
	var c3 := Vector3(-6.3, CUMBRE, -7.5)
	_faldon(o, [a, b, c2, c1] as Array[Vector3])
	_faldon(o, [b, c, c3, c2] as Array[Vector3])
	_faldon(o, [c, d, c3] as Array[Vector3])
	_faldon(o, [d, e, c2, c3] as Array[Vector3])
	_faldon(o, [e, f, c2] as Array[Vector3])
	_faldon(o, [f, g, c1, c2] as Array[Vector3])
	_faldon(o, [g, a, c1] as Array[Vector3])
	for par: Array in [[a, c1], [g, c1], [c1, c2], [c2, c3], [c3, c], [c3, d]]:
		o.barra("cupula_roja", (par[0] as Vector3) + Vector3.DOWN * 0.04, (par[1] as Vector3) + Vector3.DOWN * 0.04, 0.28, 0.14)
	# Naves: una de norte a sur y tres atravesadas; la de en medio, con tragaluz.
	_dos_aguas(o, -14.5, 15.6, 0.1, NORTE_MURO, ALERO + 0.3, CUMBRE + 0.7, false)
	var fondos := [FORO - 0.2, 25.6, 35.3, NAVES]
	for k in 3:
		_dos_aguas(o, 0.2, fondos[k], PATIO, fondos[k + 1], ALERO, CUMBRE, true, 0.0 if k else 0.45)
	for lado: float in [-1.0, 1.0]:
		var z := -(25.6 + 35.3) / 2.0
		var y0 := lerpf(CUMBRE, ALERO, 0.62) + 0.21
		var p: Array[Vector3] = [Vector3(1.5, y0, z + 3.0), Vector3(16.0, y0, z + 3.0), Vector3(16.0, CUMBRE + 0.21, z), Vector3(1.5, CUMBRE + 0.21, z)]
		if lado > 0.0:
			o.cuadro("vidrio", p[0], p[1], p[2], p[3])
		else:
			o.cuadro("vidrio", Vector3(16.0, y0, z - 3.0), Vector3(1.5, y0, z - 3.0), p[3], p[2])
		for x in range(8):
			var q := 1.5 + x * 14.5 / 7.0
			o.barra("herreria", Vector3(q, y0, z + lado * 3.0), Vector3(q, CUMBRE + 0.21, z), 0.07, 0.05)
	_dos_aguas(o, PATIO, 0.85, ORIENTE, 44.8, ALERO_ORIENTE, CUMBRE_ORIENTE, false, 0.35)


## Ventana de arco con marco, travesaños de madera y repisa; la base, en y = 0.
static func _arco(o: Obra, base: Transform3D, ancho: float, alto: float, detalle: bool, fondo := "vidrio", hojas := 3) -> void:
	o.lugar = base
	o.extruir(fondo, Obra.vano(ancho, alto, 0.0, 6 if detalle else 2), -0.1, 0.03)
	if not detalle:
		return
	o.marco(MURO, ancho, alto, 0.0, 0.16, -0.1, 0.1, 6)
	o.marco("madera", ancho - 0.14, alto - 0.07, 0.0, 0.07, -0.05, 0.07, 6)
	if hojas == 0:
		return
	var m := ancho / 2.0
	var nace := alto - m
	for k in range(1, hojas + 1):
		var x := lerpf(-m, m, float(k) / (hojas + 1))
		o.caja("madera", Vector3(x - 0.025, 0.0, 0.0), Vector3(x + 0.025, nace + sqrt(m * m - x * x) - 0.03, 0.06))
	for y: float in [0.03, nace * 0.5, nace]:
		o.caja("madera", Vector3(-m, maxf(y - 0.03, 0.0), 0.0), Vector3(m, y + 0.03, 0.055))


static func _en(base: Transform3D, x: float, y: float) -> Transform3D:
	return base * Transform3D(Basis.IDENTITY, Vector3(x, y, 0))


## Farol colonial sobre su brazo; el pie de la placa, en el origen.
static func _farol(o: Obra, base: Transform3D) -> void:
	o.lugar = base
	o.caja("herreria", Vector3(-0.05, -0.2, 0.0), Vector3(0.05, 0.25, 0.04))
	o.caja("herreria", Vector3(-0.02, 0.12, 0.0), Vector3(0.02, 0.16, 0.45))
	o.tornear("farol", PackedVector2Array([Vector2(0.0, -0.42), Vector2(0.08, -0.4), Vector2(0.14, -0.05), Vector2(0.0, -0.04)]), Vector3(0, 0, 0.42), 6, false)
	o.tornear("herreria", PackedVector2Array([Vector2(0.17, -0.05), Vector2(0.05, 0.1), Vector2(0.0, 0.14)]), Vector3(0, 0, 0.42), 6, false)


## Alero corto de teja sobre canes, a lo largo de x.
static func _tejadillo(o: Obra, x0: float, x1: float, y: float, vuelo: float, detalle: bool) -> void:
	_faldon(o, [Vector3(x0, y, vuelo), Vector3(x1, y, vuelo), Vector3(x1, y + vuelo * 0.55, 0), Vector3(x0, y + vuelo * 0.55, 0)] as Array[Vector3])
	for x: float in [x0, x1]:
		var p := [Vector3(x, y - 0.16, vuelo), Vector3(x, y - 0.16, 0), Vector3(x, y + vuelo * 0.55, 0), Vector3(x, y, vuelo)]
		if x == x0:
			p.reverse()
		o.cuadro(MURO, p[0], p[1], p[2], p[3])
	if detalle:
		var n := int((x1 - x0) / 0.8)
		for k in n + 1:
			var x := lerpf(x0 + 0.1, x1 - 0.1, float(k) / n)
			o.caja("madera", Vector3(x - 0.05, y - 0.3, 0.0), Vector3(x + 0.05, y - 0.16, vuelo - 0.08))


static func _patio(o: Obra, detalle: bool) -> void:
	o.caja(LOSA, Vector3(-21.0, CIMIENTO, 0.0), Vector3(PATIO, 0.0, 5.0))
	o.caja(LOSA, Vector3(0.0, CIMIENTO, -FORO), Vector3(PATIO, 0.0, 0.0))
	for k in 6:
		o.caja(LOSA, Vector3(-21.0, CIMIENTO, 5.0 + k * 0.3), Vector3(PATIO, -0.17 * (k + 1), 5.3 + k * 0.3))
	# Jardinera de piedra al pie del ala poniente.
	o.caja(PIEDRA, Vector3(-14.2, 0.0, 0.05), Vector3(-11.4, 0.75, 1.3))
	o.caja("azotea", Vector3(-14.0, 0.7, 0.05), Vector3(-11.6, 0.78, 1.1))


## Foro abierto: tarima de piedra, columnata de la terraza alta y armadura.
static func _foro(o: Obra, detalle: bool) -> void:
	o.caja(PIEDRA, Vector3(3.2, 0.0, -FORO), Vector3(PATIO, 1.02, -11.5))
	o.caja(LOSA, Vector3(3.1, 1.02, -FORO), Vector3(PATIO, 1.12, -11.4))
	for k in 6:
		o.caja(LOSA, Vector3(1.6 + k * 0.27, 0.17 * k, -FORO), Vector3(3.2, 0.17 * (k + 1), -12.9))
	var fondo := _muro(Vector2(0.1, FORO), Vector2(PATIO, FORO))
	# Abajo: una puerta y tres arcos ciegos, con cejas de tubo.
	o.lugar = _en(fondo, 5.0, 1.12)
	o.caja("sombra", Vector3(-0.6, 0.0, -0.05), Vector3(0.6, 2.1, 0.02))
	for x: float in [8.0, 11.2, 14.4]:
		_arco(o, _en(fondo, x, 1.12), 2.3, 2.3, detalle, "placa_concreto", 0)
	_libre(o)
	o.caja(MURO, Vector3(0.1, PISO - 0.35, -FORO), Vector3(PATIO, PISO, -FORO + 0.25))
	# Arriba: terraza profunda detrás de seis pilares y un pretil.
	o.caja(MURO, Vector3(0.1, PISO, -FORO - 0.22), Vector3(PATIO, PISO + 0.85, -FORO))
	o.caja(MURO, Vector3(0.1, ALERO - 0.45, -FORO - 0.35), Vector3(PATIO, ALERO, -FORO + 0.05))
	for k in 7:
		var x := lerpf(0.4, PATIO - 0.3, k / 6.0)
		o.caja(MURO, Vector3(x - 0.26, PISO, -FORO - 0.42), Vector3(x + 0.26, ALERO - 0.45, -FORO + 0.12))
		if detalle and k > 0 and k < 6:
			o.caja(MURO, Vector3(x - 0.36, ALERO - 0.65, -FORO - 0.5), Vector3(x + 0.36, ALERO - 0.45, -FORO + 0.2))
	var adentro := _muro(Vector2(0.1, TERRAZA), Vector2(PATIO, TERRAZA))
	for k in 5:
		_arco(o, _en(adentro, 2.0 + k * 3.35, 0.0).translated(Vector3.UP * PISO), 2.2, 2.5, detalle)
	_libre(o)
	_armadura(o, detalle)


static func _armadura(o: Obra, detalle: bool) -> void:
	const ABAJO := 7.35
	const ARRIBA := 8.15
	var marcos := 6 if detalle else 2
	for k in marcos:
		var z := lerpf(1.0, -FORO + 0.6, float(k) / (marcos - 1))
		for y: float in [ABAJO, ARRIBA]:
			o.caja(FIERRO, Vector3(0.0, y - 0.05, z - 0.05), Vector3(PATIO, y + 0.05, z + 0.05))
		if not detalle:
			continue
		var pasos := 14
		for q in pasos:
			var x0 := PATIO * q / pasos
			var x1 := PATIO * (q + 1) / pasos
			var sube := q % 2 == 0
			o.barra(FIERRO, Vector3(x0, ABAJO if sube else ARRIBA, z), Vector3(x1, ARRIBA if sube else ABAJO, z), 0.045, 0.045)
	# Bóvedas de lámina translúcida, una junto a otra hacia el fondo.
	var pasos_arco := 5 if detalle else 2
	var ancho := PATIO / 7.0
	for k in 7:
		for q in pasos_arco:
			var g0 := PI * q / pasos_arco
			var g1 := PI * (q + 1) / pasos_arco
			var a := Vector3((k + 0.5 - cos(g0) / 2.0) * ancho, ARRIBA + 0.05 + 0.4 * sin(g0), 0)
			var b := Vector3((k + 0.5 - cos(g1) / 2.0) * ancho, ARRIBA + 0.05 + 0.4 * sin(g1), 0)
			var z0 := Vector3(0, 0, 1.3)
			var z1 := Vector3(0, 0, -FORO + 0.5)
			o.cuadro("farol", a + z0, b + z0, b + z1, a + z1)
			o.cuadro("farol", b + z0, a + z0, a + z1, b + z1)
	# Manta con el nombre, colgada del primer marco.
	o.caja("mosaico_verde", Vector3(9.6, ABAJO - 0.1, 1.06), Vector3(15.6, ARRIBA + 0.05, 1.1))
	if detalle:
		o.letrero("farol", "Casa del Lago UV", Vector3(12.6, (ABAJO + ARRIBA) / 2.0, 1.12), 0.5, 0.03)


static func _ala_poniente(o: Obra, detalle: bool) -> void:
	var sur := _muro(QUIEBRE, Vector2.ZERO)
	# Cinco arcos en el piso alto.
	for dato: Array in [[1.6, 1.5], [4.3, 1.9], [7.4, 2.3], [10.4, 2.1], [13.3, 1.9]]:
		_arco(o, _en(sur, dato[0], PISO + 0.95), dato[1], 0.95 + dato[1] / 2.0, detalle)
	o.lugar = sur
	_tejadillo(o, 5.6, 15.4, 4.2, 1.25, detalle)
	# Celosía, café y paso con arco en la planta baja.
	o.lugar = _en(sur, 8.0, 0.75)
	o.caja("sombra", Vector3(-1.5, 0, -0.05), Vector3(1.5, 2.5, 0.02))
	if detalle:
		for k in 13:
			var x := -1.5 + k * 0.25
			o.barra(MURO, Vector3(x, 0.0, 0.05), Vector3(minf(x + 1.5, 1.5), minf(1.5, 1.5 - x), 0.05), 0.05, 0.05)
			o.barra(MURO, Vector3(x, 0.0, 0.05), Vector3(maxf(x - 1.5, -1.5), minf(1.5, x + 1.5), 0.05), 0.05, 0.05)
			o.caja(MURO, Vector3(x - 0.03, 1.5, 0.02), Vector3(x + 0.03, 2.5, 0.08))
		for y: float in [0.0, 1.5, 2.0, 2.46]:
			o.caja(MURO, Vector3(-1.5, y, 0.02), Vector3(1.5, y + 0.06, 0.1))
	o.lugar = _en(sur, 12.0, 0.0)
	o.caja("vidrio", Vector3(-1.3, 0, -0.05), Vector3(1.3, 2.4, 0.03))
	o.caja("madera", Vector3(-1.45, 2.4, -0.05), Vector3(1.45, 3.3, 0.12))
	if detalle:
		for x: float in [-1.35, -0.65, 0.0, 0.65, 1.35]:
			o.caja("madera", Vector3(x - 0.05, 0, 0), Vector3(x + 0.05, 2.4, 0.08))
		o.letrero("farol", "CAFÉ", Vector3(0, 2.85, 0.14), 0.42, 0.03)
		_farol(o, _en(sur, 10.1, 3.3))
		_farol(o, _en(sur, 13.9, 3.3))
	_arco(o, _en(sur, 14.9, 0.0), 1.3, 2.7, detalle, "sombra", 0)
	_arco(o, _en(sur, 17.0, 0.9), 1.5, 2.3, detalle)
	_arco(o, _en(sur, 19.3, 0.9), 1.5, 2.3, detalle)
	# Contrafuerte blanco de la esquina.
	_libre(o)
	o.extruir(MURO, PackedVector2Array([Vector2(-0.2, 0.0), Vector2(1.0, 0.0), Vector2(0.35, 4.6), Vector2(-0.2, 4.6)]), -1.0, 0.1)
	var levante := _muro(Vector2(0.0, 0.0), Vector2(0.1, FORO))
	for x: float in [4.2, 8.4]:
		_arco(o, _en(levante, x, 0.0), 1.9, 3.0, detalle)
	for x: float in [7.4, 10.4, 13.2]:
		_arco(o, _en(levante, x, PISO + 0.95), 1.6, 1.75, detalle)
	# Balcón abierto: pretil, pilares y viga.
	_libre(o)
	o.caja(MURO, Vector3(-5.2, PISO, -0.25), Vector3(0.0, PISO + 0.35, 0.0))
	o.caja(MURO, Vector3(-0.25, PISO, -5.0), Vector3(0.0, PISO + 0.35, 0.0))
	o.caja("madera", Vector3(-5.2, ALERO - 0.4, -0.3), Vector3(0.05, ALERO, 0.0))
	o.caja("madera", Vector3(-0.3, ALERO - 0.4, -5.0), Vector3(0.05, ALERO, 0.0))
	o.caja(MURO, Vector3(-0.45, PISO, -0.45), Vector3(0.05, ALERO - 0.4, 0.05))
	o.caja("madera", Vector3(-2.75, PISO, -0.22), Vector3(-2.55, ALERO - 0.4, -0.02))
	o.caja("vidrio", Vector3(-4.6, PISO, -5.05), Vector3(-0.8, PISO + 2.3, -4.95))
	if detalle:
		o.barandal(-5.1, -0.45, PISO + 0.35, -0.12, 0.65)
		o.lugar = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-0.12, 0, 0))
		o.barandal(0.45, 4.9, PISO + 0.35, 0.0, 0.65)
	_libre(o)


## Fachada diagonal, explanada y escalera que baja al patio.
static func _entrada(o: Obra, detalle: bool) -> void:
	var base := _muro(PONIENTE, QUIEBRE)
	_arco(o, _en(base, 4.4, PISO), 2.2, 2.55, detalle, "sombra", 0)
	if detalle:
		o.lugar = _en(base, 4.4, PISO)
		for lado: float in [-1.0, 1.0]:  # hojas abiertas contra el muro
			o.caja("madera", Vector3(lado * 1.27 - 0.17, 0.0, 0.1), Vector3(lado * 1.27 + 0.17, 1.5, 0.16))
	for x: float in [1.7, 7.1]:
		o.lugar = _en(base, x, PISO + 1.5) * Transform3D(Obra.DE_FRENTE.scaled_local(Vector3(0.62, 1.0, 0.85)), Vector3.ZERO)
		o.tornear("vidrio", PackedVector2Array([Vector2(1.0, -0.05), Vector2(1.0, 0.03), Vector2(0.0, 0.03)]), Vector3.ZERO, 16 if detalle else 6, false)
		if detalle:
			o.tornear("madera", PackedVector2Array([Vector2(1.14, -0.05), Vector2(1.14, 0.1), Vector2(0.98, 0.1), Vector2(0.98, 0.0)]), Vector3.ZERO, 16, false)
			o.lugar = _en(base, x, PISO + 1.5)
			for k in 3:
				var t := (k - 1) * 0.3
				o.caja("madera", Vector3(t - 0.02, -0.72, 0), Vector3(t + 0.02, 0.72, 0.06))
				o.caja("madera", Vector3(-0.52, t * 1.4 - 0.02, 0), Vector3(0.52, t * 1.4 + 0.02, 0.06))
	_arco(o, _en(base, 10.3, PISO + 0.95), 2.0, 1.95, detalle)
	_arco(o, _en(base, 13.0, PISO + 0.95), 2.0, 1.95, detalle)
	o.lugar = base
	for tramo: Vector2 in [Vector2(0.0, 3.3), Vector2(5.5, 9.2)]:
		o.caja("zocalo_rojo", Vector3(tramo.x, PISO, 0.0), Vector3(tramo.y, PISO + 0.8, 0.04))
	# Letrero sobre el alero.
	o.caja(MURO, Vector3(1.4, ALERO + 0.1, 0.35), Vector3(7.6, ALERO + 1.3, 0.5))
	if detalle:
		o.caja("mosaico_verde", Vector3(1.4, ALERO + 0.1, 0.5), Vector3(7.6, ALERO + 0.24, 0.53))
		o.letrero("herreria", "Casa del Lago UV", Vector3(4.5, ALERO + 0.77, 0.52), 0.47, 0.03)
		_farol(o, _en(base, 2.75, PISO + 2.45))
		_farol(o, _en(base, 6.05, PISO + 2.45))
	# Explanada con escalones hacia el lago.
	o.lugar = base
	o.caja(LOSA, Vector3(-1.0, 0.0, 0.0), Vector3(9.2, PISO, 4.5))
	for k in 8:
		o.caja(LOSA, Vector3(-1.0, 0.0, 4.5 + k * 0.32), Vector3(9.2, PISO - 0.17 * (k + 1), 4.82 + k * 0.32))
	o.caja(PIEDRA, Vector3(-1.3, 0.0, 0.0), Vector3(-1.0, PISO + 0.8, 4.5))
	# Escalera pegada a la fachada: 33 peraltes hasta el patio.
	const PERALTES := 33
	const HUELLA := 0.29
	for k in PERALTES - 1:
		var x := 9.2 + k * HUELLA
		o.caja(LOSA, Vector3(x, CIMIENTO, 0.0), Vector3(x + HUELLA, PISO * (1.0 - float(k + 1) / PERALTES), 2.2))
	var fin := 9.2 + (PERALTES - 1) * HUELLA
	for z: float in [2.2, 2.45]:
		if z == 2.2:
			o.extruir(PIEDRA, PackedVector2Array([Vector2(9.2, CIMIENTO), Vector2(fin, CIMIENTO), Vector2(fin, 0.35), Vector2(9.2, PISO + 0.3)]), 2.2, 2.45)
		elif detalle:
			_pasamanos(o, Vector3(9.2, PISO + 0.3, 2.32), Vector3(fin, 0.35, 2.32))
			_pasamanos(o, Vector3(5.5, PISO, 4.4), Vector3(9.1, PISO, 4.4))
			_pasamanos(o, Vector3(9.1, PISO, 4.4), Vector3(9.1, PISO, 2.3))
	# Costado poniente, detrás de la casa vecina.
	_arco(o, _en(_muro(NOROESTE, PONIENTE), 2.8, PISO + 0.95), 1.4, 1.6, detalle)
	_libre(o)


static func _pasamanos(o: Obra, a: Vector3, b: Vector3) -> void:
	o.barra("herreria", a + Vector3.UP * 0.85, b + Vector3.UP * 0.85, 0.05, 0.05)
	o.barra("herreria", a + Vector3.UP * 0.45, b + Vector3.UP * 0.45, 0.03, 0.03)
	var n := maxi(1, int(a.distance_to(b) / 1.2))
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		o.caja("herreria", p + Vector3(-0.025, -0.1, -0.025), p + Vector3(0.025, 0.88, 0.025))


static func _ala_oriente(o: Obra, detalle: bool) -> void:
	# Hacia el patio: contrafuertes inclinados y ventanas pareadas.
	var patio := _muro(Vector2(PATIO, FORO), Vector2(PATIO, 0.85))
	for x: float in [3.7, 7.2, 10.7, 13.8]:
		o.lugar = patio * Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(x, 0, 0))
		o.extruir(MURO, PackedVector2Array([Vector2(-0.05, 0.0), Vector2(1.7, 0.0), Vector2(0.45, 4.9), Vector2(-0.05, 5.6)]), -0.28, 0.28)
	for x: float in [1.8, 5.45, 8.95, 12.25]:
		for lado: float in [-0.62, 0.62]:
			_arco(o, _en(patio, x + lado, PISO), 0.95, 1.9, detalle, "vidrio", 1)
	if detalle:
		_farol(o, _en(patio, 3.7, 6.3))
		_farol(o, _en(patio, 10.7, 6.3))
	# Hastial al lago, con dos ventanas altas de marco azul oscuro.
	var sur := _muro(Vector2(PATIO, 0.85), Vector2(ORIENTE, 0.85))
	_arco(o, _en(sur, 3.2, 1.7), 1.8, 2.8, detalle)
	_arco(o, _en(sur, 7.0, 1.7), 1.8, 2.8, detalle)
	_arco(o, _en(sur, 10.6, 1.7), 1.8, 2.8, detalle)
	_arco(o, _en(sur, 4.4, PISO + 0.4), 2.2, 3.3, detalle)
	_arco(o, _en(sur, 9.2, PISO + 0.4), 2.2, 3.3, detalle)
	for x: float in [5.7, 7.5]:
		o.lugar = _en(sur, x, 10.4)
		o.caja("vidrio", Vector3(-0.5, 0, -0.05), Vector3(0.5, 1.2, 0.03))
		if detalle:
			o.caja("madera", Vector3(-0.03, 0, 0), Vector3(0.03, 1.2, 0.07))
			o.caja(MURO, Vector3(-0.65, -0.12, 0), Vector3(0.65, 0.0, 0.14))
	o.lugar = sur
	o.caja("zocalo_rojo", Vector3(0, CIMIENTO, 0), Vector3(ORIENTE - PATIO, 1.5, 0.05))
	_libre(o)


## Muros que dan a la escuela de cine y a la calle de arriba.
static func _traseros(o: Obra, detalle: bool) -> void:
	var poniente := _muro(Vector2(-14.79, NORTE_MURO), Vector2(-14.21, 16.32))
	for k in 9:
		_arco(o, _en(poniente, 3.0 + k * 4.4, 7.4), 1.3, 1.45, detalle, "vidrio", 1)
	var norte := _muro(Vector2(0.1, NORTE_MURO), Vector2(-14.79, NORTE_MURO))
	for k in 3:
		_arco(o, _en(norte, 3.0 + k * 4.5, 7.2), 1.8, 1.7, detalle)
	# Alrededor del patio central.
	var naves := _muro(Vector2(PATIO, NAVES), Vector2(0.1, NAVES))
	for k in 5:
		_arco(o, _en(naves, 2.0 + k * 3.35, 6.35), 2.0, 2.1, detalle, "madera", 0)
	var largo := _muro(Vector2(20.22, 103.69), Vector2(18.9, 72.0))
	for k in 7:
		o.lugar = _en(largo, 3.0 + k * 4.3, 10.3)
		o.caja("vidrio", Vector3(-0.7, 0, -0.05), Vector3(0.7, 1.1, 0.03))
		if detalle:
			o.caja(MURO, Vector3(-0.85, -0.12, 0), Vector3(0.85, 0.0, 0.14))
	_libre(o)
