extends Node3D
## MASCOTAS: el perro abandonado que se vuelve tuyo si le das de comer, y el loro de la jaula.
## 7 = silbar (llega de donde esté)   Y = siéntate / vamos   E = dar de comer, acariciar, enterrar.
## El perro vive en scripts/3d/animales/perro_mascota.gd; aquí se reparte, se guarda y se recuerda.
## Online: cada uno lleva el suyo en su ordenador y los demás lo ven (scripts/red/red_animales.gd).

const Perro := preload("res://scripts/3d/animales/perro_mascota.gd")
const Loro := preload("res://scripts/3d/animales/loro_mascota.gd")
const Tumba := preload("res://scripts/3d/animales/tumba_mascota.gd")
const Ventana := preload("res://scripts/3d/animales/ventana_nombre.gd")
const PanelMascota := preload("res://scripts/hud/panel_mascota.gd")
const RAZAS := [["perro_mestizo", 5, "mongrel of the People"], ["perro_laika", 3, "laika, space programme reject"], ["perro_salchicha", 2, "dachshund, elongated by rationing"]]
const ADIOS := ["Hero of the Soviet Union, canine section.", "Died at its post. The post was you.",
	"Awarded posthumously: one (1) biscuit.", "The bond is dissolved. The Commissariat is sorry, off the record."]

var mundo: Node3D
var rastro: Array[Vector3] = []  # por dónde has pasado: el perro cruza las mismas puertas
var perro: Node3D = null  # el tuyo
var callejero: Node3D = null
var loro: Node3D = null
var jaula: Node3D = null

var _cargado := false
var _empezo := false
var _on := true
var _panel: Control
var _t := 0.0
var _t_callejero := 1.0
var _silbido := -1.0
var _espera_silbo := 0.0
var _t_aviso := 0.0
var _dia_luto := -10
var _tiene_loro := false
var _numero := 0


func empezar(_nueva: bool) -> void:
	_empezo = true
	_panel = PanelMascota.new()
	_panel.hud = mundo.hud
	mundo.hud.add_child(_panel)
	_poner_jaula.call_deferred()


func _vale() -> bool:
	return _empezo and Fisica.on("mascotas")


func _process(delta: float) -> void:
	if not _empezo:
		return
	var on := _vale()
	if on != _on:
		_on = on
		for n in [perro, callejero, loro, jaula]:
			if n != null and is_instance_valid(n):
				n.visible = on
				n.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
				if on:
					n.add_to_group("interactuables")
				else:
					n.remove_from_group("interactuables")
				# Apagada tampoco es presa de nadie
				if n == perro or n == callejero:
					if on and n.esta_vivo() and not n.en_coche:
						n.add_to_group("mascotas")
					elif n.is_in_group("mascotas"):
						n.remove_from_group("mascotas")
		_panel.perro = perro if on else null
	if not on:
		return
	var j: Node3D = mundo.jugador
	if rastro.is_empty() or rastro[-1].distance_to(j.global_position) > 0.7:
		rastro.append(j.global_position)
		if rastro.size() > 60:
			rastro.pop_front()
	_espera_silbo -= delta
	_t_aviso -= delta
	if _silbido > 0.0:
		_silbido -= delta
		if _silbido <= 0.0:
			_acude()
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		_repartir_callejero()


# ---------------------------------------------------------------- el abandonado

func _repartir_callejero() -> void:
	_t_callejero -= 0.5
	if perro != null or mundo.en_patio() or mundo.get("intro_activa") == true or mundo.reloj.dia < _dia_luto + 1:
		return
	var j: Node3D = mundo.jugador
	if Red.activa() and callejero == null and Red.extra.animales.hay_callejero(j.global_position):
		return   # ya hay uno por aquí, lo lleva otro jugador
	if callejero != null and is_instance_valid(callejero):
		if callejero.global_position.distance_to(j.global_position) < 130.0 or not _hay_gente_cerca(j.global_position):
			return
		callejero.queue_free()  # te mudaste lejos: habrá otro por allí
		callejero = null
		_t_callejero = 60.0
	if _t_callejero > 0.0:
		return
	_t_callejero = 4.0
	var sitio := _sitio_callejero(j.global_position)
	if sitio == Vector3.INF:
		return
	_numero += 1
	var azar: RandomNumberGenerator = mundo.modulos.azar(mundo.semilla_mapa, "callejero%d" % _numero)
	var r: Array = RAZAS[[0, 0, 0, 1, 1, 2][azar.randi_range(0, 5)]]
	callejero = _crear({"raza": r[0], "pelaje": azar.randi_range(0, r[1] - 1), "semilla": azar.randi() % 1000, "vida": 60.0}, sitio, azar.randf() * TAU)


