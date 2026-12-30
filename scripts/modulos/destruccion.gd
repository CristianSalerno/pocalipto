extends Node3D
## DESTRUCCIÓN (ver PLAN_DESTRUCCION.md): recibe las explosiones y los choques, rompe los edificios y decide
## cuándo se vienen abajo.
##   explotar(punto, clase)  la llama quien dispara: calcula los golpes, los aplica y se los cuenta a los demás
##   recibir(d)              la misma explosión en las otras máquinas
##   derrumbar(...)          solo lo decide el anfitrión
## Por dónde se pasa cambia en el momento; las mallas se cortan en otro hilo y se cambian unos cuadros después
## (para entonces ya hay polvo delante).

const Rotura = preload("res://scripts/3d/destruccion/rotura_casa.gd")
const Suelta = preload("res://scripts/3d/destruccion/rotura_suelta.gd")
const Hilos := preload("res://scripts/hilos.gd")
const Escombros := "res://scripts/3d/destruccion/escombros.gd"

## radio = agujero en ladrillo (m) · alcance = hasta dónde hiere · empuja = m/s a lo suelto · pared = daño a lo construido
const CLASES := {
	"cohete": {"radio": 1.45, "alcance": 5.0, "dano": 150.0, "empuja": 9.0, "sacude": 0.85, "ruido": 75.0, "fuego": 1.0},
	"dinamita": {"radio": 1.95, "alcance": 6.5, "dano": 190.0, "empuja": 11.0, "sacude": 0.95, "ruido": 85.0, "fuego": 1.0},
	"carga": {"radio": 2.7, "alcance": 8.0, "dano": 260.0, "empuja": 14.0, "sacude": 1.0, "ruido": 100.0, "fuego": 1.4},
	"granada": {"radio": 0.62, "alcance": 5.5, "dano": 110.0, "empuja": 6.0, "sacude": 0.55, "ruido": 60.0, "fuego": 0.55},
	"choque": {"radio": 1.3, "alcance": 0.0, "dano": 0.0, "empuja": 4.0, "sacude": 0.5, "ruido": 35.0, "fuego": 0.0},
	"mazazo": {"radio": 0.7, "alcance": 0.0, "dano": 0.0, "empuja": 2.0, "sacude": 0.2, "ruido": 22.0, "fuego": 0.0},
	"balazos": {"radio": 0.5, "alcance": 0.0, "dano": 0.0, "empuja": 1.5, "sacude": 0.0, "ruido": 0.0, "fuego": 0.0},
}
## Lo que aguanta cada pared: el golpe de un vehículo (miles de julios: masa * velocidad² / 2) y los balazos (daño junto).
## (Un sedán a fondo por el pasto llega a 8,5 m/s: 42. Eso ya rompe cualquier pared; por la calle, a 14 m/s, 112.)
const CHOQUE := {"chapa": 9.0, "madera": 14.0, "ladrillo": 27.0, "tronco": 32.0, "hormigon": 38.0}
const CHOQUE_MUEBLE := 2.5
const BALAZOS := {"chapa": 260.0, "madera": 340.0, "tronco": 900.0, "ladrillo": 1300.0}
const AGUANTA := 0.45  # parte de la pared de fuera de un piso que puede faltar
const AGUANTA_MAX := 20.0  # ... y en metros (los edificios enormes no esperan a la mitad)
const MAX_GOLPES := 90  # por edificio

signal exploto(punto: Vector3, clase: String)
signal se_cayo(edificio: Node3D, piso: int)

var mundo: Node3D
var efectos: Node3D
var suelta: RefCounted  # los edificios que no son del módulo casas
var rotas := {}  # indice del edificio -> Rotura
var _cola: Array = []  # índices con mallas por cortar
var _tarea := -1
var _tareas: Array = []
var _de: RefCounted
var _cayendo := {}  # indice -> true mientras cruje
var _semilla := 1
var _balazos := {}  # casilla de 80 cm -> daño junto


