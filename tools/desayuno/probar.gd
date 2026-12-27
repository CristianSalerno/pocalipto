extends SceneTree
## Fotos y comprobación corta del desayuno (DE-01), con ventana invisible y sin atrapar el ratón:
##   QUIETO_MAX=240 tools/capturas_luz/godot_quieto.sh --path . -s res://tools/desayuno/probar.gd -- CARPETA [parte ...]
## Partes: fp, tp, inventario, premio, puesto (sin ninguna, todas)

var carpeta := "/tmp"
var partes: PackedStringArray
var mundo: Node
var vicios: Node
var camara: Camera3D


func _initialize() -> void:
	root.disable_3d = true  # el 3D solo se dibuja para las fotos: la tarjeta gráfica está compartida
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var a := OS.get_cmdline_user_args()
	carpeta = a[0]
	partes = a.slice(1)
	var aj := root.get_node("Ajustes")
	aj.mapa_aleatorio = false
	aj.intro = false
	aj.hora_inicio = 8
	aj.ahorro["precalentar"] = false  # carga antes (solo en esta corrida)
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_todo.call_deferred()


func espera(n := 4) -> void:
	for i in n:
		await process_frame


func toca(parte: String) -> bool:
	return partes.is_empty() or parte in partes


func mira(que: String, bien: bool) -> void:
	print("OK   " if bien else "MAL  ", que)


func foto(nombre: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	root.disable_3d = false
	await espera(14)  # (con el tiempo parado) para que se asienten las luces
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [carpeta, nombre], 0.9)
	print("FOTO %s a los %d s" % [nombre, Time.get_ticks_msec() / 1000])
	root.disable_3d = true


func dar(cosas: Array) -> void:
	for c in cosas:
		mundo.mochila.anadir(c[0], c[1])
	await espera(4)


func usar(tipo: String) -> bool:
	return vicios.usar_objeto(tipo, load("res://datos/objetos.gd").OBJETOS[tipo])


## Toma un café y saca una foto en cada momento (el tiempo se para mientras tanto).
func cafe(prefijo: String, momentos: Dictionary) -> void:
	mira(prefijo + ": empieza el café", usar("cafe"))
	for nombre in momentos:
		while vicios._t_cafe >= 0.0 and vicios._t_cafe < momentos[nombre]:
			await process_frame
		if camara:
			_encuadrar()
		Engine.time_scale = 0.0
		await espera(3)
		await foto(prefijo + "_" + nombre)
		Engine.time_scale = 1.0
	while vicios._t_cafe >= 0.0:
		await process_frame


func _encuadrar() -> void:
	var cab: Node3D = vicios.yo._rig["cabeza"]
	var frente: Vector3 = (vicios._boca()[1] as Vector3)
	frente.y = 0.0
	frente = frente.normalized()
	var lado := frente.cross(Vector3.UP)
	camara.global_position = cab.global_position + frente * 0.95 - lado * 0.6 + Vector3(0, 0.05, 0)
	camara.look_at(cab.global_position + Vector3(0, -0.08, 0))


func _todo() -> void:
	await espera(5)
	mundo = current_scene
	while mundo == null or mundo.get("jugador") == null or mundo.get("arsenal") == null:
		await espera(5)
		mundo = current_scene
	await espera(20)
	print("CARGADO en %d s" % (Time.get_ticks_msec() / 1000))
	root.size = Vector2i(1280, 720)
	mundo.depuracion.inmortal = true
	mundo.clima.poner("despejado", 600.0)
	mundo.reloj.minutos = 8 * 60.0
	vicios = mundo.modulo("vicios")
	for r in mundo.find_children("*", "Node", true, false).filter(func(n): return n.get_script() and n.get_script().resource_path.ends_with("raton_fp.gd")):
		r.process_mode = Node.PROCESS_MODE_DISABLED  # que nunca atrape el ratón
	await dar([["cafe", 2], ["vodka", 1], ["cigarrillos", 5], ["fosforos", 2]])
	if toca("premio"):
		await _premio()
	if toca("puesto"):
		await _puesto()
	if toca("inventario"):
		var v: Node = mundo.ventana_inventario
		v.alternar()
		print("inventario abierto a los %d s" % (Time.get_ticks_msec() / 1000))
		await espera(6)
		var n: Node = v._la
		n.ir_a("BACKPACK")
		n._filtrar(n.FILTROS["BACKPACK"].map(func(f): return f[0]).find("BREAKFAST"))
		await espera(8)
		await foto("inventario")
		v.alternar()
		await espera(4)
	mundo.hud.visible = false  # que los avisos no tapen la mano
	if toca("fp"):
		mundo.primera_persona = true
		mundo.jugador.primera_persona = true
		await espera(20)
		await cafe("fp", {"reposo": 1.35, "sorbo1": 1.95})
		mundo.primera_persona = false
		mundo.jugador.primera_persona = false
	if toca("tp"):
		camara = Camera3D.new()
		camara.fov = 45.0
		root.add_child(camara)
		camara.current = true
		await cafe("tp", {"reposo": 1.35, "sorbo1": 1.95, "sorbo3": 4.6})
		camara.queue_free()
		camara = null
		mundo.camara.current = true
	print("FIN")
	quit()


