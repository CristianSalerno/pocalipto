extends SceneTree
## Prueba de las habilidades (HA-01 y HA-02). Números, sin ventana; con carpeta, saca además las fotos:
##   Godot --headless --path . -s res://tools/habilidades/probar.gd
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/habilidades/probar.gd -- <carpeta> <ancho> <alto>

const PLAZO := 75.0  # con fotos, el doble: hay que dibujar el mundo entero

var H: GDScript  # datos/habilidades.gd (se carga después: usa Fisica, que aquí todavía no existe)
var mundo: Node
var fallos := 0
var _carpeta := ""
var _tam := Vector2i(1280, 720)


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 2:
		_carpeta = a[0]
		_tam = Vector2i(int(a[1]), int(a[2]))
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.size = _tam
	var aj: Node = root.get_node("Ajustes")
	aj.mapa_aleatorio = false
	aj.intro = false
	aj.hora_inicio = 13
	aj.ahorro["precalentar"] = false  # para fotos del inventario no hace falta, y tarda mucho
	create_timer(PLAZO * (2.0 if _carpeta != "" else 1.0)).timeout.connect(func():
		print("MAL  se acabó el tiempo")
		quit(1))
	root.disable_3d = _carpeta != ""  # el mundo no sale en estas fotos: con la placa ocupada no llegaba nunca
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_todo.call_deferred()


func espera(n := 4) -> void:
	for i in n:
		await process_frame


func mira(que: String, bien: bool, dato: Variant = "") -> void:
	fallos += int(not bien)
	print("OK   " if bien else "MAL  ", que, "  ", dato)


func _todo() -> void:
	while current_scene == null or current_scene.get("jugador") == null or current_scene.get("arsenal") == null:
		await espera(2)
	mundo = current_scene
	while mundo.precalentando():
		await espera(2)
	await espera(30)
	H = load("res://datos/habilidades.gd")
	if _carpeta != "":
		await _fotos()
	else:
		await _numeros()
	print("FALLOS ", fallos)
	quit(1 if fallos else 0)


