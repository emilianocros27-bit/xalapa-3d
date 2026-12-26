extends RefCounted
## Tlaqná, Centro Cultural: sala de conciertos de la Universidad Veracruzana.
## La entrada da al poniente.
##
## La planta del techo, el tambor y el basamento son de OpenStreetMap. El LiDAR de
## INEGI es anterior a la obra terminada: solo dio la excavación y el terreno. Las
## alturas, la terraza y el acceso son estimados a partir de fotografías.

const Obra := preload("res://landmarks/comun.gd")

# Centro del alero de la entrada, al nivel de la explanada.
const ESTE := 718804.0
const NORTE := 2158719.6
const ALTURA := 1366.0
const ROTACION_Y := -1.8593
# Techo, basamento y tambor; las demás son detecciones de la terraza.
const REEMPLAZA: Array[String] = ["way/319664762", "way/374133819", "way/446325684",
	"985211f2-bbfc-46e1-82dd-7e687464ad30", "b2b026f8-2dea-4fe8-9ec3-0b63b94f4bca", "dee8e6f8-5389-4d83-bb16-9448094a4f7b",
	"e83fc408-248b-47fa-a0f5-d4f291c1b588"]
## Explanada, escalinata, basamento y terraza volada, en (x, fondo).
const DESPEJA: Array[Array] = [
	[Vector2(-31.0, -23.0), Vector2(31.0, -23.0), Vector2(31.0, 98.0), Vector2(-31.0, 98.0)],
	[Vector2(-47.0, -7.0), Vector2(-30.0, -7.0), Vector2(-30.0, 95.0), Vector2(-46.0, 95.0)],
	[Vector2(30.0, -13.0), Vector2(36.0, -13.0), Vector2(36.0, -7.0), Vector2(30.0, -7.0)],
]
const REBAJA: Array[Array] = [
	[Vector3(-32.0, -0.3, 13.0), Vector3(32.0, -0.3, 13.0), Vector3(32.0, -0.3, -99.0), Vector3(-32.0, -0.3, -99.0)],
]

const CERCA := 200.0
const SUELO := -7.0
const FRENTE := 12.0     # borde de la explanada
const FONDO := -97.0

# Techo a cuatro aguas: medio ancho, y altura del alero y de la cumbrera.
const ALERO := 28.5
const Y_ALERO := 7.5
const Y_CUMBRE := 22.0
const CUMBRERA := Vector2(-35.0, -70.0)
const QUIEBRE := 0.52    # donde empieza la hilada de arriba, de 0 a 1
const RESALTO := 0.3

const PISO_ALTO := 4.3
const ESCALONES := 28

const CLARO := "moldura_blanca"
const PIEDRA := "piedra"
const LAMINA := "cortina"


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Tlaqna"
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
	_techo(o, detalle)
	_cuerpo(o, detalle)
	_explanada(o, detalle)
	_terraza(o, detalle)
	_tambor(o, detalle)
	_torre(o, detalle)
	return o


## Esquinas del techo a la fracción `t` entre alero y cumbrera, desde el frente
## derecho y en sentido antihorario visto desde arriba.
static func _anillo(t: float, sube := 0.0) -> Array[Vector3]:
	var x := lerpf(ALERO, 1.2, t)
	var y := lerpf(Y_ALERO, Y_CUMBRE, t) + sube
	var z0 := lerpf(1.0, CUMBRERA.x, t)
	var z1 := lerpf(FONDO, CUMBRERA.y, t)
	return [Vector3(x, y, z0), Vector3(x, y, z1), Vector3(-x, y, z1), Vector3(-x, y, z0)]


static func _faldon(o: Obra, material: String, a: Array[Vector3], b: Array[Vector3]) -> void:
	for k in 4:
		var s := (k + 1) % 4
		o.cuadro(material, a[k], a[s], b[s], b[k])


