extends Node3D
## LIMOSNA (23/12/2026). Idea de Pablo: los infectados te piden una moneda PORQUE EL DINERO ES DE TODOS.
##   · De cerca y de vez en cuando, en lugar de gruñir reclaman lo que "ya es suyo" (voz + letra chica).
##     Si te pegan, a veces es por acaparador ("Hoarder!").
##   · Tecla 3: tiras un kopeck. Los que lo oyen van, se empujan por él y se quedan mirando al que lo ganó.
##   · Muertos (a veces) y suelo: más monedas.
##   · El recaudador de impuestos: raro, te quita cosas y huye. Si lo matas, su maletín tiene todo.
## Interruptor F2 "limosna": apagado, no pasa nada de esto.
## En enemigo_3d.gd: `encargo` (quién manda sobre ese infectado un rato) y morir(). En voz_infectado.gd: _pide().
## Online: manda el anfitrión. Un invitado oye y lee a los infectados, pero sus monedas no los distraen todavía.

const Datos = preload("res://datos/limosna.gd")
const Modulos = preload("res://scripts/modulos/modulos.gd")
const Moneda = preload("res://scripts/3d/limosna/moneda_3d.gd")
const Recaudador = preload("res://scripts/3d/limosna/recaudador.gd")
const Maletin = preload("res://scripts/3d/limosna/maletin_3d.gd")
const LETRA := preload("res://assets/fuentes/Pocalipto-Cartilla.ttf")
const KOPECK := "Spare Changeski"

# Hablar
const CERCA := 7.0  # metros: más lejos no piden nada
const ENTRE_FRASES := [7.0, 14.0]  # segundos de silencio entre dos frases, sea quien sea
const REPITE := 20.0  # segundos hasta que el mismo vuelve a hablar
const SPARE := 0.85  # de cada pedido, cuántas veces es "Spare change?" (interruptor "spare_change")
const SPARE_PEGANDO := 0.75  # lo mismo mientras te está pegando (con las voces de ataque)
const SPARE_PEGANDO_DB := 0.0  # medio bajo: las demás frases van a 3
const SPARE_SIN_REPETIR := 4  # una grabación no vuelve hasta que sonaron estas otras
# Monedas
const LA_OYEN := 11.0
const MAXIMOS := 6  # los que van a por una misma moneda
const EMPIEZA_CON := 5
# Recaudador
const PRIMERA_VEZ := [240.0, 600.0]
const OTRAS_VECES := [600.0, 1200.0]
const PARTE := 0.4
const NO_COBRA := ["Diglater Shovel"]  # la herramienta no: te dejaría sin poder jugar

var mundo: Node3D
var _callados := 5.0  # segundos hasta que alguien pueda volver a pedir
var _callados_golpe := 0.0
var _hablo := {}  # id del infectado -> cuándo habló
var _ultima := {}  # momento -> id de la última frase
var _reloj := 0.0
var _spare := {}  # n -> grabación (se cargan al empezar, no en plena partida)
var _spare_dichas: Array[int] = []
var _spare_ataque := {}  # n -> grabación: SOLO mientras te pega
var _ultimo_ataque := 0
var _letras: Array[Label3D] = []
var _duenos: Array = [null, null, null]  # sobre quién va cada letra
var _monedas: Array[Node3D] = []
var _tareas := {}  # infectado -> {"moneda", "fase", "t", "salud", "antes"}
var _cerca := false  # hay infectados cerca (para la pista)
var _espera_mirar := 0.0
var _t_recaudador := 400.0
var _recaudador: CharacterBody3D
var _huye := false
var _t_huye := 0.0
var _botin := {}  # lo que lleva encima el recaudador (si escapa, vuelve con ello)
var _maletines: Array[Node3D] = []
var _deudor: Node3D  # a quién vino a cobrarle (en compañía puede ser otro jugador)
var _n_maletin := 0