func empezar(_nueva: bool) -> void:
	add_to_group("destruccion")
	if efectos == null and ResourceLoader.exists(Escombros):
		efectos = load(Escombros).new()
		efectos.name = "Escombros"
		efectos.mundo = mundo
		add_child(efectos)
	_semilla = randi() & 0xffffff
	if suelta == null:
		suelta = Suelta.new(mundo)


func _exit_tree() -> void:
	Hilos.cerrando = true
	if _tarea >= 0:
		Hilos.esperar(_tarea)
		_tarea = -1
	_cola.clear()


# ---------------------------------------------------------------- explosiones

## Una explosión. "factor" agranda o achica el agujero (choques: según lo fuerte del golpe).
func explotar(punto: Vector3, clase: String, factor := 1.0) -> Dictionary:
	_semilla = (_semilla * 1103515245 + 12345) & 0x7fffffff
	var d := {"punto": punto, "clase": clase, "semilla": _semilla, "factor": factor, "golpes": {}}
	if Fisica.on("destruccion"):
		d["golpes"] = _calcular(punto, float(CLASES[clase]["radio"]) * factor, _semilla)
		d["sueltos"] = suelta.calcular(punto, float(CLASES[clase]["radio"]) * factor, _semilla)
	_red("explosion", d)
	recibir(d)
	return d


## Un vehículo contra una pared. Devuelve qué parte de la velocidad le queda si la atraviesa, o -1 si la pared aguanta.
func chocar(coche: Node3D, previa: Vector3, n: Vector3, punto: Vector3, cosa: Object, masa: float) -> float:
	if not Fisica.on("destruccion") or not cosa is StaticBody3D:
		return -1.0
	var contra := maxf(-previa.dot(n), 0.0)
	var energia := masa * contra * contra / 2000.0
	var cuarto := _cuarto_de(cosa)
	if cuarto:
		if energia < CHOQUE_MUEBLE:
			return -1.0
		barrer(cuarto, coche.global_position + previa.normalized() * 2.2, punto, n)
		return sqrt(clampf(1.0 - CHOQUE_MUEBLE * 0.6 / energia, 0.4, 0.96))
	var material := material_pared(cosa, punto)
	if not CHOQUE.has(material):
		return -1.0
	if energia < CHOQUE[material]:
		return -1.0
	# El agujero va donde pasa el centro del coche, no donde tocó la esquina
	var centro := coche.global_position + previa * ((punto - coche.global_position).dot(n) / previa.dot(n))
	if centro.distance_to(punto) > 1.8:
		centro = punto + (centro - punto).normalized() * 1.8
	centro.y = punto.y
	var factor := clampf(1.0 + 0.12 * energia / CHOQUE[material], 1.15, 1.6)
	var antes := _abiertos(cosa)
	explotar(centro, "choque", factor)
	if _abiertos(cosa) == antes:
		return -1.0
	return sqrt(clampf(1.0 - CHOQUE[material] * 0.8 / energia, 0.2, 0.92))


## El cuarto (modulo muebles) al que pertenece ese mueble, o null.
func _cuarto_de(cosa: Node) -> Node3D:
	var n := cosa
	while n and n != mundo:
		if "hab" in n and "contenido" in n:
			return n if is_instance_valid(n.hab.get("edificio")) else null
		n = n.get_parent()
	return null


## Un vehículo se lleva por delante los muebles que tiene enfrente.
func barrer(cuarto: Node3D, centro: Vector3, punto: Vector3, n: Vector3) -> void:
	var e: Node3D = cuarto.hab["edificio"]
	var l: Vector3 = _local(e, centro)
	var piso: int = cuarto.hab.get("piso", 0)
	var d := {"indice": e.indice, "x": [piso, Vector3(l.x, piso * 3.0 + 0.6, l.z), 1.5], "punto": punto, "n": n, "semilla": randi() & 0xffffff}
	_red("barrida", d)
	barrida(d)


