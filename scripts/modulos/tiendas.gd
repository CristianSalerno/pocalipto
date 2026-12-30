extends Node3D
## TIENDAS, COMIDA Y CURAS (MS-05, 23/12/2026). Interruptor F2 "tiendas".
##   · Avenida Abundancia (supermercado Nº 4 con su cola), más farmacias, bares, panaderías, kioscos y comedores por pueblos y rutas.
##     Planos y sitios: datos/plantas_tiendas.gd. Las levanta el módulo de casas; los muebles los pone decorador.gd.
##   · Persianas, alarma, cámara frigorífica, máquina de talones, pirámide de latas, puertas que chirrían: aquí.
##   · La cola de infectados: scripts/3d/tiendas/cola.gd
##   · Lo que se come y lo que cura (frescos, crudos, latas, heridas): scripts/3d/tiendas/cuerpo.gd
## Online: cada jugador abre sus persianas y come lo suyo; la cola y los infectados los lleva el anfitrión.

const EfectosFisica := preload("res://scripts/3d/efectos_fisica.gd")
const Plantas = preload("res://datos/plantas_tiendas.gd")
const Cola = preload("res://scripts/3d/tiendas/cola.gd")
const Cuerpo = preload("res://scripts/3d/tiendas/cuerpo.gd")
const LETRA := preload("res://assets/fuentes/Pocalipto-Cartilla.ttf")

const SUBE := 2.3  # lo que sube la persiana
const CAJON := 2.42  # por encima de esta altura el listón ya está enrollado
const TIRONES := 3
const ALARMA := 22.0  # segundos que suena
const TALON := "racion"

var mundo: Node3D
var cola: Node
var cuerpo: Node
var estado := {}  # clave del aparato -> {"abierta", "tirones", "sonó", ...}
var colas_hechas := {}  # índice de casa -> true
var puestos_hechos := {}  # lo mismo, con lo que hay sobre la mesa de desayuno
var _casas := {}  # edificio -> {"persiana": vivo, "alarma": vivo, ...}
var _de_vivo := {}  # vivo -> edificio
var _alarmas := {}  # vivo -> segundos que quedan
var _letreros: Array[Label3D] = []
var _niebla: Material


func _ready() -> void:
	cola = Node.new()
	cola.set_script(Cola)
	cola.modulo = self
	add_child(cola)
	cuerpo = Node.new()
	cuerpo.set_script(Cuerpo)
	cuerpo.modulo = self
	cuerpo.mundo = mundo
	add_child(cuerpo)
	for i in 3:
		var l := Label3D.new()
		l.font = LETRA
		l.font_size = 40
		l.outline_size = 12
		l.pixel_size = 0.0027
		l.modulate = Color("e6d9b8")
		l.outline_modulate = Color(0.08, 0.06, 0.05, 0.85)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.visible = false
		add_child(l)
		_letreros.append(l)
	Fisica.cambiada.connect(func(clave, valor):
		if clave == "tiendas":
			_encender(valor))


func empezar(nueva: bool) -> void:
	cuerpo.empezar(nueva)
	mundo.ventana_inventario.nota_de = func(tipo: String) -> String:
		return cuerpo.frescura(tipo) if Fisica.on("tiendas") else ""


# ---------------------------------------------------------------- levantar (lo llama casas.gd, al final de lo suyo)

