extends SceneTree
## PRUEBA DE RESOLUCIÓN: pasa por cada resolución del menú (en ventana y en pantalla completa)
## y comprueba a qué tamaño se dibuja el 3D de verdad, en píxeles reales.
##   tools/rendimiento/godot_quieto.sh --path . -s res://tools/rendimiento/probar_resolucion.gd -- carpeta_capturas
## Abre la ventana de opciones encima del menú principal y guarda una captura de cada paso.

var n := 0
var paso := 0
var ajustes: Node
var opciones: Control
var carpeta := ""
var fallos := 0
var pasos: Array = []  # [pantalla completa, índice de resolución]


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var args := OS.get_cmdline_user_args()
	carpeta = args[0] if args.size() > 0 else ""
	ajustes = root.get_node("Ajustes")
	for completa in [false, true]:
		for i in ajustes.RESOLUCIONES.size():
			pasos.append([completa, i])
	change_scene_to_file("res://escenas/menu_principal.tscn")


func _process(_d: float) -> bool:
	n += 1
	if n == 10:
		opciones = Control.new()
		opciones.set_script(load("res://scripts/menus/ventana_opciones.gd"))
		root.add_child(opciones)
	# Cada paso: se cambia la opción, se esperan 40 fotogramas (pantalla completa tarda) y se comprueba
	if n >= 20 and (n - 20) % 40 == 0:
		if paso > 0:
			_comprobar(pasos[paso - 1])
		if paso >= pasos.size():
			ajustes.pantalla_completa = false
			ajustes.resolucion = 3
			ajustes.aplicar()
			ajustes.guardar()
			print("RESULTADO: ", "TODO BIEN" if fallos == 0 else "%d FALLOS" % fallos)
			quit()
			return false
		var p: Array = pasos[paso]
		ajustes.pantalla_completa = p[0]
		opciones.lista_resolucion.select(p[1])
		opciones._al_elegir_resolucion(p[1])  # como si se eligiera en la lista
		paso += 1
	return false


func _comprobar(p: Array) -> void:
	var tam: Vector2i = ajustes.tamano_3d()
	var ventana := root.size
	var esperado: int = ajustes.RESOLUCIONES[p[1]][1]
	if esperado == 0 or esperado > ventana.y:
		esperado = ventana.y  # nativa (o más grande que la pantalla): la de la ventana
	var bien := absi(tam.y - esperado) <= 1
	if not bien:
		fallos += 1
	var pantalla := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	print("%s %-18s ventana %dx%d (pantalla %dx%d) -> 3D %dx%d %s" % [
		"COMPLETA" if p[0] else "VENTANA ", ajustes.RESOLUCIONES[p[1]][0], ventana.x, ventana.y,
		pantalla.x, pantalla.y, tam.x, tam.y, "OK" if bien else "MAL (esperaba alto %d)" % esperado])
	if carpeta != "" and p[1] == 3:
		DirAccess.make_dir_recursive_absolute(carpeta)
		root.get_texture().get_image().save_png(carpeta + "/fhd_%s.png" % ("completa" if p[0] else "ventana"))
