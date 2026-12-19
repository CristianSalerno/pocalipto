extends SceneTree
## Abre la ventana de opciones encima del menú principal y guarda una captura (prueba rápida).
##   tools/rendimiento/godot_quieto.sh --path . -s res://tools/rendimiento/ver_opciones.gd -- salida.png
var n := 0
func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	change_scene_to_file("res://escenas/menu_principal.tscn")
func _process(_d: float) -> bool:
	n += 1
	if n == 10:
		var v := Control.new()
		v.set_script(load("res://scripts/menus/ventana_opciones.gd"))
		root.add_child(v)
	if n == 40:
		var salida: String = OS.get_cmdline_user_args()[0]
		root.get_texture().get_image().save_png(salida)
		quit()
	return false