func levantar_en(casas: Node3D) -> void:
	var r: RandomNumberGenerator = mundo.modulos.azar(mundo.semilla_mapa, "tiendas")
	casas.poner_barrio("avenida", Plantas.avenida(), r)
	for b in casas.barrios:
		for t in Plantas.EN_BARRIOS.get(b.clave, []):
			casas.levantar_casa(t[0], Vector2i(roundi(b.position.x + t[1]), roundi(b.position.z + t[2])), t[3])
	var mg: Node3D = mundo.mundo_grande
	for q in Plantas.EN_RUTAS:
		var tam: Vector2 = Vector2(casas.tamano(q[0]))
		var mejor := INF
		var sitio := Vector2.ZERO
		for cz in mg.carreteras_x:
			for lado in [-1, 1]:
				for paso in 14:
					var x: float = roundf(mg.centro.x + lado * (q[1] + (paso - 5) * 9.0))
					var z := roundf(cz - 8.0 - tam.y)
					var nota := absf(Vector2(x - mg.centro.x, z - mg.centro.z).length() - q[1]) + r.randf() * 60.0
					var frente := Rect2(Vector2(x, z), tam + Vector2(0, 5))  # (con la acera de delante)
					if mg.costa and mg.costa.junto_a_puente(frente):
						continue
					if nota < mejor and casas._zona_libre(Rect2(Vector2(x, z), tam).grow(3)):
						mejor = nota
						sitio = Vector2(x, z)
		if mejor == INF:
			continue
		mg.reservar(Rect2(sitio, tam + Vector2(0, 5)).grow(4))
		casas.levantar_casa(q[0], Vector2i(sitio), 0)


## Las gasolineras ya estaban hechas: aquí ganan máquina de talones, latas, caja fuerte y su cartel.
func poner_lugares() -> void:
	var muebles: Node3D = mundo.modulo("muebles")
	if muebles == null or not Fisica.on("tiendas"):
		return
	for lugar in get_tree().get_nodes_in_group("lugares"):
		for a in Plantas.EN_GASOLINERAS.get(lugar.tipo, []):
			var c: Node3D = muebles.crear(a[0], lugar, Transform3D(Basis(Vector3.UP, deg_to_rad(a[4])), Vector3(a[1], a[2], a[3])))
			for v in c.get_children() if c else []:
				if v.is_in_group("vivos_mueble") and v.uso == "tienda":
					_de_vivo[v] = lugar
					_preparar(v, lugar)


# ---------------------------------------------------------------- al montar y desmontar cada tienda

func casa_montada(e: Node3D) -> void:
	if not Fisica.on("tiendas") or not Plantas.APARATOS.has(e.nombre) or not mundo.modulo("muebles"):
		return
	var cosas := {}
	_casas[e] = cosas
	for a in Plantas.APARATOS[e.nombre]:
		var c: Node3D = mundo.modulo("muebles").crear(a[0], e.pisos[0], Transform3D(Basis(Vector3.UP, deg_to_rad(a[4])), Vector3(a[1], a[2], a[3])))
		if c == null:
			continue
		c.set_meta("interior", true)
		for v in c.get_children():
			if v.is_in_group("vivos_mueble"):
				cosas[a[0].trim_suffix("_chica")] = v
				_de_vivo[v] = e
				_preparar(v, e)
	for q in e.puertas:
		q.cambiada.connect(_puerta.bind(e))
	if Plantas.COLA.has(e.nombre) and cosas.has("persiana") and not _abierta(cosas["persiana"]):
		var k: Array = Plantas.COLA[e.nombre]
		var p: Vector3 = e.transform * Vector3(k[0], 0, k[1])
		cola.formar(str(e.indice), p, (e.transform.basis * Vector3(k[2], 0, k[3])).normalized(), e.transform * Vector3(k[0], 0, k[1] - 2.0), k[4], not colas_hechas.has(e.indice))
		colas_hechas[e.indice] = true
	_servir_desayuno(e)


func casa_desmontada(e: Node3D) -> void:
	for v in _de_vivo.keys():
		if not is_instance_valid(v) or _de_vivo[v] == e:
			_alarmas.erase(v)
			_de_vivo.erase(v)
	_casas.erase(e)


## Vodka, café y tabaco sobre la mesa de fuera (una vez por partida; en red los pone el anfitrión).
func _servir_desayuno(e: Node3D) -> void:
	if puestos_hechos.has(e.indice) or (Red.activa() and not Red.es_anfitrion()):
		return
	puestos_hechos[e.indice] = true
	for o in Plantas.PUESTOS.get(e.nombre, []):
		var p: Vector3 = e.pisos[0].global_transform * Vector3(o[1], o[2], o[3])
		Reparto.encargar(mundo._crear_objeto.bind(o[0], p, o[4]))