func empezar(nueva: bool) -> void:
	for garganta in Datos.MONEDA:
		for v in Datos.MONEDA[garganta]:
			_spare[v[0]] = load("res://assets/audio/limosna/moneda_%02d.ogg" % v[0])
	for n in Datos.MONEDA_ATAQUE.values().reduce(func(a, b): return a + b, []):
		_spare_ataque[n] = load("res://assets/audio/limosna_ataque/ataque_%d.ogg" % n)
	for i in 3:
		var l := Label3D.new()
		l.font = LETRA
		l.font_size = 40
		l.outline_size = 12
		l.pixel_size = 0.0027
		l.modulate = Color("e6d9b8")
		l.outline_modulate = Color(0.08, 0.06, 0.05, 0.85)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.width = 420.0
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		l.visible = false
		add_child(l)
		_letras.append(l)
	_t_recaudador = randf_range(PRIMERA_VEZ[0], PRIMERA_VEZ[1])
	Fisica.cambiada.connect(func(clave, valor):
		if clave == "limosna" and not valor:
			_apagar())
	if nueva and Fisica.on("limosna"):
		mundo.mochila.anadir("moneda", EMPIEZA_CON)
		if not Red.activa() or Red.es_anfitrion():
			_por_el_suelo.call_deferred()


## Monedas perdidas por las aceras y junto a las paradas de la carretera.
func _por_el_suelo() -> void:
	var rnd: RandomNumberGenerator = Modulos.azar(mundo.semilla_mapa, "monedas")
	var puestas := 0
	for intento in 400:
		if puestas >= 10:
			break
		var x := rnd.randi_range(1, mundo.tamano_mapa.x - 2)
		var y := rnd.randi_range(1, mundo.tamano_mapa.y - 2)
		if mundo._letra(x, y) in ["_", "="] and not mundo.rejilla.is_point_solid(Vector2i(x, y)):
			_dejar_moneda(Vector3(x + rnd.randf(), 0, y + rnd.randf()), 1)
			puestas += 1
	var propaganda: Node = mundo.modulo("propaganda")
	if propaganda == null:
		return
	puestas = 0
	for s in propaganda._sitios:
		if s.tipo == "parada" and rnd.randf() < 0.5 and puestas < 12:
			var p: Vector3 = s.pos + Vector3(sin(s.giro), 0, cos(s.giro)) * 1.4
			_dejar_moneda(p, rnd.randi_range(1, 2))
			puestas += 1


func _dejar_moneda(p: Vector3, n: int) -> void:
	p.y = maxf(p.y, MundoVivo.altura(p))
	mundo._crear_objeto("moneda", p, n)


func guardar() -> Dictionary:
	var m := []
	for c in _maletines:
		if is_instance_valid(c) and not c.is_queued_for_deletion():
			m.append({"pos": c.global_position, "contenido": c.contenido.duplicate()})
	return {"en_el_aire": _monedas.filter(func(x): return not x.ajena).size(), "botin": _botin.duplicate(), "maletines": m}


func cargar(d: Dictionary) -> void:
	if d.get("en_el_aire", 0) > 0:
		mundo.mochila.anadir("moneda", d["en_el_aire"])  # se guardó con monedas rodando: vuelven al bolsillo
	_botin = d.get("botin", {}).duplicate()
	for c in d.get("maletines", []):
		_poner_maletin(c["pos"], c["contenido"])


func pistas() -> Array:
	if not _cerca or not Fisica.on("limosna") or mundo.mochila.cantidad(KOPECK) < 1:
		return []
	return [{"accion": "moneda", "texto": "Throw a kopeck", "detalle": "they will fight over it", "aprender": "moneda"}]


func usar_objeto(_tipo: String, _datos: Dictionary) -> bool:
	if not Fisica.on("limosna"):
		return false
	_lanzar()
	return true


func _process(delta: float) -> void:
	_reloj += delta
	_callados -= delta
	_callados_golpe -= delta
	_seguir_letras()
	if not Fisica.on("limosna") or mundo.jugador == null:
		return
	if Input.is_action_just_pressed("moneda") and _puede_tirar():
		if mundo.mochila.quitar(KOPECK, 1) > 0:
			_lanzar()
		else:
			mundo.mostrar_mensaje("Not a single kopeck. Congratulations: you are equal.", 2.5)
	_espera_mirar -= delta
	if _espera_mirar <= 0.0:
		_espera_mirar = 0.5
		_cerca = false
		for e in get_tree().get_nodes_in_group("enemigos"):
			if e.global_position.distance_squared_to(mundo.jugador.global_position) < 144.0:
				_cerca = true
				break
	if not Red.activa() or Red.es_anfitrion():
		_turno_recaudador(delta)


