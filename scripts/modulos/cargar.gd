extends Node3D
## MÓDULO CARGAR (CG-01): levantar a alguien, llevarlo al hombro como un soldado a un herido, y bajarlo (toque corto de Q; mantenerla abre la rueda de acciones).
## Sirve con heridos, aliados, cualquier superviviente (raptar), gente de los grupos rivales e infectados.
## Lo que te pase depende de quién lleves: el que va tranquilo no hace nada; el que no quiere ir te pega en la espalda.
## Interruptor "cargar" del menú F2. En compañía decide el anfitrión: scripts/red/red_cargar.gd.
## El personaje cargado tiene `cargado_por` puesto: mientras tanto no piensa ni se mueve, y aquí se le coloca el cuerpo.

const ALCANCE := 1.7  # m
const SUBIR := 0.55  # s que tarda en llegar al hombro
const BAJAR := 0.45
const PESO := {"vel": 0.74, "correr": 0.62, "ruido": 1.25}
const PIENSA_CADA := 3.5  # s: cada cuánto decide el cargado si se resiste
const DANO := {"superviviente": 6.0, "rival": 8.0, "infectado": 7.0}
const MANTENER_MANDO := 0.45  # s con L3 apretado (un toque suelto sigue recargando)
const PARTES := ["tronco", "pecho", "cabeza", "hombro_izq", "hombro_der", "codo_izq", "codo_der",
		"muslo_izq", "muslo_der", "rodilla_izq", "rodilla_der"]
const FRASES := {
	"herido": ["Leave me, comrade... no, wait. Don't.", "Is it bad? Don't tell me.", "Mind the leg. The other leg."],
	"aliado": ["I can walk, you know.", "Finally, free public transport.", "Tell no one about this, comrade."],
	"quieto": ["Where are we going?", "Is this about the quota?", "I have a bad back. So do you, now."],
	"pelea": ["Put me down!", "Kidnapper! Help!", "I'll report you to the committee!"],
}

var mundo: Node3D
var llevados := {}  # jugador -> ficha {clave, pelea, nodo, t, ...}
var _bajando: Array = []  # fichas de los que están llegando al suelo
var _cerca: Node3D = null
var _busca := 0.0
var _mando := 0.0
var _pedido := 0.0
var _reloj := 0.0


func _ready() -> void:
	process_physics_priority = 100  # después de que todos se hayan animado


# ---------------------------------------------------------------- quién es quién

func _yo() -> int:
	return Red.mi_id() if Red.activa() else 1


func _manda() -> bool:
	return not Red.es_cliente()


func portador(id: int) -> Node3D:
	return mundo.jugador if id == _yo() else Red.extra.remoto(id)


func llevo() -> Node3D:
	var f: Dictionary = llevados.get(_yo(), {})
	return f["nodo"] if not f.is_empty() and is_instance_valid(f["nodo"]) else null


static func clave_de(n: Node3D) -> String:
	return "p:" + n.nombre if n.is_in_group("supervivientes") else "z:%d" % n.red_id


func buscar(clave: String) -> Node3D:
	if clave.begins_with("p:"):
		return Red.extra.gente.persona(clave.substr(2))
	var z: Variant = Red.zombis.get(int(clave.substr(2)))
	return z if is_instance_valid(z) else null


static func _rig_de(n: Node3D) -> Dictionary:
	var r: Variant = n.get("rig")
	return r if r is Dictionary else n.get("_rig")


func se_puede(n: Node3D) -> bool:
	if not is_instance_valid(n) or n.is_queued_for_deletion() or n.cargado_por != null or _rig_de(n).is_empty():
		return false
	if n.is_in_group("supervivientes"):
		return not n.muerto and n.ocupado_con == 0
	return n.is_in_group("enemigos") and not n.muriendo and not n.estado in ["trepado", "caido", "retirada"]


## ¿Este jugador puede llevar a alguien ahora?
func _libre(j: Node3D) -> bool:
	return j.is_inside_tree() and not mundo.supervivencia.esta_muerto and mundo.coche_actual == null and mundo.bici_actual == null \
			and j.trepando == null and j.tiempo_rodando <= 0.0 and j.tiempo_saltando <= 0.0 and j.en_agua < 0.7


