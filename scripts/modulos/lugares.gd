extends Node3D
## LUGARES NUEVOS (27/12/2026). Interruptor F2 "lugares" (hay que empezar partida: en una ya empezada no aparece nada de golpe).
##   Dónde van: datos/barrios_lugares.gd · Sus planos: datos/plantas_lugares.gd · Los levanta el módulo de casas.
## Aquí está lo que se TOCA con E en ellos ("usos" del plano): la campana, el proyector, la radio, la estufa de la banya,
## la barra de los bomberos, las cartas y los viajes bajo tierra (metro y túneles).
## Online: cada jugador viaja y usa lo suyo; el ruido y los infectados los lleva el anfitrión.

const Barrios = preload("res://datos/barrios_lugares.gd")
const Plantas = preload("res://datos/plantas_lugares.gd")
const Usable = preload("res://scripts/3d/planta/usable.gd")
const Textos = preload("res://datos/lugares_textos.gd")
const BUS := &"Suspenso"

var mundo: Node3D
var activo := false
var usados := {}  # "edificio:uso" -> true (tesoros, cartas...)
var radio_muda := false
var _estufas := {}  # nodo de calor -> segundos que le quedan
var _proyector := {}  # nodo -> segundos
var _campana := 0.0
var _vigilados := []  # [nodo, qué hacer]: lo que salta solo al acercarse o entrar (susto, tesoro)
var _luces: Array[OmniLight3D] = []
var _tic := 0.0


func _exit_tree() -> void:
	_callar(false)  # (el bus de la radio es de todo el programa: que no quede mudo en la partida siguiente)


func poner_lugares() -> void:
	var casas: Node3D = mundo.modulo("casas")
	if not Fisica.on("lugares") or casas == null or not casas.activo or mundo.en_patio():
		return
	if Red.es_cliente():
		if not Red.bienvenida.get("lugares", false):
			return
	elif not mundo.datos_cargados.is_empty() and mundo.datos_cargados.get("modulos", {}).get("lugares", {"no": true}).has("no"):
		return  # partida de antes: ahí puede haber ya una casa hecha por el jugador
	activo = true
	var r: RandomNumberGenerator = mundo.modulos.azar(mundo.semilla_mapa, "lugares")
	for k in Barrios.BARRIOS:
		_poner(casas, k, Barrios.BARRIOS[k], r)
	casas._precalentar()


## Busca el sitio libre que mejor queda para un barrio y lo levanta con su camino de tierra hasta la carretera.
## Los barrios miran al sur: o están al norte de una carretera oeste-este, o a un lado de una norte-sur.
func _poner(casas: Node3D, clave: String, plano: Dictionary, r: RandomNumberGenerator) -> void:
	var mg: Node3D = mundo.mundo_grande
	var tam: Vector2 = plano["tam"]
	var centro := Vector2(mg.centro.x, mg.centro.z)
	var sitios := []  # [nota, zona, z donde acaba la calle de entrada, caminos [Rect2 del eje]]
	for cz: float in mg.carreteras_x:
		for adentro: float in [16.0, 70.0, 130.0, 200.0, 280.0]:
			for i in range(-70, 71):
				var zona := Rect2(roundf(centro.x + i * 20.0 - tam.x / 2.0), roundf(cz - adentro - tam.y), tam.x, tam.y)
				var salida: float = zona.position.x + plano["salida"]
				sitios.append([adentro * 0.4, zona, minf(zona.end.y + 12.0, cz - 3.2), [Rect2(salida, zona.end.y + 12.0, 0, maxf(cz - 3.2 - zona.end.y - 12.0, 0.0))]])
	for cx: float in mg.carreteras_z:
		for adentro: float in [24.0, 80.0, 150.0, 230.0]:
			for lado: float in [-1.0, 1.0]:
				for i in range(-40, 75):
					var zona := Rect2(roundf(cx + (adentro if lado > 0.0 else -adentro - tam.x)), roundf(centro.y + i * 20.0), tam.x, tam.y)
					var salida: float = zona.position.x + plano["salida"]
					var z := zona.end.y + 8.0
					sitios.append([adentro * 0.4, zona, z, [Rect2(minf(salida, cx + 3.2), z, absf(cx + 3.2 * lado - salida), 0)]])
	for q in sitios:
		var c: Vector2 = q[1].get_center()
		q[0] += absf(c.distance_to(centro) - float(plano["lejos"]))
		if plano.get("mar", false):
			q[0] = absf(q[1].position.y - mg.costa.orilla_mar(c.x) - 26.0) if mg.costa else absf(c.distance_to(centro) - 700.0)
	sitios.sort_custom(func(a, b): return a[0] < b[0])
	for q in sitios:
		if q[3].all(func(c): return _camino_libre(c)) and casas._zona_libre(q[1].grow_individual(0, 0, 0, 12.0)):
			casas.levantar_barrio(clave, plano, r, q[1].position, q[2])
			for c: Rect2 in q[3]:
				if c.size.length() < 1.0:
					continue
				mg.reservar(c.grow(3.5))
				var m := Manto.new()
				m.parametros = {"rodada": 1.75}
				m.tramo(Manto.TIERRA, c.position, c.end, 2.8)
				m.tender_en(mundo, self, 0.03)
			return
	push_warning("Lugares: no hay sitio para " + clave)