func _physics_process(delta: float) -> void:
	for m in _monedas.duplicate():
		_seguir_moneda(m, delta)


func _apagar() -> void:
	for l in _letras:
		l.visible = false
	for m in _monedas:
		if m.ajena:
			_dejar_moneda(m.global_position, 1)
		elif not Red.es_cliente():   # (la de un invitado la lleva el anfitrión)
			mundo.mochila.anadir("moneda", 1)
		m.queue_free()
	_monedas.clear()
	for e in _tareas.keys():
		if is_instance_valid(e):
			_soltar(e)
	_tareas.clear()
	for tipo in _botin:
		mundo.mochila.anadir(tipo, _botin[tipo])
	_botin.clear()
	if is_instance_valid(_recaudador):
		_recaudador.queue_free()
	_recaudador = null


# ---------------------------------------------------------------- pedir

## La voz de un infectado va a gruñir: ¿prefiere pedir? true = ya habló él, no gruñas.
func ofrecer(e: Node3D, voz: Node3D, que: String) -> bool:
	if not Fisica.on("limosna") or mundo.jugador == null:
		return false
	if e.global_position.distance_to(SonidoVivo.cabeza()) > CERCA and e.global_position.distance_to(mundo.jugador.global_position) > CERCA:
		return false
	if que == "ataca":
		if _callados_golpe > 0.0 or randf() > 0.5 or e.estado != "atacar":
			return false
		_callados_golpe = randf_range(5.0, 9.0)
		if SonidoVivo.on("spare_change") and randf() < SPARE_PEGANDO and _decir_spare_ataque(e, voz):
			return true
		return _decir(e, voz, "pega")
	if _callados > 0.0 or _reloj - _hablo.get(e.get_instance_id(), -99.0) < REPITE:
		return false
	var spare := SonidoVivo.on("spare_change")
	if randf() > (0.35 if que == "persigue" else (0.25 if spare else 0.12)):
		return false
	if spare and randf() < SPARE:
		return _decir_spare(e, voz)
	return _decir(e, voz, "pide")


## "Spare change?" con la garganta que le toca a ese cuerpo. Uno solo a la vez (comparte el silencio de las demás).
func _decir_spare(e: Node3D, voz: Node3D) -> bool:
	if voz == null:
		return false
	var de_el: Array = Datos.MONEDA[_garganta(e)]
	var libres := de_el.filter(func(v): return not v[0] in _spare_dichas)
	if libres.is_empty():
		libres = de_el.filter(func(v): return v[0] != _spare_dichas.back())
	var v: Array = libres.pick_random()
	var s: AudioStream = _spare.get(v[0])
	if s == null or not voz.decir(s, 3.0, 13.0):
		return false
	_spare_dichas.append(v[0])
	if _spare_dichas.size() > SPARE_SIN_REPETIR:
		_spare_dichas.pop_front()
	_hablado(e, v[1], s)
	return true


## La misma pregunta, a los golpes (27/12/2026): cuatro voces que solo se oyen mientras te está pegando.
func _decir_spare_ataque(e: Node3D, voz: Node3D) -> bool:
	if voz == null:
		return false
	var de_el: Array = Datos.MONEDA_ATAQUE["radiactivo" if e.radiactivo else _garganta(e)]
	var libres := de_el.filter(func(n): return n != _ultimo_ataque)
	var n: int = (de_el if libres.is_empty() else libres).pick_random()
	var s: AudioStream = _spare_ataque.get(n)
	if s == null or not voz.decir(s, SPARE_PEGANDO_DB, 13.0):
		return false
	_ultimo_ataque = n
	_hablado(e, "SPARE CHANGE!" if n == 4 else "Spare change?", s)
	return true