func _el_mas_cercano() -> Node3D:
	var j: Node3D = mundo.jugador
	var mejor: Node3D = null
	var nota := INF
	var frente := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	for grupo in ["supervivientes", "enemigos"]:
		for n in get_tree().get_nodes_in_group(grupo):
			var d: Vector3 = n.global_position - j.global_position
			if absf(d.y) > 1.2:
				continue
			d.y = 0.0
			var lejos := d.length()
			if lejos > ALCANCE or not se_puede(n):
				continue
			var x := lejos - frente.dot(d.normalized()) * 0.5 - (1.0 if n.get("herido") else 0.0)
			if x < nota:
				nota = x
				mejor = n
	return mejor


# ---------------------------------------------------------------- la tecla

func pistas() -> Array:
	if llevo() != null:
		return [{"accion": "cargar", "texto": "Put down"}]
	if _cerca != null and is_instance_valid(_cerca):
		var quien: String = _cerca.nombre if _cerca.is_in_group("supervivientes") else ("prisoner" if _cerca.is_in_group("rivales") else "infected")
		return [{"accion": "cargar", "texto": "Carry", "detalle": quien, "aprender": "cargar"}]
	return []


## Lo pregunta la rueda de acciones, que comparte la tecla: ¿llevo a alguien, o tengo a alguien al lado?
func hay_a_quien() -> bool:
	return llevo() != null or (_cerca != null and is_instance_valid(_cerca))


func _pulsada(delta: float) -> bool:
	var rueda: Node = mundo.jugador.rueda
	if rueda.quiere_cargar() if rueda != null else Input.is_action_just_pressed("cargar"):
		return true
	var antes := _mando
	_mando = _mando + delta if Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_STICK) else 0.0
	return antes < MANTENER_MANDO and _mando >= MANTENER_MANDO


func _teclas(delta: float) -> void:
	var j: Node3D = mundo.jugador
	var pulsada := _pulsada(delta)
	_pedido -= delta
	if llevados.has(_yo()):
		_cerca = null
		if (pulsada and j.puede_moverse) or not _libre(j):
			soltar()
		return
	_busca -= delta
	if _busca <= 0.0 or pulsada:
		_busca = 0.15
		_cerca = _el_mas_cercano() if Fisica.on("cargar") and j.puede_moverse and _libre(j) else null
	if pulsada and _cerca != null and not mundo.construccion.activo:
		levantar(_cerca)


func levantar(n: Node3D) -> void:
	if not se_puede(n) or llevados.has(_yo()):
		return
	if _manda():
		empezar_a_llevar(_yo(), n)
	elif _pedido <= 0.0:
		_pedido = 0.6
		Red.extra.cargar.pedir_levantar(clave_de(n))


func soltar() -> void:
	if _manda():
		dejar(_yo())
	elif _pedido <= 0.0:
		_pedido = 0.4
		Red.extra.cargar.pedir_soltar()


# ---------------------------------------------------------------- (anfitrión) decidir

func empezar_a_llevar(id: int, n: Node3D) -> void:
	if llevados.has(id) or not se_puede(n) or portador(id) == null:
		return
	if n.is_in_group("supervivientes"):
		if n.estado == "dormir":
			n._levantarse()
		n.trabajo = {}
		if not n.aliado and not n.herido:  # esto es un rapto, y se lo toma como tal
			n.confianza = maxi(-100, n.confianza - (5 if n.caracter == "amable" else 20))
			if n.get("aldea") != null:
				n.aldea.ofendida()  # te llevas a uno: responde toda la aldea
	elif n.is_in_group("rivales") and is_instance_valid(n.territorio) and not n.territorio.hostil and not n.asaltante:
		n.territorio.ponerse_hostil()
	var pelea := _se_resiste(n)
	poner(id, clave_de(n), pelea, n)
	Red.extra.cargar.avisar_poner(id, clave_de(n), pelea)
	_queja(n, pelea)


## ¿Se deja llevar? Los heridos y los aliados sí; los demás, según su carácter y lo que confían en ti.
func _se_resiste(n: Node3D) -> bool:
	if not n.is_in_group("supervivientes"):
		return true
	if n.herido or n.salud <= n.SALUD_HUIR:
		return false  # no tiene fuerzas
	if n.aliado:
		return false
	if n.enfadado or n.caracter == "hostil":
		return true
	return randf() < clampf((0.0 if n.caracter == "amable" else 0.4) - n.confianza / 100.0, 0.0, 0.9)


func _queja(n: Node3D, pelea: bool) -> void:
	if not n.is_in_group("supervivientes"):
		return
	var cual := "pelea" if pelea else ("herido" if n.herido else ("aliado" if n.aliado else "quieto"))
	n.decir(FRASES[cual].pick_random(), 2.5)


