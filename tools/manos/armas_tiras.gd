extends SceneTree
## Tiras de fotos del manejo de las armas: recargas, tiro, mira, sacar, correr. Sin atrapar el ratón.
##   QUIETO_MAX=60 ../_cierre/con_godot.sh tools/capturas_luz/godot_quieto.sh --path . -s res://tools/manos/armas_tiras.gd \
##      -- CARPETA ARMA QUE[,QUE...] [tp]     QUE = par, quieta, tactica, vacia, tiro, rafaga, mira, sacar, corre, pared, corta, una, seco
##      Una recarga con estilo (datos/armas_estilo.gd): tactica:giro, vacia:voltereta, una:giro, peine:baston...

var mundo: Node
var carpeta := "/tmp"
var hojas := []
var clave := "pistola"
var viejo := false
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


var ojo: Camera3D      # (tp) una cámara cerca del muñeco, de tres cuartos por delante


var cerca := false
var lado_ojo := 0.75   # desde su derecha (negativo: desde su izquierda)


func _mirar_al_muneco() -> void:
	if ojo == null:
		ojo = Camera3D.new()
		ojo.fov = 38.0
		mundo.add_child(ojo)
	var j: Node3D = mundo.jugador
	var a: float = j.mirando
	var centro := j.global_position + Vector3.UP * 1.05
	if cerca:   # solo las manos y el arma
		centro = (mundo.arsenal.muneco._piezas(clave).nodo as Node3D if load("res://datos/armas_animacion.gd").tiene(clave) else j._rig["mano_der"] as Node3D).global_position + Vector3(-sin(a), 0, -cos(a)) * (0.12 if Armas.dos_manos(clave) else 0.03)
	ojo.fov = 30.0 if cerca else 38.0
	ojo.near = 0.02
	ojo.global_position = centro + Vector3(-sin(a - lado_ojo), 0.12, -cos(a - lado_ojo)) * ((1.7 if Armas.dos_manos(clave) else 0.95) if cerca else 3.1)
	ojo.look_at(centro)
	ojo.make_current()


func _toma() -> void:
	if tp:
		_mirar_al_muneco()
		await process_frame
		_mirar_al_muneco()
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
	t.save_jpg("%s/%s_%s%s.jpg" % [carpeta, clave, nombre, ("_tp" if tp else "") + ("_viejo" if viejo else "")], 0.85)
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
	viejo = args.has("viejo")   # con el interruptor "armas_vivas" apagado
	if args.has("izq"):
		lado_ojo = -0.75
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
	_al_claro()
	await _segundos(0.5)
	if viejo:
		root.get_node("Fisica").poner("armas_vivas", false)
	for c in args[1].split(","):
		clave = c
		await _una(args[2])
	quit()


var claro := Vector3.INF
var rumbo := 0.0


## Un sitio sin paredes cerca, y siempre el mismo al empezar cada tira.
func _al_claro() -> void:
	var j: Node3D = mundo.jugador
	if claro == Vector3.INF:
		var espacio: PhysicsDirectSpaceState3D = mundo.get_world_3d().direct_space_state
		var mejor := -1.0
		for x in range(-60, 61, 5):
			for z in range(-60, 61, 5):
				var p := j.global_position + Vector3(x, 1.0, z)
				if espacio.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 20.0, p, 1)):
					continue
				var menos := 20.0
				var lejos := 0.0
				var a_lejos := 0.0
				for i in 16:
					var a := TAU * i / 16.0
					var r := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3(-sin(a), 0, -cos(a)) * 20.0, 1, [j.get_rid()]))
					var d: float = 20.0 if r.is_empty() else p.distance_to(r["position"])
					menos = minf(menos, d)
					if d > lejos:
						lejos = d
						a_lejos = a
				if menos > mejor:
					mejor = menos
					claro = p - Vector3.UP * 0.9
					rumbo = a_lejos
		print("claro ", claro, " libre=", mejor, " hombro=", ((j.modelo as Node3D).global_transform.affine_inverse() * (j.hombro_der as Node3D).global_position))
	j.global_position = claro
	j.velocity = Vector3.ZERO
	j.mirando = rumbo


func _una(ques: String) -> void:
	if clave == "pistola":
		if mundo.arsenal.en_mano != "":
			mundo.arsenal.guardar_arma()
			await _segundos(0.6)
		if not mundo.lleva_pistola:
			mundo.alternar_pistola()
	else:
		mundo.mochila.contenido[mundo.arsenal._nombre_objeto(clave)] = 1
		mundo.arsenal.equipar(clave)
	var man = mundo.arsenal.manejo
	await _segundos(1.4)
	print("arma ", clave, " en_mano=", mundo.arsenal.en_mano, " vista=", man.vista, " balas=", mundo.disparos.arma.balas)
	for pide in ques.split(","):
		var que := pide.get_slice(":", 0)
		_al_claro()
		await _segundos(0.4)
		var arma = mundo.disparos.arma
		match que:
			"quieta":
				await _toma()
				_hoja(que)
			"par":   # sin apuntar y apuntando (en tercera persona, además las manos de cerca por los dos lados)
				arma.balas = 5
				for apunta in [false, true]:
					man.forzar_mira = apunta
					mundo.arsenal.muneco.forzar_mira = apunta
					await _segundos(0.9)
					await _toma()
					if tp:
						cerca = true
						for l in [1.2, -1.2]:
							lado_ojo = l
							await _toma()
						lado_ojo = 0.75
						cerca = false
				man.forzar_mira = false
				mundo.arsenal.muneco.forzar_mira = false
				_hoja(que)
				await _segundos(0.6)
			"tactica", "vacia", "peine", "una", "corta":
				arma.balas = 0 if que in ["vacia", "peine"] else 1
				if que in ["vacia", "peine", "tactica"] and arma.get("gastadas") != null:
					arma.gastadas = 2 - arma.balas if clave == "doscanos" else 0
				if que == "una":
					if not mundo.lleva_linterna:
						mundo.alternar_linterna()
					await _segundos(1.0)
				await _segundos(0.2)
				load("res://datos/armas_estilo.gd").forzar = pide.get_slice(":", 1) if ":" in pide else "no"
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
					await _secuencia(pide.replace(":", "_"), 18 if ":" in pide else 12)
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
				mundo.arsenal.muneco.forzar_mira = true
				for i in 4:
					await _toma()
					await _segundos(0.06)
				await _segundos(0.4)
				await _toma()
				mundo.disparar()
				await _segundos(0.03)
				await _toma()
				man.forzar_mira = false
				mundo.arsenal.muneco.forzar_mira = false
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
			"camina":
				Input.action_press("mover_arriba")
				await _segundos(0.6)
				for i in 6:
					await _toma()
					await _segundos(0.13)
				Input.action_release("mover_arriba")
				_hoja(que)
				await _segundos(0.4)
			"corre":
				Input.action_press("mover_arriba")
				Input.action_press("correr")
				await _segundos(0.7)
				for i in 3:
					await _toma()
					await _segundos(0.12)
				Input.action_release("mover_arriba")
				Input.action_release("correr")
				_hoja(que)