func _camino_libre(c: Rect2) -> bool:
	var mg: Node3D = mundo.mundo_grande
	var ancho := c.grow(4.0)
	if mg.barrio.grow(12).intersects(ancho):
		return false
	for r: Rect2 in mg.reservas:
		if r.grow(2.0).intersects(ancho):
			return false
	var n := ceili(c.size.length() / 8.0)
	for i in n + 1:
		var p := c.position.lerp(c.end, float(i) / maxi(n, 1))
		if mg.bioma(p.x, p.y) == "lago":
			return false
	return true


func guardar() -> Dictionary:
	return {"usados": usados.keys(), "muda": radio_muda} if activo else {"no": true}


func cargar(d: Dictionary) -> void:
	for k in d.get("usados", []):
		usados[k] = true
	_callar(d.get("muda", false))


# ---------------------------------------------------------------- al montar cada edificio

func casa_montada(e: Node3D) -> void:
	var l: Array = e.obra.planta.get("usos", [])
	for i in l.size():
		var q: Array = l[i]
		var p := Vector3(q[1], q[2], q[3])
		if q[0] == "luz":
			_luz(e, p)
			continue
		var clave := "%d:%d" % [e.indice, i]
		if q[0] in ["tesoro", "susto"]:
			if not usados.has(clave):
				_vigilados.append([e, Callable(self, "_" + q[0]).bind(e, q[4], clave, p)])
			continue
		var u := Node3D.new()
		u.set_script(Usable)
		u.position = p + Vector3(0, 0.9, 0)
		u.set_meta("interior", true)
		u.texto = call("_texto_" + q[0], e, q[4], clave, u) if has_method("_texto_" + q[0]) else func(): return ""
		u.accion = Callable(self, "_usar_" + q[0]).bind(e, q[4], clave, u)
		e.pisos[clampi(int(p.y / 3.0), 0, e.pisos.size() - 1)].add_child(u)


## Bombillas que quedaron con corriente de emergencia: van y vienen.
func _luz(e: Node3D, p: Vector3) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = Color(1.0, 0.78, 0.5)
	l.light_energy = 1.5
	l.omni_range = 9.0
	l.distance_fade_enabled = true
	l.distance_fade_begin = 28.0
	l.distance_fade_length = 8.0
	l.set_meta("interior", true)
	l.set_meta("base", 1.5)
	e.pisos[0].add_child(l)
	_luces.append(l)


func _process(delta: float) -> void:
	_campana -= delta
	_tic -= delta
	if _tic > 0.0:
		return
	var paso := 0.12
	_tic = paso
	for i in range(_luces.size() - 1, -1, -1):
		var l := _luces[i]
		if not is_instance_valid(l):
			_luces.remove_at(i)
		elif l.global_position.distance_squared_to(mundo.jugador.global_position) < 1200.0:
			l.light_energy = l.get_meta("base") * (1.0 if randf() > 0.06 else randf_range(0.1, 0.6))
	for i in range(_vigilados.size() - 1, -1, -1):
		if not is_instance_valid(_vigilados[i][0]) or not _vigilados[i][0].montada or _vigilados[i][1].call():
			_vigilados.remove_at(i)
	for n in _estufas.keys():
		if not is_instance_valid(n):
			_estufas.erase(n)
			continue
		_estufas[n] -= paso
		if _estufas[n] <= 0.0:
			_estufas.erase(n)
			n.queue_free()
	for n in _proyector.keys():
		if not is_instance_valid(n):
			_proyector.erase(n)
			continue
		_proyector[n] -= paso
		n.light_energy = randf_range(1.5, 4.0)
		if randf() < paso / 2.5:
			mundo.energia_mundo.ruido(n.global_position, 48.0)
		if _proyector[n] <= 0.0:
			_proyector.erase(n)
			n.queue_free()


# ---------------------------------------------------------------- bajo tierra

func _texto_viaje(_e, d: Array, _c, _u) -> Callable:
	return func(): return d[3]


func _usar_viaje(e: Node3D, d: Array, _c, _u) -> void:
	viajar(_cual(d[0], e), Vector3(d[1], 0, d[2]))


