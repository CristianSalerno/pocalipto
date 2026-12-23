extends Node3D
## El maletín cuelga derecho de la mano, haga lo que haga el brazo.

func _process(_delta: float) -> void:
	var padre := get_parent_node_3d()
	var frente := -padre.global_basis.z
	global_basis = Basis(Vector3.UP, atan2(-frente.x, -frente.z) + PI / 2.0)