static func _techo(o: Obra, detalle: bool) -> void:
	# El alero vuela sobre la entrada; debajo queda el plafón.
	o.caja(CLARO, Vector3(-ALERO, Y_ALERO - 0.4, FONDO), Vector3(ALERO, Y_ALERO, 1.0))
	_faldon(o, LAMINA, _anillo(0.0), _anillo(QUIEBRE + 0.03))
	_faldon(o, CLARO, _anillo(QUIEBRE), _anillo(QUIEBRE, RESALTO))
	_faldon(o, LAMINA, _anillo(QUIEBRE, RESALTO), _anillo(1.0, RESALTO))
	# Lucernario sobre la cumbrera.
	o.caja("mosaico_verde", Vector3(-1.5, Y_CUMBRE - 0.6, CUMBRERA.y - 0.5), Vector3(1.5, Y_CUMBRE + 0.7, CUMBRERA.x + 0.5))
	if not detalle:
		return
	o.caja("herreria", Vector3(-1.7, Y_CUMBRE + 0.7, CUMBRERA.y - 0.7), Vector3(1.7, Y_CUMBRE + 0.8, CUMBRERA.x + 0.7))
	# Limatesas y canalón.
	var abajo := _anillo(0.0)
	var medio := _anillo(QUIEBRE)
	var medio_alto := _anillo(QUIEBRE, RESALTO)
	var arriba := _anillo(1.0, RESALTO)
	for k in 4:
		o.barra("tinaco", abajo[k], medio[k], 0.5, 0.14)
		o.barra("tinaco", medio_alto[k], arriba[k], 0.5, 0.14)
		o.barra(CLARO, abajo[k], abajo[(k + 1) % 4], 0.3, 0.12)
	# Costillas de la lámina, de alero a cumbrera.
	for lado: float in [-1.0, 1.0]:
		for k in range(1, 33):
			var z := lerpf(1.0, FONDO, k / 33.0)
			_costilla(o, lado, z, minf(minf((1.0 - z) / (1.0 - CUMBRERA.x), (z - FONDO) / (CUMBRERA.y - FONDO)), 1.0), true)
		for k in range(1, 19):
			var x := lerpf(-ALERO, ALERO, k / 19.0)
			_costilla(o, lado, x, minf((ALERO - absf(x)) / (ALERO - 1.2), 1.0), false)


## Sigue la pendiente hasta la fracción `hasta`. En los costados `fijo` es z; en los
## testeros, x.
static func _costilla(o: Obra, lado: float, fijo: float, hasta: float, costado: bool) -> void:
	var punto := func(t: float, sube: float) -> Vector3:
		var y := lerpf(Y_ALERO, Y_CUMBRE, t) + sube
		if costado:
			return Vector3(lado * lerpf(ALERO, 1.2, t), y, fijo)
		return Vector3(fijo, y, lerpf(1.0, CUMBRERA.x, t) if lado > 0.0 else lerpf(FONDO, CUMBRERA.y, t))
	o.barra(LAMINA, punto.call(0.0, 0.0), punto.call(minf(hasta, QUIEBRE), 0.0), 0.08, 0.08)
	if hasta > QUIEBRE + 0.02:
		o.barra(LAMINA, punto.call(QUIEBRE, RESALTO), punto.call(hasta, RESALTO), 0.08, 0.08)


static func _cuerpo(o: Obra, detalle: bool) -> void:
	# Planta baja: vestíbulo de vidrio al frente y sala cerrada detrás.
	o.caja("vidrio", Vector3(-20, 0, -30), Vector3(21, 3.6, -8))
	o.caja(CLARO, Vector3(-23.5, SUELO, -94), Vector3(23.5, Y_ALERO - 0.4, -30))
	# Piso alto: losa volada y galería de vidrio en tres lados.
	o.caja(CLARO, Vector3(-27, 3.6, -60), Vector3(27, PISO_ALTO, -1.5))
	o.caja("vidrio", Vector3(-24.5, PISO_ALTO, -60), Vector3(24.5, Y_ALERO - 0.4, -4.5))
	if not detalle:
		return
	for x: float in [-22.0, -20.6, -8.0, -6.6, 6.6, 8.0, 20.6, 22.0]:
		o.caja(CLARO, Vector3(x - 0.2, 0, -3.4), Vector3(x + 0.2, 3.6, -3.0))
	for k in 15:
		var x := lerpf(-20.0, 21.0, k / 14.0)
		o.caja(CLARO, Vector3(x - 0.05, 0, -8.0), Vector3(x + 0.05, 3.6, -7.88))
	o.caja(CLARO, Vector3(-20, 2.5, -8.0), Vector3(21, 2.62, -7.86))
	# Mural del vestíbulo.
	for m: Array in [[-17.0, "tela_roja"], [-13.0, "muro_crema"], [-9.0, "mosaico_verde"]]:
		o.caja(m[1], Vector3(m[0], 0.4, -7.9), Vector3((m[0] as float) + 3.6, 2.4, -7.8))
	# Cancelería, tensores inclinados y barandal del piso alto.
	for k in 18:
		var x := lerpf(-24.5, 24.5, k / 17.0)
		o.caja(CLARO, Vector3(x - 0.05, PISO_ALTO, -4.5), Vector3(x + 0.05, Y_ALERO - 0.4, -4.36))
		if k < 17 and k % 2 == 0:
			o.barra("mosaico_verde", Vector3(x, PISO_ALTO, -4.1), Vector3(x + 2.9, Y_ALERO - 0.45, -2.6), 0.16, 0.16)
	for lado: float in [-1.0, 1.0]:
		for k in 19:
			var z := lerpf(-4.5, -60.0, k / 18.0)
			o.caja(CLARO, Vector3(lado * 24.55 - 0.07, PISO_ALTO, z - 0.05), Vector3(lado * 24.55 + 0.07, Y_ALERO - 0.4, z + 0.05))
		o.lugar = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(lado * 26.8, 0, 0))
		o.barandal(1.6, 60.0, PISO_ALTO, 0.0, 1.0, 1.5)
		o.lugar = Transform3D.IDENTITY
	o.barandal(-26.8, 26.8, PISO_ALTO, -1.7, 1.0, 1.5)