## El edificio con ese plano más cercano a este.
func _cual(planta: String, de: Node3D) -> Node3D:
	var mejor: Node3D = null
	for q in mundo.modulo("casas").edificios:
		if q.obra.nombre_planta == planta and q != de and (mejor == null or q.position.distance_squared_to(de.position) < mejor.position.distance_squared_to(de.position)):
			mejor = q
	return mejor


## Por negro (como el búnker): se monta el sitio de destino y se aparece dentro.
func viajar(a: Node3D, donde: Vector3) -> void:
	if a == null:
		mundo.mostrar_mensaje("Collapsed. Somebody signed for it anyway.", 2.5)
		return
	mundo.bunker._viaje(func():
		var j: Node3D = mundo.jugador
		if j.muerto:
			return
		a.montar(0)
		Reparto.terminar_todo()
		var p: Vector3 = a.transform * donde
		j.suelo_y = p.y if p.y < -1.0 else 0.0
		j.global_position = p
		j.velocity = Vector3.ZERO
		mundo._colocar_camara(10.0))


func _texto_metro(_e, _d, _c, _u) -> Callable:
	return func(): return "Follow the tunnel to the next station"


func _usar_metro(e: Node3D, _d, _c, u: Node3D) -> void:
	mundo.empezar_tarea(u, "Walking down the tunnel...", 3.0, func():
		viajar(_cual("metro_anden", e), Vector3(35.4, 0, 1.5))
		mundo.mostrar_mensaje("Next station: Unanimity. They are all called Unanimity.", 4.0))


# ---------------------------------------------------------------- lo que hace ruido

func _texto_campana(_e, _d, _c, _u) -> Callable:
	return func(): return "Ring the bell" if _campana <= 0.0 else ""


func _usar_campana(_e, _d, _c, u: Node3D) -> void:
	_campana = 14.0
	var p := u.global_position
	mundo.mostrar_mensaje("Every infected citizen in the district is now on their way here.", 4.0)
	for i in 5:
		get_tree().create_timer(i * 1.9).timeout.connect(func():
			SonidoVivo.emitir("entorno/campana", p, BUS, 8.0, 0.62, 320.0)
			mundo.energia_mundo.ruido(p, 240.0))


func _texto_proyector(_e, _d, _c, _u) -> Callable:
	return func(): return "Start the projector" if _proyector.is_empty() else ""


func _usar_proyector(e: Node3D, _d, _c, _u) -> void:
	var l := OmniLight3D.new()
	l.position = Vector3(9, 2.0, 2.2)
	l.light_color = Color(0.8, 0.88, 1.0)
	l.omni_range = 13.0
	l.set_meta("interior", true)
	e.pisos[0].add_child(l)
	var s := AudioStreamPlayer3D.new()
	s.stream = SonidoVivo.en_bucle(SonidoVivo.uno("bici/rueda_grava"))
	s.bus = BUS
	s.max_distance = 45.0
	s.pitch_scale = 1.7
	l.add_child(s)
	s.play()
	_proyector[l] = 50.0
	mundo.mostrar_mensaje("Tonight: 'The Tractor Driver's Daughter', part 9 of 40. The noise will gather an audience.", 4.5)


## (true = ya pasó: se deja de vigilar)
func _susto(e: Node3D, _d, clave: String, p: Vector3) -> bool:
	var g: Vector3 = e.transform * p
	if g.distance_to(mundo.jugador.global_position) > 2.6:
		return false
	usados[clave] = true
	SonidoVivo.emitir("entorno/susto", g + Vector3(0, 1.6, 0), BUS, 4.0, 0.9, 30.0)
	mundo.mostrar_mensaje("A cardboard inspector swings out: 'YOUR DOCUMENTS!'", 3.0)
	return true


# ---------------------------------------------------------------- la radio

func _texto_radio(_e, _d, _c, _u) -> Callable:
	return func():
		if Input.is_action_pressed("agacharse"):
			return "Say something true into the microphone"
		return "Put the truth back on air" if radio_muda else "Shut Radio Unanimity up"


func _usar_radio(_e, _d, _c, u: Node3D) -> void:
	if Input.is_action_pressed("agacharse"):
		var frase: String = Textos.AL_MICROFONO[randi() % Textos.AL_MICROFONO.size()]
		var p: Node = mundo.modulo("propaganda")
		_callar(false)
		if p and p.emisora:
			p.emisora.subtitulo_calle("YOU, ON AIR: " + frase, 6.0)
		mundo.energia_mundo.ruido(u.global_position, 40.0)
		return
	_callar(not radio_muda)
	SonidoVivo.emitir("suspenso/radio", u.global_position, BUS, 0.0, 1.0, 30.0)
	mundo.mostrar_mensaje("Silence, all over the district. For the first time since 1961." if radio_muda else "Back on air. The harvest was a success again.", 4.0)