func dejar(id: int) -> void:
	if not llevados.has(id):
		return
	var j := portador(id)
	var n: Variant = llevados[id]["nodo"]
	var sitio: Vector3 = _sitio_delante(j) if j != null else (n.global_position if is_instance_valid(n) else Vector3.ZERO)
	quitar(id, sitio)
	Red.extra.cargar.avisar_quitar(id, sitio)


## Muere, o hay que soltarlo ya mismo, sin bajarlo despacio.
func soltar_a(n: Node3D) -> void:
	for id in llevados.keys():
		if llevados[id]["nodo"] == n:
			var sitio := _sitio_delante(n.cargado_por) if is_instance_valid(n.cargado_por) else n.global_position
			quitar(id, sitio, true)
			if _manda():
				Red.extra.cargar.avisar_quitar(id, sitio)
	for f in _bajando.duplicate():
		if f["nodo"] == n:
			_bajando.erase(f)
			_acabar(f)


## Hacia dónde mira quien carga: el jugador lo tiene en `mirando` y el muñeco de otro jugador en `_mirando`.
static func _rumbo(j: Node3D) -> float:
	var r: Variant = j.get("mirando")
	return r if r != null else j.get("_mirando")


## Un sitio con suelo delante de él; si hay una pared o un hueco, a sus pies.
func _sitio_delante(j: Node3D) -> Vector3:
	var pies := j.global_position
	var delante := Vector3(-sin(_rumbo(j)), 0, -cos(_rumbo(j))) * 0.85
	var espacio := get_world_3d().direct_space_state
	var alto := Vector3.UP * 0.9
	var pregunta := PhysicsRayQueryParameters3D.create(pies + alto, pies + alto + delante * 1.45, 1 | 16 | 64)
	if j is CollisionObject3D:
		pregunta.exclude = [j.get_rid()]
	if not espacio.intersect_ray(pregunta).is_empty():
		return pies
	pregunta.from = pies + alto + delante
	pregunta.to = pies + delante + Vector3.DOWN * 0.9
	var suelo := espacio.intersect_ray(pregunta)
	return suelo["position"] if not suelo.is_empty() else pies


func _reaccionar(id: int, f: Dictionary, delta: float) -> void:
	var n: Node3D = f["nodo"]
	f["piensa"] -= delta
	if f["piensa"] <= 0.0:
		f["piensa"] = PIENSA_CADA
		var pelea: bool = f["pelea"] or _se_resiste(n)
		if n.is_in_group("supervivientes"):
			if n.herido or n.salud <= n.SALUD_HUIR:
				pelea = false
			if not n.aliado and not n.herido:
				n.confianza = maxi(-100, n.confianza - 2)  # cuanto más lejos lo llevas, menos gracia le hace
			if pelea != f["pelea"] or randf() < 0.3:
				_queja(n, pelea)
		if pelea != f["pelea"]:
			f["pelea"] = pelea
			Red.extra.cargar.avisar_animo(id, pelea)
	if not f["pelea"] or f["t"] < 1.0:
		return
	f["golpe"] -= delta
	if f["golpe"] > 0.0:
		return
	f["golpe"] = randf_range(1.8, 3.2)
	var infectado := not n.is_in_group("supervivientes") and not n.is_in_group("rivales")
	var dano: float = DANO["infectado" if infectado else ("rival" if n.is_in_group("rivales") else "superviviente")]
	var tipo := "mordida" if infectado else "golpe"
	var radiacion := 8.0 if infectado and n.radiactivo else 0.0
	var j := portador(id)
	var desde := j.global_position + Vector3(sin(_rumbo(j)), 0, cos(_rumbo(j))) * 0.4  # por la espalda
	if id == _yo():
		mundo.jugador_herido(dano, desde, tipo)
		if radiacion > 0.0:
			mundo.supervivencia.sumar("radiacion", radiacion)
	else:
		Red.herir(id, dano, desde, radiacion, tipo)


# ---------------------------------------------------------------- lo que pasa en todos los ordenadores

func poner(id: int, clave: String, pelea: bool, n: Node3D = null) -> void:
	if llevados.has(id):
		quitar(id, Vector3.INF, true)
	llevados[id] = {"clave": clave, "pelea": pelea, "nodo": n, "t": 0.0, "piensa": PIENSA_CADA, "golpe": 1.4, "visto": false, "id": id}
	if id == _yo():
		mundo.jugador.efectos["cargar"] = PESO.duplicate()


