extends Node3D
## Una cosa de la parada que se usa con E. Qué dice y qué hace se lo pone quien la crea (parada_inicio.gd).

var texto: Callable   # () -> String ("" = no se puede usar)
var accion: Callable  # () -> void
var alcance := 0.0    # metros que se le perdonan de lejos (cosas grandes)


func preparar(p_texto: Callable, p_accion: Callable, p_alcance := 0.0) -> void:
	texto = p_texto
	accion = p_accion
	alcance = p_alcance
	add_to_group("interactuables")


func texto_accion() -> String:
	return texto.call()


func distancia_uso(p: Vector3) -> float:
	if texto_accion() == "":
		return INF
	return maxf(0.0, Vector2(global_position.x - p.x, global_position.z - p.z).length() - alcance)


func usar(_mundo: Node) -> void:
	accion.call()