func _datos(v: Node3D) -> Dictionary:
	var c: String = v.clave()
	if not estado.has(c):
		estado[c] = {}
	return estado[c]


func _preparar(v: Node3D, e: Node3D) -> void:
	var d := _datos(v)
	for n in v._partes:
		v._partes[n].visibility_range_end = 110.0
		v._partes[n].set_meta("base", v._partes[n].position)
	match v.id:
		"persiana", "persiana_chica":
			if not d.has("abierta"):
				d["abierta"] = (hash(v.clave()) % 1000) / 1000.0 > Plantas.ECHADA.get(e.nombre, 0.5)
				d["tirones"] = 0
			_poner_persiana(v, 1.0 if d["abierta"] else 0.0)
			_trabar(v, not d["abierta"], e)
		"camara_puerta":
			if d.get("abierta", false):
				_abrir_camara(v, false)
		"piramide_latas":
			pila_montada(v)


func _abierta(v: Node3D) -> bool:
	return is_instance_valid(v) and _datos(v).get("abierta", false)


func _persiana_de(e: Node3D) -> Node3D:
	return _casas.get(e, {}).get("persiana")


# ---------------------------------------------------------------- persianas

func _poner_persiana(v: Node3D, k: float) -> void:
	for n in v._partes:
		var y: float = v._partes[n].get_meta("base").y + SUBE * k
		v._partes[n].position.y = y
		v._partes[n].visible = y < CAJON


## Echada: choca ella, y la puerta de detrás ni se ve ni se toca.
func _trabar(v: Node3D, echada: bool, e: Node3D) -> void:
	for f in v.cuerpo.get_children():
		if f is CollisionShape3D:
			f.set_deferred("disabled", not echada)
	for q in e.puertas:
		if q.rota or q.global_position.distance_to(v.global_position) > 1.6:
			continue
		if echada:
			q.remove_from_group("interactuables")
			if q.abierta:
				q.poner(false)
				q.forma.set_deferred("disabled", false)
		elif not q.is_in_group("interactuables"):
			q.add_to_group("interactuables")


func _mover_persiana(v: Node3D, abrir: bool) -> void:
	var d := _datos(v)
	if d.get("abierta", false) == abrir:
		return
	d["abierta"] = abrir
	var e: Node3D = _de_vivo[v]
	var t := v.create_tween()
	t.tween_method(func(k: float): _poner_persiana(v, k), 0.0 if abrir else 1.0, 1.0 if abrir else 0.0, 1.5 if abrir else 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if abrir else Tween.EASE_IN)
	if abrir:
		t.tween_callback(_trabar.bind(v, false, e))
	else:
		_trabar(v, true, e)
	EfectosFisica.de(self).sonar("tienda_persiana", v.global_position + Vector3.UP, 1.0, 1.0 if abrir else 1.25)
	mundo.energia_mundo.ruido(v.global_position, 28.0)
	if abrir:
		var clave := str(e.indice)
		if cola.esperando(clave) > 0:
			mundo.mostrar_mensaje("The shutter goes up. For the first time in living memory, the line moves.", 4.0)
			cola.soltar_cola(clave, e.transform * Vector3(e.obra.ancho / 2.0, 0, e.obra.fondo * 0.5))
		if randf() < 0.35:
			sonar_alarma(e)