func _callar(si: bool) -> void:
	radio_muda = si
	var b := AudioServer.get_bus_index(&"Radio")
	if b >= 0:
		AudioServer.set_bus_mute(b, si)


func empezar(_nueva: bool) -> void:
	_callar(radio_muda)


# ---------------------------------------------------------------- calor, papeles y botín

func _texto_estufa(_e, _d, _c, _u) -> Callable:
	return func(): return "Light the bath stove (1 wood)" if _estufas.is_empty() else ""


func _usar_estufa(e: Node3D, d: Array, _c, u: Node3D) -> void:
	var lena: String = mundo.mochila.datos_de_tipo("m")["nombre"]
	if mundo.mochila.cantidad(lena) <= 0:
		mundo.mostrar_mensaje("The stove wants wood. It has wanted wood since March.", 3.0)
		return
	mundo.empezar_tarea(u, "Lighting the stove...", 3.0, func():
		mundo.mochila.quitar(lena, 1)
		var n := Node3D.new()
		n.position = Vector3(d[0], 0.6, d[1])
		n.set_meta("interior", true)
		n.add_to_group("calor")
		var l := OmniLight3D.new()
		l.position = Vector3(1.4, 0.6, -0.6)
		l.light_color = Color(1.0, 0.55, 0.25)
		l.light_energy = 1.8
		l.omni_range = 6.0
		n.add_child(l)
		n.add_child(_vapor())
		e.pisos[0].add_child(n)
		_estufas[n] = 420.0
		if mundo.supervivencia.get("mojado") != null:
			mundo.supervivencia.mojado = minf(mundo.supervivencia.mojado, 0.2)
		mundo.mostrar_mensaje("The banya wakes up. Sit down. Sweat like an equal.", 4.0))


func _vapor() -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = 14
	g.lifetime = 5.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(2.4, 0.3, 1.8)
	pm.gravity = Vector3(0, 0.08, 0)
	pm.scale_min = 0.8
	pm.scale_max = 1.6
	pm.color = Color(1, 1, 1, 0.1)
	g.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 1.6)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var tx := GradientTexture2D.new()
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	tx.gradient = gr
	m.albedo_texture = tx
	q.material = m
	g.draw_pass_1 = q
	return g


func _texto_cartas(_e, _d, clave: String, _u) -> Callable:
	return func(): return "Take undelivered letters" if not usados.has(clave) else ""


func _usar_cartas(_e, _d, clave: String, u: Node3D) -> void:
	usados[clave] = true
	mundo._crear_objeto("carta", mundo.jugador.global_position + Vector3(0.3, 0.05, 0.3), 3)
	SonidoVivo.emitir("entorno/papel", u.global_position, BUS, 0.0, 1.0, 12.0)
	mundo.mostrar_mensaje("Three letters. Addressed to people who no longer need the good news.", 3.5)


## Lo mejor del mapa: aparece la primera vez que se entra (online lo pone el anfitrión, cuando entra él).
func _tesoro(e: Node3D, d: Array, clave: String, p: Vector3) -> bool:
	if Red.activa() and not Red.es_anfitrion():
		return true
	if not e.dentro(mundo.jugador.global_position):
		return false
	usados[clave] = true
	for i in d.size():
		Reparto.encargar(mundo._crear_objeto.bind(d[i], e.transform * (p + Vector3(-1.2 + i * 0.8, 0.05, 0.2)), 18 if d[i].begins_with("balas") else (8 if d[i] == "cartuchos" else 1)))
	return true


func _texto_voto(_e, _d, _c, _u) -> Callable:
	return func(): return "Vote"


func _usar_voto(_e, _d, _c, u: Node3D) -> void:
	SonidoVivo.emitir("entorno/papel", u.global_position, BUS, 0.0, 0.9, 12.0)
	mundo.mostrar_mensaje(Textos.VOTOS[randi() % Textos.VOTOS.size()], 3.5)


## La barra de los bomberos: abajo en un segundo.
func _texto_tubo(_e, _d, _c, _u) -> Callable:
	return func(): return "Slide down the pole"


func _usar_tubo(e: Node3D, d: Array, _c, _u) -> void:
	var j: Node3D = mundo.jugador
	SonidoVivo.emitir("techos/resbala", j.global_position, &"Pasos", 0.0, 1.2, 15.0)
	var p: Vector3 = e.transform * Vector3(d[0], 0, d[1])
	j.global_position = Vector3(p.x, 0.0, p.z)
	j.velocity = Vector3.ZERO


func usar_objeto(tipo: String, _datos: Dictionary) -> bool:
	if tipo == "carta":
		mundo.modulo("muebles").sonar_golpe("papel", mundo.jugador.global_position + Vector3(0, 1, 0), 0.6)
		mundo.modulo("muebles").leer(["UNDELIVERED", Textos.CARTAS[randi() % Textos.CARTAS.size()], ""])
	return false