## Lo que pasa en cada máquina.
func barrida(d: Dictionary) -> void:
	var e := edificio(d["indice"])
	if e == null:
		return
	if e.rotura == null:
		e.rotura = Rotura.new(e)
		rotas[int(d["indice"])] = e.rotura
	if e.rotura.barridos.size() < MAX_GOLPES:
		e.rotura.barridos.append(d["x"])
		_habitaciones(e)
	if efectos:
		var g := {"tipo": "muro", "q": d["x"][0], "p": d["punto"], "n": d["n"], "r": 0.5, "s": d["semilla"], "m": "madera"}
		efectos.explosion({"punto": d["punto"], "clase": "mazazo", "semilla": d["semilla"], "golpes": {}, "sueltos": [g]}, CLASES["mazazo"])


func _abiertos(cosa: Node) -> int:
	var e := edificio_de(cosa)
	return suelta.golpes.size() if e == null else (0 if e.rotura == null else e.rotura.golpes.size())


## El edificio del módulo casas al que pertenece ese cuerpo, o null.
func edificio_de(cosa: Node) -> Node3D:
	var n := cosa
	while n and n != mundo:
		if n.is_in_group("vehiculos") or n.is_in_group("construcciones"):
			return null
		if n is Node3D and "rotura" in n and "obra" in n:
			return n
		n = n.get_parent()
	return null


## De qué es la pared que tocó ("" si no es una pared que se pueda romper).
func material_pared(cosa: Object, _punto: Vector3) -> String:
	var e := edificio_de(cosa as Node)
	if e:
		return "" if e.bajo_tierra else str(Rotura.DE_MURO.get(e.obra.piel["muro"], "ladrillo"))
	if cosa is StaticBody3D and suelta and not suelta.enteras(cosa).is_empty() and suelta.vale(cosa) and not mundo.construccion.bajo_tierra():
		return suelta.material(cosa)
	return ""


## Un balazo en una pared: de a uno no hace nada, pero muchos en el mismo lugar la abren.
func balazo(punto: Vector3, normal: Vector3, dano: float, cosa: Object) -> void:
	if absf(normal.y) > 0.5 or not cosa is StaticBody3D or not Fisica.on("destruccion"):
		return
	var material := material_pared(cosa, punto)
	if not BALAZOS.has(material):
		return
	if _balazos.size() > 200:
		_balazos.clear()
	var clave := Vector3i((punto / 0.8).round())
	_balazos[clave] = float(_balazos.get(clave, 0.0)) + dano
	if _balazos[clave] >= BALAZOS[material]:
		_balazos.erase(clave)
		explotar(punto, "balazos")


func _calcular(punto: Vector3, radio: float, semilla: int) -> Dictionary:
	var r := {}
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	for e in mundo.modulo("casas").edificios:
		if e.bajo_tierra:
			continue
		var l: Vector3 = e.a_local(punto)
		var caja := Rect2(0, 0, e.obra.ancho, e.obra.fondo).grow(radio)
		if l.y > e.obra.alto_total + radio or l.y < -2.0 or not caja.has_point(Vector2(l.x, l.z)):
			continue
		var rotura: RefCounted = rotas.get(e.indice)
		if rotura == null:
			rotura = Rotura.new(e)
		if rotura.golpes.size() >= MAX_GOLPES:
			continue
		var g: Array = rotura.calcular(punto, radio, azar)
		if not g.is_empty():
			r[e.indice] = g
	return r


## Lo que pasa en cada máquina.
func recibir(d: Dictionary) -> void:
	var clase: String = d["clase"]
	var c: Dictionary = CLASES[clase]
	var punto: Vector3 = d["punto"]
	for i: int in d["golpes"]:
		_golpear(i, d["golpes"][i], true)
	suelta.golpear(d.get("sueltos", []))
	if not d.get("sueltos", []).is_empty():
		_cuartos_sueltos()
	if efectos:
		efectos.explosion(d, c)
	if c["ruido"] > 0.0 and not Red.es_cliente():
		mundo.energia_mundo.ruido(punto, c["ruido"])
	if c["alcance"] > 0.0:
		_herir(punto, c)
	exploto.emit(punto, clase)
	if not Red.es_cliente():
		for i: int in d["golpes"]:
			_revisar(i)
		for g: Dictionary in d.get("sueltos", []):
			_revisar_suelto(suelta.edificio_del(g))


