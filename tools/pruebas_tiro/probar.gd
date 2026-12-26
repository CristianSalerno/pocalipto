extends SceneTree
## PRUEBA DE LOS TIROS, sin ventana: zonas por arma (de pie, trepado, caído), recarga con balas infinitas,
## una vaina por tiro y a quién alerta el ruido según la distancia.
##   godot --headless --path . -s res://tools/pruebas_tiro/probar.gd
var n := 0
var caso: RefCounted


func _initialize() -> void:
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 13
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_d: float) -> bool:
	n += 1
	if n == 30:
		caso = load("res://tools/pruebas_tiro/%s.gd" % ("caso_cargador" if "cargador" in OS.get_cmdline_user_args() else "caso")).new()
		caso.arbol = self
		caso.todo()
	return false