func _tirar(v: Node3D) -> void:
	var d := _datos(v)
	if d.get("abierta", false):
		_mover_persiana(v, false)
		mundo.mostrar_mensaje("Closed for lunch. Lunch is until further notice.", 2.2)
		return
	d["tirones"] = d.get("tirones", 0) + 1
	if d["tirones"] >= TIRONES:
		_mover_persiana(v, true)
		return
	# no cede todavía: salta un palmo y vuelve a caer
	var t := v.create_tween()
	t.tween_method(func(k: float): _poner_persiana(v, k), 0.0, 0.07 * d["tirones"], 0.12)
	t.tween_method(func(k: float): _poner_persiana(v, k), 0.07 * d["tirones"], 0.0, 0.16)
	EfectosFisica.de(self).sonar_uno("golpe_metal", 3, v.global_position + Vector3.UP * 0.4, 0.8, 0.8)
	mundo.energia_mundo.ruido(v.global_position, 16.0)
	mundo.jugador.velocity += Vector3(sin(mundo.jugador.mirando), 0, cos(mundo.jugador.mirando)) * 1.2
	mundo.mostrar_mensaje(["The padlock is made of the same tin as the soup. Pull again.", "It's giving in. One more."][d["tirones"] - 1], 2.0)


# ---------------------------------------------------------------- puertas de tienda: chirrían, y se oye

func _puerta(q: Node3D, e: Node3D) -> void:
	if not Fisica.on("tiendas"):
		return
	var v := _persiana_de(e)
	# La echan abajo, o alguien la abre desde adentro: la persiana sube con ella. (Si quedaba bajada, al cargar la
	# partida la persiana volvía a cerrar una puerta que se había guardado abierta.)
	if (q.rota or q.abierta) and v and not _abierta(v) and q.global_position.distance_to(v.global_position) < 1.6:
		_mover_persiana(v, true)
	sonar_mueble("chirrido", q.global_position + Vector3.UP, 0.9, 0.85)
	mundo.energia_mundo.ruido(q.global_position, 15.0)


# ---------------------------------------------------------------- alarma

func sonar_alarma(e: Node3D) -> void:
	var v = _casas.get(e, {}).get("alarma")
	if v == null or not is_instance_valid(v) or _alarmas.has(v) or _datos(v).get("callada", false):
		return
	_alarmas[v] = ALARMA
	var luz := OmniLight3D.new()
	luz.name = "Destello"
	luz.light_color = Color(1.0, 0.25, 0.12)
	luz.omni_range = 9.0
	luz.position = Vector3(0, 0.1, 0.6)
	luz.shadow_enabled = false
	v.add_child(luz)
	var s := EfectosFisica.crear_bucle(v, "tienda_alarma", 90.0)
	s.name = "Sirena"
	s.volume_db = -4.0
	if not s.playing:
		s.play()
	mundo.mostrar_mensaje("The alarm works. It's the only thing in this shop that does.", 3.0)


func _callar(v: Node3D) -> void:
	_alarmas.erase(v)
	_datos(v)["callada"] = true
	for n in ["Destello", "Sirena"]:
		if v.has_node(n):
			v.get_node(n).queue_free()


func _process(delta: float) -> void:
	for v in _alarmas.keys():
		if not is_instance_valid(v):
			_alarmas.erase(v)
			continue
		var antes: float = _alarmas[v]
		_alarmas[v] -= delta
		if v.has_node("Destello"):
			v.get_node("Destello").light_energy = 5.0 * maxf(0.0, sin(antes * 9.0))
		if floori(antes / 3.0) != floori(_alarmas[v] / 3.0):
			mundo.energia_mundo.ruido(v.global_position, 45.0)
		if _alarmas[v] <= 0.0:
			_callar(v)
	for l in _letreros:
		if l.visible:
			var de = l.get_meta("de")
			var q: float = l.get_meta("queda") - delta
			l.set_meta("queda", q)
			if q <= 0.0 or not is_instance_valid(de):
				l.visible = false
			else:
				l.global_position = de.global_position + Vector3(0, 2.15, 0)
				l.modulate.a = minf(1.0, q * 2.0)


# ---------------------------------------------------------------- los aparatos (los llama vivo_mueble.gd)

