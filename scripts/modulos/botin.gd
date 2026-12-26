extends Node3D
## BOTÍN SUELTO (23/12/2026): lo que llevan encima los caídos y los hallazgos del camino.
##  - Cuerpos: al morir un infectado o un rival queda algo para revisar (scripts/3d/botin/cuerpo_botin.gd). Lo que
##    lleva sale de quién era por su ropa (Botin.persona_de) y de las monedas que le dieron o robó.
##  - Hallazgos: mochilas, valijas, cajones y esqueletos en pequeñas escenas (scripts/3d/botin/escenas_botin.gd).
## Qué hay en cada cosa: datos/botin.gd. Interruptor: "botin" (F2).

const Cuerpo = preload("res://scripts/3d/botin/cuerpo_botin.gd")
const Caido = preload("res://scripts/3d/caido.gd")
const Escenas = preload("res://scripts/3d/botin/escenas_botin.gd")

const MAX_CUERPOS := 14
const DURA_LLENO := 260.0  # segundos que espera un cuerpo con algo
const DURA_VACIO := 30.0  # ... uno al que ya no le queda nada
const LEJOS := 70.0  # metros: más allá, un cuerpo se va enseguida
const VUELVE := 60.0  # al guardar se recuerdan los que están a menos de esto
const HUNDIRSE := 2.5

var mundo: Node3D
var cuerpos: Array[Node3D] = []
var _esperan := {}  # (invitado) red_id → el infectado caído que todavía no sabe qué lleva
var _siguiente := 1
var _t := 0.0
var _escenas: RefCounted


func _ready() -> void:
	Caido.precargar()
	_escenas = Escenas.new()
	_escenas.modulo = self


func activo() -> bool:
	return Fisica.on("botin")


func _process(delta: float) -> void:
	_t += delta
	if _t < 0.5:
		return
	var paso := _t
	_t = 0.0
	for c in cuerpos.duplicate():
		c.vida += paso
		if Red.es_cliente():
			continue  # lo quita el anfitrión
		var lleno: bool = not c.maletero.is_empty()
		var limite: float = DURA_LLENO if lleno else (DURA_VACIO if c.vacio_desde < 0.0 else c.vacio_desde + 12.0)
		if c.vida > limite or (c.vida > 20.0 and _lejos(c.global_position) > LEJOS):
			_quitar(c)
	for id in _esperan.keys():
		_esperan[id][1] += paso
		if _esperan[id][1] > 20.0:  # nadie dijo nada de él
			_hundir(_esperan[id][0])
			_esperan.erase(id)


## A cuántos metros está el jugador más cercano.
func _lejos(p: Vector3) -> float:
	var d: float = p.distance_to(mundo.jugador.global_position)
	if Red.activa():
		for id in Red.remotos:
			if is_instance_valid(Red.remotos[id]):
				d = minf(d, p.distance_to(Red.remotos[id].global_position))
	return d


# ---------------------------------------------------------------- cuerpos

## (enemigo_3d.gd) Acaba de caer. Desde aquí el cuerpo lo cuida este módulo.
func al_morir(e: Node3D) -> void:
	if e.get("remoto"):
		_esperan[e.red_id] = [e, 0.0]
		return
	var rival: bool = e.is_in_group("rivales") or e.get("datos_grupo") != null
	var azar := RandomNumberGenerator.new()
	azar.randomize()
	var semilla: int = e.semilla_ropa
	var quien := "rival"
	var mochila := true
	var extra := []
	if rival:
		extra = e.datos_grupo.get("botin", [])
	elif semilla == e.RECAUDADOR.SEMILLA:
		quien = "recaudador"
		mochila = false
	else:
		var r: Dictionary = Personajes.receta_infectado(semilla, e.radiactivo)
		quien = Botin.persona_de(r, semilla)
		mochila = String(r.get("espalda", "")) == "mochila"
	var lleva := {}
	for x in Botin.encima(quien, azar, e.radiactivo and not rival, mochila and not rival, extra):
		lleva[x[0]] = lleva.get(x[0], 0) + x[1]
	var suelto: int = e.get_meta("bolsillo", 0)  # las que le dieron, las que robó y las suyas (limosna.gd)
	if suelto > 0:
		lleva["moneda"] = lleva.get("moneda", 0) + suelto
	var centro := e.global_position
	if e.estado != "caido":
		centro += Vector3(sin(e.modelo.rotation.y), 0, cos(e.modelo.rotation.y)) * 0.8 * e.caido.lado  # de espaldas o de bruces
	var ficha := {"mirando": e.modelo.rotation.y, "semilla": semilla, "verde": e.radiactivo, "pies": e.global_position, "lado": e.caido.lado}
	if rival:
		ficha["rival"] = true
	e.caido.ficha = ficha  # ahí se apuntan los cortes
	var c := _nuevo(centro, String(Botin.PERSONAS[quien]["titulo"]), lleva, ficha, e)
	Red.extra.botin.nuevo(c, e.red_id)
	_hacer_sitio()


func _nuevo(pos: Vector3, titulo: String, lleva: Dictionary, ficha: Dictionary, cuerpo: Node3D, numero := 0) -> Node3D:
	var c := Cuerpo.new()
	c.modulo = self
	c.numero = numero
	if numero == 0:
		c.numero = _siguiente
		_siguiente += 1
	c.datos = {"nombre": titulo}
	c.maletero = lleva
	c.ficha = ficha
	c.cuerpo = cuerpo
	c.position = pos
	add_child(c)
	cuerpos.append(c)
	return c


