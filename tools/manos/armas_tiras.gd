extends SceneTree
## Tiras de fotos del manejo de las armas: recargas, tiro, mira, sacar, correr. Sin atrapar el ratón.
##   QUIETO_MAX=60 ../_cierre/con_godot.sh tools/capturas_luz/godot_quieto.sh --path . -s res://tools/manos/armas_tiras.gd \
##      -- CARPETA ARMA QUE[,QUE...] [tp]     QUE = quieta, tactica, vacia, tiro, rafaga, mira, sacar, corre, pared, corta, una, seco

var mundo: Node
var carpeta := "/tmp"
var hojas := []
var clave := "pistola"
var tp := false


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var a := root.get_node("Ajustes")
	a.mapa_aleatorio = false
	a.intro = false
	a.hora_inicio = 13
	a.ahorro["precalentar"] = false   # (20 segundos menos de espera)
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_todo.call_deferred()


func _esperar(cuadros: int) -> void:
	for i in cuadros:
		await process_frame


func _segundos(s: float) -> void:
	await create_timer(s).timeout


func _toma() -> void:
	await RenderingServer.frame_post_draw
	var i := root.get_texture().get_image()
	if tp:   # recorte al muñeco
		var w := i.get_width()
		var h := i.get_height()
		i = i.get_region(Rect2i(int(w * 0.25), int(h * 0.12), int(w * 0.5), int(h * 0.76)))
	i.resize(600, int(600.0 * i.get_height() / i.get_width()), Image.INTERPOLATE_LANCZOS)
	hojas.append(i)


func _hoja(nombre: String, columnas := 3) -> void:
	if hojas.is_empty():
		return
	var w: int = hojas[0].get_width()
	var h: int = hojas[0].get_height()
	columnas = mini(columnas, hojas.size())
	var f := ceili(hojas.size() / float(columnas))
	var t := Image.create(w * columnas, h * f, false, hojas[0].get_format())
	for i in hojas.size():
		t.blit_rect(hojas[i], Rect2i(0, 0, w, h), Vector2i(i % columnas * w, i / columnas * h))
	t.save_jpg("%s/%s_%s%s.jpg" % [carpeta, clave, nombre, "_tp" if tp else ""], 0.85)
	hojas.clear()


func _secuencia(nombre: String, veces: int) -> void:
	var arma = mundo.disparos.arma
	Engine.time_scale = 0.25
	for i in veces:
		var k := (i + 0.5) / veces
		var tope := 400
		while tope > 0 and arma.animacion()[0] != "" and arma.animacion()[1] < k:
			await process_frame
			tope -= 1
		await _toma()
	Engine.time_scale = 1.0
	_hoja(nombre)
	await _segundos(0.7)


func _todo() -> void:
	for i in 90:
		await physics_frame
	var args := OS.get_cmdline_user_args()
	carpeta = args[0]
	tp = args.has("tp")
	mundo = current_scene
	mundo.depuracion.inmortal = true
	mundo.clima.poner("despejado", 600.0)
	mundo.reloj.minutos = 13 * 60.0
	for r in mundo.find_children("*", "Node", true, false).filter(func(n): return n.get_script() and n.get_script().resource_path.ends_with("raton_fp.gd")):
		r.process_mode = Node.PROCESS_MODE_DISABLED
	mundo.primera_persona = not tp
	mundo.jugador.primera_persona = not tp
	for n in Armas.ARMAS.values():
		for campo in ["objeto_cargador"]:
			if n.get(campo) is String and n[campo] != "":
				mundo.mochila.contenido[n[campo]] = 60
	for c in mundo.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	mundo.camara.far = 60.0
	# mirando a lo más despejado, para que la pared no recoja el arma
	var j: Node3D = mundo.jugador
	var mejor := -1.0
	var ojos := j.global_position + Vector3.UP * 1.3
	for i in 24:
		var a := TAU * i / 24.0
		var q := PhysicsRayQueryParameters3D.create(ojos, ojos + Vector3(-sin(a), 0, -cos(a)) * 40.0, 1, [j.get_rid()])
		var r: Dictionary = mundo.get_world_3d().direct_space_state.intersect_ray(q)
		var lejos: float = 40.0 if r.is_empty() else ojos.distance_to(r["position"])
		if lejos > mejor:
			mejor = lejos
			j.mirando = a
	await _segundos(0.5)
	for c in args[1].split(","):
		clave = c
		await _una(args[2])
	quit()


func _una(ques: String) -> void:
	if clave == "pistola":
		if not mundo.lleva_pistola:
			mundo.alternar_pistola()
	else:
		mundo.arsenal.equipar(clave)
	var man = mundo.arsenal.manejo
	await _segundos(1.4)
	print("arma ", clave, " en_mano=", mundo.arsenal.en_mano, " vista=", man.vista, " balas=", mundo.disparos.arma.balas)
	for que in ques.split(","):
		var arma = mundo.disparos.arma
		match que:
			"quieta":
				await _toma()
				_hoja(que)
			"tactica", "vacia", "peine", "una", "corta":
				arma.balas = 0 if que in ["vacia", "peine"] else 1
				if que in ["vacia", "peine", "tactica"] and arma.get("gastadas") != null:
					arma.gastadas = 2 - arma.balas if clave == "doscanos" else 0
				if que == "una":
					if not mundo.lleva_linterna:
						mundo.alternar_linterna()
					await _segundos(1.0)
				await _segundos(0.2)
				mundo.disparos.recargar()
				print(que, " -> ", arma.animacion(), " recargando=", arma.recargando)
				if que == "corta":
					await _segundos(1.0)
					await _toma()
					arma.cancelar_recarga()
					await _segundos(0.08)
					await _toma()
					await _segundos(0.4)
					await _toma()
					mundo.disparos.recargar()
					await _segundos(1.2)
					await _toma()
					_hoja(que)
				else:
					await _secuencia(que, 12)
			"tiro":
				arma.balas = 5
				mundo.disparar()
				Engine.time_scale = 0.12
				for i in 9:
					await _toma()
					await _segundos(0.022 if clave != "cerrojo" else 0.13)
				Engine.time_scale = 1.0
				_hoja(que)
				await _segundos(0.6)
			"rafaga":
				arma.balas = 30
				for i in 9:
					mundo.disparar()
					await _toma()
					await _segundos(0.11)
				_hoja(que)
			"mira":
				arma.balas = 5
				man.forzar_mira = true
				for i in 4:
					await _toma()
					await _segundos(0.06)
				await _segundos(0.4)
				await _toma()
				mundo.disparar()
				await _segundos(0.03)
				await _toma()
				man.forzar_mira = false
				_hoja(que)
				await _segundos(1.4)
			"sacar":
				if clave == "pistola":
					mundo.alternar_pistola()
					await _segundos(0.5)
					mundo.alternar_pistola()
				else:
					mundo.arsenal.guardar_arma()
					await _segundos(0.5)
					mundo.arsenal.equipar(clave)
				for i in 6:
					await _toma()
					await _segundos(0.05)
				_hoja(que)
			"corre":
				Input.action_press("mover_arriba")
				Input.action_press("correr")
				await _segundos(0.7)
				await _toma()
				await _segundos(0.25)
				await _toma()
				Input.action_release("mover_arriba")
				Input.action_release("correr")
				_hoja(que)
