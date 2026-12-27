extends RefCounted
## Centro Recreativo Xalapeño: casa de un piso con portada de piedra y patio de
## arcos con fuente. Se entra caminando. La fachada larga da al sureste.
##
## La planta es de OpenStreetMap; el suelo, los techos y el lugar del patio, del
## LiDAR de INEGI. Lo demás se modeló viendo fotografías de Tattaglia2001 y
## Koffermejia en Wikimedia Commons, y sus medidas son estimadas. La sala entre la
## entrada y el patio es supuesta.

const Obra := preload("res://landmarks/comun.gd")

# Extremo izquierdo de la fachada, al nivel del piso del patio.
const ESTE := 718295.2
const NORTE := 2160618.6
const ALTURA := 1381.3
const ROTACION_Y := 0.6913
const REEMPLAZA: Array[String] = ["way/999323131"]
## Banqueta frente a la puerta, en (x, fondo).
const DESPEJA: Array[Array] = [
	[Vector2(25.2, -2.6), Vector2(29.2, -2.6), Vector2(29.2, 0.0), Vector2(25.2, 0.0)],
]
## El terreno sube hacia el fondo; sin esto taparía el patio.
const REBAJA: Array[Array] = [
	[Vector3(1.0, -1.6, -6.0), Vector3(24.0, -1.6, -6.0), Vector3(24.0, -1.6, -24.6), Vector3(1.0, -1.6, -24.6)],
]

const MURO := "muro_coral"
const BAJO := "muro_carmin"
const CLARO := "moldura_blanca"
const CIMIENTO := -2.6

# Contorno en (x, fondo), antihorario visto desde arriba.
const A := Vector2(0.0, 0.0)
const B := Vector2(29.8, 0.0)
const D := Vector2(33.24, 6.77)
const E := Vector2(33.68, 26.9)
const F := Vector2(0.07, 24.86)
const PATIO := Rect2(5.5, 10.7, 10.0, 10.3)
# Muros de adentro: corredores alrededor del patio y sala a su derecha.
const IZQ := 2.8
const FRENTE := 7.2
const FONDO := 23.6
const SALA := 18.3

const PUERTA := 27.2     # centro, en x
const CLARO_PUERTA := 1.6
const CALLE := -0.85     # banqueta frente a la puerta
const UMBRAL := -0.55
const ESCALON_PATIO := 0.15

# Techo: alero de la calle, caballete y alero del patio, como (x, fondo) y altura.
const ALERO: Array[Vector3] = [Vector3(-0.1, -0.7, 3.95), Vector3(30.23, -0.7, 3.95), Vector3(33.93, 6.59, 3.95),
	Vector3(34.38, 27.05, 3.95), Vector3(-0.1, 25.0, 3.95)]
const CABALLETE: Array[Vector3] = [Vector3(2.8, 5.4, 5.6), Vector3(24.5, 5.4, 5.9), Vector3(24.5, 22.9, 5.8), Vector3(2.8, 22.9, 5.4)]
const ALERO_PATIO: Array[Vector3] = [Vector3(6.1, 11.3, 3.75), Vector3(14.9, 11.3, 3.75), Vector3(14.9, 20.4, 3.75), Vector3(6.1, 20.4, 3.75)]
const GRUESO_TECHO := 0.14


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "CentroRecreativo"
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
	_techo(o)
	_muros(o, detalle)
	_portada(o, detalle)
	_piso(o)
	_arqueria(o, detalle)
	_interior(o, detalle)
	_fuente(o, detalle)
	if detalle:
		_ventanas(o)
		_vigas(o)
		_macetas(o)
	return o


# --- Techo ---