func texto_aparato(v: Node3D) -> String:
	var d := _datos(v)
	match v.id:
		"persiana", "persiana_chica":
			return "pull the shutter down" if d.get("abierta", false) else "force the shutter up"
		"alarma":
			return "rip out the alarm wires" if _alarmas.has(v) else ("look at the dead alarm" if d.get("callada", false) else "disconnect the alarm")
		"camara_puerta":
			if d.get("abierta", false):
				return "close the cold room" if not d.get("cerrada", false) else "open the cold room"
			return "stamp a ration card at the cold room" if _talones() > 0 else "force the cold room (needs a ration card)"
		"expendedora": return "insert 1 kopeck (ration cards)"
		"piramide_latas": return "" if d.get("caida", false) else "take a can from the bottom"
	return ""


func usar_aparato(v: Node3D, principal) -> void:
	var aldeas: Node = mundo.modulo("aldeas")
	if v.id != "alarma" and aldeas and aldeas.tienda_cerrada():  # te uniste a una aldea: eres un traidor
		return
	var d := _datos(v)
	match v.id:
		"persiana", "persiana_chica":
			_tirar(v)
		"alarma":
			if d.get("callada", false):
				principal.mostrar_mensaje("It has already been silenced. Its report was filed.", 2.0)
				return
			EfectosFisica.de(self).sonar_uno("luz_chispazo", 3, v.global_position, 0.8)
			_callar(v)
			principal.mostrar_mensaje("Quiet. The shop is now officially safe from being heard.", 2.5)
		"camara_puerta": _usar_camara(v, d)
		"expendedora": _expendedora(v)
		"piramide_latas": _derrumbar(v, d)


func _talones() -> int:
	return mundo.mochila.cantidad(mundo.OBJETOS[TALON]["nombre"]) if mundo.OBJETOS.has(TALON) else 0


func _usar_camara(v: Node3D, d: Dictionary) -> void:
	if d.get("abierta", false):
		d["cerrada"] = not d.get("cerrada", false)
		_girar_camara(v, not d["cerrada"], true)
		return
	if _talones() > 0:
		mundo.mochila.quitar(mundo.OBJETOS[TALON]["nombre"], 1)
		sonar_mueble("sello", v.global_position + Vector3.UP, 0.9)
		mundo.mostrar_mensaje("STAMP. Approved: one (1) look at the meat.", 3.0)
		_abrir_camara(v, true)
		return
	d["golpes"] = d.get("golpes", 0) + 1
	EfectosFisica.de(self).sonar_uno("golpe_metal", 3, v.global_position + Vector3.UP, 1.0, 0.7)
	mundo.energia_mundo.ruido(v.global_position, 24.0)
	if v._partes.has("palanca"):
		var t := v.create_tween()
		t.tween_property(v._partes["palanca"], "rotation:x", 0.3, 0.06)
		t.tween_property(v._partes["palanca"], "rotation:x", 0.0, 0.12)
	if d["golpes"] >= 4:
		mundo.mostrar_mensaje("The lever gives up. Somewhere, a form remains unsigned.", 3.0)
		sonar_alarma(_de_vivo[v])
		_abrir_camara(v, true)
	else:
		mundo.mostrar_mensaje("MEAT ISSUED ONLY AGAINST RATION CARD. You could also insist. (%d/4)" % d["golpes"], 2.2)


func _abrir_camara(v: Node3D, con_gesto: bool) -> void:
	var d := _datos(v)
	d["abierta"] = true
	_girar_camara(v, not d.get("cerrada", false), con_gesto)
	if not con_gesto:
		return
	_vaho(v)
	# a veces queda un empleado dentro, cumpliendo el horario
	if (not Red.activa() or Red.es_anfitrion()) and hash(v.clave()) % 10 < 6:
		var e: Node3D = _de_vivo[v]
		for c in e.cuartos:
			if c["tipo"] == "frigorifica":
				var p: Vector2 = c["rect"].get_center()
				var z: CharacterBody3D = mundo.crear_enemigo(e.transform * Vector3(p.x, 0.05, p.y))
				letrero_sobre(z, "Close the door. You're letting the heat in.")