func animo(id: int, pelea: bool) -> void:
	if llevados.has(id):
		llevados[id]["pelea"] = pelea


func quitar(id: int, sitio: Vector3, ya := false) -> void:
	if not llevados.has(id):
		return
	var f: Dictionary = llevados[id]
	llevados.erase(id)
	if id == _yo():
		mundo.jugador.efectos.erase("cargar")
	if not is_instance_valid(f["nodo"]) or not f["visto"]:
		return
	var n: Node3D = f["nodo"]
	f["sitio"] = sitio if sitio != Vector3.INF else n.global_position
	f["desde"] = n.modelo.global_transform
	f["t"] = 0.0
	if ya:
		_acabar(f)
	else:
		_bajando.append(f)


func _agarrar(f: Dictionary, j: Node3D) -> void:
	var n: Node3D = f["nodo"]
	f["visto"] = true
	if n.is_in_group("enemigos") and mundo.modulo("astucia"):
		mundo.modulo("astucia").limpiar(n)  # si estaba agarrado a alguien, escondido o robando, lo suelta
	n.cargado_por = j
	f["desde"] = n.modelo.global_transform
	f["escala"] = n.modelo.global_basis.get_scale()
	f["local"] = n.modelo.transform
	f["grupo"] = n.is_in_group("interactuables")
	n.remove_from_group("interactuables")  # si no, la E hablaría siempre con quien llevas encima
	if n.get("etiqueta"):
		n.etiqueta.visible = false
	n.velocity = Vector3.ZERO
	if n.get("ruta") is Array or n.get("ruta") is PackedVector3Array:
		n.ruta.clear()
	if n.get("forma") is CollisionShape3D:
		n.forma.disabled = true
	if _manda():
		n.estado = "cargado"
	var antes := {}
	var rig := _rig_de(n)
	GestosAccion.cortar(rig)  # (rebuscando, arrodillado...) ese movimiento gira la cadera y lo dejaría doblado
	for p in PARTES:
		if rig.get(p) is Node3D:
			antes[p] = rig[p].rotation
	f["antes"] = antes


## Ya está en el suelo: vuelve a pensar por su cuenta.
func _acabar(f: Dictionary) -> void:
	var n: Node3D = f["nodo"]
	if not is_instance_valid(n):
		return
	n.cargado_por = null
	n.global_position = f["sitio"]
	n.velocity = Vector3.ZERO
	var recto: Transform3D = f["local"]
	n.modelo.transform = Transform3D(Basis.from_euler(Vector3(0, n.mirando, 0)).scaled_local(recto.basis.get_scale()), Vector3.ZERO)
	var rig := _rig_de(n)
	for p in f["antes"]:
		if is_instance_valid(rig[p]):
			rig[p].rotation = f["antes"][p]
	if f["grupo"] and not n.get("muerto"):
		n.add_to_group("interactuables")
	if n.get("forma") is CollisionShape3D:
		n.forma.disabled = false
	if not _manda():
		return
	if n.is_in_group("supervivientes"):
		n.al_bajarlo(portador(f["id"]), f["pelea"])
	else:
		n.estado = "deambular"
		n.espera_golpe = 1.4  # se queda un momento mareado


# ---------------------------------------------------------------- cada fotograma

func _physics_process(delta: float) -> void:
	if mundo == null or mundo.get("jugador") == null:
		return
	_reloj += delta
	_teclas(delta)
	for id in llevados.keys():
		var f: Dictionary = llevados[id]
		var j := portador(id)
		if j == null:
			if _manda() or f["visto"]:
				dejar(id) if _manda() else quitar(id, Vector3.INF, true)
			continue
		if not is_instance_valid(f["nodo"]):
			if f["visto"] and _manda():
				dejar(id)
				continue
			f["visto"] = false  # (invitado) aún no tengo su muñeco: ya llegará
			f["nodo"] = buscar(f["clave"])
			if f["nodo"] == null:
				continue
		if not f["visto"]:
			_agarrar(f, j)
		f["t"] = minf(1.0, f["t"] + delta / SUBIR)
		_colocar(f, j)
		if _manda():
			_reaccionar(id, f, delta)
	for f in _bajando.duplicate():
		f["t"] = minf(1.0, f["t"] + delta / BAJAR)
		if not is_instance_valid(f["nodo"]):
			_bajando.erase(f)
			continue
		_posar_bajando(f)
		if f["t"] >= 1.0:
			_bajando.erase(f)
			_acabar(f)