static func _explanada(o: Obra, detalle: bool) -> void:
	o.caja(PIEDRA, Vector3(-30, SUELO, FONDO), Vector3(30, -0.12, FRENTE))
	o.caja("cantera", Vector3(-30, -0.12, FONDO), Vector3(30, 0.0, FRENTE))
	# Jardinera intermedia, a la izquierda de la escalinata.
	o.caja(PIEDRA, Vector3(-30, SUELO - 1.0, FRENTE), Vector3(-5, -2.4, FRENTE + 5.0))
	for p: Array in [[-30.0, -29.4, -2.0, FRENTE], [-30.0, -5.0, FRENTE - 0.6, FRENTE], [29.4, 30.0, -2.0, FRENTE], [-30.0, -5.0, FRENTE + 4.5, FRENTE + 5.0]]:
		var y := -2.4 if p[2] > FRENTE else 0.0
		o.caja(PIEDRA, Vector3(p[0], y, p[2]), Vector3(p[1], y + 0.6, p[3]))
	# Escalinata.
	var alto := 4.6
	var huella := 0.36
	var n := ESCALONES if detalle else 4
	for k in n:
		var z := FRENTE + huella * ESCALONES * k / n
		o.caja("cantera", Vector3(-4.4, SUELO - 1.0, z), Vector3(26, -alto * (k + 1) / n, z + huella * ESCALONES / n))
	for x: float in [-5.0, 26.0]:
		# Alfarda: figura en (z, y), extruida a lo ancho.
		o.lugar = Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(x + 0.6, 0, 0))
		o.extruir(PIEDRA, PackedVector2Array([Vector2(FRENTE, 0.5), Vector2(FRENTE + huella * ESCALONES + 0.6, -alto + 0.5),
			Vector2(FRENTE + huella * ESCALONES + 0.6, SUELO - 1.0), Vector2(FRENTE, SUELO - 1.0)]), 0.0, 0.6)
	o.lugar = Transform3D.IDENTITY
	if not detalle:
		return
	for x: float in [5.0, 15.5]:
		var arriba := Vector3(x, 0.9, FRENTE)
		var abajo := Vector3(x, -alto + 0.9, FRENTE + huella * ESCALONES)
		o.barra("poste", arriba, abajo, 0.06, 0.06)
		for k in 6:
			var p := arriba.lerp(abajo, k / 5.0)
			o.caja("poste", Vector3(x - 0.03, p.y - 1.0, p.z - 0.03), Vector3(x + 0.03, p.y, p.z + 0.03))
	# Letras al pie de la jardinera.
	o.caja("tinaco", Vector3(-19, SUELO, 18.0), Vector3(-7.5, -2.7, 19.0))
	o.letrero(CLARO, "TLAQNÁ", Vector3(-13.2, -1.3, 18.5), 2.3, 0.4)
	o.letrero("tela_roja", "CENTRO CULTURAL", Vector3(-13.2, -3.2, 19.05), 0.6, 0.08)
	# Marquesina de vidrio sobre la entrada, con sus puntales.
	o.caja("mosaico_verde", Vector3(8, 3.35, -1.5), Vector3(27, 3.42, 8))
	for k in 11:
		var x := lerpf(8.0, 27.0, k / 10.0)
		o.barra(CLARO, Vector3(x, 3.1, -1.5), Vector3(x, 3.1, 8.0), 0.1, 0.25)
	for z: float in [1.6, 7.9]:
		o.barra(CLARO, Vector3(8, 3.0, z), Vector3(27, 3.0, z), 0.14, 0.2)
	for x: float in [10.0, 25.0]:
		for d: float in [-1.6, 1.6]:
			o.barra(CLARO, Vector3(x, 0, 4.5), Vector3(x + d, 3.05, 4.5 + d), 0.22, 0.22)
	for k in 8:
		var x := 9.5 + k * 2.2
		o.copa(PIEDRA, Vector3(x, 0, 10.4), 0.9)