func _garganta(e: Node3D) -> String:
	if e.radiactivo:
		return "gordo"
	var semilla: int = e.semilla_ropa if e.semilla_ropa != 0 else e.semilla_aspecto
	var r: Dictionary = Personajes.receta_infectado(semilla)
	if r.get("cuerpo", "") in ["gorda", "flaca"]:
		return "mujer"
	if r.get("color_pelo", "") in ["#9b8a7a", "#e8e4dc"]:
		return "viejo"
	return "gordo" if r.get("cuerpo", "") == "gordo" else ("flaco" if r.get("cuerpo", "") == "flaco" else ["gordo", "flaco", "viejo"][absi(semilla) % 3])


func _decir(e: Node3D, voz: Node3D, cuando: String) -> bool:
	if voz == null:
		return false
	var total := 0
	var ultima: String = _ultima.get(cuando, "")  # dos veces seguidas lo mismo, no
	for f in Datos.FRASES:
		if f.cuando == cuando and f.id != ultima:
			total += f.peso
	var n := randi() % maxi(total, 1)
	var frase := {}
	for f in Datos.FRASES:
		if f.cuando == cuando and f.id != ultima:
			n -= f.peso
			if n < 0:
				frase = f
				break
	if frase.is_empty():
		return false
	_ultima[cuando] = frase.id
	return _decir_frase(e, voz, frase)


func _decir_frase(e: Node3D, voz: Node3D, frase: Dictionary) -> bool:
	var tono: int = 4 if e.radiactivo else 1 + absi(e.semilla_aspecto if e.semilla_aspecto != 0 else e.get_instance_id()) % 3
	var s: AudioStream = load("res://assets/audio/limosna/%s_%d.ogg" % [frase.id, tono])
	if s == null or not voz.decir(s, 3.0, 13.0):
		return false
	Red.extra.limosna.frase(e, frase)
	_hablado(e, frase.texto, s)
	return true


## Ya habló: a callar un rato (él y todos) y la letra chica encima.
func _hablado(e: Node3D, texto: String, s: AudioStream) -> void:
	_callados = maxf(_callados, randf_range(ENTRE_FRASES[0], ENTRE_FRASES[1]))
	_hablo[e.get_instance_id()] = _reloj
	if _hablo.size() > 60:
		_hablo.clear()
	_escribir(e, texto, maxf(s.get_length() + 0.7, 1.8))


func _voz_de(e: Node) -> Node3D:
	for h in e.get_children():
		if h.has_method("decir"):
			return h
	return null


## Letra chica sobre la cabeza, breve. Son tres y se reutilizan.
func _escribir(e: Node3D, texto: String, dura: float) -> void:
	var i := _duenos.find(e)
	if i < 0:
		i = 0
		for k in 3:
			if not _letras[k].visible:
				i = k
				break
	var l := _letras[i]
	_duenos[i] = e
	l.text = texto
	l.visible = true
	l.modulate.a = 0.0
	l.outline_modulate.a = 0.0
	if l.has_meta("t") and l.get_meta("t").is_valid():
		l.get_meta("t").kill()
	var t := l.create_tween()
	t.tween_method(_opaca.bind(l), 0.0, 1.0, 0.15)
	t.tween_interval(dura)
	t.tween_method(_opaca.bind(l), 1.0, 0.0, 0.4)
	t.tween_callback(func(): l.visible = false)
	l.set_meta("t", t)
	_seguir_letras()


func _opaca(a: float, l: Label3D) -> void:
	l.modulate.a = a
	l.outline_modulate.a = a * 0.85


func _seguir_letras() -> void:
	for i in _letras.size():
		var l := _letras[i]
		if not l.visible:
			continue
		var e = _duenos[i]
		if not is_instance_valid(e) or e.muriendo:
			l.visible = false
			continue
		l.global_position = e.cabeza.global_position + Vector3(0, 0.42, 0)


# ---------------------------------------------------------------- monedas

func _puede_tirar() -> bool:
	return not (mundo.coche_actual or mundo.bici_actual or mundo.supervivencia.esta_muerto or mundo.movil.abierto \
		or mundo.construccion.activo or mundo.ventana_inventario.abierta or mundo.subir_bajar.ocupado or get_tree().paused)


func _lanzar() -> void:
	var j: Node3D = mundo.jugador
	var frente := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	Red.extra.limosna.tirada(lanzar_desde(j.global_position + Vector3(0, 1.35, 0) + frente * 0.45, frente * 5.6 + Vector3(0, 3.0, 0)))
	if mundo.modulo("planta"):
		mundo.modulo("planta").moneda_dada()  # (MS-10) para el resumen de la victoria


