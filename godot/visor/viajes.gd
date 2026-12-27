extends RefCounted
## Paradas para viajar de un lugar icónico a otro. Usa la primera vista de cada
## uno en `landmarks/prueba.gd`, así que los lugares nuevos se suman solos.

const Contrato := preload("res://visor/contrato.gd")
const Lugares := preload("res://landmarks/lugares.gd")
const Vistas := preload("res://landmarks/prueba.gd")

## Nombres que no salen bien del nombre del archivo.
const NOMBRES := {
	"palacio_gobierno": "Palacio de Gobierno",
	"estadio_xalapeno": "Estadio Xalapeño",
	"iglesia_san_jose": "Iglesia de San José",
	"centro_recreativo": "Centro Recreativo Xalapeño",
	"colegio_preparatorio": "Colegio Preparatorio",
	"el_beaterio": "El Beaterio",
	"escuela_rebsamen": "Escuela Rébsamen",
	"comision_geografica": "Antigua Comisión Geográfica",
	"palacio_episcopal": "Antiguo Palacio Episcopal",
	"xallitic": "Xallitic",
	"escalinata_xallitic": "Escalinata de Xallitic",
	"asilo_sayago": "Asilo Sayago",
	"parque_juarez": "Parque Juárez",
	"museo_antropologia": "Museo de Antropología",
	"teatro_del_estado": "Teatro del Estado",
	"tlaqna": "Tlaqná",
}


static func total() -> int:
	return Lugares.LUGARES.size()


## Nombre, ojos y punto al que mira la parada `n`, en coordenadas del contrato.
static func parada(n: int) -> Array:
	var clave: String = Lugares.LUGARES.keys()[n]
	var lugar: GDScript = Lugares.LUGARES[clave]
	var sitio := Transform3D(Basis(Vector3.UP, lugar.ROTACION_Y), Contrato.a_local(lugar.ESTE, lugar.NORTE, lugar.ALTURA))
	var ojos := Vector3(0, 4, 40)
	var meta := Vector3(0, 6, 0)
	if Vistas.VISTAS.has(clave):
		ojos = Vistas.VISTAS[clave][0][1]
		meta = Vistas.VISTAS[clave][0][2]
	return [NOMBRES.get(clave, clave.capitalize()), sitio * ojos, sitio * meta]
