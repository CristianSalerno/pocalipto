extends SceneTree
## Abre el patio de pruebas de los vehículos sin pasar por el menú (ver scripts/3d/patio_vehiculos.gd).


func _initialize() -> void:
	root.get_node("Ajustes").patio_vehiculos = true
	change_scene_to_file("res://escenas/mundo_3d.tscn")