## Triángulos del techo en (x, fondo, altura), antihorarios vistos desde arriba.
static func _caras_techo() -> Array:
	var a := ALERO
	var c := CABALLETE
	var p := ALERO_PATIO
	return [
		[a[0], a[1], c[1]], [a[0], c[1], c[0]],
		[a[1], a[2], c[1]],
		[a[2], a[3], c[2]], [a[2], c[2], c[1]],
		[a[3], a[4], c[3]], [a[3], c[3], c[2]],
		[a[4], a[0], c[0]], [a[4], c[0], c[3]],
		[c[0], c[1], p[1]], [c[0], p[1], p[0]],
		[c[1], c[2], p[2]], [c[1], p[2], p[1]],
		[c[2], c[3], p[3]], [c[2], p[3], p[2]],
		[c[3], c[0], p[0]], [c[3], p[0], p[3]],
	]


static func _v(p: Vector3, baja := 0.0) -> Vector3:
	return Vector3(p.x, p.z - baja, -p.y)


static func _techo(o: Obra) -> void:
	for t: Array in _caras_techo():
		o.tri("teja", _v(t[0]), _v(t[1]), _v(t[2]))
		o.tri("madera", _v(t[0], GRUESO_TECHO), _v(t[2], GRUESO_TECHO), _v(t[1], GRUESO_TECHO))
	# Canto y canalón: rojo por la calle y por el patio.
	for k in ALERO.size():
		_canto(o, ALERO[k], ALERO[(k + 1) % ALERO.size()])
	for k in ALERO_PATIO.size():
		_canto(o, ALERO_PATIO[(k + 1) % 4], ALERO_PATIO[k])


static func _canto(o: Obra, a: Vector3, b: Vector3) -> void:
	o.cuadro(BAJO, _v(a, GRUESO_TECHO), _v(b, GRUESO_TECHO), _v(b), _v(a))
	o.barra(BAJO, _v(a, 0.17), _v(b, 0.17), 0.15, 0.13)


## Altura del techo por abajo en un punto de la planta.
static func _alto(p: Vector2) -> float:
	for t: Array in _caras_techo():
		var a := Vector2(t[0].x, t[0].y)
		var u := Vector2(t[1].x, t[1].y) - a
		var v := Vector2(t[2].x, t[2].y) - a
		var w := p - a
		var area := u.cross(v)
		var s := w.cross(v) / area
		var r := u.cross(w) / area
		if s >= -0.0001 and r >= -0.0001 and s + r <= 1.0001:
			return t[0].z + s * (t[1].z - t[0].z) + r * (t[2].z - t[0].z) - GRUESO_TECHO
	return ALERO[0].z - GRUESO_TECHO


# --- Muros ---

## Pone los ejes de la obra sobre el muro de `a` a `b`: x a lo largo y z afuera.
static func _sobre(o: Obra, a: Vector2, b: Vector2) -> void:
	var d := (b - a).normalized()
	var x := Vector3(d.x, 0, -d.y)
	o.lugar = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3(a.x, 0, -a.y))


## Muro de `a` a `b`, desde y0 hasta el techo. El grueso va hacia adentro.
static func _lienzo(o: Obra, material: String, a: Vector2, b: Vector2, y0: float, grueso: float) -> void:
	_sobre(o, a, b)
	var largo := a.distance_to(b)
	var pasos := maxi(1, ceili(largo / 0.6))
	var dentro := (b - a).normalized().orthogonal()
	if dentro.dot(Vector2(-(b - a).y, (b - a).x)) < 0.0:
		dentro = -dentro
	var figura := PackedVector2Array([Vector2(0, y0), Vector2(largo, y0)])
	for k in range(pasos, -1, -1):
		var p := a.lerp(b, float(k) / pasos)
		# Un poco dentro de la teja, para no dejar rendija ni asomarse.
		var tope := INF
		for c: float in [-0.5, 0.0, 0.5]:
			var q := a.lerp(b, clampf((k + c) / pasos, 0.0, 1.0))
			tope = minf(tope, minf(_alto(q), _alto(q + dentro * grueso)) + 0.05)
		figura.append(Vector2(largo * k / pasos, tope))
	o.extruir(material, figura, -grueso, 0.0)
	o.lugar = Transform3D.IDENTITY


