extends Node3D
## Coloca todos los lugares icónicos en su sitio. Agregar este nodo a la escena,
## igual que el cargador de bloques.
##
## El pipeline lee `REEMPLAZA` de cada archivo y no dibuja el edificio original,
## así que el modelo se ve a cualquier distancia.

const Contrato := preload("res://visor/contrato.gd")
## Para agregar un lugar, basta con sumarlo aquí.
const LUGARES := {
	"catedral": preload("res://landmarks/catedral.gd"),
	"palacio_gobierno": preload("res://landmarks/palacio_gobierno.gd"),
	"palacio_municipal": preload("res://landmarks/palacio_municipal.gd"),
	"estadio_xalapeno": preload("res://landmarks/estadio_xalapeno.gd"),
	"iglesia_san_jose": preload("res://landmarks/iglesia_san_jose.gd"),
	"iglesia_el_calvario": preload("res://landmarks/iglesia_el_calvario.gd"),
	"el_beaterio": preload("res://landmarks/el_beaterio.gd"),
	"escuela_rebsamen": preload("res://landmarks/escuela_rebsamen.gd"),
	"comision_geografica": preload("res://landmarks/comision_geografica.gd"),
	"palacio_episcopal": preload("res://landmarks/palacio_episcopal.gd"),
	"xallitic": preload("res://landmarks/xallitic.gd"),
	"escalinata_xallitic": preload("res://landmarks/escalinata_xallitic.gd"),
	"asilo_sayago": preload("res://landmarks/asilo_sayago.gd"),
	"centro_recreativo": preload("res://landmarks/centro_recreativo.gd"),
	"colegio_preparatorio": preload("res://landmarks/colegio_preparatorio.gd"),
	"colegio_de_veracruz": preload("res://landmarks/colegio_de_veracruz.gd"),
	"parque_juarez": preload("res://landmarks/parque_juarez.gd"),
	"parque_los_berros": preload("res://landmarks/parque_los_berros.gd"),
	"pinacoteca_diego_rivera": preload("res://landmarks/pinacoteca_diego_rivera.gd"),
	"museo_antropologia": preload("res://landmarks/museo_antropologia.gd"),
	"teatro_del_estado": preload("res://landmarks/teatro_del_estado.gd"),
	"tlaqna": preload("res://landmarks/tlaqna.gd"),
	"casa_del_lago": preload("res://landmarks/casa_del_lago.gd"),
	"mercado_jauregui": preload("res://landmarks/mercado_jauregui.gd"),
	"rectoria_uv": preload("res://landmarks/rectoria_uv.gd"),
	"usbi_uv": preload("res://landmarks/usbi_uv.gd"),
	"museo_interactivo": preload("res://landmarks/museo_interactivo.gd"),
}

## Sustitutos por nombre, el mismo diccionario que usa el cargador.
var materiales := {}


func _ready() -> void:
	for nombre: String in LUGARES:
		var lugar: GDScript = LUGARES[nombre]
		var nodo: Node3D = lugar.crear(materiales)
		nodo.position = Contrato.a_local(lugar.ESTE, lugar.NORTE, lugar.ALTURA)
		nodo.rotation.y = lugar.ROTACION_Y
		add_child(nodo)
		(nodo.get_node("Cerca") as MeshInstance3D).create_trimesh_collision()