func _golpear(i: int, golpes: Array, de_golpe: bool) -> void:
	var e := edificio(i)
	if e == null:
		return
	if e.rotura == null:
		e.rotura = Rotura.new(e)
		rotas[i] = e.rotura
	for g in golpes:
		e.rotura.agregar(g)
	e.rotura.abrir(de_golpe)
	_habitaciones(e)
	_encolar(i)


func edificio(i: int) -> Node3D:
	var l: Array = mundo.modulo("casas").edificios
	if i >= 0 and i < l.size() and l[i].indice == i:
		return l[i]
	for e in l:
		if e.indice == i:
			return e
	return null


## Hiere a lo vivo y a los coches. Cada máquina, a su jugador; el resto, el anfitrión. Una pared en pie protege.
func _herir(punto: Vector3, c: Dictionary) -> void:
	var alcance: float = c["alcance"]
	var j: Node3D = mundo.jugador
	if mundo.coche_actual == null:
		var f := _fuerza(punto, j.global_position + Vector3(0, 0.9, 0), alcance)
		if f > 0.03:
			mundo.jugador_herido(c["dano"] * f * 0.55, punto, "explosion")
	_empujar(punto, c)
	if Red.es_cliente():
		return
	var arbol := get_tree()
	for v in arbol.get_nodes_in_group("enemigos") + arbol.get_nodes_in_group("rivales") + arbol.get_nodes_in_group("animales") + arbol.get_nodes_in_group("supervivientes"):
		if not is_instance_valid(v) or not v.has_method("recibir_golpe"):
			continue
		var f := _fuerza(punto, v.global_position + Vector3(0, 0.9, 0), alcance)
		if f > 0.03:
			v.recibir_golpe(c["dano"] * f, punto)
	for v in arbol.get_nodes_in_group("vehiculos"):
		var f := _fuerza(punto, v.global_position + Vector3(0, 0.6, 0), alcance + 1.0)
		if f > 0.05 and v.has_method("recibir_dano"):
			v.recibir_dano(c["dano"] * f * 0.6, punto)
	for grupo in ["construcciones", "puertas", "ventanas"]:
		for p in arbol.get_nodes_in_group(grupo):
			if p is Node3D and p.has_method("recibir_dano") and not p.has_meta("arrancada"):
				var f: float = clampf(1.0 - p.global_position.distance_to(punto) / (alcance * 0.8), 0.0, 1.0)
				if f > 0.0:
					p.recibir_dano(c["dano"] * f * 2.0)
	for b in arbol.get_nodes_in_group("barriles_nafta"):
		if not b.rota and b.global_position.distance_to(punto) < alcance * 0.7:
			b.reventar.call_deferred()
	var nafta: Node = mundo.modulo("nafta")
	if nafta and c["fuego"] > 0.0:
		nafta.prender_cerca(punto, alcance * 0.5)


## Lo suelto sale volando.
func _empujar(punto: Vector3, c: Dictionary) -> void:
	var bola := SphereShape3D.new()
	bola.radius = c["alcance"]
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = bola
	q.transform = Transform3D(Basis.IDENTITY, punto)
	q.collision_mask = 1 | 32
	for x in Suelta.todos(get_world_3d().direct_space_state, q):
		var r := x as RigidBody3D
		if r == null:
			continue
		var f := _fuerza(punto, r.global_position + Vector3(0, 0.1, 0), c["alcance"])
		if f < 0.05:
			continue
		var hacia := (r.global_position - punto).normalized() + Vector3(0, 0.55, 0)
		r.freeze = false
		r.sleeping = false
		r.apply_impulse(hacia * c["empuja"] * f * r.mass, Vector3(0, 0.12, 0))
		if r.has_method("al_golpe"):
			r.al_golpe(c["empuja"] * f, punto)