## Altura de la banqueta junto a la fachada: baja hacia la esquina.
static func _banqueta(p: Vector2) -> float:
	return lerpf(0.5, -0.9, clampf(p.x / B.x, 0.0, 1.0))


static func _muros(o: Obra, detalle: bool) -> void:
	var medio := CLARO_PUERTA / 2.0 + 0.1
	for tramo: Array in [[A, Vector2(PUERTA - medio, 0)], [Vector2(PUERTA + medio, 0), B], [B, D], [D, E], [E, F], [F, A]]:
		_lienzo(o, MURO, tramo[0], tramo[1], CIMIENTO, 0.5)
		_sobre(o, tramo[0], tramo[1])
		var largo: float = tramo[0].distance_to(tramo[1])
		var orilla := PackedVector2Array([Vector2(0, CIMIENTO), Vector2(largo, CIMIENTO),
			Vector2(largo, _banqueta(tramo[1]) + 1.05), Vector2(0, _banqueta(tramo[0]) + 1.05)])
		o.extruir(BAJO, orilla, 0.0, 0.025)
		o.lugar = Transform3D.IDENTITY
	# Lo que va sobre la puerta.
	_lienzo(o, MURO, Vector2(PUERTA - medio, 0), Vector2(PUERTA + medio, 0), 2.6, 0.45)
	if detalle:
		# Bajada de agua en la esquina.
		_sobre(o, A, B)
		o.barra(BAJO, Vector3(29.55, 0.3, 0.07), Vector3(29.55, 3.75, 0.07), 0.09, 0.09)
		o.lugar = Transform3D.IDENTITY


static func _portada(o: Obra, detalle: bool) -> void:
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(PUERTA, 0, 0))
	var m := CLARO_PUERTA / 2.0
	for lado: float in [-1.0, 1.0]:
		var x0 := minf(lado * m, lado * (m + 0.5))
		o.caja("cantera", Vector3(x0, CIMIENTO, -0.5), Vector3(x0 + 0.5, 2.4, 0.12))
		# Basa y capitel.
		o.caja("cantera", Vector3(x0 - 0.05, CIMIENTO, 0.0), Vector3(x0 + 0.55, -0.15, 0.22))
		o.caja("cantera", Vector3(x0 - 0.04, 2.28, 0.0), Vector3(x0 + 0.54, 2.42, 0.18))
	o.caja("cantera", Vector3(-m - 0.5, 2.4, -0.5), Vector3(m + 0.5, 3.2, 0.12))
	o.cornisa("cantera", Rect2(-m - 0.5, -0.2, 2.0 * m + 1.0, 0.32), 3.2, 0.24, 0.16)
	# Dos escalones a la calle; el de abajo sale a la banqueta.
	o.caja("cantera", Vector3(-m, CIMIENTO, -0.5), Vector3(m, -0.7, 0.3))
	o.caja("cantera", Vector3(-m, CIMIENTO, -0.5), Vector3(m, UMBRAL, -0.05))
	if not detalle:
		o.lugar = Transform3D.IDENTITY
		return
	# Tablero labrado: roseta al centro y guías a los lados.
	o.caja("cantera", Vector3(-0.95, 2.72, 0.12), Vector3(0.95, 3.08, 0.15))
	for x: float in [-0.7, -0.35, 0.0, 0.35, 0.7]:
		var r := 0.13 if x == 0.0 else 0.08
		o.lugar = Transform3D(Obra.DE_FRENTE, Vector3(PUERTA + x, 2.9, 0.14))
		o.tornear("cantera", PackedVector2Array([Vector2(r, 0), Vector2(r * 0.8, 0.04), Vector2(r * 0.4, 0.02), Vector2(0, 0.05)]), Vector3.ZERO, 8)
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(PUERTA, 0, 0))
	o.caja("cantera", Vector3(-0.025, 2.46, 0.12), Vector3(0.025, 2.68, 0.15))
	o.caja("cantera", Vector3(-0.08, 2.58, 0.12), Vector3(0.08, 2.62, 0.15))
	# Hojas abiertas hacia adentro.
	for lado: float in [-1.0, 1.0]:
		var x := lado * (m + 0.02)
		o.caja("madera", Vector3(minf(x, x + lado * 0.07), UMBRAL, -1.3), Vector3(maxf(x, x + lado * 0.07), 2.35, -0.5))
	# Placa.
	o.caja("herreria", Vector3(-2.45, 1.65, 0.0), Vector3(-1.6, 2.1, 0.04))
	o.letrero("cantera", "Centro", Vector3(-2.02, 1.97, 0.045), 0.13, 0.02)
	o.letrero("cantera", "del Arte", Vector3(-2.02, 1.78, 0.045), 0.13, 0.02)
	o.lugar = Transform3D.IDENTITY


