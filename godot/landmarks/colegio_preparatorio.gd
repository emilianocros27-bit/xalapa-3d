extends RefCounted
## Colegio Preparatorio de Xalapa: fachada de un piso a la calle y, adentro, un
## patio hundido con corredores de hierro en tres niveles y escalera doble.
## Se recorre a pie: calle, zaguán, corredores, patio y planta alta.
##
## La planta es de OpenStreetMap; el suelo, los techos y el patio, del LiDAR de
## INEGI. Lo demás se modeló viendo fotografías de Wikimedia Commons, y sus
## medidas son estimadas. Son supuestos: la fachada poniente, el zaguán, la
## escalera a la planta alta y cuáles puertas son ventanas.

const Obra := preload("res://landmarks/comun.gd")

# Extremo oriente de la fachada, al nivel del piso de la entrada.
const ESTE := 717938.2
const NORTE := 2160691.1
const ALTURA := 1405.6
const ROTACION_Y := 3.1805
## El tercero es una carpa de feria que el mapa toma por edificio.
const REEMPLAZA: Array[String] = ["way/1065969995", "way/1065969996", "8d8a21ce-abdf-406e-af3b-70ef1c116815"]
## Banqueta frente a la puerta, en (x, fondo).
const DESPEJA: Array[Array] = [
	[Vector2(21.8, -2.4), Vector2(27.0, -2.4), Vector2(27.0, 0.0), Vector2(21.8, 0.0)],
]
## El patio y los corredores bajos quedan debajo del terreno natural.
const REBAJA: Array[Array] = [
	[Vector3(4.5, -4.4, -6.0), Vector3(41.0, -4.4, -6.0), Vector3(41.0, -4.4, -44.0), Vector3(4.5, -4.4, -44.0)],
]

const GRIS := "moldura_gris"
const ROSA := "muro_coral"
const LABRADO := "cantera"
const BLANCO := "moldura_blanca"
const HIERRO := "hierro_verde"
const PUERTA := "caoba"

const CIMIENTO := -7.0
# Contorno en (x, fondo), antihorario visto desde arriba.
const CONTORNO: Array[Vector2] = [Vector2(0, 0), Vector2(48.8, 0), Vector2(48.1, 52.2), Vector2(-2.2, 48.2)]
const EJE := 24.4         # puerta, escalera y centro del patio, en x
# Patio: norte, oriente, sur y poniente, en el sentido que deja z hacia el patio.
const PATIO: Array[Vector2] = [Vector2(36.0, 11.2), Vector2(12.8, 11.2), Vector2(12.8, 38.7), Vector2(36.0, 38.7)]
const TRAMOS := 5
const CORREDOR := 3.2
const PARED := 0.3
const SUELO := -3.4       # patio
const BAJO := -3.28       # corredores de abajo
const ALTO := 3.9         # planta alta
const TECHO := 7.8
const LOSA := 0.35
const CORNISA := 7.7      # de la calle
const CALLE := -0.5       # frente a la puerta
const PELDANO := 0.17
const HUELLA := 0.3


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "ColegioPreparatorio"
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
	_fachada(o, detalle)
	_portada(o, detalle)
	_costados(o, detalle)
	_pisos(o)
	for lado in 4:
		_lado(o, lado, detalle)
	_zaguan(o, detalle)
	_escalera_doble(o, detalle)
	if detalle:
		_escalera_alta(o)
	return o


# --- Ayudas ---

## Pone los ejes de la obra sobre la línea de `a` a `b`: x a lo largo y z afuera.
static func _sobre(o: Obra, a: Vector2, b: Vector2) -> void:
	var d := (b - a).normalized()
	var x := Vector3(d.x, 0, -d.y)
	o.lugar = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3(a.x, 0, -a.y))


## Franja de arco rebajado, centrada en x, con el arranque en `y`.
static func _arco(o: Obra, material: String, x: float, y: float, ancho: float, flecha: float, grueso: float, z0: float, z1: float, pasos := 8) -> void:
	var figura := PackedVector2Array()
	for k in pasos + 1:
		var t := 2.0 * k / pasos - 1.0
		figura.append(Vector2(x + t * ancho / 2.0, y + flecha * (1.0 - t * t)))
	for k in range(pasos, -1, -1):
		var t := 2.0 * k / pasos - 1.0
		figura.append(Vector2(x + t * ancho / 2.0, y + grueso + flecha * (1.0 - t * t)))
	o.extruir(material, figura, z0, z1)


## Hueco de arco rebajado, lleno.
static func _hoja(o: Obra, material: String, x: float, y0: float, y1: float, ancho: float, flecha: float, z0: float, z1: float) -> void:
	var figura := PackedVector2Array([Vector2(x - ancho / 2.0, y0), Vector2(x + ancho / 2.0, y0)])
	for k in 5:
		var t := 1.0 - k / 2.0
		figura.append(Vector2(x + t * ancho / 2.0, y1 - flecha * t * t))
	o.extruir(material, figura, z0, z1)


static func _aro(o: Obra, material: String, x: float, y: float, radio: float, grueso: float, z0: float, z1: float, lados: int) -> void:
	for k in lados:
		var u := Vector2.from_angle(TAU * k / lados)
		var v := Vector2.from_angle(TAU * (k + 1) / lados)
		var c := Vector2(x, y)
		var a := c + u * radio
		var b := c + v * radio
		var d := c + u * (radio - grueso)
		var e := c + v * (radio - grueso)
		o.cuadro(material, Vector3(d.x, d.y, z1), Vector3(a.x, a.y, z1), Vector3(b.x, b.y, z1), Vector3(e.x, e.y, z1))
		o.cuadro(material, Vector3(a.x, a.y, z0), Vector3(d.x, d.y, z0), Vector3(e.x, e.y, z0), Vector3(b.x, b.y, z0))
		o.cuadro(material, Vector3(a.x, a.y, z1), Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(b.x, b.y, z1))
		o.cuadro(material, Vector3(d.x, d.y, z0), Vector3(d.x, d.y, z1), Vector3(e.x, e.y, z1), Vector3(e.x, e.y, z0))


