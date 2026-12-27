extends SceneTree
## Saca una foto del menú y otra de la partida (con el HUD) para ver la etiqueta de versión.
##   tools/capturas_luz/godot_quieto.sh --path . --resolution 1280x720 -s res://tools/web/foto_version.gd -- CARPETA
func _initialize() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var a = root.get_node("Ajustes")
	a.intro = false
	a.mostrar_fps = false
	a.mapa_aleatorio = false
	a.hora_inicio = 17
	for par in [["menu", "res://escenas/menu_principal.tscn", 4.0], ["partida", "res://escenas/mundo_3d.tscn", 12.0]]:
		change_scene_to_file(par[1])
		await create_timer(par[2]).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/version_%s.jpg" % [dir, par[0]], 0.9)
		var v = root.get_node("VersionVisible")
		print("version ", par[0], " '", v._texto.text, "' ", v._texto.position, v._texto.size, " a=", v._texto.modulate.a)
	quit()
