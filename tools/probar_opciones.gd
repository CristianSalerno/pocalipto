extends SceneTree
## Prueba de la ventana de Opciones y del cambio de teclas (sin tocar el ajustes.cfg de quien juega:
## en las pruebas, Ajustes guarda en ajustes_prueba.cfg).
##   godot --headless --path . -s res://tools/probar_opciones.gd
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/probar_opciones.gd -- /carpeta/de/capturas
## Con carpeta, saca una captura de cada pestaña.

const Controles = preload("res://scripts/controles.gd")

var n := 0
var v: Control
var ajustes: Node
var fallos := 0
var carpeta := ""


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var args := OS.get_cmdline_user_args()
	carpeta = args[0] if args.size() > 0 else ""
	change_scene_to_file("res://escenas/menu_principal.tscn")


func _comprobar(bien: bool, que: String) -> void:
	print(("OK    " if bien else "FALLO ") + que)
	if not bien:
		fallos += 1


func _tiene_tecla(accion: String, codigo: int) -> bool:
	for e in InputMap.action_get_events(accion):
		if e is InputEventKey and e.physical_keycode == codigo:
			return true
	return false


func _cuantos(accion: String, clase: String) -> int:
	var c := 0
	for e in InputMap.action_get_events(accion):
		if e.is_class(clase):
			c += 1
	return c


func _tecla(codigo: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = codigo
	e.keycode = codigo
	e.pressed = true
	return e


func _process(_d: float) -> bool:
	n += 1
	if n == 10:
		ajustes = root.get_node("Ajustes")
		# Lo de fábrica, sin duplicados
		_comprobar(_tiene_tecla("interactuar", KEY_E) and _cuantos("interactuar", "InputEventKey") == 1, "interactuar = E (una sola vez)")
		_comprobar(_cuantos("mover_arriba", "InputEventKey") == 2, "mover_arriba = W y flecha")
		ajustes.aplicar_controles()
		ajustes.aplicar_controles()
		_comprobar(_cuantos("mover_arriba", "InputEventKey") == 2 and _cuantos("cambiar_arma", "InputEventJoypadButton") == 1, "aplicar dos veces no duplica")
		_comprobar(_cuantos("pistola", "InputEventJoypadButton") == 0, "R1 ya no es solo pistola")
		_comprobar(_cuantos("correr", "InputEventJoypadMotion") == 1, "L2 corre")
		_comprobar(_cuantos("mirar_derecha", "InputEventJoypadMotion") == 1, "stick derecho para mirar")
		v = Control.new()
		v.set_script(load("res://scripts/menus/ventana_opciones.gd"))
		root.add_child(v)
	if n == 20:
		_captura("game")
		v._elegir_pestana(1)
	if n == 30:
		_captura("graphics")
		v._elegir_pestana(2)
	if n == 40:
		_captura("sound")
		v._elegir_pestana(3)
	if n == 50:
		_captura("controls")
		# Cambiar "golpear" (F) a G: G era "fabricar" → se intercambian
		v._empezar_captura("golpear", "tecla")
		v._esperando["desde"] = 0
		v._input(_tecla(KEY_G))
		_comprobar(_tiene_tecla("golpear", KEY_G) and _tiene_tecla("fabricar", KEY_F), "golpear=G y fabricar=F (intercambio)")
		_comprobar(v.aviso.text.contains("swapped"), "aviso de choque: " + v.aviso.text)
		# Esc cancela
		v._empezar_captura("golpear", "tecla")
		v._esperando["desde"] = 0
		v._input(_tecla(KEY_ESCAPE))
		_comprobar(_tiene_tecla("golpear", KEY_G) and v._esperando.is_empty(), "Esc cancela")
		# Poner W a "construir_pieza" (otro grupo): no choca con andar
		v._empezar_captura("mover_arriba", "tecla")
		v._esperando["desde"] = 0
		v._input(_tecla(KEY_I))
		_comprobar(_tiene_tecla("mover_arriba", KEY_I) and not _tiene_tecla("inventario", KEY_I) and _tiene_tecla("inventario", KEY_TAB), "I quitada de repuesto de inventario")
		# Botón del mando: cambiar_arma a □ (golpear) → intercambio
		v._empezar_captura("cambiar_arma", "mando")
		v._esperando["desde"] = 0
		var b := InputEventJoypadButton.new()
		b.button_index = JOY_BUTTON_X
		b.pressed = true
		v._input(b)
		_comprobar(Controles.boton_de("cambiar_arma", ajustes.botones_propios) == JOY_BUTTON_X and Controles.boton_de("golpear", ajustes.botones_propios) == JOY_BUTTON_RIGHT_SHOULDER, "botón □ ↔ R1")
		# Se guarda y se carga
		ajustes.guardar()
		ajustes.teclas_propias = {}
		ajustes.cargar("user://ajustes_prueba.cfg")
		_comprobar(ajustes.teclas_propias.get("golpear", 0) == KEY_G, "se guarda y se vuelve a cargar")
	if n == 60:
		_captura("controls_cambiadas")
		v._teclas_de_fabrica()
		_comprobar(_tiene_tecla("golpear", KEY_F) and _tiene_tecla("inventario", KEY_I) and ajustes.botones_propios.is_empty(), "reset a fábrica")
		# Música: el ajuste multiplica lo que pide el director de tensión
		var sv := root.get_node("SonidoVivo")
		ajustes.volumen_musica = 0.5
		ajustes.aplicar()
		sv.volumen_bus("Musica", 0.5)
		var db := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica"))
		_comprobar(absf(db_to_linear(db) - 0.25) < 0.01, "música 0,5 × tensión 0,5 = 0,25 (%.3f)" % db_to_linear(db))
		sv.volumen_bus("Musica", 1.0)
		ajustes.volumen_musica = 1.0
		# Radio: su volumen se guarda aparte del de la música
		ajustes.volumen_radio = 0.35
		ajustes.guardar()
		ajustes.volumen_radio = 1.0
		ajustes.cargar("user://ajustes_prueba.cfg")
		_comprobar(absf(ajustes.volumen_radio - 0.35) < 0.001 and ajustes.volumen_musica == 1.0, "el volumen de la radio se guarda y se vuelve a cargar")
		ajustes.volumen_radio = 1.0
		ajustes.sombras = 2
		ajustes.aplicar()
		_comprobar(root.positional_shadow_atlas_size == 8192, "sombras altas")
		ajustes.sombras = 1
		ajustes.aplicar()
		_comprobar(root.positional_shadow_atlas_size == 4096 and Engine.max_fps == 0, "de fábrica: sombras 4096, sin límite de fps")
	if n == 70:
		v.cerrar()
		print("RESULTADO: ", "TODO BIEN" if fallos == 0 else "%d FALLOS" % fallos)
		quit()
	return false


func _captura(nombre: String) -> void:
	if carpeta == "" or DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(carpeta)
	root.get_texture().get_image().save_png(carpeta + "/opciones_%s.png" % nombre)
