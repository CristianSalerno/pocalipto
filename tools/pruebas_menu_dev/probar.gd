extends SceneTree
## PRUEBA DEL MENÚ DE DESARROLLO (F2): que cabe en la pantalla, que se usa con ratón y con teclas,
## que añade objetos y que con materiales infinitos el inventario los enseña todos.
## Sale con código 1 si algo falla. Con carpeta, guarda además fotos (necesita ventana):
##   tools/rendimiento/godot_quieto.sh --path . -s res://tools/pruebas_menu_dev/probar.gd -- /tmp/menu_dev
##   godot --headless --path . -s res://tools/pruebas_menu_dev/probar.gd
## No toca la partida guardada.

var carpeta := ""
var n := 0
var fallos := 0
var m: Node
var d: CanvasLayer
var antes := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		carpeta = args[0]
		DirAccess.make_dir_recursive_absolute(carpeta)
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 13
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _comprobar(si: bool, que: String) -> void:
	print(("  ok    " if si else "  FALLO ") + que)
	fallos += 0 if si else 1


func _foto(nombre: String) -> void:
	if carpeta != "":
		root.get_texture().get_image().save_png(carpeta.path_join(nombre + ".png"))


func _tecla(k: Key) -> void:
	for apretada in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = apretada
		root.push_input(e, true)


func _raton(donde: Vector2, boton := MOUSE_BUTTON_LEFT) -> void:
	var mov := InputEventMouseMotion.new()
	mov.position = donde
	mov.global_position = donde
	root.push_input(mov, true)
	for apretado in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = boton
		e.position = donde
		e.global_position = donde
		e.pressed = apretado
		root.push_input(e, true)


func _boton(caja: Node, texto: String) -> Control:
	for b in caja.get_children():
		if texto in b.text:
			return b
	return null


func _clic(caja: Node, texto: String) -> void:
	var b := _boton(caja, texto)
	_comprobar(b != null, "existe \"" + texto + "\"")
	if b:
		_raton(b.get_global_rect().get_center())


func _process(_delta: float) -> bool:
	m = current_scene
	if m == null or m.get("jugador") == null or m.get("depuracion") == null:
		return false
	d = m.depuracion
	var inv: CanvasLayer = m.ventana_inventario
	n += 1
	match n:
		120:
			_tecla(KEY_F2)
		130:
			_comprobar(d.abierto, "F2 lo abre")
			for i in d.secciones.size():
				print("        ", d.secciones[i][0], ": ", d.secciones[i][1].size())
			_comprobar(root.get_visible_rect().encloses(d.panel.get_global_rect()), "el panel cabe entero en la pantalla")
			_comprobar(root.get_visible_rect().encloses(_boton(d.lista, "Infinite").get_global_rect()), "los materiales infinitos se ven al abrir")
			_foto("1_principal")
			_clic(d.pestanas, "Items")
		140:
			_comprobar(d.secciones[d.seccion][0] == "Items", "clic en la sección Items")
			antes = m.mochila.cantidad("Woodski")
			d.rollo.ensure_control_visible(_boton(d.lista, "Woodski "))
		145:
			_clic(d.lista, "Woodski ")
		150:
			_comprobar(m.mochila.cantidad("Woodski") == antes + 10, "clic en Wood añade 10")
			_foto("2_objetos")
			d.rollo.scroll_vertical = 0
		155:
			_raton(d.rollo.get_global_rect().get_center(), MOUSE_BUTTON_WHEEL_DOWN)
		160:
			_comprobar(d.rollo.scroll_vertical > 0, "la rueda baja por la lista")
			for i in d.secciones.size():  # todas las secciones, con el teclado
				_tecla(KEY_RIGHT)
			_comprobar(d.secciones[d.seccion][0] == "Items", "las flechas dan la vuelta a las secciones")
			_tecla(KEY_RIGHT)
			_tecla(KEY_UP)  # a la última de la lista
		170:
			var b: Control = d.lista.get_child(d.seleccion)
			_comprobar(d.seleccion == d.opciones.size() - 1 and d.rollo.get_global_rect().grow(1).encloses(b.get_global_rect()), "la opción elegida con flechas queda a la vista")
			_foto("3_ir_a")
			_tecla(KEY_LEFT)
			_tecla(KEY_LEFT)
			_tecla(KEY_E)
		180:
			_comprobar(m.mochila.infinito, "E activa los materiales infinitos")
			_clic(d.lista, "Immortal")
		185:
			_comprobar(d.inmortal, "clic activa el modo inmortal")
			_foto("4_activados")
			_tecla(KEY_ESCAPE)
		190:
			_comprobar(not d.abierto and not paused, "Esc lo cierra y el juego sigue")
			inv.alternar()
		200:
			_comprobar(inv.huecos_dibujados.size() >= m.mochila.contenido.size(), "el inventario dibuja los %d objetos" % m.mochila.contenido.size())
			_comprobar(root.get_visible_rect().encloses(inv.rollo_recetas.get_parent().get_global_rect()), "el inventario cabe en la pantalla")
			_foto("5_inventario")
			inv.rollo_rejilla.scroll_vertical = 600
		205:
			m.mochila.cambiada.emit()  # como al usar algo: se redibuja
		210:
			_comprobar(inv.rollo_rejilla.scroll_vertical == 600, "al redibujarse no salta al principio")
			inv.seleccion = 120
			d._alternar_infinito()
		220:
			_comprobar(inv.huecos_dibujados.size() == m.mochila.HUECOS, "sin infinitos vuelve a los huecos de la mochila")
			_comprobar(m.mochila.cantidad("Woodski") == antes + 10 and m.mochila.huecos_usados() <= m.mochila.HUECOS, "y a lo que llevabas antes")
			_foto("6_inventario_normal")
			print("RESULTADO: ", "todo bien" if fallos == 0 else "%d fallos" % fallos)
			quit(1 if fallos else 0)
	return false
