extends RefCounted
## Junta triángulos por material y entrega una sola malla.

var _capas := {}


func cara(capa: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3,
		color := Color.WHITE, uv := Rect2(0, 0, 1, 1)) -> void:
	## Esquinas en orden alrededor de la cara; `uv` va de `a` hacia `c`.
	triangulo(capa, a, b, c, normal, color, uv.position,
			Vector2(uv.end.x, uv.position.y), uv.end)
	triangulo(capa, a, c, d, normal, color, uv.position,
			uv.end, Vector2(uv.position.x, uv.end.y))


func triangulo(capa: String, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, color: Color,
		uva: Vector2, uvb: Vector2, uvc: Vector2) -> void:
	var datos: Array = _capas.get_or_add(capa, [PackedVector3Array(), PackedVector3Array(),
			PackedColorArray(), PackedVector2Array()])
	# Godot dibuja las caras en sentido horario.
	if (b - a).cross(c - a).dot(normal) > 0.0:
		var p := b
		b = c
		c = p
		var u := uvb
		uvb = uvc
		uvc = u
	datos[0].append_array([a, b, c])
	datos[1].append_array([normal, normal, normal])
	datos[2].append_array([color, color, color])
	datos[3].append_array([uva, uvb, uvc])


## Reorienta los últimos `cantidad` vértices como si formaran una esfera.
func redondear(capa: String, cantidad: int, centro: Vector3, cruce: Vector3) -> void:
	var puntos: PackedVector3Array = _capas[capa][0]
	for k in range(puntos.size() - cantidad, puntos.size()):
		_capas[capa][1][k] = ((puntos[k] - centro).normalized() + (puntos[k] - cruce).normalized() * 0.6).normalized()


## Caja con ejes `ex`, `ey`, `ez` (ya con su tamaño) desde la esquina `o`.
func caja(capa: String, o: Vector3, ex: Vector3, ey: Vector3, ez: Vector3, color := Color.WHITE) -> void:
	var lx := ex.length()
	var ly := ey.length()
	var lz := ez.length()
	for lado in 2:
		var s := float(lado)
		var signo := s * 2.0 - 1.0
		cara(capa, o + ez * s, o + ex + ez * s, o + ex + ey + ez * s, o + ey + ez * s,
				ez / lz * signo, color, Rect2(0, 0, lx, ly))
		cara(capa, o + ex * s, o + ez + ex * s, o + ez + ey + ex * s, o + ey + ex * s,
				ex / lx * signo, color, Rect2(0, 0, lz, ly))
		cara(capa, o + ey * s, o + ex + ey * s, o + ex + ez + ey * s, o + ez + ey * s,
				ey / ly * signo, color, Rect2(0, 0, lx, lz))


func malla(materiales: Dictionary) -> ArrayMesh:
	var m := ArrayMesh.new()
	for capa in _capas:
		var arreglos := []
		arreglos.resize(Mesh.ARRAY_MAX)
		arreglos[Mesh.ARRAY_VERTEX] = _capas[capa][0]
		arreglos[Mesh.ARRAY_NORMAL] = _capas[capa][1]
		arreglos[Mesh.ARRAY_COLOR] = _capas[capa][2]
		arreglos[Mesh.ARRAY_TEX_UV] = _capas[capa][3]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arreglos)
		m.surface_set_material(m.get_surface_count() - 1, materiales[capa])
	return m