## Antepecho calado de x0 a x1, con el pie en `y`.
static func _calado(o: Obra, material: String, x0: float, x1: float, y: float, alto: float, z: float, lados: int, detalle: bool) -> void:
	if not detalle:
		o.caja(material, Vector3(x0, y, z - 0.06), Vector3(x1, y + alto, z + 0.06))
		return
	o.caja(material, Vector3(x0, y, z - 0.1), Vector3(x1, y + 0.14, z + 0.1))
	o.caja(material, Vector3(x0, y + alto - 0.12, z - 0.11), Vector3(x1, y + alto, z + 0.11))
	var libre := alto - 0.26
	var n := maxi(1, roundi((x1 - x0) / (libre + 0.3)))
	var paso := (x1 - x0) / n
	for k in n:
		var c := x0 + paso * (k + 0.5)
		_aro(o, material, c, y + 0.14 + libre / 2.0, libre / 2.0 + 0.01, 0.07, z - 0.04, z + 0.04, lados)
		if k > 0:
			o.caja(material, Vector3(x0 + paso * k - 0.035, y + 0.14, z - 0.05), Vector3(x0 + paso * k + 0.035, y + alto - 0.12, z + 0.05))


## Recuadro de moldura.
static func _recuadro(o: Obra, material: String, x0: float, y0: float, x1: float, y1: float, z: float) -> void:
	var g := 0.09
	o.caja(material, Vector3(x0, y0, z), Vector3(x1, y0 + g, z + 0.05))
	o.caja(material, Vector3(x0, y1 - g, z), Vector3(x1, y1, z + 0.05))
	o.caja(material, Vector3(x0, y0 + g, z), Vector3(x0 + g, y1 - g, z + 0.05))
	o.caja(material, Vector3(x1 - g, y0 + g, z), Vector3(x1, y1 - g, z + 0.05))


# --- Calle ---

static func _fachada(o: Obra, detalle: bool) -> void:
	var largo := CONTORNO[1].x
	var m := 1.5
	o.caja(GRIS, Vector3(0, CIMIENTO, -0.5), Vector3(EJE - m, CORNISA, 0))
	o.caja(GRIS, Vector3(EJE + m, CIMIENTO, -0.5), Vector3(largo, CORNISA, 0))
	# Molduras corridas, interrumpidas por la portada.
	for t: Array in [[0.0, EJE - 2.9], [EJE + 2.9, largo]]:
		var a: float = t[0]
		var b: float = t[1]
		o.caja(ROSA, Vector3(a, 0.62, 0), Vector3(b, 0.76, 0.09))
		o.caja(ROSA, Vector3(a, 4.98, 0), Vector3(b, 5.1, 0.07))
		o.caja(ROSA, Vector3(a, 5.95, 0), Vector3(b, 6.2, 0.1))
		o.caja(ROSA, Vector3(a, 6.2, 0), Vector3(b, 6.4, 0.17))
		_cornisa(o, a, b, 0.0, detalle)
	for lado: float in [-1.0, 1.0]:
		for k in 5:
			var x := EJE + lado * (4.9 + 4.2 * k)
			_ventana(o, x, detalle)
			# Tableros entre ventana y ventana.
			if k < 4:
				var c := x + lado * 2.1
				if detalle:
					_recuadro(o, ROSA, c - 0.55, 1.05, c + 0.55, 3.95, 0.0)
					_recuadro(o, ROSA, c - 0.55, 4.15, c + 0.55, 4.8, 0.0)
				_pedestal(o, c, 0.0, detalle)
		_pedestal(o, EJE + lado * 24.1, 0.0, detalle)
		# Calado entre pedestales.
		var cortes: Array[float] = [3.35, 7.0, 11.2, 15.4, 19.6, 24.1]
		for k in cortes.size() - 1:
			var p := EJE + lado * (cortes[k] + 0.24)
			var q := EJE + lado * (cortes[k + 1] - 0.24)
			_calado(o, LABRADO, minf(p, q), maxf(p, q), CORNISA, 0.92, -0.12, 8, detalle)


static func _cornisa(o: Obra, a: float, b: float, z: float, detalle: bool) -> void:
	o.caja(ROSA, Vector3(a, 7.0, z), Vector3(b, 7.2, z + 0.14))
	o.caja(ROSA, Vector3(a, 7.2, z), Vector3(b, 7.42, z + 0.3))
	o.caja(LABRADO, Vector3(a, 7.42, z), Vector3(b, CORNISA, z + 0.46))
	var n := int((b - a) / 2.1) if detalle else 0
	for k in n:
		var x := lerpf(a, b, (k + 0.5) / n)
		o.caja(LABRADO, Vector3(x - 0.11, 6.62, z), Vector3(x + 0.11, 7.0, z + 0.2))


static func _pedestal(o: Obra, x: float, z: float, detalle: bool) -> void:
	o.caja(ROSA, Vector3(x - 0.24, CORNISA, z - 0.32), Vector3(x + 0.24, CORNISA + 0.98, z + 0.08))
	if detalle:
		o.tornear(LABRADO, PackedVector2Array([Vector2(0.2, 0), Vector2(0.2, 0.08), Vector2(0.09, 0.16), Vector2(0.17, 0.27), Vector2(0.1, 0.32),
			Vector2(0.17, 0.42), Vector2(0.17, 0.52), Vector2(0.0, 0.64)]), Vector3(x, CORNISA + 0.98, z - 0.12), 10)


