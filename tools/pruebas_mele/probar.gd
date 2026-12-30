extends SceneTree
## PRUEBA DE LAS ARMAS DE MANO, sin ventana: fichas, botín, empujón, caída, susto, muerte, pared y fuego amigo.
##   godot --headless --path . -s res://tools/pruebas_mele/probar.gd
var n := 0
var caso: RefCounted


func _initialize() -> void:
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 13
	ajustes.ahorro["precalentar"] = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_d: float) -> bool:
	n += 1
	if n == 30:
		caso = load("res://tools/pruebas_mele/caso.gd").new()
		caso.arbol = self
		caso.todo()
	return false
