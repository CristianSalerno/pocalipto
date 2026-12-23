extends Node3D
## Escalera de hierro de un muelle: el que está en el agua sube con E. Está puesta en el borde y su +Z mira al agua.

var arriba := Vector3.ZERO  # dónde quedas al subir


func _ready() -> void:
	add_to_group("interactuables")


## Se llama como en los vehículos para que cuente desde más lejos y no estorbe cuando no dice nada.
func distancia_a(p: Vector3) -> float:
	return maxf(Vector2(p.x - global_position.x, p.z - global_position.z).length() - 0.9, 0.0)


func texto_accion() -> String:
	var m := get_tree().get_first_node_in_group("nado")
	return "climb out of the water" if m and m.dentro > 0.35 else ""


func usar(mundo: Node) -> void:
	SonidoVivo.emitir("mar/salir", global_position, &"Pasos", -2.0, 1.0, 20.0)
	mundo.jugador.gesto_mano = 0.6
	get_tree().get_first_node_in_group("nado").salir_a(arriba)