func _hay_gente_cerca(p: Vector3) -> bool:
	var mg = mundo.mundo_grande
	if mg == null or mg.barrio.grow(40.0).has_point(Vector2(p.x, p.z)):
		return true
	for l in get_tree().get_nodes_in_group("lugares"):
		if l.global_position.distance_to(p) < 60.0:
			return true
	return false


## A la vista pero sin estar encima: entre 18 y 34 m, en la calle o un camino.
func _sitio_callejero(cerca: Vector3) -> Vector3:
	if not _hay_gente_cerca(cerca) or cerca.y < -1.5:
		return Vector3.INF
	var cam := get_viewport().get_camera_3d()
	for i in 30:
		var a := randf() * TAU
		var r := randf_range(18.0, 34.0)
		var p := cerca + Vector3(cos(a) * r, 0, sin(a) * r)
		var letra: String = mundo._letra(int(floor(p.x)), int(floor(p.z)))
		if i < 20 and not letra in ["=", "_", ","] or not letra in ["=", "_", ",", " "]:
			continue
		p.y = MundoVivo.altura(p)
		if cam and cam.is_position_in_frustum(p) and i < 24 or not mundo._hay_sitio(p):
			continue
		if mundo.mundo_grande and mundo.mundo_grande.hondura_lago(p.x, p.z) > 0.1:
			continue
		return p
	return Vector3.INF


func _crear(d: Dictionary, pos: Vector3, giro: float) -> Node3D:
	var p := Perro.new()
	p.preparar_perro(self, d)
	mundo.add_child(p)
	p.colocar(pos, giro)
	return p


# ---------------------------------------------------------------- hacerlo tuyo

func ya_comio(p: Node3D) -> void:
	if p.mia:
		_panel.destacar()
		mundo.mostrar_mensaje("%s licks the bowl clean" % p.nombre, 2.0, "bien")
		return
	var v := Ventana.new()
	v.mundo = mundo
	v.especie = p.especie
	v.pelaje = p.pelaje
	for r in RAZAS:
		if r[0] == p.especie:
			v.raza = r[2]
	v.firmado.connect(func(n: String) -> void:
		if is_instance_valid(p) and p.esta_vivo():
			adoptar(p, n))
	mundo.add_child(v)


func adoptar(p: Node3D, n: String) -> void:
	p.nombre = n
	p.mia = true
	p.modelo.gestos.ladeo = 0.0
	p._cambiar("viene")
	p._contento = 8.0
	p._ladrido(0.0)
	if callejero == p:
		callejero = null
	perro = p
	_panel.perro = p
	_panel.destacar(12.0)
	mundo.hud.rotulo(n.to_upper(), "is now your comrade. Only death will separate you.", 4.0)


func acaricio(p: Node3D) -> void:
	_panel.destacar(3.0)
	if randf() < 0.4:
		mundo.mostrar_mensaje(["%s closes its eyes. For a second, nothing is on fire.", "%s leans its whole weight on your leg.",
			"%s has filed no complaints."].pick_random() % p.nombre, 2.6)


func poner_plato(p: Node3D, tipo: String) -> void:
	var plato: Node3D = load("res://assets/animales/objetos/cuenco.glb").instantiate()
	mundo.add_child(plato)
	# frente al perro (está girando hacia ti mientras se acerca)
	var h: Vector3 = p._dir
	var pos: Vector3 = mundo.jugador.global_position - h * 0.42
	pos = pos.lerp(mundo.jugador.global_position + (p.global_position - mundo.jugador.global_position).normalized() * 0.5, 1.0)
	pos.y = p._suelo(pos)
	plato.global_position = pos
	plato.rotation.y = randf() * TAU
	if tipo in ["carne_cruda", "carne_asada", "hueso", "huevo"]:
		var c: Node3D = load(mundo.OBJETOS[tipo]["modelo"]).instantiate()
		plato.add_child(c)
		c.scale = Vector3.ONE * 0.75
		c.position.y = 0.03
		get_tree().create_timer(3.4).timeout.connect(c.queue_free)
	get_tree().create_timer(9.0).timeout.connect(plato.queue_free)