## Ventana con reja de jaula, centrada en `x` de los ejes puestos.
static func _reja(o: Obra, x: float, y0: float, y1: float, ancho: float) -> void:
	var m := ancho / 2.0
	o.caja(BAJO, Vector3(x - m - 0.1, y0 - 0.1, 0), Vector3(x + m + 0.1, y1 + 0.1, 0.035))
	o.caja("madera", Vector3(x - m, y0, 0), Vector3(x + m, y1, 0.05))
	for lado: float in [-1.0, 1.0]:
		for y: float in [y0 + 0.12, lerpf(y0, y1, 0.42), lerpf(y0, y1, 0.72)]:
			var c := x + lado * m * 0.5
			o.caja("madera", Vector3(c - m * 0.36, y, 0.05), Vector3(c + m * 0.36, y + (y1 - y0) * 0.24, 0.075))
	o.caja("cantera", Vector3(x - m - 0.12, y0 - 0.12, 0), Vector3(x + m + 0.12, y0 - 0.02, 0.26))
	for k in 9:
		var c := x + lerpf(-m, m, k / 8.0)
		o.caja("herreria", Vector3(c - 0.01, y0, 0.2), Vector3(c + 0.01, y1, 0.22))
	for k in 6:
		var y := lerpf(y0 + 0.05, y1 - 0.03, k / 5.0)
		o.caja("herreria", Vector3(x - m - 0.02, y, 0.19), Vector3(x + m + 0.02, y + 0.03, 0.225))
		for lado: float in [-1.0, 1.0]:
			o.caja("herreria", Vector3(x + lado * m - 0.015, y, 0.0), Vector3(x + lado * m + 0.015, y + 0.03, 0.2))


static func _ventanas(o: Obra) -> void:
	_sobre(o, A, B)
	for x: float in [3.6, 7.5, 11.4, 15.3, 19.2, 23.1]:
		_reja(o, x, maxf(0.15, _banqueta(Vector2(x, 0)) + 0.4), 2.5, 1.25)
	_sobre(o, B, D)
	_reja(o, 5.4, -0.05, 2.2, 1.35)
	var ojo := o.lugar * Transform3D(Obra.DE_FRENTE, Vector3(1.7, 2.0, 0.0))
	o.lugar = ojo
	o.tornear(BAJO, PackedVector2Array([Vector2(0.52, 0), Vector2(0.52, 0.04), Vector2(0.3, 0.04)]), Vector3.ZERO, 20)
	o.tornear("vidrio", PackedVector2Array([Vector2(0.31, 0.015), Vector2(0.0, 0.015)]), Vector3.ZERO, 20)
	_sobre(o, B, D)
	for k in 3:
		var c := lerpf(-0.16, 0.16, k / 2.0)
		o.caja("herreria", Vector3(1.7 + c - 0.01, 1.72, 0.03), Vector3(1.7 + c + 0.01, 2.28, 0.05))
		o.caja("herreria", Vector3(1.42, 2.0 + c - 0.01, 0.03), Vector3(1.98, 2.0 + c + 0.01, 0.05))
	_sobre(o, D, E)
	for x: float in [3.0, 8.5, 14.0]:
		_reja(o, x, 0.2, 2.2, 1.1)
	o.lugar = Transform3D.IDENTITY


