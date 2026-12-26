extends SceneTree
## Fotos de los tiros (ventana invisible):
##   ../_cierre/con_godot.sh tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 60 -s res://tools/pruebas_tiro/fotos.gd -- CARPETA situación [situación…]
## Situaciones: noche_dentro noche_fuera dia vainas impactos marca
var n := 0
var caso: RefCounted


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.calidad_alta = true
	ajustes.hora_inicio = 23
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_d: float) -> bool:
	n += 1
	if n == 20:
		caso = load("res://tools/pruebas_tiro/fotos_caso.gd").new()
		caso.arbol = self
		caso.todo(OS.get_cmdline_user_args())
	if n > 20 and current_scene:
		caso.cada()
	return false