static func _ventana(o: Obra, x: float, detalle: bool) -> void:
	_hoja(o, "sombra", x, 1.0, 4.65, 1.6, 0.16, 0.0, 0.02)
	_arco(o, ROSA, x, 5.1, 2.75, 0.55, 0.16, 0.0, 0.34, 8 if detalle else 2)
	o.caja(ROSA, Vector3(x - 1.3, 0.86, 0), Vector3(x + 1.3, 1.0, 0.2))
	for s: float in [-1.0, 1.0]:
		o.caja(ROSA, Vector3(x + s * 0.99 - 0.1, 1.0, 0), Vector3(x + s * 0.99 + 0.1, 4.6, 0.12))
		if detalle:
			o.caja(GRIS, Vector3(x + s * 0.84 - 0.06, 1.0, 0), Vector3(x + s * 0.84 + 0.06, 4.6, 0.09))
			# Ménsula labrada.
			o.caja(LABRADO, Vector3(x + s * 1.02 - 0.13, 4.62, 0), Vector3(x + s * 1.02 + 0.13, 4.98, 0.27))
			o.caja(LABRADO, Vector3(x + s * 1.02 - 0.1, 4.2, 0), Vector3(x + s * 1.02 + 0.1, 4.62, 0.19))
			o.caja(LABRADO, Vector3(x + s * 1.02 - 0.06, 3.95, 0), Vector3(x + s * 1.02 + 0.06, 4.2, 0.15))
	o.caja(LABRADO, Vector3(x - 1.15, 0.76, 0), Vector3(x + 1.15, 0.86, 0.12))
	if not detalle:
		return
	# Hojas de madera con vidrio.
	for s: float in [-1.0, 1.0]:
		var a := x + s * 0.4
		o.caja("vidrio", Vector3(a - 0.27, 1.75, 0.02), Vector3(a + 0.27, 3.9, 0.035))
		o.caja(PUERTA, Vector3(a - 0.38, 1.0, 0.02), Vector3(a + 0.38, 1.75, 0.06))
		for q: float in [-0.33, 0.33]:
			o.caja(PUERTA, Vector3(a + q - 0.06, 1.75, 0.02), Vector3(a + q + 0.06, 3.9, 0.06))
		for y: float in [2.45, 3.2, 3.9]:
			o.caja(PUERTA, Vector3(a - 0.38, y - 0.04, 0.02), Vector3(a + 0.38, y + 0.04, 0.055))
	for k in 9:
		var q := lerpf(-0.72, 0.72, k / 8.0)
		o.caja("herreria", Vector3(x + q - 0.012, 3.95, 0.03), Vector3(x + q + 0.012, 4.52 - 0.12 * q * q, 0.05))
	# Guirnalda y mascarón de la clave.
	_arco(o, LABRADO, x, 4.72, 1.9, 0.14, 0.18, 0.0, 0.1)
	_arco(o, LABRADO, x, 5.28, 2.6, 0.55, 0.07, 0.0, 0.38)
	var antes := o.lugar
	o.lugar = antes * Transform3D(Obra.DE_FRENTE, Vector3(x, 5.05, 0.05))
	o.tornear(LABRADO, PackedVector2Array([Vector2(0.3, 0), Vector2(0.28, 0.2), Vector2(0.18, 0.34), Vector2(0, 0.4)]), Vector3.ZERO, 8)
	o.lugar = antes
	o.caja(LABRADO, Vector3(x - 0.09, 4.6, 0), Vector3(x + 0.09, 4.85, 0.24))
	o.caja(LABRADO, Vector3(x - 0.2, 5.3, 0), Vector3(x + 0.2, 5.5, 0.36))
	# Tablero de follaje bajo el alféizar.
	for q: float in [-0.7, -0.35, 0.0, 0.35, 0.7]:
		o.caja(LABRADO, Vector3(x + q - 0.12, 0.775, 0.12), Vector3(x + q + 0.12, 0.845, 0.15))