func _numeros() -> void:
	var m: Node = mundo.modulo("habilidades")
	mira("el módulo está", m != null)
	if m == null:
		return
	var s: Node = mundo.supervivencia
	var p: GDScript = load("res://scripts/3d/personajes/personajes.gd")
	mira("de cero, todo como antes", H.factor("golpe") == 1.0 and s.tope("energia") == 100.0)
	# correr de verdad
	var corrio := 0.0
	for hacia in ["mover_arriba", "mover_abajo", "mover_derecha", "mover_izquierda"]:
		s.energia = 100.0
		var desde: Vector3 = mundo.jugador.global_position
		var habia: float = H.puntos.get("aguante", 0.0)
		Input.action_press(hacia)
		Input.action_press("correr")
		await create_timer(1.5).timeout
		Input.action_release("correr")
		Input.action_release(hacia)
		var metros: float = mundo.jugador.global_position.distance_to(desde)
		print("     ", hacia, " %.1f m, aprendió %.2f" % [metros, H.puntos.get("aguante", 0.0) - habia])
		if metros > 4.0:
			corrio = maxf(corrio, H.puntos.get("aguante", 0.0) - habia)
	mira("correr enseña aguante", corrio > 0.8, H.puntos)
	# trepar: solo la cuenta (una escalera de mentira y un metro de subida)
	var t0: float = H.puntos.get("aguante", 0.0)
	m.set_process(false)
	mundo.jugador.modo = "andar"
	m._antes = mundo.jugador.global_position - Vector3(0, 0.3, 0)
	mundo.jugador.trepando = RefCounted.new()
	m._moverse(0.25)
	mundo.jugador.trepando = null
	m.set_process(true)
	mira("trepar enseña aguante", H.puntos.get("aguante", 0.0) > t0)
	# un tiro de verdad y un golpe
	mundo.disparos.arma.espera = 0.0
	mundo.disparos.gatillo()
	mira("disparar enseña puntería", H.puntos.get("punteria", 0.0) >= 1.0)
	mundo.jugador.golpe_acertado.emit()
	mira("pegar enseña boxeo", H.puntos.get("boxeo", 0.0) >= 1.0)
	mundo.modulos.llamar("al_herir", [4.0])
	mira("aguantar golpes enseña cuero", H.puntos.get("cuero", 0.0) >= 4.0)
	# subir
	var golpe: float = p.rasgo("golpe")
	var kilos: float = mundo.mochila.peso_maximo()
	for h in H.LISTA:
		m.ganar(h, 100000.0)
	mira("todas llegan a 10 y no pasan", H.LISTA.keys().all(func(h): return H.nivel(h) == 10))
	mira("energía 150", s.tope("energia") == 150.0)
	s.energia = 100.0
	s.sumar("energia", 80.0)
	mira("la energía llega al tope nuevo", s.energia == 150.0, s.energia)
	mira("golpe +50 %", is_equal_approx(p.rasgo("golpe") / golpe, 1.5), p.rasgo("golpe") / golpe)
	await espera(3)
	mira("carga +30 % (una sola vez)", absf(mundo.mochila.peso_maximo() / kilos - 1.3) < 0.02, mundo.mochila.peso_maximo() / kilos)
	# guardar con la mochila más llena de lo que cabía antes, y volver a cargar
	mundo.mochila.infinito = false
	var hierro := ""
	for t in ["c", "h", "d", "m"]:
		if hierro == "" and mundo.mochila.cuanto_cabe(t) > 0:
			hierro = t
	while mundo.mochila.peso_total() < kilos * 1.1 and mundo.mochila.anadir(hierro, 1) > 0:
		pass
	var antes: Dictionary = mundo.mochila.contenido.duplicate()
	var peso: float = mundo.mochila.peso_total()
	# solo lo que toca a esto: volver a cargar los muebles o la nafta en un mundo ya andando no es algo que haga el juego
	var todo: Dictionary = mundo.modulos.guardar()
	var d := {}
	for k in ["equipo", "habilidades"]:
		if todo.has(k):
			d[k] = bytes_to_var(var_to_bytes(todo[k]))
	H.limpiar()
	mundo.modulos.cargar(d)
	await espera(5)
	mira("guardar y cargar conserva niveles", H.nivel("carga") == 10 and s.tope("energia") == 150.0)
	mira("con mochila pesada no se cae nada", mundo.mochila.contenido == antes, "%.1f kg de %.1f" % [peso, kilos])
	# comer
	s.hambre = 95.0
	for i in 6:
		m.al_consumir("l", {"consumir": {"hambre": 30.0}})
	mira("comer sin hambre engorda y frena", H.panza > 0.5 and H.factor("correr") < 0.95, "%s %.2f %s" % [H.talle(), H.factor("correr"), m.momentaneos()])
	# vodka y café
	var v: Node = mundo.modulo("vicios")
	v.ebrio = 0.8
	m.al_consumir("cafe", {})
	var sin: float = H.factor("golpe")
	await create_timer(0.6).timeout
	mira("vodka: pega más y duele menos", H.factor("golpe") > sin and H.momento.has("dano"), H.momento)
	s.mojado = 0.8
	mira("la frase", m.frase().contains("oaked"), m.frase())
	# interruptor
	Fisica_poner(false)
	mira("apagado, todo como antes", H.factor("golpe") == 1.0 and s.tope("energia") == 100.0)
	Fisica_poner(true)


func Fisica_poner(si: bool) -> void:
	root.get_node("Fisica").poner("habilidades", si)


func _fotos() -> void:
	root.size = _tam
	var m: Node = mundo.modulo("habilidades")
	var s: Node = mundo.supervivencia
	H.niveles.merge({"aguante": 3, "punteria": 2, "boxeo": 5, "cuero": 10}, true)
	H.puntos.merge({"aguante": 80.0, "punteria": 12.0, "boxeo": 30.0, "carga": 30.0}, true)
	H.panza = 0.5
	H.recalcular()
	m.cafe = 70.0
	mundo.modulo("vicios").ebrio = 0.5
	mundo.modulo("vicios").cigarro = 41.0
	s.mojado = 0.8
	s.salud = 48.0
	s.energia = 88.0
	root.get_node("Ajustes")._texto_fps.visible = false
	mundo.ventana_inventario.alternar()
	var n: Node = mundo.ventana_inventario._la
	for c in ["SKILLS", "STATUS", "BACKPACK"]:
		n.ir_a(c)
		await espera(26)
		await create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%d.png" % [_carpeta, c.to_lower(), _tam.x])
		print("FOTO ", c)
