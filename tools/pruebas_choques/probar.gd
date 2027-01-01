extends SceneTree
## PRUEBA sin ventana: nunca más de dos manos en primera persona, y choques suaves de la bici y el coche.
##   godot --headless --fixed-fps 60 --path . -s res://tools/pruebas_choques/probar.gd [-- manos | manos1 | manos2 | choques | coches]
## Con «coches»: solosuave (sin comparar con el interruptor apagado), semillaN (otro sitio de prueba), traza (qué estorba).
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
		caso = load("res://tools/pruebas_choques/caso.gd").new()
		caso.arbol = self
		caso.todo()
	return false