func lanzar_desde(pos: Vector3, velocidad: Vector3) -> Node3D:
	var m := Node3D.new()
	m.set_script(Moneda)
	m.velocidad = velocidad
	add_child(m)
	m.global_position = pos
	m.cayo.connect(_cayo.bind(m))
	_monedas.append(m)
	return m


func _cayo(m: Node3D) -> void:
	if Red.activa() and not Red.es_anfitrion():
		return
	mundo.energia_mundo.ruido(m.global_position, LA_OYEN + 1.0)
	var van := get_tree().get_nodes_in_group("enemigos").filter(func(e):
		return not e.remoto and not e.muriendo and e.encargo == null and not e.estado in ["trepado", "caido", "romper", "esconderse", "escondido", "falso_muerto", "abrazo", "pierna", "ladron"] \
			and absf(e.global_position.y - m.global_position.y) < 2.0 and e.global_position.distance_to(m.global_position) < LA_OYEN)
	van.sort_custom(func(a, b): return a.global_position.distance_squared_to(m.global_position) < b.global_position.distance_squared_to(m.global_position))
	for e in van.slice(0, MAXIMOS):
		_tareas[e] = {"moneda": m, "fase": "va", "t": 0.0, "salud": e.salud, "antes": e.estado, "empuja": randf_range(0.5, 1.4)}
		e.encargo = self
		e.estado = "investigar"
		e._ir_a(m.global_position, true)
	if not van.is_empty() and _callados < 4.0:
		_decir(van[0], _voz_de(van[0]), "pelea")


func _seguir_moneda(m: Node3D, delta: float) -> void:
	if not m.parada:
		return
	if Red.es_cliente():   # lo que pasa con ella lo dice el anfitrión
		if m.edad > 45.0:
			_monedas.erase(m)
			m.queue_free()
		return
	var gente := _gente_de(m)
	if gente.is_empty():
		if m.edad > 2.5:  # no vino nadie: queda en el suelo para quien la quiera
			_monedas.erase(m)
			_dejar_moneda(m.global_position, 1)
			Red.extra.limosna.acaba(m, false)
			m.queue_free()
		return
	if m.pelea < 0.0:
		return
	m.pelea -= delta
	if m.pelea > 0.0:
		return
	# El más cercano se la queda; los demás lo miran con rencor
	var gana: Node3D = null
	for e in gente:
		if gana == null or e.global_position.distance_squared_to(m.global_position) < gana.global_position.distance_squared_to(m.global_position):
			gana = e
	gana.set_meta("monedas", gana.get_meta("monedas", 0) + 1)
	m.tintinear(-4.0)
	for e in gente:
		var d: Dictionary = _tareas[e]
		d.fase = "mira" if e == gana else "envidia"
		d.t = 0.0
		d.gana = gana
	_monedas.erase(m)
	Red.extra.limosna.acaba(m, true)
	m.visible = false
	get_tree().create_timer(1.5).timeout.connect(m.queue_free)  # que acabe de tintinear
	if gente.size() > 1:
		_decir(gana, _voz_de(gana), "pelea")


func _gente_de(m: Node3D) -> Array:
	var gente := []
	for e in _tareas.keys():
		if not is_instance_valid(e) or e.muriendo:
			_tareas.erase(e)
		elif _tareas[e].moneda == m and _tareas[e].fase in ["va", "pelea"]:
			gente.append(e)
	return gente


func _soltar(e: Node3D) -> void:
	var d: Dictionary = _tareas.get(e, {})
	_tareas.erase(e)
	e.encargo = null
	if e.estado != "investigar":
		return
	if d.get("antes", "") == "horda" and mundo.refugio != null:
		e.ir_al_refugio(mundo.refugio)
		return
	e.estado = "deambular"
	e.sospecha = 0.0
	e.pausa = randf_range(0.5, 2.0)