# --- Patio y corredores ---

static func _planta(x0: float, f0: float, x1: float, f1: float) -> PackedVector2Array:
	return Obra.rectangulo(x0, f0, x1, f1)


static func _piso(o: Obra) -> void:
	var p := PATIO
	var alto := -0.3
	# Corredores y sala, en franjas alrededor del patio.
	o.levantar("cantera", _planta(IZQ, FRENTE, SALA, p.position.y), alto, 0.0)
	o.levantar("cantera", _planta(IZQ, p.end.y, SALA, FONDO), alto, 0.0)
	o.levantar("cantera", _planta(IZQ, p.position.y, p.position.x, p.end.y), alto, 0.0)
	o.levantar("cantera", _planta(p.end.x, p.position.y, SALA, p.end.y), alto, 0.0)
	o.levantar("cantera", PackedVector2Array([Vector2(SALA, FRENTE), Vector2(32.8, FRENTE), Vector2(33.1, FONDO), Vector2(SALA, FONDO)]), alto, 0.0)
	o.levantar("cantera", _planta(p.position.x, p.position.y, p.end.x, p.end.y), alto - ESCALON_PATIO, -ESCALON_PATIO)
	# Zaguán: del umbral al piso, en cuatro escalones.
	var izq := PUERTA - 1.7
	var der := PUERTA + 1.7
	o.levantar("cantera", _planta(izq, 0.5, der, 3.2), CIMIENTO, UMBRAL)
	for k in 4:
		var f := 3.2 + 0.35 * k
		o.levantar("cantera", _planta(izq, f, der, f + 0.35 if k < 3 else FRENTE), CIMIENTO, UMBRAL * (1.0 - (k + 1) / 4.0))


## Columna de piedra con basa cuadrada, de pie en el piso del corredor.
static func _columna(o: Obra, x: float, f: float, detalle: bool) -> void:
	var c := Vector3(x, 0, -f)
	o.caja("cantera", c + Vector3(-0.26, -0.3, -0.26), c + Vector3(0.26, 0.16, 0.26))
	o.tornear("cantera", PackedVector2Array([Vector2(0.25, 0.16), Vector2(0.25, 0.22), Vector2(0.2, 0.3), Vector2(0.18, 1.72),
		Vector2(0.22, 1.75), Vector2(0.19, 1.8), Vector2(0.27, 1.92)]), c, 12 if detalle else 6)
	o.caja("cantera", c + Vector3(-0.29, 1.9, -0.29), c + Vector3(0.29, 2.02, 0.29))


static func _arqueria(o: Obra, detalle: bool) -> void:
	var p := PATIO
	var esquinas: Array[Vector2] = [Vector2(p.end.x, p.position.y), p.position, Vector2(p.position.x, p.end.y), p.end]
	for k in 4:
		var a := esquinas[k]
		var b := esquinas[(k + 1) % 4]
		var largo := a.distance_to(b)
		var paso := largo / 3.0
		for n in 3:
			_sobre(o, a, b)
			var ejes := o.lugar * Transform3D(Basis.IDENTITY, Vector3(paso * (n + 0.5), 2.0, 0))
			o.lugar = ejes
			o.muro_con_vano(MURO, paso, 1.92, paso - 0.5, (paso - 0.5) / 2.0, 0.0, -0.2, 0.2)
			o.lugar = Transform3D.IDENTITY
			var c := a.lerp(b, n / 3.0)
			_columna(o, c.x, c.y, detalle)


