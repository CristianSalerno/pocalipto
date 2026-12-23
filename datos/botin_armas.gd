class_name BotinArmas
extends RefCounted
## Las armas de época y su munición (MS-07) viven ahora en la tabla central: datos/botin.gd, ARMAS.
## Esto queda para quien use las listas por su nombre:  BotinArmas.sortear("tienda", azar)

const LISTAS := Botin.ARMAS


## Tira los dados de una lista: devuelve [[tipo, cantidad], ...].
static func sortear(lista: String, azar: RandomNumberGenerator) -> Array:
	return Botin.sortear(LISTAS.get(lista, []), azar, 0.0)
