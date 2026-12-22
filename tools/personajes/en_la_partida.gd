extends SceneTree
## Fotos del jugador DENTRO de la partida: con cada cuerpo, con la pistola, la pala, el celular y en bici.
## Con ventana y sin robar el foco. No guarda nada en los ajustes de quien juega.
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/personajes/en_la_partida.gd -- [cuerpos con comas] [cosas con comas]
##   cosas: quieto, andar, pistola, pala, puno, celular, bici, juego (la cámara de siempre)
## Guarda en _capturas_personajes/partida_<cuerpo>.png (una fila por cuerpo).

const TAM := Vector2i(420, 560)
const CARAS := {"neutro": "comun", "gordo": "redonda", "flaco": "huesuda", "gorda": "pera", "flaca": "caballo", "enano": "frentudo"}

var mundo: Node
var visor: SubViewport
var camara: Camera3D
var personajes: GDScript   # (con load: con -s, los autoload no existen todavía al compilar esto)


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var a := root.get_node("Ajustes")
	a.mapa_aleatorio = false
	a.intro = false
	a.hora_inicio = 13
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_fotos.call_deferred()


func _esperar(seg: float) -> void:
	for i in int(seg * 60.0):
		await physics_frame


func _foto(j: Node3D, desde: Vector3, alto := 0.95) -> Image:
	for i in 3:
		var t := Transform3D(Basis(Vector3.UP, j.mirando), j.global_position)
		camara.global_position = t * desde
		camara.look_at(j.global_position + Vector3(0, alto, 0))
		await process_frame
	await RenderingServer.frame_post_draw
	return visor.get_texture().get_image()


func _fotos() -> void:
	var args := OS.get_cmdline_user_args()
	var cuerpos := Array(args[0].split(",")) if args.size() > 0 else CARAS.keys()
	var cosas := Array(args[1].split(",")) if args.size() > 1 else ["quieto", "andar", "pistola", "pala", "celular", "bici"]
	await _esperar(1.5)
	mundo = current_scene
	personajes = load("res://scripts/3d/personajes/personajes.gd")
	mundo.depuracion.inmortal = true
	mundo.clima.poner("despejado", 600.0)
	mundo.reloj.minutos = 13 * 60.0
	visor = SubViewport.new()
	visor.size = TAM
	visor.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(visor)
	camara = Camera3D.new()
	camara.fov = 38.0
	visor.add_child(camara)
	camara.current = true
	var j = mundo.jugador
	j.global_position = Vector3(29.5, 0.1, 24.0)   # en medio de la calle
	var inicio: Vector3 = j.global_position
	var carpeta := ProjectSettings.globalize_path("res://_capturas_personajes/")
	DirAccess.make_dir_recursive_absolute(carpeta)
	for c in cuerpos:
		var receta: Dictionary = personajes.Receta.inicial()
		receta["cuerpo"] = c
		receta["cara"] = CARAS[c]
		root.get_node("Ajustes").personaje = receta
		j.rehacer_muneco()
		var fila: Array[Image] = []
		for cosa in cosas:
			for z in get_nodes_in_group("enemigos"):
				z.queue_free()
			j.global_position = inicio
			j.velocity = Vector3.ZERO
			j.lleva_pistola = cosa == "pistola"
			j.lleva_pala = cosa in ["pala", "golpe"]
			if mundo.movil.abierto != (cosa == "celular"):
				mundo.movil.alternar()
			var desde := Vector3(1.7, 1.35, -2.9)
			if cosa == "bici":
				var b = mundo.crear_bici(inicio + Vector3(1.5, 0, 0), PI / 2, "foto")
				b.collision_mask = 0
				b.bateria = 100.0
				await _esperar(0.2)
				mundo.subir_a_bici(b)
				Input.action_press("mover_arriba")
				await _esperar(1.3)
				fila.append(await _foto(j, Vector3(-3.4, 1.3, -1.2)))
				Input.action_release("mover_arriba")
				Input.action_press("mover_abajo")
				await _esperar(1.6)
				Input.action_release("mover_abajo")
				await _esperar(0.7)
				fila.append(await _foto(j, Vector3(-3.0, 1.3, -1.8)))
				mundo.bajar_de_bici()
				await _esperar(0.3)
				b.queue_free()
				continue
			if cosa == "puno":
				j.tiempo_golpe = 0.2
			if cosa == "andar":
				Input.action_press("mover_abajo")
				await _esperar(0.7)
			else:
				await _esperar(0.9)
			if cosa == "juego":
				var img := root.get_texture().get_image()
				var lado := mini(img.get_width(), img.get_height()) / 2
				img = img.get_region(Rect2i(img.get_width() / 2 - lado * 3 / 8, img.get_height() / 2 - lado / 2, lado * 3 / 4, lado))
				img.resize(TAM.x, TAM.y)
				img.convert(Image.FORMAT_RGBA8)
				fila.append(img)
			else:
				fila.append(await _foto(j, desde))
			Input.action_release("mover_abajo")
			if cosa in ["celular", "pistola", "pala"]:   # y la mano, de cerca
				var m: Vector3 = personajes.con_manos(j.modelo).brazo_der.agarre("relajada").global_position - j.global_position
				camara.fov = 14.0
				fila.append(await _foto(j, Vector3(1.3, 1.4, -2.0), m.y))
				camara.fov = 38.0
		var hoja := Image.create(TAM.x * fila.size(), TAM.y, false, Image.FORMAT_RGBA8)
		for i in fila.size():
			fila[i].convert(Image.FORMAT_RGBA8)
			hoja.blit_rect(fila[i], Rect2i(Vector2i.ZERO, TAM), Vector2i(i * TAM.x, 0))
		hoja.save_png(carpeta + "partida_%s.png" % c)
		print("FOTO partida_", c)
	quit()
