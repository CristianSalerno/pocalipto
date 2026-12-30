extends Node
## LA COLA (MS-05): los infectados siguen esperando delante de una tienda cerrada, en fila y sin quejarse.
## También forman fila detrás de ti un rato si les enseñas un talón de racionamiento.
## Se cuelga de `encargo` en enemigo_3d.gd (el mismo gancho que usa la limosna).

const PASO := 1.25  # metros entre uno y otro
const MOLESTA := 4.2  # si te acercas más, te miran
const PACIENCIA := 3.0  # segundos mirándote antes de dejar la cola
const DURA_TALON := 24.0
const FRASES := ["Is this the end of the line?", "They said Tuesday.", "No cutting.", "What are they giving?", "I was here before you.", "One per person.",
	"I have been next since spring.", "Hold my place.", "It opens after lunch.", "They are out. We wait."]
const FRASES_TALON := ["A ration card!", "That one has the stamp.", "Everyone behind the card.", "Is it soup? It must be soup."]
const FRASES_FIN := ["The card has expired.", "There is no soup.", "Back of the line is over."]

var modulo: Node3D
var sitios := {}  # infectado -> {"clave", "puesto", "salud", "t", "mira"}
var colas := {}  # clave -> {"p": Vector3, "dir": Vector3, "n": int, "frente": Vector3}
var rastro: Array[Vector3] = []  # por dónde ha pasado el jugador (para la fila del talón)
var talon := 0.0
var _espera := 0.0
var _frase := 4.0


static func libre(e: Node) -> bool:
	return is_instance_valid(e) and not e.is_queued_for_deletion() and not e.remoto and not e.muriendo and e.encargo == null and not e.estado in ["trepado", "caido", "romper", "esconderse", "escondido", "falso_muerto", "abrazo", "pierna", "ladron"]


func _manda() -> bool:
	return not Red.activa() or Red.es_anfitrion()


## Hace la cola de una puerta. La primera vez crea a los que esperan; después recoge a los que andaban cerca.
func formar(clave: String, principio: Vector3, dir: Vector3, frente: Vector3, cuantos: int, nueva: bool) -> void:
	if not _manda():
		return
	colas[clave] = {"p": principio, "dir": dir, "frente": frente, "n": cuantos}
	if nueva:
		for i in cuantos:
			Reparto.encargar(_crear.bind(clave, i))
	else:
		var puesto := 0
		for e in get_tree().get_nodes_in_group("enemigos"):
			if puesto < cuantos and libre(e) and e.estado in ["deambular", "investigar"] and e.global_position.distance_to(principio + dir * cuantos * PASO * 0.5) < cuantos * PASO * 0.5 + 3.0:
				_meter(e, clave, puesto)
				puesto += 1


func _crear(clave: String, i: int) -> void:
	if not colas.has(clave):
		return
	var c: Dictionary = colas[clave]
	var e: CharacterBody3D = modulo.mundo.crear_enemigo(c.p + c.dir * PASO * i + Vector3(randf_range(-0.12, 0.12), 0.05, randf_range(-0.12, 0.12)))
	e.rotation.y = atan2(c.dir.x, c.dir.z)
	_meter(e, clave, i)


func _meter(e: CharacterBody3D, clave: String, puesto: int) -> void:
	sitios[e] = {"clave": clave, "puesto": puesto, "salud": e.salud, "t": randf() * 6.0, "mira": 0.0}
	e.encargo = self
	e.estado = "deambular"
	e.ruta = []


func soltar_cola(clave: String, hacia := Vector3.INF) -> void:
	for e in sitios.keys():
		if is_instance_valid(e) and sitios[e]["clave"] == clave:
			_soltar(e)
			if hacia != Vector3.INF:
				e.oir_grunido(hacia, randf_range(0.2, 2.5))
	colas.erase(clave)


func _soltar(e) -> void:
	sitios.erase(e)
	if is_instance_valid(e) and e.encargo == self:
		e.encargo = null
		e.estado = "deambular"


func esperando(clave: String) -> int:
	return sitios.values().filter(func(d): return d["clave"] == clave).size()


## Enseñas el talón: los de alrededor se ponen a la cola detrás de ti. Devuelve cuántos.
func mostrar_talon() -> int:
	if not _manda():
		return 0
	var j: Vector3 = modulo.mundo.jugador.global_position
	var gente := get_tree().get_nodes_in_group("enemigos").filter(func(e): return (libre(e) or sitios.has(e)) and e.global_position.distance_to(j) < 13.0)
	gente.sort_custom(func(a, b): return a.global_position.distance_to(j) < b.global_position.distance_to(j))
	if gente.is_empty():
		return 0
	talon = DURA_TALON
	rastro.clear()
	var atras := Vector3(sin(modulo.mundo.jugador.mirando), 0, cos(modulo.mundo.jugador.mirando))
	for i in 24:
		rastro.append(j + atras * 0.5 * i)
	for i in gente.size():
		_meter(gente[i], "talon", i)
	_decir(gente[0], FRASES_TALON)
	return gente.size()


func _decir(e: Node3D, frases: Array) -> void:
	modulo.letrero_sobre(e, frases[randi() % frases.size()])