## Un infectado con encargo pregunta qué hace en este paso. true = ya se movió, no pienses por tu cuenta.
func lleva(e: CharacterBody3D, delta: float) -> bool:
	if e == _recaudador:
		return _lleva_recaudador(delta)
	var d: Dictionary = _tareas.get(e, {})
	if d.is_empty():
		e.encargo = null
		return false
	if e.salud < d.salud - 0.5 or e.estado != "investigar":  # le pegaste: se acuerda de ti
		_tareas.erase(e)
		e.encargo = null
		return false
	d.t += delta
	if d.fase in ["mira", "envidia"]:
		if d.t > (3.2 if d.fase == "mira" else 2.6):
			_soltar(e)
			return false
		if d.fase == "envidia" and is_instance_valid(d.gana):
			e._mirar_hacia(d.gana.global_position - e.global_position, delta, 5.0)
		e._moverse(0.0, delta)
		e._animar(delta)
		if d.fase == "mira":  # se mira la mano: es suya. O sea, de todos.
			e.hombros[1].rotation.x = 0.75
			e.codos[1].rotation.x = 1.1
			e.cabeza.rotation.x = -0.45
		return true
	var m = d.moneda
	if not is_instance_valid(m):
		_soltar(e)
		return false
	var hacia: Vector3 = m.global_position - e.global_position
	hacia.y = 0.0
	var lejos := hacia.length()
	if d.fase == "va" or lejos > 1.7:
		if d.t > 11.0:
			_soltar(e)
			return false
		if lejos < (1.6 if m.pelea > 0.0 else 0.95):  # si ya hay pelea, se suma desde el borde
			d.fase = "pelea"
			if m.pelea < 0.0:
				m.pelea = randf_range(7.0, 10.0) if _gente_de(m).size() > 1 else 4.0
		else:
			d.fase = "va"
			if e.espera_ruta <= 0.0:
				e._ir_a(m.global_position)
			e._moverse(maxf(2.3, e.velocidad_perseguir), delta)
			e._animar(delta)
			return true
	e._moverse(0.0, delta)
	e._animar(delta)
	d.empuja -= delta
	if d.empuja > 0.0:
		e._mirar_hacia(hacia, delta, 5.0)
		e.cabeza.rotation.x = -0.55  # la vista clavada en el suelo
	else:
		_empujar(e, m)
		d.empuja = randf_range(0.9, 2.0)
	return true


## Empujón al que tenga más a mano. Se hacen daño, pero poco: mañana hay otra cola.
func _empujar(e: CharacterBody3D, m: Node3D) -> void:
	var otro: CharacterBody3D = null
	var cerca := 1.9
	for o in _gente_de(m):
		var lejos: float = o.global_position.distance_to(e.global_position)
		if o != e and lejos < cerca:
			otro = o
			cerca = lejos
	if otro == null:
		return
	var dir := (otro.global_position - e.global_position)
	dir.y = 0.0
	dir = dir.normalized()
	e.mirando = atan2(-dir.x, -dir.z)
	e.modelo.rotation.y = e.mirando
	e.espera_golpe = e.ESPERA_GOLPE  # así _animar deja los brazos a este gesto
	var t := e.create_tween().set_parallel(true)
	for h in e.hombros:
		t.tween_property(h, "rotation:x", 1.5, 0.12)
	t.chain().tween_interval(0.12)
	for h in e.hombros:
		t.chain().tween_property(h, "rotation:x", 0.7, 0.3)
	otro.velocity += dir * 4.5
	if otro.salud > 12.0:
		otro.salud -= 4.0
		_tareas[otro].salud = otro.salud
	if _callados_golpe <= 0.0 and randf() < 0.6:
		_callados_golpe = randf_range(2.5, 4.5)
		_decir(e, _voz_de(e), "pelea")


## (enemigo_3d.gd) Acaba de morir uno: a veces llevaba algo suelto.
func al_morir(e: Node3D) -> void:
	if e.remoto or not Fisica.on("limosna"):
		return
	_tareas.erase(e)
	if e == _recaudador:
		_muere_recaudador()
		return
	var n: int = e.get_meta("monedas", 0)
	var suerte := randf()
	if suerte < 0.05:
		n += 3
	elif suerte < 0.28:
		n += 1
	if mundo.modulo("botin") and mundo.modulo("botin").activo():
		e.set_meta("bolsillo", n)  # no se le caen: las lleva encima
		return
	if n > 0:
		var p: Vector3 = e.global_position + Vector3(randf_range(-0.7, 0.7), 0, randf_range(-0.7, 0.7))
		Reparto.encargar(_dejar_moneda.bind(p, n), Reparto.NORMAL)