## Muro con arcos hasta el piso, de `a` a `b`, y cerrado hasta el techo.
static func _arcos(o: Obra, a: Vector2, b: Vector2, cuantos: int, detalle: bool) -> void:
	var paso := a.distance_to(b) / cuantos
	var alto := 3.4
	for n in cuantos:
		_sobre(o, a, b)
		o.lugar = o.lugar * Transform3D(Basis.IDENTITY, Vector3(paso * (n + 0.5), 0, 0))
		var ancho := minf(paso - 0.8, 3.0)
		o.muro_con_vano(CLARO, paso, alto, ancho, 3.0, 0.0, -0.4, 0.0)
		if detalle:
			# Un poco más angosto que el vano, para que no se encimen.
			o.marco(MURO, ancho - 0.04, 2.98, 0.0, 0.24, -0.43, 0.03)
	o.lugar = Transform3D.IDENTITY
	_lienzo(o, CLARO, a, b, alto, 0.4)


static func _interior(o: Obra, detalle: bool) -> void:
	# El muro del corredor izquierdo, el del fondo y el del frente. El grueso queda detrás.
	var pi := Vector2(IZQ, FRENTE)
	var pf := Vector2(IZQ, FONDO)
	var lados := [[pi, pf], [pf, Vector2(33.1, FONDO)], [Vector2(PUERTA - 0.95, FRENTE), pi], [Vector2(32.9, FRENTE), Vector2(PUERTA + 0.95, FRENTE)]]
	for l: Array in lados:
		# Aquí el lado de afuera mira al patio, así que el muro crece hacia atrás.
		_lienzo(o, CLARO, l[0], l[1], -0.3, 0.3)
		_sobre(o, l[0], l[1])
		o.caja(BAJO, Vector3(0, 0, 0), Vector3(l[0].distance_to(l[1]), 0.75, 0.02))
	o.lugar = Transform3D.IDENTITY
	_lienzo(o, CLARO, Vector2(PUERTA + 0.95, FRENTE), Vector2(PUERTA - 0.95, FRENTE), 3.35, 0.3)
	# Cara interior del muro derecho de la sala.
	_lienzo(o, CLARO, Vector2(33.12, FONDO), Vector2(32.75, FRENTE), -0.3, 0.1)
	# Entre el corredor y la sala: un paso al frente y tres arcos.
	_arcos(o, Vector2(SALA, FONDO), Vector2(SALA, FRENTE), 4, detalle)
	# Zaguán.
	for lado: float in [-1.0, 1.0]:
		var x := PUERTA + lado * 1.7
		var a := Vector2(x, 0.5)
		var b := Vector2(x, FRENTE)
		if lado > 0.0:
			_lienzo(o, CLARO, b, a, CIMIENTO, 0.15)
		else:
			_lienzo(o, CLARO, a, b, CIMIENTO, 0.15)
	if not detalle:
		return
	# Cancel con abanico, hojas abiertas.
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(PUERTA, 0, -FRENTE))
	o.caja("madera", Vector3(-0.95, 2.25, -0.05), Vector3(0.95, 2.35, 0.05))
	for k in 7:
		var g := PI * (k + 0.5) / 7.0
		o.barra("herreria", Vector3(0, 2.35, 0), Vector3(cos(g) * 0.9, 2.35 + sin(g) * 0.9, 0), 0.03, 0.03)
	o.muro_con_vano(CLARO, 1.92, 3.37, 1.76, 3.22, 0.0, -0.02, 0.28)
	o.marco("madera", 1.7, 3.19, 0.0, 0.08, -0.05, 0.05)
	for lado: float in [-1.0, 1.0]:
		var x := lado * 0.9
		o.caja("madera", Vector3(minf(x, x + lado * 0.06), 0, -0.95), Vector3(maxf(x, x + lado * 0.06), 2.25, 0.0))
	# Puertas de los cuartos y bancas de los corredores.
	_sobre(o, pi, pf)
	for x: float in [3.0, 8.3, 13.4]:
		_puerta(o, x)
	for x: float in [5.6, 10.9]:
		_banca(o, x)
	_sobre(o, pf, Vector2(33.1, FONDO))
	for x: float in [4.4, 11.0]:
		_puerta(o, x)
	_banca(o, 7.7)
	_sobre(o, Vector2(PUERTA - 0.95, FRENTE), pi)
	for x: float in [11.0, 16.0, 21.0]:
		_puerta(o, x)
	_banca(o, 13.5)
	o.lugar = Transform3D.IDENTITY
	# Obra gráfica en la sala; dibujos inventados.
	_sobre(o, Vector2(33.12, FONDO), Vector2(32.75, FRENTE))
	for k in 7:
		var x := 2.0 + k * 2.1
		var ancho := 0.45 if k % 2 else 0.6
		o.caja("madera", Vector3(x - ancho / 2.0 - 0.04, 1.3, 0), Vector3(x + ancho / 2.0 + 0.04, 2.1, 0.03))
		o.caja("farol", Vector3(x - ancho / 2.0, 1.34, 0.03), Vector3(x + ancho / 2.0, 2.06, 0.035))
		o.tri("sombra", Vector3(x - ancho * 0.3, 1.45, 0.037), Vector3(x + ancho * 0.3, 1.45, 0.037), Vector3(x + ancho * (0.2 - 0.07 * k), 1.95, 0.037))
	o.lugar = Transform3D.IDENTITY