func _process(delta: float) -> void:
	if modulo == null or modulo.mundo.jugador == null:
		return
	var j: Vector3 = modulo.mundo.jugador.global_position
	if talon > 0.0:
		talon -= delta
		if rastro.is_empty() or rastro[0].distance_to(j) > 0.5:
			rastro.push_front(j)
			if rastro.size() > 60:
				rastro.pop_back()
		if talon <= 0.0:
			var primero := true
			for e in sitios.keys():
				if is_instance_valid(e) and sitios[e]["clave"] == "talon":
					if primero:
						_decir(e, FRASES_FIN)
						primero = false
					_soltar(e)
					e._empezar_persecucion()
			modulo.mundo.mostrar_mensaje("They read the small print. Your ration card expired.", 3.0)
	_espera -= delta
	if _espera > 0.0:
		return
	_espera = 0.5
	_frase -= 0.5
	for e in sitios.keys():
		if not is_instance_valid(e) or e.is_queued_for_deletion() or e.muriendo:
			sitios.erase(e)
	# el hueco que deja uno lo ocupa el siguiente
	for clave in colas:
		var fila := sitios.keys().filter(func(e): return sitios[e]["clave"] == clave)
		fila.sort_custom(func(a, b): return sitios[a]["puesto"] < sitios[b]["puesto"])
		for i in fila.size():
			sitios[fila[i]]["puesto"] = i
	if _frase <= 0.0 and not sitios.is_empty():
		_frase = randf_range(6.0, 13.0)
		var cerca := sitios.keys().filter(func(e): return e.global_position.distance_to(j) < 14.0)
		if not cerca.is_empty() and talon <= 0.0:
			_decir(cerca[randi() % cerca.size()], FRASES)


# ---------------------------------------------------------------- lo que pregunta enemigo_3d.gd

func lleva(e: CharacterBody3D, delta: float) -> bool:
	var d: Dictionary = sitios.get(e, {})
	if d.is_empty() or not Fisica.on("tiendas"):
		sitios.erase(e)
		e.encargo = null
		return false
	if e.salud < d.salud - 0.5:  # le pegaste a uno: se acabó la paciencia de todos
		var clave: String = d.clave
		for otro in sitios.keys():
			if is_instance_valid(otro) and sitios[otro]["clave"] == clave:
				_soltar(otro)
				otro._empezar_persecucion()
		if clave == "talon":
			talon = 0.0
		return false
	d.t += delta
	var jug: CharacterBody3D = e.jugador
	var meta: Vector3
	var mira: Vector3
	if d.clave == "talon":
		meta = rastro[mini(3 + d.puesto * 3, rastro.size() - 1)]
		mira = rastro[mini(maxi(1 + d.puesto * 3, 0), rastro.size() - 1)]
	else:
		var c: Dictionary = colas.get(d.clave, {})
		if c.is_empty():
			_soltar(e)
			return false
		meta = c.p + c.dir * PASO * d.puesto
		mira = c.frente if d.puesto == 0 else meta - c.dir * 3.0
		# Te cuelas: primero te miran; si insistes, van a por ti
		var lejos: float = e.global_position.distance_to(jug.global_position)
		if lejos < MOLESTA and not modulo.mundo.supervivencia.esta_muerto and jug.modo != "agachado":
			mira = jug.global_position
			d.mira += delta * (2.0 if lejos < 2.0 else 1.0)
			if d.mira > 0.6 and d.mira - delta * 2.0 <= 0.6:
				modulo.letrero_sobre(e, "No cutting.")
			if d.mira > PACIENCIA:
				_soltar(e)
				e._empezar_persecucion()
				return false
		else:
			d.mira = maxf(0.0, d.mira - delta * 0.4)
	var hacia := meta - e.global_position
	hacia.y = 0.0
	if hacia.length() > (0.35 if d.get("quieto", false) == false else 0.8):
		d["quieto"] = false
		if e.espera_ruta <= 0.0 or e.ruta.is_empty():
			e._ir_a(meta)
			if e.ruta.is_empty():
				e.ruta = [meta]
		e._moverse(2.6 if d.clave == "talon" else 1.1, delta)
		e._animar(delta)
		return true
	d["quieto"] = true
	e.ruta = []
	e._moverse(0.0, delta)
	var dir := mira - e.global_position
	dir.y = 0.0
	if dir.length() > 0.2:
		e._mirar_hacia(dir.normalized(), delta, 3.0)
	e._animar(delta)
	# Cada uno espera a su manera: se balancea, se asoma, el primero llama a la persiana
	var s: float = d.t + d.puesto * 1.7
	e.cabeza.rotation.z = 0.16 * sin(s * 0.7)
	e.cabeza.rotation.y = 0.45 * maxf(0.0, sin(s * 0.33 + d.puesto) - 0.55) * (1.0 if d.puesto % 2 == 0 else -1.0)
	if d.clave != "talon" and d.puesto == 0:
		var ciclo := fmod(d.t, 9.0)
		if ciclo < 1.2:
			e.hombros[1].rotation.x = 1.25 + 0.25 * sin(ciclo * 16.0)
			if ciclo - delta < 0.0 or (ciclo > 0.45 and ciclo - delta <= 0.45):
				modulo.sonar_golpe("chapa", e.global_position + Vector3.UP, 0.35, 0.9)
	elif d.puesto % 3 == 1:
		e.hombros[0].rotation.x = 0.55
		e.codos[0].rotation.x = 1.3
	return true


func golpea(_e: CharacterBody3D) -> bool:
	return true  # en la cola no se pega


func apagar() -> void:
	talon = 0.0
	for e in sitios.keys():
		_soltar(e)