func _girar_camara(v: Node3D, abrir: bool, con_gesto: bool) -> void:
	for f in v.cuerpo.get_children():
		if f is CollisionShape3D:
			f.set_deferred("disabled", abrir)
	for n in ["hoja", "palanca"]:
		if not v._partes.has(n):
			continue
		var p: Node3D = v._partes[n]
		var bisagra := Vector3(-0.47, 0, 0.08)
		var meta := -1.75 if abrir else 0.0
		var pos: Vector3 = bisagra + (p.get_meta("base") - bisagra).rotated(Vector3.UP, meta)
		if con_gesto:
			var desde := p.rotation.y
			var base: Vector3 = p.get_meta("base")
			v.create_tween().tween_method(func(a: float):
				p.rotation.y = a
				p.position = bisagra + (base - bisagra).rotated(Vector3.UP, a), desde, meta, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			p.rotation.y = meta
			p.position = pos
	if con_gesto:
		EfectosFisica.de(self).sonar("tienda_camara", v.global_position + Vector3.UP, 0.9, 1.0 if abrir else 0.85)


## El frío que sale por la puerta, a ras de suelo.
func _vaho(v: Node3D) -> void:
	var p := CPUParticles3D.new()
	p.amount = 26
	p.lifetime = 2.6
	p.one_shot = true
	p.explosiveness = 0.55
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.45, 0.5, 0.05)
	p.direction = Vector3(0, -0.15, 1)
	p.spread = 25.0
	p.gravity = Vector3(0, -0.25, 0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.3
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var g := Gradient.new()
	g.set_color(0, Color(0.85, 0.94, 1.0, 0.28))
	g.set_color(1, Color(0.85, 0.94, 1.0, 0.0))
	p.color_ramp = g
	var m := QuadMesh.new()
	m.size = Vector2(0.9, 0.9)
	m.material = _material_niebla()
	p.mesh = m
	p.position = Vector3(0, 0.8, 0.2)
	v.add_child(p)
	p.emitting = true
	get_tree().create_timer(4.0).timeout.connect(func():
		if is_instance_valid(p):
			p.queue_free())


func _material_niebla() -> Material:
	if _niebla == null:
		var im := GradientTexture2D.new()
		im.fill = GradientTexture2D.FILL_RADIAL
		im.fill_from = Vector2(0.5, 0.5)
		im.fill_to = Vector2(0.5, 0.0)
		im.gradient = Gradient.new()
		im.gradient.set_color(0, Color(1, 1, 1, 1))
		im.gradient.set_color(1, Color(1, 1, 1, 0))
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = im
		_niebla = m
	return _niebla


func _expendedora(v: Node3D) -> void:
	var moneda: String = mundo.OBJETOS["moneda"]["nombre"]
	if mundo.mochila.quitar(moneda, 1) < 1:
		sonar_mueble("tecla_1", v.global_position + Vector3.UP, 0.6)
		mundo.mostrar_mensaje("INSERT 1 KOPECK. Free citizens pay in advance.", 2.5)
		return
	sonar_mueble("moneda", v.global_position + Vector3.UP, 0.8)
	if v._partes.has("manija"):
		var t := v.create_tween()
		t.tween_property(v._partes["manija"], "rotation:x", 1.1, 0.25)
		t.tween_property(v._partes["manija"], "rotation:x", 0.0, 0.4).set_trans(Tween.TRANS_BACK)
	var dado := randf()
	get_tree().create_timer(0.7).timeout.connect(func():
		if not is_instance_valid(v):
			return
		if dado < 0.55:
			sonar_mueble("sello", v.global_position + Vector3.UP, 0.8)
			_dar(TALON)
			mundo.mostrar_mensaje("One ration card. Valid for: standing.", 3.0)
		elif dado < 0.8:
			sonar_golpe("papel", v.global_position + Vector3.UP, 0.7)
			_dar("formulario")
			mundo.mostrar_mensaje("It printed an application for a ration card.", 3.0)
		else:
			sonar_mueble("resorte", v.global_position + Vector3.UP, 0.7)
			mundo.mostrar_mensaje("The machine thanks you for your contribution.", 3.0))


func _dar(tipo: String) -> void:
	if not mundo.OBJETOS.has(tipo):
		return
	if mundo.recoger(tipo, 1) < 1:
		mundo.soltar_en_suelo(tipo, 1)
	else:
		mundo.mostrar_mensaje("+1 %s" % mundo.OBJETOS[tipo]["nombre"], 2.0, "botin")


## Al montar el cuarto (o el lugar): si ya la tiraste, sigue caída.
func pila_montada(v: Node3D) -> void:
	if _datos(v).get("caida", false):
		v._partes["pila"].visible = false
		v.remove_from_group("interactuables")
		_sin_choque(v)


## La pirámide ya no está: se pasa por encima de la tarima. Su caja de choque vive con las de los demás muebles del cuarto.
func _sin_choque(v: Node3D) -> void:
	var medio: Vector3 = v.to_global(v._caja.get_center())
	for cuerpo in [v.cuerpo] if is_instance_valid(v.cuerpo) else v.get_parent().get_children():
		if not (cuerpo is StaticBody3D and (cuerpo == v.cuerpo or cuerpo.has_meta("mueble"))):
			continue
		for f in cuerpo.get_children():
			if f is CollisionShape3D and f.global_position.distance_to(medio) < 0.15:
				f.set_deferred("disabled", true)


func _derrumbar(v: Node3D, d: Dictionary) -> void:
	if d.get("caida", false):
		return
	d["caida"] = true
	v._partes["pila"].visible = false
	_sin_choque(v)
	v.remove_from_group("interactuables")
	var muebles: Node3D = mundo.modulo("muebles")
	var padre: Node3D = v.get_parent()
	for i in 7:
		var capa := i / 3
		var a := i * 2.1
		var p: Vector3 = v.position + Vector3(cos(a) * 0.18, 0.35 + capa * 0.2, sin(a) * 0.18)
		var s: Node3D = muebles.nuevo_suelto(["lata_roja", "lata_azul"][i % 2], padre, Transform3D(Basis(), p), null, i)
		if s:
			s.set_meta("interior", true)
			s.empujar(Vector3(cos(a) * 1.4, 1.2, sin(a) * 1.4))  # nacen quietas: hay que soltarlas
	for i in 4:
		get_tree().create_timer(i * 0.09).timeout.connect(func(): sonar_golpe("lata", v.global_position, 0.8, 0.9 + i * 0.1) if is_instance_valid(v) else null)
	mundo.energia_mundo.ruido(v.global_position, 20.0)
	_dar("l")
	mundo.mostrar_mensaje("Display cans. All empty. Except one: a clerical error. You take it.", 3.5)


# ---------------------------------------------------------------- al registrar un mueble

const ESCONDITES := ["alacena", "ropero", "taquilla", "placard", "armario"]

func al_registrar(v: Node3D) -> void:
	var tope := 6
	for e in _casas:
		if is_instance_valid(e) and e.dentro(v.global_position):
			tope = 30  # en las tiendas había más gente esperando
			if randf() < 0.3 and _casas[e].has("alarma"):
				sonar_alarma(e)
			break
	if (Red.activa() and not Red.es_anfitrion()) or hash(v.clave() + "dentro") % 100 >= tope:
		return
	if not ESCONDITES.any(func(n): return v.id.begins_with(n)) or v._caja.size.y < 1.5:
		return
	salir_de(v)


## Alguien hacía cola dentro del mueble.
func salir_de(v: Node3D) -> CharacterBody3D:
	var frente: Vector3 = v.global_transform * Vector3(0, 0.05, v._caja.end.z + 0.35)
	var e: CharacterBody3D = mundo.crear_enemigo(frente)
	e.rotation.y = v.global_rotation.y + PI
	sonar_mueble("tapa", frente + Vector3.UP, 1.0, 0.7)
	letrero_sobre(e, "Occupied!")
	mundo.camara_arriba.sacudir(0.35)
	mundo.mostrar_mensaje("Somebody was already queuing inside.", 3.0)
	get_tree().create_timer(0.7).timeout.connect(func():
		if is_instance_valid(e) and not e.muriendo:
			e._empezar_persecucion())
	return e


# ---------------------------------------------------------------- talón y objetos

## Desde muebles.usar_objeto("racion"): si hay infectados cerca, se ponen a la cola detrás de ti y se gasta.
func mostrar_talon() -> bool:
	if not Fisica.on("tiendas"):
		return false
	var n: int = cola.mostrar_talon()
	if n == 0:
		return false
	mundo.mostrar_mensaje("You hold up a ration card. They form an orderly line behind you. (%d waiting)" % n, 4.0)
	return true


func usar_objeto(tipo: String, datos: Dictionary) -> bool:
	return cuerpo.usar(tipo, datos)


func al_consumir(tipo: String, datos: Dictionary) -> void:
	cuerpo.consumido(tipo, datos)


func al_herir(dano: float) -> void:
	cuerpo.herido(dano)


func al_caer(rapidez: float) -> void:
	if rapidez > 8.0 or randf() < 0.35:
		cuerpo.torcer()


func al_nuevo_dia(n: int) -> void:
	if cuerpo.has_method("nuevo_dia"):
		cuerpo.nuevo_dia(n)


func pistas() -> Array:
	return cuerpo.pistas() if Fisica.on("tiendas") else []


# ---------------------------------------------------------------- varios

func letrero_sobre(de: Node3D, texto: String) -> void:
	var libre: Label3D = _letreros[0]
	for l in _letreros:
		if not l.visible or l.get_meta("de", null) == de:
			libre = l
			break
	libre.text = texto
	libre.set_meta("de", de)
	libre.set_meta("queda", 3.0)
	libre.modulate.a = 1.0
	libre.global_position = de.global_position + Vector3(0, 2.15, 0)
	libre.visible = true


func sonar_mueble(nombre: String, pos: Vector3, vol := 1.0, tono := 1.0) -> void:
	EfectosFisica.de(self).sonar("mueble_" + nombre, pos, vol, tono * randf_range(0.96, 1.05))


func sonar_golpe(material: String, pos: Vector3, vol := 0.6, tono := 1.0) -> void:
	EfectosFisica.de(self).sonar_uno("mueble_" + material, 3, pos, vol, tono * randf_range(0.93, 1.07))


## Interruptor: apagado, las persianas quedan subidas y nadie hace cola; los edificios siguen ahí.
func _encender(si: bool) -> void:
	if si:
		for e in mundo.modulo("casas").edificios if mundo.modulo("casas") else []:
			if e.montada and not _casas.has(e):
				casa_montada(e)
		return
	cola.apagar()
	cuerpo.apagar()
	for v in _alarmas.keys():
		_callar(v)
	for e in _casas:
		var v := _persiana_de(e)
		if v and not _abierta(v):
			_poner_persiana(v, 1.0)
			_trabar(v, false, e)
			_datos(v)["abierta"] = true


func guardar() -> Dictionary:
	return {"aparatos": estado.duplicate(true), "colas": colas_hechas.keys(), "puestos": puestos_hechos.keys(), "cuerpo": cuerpo.guardar()}


func cargar(d: Dictionary) -> void:
	estado = d.get("aparatos", {}).duplicate(true)
	for i in d.get("colas", []):
		colas_hechas[int(i)] = true
	for i in d.get("puestos", []):
		puestos_hechos[int(i)] = true
	cuerpo.cargar(d.get("cuerpo", {}))
	for v in _de_vivo:  # lo que ya estaba montado al cargar
		if is_instance_valid(v):
			_preparar(v, _de_vivo[v])
	for v in get_tree().get_nodes_in_group("vivos_mueble"):
		if v.id == "piramide_latas":
			pila_montada(v)