static func _portada(o: Obra, detalle: bool) -> void:
	var antes := o.lugar
	o.lugar = antes * Transform3D(Basis.IDENTITY, Vector3(EJE, CALLE, 0))
	# Muro de la puerta: 2.2 de claro.
	o.muro_con_vano(GRIS, 3.0, 5.1, 2.2, 4.7, 0.0, -0.5, 0.12)
	o.marco(ROSA, 2.2, 4.7, 0.0, 0.28, 0.12, 0.24, 8)
	if detalle:
		o.marco(LABRADO, 2.76, 4.98, 0.0, 0.1, 0.1, 0.2, 8)
	o.lugar = antes * Transform3D(Basis.IDENTITY, Vector3(EJE, 0, 0))
	o.caja(GRIS, Vector3(-1.5, 4.6, -0.5), Vector3(1.5, CORNISA, 0.12))
	for s: float in [-1.0, 1.0]:
		o.caja(GRIS, Vector3(minf(s * 1.5, s * 2.9), CIMIENTO, 0), Vector3(maxf(s * 1.5, s * 2.9), CORNISA, 0.12))
		o.caja(ROSA, Vector3(s * 2.2 - 0.72, CIMIENTO, 0.12), Vector3(s * 2.2 + 0.72, 0.62, 0.42))
		for q: float in [-0.36, 0.36]:
			var x := s * 2.2 + q
			o.caja(LABRADO, Vector3(x - 0.28, 0.62, 0.12), Vector3(x + 0.28, 0.86, 0.4))
			o.caja(ROSA, Vector3(x - 0.21, 0.86, 0.12), Vector3(x + 0.21, 5.2, 0.32))
			o.caja(LABRADO, Vector3(x - 0.23, 5.2, 0.12), Vector3(x + 0.23, 5.75, 0.36))
			o.caja(LABRADO, Vector3(x - 0.32, 5.75, 0.12), Vector3(x + 0.32, 5.95, 0.42))
			if detalle:
				o.caja(GRIS, Vector3(x - 0.1, 1.1, 0.32), Vector3(x + 0.1, 5.0, 0.335))
				for h: float in [-0.2, 0.0, 0.2]:
					o.caja(LABRADO, Vector3(x + h - 0.07, 5.3, 0.3), Vector3(x + h + 0.07, 5.68, 0.42))
	o.caja(ROSA, Vector3(-2.95, 5.95, 0.0), Vector3(2.95, 6.2, 0.44))
	o.caja(ROSA, Vector3(-2.95, 6.2, 0.0), Vector3(2.95, 6.4, 0.52))
	_cornisa(o, -2.98, 2.98, 0.34, detalle)
	o.caja(GRIS, Vector3(-2.9, 6.4, 0.0), Vector3(2.9, 7.0, 0.34))
	# Escalones de la calle al piso.
	o.caja(LABRADO, Vector3(-1.48, CIMIENTO, -0.5), Vector3(1.48, CALLE + PELDANO, 0.75))
	o.caja(LABRADO, Vector3(-1.1, CIMIENTO, -0.5), Vector3(1.1, CALLE + 2.0 * PELDANO, 0.35))
	o.caja(LABRADO, Vector3(-1.1, CIMIENTO, -0.5), Vector3(1.1, 0.0, 0.0))
	_remate(o, detalle)
	if detalle:
		# Mascarón de la clave y hojas abiertas.
		for b: Array in [[0.3, 4.25, 4.75, 0.42], [0.22, 4.75, 5.3, 0.52], [0.34, 5.3, 5.55, 0.4], [0.16, 5.55, 5.85, 0.34]]:
			o.caja(LABRADO, Vector3(-b[0], b[1], 0.12), Vector3(b[0], b[2], b[3]))
		for s: float in [-1.0, 1.0]:
			o.lugar = antes * Transform3D(Basis.IDENTITY, Vector3(EJE, 0, 0))
			for q in 3:
				o.caja(LABRADO, Vector3(s * (0.72 + q * 0.27) - 0.1, 5.05 + q * 0.05, 0.12), Vector3(s * (0.72 + q * 0.27) + 0.1, 5.4 + q * 0.06, 0.2))
			var x := s * 1.13
			o.caja(PUERTA, Vector3(minf(x, x + s * 0.08), 0, -1.55), Vector3(maxf(x, x + s * 0.08), 3.3, -0.5))
			for y: float in [0.25, 1.35, 2.35]:
				o.caja(PUERTA, Vector3(minf(x, x - s * 0.04), y, -1.4), Vector3(maxf(x, x - s * 0.04), y + 0.85, -0.65))
	o.lugar = antes


## Frontón curvo con el relieve, dos globos y el asta.
static func _remate(o: Obra, detalle: bool) -> void:
	var medio := PackedVector2Array([Vector2(2.75, 0), Vector2(2.75, 0.4), Vector2(2.35, 0.5), Vector2(2.2, 0.95), Vector2(1.85, 1.45), Vector2(1.3, 1.85),
		Vector2(0.95, 2.05), Vector2(0.85, 2.5), Vector2(0.95, 2.62), Vector2(0.95, 2.8)])
	var figura := medio.duplicate()
	for k in range(medio.size() - 1, -1, -1):
		figura.append(Vector2(-medio[k].x, medio[k].y))
	var antes := o.lugar
	o.lugar = antes * Transform3D(Basis.IDENTITY, Vector3(0, CORNISA, 0))
	o.extruir(ROSA, figura, -0.3, 0.2)
	var adentro := PackedVector2Array()
	for p in figura:
		adentro.append(Vector2(p.x * 0.82, 0.14 + p.y * 0.8))
	o.extruir(LABRADO, adentro, 0.2, 0.23)
	o.tornear("herreria", PackedVector2Array([Vector2(0.05, 0), Vector2(0.03, 6.4), Vector2(0, 6.5)]), Vector3(0, 2.8, -0.1), 6)
	for s: float in [-1.0, 1.0]:
		o.caja(ROSA, Vector3(s * 3.1 - 0.25, 0, -0.35), Vector3(s * 3.1 + 0.25, 0.98, 0.15))
		o.tornear("herreria", PackedVector2Array([Vector2(0.12, 0.98), Vector2(0.04, 1.1), Vector2(0.04, 1.6)]), Vector3(s * 3.1, 0, -0.1), 6)
		var globo := PackedVector2Array()
		for k in 7:
			globo.append(Vector2(sin(PI * k / 6.0) * 0.34, 1.92 - cos(PI * k / 6.0) * 0.34))
		o.tornear("farol", globo, Vector3(s * 3.1, 0, -0.1), 10 if detalle else 6)
	if detalle:
		# Volutas, escudo y tres figuras sentadas.
		for s: float in [-1.0, 1.0]:
			_aro(o, ROSA, s * 2.42, 0.36, 0.3, 0.12, 0.2, 0.32, 10)
			_aro(o, ROSA, s * 1.5, 1.72, 0.22, 0.1, 0.2, 0.3, 8)
		_hoja(o, LABRADO, 0.0, 1.75, 2.75, 0.8, 0.12, 0.2, 0.36)
		_hoja(o, GRIS, 0.0, 1.9, 2.6, 0.52, 0.08, 0.36, 0.4)
		o.tornear(LABRADO, PackedVector2Array([Vector2(0.3, 2.78), Vector2(0.34, 2.95), Vector2(0.16, 3.1), Vector2(0, 3.18)]), Vector3(0, 0, 0.05), 8)
		for f: Array in [[-1.15, 0.85, 0.3], [0.1, 0.72, -0.2], [1.05, 0.95, -0.3]]:
			var c := Vector3(f[0], 0.18, 0.26)
			var h: float = f[1]
			o.tornear(LABRADO, PackedVector2Array([Vector2(0.4, 0), Vector2(0.36, 0.3 * h), Vector2(0.2, 0.5 * h), Vector2(0.24, 0.85 * h), Vector2(0.08, h),
				Vector2(0.13, h + 0.1), Vector2(0.12, h + 0.22), Vector2(0, h + 0.3)]), c, 8)
			var g: float = f[2]
			o.barra(LABRADO, c + Vector3(0, 0.75 * h, 0.12), c + Vector3(g * 1.6, 0.95 * h, 0.2), 0.1, 0.1)
			o.barra(LABRADO, c + Vector3(0, 0.22 * h, 0.2), c + Vector3(g * 1.9, 0.05, 0.28), 0.16, 0.16)
	o.lugar = antes


