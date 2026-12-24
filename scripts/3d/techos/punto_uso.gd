extends Node3D
## Un punto donde se pulsa E (el pie de una escalera, una trampilla...). El texto lo da quien lo pone;
## si viene vacío, aquí ahora no hay nada que hacer.

var texto: Callable
var al_usar: Callable
var alcance := 1.7  # m


func _ready() -> void:
	add_to_group("interactuables")


func distancia_uso(p: Vector3) -> float:
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	# (se cuenta hasta el borde: al pie de una escalera, la escalera gana a los trastos de al lado)
	return INF if d > alcance or absf(p.y - global_position.y) > 1.7 or texto.call() == "" else maxf(d - 0.45, 0.0)


func texto_accion() -> String:
	return texto.call()


func usar(_mundo: Node3D) -> void:
	al_usar.call()