static func _puerta(o: Obra, x: float) -> void:
	o.caja(MURO, Vector3(x - 0.65, 0, 0), Vector3(x + 0.65, 2.4, 0.03))
	o.caja("madera", Vector3(x - 0.5, 0, 0), Vector3(x + 0.5, 2.25, 0.05))
	for lado: float in [-1.0, 1.0]:
		for y: float in [0.2, 1.2]:
			o.caja("madera", Vector3(x + lado * 0.25 - 0.17, y, 0.05), Vector3(x + lado * 0.25 + 0.17, y + 0.85, 0.075))


static func _banca(o: Obra, x: float) -> void:
	o.caja("madera", Vector3(x - 0.8, 0.4, 0.05), Vector3(x + 0.8, 0.47, 0.45))
	for lado: float in [-0.7, 0.7]:
		o.caja("madera", Vector3(x + lado - 0.05, 0, 0.08), Vector3(x + lado + 0.05, 0.4, 0.42))


## Vigas a la vista en los corredores y canecillos bajo el alero de la calle.
static func _vigas(o: Obra) -> void:
	var p := PATIO
	for k in 21:
		var x := lerpf(p.position.x + 0.2, p.end.x - 0.2, k / 20.0)
		_viga(o, Vector2(x, 11.2), Vector2(x, FRENTE))
		_viga(o, Vector2(x, 20.5), Vector2(x, FONDO - 0.7))
		var f := lerpf(p.position.y + 0.2, p.end.y - 0.2, k / 20.0)
		_viga(o, Vector2(6.0, f), Vector2(IZQ, f))
		_viga(o, Vector2(15.0, f), Vector2(SALA, f))
	for tramo: Array in [[A, B], [B, D], [D, E]]:
		var a: Vector2 = tramo[0]
		var b: Vector2 = tramo[1]
		var d := (b - a).normalized()
		var fuera := Vector2(d.y, -d.x)
		var n := int(a.distance_to(b) / 0.5)
		for k in n:
			var c := a.lerp(b, (k + 0.5) / n)
			_viga(o, c + fuera * 0.58, c)


static func _viga(o: Obra, a: Vector2, b: Vector2) -> void:
	var ha := _alto(a)
	var hb := _alto(b)
	# En las esquinas del patio el techo se dobla: la viga baja para no atravesarlo.
	var baja := 0.0
	for k in 5:
		baja = maxf(baja, lerpf(ha, hb, k / 4.0) - _alto(a.lerp(b, k / 4.0)))
	o.barra("madera", Vector3(a.x, ha - 0.13 - baja, -a.y), Vector3(b.x, hb - 0.13 - baja, -b.y), 0.1, 0.13)