## Los otros tres muros. El poniente da a la calle; los demás, a los vecinos.
static func _costados(o: Obra, detalle: bool) -> void:
	for k in range(1, 4):
		var a := CONTORNO[k]
		var b := CONTORNO[(k + 1) % 4]
		_sobre(o, a, b)
		var largo := a.distance_to(b)
		o.caja(GRIS, Vector3(0, CIMIENTO, -0.4), Vector3(largo, TECHO, 0))
		o.caja(GRIS, Vector3(0, TECHO, -0.3), Vector3(largo, 8.45, -0.05))
		o.caja(ROSA, Vector3(0, 7.2, 0), Vector3(largo, 7.42, 0.2))
		if k == 1:
			for n in 11:
				var x := lerpf(2.6, largo - 2.6, n / 10.0)
				_hoja(o, "sombra", x, 1.0, 4.0, 1.4, 0.15, 0.0, 0.02)
				_arco(o, ROSA, x, 4.25, 1.9, 0.2, 0.14, 0.0, 0.16, 6 if detalle else 2)
				if detalle:
					o.caja(ROSA, Vector3(x - 0.95, 0.84, 0), Vector3(x + 0.95, 1.0, 0.16))
					for s: float in [-1.0, 1.0]:
						o.caja(ROSA, Vector3(x + s * 0.78 - 0.08, 1.0, 0), Vector3(x + s * 0.78 + 0.08, 4.25, 0.08))
						o.caja(PUERTA, Vector3(x + s * 0.34 - 0.3, 1.0, 0.02), Vector3(x + s * 0.34 + 0.3, 3.7, 0.05))
	o.lugar = Transform3D.IDENTITY


# --- Patio ---

## Anillo entre dos contornos de cuatro esquinas que se corresponden.
static func _anillo(o: Obra, material: String, afuera: Array[Vector2], adentro: Array[Vector2], y0: float, y1: float, lados: Array) -> void:
	for k: int in lados:
		var s := (k + 1) % 4
		o.levantar(material, PackedVector2Array([afuera[k], afuera[s], adentro[s], adentro[k]]), y0, y1)


## Contorno del patio agrandado `d` hacia los corredores.
static func _patio(d: float) -> Array[Vector2]:
	return [PATIO[0] + Vector2(d, -d), PATIO[1] + Vector2(-d, -d), PATIO[2] + Vector2(-d, d), PATIO[3] + Vector2(d, d)]


static func _pisos(o: Obra) -> void:
	var muro := _patio(CORREDOR + PARED)
	var orilla := _patio(0.0)
	_anillo(o, "cantera", muro, orilla, -LOSA, 0.0, [0, 1, 2, 3])
	_anillo(o, "cantera", muro, orilla, ALTO - LOSA, ALTO, [0, 1, 2, 3])
	var calle: Array[Vector2] = [CONTORNO[1], CONTORNO[0], CONTORNO[3], CONTORNO[2]]
	_anillo(o, "azotea", calle, orilla, TECHO - LOSA, TECHO, [0, 1, 2, 3])
	o.levantar("cantera", Obra.rectangulo(PATIO[1].x, PATIO[1].y, PATIO[3].x, PATIO[3].y), SUELO - 0.3, SUELO)
	# Corredores bajos, de barro: oriente y sur.
	var d := CORREDOR + PARED
	o.levantar("muro_naranja", Obra.rectangulo(PATIO[2].x - d, PATIO[1].y, PATIO[2].x, PATIO[2].y + d), SUELO - 0.3, BAJO)
	o.levantar("muro_naranja", Obra.rectangulo(PATIO[2].x, PATIO[2].y, PATIO[3].x, PATIO[2].y + d), SUELO - 0.3, BAJO)


