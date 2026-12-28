extends SceneTree
## Pruebas de árboles y agua, sin ventana y con datos inventados:
##   godot --headless --path godot --script res://naturaleza/pruebas.gd

const Naturaleza := preload("res://naturaleza/naturaleza.gd")
const Arboles := preload("res://naturaleza/arboles.gd")
const Camara := preload("res://visor/camara.gd")
const CARPETA := "user://prueba_naturaleza"

var _fallas := 0


func _initialize() -> void:
	_especies()
	_mallas()
	await _sin_datos()
	await _reparto()
	print("PRUEBAS: %s" % ("bien" if _fallas == 0 else "%d fallas" % _fallas))
	quit(mini(_fallas, 1))


func _revisar(condicion: bool, texto: String) -> void:
	print("  %s %s" % ["bien " if condicion else "FALLA", texto])
	if not condicion:
		_fallas += 1


func _especies() -> void:
	var cuantos := [0, 0, 0, 0]
	for k in 2000:
		cuantos[Arboles.especie(k / 2000.0, 12.0)] += 1
	_revisar(cuantos.min() > 150, "salen las cuatro especies: %s" % [cuantos])
	var bajas := true
	for k in 2000:
		bajas = bajas and Arboles.especie(k / 2000.0, 5.0) != Arboles.ARAUCARIA
	_revisar(bajas, "ninguna araucaria mide 5 m")


func _mallas() -> void:
	for malla: ArrayMesh in Arboles.mallas():
		var caja := malla.get_aabb()
		_revisar(malla.get_surface_count() == 2 and caja.position.y < 0.0 and caja.position.y > -0.1 and caja.end.y < 1.15 \
				and maxf(caja.end.x, caja.end.z) < 1.4, "malla con pie enterrado y tamaño de una unidad")


func _sin_datos() -> void:
	var nodo := Naturaleza.new()
	nodo.salida = CARPETA.path_join("no_existe")
	var aviso := [false]
	nodo.listo.connect(func() -> void: aviso[0] = true)
	root.add_child(nodo)
	await process_frame
	await process_frame
	_revisar(aviso[0] and nodo.progreso().arboles == 0, "sin datos avisa que terminó y no pone nada")
	nodo.free()


func _reparto() -> void:
	DirAccess.make_dir_recursive_absolute(CARPETA.path_join("naturaleza"))
	var d := PackedFloat32Array()
	for k in 100:  # una fila de este a oeste, cada 5 m
		d.append_array(PackedFloat32Array([k * 5.0, 2.0, -250.0, 10.0, 3.0, k / 100.0]))
	var a := FileAccess.open(CARPETA.path_join("naturaleza/b_0_0.f32"), FileAccess.WRITE)
	a.store_buffer(d.to_byte_array())
	a.close()
	a = FileAccess.open(CARPETA.path_join("naturaleza/indice.json"), FileAccess.WRITE)
	a.store_string(JSON.stringify({"bloques": [{"i": 0, "j": 0, "arboles": 100, "agua": false}]}))
	a.close()
	var camara := Camera3D.new()
	root.add_child(camara)
	camara.position = Vector3(0, 10, -250)
	var nodo := Naturaleza.new()
	nodo.salida = CARPETA
	root.add_child(nodo)
	for k in 5:
		await process_frame
	_revisar(nodo.progreso().arboles == 100 and nodo.progreso().faltan == 0, "lee los 100 árboles")
	_revisar(nodo.progreso().con_detalle == 26, "con detalle solo los que están a menos de 130 m")
	_revisar(nodo.progreso().estorban == 8, "estorban los troncos a menos de 40 m: %d" % nodo.progreso().estorban)
	_revisar(nodo.copas.size() == 11 and nodo.copas[2].is_equal_approx(Vector4(10.0, 8.0, -250.0, nodo.copas[2].w)), "anota las copas a menos de 52 m: %d" % nodo.copas.size())
	await _caminar()
	camara.position.x = 250.0
	for k in 3:
		await process_frame
	_revisar(nodo.progreso().con_detalle == 51, "al moverse la cámara se vuelven a repartir")
	camara.position.x = 5000.0
	for k in 3:
		await process_frame
	_revisar(nodo.progreso().con_detalle == 0, "lejos no queda ninguno con detalle")
	_revisar(nodo.copas.is_empty(), "ni quedan copas")
	_revisar(nodo.progreso().estorban == 0, "lejos ningún tronco estorba")
	nodo.free()
	camara.free()
	for archivo in ["b_0_0.f32", "indice.json"]:
		DirAccess.remove_absolute(CARPETA.path_join("naturaleza/" + archivo))


## Una persona choca de frente con el árbol de x = 10 y pasa libre entre dos.
func _caminar() -> void:
	var persona := Camara.new()
	persona.con_control = false
	root.add_child(persona)
	persona.cambiar_modo(false)
	persona.set_physics_process(false)
	for k in 3:
		await physics_frame
	var golpe := KinematicCollision3D.new()
	var frente := persona.test_move(Transform3D(Basis.IDENTITY, Vector3(10, 2.1, -255)), Vector3(0, 0, 10), golpe)
	_revisar(frente and absf(golpe.get_travel().z - 4.45) < 0.15, "el tronco detiene a quien camina: avanzó %.2f m" % golpe.get_travel().z)
	_revisar(not persona.test_move(Transform3D(Basis.IDENTITY, Vector3(12.5, 2.1, -255)), Vector3(0, 0, 10)), "entre dos árboles se pasa")
	persona.free()