# ---------------------------------------------------------------- el recaudador

func _turno_recaudador(delta: float) -> void:
	if is_instance_valid(_recaudador):
		_vigilar_recaudador(delta)
		return
	_t_recaudador -= delta
	if _t_recaudador > 0.0:
		return
	_t_recaudador = 20.0  # si ahora no se puede, prueba en un rato
	if Red.activa() and Red.extra.limosna.le_toca_a_otro():
		return
	if mundo.coche_actual or mundo.bici_actual or mundo.en_patio() or mundo.supervivencia.esta_muerto or mundo.get("intro_activa") \
			or SonidoVivo.bajo_techo(mundo.jugador.global_position) or _gravable() < 6:
		return
	aparecer_recaudador()


## Sale lejos y por la espalda, nunca dentro de una pared.
func aparecer_recaudador(a_quien: Node3D = null) -> bool:
	var j: Node3D = a_quien if a_quien else mundo.jugador
	for i in 26:
		var abre := minf(1.3 + maxf(i - 8, 0) * 0.13, PI)  # si por la espalda no hay sitio, mira más alrededor
		var a: float = (j.mirando if j == mundo.jugador else j._mirando) + randf_range(-abre, abre)
		var p := j.global_position + Vector3(sin(a), 0, cos(a)) * randf_range(20.0, 27.0)
		var casilla := Vector2i(floori(p.x), floori(p.z))
		if mundo.rejilla.is_in_boundsv(casilla):
			if mundo.rejilla.is_point_solid(casilla) or mundo.ruta(p, j.global_position).is_empty():
				continue
		elif mundo.mundo_grande and mundo.mundo_grande._reservado(p.x, p.z):
			continue
		p.y = MundoVivo.altura(p)
		var e := CharacterBody3D.new()
		e.set_script(load("res://scripts/3d/enemigo_3d.gd"))
		e.semilla_aspecto = Recaudador.SEMILLA
		e.position = p
		e.mundo = mundo
		e.jugador = j
		e.set_meta("de_zona", true)  # no se guarda con la partida
		mundo.add_child(e)
		e.velocidad_perseguir = 3.0
		e.salud = 130.0
		e.encargo = self
		_recaudador = e
		_deudor = j
		_huye = false
		_t_huye = 0.0
		_perseguir()
		return true
	return false


func _perseguir() -> void:
	_recaudador.estado = "perseguir"
	_recaudador.sospecha = 100.0
	_recaudador.tiempo_sin_ver = 0.0
	_recaudador._ir_a(_recaudador.jugador.global_position, true)


func _vigilar_recaudador(delta: float) -> void:
	if not is_instance_valid(_deudor):
		_deudor = mundo.jugador
	var lejos := _recaudador.global_position.distance_to(_deudor.global_position)
	_t_huye += delta
	if _huye:
		if lejos > 60.0 or (_t_huye > 40.0 and lejos > 30.0):
			var aviso := "The inspector got away. Your things have been filed. He will be back with them."
			if Red.activa():
				Red.extra.limosna.avisar(_deudor, aviso, 4.5)
			else:  # (solo, Red.mundo no existe)
				mundo.mostrar_mensaje(aviso, 4.5)
			_recaudador.queue_free()
			_recaudador = null
			_t_recaudador = randf_range(OTRAS_VECES[0], OTRAS_VECES[1]) * 0.6
	elif lejos > 70.0 or _t_huye > 150.0:
		_recaudador.queue_free()  # se cansó de buscarte
		_recaudador = null
		_t_recaudador = randf_range(OTRAS_VECES[0], OTRAS_VECES[1])
	elif _recaudador.estado in ["deambular", "investigar", "acechar"]:
		_perseguir()  # no se olvida de una deuda