static func _lado(o: Obra, lado: int, detalle: bool) -> void:
	var a := PATIO[lado]
	var b := PATIO[(lado + 1) % 4]
	var largo := a.distance_to(b)
	var n := TRAMOS
	var paso := largo / n
	var abierto := lado == 1 or lado == 2
	_sobre(o, a, b)
	# Muros del fondo. `huecos`: centro, ancho y alto de los pasos abiertos.
	var d := CORREDOR + PARED
	var medio := []
	var arriba := []
	if lado == 0:
		medio = [[largo / 2.0, 2.4, 3.2]]
	elif lado == 1:
		medio = [[4.0, 1.5, 2.6]]
		arriba = [[12.7, 1.5, 2.6]]
	_pared(o, -d, largo + d, 0.0, ALTO - LOSA, medio)
	_pared(o, -d, largo + d, ALTO, TECHO - LOSA, arriba)
	if abierto:
		_pared(o, 0.0 if lado == 1 else -d, largo + d if lado == 1 else largo, BAJO, -LOSA, [])
	else:
		# Muro de contención con tableros verdes.
		o.caja(BLANCO, Vector3(-d if lado == 3 else 0.0, SUELO - 0.6, -0.4), Vector3(largo if lado == 3 else largo + d, -LOSA, 0.0))
		o.caja(HIERRO, Vector3(0, SUELO, 0), Vector3(largo, SUELO + 0.3, 0.05))
		for k in n * 2:
			var c := (k + 0.5) * paso / 2.0
			# Detrás de la escalera no se ven.
			if lado == 0 and absf(c - largo / 2.0) < 6.0:
				continue
			_tablero(o, c, paso * 0.36 if k % 2 else paso * 0.52, detalle)
	# Entrepisos y techo hacia el patio.
	for y: float in [0.0, ALTO, TECHO]:
		if y < TECHO:
			# Sin bordo donde se pasa a la escalera doble.
			var bordo := -0.01 if lado == 0 and y == 0.0 else 0.1
			o.caja(BLANCO, Vector3(0, y - LOSA, -0.05), Vector3(largo, y + bordo, 0.05))
		else:
			o.caja(HIERRO, Vector3(-0.2, y - LOSA, -0.05), Vector3(largo + 0.2, y + 0.06, 0.24))
		if y > 0.0 or abierto:
			o.caja(HIERRO, Vector3(0, y - LOSA - 0.4, -0.16), Vector3(largo, y - LOSA, 0.08))
			o.caja(HIERRO, Vector3(0, y - LOSA - 0.12, -0.16), Vector3(largo, y - LOSA, 0.16))
	# Columnas de hierro, una por tramo; la última la pone el lado siguiente.
	for k in n:
		var x := k * paso
		var con_bajo := abierto and not (lado == 1 and k == 0)
		if detalle:
			if con_bajo:
				_columna(o, x, BAJO, -LOSA - 0.4)
			_columna(o, x, 0.0, ALTO - LOSA - 0.4)
			_columna(o, x, ALTO, TECHO - LOSA - 0.4)
		else:
			o.caja(HIERRO, Vector3(x - 0.09, BAJO if con_bajo else 0.0, -0.09), Vector3(x + 0.09, TECHO - LOSA, 0.09))
		o.caja(HIERRO, Vector3(x - 0.13, TECHO, -0.13), Vector3(x + 0.13, TECHO + 1.05, 0.13))
		_calado(o, HIERRO, x + 0.13, x + paso - 0.13, TECHO, 0.85, 0.0, 6, detalle)
	if not detalle:
		o.lugar = Transform3D.IDENTITY
		return
	for y: float in [0.0, ALTO]:
		for k in n:
			# El tramo de en medio da a la escalera doble.
			if lado != 0 or y > 0.0 or k != 2:
				o.barandal(k * paso + 0.15, (k + 1) * paso - 0.15, y, 0.0, 1.0, 0.22)
	# Puertas y ventanas del fondo.
	var fondo := o.lugar * Transform3D(Basis.IDENTITY, Vector3(0, 0, -CORREDOR))
	var delante := o.lugar
	o.lugar = fondo
	for nivel: Array in [[BAJO, []], [0.0, medio], [ALTO, arriba]]:
		if nivel[0] == BAJO and not abierto:
			continue
		for k in n * 2:
			var c := (k + 0.5) * paso / 2.0
			var libre := true
			for h: Array in nivel[1]:
				libre = libre and absf(c - h[0]) > h[1] / 2.0 + 0.9
			if libre:
				_vano(o, c, nivel[0], k % 2 == 0)
	o.lugar = delante
	# Vigas y faroles de los corredores.
	for y: float in [0.0, ALTO, TECHO]:
		if y == 0.0 and not abierto:
			continue
		var vigas := int(largo / 0.75)
		for k in vigas:
			var x := (k + 0.5) * largo / vigas
			o.caja("madera", Vector3(x - 0.06, y - LOSA - 0.16, -CORREDOR), Vector3(x + 0.06, y - LOSA, -0.16))
	for k in n:
		var c := Vector3((k + 0.5) * paso, ALTO - LOSA - 0.16, -1.5)
		o.caja("herreria", c + Vector3(-0.01, -0.45, -0.01), c + Vector3(0.01, 0, 0.01))
		o.caja("herreria", c + Vector3(-0.13, -0.5, -0.13), c + Vector3(0.13, -0.45, 0.13))
		o.tornear("farol", PackedVector2Array([Vector2(0.07, -0.8), Vector2(0.13, -0.5)]), c, 6, false)
	o.lugar = Transform3D.IDENTITY


