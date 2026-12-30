extends SceneTree
## Prueba y fotos de la ventana de inventario nueva. Uso:
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/inventario/probar.gd -- <carpeta> <ancho> <alto> [solo]

var carpeta := ""
var tam := Vector2i(1280, 720)
var solo := ""
var mundo: Node
var fallos := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	carpeta = a[0]
	tam = Vector2i(int(a[1]), int(a[2]))
	solo = a[3] if a.size() > 3 else ""
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.size = tam
	var aj: Node = root.get_node("Ajustes")
	aj.mapa_aleatorio = false
	aj.intro = false
	aj.hora_inicio = 13
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_todo.call_deferred()


func espera(n := 4) -> void:
	for i in n:
		await process_frame


func foto(nombre: String) -> void:
	root.get_node("Ajustes")._texto_fps.visible = false
	await espera(26)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%d.png" % [carpeta, nombre, tam.y])
	print("FOTO ", nombre)


func mira(que: String, bien: bool) -> void:
	if not bien:
		fallos += 1
	print("OK   " if bien else "MAL  ", que)


func tecla(codigo: int) -> void:
	for p in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = codigo
		e.keycode = codigo
		e.pressed = p
		Input.parse_input_event(e)
		await espera(3)


func dar(cosas: Array) -> void:
	var m: Node = mundo.mochila
	for c in cosas:
		var o: Dictionary = mundo.ventana_inventario.Objetos.OBJETOS.get(c[0], {})
		if o.is_empty():
			print("no existe ", c[0])
			continue
		m.contenido[o["nombre"]] = m.cantidad(o["nombre"]) + c[1]
	m.cambiada.emit()
	await espera(6)