## Dos plataformas blancas voladas en la esquina norte.
static func _terraza(o: Obra, detalle: bool) -> void:
	for t: Array in [[Vector3(-42, 3.3, -20), Vector3(-26.9, PISO_ALTO, -5)], [Vector3(-46, -0.9, -7), Vector3(-32, 0.1, 6)]]:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		o.caja(CLARO, a, b)
		for m: Array in [[a.x, b.x, a.z, a.z + 0.2], [a.x, b.x, b.z - 0.2, b.z], [a.x, a.x + 0.2, a.z, b.z]]:
			o.caja(CLARO, Vector3(m[0], b.y, m[2]), Vector3(m[1], b.y + 0.45, m[3]))
		if detalle:
			for z: float in [a.z + 0.1, b.z - 0.1]:
				o.barandal(a.x + 0.1, b.x, b.y + 0.45, z, 0.6, 1.4)
	o.caja(PIEDRA, Vector3(-41, PISO_ALTO, -18), Vector3(-36, PISO_ALTO + 2.3, -13))
	# Puntales en V.
	for z: float in [-6.2, 4.5]:
		for d: float in [-2.2, 2.2]:
			o.barra(CLARO, Vector3(-37, 0.1, -6.2), Vector3(-37 + d, 3.3, -6.2 - absf(z - 4.5) * 0.5), 0.4, 0.4)
			o.barra(CLARO, Vector3(-41, -6.5, z), Vector3(-41 + d, -0.9, z), 0.45, 0.45)
	# Paso hacia la explanada.
	o.caja(CLARO, Vector3(-32, -0.4, -4), Vector3(-30, 0.0, 3))


## Basamento curvo de piedra al norte, con el tambor y el muro alto.
static func _tambor(o: Obra, detalle: bool) -> void:
	o.levantar(PIEDRA, PackedVector2Array([Vector2(-44, 40), Vector2(-28, 40), Vector2(-28, 94), Vector2(-35, 90),
		Vector2(-41, 81), Vector2(-44, 70), Vector2(-45, 57)]), SUELO - 1.0, 0.3)
	o.caja(PIEDRA, Vector3(-36, SUELO, -39), Vector3(-29.5, 8.5, -35.5))
	o.caja(CLARO, Vector3(-43, 0.3, -47), Vector3(-29.5, 2.6, -41))
	o.caja("cupula_roja", Vector3(-42.6, 2.6, -46.6), Vector3(-29.9, 2.7, -41.4))
	# La planta es ovalada: 14 por 27 m.
	o.lugar = Transform3D(Basis.IDENTITY.scaled(Vector3(7.0, 1.0, 13.5)), Vector3(-37.0, 0, -57.6))
	var lados := 40 if detalle else 14
	o.tornear(PIEDRA, PackedVector2Array([Vector2(0.92, SUELO), Vector2(1.0, 7.4), Vector2(0.93, 7.4), Vector2(0.93, 6.2)]), Vector3.ZERO, lados)
	o.tornear("cupula_roja", PackedVector2Array([Vector2(0.94, 6.2), Vector2(0.0, 6.6)]), Vector3.ZERO, lados, false)
	o.lugar = Transform3D.IDENTITY


## Torre de antenas, de celosía.
static func _torre(o: Obra, detalle: bool) -> void:
	var pie := Vector3(33, SUELO, 10)
	var medio := 0.9
	var tope := 25.0
	var esquinas := [Vector3(medio, 0, medio), Vector3(-medio, 0, medio), Vector3(-medio, 0, -medio), Vector3(medio, 0, -medio)]
	for e: Vector3 in esquinas:
		o.caja(CLARO, pie + e - Vector3(0.09, 0, 0.09), Vector3(pie.x + e.x + 0.09, tope, pie.z + e.z + 0.09))
	if not detalle:
		return
	var n := 14
	for k in n:
		var y0 := lerpf(-3.0, tope - 0.2, float(k) / n) - SUELO
		var y1 := lerpf(-3.0, tope - 0.2, float(k + 1) / n) - SUELO
		for l in 4:
			var a: Vector3 = pie + esquinas[l]
			var b: Vector3 = pie + esquinas[(l + 1) % 4]
			o.barra(CLARO, a + Vector3.UP * y0, b + Vector3.UP * y1, 0.07, 0.07)
			o.barra(CLARO, a + Vector3.UP * y1, b + Vector3.UP * y1, 0.07, 0.07)
	for y: float in [19.0, 22.5]:
		for l in 4:
			var c: Vector3 = pie + (esquinas[l] as Vector3) * 1.35
			o.caja("farol", Vector3(c.x - 0.15, y, c.z - 0.15), Vector3(c.x + 0.15, y + 1.8, c.z + 0.15))