## Muro del corredor, con pasos abiertos de arco.
static func _pared(o: Obra, x0: float, x1: float, y0: float, y1: float, huecos: Array) -> void:
	var z1 := -CORREDOR
	var z0 := z1 - PARED
	var x := x0
	for h: Array in huecos:
		var ancho: float = h[1] + 0.4
		o.caja(BLANCO, Vector3(x, y0, z0), Vector3(h[0] - ancho / 2.0, y1, z1))
		var antes := o.lugar
		o.lugar = antes * Transform3D(Basis.IDENTITY, Vector3(h[0], y0, 0))
		o.muro_con_vano(BLANCO, ancho, y1 - y0, h[1], h[2], 0.0, z0, z1)
		o.marco(HIERRO, h[1] - 0.04, h[2] - 0.02, 0.0, 0.18, z0 - 0.02, z1 + 0.04)
		o.lugar = antes
		x = h[0] + ancho / 2.0
	o.caja(BLANCO, Vector3(x, y0, z0), Vector3(x1, y1, z1))


static func _vano(o: Obra, x: float, y: float, puerta: bool) -> void:
	var pie := y if puerta else y + 0.95
	_hoja(o, HIERRO, x, pie, y + 2.55, 1.5, 0.16, 0.0, 0.05)
	_hoja(o, PUERTA, x, pie + (0.0 if puerta else 0.12), y + 2.36, 1.1, 0.12, 0.05, 0.075)
	for s: float in [-1.0, 1.0]:
		o.caja("vidrio", Vector3(x + s * 0.27 - 0.17, y + 1.25, 0.075), Vector3(x + s * 0.27 + 0.17, y + 2.05, 0.085))
	o.caja("sombra", Vector3(x - 0.012, pie + 0.12, 0.075), Vector3(x + 0.012, y + 2.2, 0.08))


## Tablero verde de esquinas cortadas con su filete.
static func _tablero(o: Obra, x: float, ancho: float, detalle: bool) -> void:
	if not detalle:
		o.caja("tablero_verde", Vector3(x - ancho / 2.0, SUELO + 0.6, 0), Vector3(x + ancho / 2.0, -LOSA - 0.35, 0.03))
		return
	for c: Array in [[0.0, HIERRO, 0.0, 0.03], [0.09, "tablero_verde", 0.03, 0.05]]:
		var r: float = c[0]
		var m := ancho / 2.0 - r
		var y0 := SUELO + 0.6 + r
		var y1 := -LOSA - 0.35 - r
		var e := 0.28
		o.extruir(c[1], PackedVector2Array([Vector2(x - m + e, y0), Vector2(x + m - e, y0), Vector2(x + m - e, y0 + e), Vector2(x + m, y0 + e),
			Vector2(x + m, y1 - e), Vector2(x + m - e, y1 - e), Vector2(x + m - e, y1), Vector2(x - m + e, y1),
			Vector2(x - m + e, y1 - e), Vector2(x - m, y1 - e), Vector2(x - m, y0 + e), Vector2(x - m + e, y0 + e)]), c[2], c[3])


static func _columna(o: Obra, x: float, y0: float, y1: float) -> void:
	o.caja(HIERRO, Vector3(x - 0.17, y0, -0.17), Vector3(x + 0.17, y0 + 0.72, 0.17))
	o.caja(HIERRO, Vector3(x - 0.2, y0 + 0.72, -0.2), Vector3(x + 0.2, y0 + 0.8, 0.2))
	o.tornear(HIERRO, PackedVector2Array([Vector2(0.13, y0 + 0.8), Vector2(0.09, y0 + 0.95), Vector2(0.08, y1 - 0.4), Vector2(0.12, y1 - 0.36), Vector2(0.09, y1 - 0.3), Vector2(0.17, y1 - 0.08)]),
		Vector3(x, 0, 0), 8)
	o.caja(HIERRO, Vector3(x - 0.19, y1 - 0.08, -0.19), Vector3(x + 0.19, y1, 0.19))


static func _zaguan(o: Obra, detalle: bool) -> void:
	var fondo := PATIO[0].y - CORREDOR - PARED
	var x0 := EJE - 1.8
	var x1 := EJE + 1.8
	o.caja(LABRADO, Vector3(x0, -0.9, -fondo), Vector3(x1, 0, -0.5))
	for x: float in [x0 - 0.15, x1]:
		o.caja(BLANCO, Vector3(x, -0.9, -fondo), Vector3(x + 0.15, 5.0, -0.5))
	o.caja(BLANCO, Vector3(x0, 4.8, -fondo), Vector3(x1, 5.0, -0.5))
	o.caja(BLANCO, Vector3(x0, ALTO - LOSA, -fondo), Vector3(x1, 4.8, -fondo + 0.1))
	if detalle:
		for x: float in [x0, x1 - 0.03]:
			o.caja(HIERRO, Vector3(x, 0, -fondo), Vector3(x + 0.03, 0.9, -1.7))
		for k in 9:
			var z := -1.0 - k * 0.75
			o.caja("madera", Vector3(x0, 4.62, z - 0.06), Vector3(x1, 4.8, z + 0.06))


# --- Escaleras ---

## Pasamanos de piedra entre dos puntos del piso, con balaustres.
static func _pasamanos(o: Obra, a: Vector3, b: Vector3, detalle: bool) -> void:
	var sube := Vector3.UP
	if not detalle:
		o.barra(BLANCO, a, b, 0.14, 0.95)
		return
	o.barra(BLANCO, a, b, 0.24, 0.12)
	o.barra(BLANCO, a + sube * 0.8, b + sube * 0.8, 0.2, 0.09)
	o.barra(HIERRO, a + sube * 0.89, b + sube * 0.89, 0.24, 0.07)
	var n := maxi(1, int(Vector2(b.x - a.x, b.z - a.z).length() / 0.34))
	for k in n:
		var p := a.lerp(b, (k + 0.5) / n) + sube * 0.1
		o.tornear(BLANCO, PackedVector2Array([Vector2(0.07, 0), Vector2(0.05, 0.1), Vector2(0.1, 0.28), Vector2(0.045, 0.52), Vector2(0.08, 0.72)]), p, 5)