## 1 pegado a la explosión, 0 fuera de alcance; detrás de una pared que aguantó, casi nada.
func _fuerza(punto: Vector3, a: Vector3, alcance: float) -> float:
	var d := punto.distance_to(a)
	if d >= alcance:
		return 0.0
	var f := pow(1.0 - d / alcance, 1.2)
	if d > 1.0:
		var q := PhysicsRayQueryParameters3D.create(punto.lerp(a, 0.12), a, 1)
		var x := get_world_3d().direct_space_state.intersect_ray(q)
		if not x.is_empty() and x["position"].distance_to(a) > 0.6:
			f *= 0.12
	return f


# ---------------------------------------------------------------- derrumbes

## ¿Le falta demasiada pared a algún piso? Entonces cruje un momento y se cae de ahí para arriba.
func _revisar(i: int) -> void:
	var e := edificio(i)
	if e == null or e.rotura == null or _cayendo.has(i):
		return
	for p in e.obra.pisos:
		if p >= e.rotura.caido:
			return
		var x: Array = e.rotura.perdida(p)
		if x[1] > 0.0 and x[0] >= minf(x[1] * AGUANTA, AGUANTA_MAX):
			_cayendo[i] = true
			var d := {"indice": i, "piso": p, "semilla": randi() & 0xffffff}
			_red("cruje", d)
			crujir(d)
			await get_tree().create_timer(1.1, false).timeout
			if is_inside_tree():
				_red("derrumbe", d)
				derrumbar(d)
			return


## Lo mismo para un garage, una gasolinera...
func _revisar_suelto(r: Dictionary) -> void:
	if r.is_empty() or r["caido"] or not r["cae"] or _cayendo.has(r["t"]):
		return
	var x: Array = suelta.perdida(r)
	if x[1] == 0 or x[0] < x[1] * AGUANTA:
		return
	_cayendo[r["t"]] = true
	var d := {"edificio": r, "semilla": randi() & 0xffffff}
	_red("cruje", d)
	crujir(d)
	await get_tree().create_timer(1.1, false).timeout
	if is_inside_tree():
		d["golpes"] = suelta.golpes_derrumbe(r, d["semilla"])
		_red("derrumbe", d)
		derrumbar(d)


func _derrumbar_suelto(d: Dictionary) -> void:
	var r: Dictionary = d["edificio"]
	_cayendo.erase(r["t"])
	var n: Node3D = suelta.derrumbar(d, efectos)
	_cuartos_sueltos()
	if n == null:
		return
	_aplastar(n, 0)
	if not Red.es_cliente():
		mundo.energia_mundo.ruido(n.global_transform * Vector3(n.obra.ancho / 2.0, 1, n.obra.fondo / 2.0), 110.0)
	se_cayo.emit(n, 0)


func crujir(d: Dictionary) -> void:
	if d.has("edificio"):
		if efectos:
			var n: Node3D = Suelta.Ruina.new()
			add_child(n)
			n.preparar(d["edificio"])
			suelta.preparar_piezas(d["edificio"])
			efectos.crujido(n, 0)
			get_tree().create_timer(4.0, false).timeout.connect(n.queue_free)
		return
	var e := edificio(d["indice"])
	if e and efectos:
		efectos.crujido(e, d["piso"])


