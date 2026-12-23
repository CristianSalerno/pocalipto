extends Node3D
## Algo de la planta que se usa con E. No guarda nada: pregunta el texto y avisa a quien lo creó.
##   texto: función que devuelve la frase ("" = ahora mismo no hace nada)
##   accion: función que se llama al pulsar E

var texto: Callable
var accion: Callable
var margen := 0.0  # metros que se le perdonan (las cosas grandes se usan desde más lejos)


func _ready() -> void:
	add_to_group("interactuables")


func texto_accion() -> String:
	return texto.call()


func distancia_a(p: Vector3) -> float:
	return maxf(0.0, Vector2(global_position.x - p.x, global_position.z - p.z).length() - margen)


func usar(_mundo: Node) -> void:
	if texto.call() != "":
		accion.call()


func gastar() -> void:
	remove_from_group("interactuables")