static func _poste(o: Obra, p: Vector3) -> void:
	o.caja(BLANCO, p + Vector3(-0.17, -0.1, -0.17), p + Vector3(0.17, 1.05, 0.17))
	o.caja(BLANCO, p + Vector3(-0.22, 1.05, -0.22), p + Vector3(0.22, 1.13, 0.22))


## Del corredor de la entrada al patio: dos ramas que bajan hacia los lados y
## regresan al centro.
static func _escalera_doble(o: Obra, detalle: bool) -> void:
	var f0 := PATIO[0].y
	var f1 := f0 + 2.0
	var f2 := f1 + 2.0
	var m := 2.5
	var corrida := 9.0 * HUELLA
	var medio := SUELO / 2.0
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(EJE, 0, 0))
	# Descanso de arriba, sobre un nicho.
	o.caja(LABRADO, Vector3(-m, -0.3, -f1), Vector3(m, 0, -f0))
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(EJE, SUELO, 0)) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	o.muro_con_vano(BLANCO, 2.0 * m, -SUELO - 0.3, 3.0, 2.5, 0.0, f1 - 0.3, f1)
	o.marco(ROSA, 2.96, 2.48, 0.0, 0.22, f1 - 0.32, f1 + 0.05)
	# Pileta del nicho.
	o.caja(LABRADO, Vector3(-1.1, 0, f0 + 0.05), Vector3(1.1, 0.7, f0 + 0.95))
	o.caja("vidrio", Vector3(-0.95, 0.7, f0 + 0.2), Vector3(0.95, 0.71, f0 + 0.8))
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(EJE, 0, 0))
	for s: float in [-1.0, 1.0]:
		var salto := 1 if detalle else 3
		for k in range(salto, 10, salto):
			var x0 := s * (m + (k - salto) * HUELLA)
			var x1 := s * (m + k * HUELLA)
			# Rama alta, junto al muro; rama baja, delante y de regreso.
			o.caja(LABRADO, Vector3(minf(x0, x1), SUELO - 0.3, -f1), Vector3(maxf(x0, x1), -k * PELDANO, -f0))
			o.caja(LABRADO, Vector3(minf(x0, x1), SUELO - 0.3, -f2), Vector3(maxf(x0, x1), SUELO + k * PELDANO, -f1))
		var a := s * (m + corrida)
		var b := s * (m + corrida + 2.0)
		o.caja(LABRADO, Vector3(minf(a, b), SUELO - 0.3, -f2), Vector3(maxf(a, b), medio, -f0))
		if detalle:
			# Zancas blancas a la vista.
			o.extruir(BLANCO, PackedVector2Array([Vector2(s * m, SUELO), Vector2(a, SUELO), Vector2(b, SUELO), Vector2(b, medio), Vector2(a, medio)]), -f2 - 0.03, -f2)
		var alto := Vector3(s * m, 0, -f1 + 0.1)
		var bajo := Vector3(a, medio, -f1 + 0.1)
		_pasamanos(o, alto, bajo, detalle)
		_pasamanos(o, Vector3(a, medio, -f2 + 0.12), Vector3(s * m, SUELO, -f2 + 0.12), detalle)
		_pasamanos(o, Vector3(a, medio, -f2 + 0.12), Vector3(b, medio, -f2 + 0.12), detalle)
		_pasamanos(o, Vector3(b - s * 0.12, medio, -f0 - 0.1), Vector3(b - s * 0.12, medio, -f2 + 0.12), detalle)
		for p: Vector3 in [alto, bajo, Vector3(a, medio, -f2 + 0.12), Vector3(b - s * 0.12, medio, -f2 + 0.12), Vector3(s * m, SUELO, -f2 + 0.12)]:
			_poste(o, p)
	_pasamanos(o, Vector3(-m, 0, -f1 + 0.1), Vector3(m, 0, -f1 + 0.1), detalle)
	o.lugar = Transform3D.IDENTITY


## A la planta alta, detrás del corredor oriente.
static func _escalera_alta(o: Obra) -> void:
	_sobre(o, PATIO[1], PATIO[2])
	var z1 := -CORREDOR - PARED
	var z0 := z1 - 1.8
	var n := 23
	var sube := ALTO / n
	var huella := 0.29
	var inicio := 5.0
	o.caja(LABRADO, Vector3(3.0, -0.3, z0), Vector3(inicio, 0, z1))
	for k in range(1, n):
		var x := inicio + (k - 1) * huella
		o.caja(LABRADO, Vector3(x, -0.3, z0), Vector3(x + huella, k * sube, z1))
	var fin := inicio + (n - 1) * huella
	o.caja(LABRADO, Vector3(fin, -0.3, z0), Vector3(14.0, ALTO, z1))
	o.caja(BLANCO, Vector3(2.8, -0.3, z0 - 0.2), Vector3(14.2, TECHO - LOSA, z0))
	o.caja(BLANCO, Vector3(2.8, -0.3, z0), Vector3(3.0, TECHO - LOSA, z1))
	o.caja(BLANCO, Vector3(14.0, -0.3, z0), Vector3(14.2, TECHO - LOSA, z1))
	o.barra(HIERRO, Vector3(inicio, 0.9, z0 + 0.08), Vector3(fin, ALTO + 0.9, z0 + 0.08), 0.06, 0.06)
	o.lugar = Transform3D.IDENTITY
