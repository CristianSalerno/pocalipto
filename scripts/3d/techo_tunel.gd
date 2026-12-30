extends Node3D
## El techo de los túneles (CA-01), para que cobijos.gd sepa que ahí dentro no llueve ni nieva.
## Por encima del monte sí: el techo llega hasta la bóveda, no hasta el cielo.
const ALTO := 5.8

var red: RedCaminos


func a_cubierto(p: Vector3) -> bool:
	return red.tunel(p.x, p.z, 1.5) > -INF


func alto_cobijo(p: Vector3) -> float:
	return red.tunel(p.x, p.z, 1.5) + ALTO


## ¿Está dentro, y no andando por el monte de encima?
func dentro(p: Vector3) -> bool:
	var piso := red.tunel(p.x, p.z, 1.5)
	return piso > -INF and p.y < piso + ALTO