func cuerpo_numero(n: int) -> Node3D:
	for c in cuerpos:
		if c.numero == n:
			return c
	return null


## Nunca más de MAX_CUERPOS: se van primero los vacíos y después los que quedaron más lejos.
func _hacer_sitio() -> void:
	while cuerpos.size() > MAX_CUERPOS:
		var peor: Node3D = null
		var nota := -1.0
		for c in cuerpos:
			var n: float = _lejos(c.global_position) + c.vida * 0.05 + (1000.0 if c.maletero.is_empty() else 0.0)
			if n > nota and c.vida > 1.0 or peor == null:
				nota = n
				peor = c
		_quitar(peor)


func _quitar(c: Node3D) -> void:
	Red.extra.botin.fuera(c)
	retirar(c)


func retirar(c: Node3D) -> void:
	cuerpos.erase(c)
	c.remove_from_group("interactuables")
	c.brillo.visible = false
	if is_instance_valid(c.cuerpo):
		_hundir(c.cuerpo)
	c.queue_free()


func _hundir(e) -> void:
	if not is_instance_valid(e):
		return
	var t: Tween = e.create_tween()
	t.tween_property(e, "position:y", e.position.y - 0.6, HUNDIRSE).set_ease(Tween.EASE_IN)
	t.tween_callback(e.queue_free)


## (invitado) El anfitrión dice qué lleva uno que cayó.
func poner_de_red(red_id: int, numero: int, pos: Vector3, titulo: String, lleva: Dictionary, ficha: Dictionary) -> void:
	if cuerpo_numero(numero):
		return
	var e: Node3D = null
	if _esperan.has(red_id):
		if is_instance_valid(_esperan[red_id][0]):
			e = _esperan[red_id][0]
		_esperan.erase(red_id)
	var c := _nuevo(pos, titulo, lleva, ficha, e, numero)
	c.red_id = red_id
	if e != null:
		e.caido.ficha = ficha
	else:
		Reparto.encargar(_tumbar.bind(c), Reparto.por_distancia(Reparto.NORMAL, pos, mundo.jugador))


## Vuelve a poner el cuerpo de alguien que cayó antes (al cargar la partida, o si no lo vimos caer).
func _tumbar(c) -> void:
	if not is_instance_valid(c) or c.is_queued_for_deletion():
		return
	var n := Node3D.new()
	if c.ficha.get("rival", false) or not Personajes.nuevos() or c.ficha.get("semilla", 0) == load("res://scripts/3d/enemigo_3d.gd").RECAUDADOR.SEMILLA:
		add_child(n)
		n.global_position = c.global_position
		Escenas.Piezas.poner(n, "atado", Vector3.ZERO, c.ficha.get("mirando", 0.0))
	else:
		var m := Node3D.new()
		n.add_child(m)
		add_child(n)
		n.global_position = c.ficha.get("pies", c.global_position)
		var rig: Dictionary = Personajes.infectado(m, c.ficha["semilla"], c.ficha.get("verde", false))
		if rig.has("personaje"):
			preload("res://scripts/3d/personajes/ojos_brillantes.gd").apagar(rig)
		var caido: Node3D = Caido.poner(n, m, rig, c.ficha["semilla"], true)
		caido.red_id = c.red_id
		caido.tumbar(c.ficha.get("mirando", 0.0), c.ficha.get("lado", 1.0))
		var cortes: Array = c.ficha.get("cortes", []).duplicate()
		caido.ficha = c.ficha
		for h in cortes:
			caido.cortar(h, Vector3.ZERO, true)
	c.cuerpo = n


# ---------------------------------------------------------------- hallazgos

## (mundo_grande.gd) Se está poniendo una parcela del campo.
func poner_en_parcela(nodo: Node3D, c: Vector2i, d: Dictionary) -> void:
	if activo():
		_escenas.en_parcela(nodo, c, d)


func empezar(_nueva: bool) -> void:
	if activo():
		_escenas.en_el_barrio()


## ¿Ya lo revisó alguien? Se apunta con los muebles, que ya se guarda y viaja en compañía.
func ya_abierto(clave: String) -> bool:
	return mundo.modulo("muebles") != null and mundo.modulo("muebles").registrados.has(clave)


func apuntar_abierto(clave: String) -> void:
	if mundo.modulo("muebles"):
		mundo.modulo("muebles").registrados[clave] = true


# ---------------------------------------------------------------- guardar

func guardar() -> Dictionary:
	var l := []
	for c in cuerpos:
		if not c.maletero.is_empty() and c.global_position.distance_to(mundo.jugador.global_position) < VUELVE:
			l.append([c.global_position, String(c.datos.nombre), c.maletero.duplicate(), c.ficha.duplicate(), c.revisado])
	return {"cuerpos": l}


func cargar(d: Dictionary) -> void:
	for x in d.get("cuerpos", []):
		var c := _nuevo(x[0], x[1], x[2].duplicate(), x[3].duplicate(), null)
		c.revisado = x[4]
		Reparto.encargar(_tumbar.bind(c), Reparto.por_distancia(Reparto.NORMAL, c.global_position, mundo.jugador))
