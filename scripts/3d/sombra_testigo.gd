extends Node3D
## TESTIGO de una pieza con la sombra junta (sombra_junta.gd): un nodo vacío dentro de la pieza que avisa
## en el mismo fotograma si se mueve, se esconde o se va del mundo. No hace nada más (no gasta por fotograma).

var junta: Node
var pieza: RefCounted


func _init() -> void:
	set_notify_transform(true)


func _notification(que: int) -> void:
	if pieza == null or not pieza.junto:
		return
	match que:
		NOTIFICATION_TRANSFORM_CHANGED:
			# (al entrar en el mundo también avisa: solo cuenta si de verdad se movió)
			if not get_parent().global_transform.is_equal_approx(pieza.donde):
				junta.soltar(pieza)
		NOTIFICATION_VISIBILITY_CHANGED:
			if is_inside_tree() and not is_visible_in_tree():
				junta.soltar(pieza)
		NOTIFICATION_EXIT_TREE:
			if is_instance_valid(junta) and junta.is_inside_tree():  # (si se cierra la partida entera, da igual)
				junta.soltar(pieza)
