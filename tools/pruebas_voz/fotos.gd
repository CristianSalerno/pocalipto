extends SceneTree
## Fotos del aviso en pantalla, del teléfono en llamada y de Options > Sound, con ventana INVISIBLE:
##   tools/capturas_luz/godot_quieto.sh --path . -s tools/pruebas_voz/fotos.gd -- /carpeta
## No abre el micrófono (voz inventada).

const Falsa = preload("res://tools/pruebas_voz/voz_falsa.gd")
var carpeta := "/tmp"
var n := 0
var red: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		carpeta = args[0]
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var a = root.get_node("Ajustes")
	a.mapa_aleatorio = false
	a.intro = false
	a.hora_inicio = 13
	a.voz_activa = false


func _process(_d: float) -> bool:
	n += 1
	if n == 2:
		red = root.get_node("Red")
		var e: String = red.crear()
		if e != "":
			print("FALLO: ", e)
			quit(1)
			return false
		change_scene_to_file("res://escenas/mundo_3d.tscn")
		_todo()
	return false


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(carpeta.path_join(nombre + ".png"))


func _todo() -> void:
	while red.mundo == null or red.mundo.get("movil") == null or red.mundo.get("jugador") == null:
		await process_frame
	await create_timer(6.0).timeout
	var voz: Node = red.extra.voz
	var mundo: Node = red.mundo
	mundo.depuracion.inmortal = true
	voz.sonido_prueba = Falsa.habla()
	voz.poner_activa(true)
	Input.action_press("hablar")
	await create_timer(1.0).timeout
	voz.set_process(false)  # nadie más conectado: el nombre de quien habla se pone a mano
	voz.indicador.hablan.assign(["Conie", "Pablo  (phone)"])
	voz.indicador.refrescar()
	await _foto("voz_transmite")
	Input.action_release("hablar")
	mundo.movil.alternar()
	red.jugadores[7] = {"nombre": "Conie"}
	mundo.movil.contactos[7] = {"rayas": 4, "t": 0.0}
	mundo.movil.llamada = {"clave": "p7", "para": 7, "estado": "hablando", "t": 12.0}
	mundo.movil.set_process(false)
	mundo.movil._ir("llamada")
	await create_timer(1.5).timeout
	await _foto("voz_llamada")
	var v := CanvasLayer.new()
	v.layer = 60
	root.add_child(v)
	var o := Control.new()
	o.set_script(load("res://scripts/menus/ventana_opciones.gd"))
	v.add_child(o)
	await create_timer(0.5).timeout
	o._elegir_pestana(2)
	await create_timer(1.0).timeout
	await _foto("voz_opciones")
	print("FOTOS LISTAS")
	quit(0)