func _colocar(f: Dictionary, j: Node3D) -> void:
	var n: Node3D = f["nodo"]
	var k := smoothstep(0.0, 1.0, f["t"])
	n.global_position = j.global_position
	n.mirando = _rumbo(j)
	_posar_cargado(f, k)
	var jr: Dictionary = j.get("rig") if j.get("rig") is Dictionary else j.get("_rig")
	posar_portador(jr, k)
	var hombro: Vector3 = jr["hombro_izq"].global_position
	var b := Basis(Vector3.UP, _rumbo(j))
	var meta := _al_hombro(n, b, hombro, f["escala"])
	var t: Transform3D = f["desde"].interpolate_with(meta, k)
	t.origin.y += sin(k * PI) * 0.15
	n.modelo.global_transform = t


## La barriga sobre el hombro izquierdo, las piernas por delante y la cabeza colgando por la espalda.
static func _al_hombro(n: Node3D, b: Basis, hombro: Vector3, escala: Vector3) -> Transform3D:
	var giro := b * Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP) * Basis(Vector3.RIGHT, -0.12)
	var base := giro.scaled_local(escala)
	var cadera: Vector3 = n.modelo.global_transform.affine_inverse() * (_rig_de(n)["cadera"] as Node3D).global_position
	# Hacia afuera y bajo: si la cadera queda pegada al cuello, tapa la cara del que carga
	var apoyo := hombro + b * Vector3(-0.15, 0.13, 0.02)
	return Transform3D(base, apoyo - base * cadera)


func _posar_cargado(f: Dictionary, k: float) -> void:
	var rig := _rig_de(f["nodo"])
	var pelea := 1.0 if f["pelea"] else 0.0
	var r: float = _reloj
	var meta := {
		"tronco": Vector3(-0.75, 0, sin(r * 5.0) * 0.12 * pelea), "pecho": Vector3(-0.2, 0, 0), "cabeza": Vector3(-0.15 + 0.4 * pelea, 0, 0),
	}
	var i := 0
	for lado in ["izq", "der"]:
		var fase := i * PI
		meta["hombro_" + lado] = Vector3(2.35 + sin(r * 2.1 + fase) * 0.05 + sin(r * 9.0 + fase) * 0.65 * pelea, 0, 0)
		meta["codo_" + lado] = Vector3(0.2 + (0.7 + sin(r * 9.0 + fase + 0.6) * 0.5) * pelea, 0, 0)
		meta["muslo_" + lado] = Vector3(1.35 + sin(r * 7.0 + fase) * 0.4 * pelea, 0, 0)
		meta["rodilla_" + lado] = Vector3(-0.35 - (0.5 + sin(r * 7.0 + fase + 0.8) * 0.45) * pelea, 0, 0)
		i += 1
	for p in f["antes"]:
		if is_instance_valid(rig[p]):
			rig[p].rotation = (f["antes"][p] as Vector3).lerp(meta[p], k)


## El que carga: el brazo izquierdo abraza las piernas; el derecho queda libre (para la pistola).
static func posar_portador(rig: Dictionary, k: float) -> void:
	var h: Node3D = rig["hombro_izq"]
	var c: Node3D = rig["codo_izq"]
	# El brazo va adelante y girado sobre sí mismo: así el antebrazo cruza por delante de las piernas
	var abrazo := (Basis(Vector3.RIGHT, 0.75) * Basis(Vector3.UP, 0.75)).get_euler()
	h.rotation = h.rotation.lerp(abrazo, k)
	c.rotation = c.rotation.lerp(Vector3(1.0, 0.0, 0.0), k)


func _posar_bajando(f: Dictionary) -> void:
	var n: Node3D = f["nodo"]
	var k := smoothstep(0.0, 1.0, f["t"])
	var rig := _rig_de(n)
	for p in f["antes"]:
		if is_instance_valid(rig[p]):
			rig[p].rotation = rig[p].rotation.lerp(f["antes"][p], k)
	var meta := Transform3D(Basis(Vector3.UP, n.mirando).scaled_local(f["escala"]), f["sitio"])
	if n.get("herido"):
		meta = Transform3D(Basis.from_euler(Vector3(PI / 2.0, n.mirando, 0)).scaled_local(f["escala"]), f["sitio"] + Vector3.UP * n.ALTO_TUMBADO)
	n.modelo.global_transform = (f["desde"] as Transform3D).interpolate_with(meta, k)