func _premio() -> void:
	if "energia" in mundo.supervivencia:
		mundo.supervivencia.energia = 40.0
	var energia: float = mundo.supervivencia.energia if "energia" in mundo.supervivencia else -1.0
	mira("el café arranca", usar("cafe"))
	mira("no se puede beber dos cosas a la vez", not usar("vodka"))
	while vicios._t_cafe >= 0.0:
		await process_frame
	print("energía ", energia, " -> ", mundo.supervivencia.energia if "energia" in mundo.supervivencia else -1.0)
	print("pista: ", vicios.pistas())
	usar("vodka")
	await espera(2)
	if vicios._t_trago < 0.0:
		vicios._beber()
	while vicios._t_trago >= 0.0:
		await process_frame
	usar("cigarrillos")
	await espera(2)
	while vicios._t_encender >= 0.0:
		await process_frame
	mira("desayuno completo", vicios.desayunado > 0.0 and vicios._dia_premio == mundo.reloj.dia)
	await espera(3)
	mira("el estado se aplica", mundo.jugador.efectos.has("desayuno"))
	var g: Dictionary = JSON.parse_string(JSON.stringify(vicios.guardar()))
	vicios.cargar(g)
	mira("guardar y cargar", vicios.desayunado > 0.0 and vicios._dia_premio == mundo.reloj.dia)
	vicios.cargar({})
	mira("partida vieja sin desayuno", vicios.desayunado == 0.0 and vicios._dia_premio == -1)
	vicios.cargar(g)
	vicios.desayunado = 200.0
	vicios._desayunar("cafe")
	mira("una sola vez por día", vicios.desayunado <= 200.0)
	await create_timer(3.8).timeout
	await foto("premio")


func _puesto() -> void:
	var e: Node3D = null
	for otro in mundo.modulo("casas").edificios:
		if otro.nombre == "kiosco" and (e == null or otro.global_position.length() < e.global_position.length()):
			e = otro
	mira("hay kiosco", e != null)
	if e == null:
		return
	mundo.jugador.global_position = e.global_transform * Vector3(4.6, 0.2, 7.2)
	await espera(30)
	for i in 400:
		if e.montada and mundo.modulo("tiendas").puestos_hechos.has(e.indice):
			break
		await process_frame
	await espera(30)
	var tipos := {}
	var mesa: Vector3 = e.pisos[0].global_transform * Vector3(3.35, 0.8, 4.72)
	for o in get_nodes_in_group("interactuables"):
		if "tipo" in o and o.global_position.distance_to(mesa) < 1.0:
			tipos[o.tipo] = o.cantidad
	print("sobre la mesa: ", tipos)
	mira("los tres sobre la mesa", tipos.has_all(["cafe", "vodka", "cigarrillos"]))
	camara = Camera3D.new()
	camara.fov = 45.0
	root.add_child(camara)
	camara.current = true
	mundo.hud.visible = false
	camara.global_position = e.pisos[0].global_transform * Vector3(5.0, 1.75, 8.6)
	camara.look_at(e.pisos[0].global_transform * Vector3(2.4, 1.1, 4.5))
	await espera(4)
	await foto("puesto")
	camara.global_position = mesa + (e.global_basis * Vector3(0.12, 0.3, 0.75))
	camara.look_at(mesa + Vector3(0, 0.05, 0))
	await espera(4)
	await foto("puesto_cerca")
	for o in get_nodes_in_group("interactuables"):
		if "tipo" in o and o.tipo == "cafe" and o.global_position.distance_to(mesa) < 1.0:
			camara.global_position = o.global_position + e.global_basis * Vector3(0.1, 0.22, 0.36)
			camara.look_at(o.global_position + Vector3(0, 0.08, 0))
	await espera(4)
	await foto("cafe_cerca")
	camara.queue_free()
	camara = null
	mundo.camara.current = true
	mundo.hud.visible = true