func derrumbar(d: Dictionary) -> void:
	if d.has("edificio"):
		_derrumbar_suelto(d)
		return
	var i: int = d["indice"]
	var p: int = d["piso"]
	_cayendo.erase(i)
	var e := edificio(i)
	if e == null or p < 0 or p >= e.obra.pisos:
		return
	if e.rotura == null:
		e.rotura = Rotura.new(e)
		rotas[i] = e.rotura
	if p >= e.rotura.caido:
		return
	if efectos:
		efectos.derrumbe(e, p, d["semilla"])  # (antes de cambiar nada: copia las mallas enteras)
	_aplastar(e, p)
	e.rotura.derrumbar(p, d["semilla"])
	e.rotura.tapar()
	e.rotura.abrir(true)
	_quitar_techo(e)
	if efectos:
		efectos.asentar(e, true)
	_habitaciones(e)
	_encolar(i, true)
	if not Red.es_cliente():
		mundo.energia_mundo.ruido(e.global_transform * Vector3(e.obra.ancho / 2.0, 1, e.obra.fondo / 2.0), 110.0)
	se_cayo.emit(e, p)


func _local(e: Node3D, p: Vector3) -> Vector3:
	return e.global_transform.affine_inverse() * p


func _aplastar(e: Node3D, p: int) -> void:
	var caja := AABB(Vector3(0, p * 3.0 - 0.6, 0), Vector3(e.obra.ancho, e.obra.alto_total - p * 3.0 + 2.0, e.obra.fondo))
	var centro: Vector3 = e.global_transform * caja.get_center()
	var j: Node3D = mundo.jugador
	if mundo.coche_actual == null and caja.has_point(_local(e, j.global_position + Vector3(0, 0.3, 0))):
		mundo.jugador_herido(65.0, centro, "derrumbe")
	if Red.es_cliente():
		return
	for g in ["enemigos", "rivales", "animales", "supervivientes", "vehiculos"]:
		for v in get_tree().get_nodes_in_group(g):
			if is_instance_valid(v) and v is Node3D and caja.has_point(_local(e, v.global_position + Vector3(0, 0.3, 0))):
				if v.has_method("recibir_golpe"):
					v.recibir_golpe(400.0, centro)
				elif v.has_method("recibir_dano"):
					v.recibir_dano(120.0, v.global_position)


## El ático y sus choques se van con el tejado.
func _quitar_techo(e: Node3D) -> void:
	if e.rotura.caido == Rotura.EN_PIE:
		return
	for n in e.techo.get_children():  # (tanques, chimeneas, antenas: van colgados del tejado)
		if str(n.name).begins_with("Techos_") and not n.has_meta("arrancada"):
			Rotura.arrancar(n)
			n.visible = false
	if e.alto == null or not is_instance_valid(e.alto) or e.alto.has_meta("arrancada"):
		return
	e.alto._faltan.clear()
	Rotura.arrancar(e.alto)
	e.alto.visible = false
	for h: Array in e.alto.hallazgos:
		bajar_hallazgo(e, h[0])
	e.alto.hallazgos.clear()  # (ya no los esconde el techo)


## La mochila o la valija que estaba en la azotea cae con todo y queda arriba de los escombros.
func bajar_hallazgo(e: Node3D, h: Node3D) -> void:
	if not is_instance_valid(h) or h.has_meta("bajado"):
		return
	h.set_meta("bajado", true)
	h.visible = true
	var l: Vector3 = _local(e, h.global_position)
	l = Vector3(clampf(l.x, 0.8, e.obra.ancho - 0.8), e.rotura.caido * 3.0 + 1.0, clampf(l.z, 0.8, e.obra.fondo - 0.8))
	var fin: Vector3 = e.global_transform * l
	fin.y = e.rotura.altura(fin, l)
	h.global_position = fin


# ---------------------------------------------------------------- lo que hay dentro

## Los muebles que estaban donde pegó ya no están (habitacion.gd lo mira al pensarse).
func _habitaciones(e: Node3D) -> void:
	var m: Node = mundo.modulo("muebles")
	if m == null:
		return
	for h in m.habitaciones:
		if is_instance_valid(h) and h.hab.get("edificio") == e:
			var antes: int = h.hab.get("rotos", []).size()
			h.hab["rotos"] = e.rotura.rotos_en(h.hab)
			if h.hab["rotos"].size() != antes and h.fase != "nada":
				h.rehacer()