# ---------------------------------------------------------------- silbido y órdenes

func _unhandled_input(evento: InputEvent) -> void:
	if not _vale() or mundo.supervivencia.esta_muerto or mundo.get("movil") != null and mundo.movil.abierto:
		return
	if evento.is_action_pressed("llamar_mascota"):
		get_viewport().set_input_as_handled()
		silbar()
	elif evento.is_action_pressed("mascota_orden") and mundo.coche_actual == null:
		get_viewport().set_input_as_handled()
		ordenar()


func silbar() -> void:
	if _espera_silbo > 0.0:
		return
	_espera_silbo = 1.6
	var j: Node3D = mundo.jugador
	SonidoVivo.emitir("animales/silbido", j.global_position + Vector3(0, 1.6, 0), &"Efectos" if AudioServer.get_bus_index("Efectos") >= 0 else &"Bichos", 2.0, randf_range(0.97, 1.03), 40.0)
	mundo.energia_mundo.ruido(j.global_position, 11.0)
	if perro == null:
		if callejero != null and is_instance_valid(callejero) and callejero.estado != "huye" and callejero.global_position.distance_to(j.global_position) < 45.0:
			callejero._cambiar("mira")
			callejero._ladrido(2.0)
			mundo.mostrar_mensaje("Something barks back, not far. It sounds hungry.", 2.5, "voz")
		else:
			mundo.mostrar_mensaje("You whistle. Nobody answers.", 2.0)
		return
	if perro.en_coche:
		perro._ladrido(0.0)
		return
	var d: float = perro.global_position.distance_to(j.global_position)
	if d < 32.0:
		if perro.venir():
			perro._ladrido(0.0)
	else:
		_silbido = randf_range(2.0, 6.0)


func _acude() -> void:
	if perro == null or not perro.esta_vivo() or perro.en_coche:
		return
	if perro.global_position.distance_to(mundo.jugador.global_position) < 20.0:
		perro.venir()  # ya había vuelto solo
		return
	perro.estado = "viene"
	if not perro.reaparecer(16.0, 30.0):
		_silbido = 1.5
		return
	SonidoVivo.emitir("animales/perro_ladrido", perro.global_position, &"Bichos", 4.0, 1.0, 60.0)


func ordenar() -> void:
	var j: Node3D = mundo.jugador
	for t in get_tree().get_nodes_in_group("tumbas_mascota"):
		if t.global_position.distance_to(j.global_position) < 2.2:
			t.cambiar()
			return
	if perro == null:
		mundo.mostrar_mensaje("You have nobody to order around", 1.6)
		return
	if perro.global_position.distance_to(j.global_position) > 16.0:
		mundo.mostrar_mensaje("%s can't hear you. Whistle first." % perro.nombre, 2.0)
		return
	if perro.orden_sentarse():
		mundo.mostrar_mensaje("%s: %s" % [perro.nombre, "stay!" if perro.estado == "sentado" else "come on!"], 1.4)


## El perro le ladra a algo: si no lo tienes delante, te lo dice.
func aviso(p: Node3D, e: Node3D) -> void:
	if not p.mia or _t_aviso > 0.0:
		return
	var h: Vector3 = (e.global_position - mundo.jugador.global_position).normalized()
	var m: float = mundo.jugador.mirando
	var frente := Vector3(-sin(m), 0, -cos(m))
	if h.dot(frente) > 0.5:
		return
	_t_aviso = 18.0
	var lado := "behind you" if h.dot(frente) < -0.5 else ("to your right" if h.cross(frente).y > 0.0 else "to your left")
	mundo.mostrar_mensaje("%s smells something %s" % [p.nombre, lado], 2.2, "peligro")