func _lleva_recaudador(delta: float) -> bool:
	if not _huye:
		return false
	var e := _recaudador
	if e.estado != "investigar":
		e.estado = "investigar"  # ni a golpes se da vuelta: solo corre
	if e.espera_ruta <= 0.0 or e._llego():
		var afuera: Vector3 = e.global_position - (_deudor if is_instance_valid(_deudor) else mundo.jugador).global_position
		afuera.y = 0.0
		afuera = afuera.normalized().rotated(Vector3.UP, randf_range(-0.5, 0.5))
		e._ir_a(e.global_position + afuera * 14.0, true)
	e._moverse(3.5, delta)
	e._animar(delta)
	return true


## (enemigo_3d.gd) Va a pegar. true = en vez de pegar, cobra.
func golpea(e: Node3D) -> bool:
	if e != _recaudador:
		return false
	if _huye:
		return true
	_deudor = e.jugador
	if _deudor == mundo.jugador:
		_cobrar()
	else:
		Red.extra.limosna.cobrar_a(_deudor)
	_escapa()
	return true


func _gravable() -> int:
	var n := 0
	for nombre in mundo.mochila.contenido:
		if not nombre in NO_COBRA:
			n += mundo.mochila.sueltos(nombre)
	return n


func _cobrar() -> void:
	guardar_botin(quitar_parte())


func guardar_botin(quitado: Dictionary) -> void:
	for tipo in quitado:
		_botin[tipo] = _botin.get(tipo, 0) + quitado[tipo]


## Te quita el 40 % de lo que llevas y te lo cuenta. Devuelve qué fue: {tipo: cuántos}.
func quitar_parte() -> Dictionary:
	var cobrado := {}
	var bolsa: Array[String] = []
	for nombre in mundo.mochila.contenido:
		if not nombre in NO_COBRA:
			for i in mundo.mochila.sueltos(nombre):  # (lo puesto no se cobra)
				bolsa.append(nombre)
	bolsa.shuffle()
	var quitado := {}
	for nombre in bolsa.slice(0, ceili(bolsa.size() * PARTE)):
		quitado[nombre] = quitado.get(nombre, 0) + 1
	var lista: Array[String] = []
	for nombre in quitado:
		var tipo: String = mundo.mochila.tipo_de(nombre)
		var n: int = mundo.mochila.quitar(nombre, quitado[nombre])
		if n > 0:
			cobrado[tipo] = cobrado.get(tipo, 0) + n
			lista.append("%s x%d" % [nombre, n])
	if lista.size() > 5:
		lista = lista.slice(0, 5) + (["and more"] as Array[String])
	mundo.mostrar_mensaje("Productivity tax: 40%. " + (", ".join(lista) if not lista.is_empty() else "You had nothing. That is also taxed."), 6.0)
	return cobrado


func _escapa() -> void:
	_huye = true
	_t_huye = 0.0
	_recaudador.estado = "investigar"
	_recaudador.espera_ruta = 0.0
	for f in Datos.FRASES:
		if f.cuando == "impuesto" and (f.id == "tax" or randf() < 0.3):
			_decir_frase(_recaudador, _voz_de(_recaudador), f)
			break


func _muere_recaudador() -> void:
	var dentro := _botin.duplicate()
	dentro["moneda"] = dentro.get("moneda", 0) + randi_range(4, 8)  # lo que ya les cobró a otros
	_botin.clear()
	var p := _recaudador.global_position + Vector3(0.7, 0, 0.3)
	p.y = MundoVivo.altura(p)
	var mano: Node3D = _recaudador.find_child("Maletin", true, false)
	if mano:
		mano.visible = false
	_poner_maletin(p, dentro)
	mundo.mostrar_mensaje("The inspector has been audited.", 3.0)
	Red.extra.limosna.auditado()
	_recaudador = null
	_t_recaudador = randf_range(OTRAS_VECES[0], OTRAS_VECES[1])


func _poner_maletin(p: Vector3, dentro: Dictionary) -> Node3D:
	var m := Node3D.new()
	m.set_script(Maletin)
	m.contenido = dentro.duplicate()
	m.position = p
	m.rotation.y = randf() * TAU
	add_child(m)
	_maletines.append(m)
	_n_maletin += 1
	m.numero = _n_maletin
	var n := _n_maletin
	m.tree_exited.connect(func():
		_maletines.erase(m)
		Red.extra.limosna.sin_maletin(n))
	Red.extra.limosna.hay_maletin(m)
	return m
