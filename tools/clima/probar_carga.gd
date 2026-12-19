extends SceneTree
## Prueba rápida: carga la partida unos segundos y se cierra (sin ventana). Para ver si hay errores.
var n := 0


func _initialize() -> void:
	root.get_node("Ajustes").intro = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_d: float) -> bool:
	n += 1
	if n == 120:
		print("CARGA OK")
		quit()
	return false