func pistas() -> Array:
	if not _vale():
		return []
	var lista := []
	var j: Node3D = mundo.jugador
	for t in get_tree().get_nodes_in_group("tumbas_mascota"):
		if t.global_position.distance_to(j.global_position) < 2.2:
			lista.append({"accion": "mascota_orden", "texto": "Star" if t.cruz else "Cross"})
	if perro != null and not perro.en_coche:
		var d: float = perro.global_position.distance_to(j.global_position)
		if d < 5.0 and lista.is_empty():
			lista.append({"accion": "mascota_orden", "texto": "Follow" if perro.estado == "sentado" else "Sit", "aprender": "mascota_orden"})
		elif d > 22.0:
			lista.append({"accion": "llamar_mascota", "texto": "Whistle", "aprender": "llamar_mascota"})
	return lista


func usar_objeto(tipo: String, _datos: Dictionary) -> bool:
	var p := perro if perro != null else callejero
	if not _vale() or p == null or not is_instance_valid(p) or p.en_coche or p.global_position.distance_to(mundo.jugador.global_position) > 4.5:
		mundo.mostrar_mensaje("There's no dog close enough", 1.8)
		return false
	if tipo == "collar":
		if not p.mia:
			mundo.mostrar_mensaje("It doesn't trust you yet. Food first, paperwork later.", 2.4)
			return false
		if p.con_collar:
			mundo.mostrar_mensaje("%s already wears one" % p.nombre, 1.6)
			return false
		p._mirarse()
		p._mano(1.6)
		p._contento = 5.0
		p.poner_collar()
		mundo.mostrar_mensaje("%s wears the star. Rank: private." % p.nombre, 2.6, "bien")
		return true
	p.alimentar(tipo)  # el hueso lo gasta él mismo
	return false


# ---------------------------------------------------------------- muerte y tumba

func murio(p: Node3D) -> void:
	if p == callejero:
		callejero = null
		_dia_luto = mundo.reloj.dia
		return
	if p != perro:
		return
	perro = null
	_panel.perro = null
	_silbido = -1.0
	_dia_luto = mundo.reloj.dia
	mundo.hud.rotulo("%s IS DEAD" % p.nombre.to_upper(), ADIOS.pick_random(), 6.0, true)
	if loro != null and loro.en_hombro:
		get_tree().create_timer(7.0).timeout.connect(func() -> void: loro.decir("...", -12.0))


func enterrar(p: Node3D) -> void:
	var pala: bool = mundo.mochila.cantidad(mundo.OBJETOS["p"]["nombre"]) > 0
	mundo.empezar_tarea(p, "Burying %s%s" % [p.nombre if p.nombre != "" else "the dog", "" if pala else " with your hands"], 6.0 if pala else 14.0, func() -> void: _enterrado(p))
	mundo.tarea["gesto"] = func() -> void:
		if pala:
			mundo.jugador.tiempo_golpe = 0.3
		else:
			mundo.jugador.gesto_abajo = true
			mundo.jugador.gesto_mano = 0.8
		SonidoVivo.paso(p.global_position, 1.0, randf_range(0.5, 0.65))
		mundo.efectos.polvo(p.global_position + Vector3(randf_range(-0.3, 0.3), 0.1, randf_range(-0.3, 0.3)), 0.3, Color(0.3, 0.22, 0.14))


func _enterrado(p: Node3D) -> void:
	if not is_instance_valid(p):
		return
	var pos := p.global_position
	var h: Vector3 = mundo.jugador.global_position - pos
	var d := {"nombre": p.nombre, "dia": mundo.reloj.dia, "x": pos.x, "z": pos.z, "giro": atan2(h.x, h.z)}
	_poner_tumba(d)
	Red.extra.mascotas.tumba(d)
	var n: String = p.nombre
	p.queue_free()
	if n != "":
		mundo.hud.rotulo(n.to_upper(), "Rest, comrade. The next shift is not yours.", 5.0)


func _poner_tumba(d: Dictionary) -> void:
	var t := Tumba.new()
	mundo.add_child(t)
	var pos := Vector3(d.x, 0, d.z)
	pos.y = MundoVivo.altura(pos)
	t.global_position = pos
	t.rotation.y = d.get("giro", 0.0)
	t.preparar(mundo, d)


# ---------------------------------------------------------------- el loro