func _todo() -> void:
	await espera(5)
	mundo = current_scene
	while mundo == null or mundo.get("jugador") == null or mundo.get("arsenal") == null:
		await espera(5)
		mundo = current_scene
	await espera(60)
	root.size = tam  # Ajustes la deja en su tamaño al arrancar
	await espera(10)
	print("FOTO tamaño real ", root.size)
	var m: Node = mundo.mochila
	var v: Node = mundo.ventana_inventario
	m.contenido["Woodski"] = 0
	await espera(6)
	await tecla(KEY_TAB)
	await espera(10)
	var n: Node = v._la
	mira("abre con Tab", v.abierta and n.visible)
	mira("ropa propia puesta", n.puesto("torso") != "" and n.puesto("piernas") != "")
	mira("cuatro armas", v.tiene("asalto") and v.tiene("doscanos") and v.tiene("cerrojo") and v.tiene("pistola"))
	if solo == "" or solo == "wear":
		await foto("1_wear_inicio")
		await dar([["mochila_militar", 1], ["cinturon_conscripto", 1]])
		n.ponerse("mochila_militar")
		n.ponerse("cinturon_conscripto")
		await dar([["ushanka", 1], ["telogreika", 1], ["chaleco_miliciano", 1], ["bufanda", 1], ["guantes", 1], ["valenki", 1], ["casco_acero", 1]])
		for t in ["ushanka", "telogreika", "chaleco_miliciano", "mochila_militar", "cinturon_conscripto", "bufanda", "guantes", "valenki"]:
			n.ponerse(t)
			await espera(3)
		mira("abrigado", n.puesto("torso") == "telogreika" and n.puesto("espalda") == "mochila_militar")
		n.elegida = "o:casco_acero"
		n._refrescar(true)
		await foto("1_wear_abrigado")
		for l in [["sombrero"], ["lentes"], ["cuello"], ["torso"], ["pecho"], ["manos"], ["piernas"], ["pies"]]:
			if n.puesto(l[0]) != "":
				n.sacarse(n.puesto(l[0]))
				await espera(3)
		mira("todo fuera", n.puesto("torso") == "" and n.puesto("piernas") == "" and n.puesto("pies") == "")
		await foto("1_wear_ropa_interior")
		await dar([["mochila_militar", 1], ["cinturon_conscripto", 1]])
		n.ponerse("mochila_militar")
		n.ponerse("cinturon_conscripto")
		await dar([["ushanka", 1], ["telogreika", 1], ["chaleco_miliciano", 1], ["bufanda", 1], ["guantes", 1], ["valenki", 1], ["casco_acero", 1]])
		for t in ["ushanka", "telogreika", "jean", "botas", "lentes_redondos"]:
			if v.Objetos.OBJETOS.has(t) and m.cantidad(v.Objetos.OBJETOS[t]["nombre"]) > 0:
				n.ponerse(t)
				await espera(2)
	if solo == "" or solo == "armas":
		if solo != "":
			await dar([["mochila_militar", 1]])
			n.ponerse("mochila_militar")
		await dar([["hacha", 1], ["botella", 2]])
		await tecla(KEY_2)
		mira("tecla 2 = armas", n.pestana == "WEAPONS")
		v.empunar("asalto")
		await foto("2_weapons_asalto")
		n.colgar("hacha")
		n.colgar("cerrojo", "secundaria")
		mira("ranuras", v.ranuras["golpe"] == "hacha" and v.ranuras["secundaria"] == "cerrojo")
		n.empunar("hacha")
		mira("hacha en mano", v.en_mano() == "hacha")
		await foto("2_weapons_hacha")
		n.empunar("pistola")
		mira("pistola en mano", v.en_mano() == "pistola")
		await espera(10)
		n.elegida = "a:doscanos"
		n._refrescar(true)
		await foto("2_weapons_pistola")
	if solo == "" or solo == "mochila":
		if solo != "":
			await dar([["mochila_militar", 1]])
			n.ponerse("mochila_militar")
		await dar([["l", 2], ["a", 2], ["v", 3], ["m", 7], ["c", 30], ["t", 5], ["k", 1], ["tushonka", 1], ["analgesico", 2], ["cartuchos", 9], ["moneda", 14], ["vodka", 1]])
		await tecla(KEY_3)
		var antes: int = m.cantidad("Woodski")
		n.elegida = "o:m"
		n._refrescar(true)
		await espera(4)
		await tecla(KEY_Q)
		mira("Q tira uno", m.cantidad("Woodski") == antes - 1)
		n.abrir_menu()
		await foto("3_backpack_menu")
		n._cerrar_menu()
		await tecla(KEY_LEFT)
		mira("flecha mueve", n.elegida != "o:m")
		v.tirar(v.nombre_de("asalto"))
		mira("el asalto no se tira", v.tiene("asalto"))
		await foto("3_backpack")
	if solo == "" or solo == "craft":
		await tecla(KEY_4)
		await foto("4_craft")
	if solo == "" or solo == "estado":
		mundo.supervivencia.salud = 62.0
		mundo.modulo("tiendas").cuerpo.poner("sangrado", 60.0)
		await tecla(KEY_5)
		await foto("5_status")
	# guardar (por el mismo sitio que la partida), cambiarlo todo y cargar: tiene que volver igual
	var frio: Object = mundo.modulo("frio")
	if n.puesto("torso") != "telogreika":
		n.ponerse("telogreika")
		await espera(8)
	var antes_mochila: Dictionary = m.contenido.duplicate()
	var ropa := {}
	for l in ["sombrero", "torso", "piernas", "pies", "espalda"]:
		ropa[l] = n.puesto(l)
	var armas: Dictionary = v.ranuras.duplicate()
	var g: Dictionary = JSON.parse_string(JSON.stringify(frio.guardar()))
	for nombre in antes_mochila:  # con la mochila llena no deja sacarse nada
		if not v.Objetos.OBJETOS.get(m.tipo_de(nombre), {}).has("prenda"):
			m.contenido.erase(nombre)
	v.asegurar_armas()
	n.sacarse("telogreika")
	await espera(8)
	n.descolgar("principal")
	await espera(8)
	mira("cambió antes de cargar", n.puesto("torso") != "telogreika" and v.ranuras["principal"] != armas["principal"])
	m.contenido.merge(antes_mochila, true)
	frio.cargar(g)
	await espera(8)
	var igual := true
	for l in ropa:
		igual = igual and n.puesto(l) == ropa[l]
	mira("vuelve la ropa", igual and n.puesto("torso") == "telogreika")
	mira("vuelven las armas", v.ranuras == armas)
	print("ropa ", ropa, " armas ", armas)
	await tecla(KEY_TAB)
	mira("cierra con Tab", not v.abierta and mundo.jugador.puede_moverse)
	print("FALLOS ", fallos)
	quit()