## Lo mismo para los cuartos que no son de una casa (garages, quioscos, aldeas…).
func _cuartos_sueltos() -> void:
	var m: Node = mundo.modulo("muebles")
	if m == null:
		return
	for h in m.habitaciones:
		if is_instance_valid(h) and h.is_inside_tree() and h.hab.get("edificio") == null:
			var antes: Array = h.hab.get("rotos", [])
			if al_amueblar(h) != antes and h.fase != "nada":
				h.rehacer()


## Un cuarto está por pensar sus muebles: se le dice lo que ya está roto. (Los de las casas lo saben por su casa.)
func al_amueblar(h: Node3D) -> Array:
	if suelta and h.hab.get("edificio") == null:
		var l: Array = suelta.rotos_en(h)
		if not l.is_empty() or h.hab.has("rotos"):
			h.hab["rotos"] = l
	return h.hab.get("rotos", [])


# ---------------------------------------------------------------- mallas (en otro hilo)

func _encolar(i: int, primero := false) -> void:
	_cola.erase(i)
	if primero:
		_cola.push_front(i)
	else:
		_cola.append(i)


func _process(delta: float) -> void:
	if suelta:
		suelta.repasar(delta)
	if _tarea >= 0:
		if not WorkerThreadPool.is_task_completed(_tarea):
			return
		Hilos.esperar(_tarea)
		_tarea = -1
		_poner()
	if _tarea < 0 and suelta and suelta.hay_pendientes():
		_tareas = suelta.preparar()
		if not _tareas.is_empty():
			_de = suelta
			_tarea = WorkerThreadPool.add_task(Suelta.trabajar.bind(_tareas), true, "destruccion")
	while _tarea < 0 and not _cola.is_empty():
		var r: RefCounted = rotas.get(_cola.pop_front())
		if r == null or not is_instance_valid(r.casa):
			continue
		_tareas = r.preparar()
		if _tareas.is_empty():
			continue
		_de = r
		_tarea = WorkerThreadPool.add_task(Rotura.trabajar.bind(_tareas), true, "destruccion")


func _poner() -> void:
	if _de != null:
		_de.poner(_tareas)
	_tareas = []
	_de = null


## Todo lo pendiente, ya (pruebas, capturas y al cargar la partida).
func terminar_ya() -> void:
	while _tarea >= 0 or not _cola.is_empty() or suelta.hay_pendientes():
		if _tarea >= 0:
			Hilos.esperar(_tarea)
			_tarea = -1
			_poner()
		_process(0.0)


## La casa se acaba de montar otra vez: se le vuelven a hacer sus agujeros.
func casa_montada(e: Node3D) -> void:
	if e.rotura == null:
		return
	e.rotura.abrir(false)
	_quitar_techo(e)
	if efectos:
		efectos.asentar(e, false)
	_habitaciones(e)
	_encolar(e.indice, true)


# ---------------------------------------------------------------- guardar y online

func guardar() -> Dictionary:
	var l := {}
	for i in rotas:
		l[i] = {"golpes": rotas[i].golpes, "caido": rotas[i].caido, "barridos": rotas[i].barridos}
	return {"casas": l, "sueltos": suelta.guardar()}


func cargar(d: Dictionary) -> void:
	suelta.cargar(d.get("sueltos", {}))
	for i in d.get("casas", {}):
		var e := edificio(int(i))
		if e == null:
			continue
		var x: Dictionary = d["casas"][i]
		e.rotura = Rotura.new(e)
		rotas[int(i)] = e.rotura
		for g in x["golpes"]:
			e.rotura.agregar(g)
		e.rotura.caido = int(x["caido"])
		e.rotura.barridos = x.get("barridos", [])
		casa_montada(e)


func _red(que: String, d: Dictionary) -> void:
	if Red.activa() and Red.extra and Red.extra.get("destruccion"):
		Red.extra.destruccion.decir(que, d)