func _poner_jaula() -> void:
	if _tiene_loro or jaula != null or mundo.en_patio():
		return
	var azar: RandomNumberGenerator = mundo.modulos.azar(mundo.semilla_mapa, "loro")
	var j: Vector3 = mundo.jugador.global_position
	if mundo.mundo_grande:
		var c: Vector3 = mundo.mundo_grande.centro
		j = Vector3(c.x, 0, c.z)
	for i in 60:
		var a := azar.randf() * TAU
		var r := azar.randf_range(28.0, 60.0)
		var p := j + Vector3(cos(a) * r, 0, sin(a) * r)
		var letra: String = mundo._letra(int(floor(p.x)), int(floor(p.z)))
		if not letra in ["_", " "] or mundo.mundo_grande and mundo.mundo_grande.en_carretera(p.x, p.z, 1.0):
			continue
		p.y = MundoVivo.altura(p)
		if not mundo._hay_sitio(p) or mundo.mundo_grande and mundo.mundo_grande.hondura_lago(p.x, p.z) > 0.0:
			continue
		jaula = JaulaLoro.new()
		mundo.add_child(jaula)
		jaula.global_position = p
		jaula.rotation.y = azar.randf() * TAU
		jaula.modulo = self
		jaula.montar()
		loro = _crear_loro()
		loro.global_transform = Transform3D(jaula.global_basis, jaula.to_global(Vector3(0, 1.179, 0)))
		return


func _crear_loro() -> Node3D:
	var l := Loro.new()
	mundo.add_child(l)
	l.preparar(mundo)
	return l


func soltar_loro() -> void:
	_tiene_loro = true
	loro.al_hombro()
	get_tree().create_timer(1.6).timeout.connect(func() -> void:
		if not is_instance_valid(loro):
			return
		loro.decir("REHABILITATED! REHABILITATED!", 2.0)
		mundo.mostrar_mensaje("The parrot has assigned itself to your shoulder", 3.5, "bien"))


class JaulaLoro extends Node3D:
	var modulo: Node3D
	var abierta := false

	func montar() -> void:
		add_child(load("res://assets/animales/objetos/jaula.glb").instantiate())
		add_to_group("interactuables")

	func texto_accion() -> String:
		return "" if abierta else "Free the parrot"

	func usar(_m: Node) -> void:
		if abierta:
			return
		abierta = true
		remove_from_group("interactuables")
		modulo.mundo.jugador.gesto_abajo = false
		modulo.mundo.jugador.gesto_mano = 1.0
		modulo.soltar_loro()


# ---------------------------------------------------------------- partida guardada

func guardar() -> Dictionary:
	var d := {"loro": _tiene_loro, "luto": _dia_luto, "numero": _numero, "tumbas": [], "cuerpos": []}
	if perro != null and is_instance_valid(perro):
		d["perro"] = perro.datos_guardados()
	for t in get_tree().get_nodes_in_group("tumbas_mascota"):
		d["tumbas"].append(t.datos_guardados())
	for c in get_tree().get_nodes_in_group("cadaveres_animales"):
		if c.get("mia") == true and not c.is_queued_for_deletion():
			var x: Dictionary = c.datos_guardados()
			x["giro"] = c.rotation.y
			d["cuerpos"].append(x)
	return d


func cargar(d: Dictionary) -> void:
	_dia_luto = int(d.get("luto", -10))
	_numero = int(d.get("numero", 0))
	for t in d.get("tumbas", []):
		_poner_tumba(t)
	for c in d.get("cuerpos", []):
		var p := _crear(_enteros(c), Vector3(c.x, 0, c.z), c.get("giro", 0.0))
		p.quedar_muerto()
	if d.has("perro"):
		var x: Dictionary = _enteros(d["perro"])
		var j: Vector3 = mundo.jugador.global_position
		var pos := Vector3(x.x, 0, x.z)
		perro = _crear(x, pos, 0.0)
		if x.get("sentado", false):
			perro._cambiar("sentado")
		elif pos.distance_to(j) > 25.0 or j.y < -1.5:
			perro.a_tu_lado()
		_panel.perro = perro
		if callejero != null and is_instance_valid(callejero):
			callejero.queue_free()
			callejero = null
	if d.get("loro", false):
		_tiene_loro = true
		if jaula != null:
			jaula.queue_free()
			jaula = null
		if loro == null:
			loro = _crear_loro()
		loro.en_hombro = true


## Del JSON los números vuelven con decimales.
func _enteros(d: Dictionary) -> Dictionary:
	var x := d.duplicate()
	x["pelaje"] = int(x.get("pelaje", 0))
	x["semilla"] = int(x.get("semilla", 1))
	return x