## Fuente de piedra: gradas lobuladas, pila de ocho lados y surtidor.
static func _fuente(o: Obra, detalle: bool) -> void:
	var c := Vector3(PATIO.get_center().x, -ESCALON_PATIO, -PATIO.get_center().y)
	for grada: Array in [[2.35, 0.0, 0.14], [2.0, 0.14, 0.28]]:
		var planta := PackedVector2Array()
		var n := 32 if detalle else 8
		for k in n:
			var g := TAU * k / n
			var r: float = grada[0] * (1.0 - 0.13 * absf(sin(2.0 * g)) if detalle else 0.95)
			planta.append(Vector2(c.x + cos(g) * r, -c.z + sin(g) * r))
		o.levantar("cantera", planta, c.y + grada[1] - (0.2 if grada[1] == 0.0 else 0.0), c.y + grada[2])
	o.tornear("cantera", PackedVector2Array([Vector2(1.45, 0.28), Vector2(1.45, 0.4), Vector2(1.36, 0.45), Vector2(1.36, 0.95), Vector2(1.47, 1.0),
		Vector2(1.47, 1.1), Vector2(1.2, 1.1), Vector2(1.2, 0.85)]), c, 8, false)
	o.tornear("vidrio", PackedVector2Array([Vector2(1.22, 0.92), Vector2(0.0, 0.92)]), c, 8, false)
	o.tornear("cantera", PackedVector2Array([Vector2(0.24, 0.85), Vector2(0.24, 1.0), Vector2(0.14, 1.1), Vector2(0.17, 1.35), Vector2(0.11, 1.55),
		Vector2(0.42, 1.7), Vector2(0.44, 1.78), Vector2(0.34, 1.74), Vector2(0.1, 1.72), Vector2(0.07, 1.95), Vector2(0.0, 2.0)]), c, 12 if detalle else 6)


static func _macetas(o: Obra) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var p := PATIO
	var sitios: Array[Vector3] = []
	for k in 3:
		for lado: float in [-0.75, 0.75]:
			var t := (k + 0.5) / 3.0
			# Junto a las columnas, sin tapar el paso por el centro de cada arco.
			sitios.append(Vector3(lerpf(p.position.x, p.end.x, t) + lado * 1.3, 0.0, p.position.y + 0.45))
			sitios.append(Vector3(lerpf(p.position.x, p.end.x, t) + lado * 1.3, 0.0, p.end.y - 0.45))
			sitios.append(Vector3(p.position.x + 0.45, 0.0, lerpf(p.position.y, p.end.y, t) + lado * 1.3))
	for s in sitios:
		var alto := r.randf_range(0.32, 0.5)
		var c := Vector3(s.x, -ESCALON_PATIO, -s.z)
		o.tornear("muro_naranja", PackedVector2Array([Vector2(0.0, 0.0), Vector2(alto * 0.36, 0.0), Vector2(alto * 0.5, alto * 0.86), Vector2(alto * 0.56, alto * 0.86),
			Vector2(alto * 0.56, alto), Vector2(alto * 0.46, alto), Vector2(0.0, alto * 0.92)]), c, 10)
		var hojas := 11
		var largo := r.randf_range(0.4, 0.95)
		for k in hojas:
			var g := TAU * k / hojas + r.randf_range(-0.2, 0.2)
			var d := Vector3(cos(g), 0, sin(g))
			var ancho := Vector3(-d.z, 0, d.x) * 0.055
			var base := c + Vector3.UP * alto * 0.9
			var medio := base + d * largo * 0.35 + Vector3.UP * largo * r.randf_range(0.6, 0.9)
			var punta := base + d * largo * 0.75 + Vector3.UP * largo * r.randf_range(0.35, 0.8)
			for cara: float in [1.0, -1.0]:
				o.tri("hoja_maceta", base, medio + ancho * cara, medio - ancho * cara)
				o.tri("hoja_maceta", medio - ancho * cara, medio + ancho * cara, punta)
