extends Node
## LO LEGENDARIO QUE LLEVA OTRO JUGADOR (LEG-3): su exoesqueleto, su mochila cohete con la llama y su Laika-2.
## Solo se ve y se oye: el daño, el ruido y la batería los lleva su dueño. Cuelga de su muñeco (jugador_remoto.gd),
## así que se va con él. Llega con cada envío de posición: quien entra tarde también lo ve.

const Puesto = preload("res://scripts/3d/legendarios/puesto_encima.gd")
const Cuerpo = preload("res://scripts/3d/legendarios/laika_cuerpo.gd")
const CLAVES := ["", "leg_exo", "leg_cohete", "leg_cohete"]  # el 3 es el cohete echando fuego

var puesto := 0
var laika: Node3D
var modelo: Node3D
var llama: GPUParticles3D
var _clave := ""  # lo que tiene dibujado
var _perra := []  # [dónde, giro, ladra]; vacío = no tiene
var _ladraba := false
var _suena := 0.0


## Lo que mando yo: [0 nada / 1 exoesqueleto / 2 cohete / 3 cohete encendido, [dónde, giro, ladra] de mi Laika-2 o []].
static func mio(leg: Node) -> Array:
	if leg == null:
		return [0, []]
	var que := 0
	if leg.puesto != null:
		que = 1 if leg.puesto.clave == "leg_exo" else (3 if leg.puesto.encendido() else 2)
	var l: Node3D = leg.laika
	return [que, [l.global_position, l.rotation.y, l.ladrando()] if l != null else []]


## Ya comprobado (lo que llega de fuera puede venir roto).
static func leer(que: Variant, perra: Variant) -> Array:
	var bien: bool = perra is Array and perra.size() == 3 and perra[0] is Vector3 and perra[0].is_finite() \
			and perra[1] is float and is_finite(perra[1]) and perra[2] is bool
	return [clampi(que, 0, 3) if que is int else 0, perra if bien else []]


func poner(d: Array) -> void:
	puesto = d[0]
	_perra = d[1]


func _process(delta: float) -> void:
	_vestir(delta)
	_pasear(delta)


func _vestir(delta: float) -> void:
	var r: Node3D = get_parent()
	var clave: String = CLAVES[puesto]
	# (al cambiarse de ropa se rehace su muñeco y se lleva lo que tenía colgado)
	if clave != _clave or (clave != "" and (not is_instance_valid(modelo) or modelo.get_parent() != r.modelo)):
		if is_instance_valid(modelo):
			modelo.queue_free()
		modelo = null
		llama = null
		_clave = ""
		if clave != "":
			var escena := _lista(Puesto.ruta(clave))
			if escena == null:
				return
			modelo = Puesto.colgar(escena, r.modelo, clave)
			llama = Puesto.poner_llama(modelo) if clave == "leg_cohete" else null
			_clave = clave
	if llama == null:
		return
	llama.emitting = puesto == 3
	_suena -= delta
	if puesto == 3 and _suena <= 0.0:
		_suena = 0.6
		MundoVivo.epicos.mundo.efectos.sonar("nafta_prende", r.global_position, 0.9, 0.7)


func _pasear(delta: float) -> void:
	if _perra.is_empty():
		if laika != null:
			laika.queue_free()
			laika = null
		return
	if laika == null:
		var escena := _lista(Cuerpo.RUTA)
		if escena == null:
			return
		laika = Cuerpo.new()
		laika.armar(escena)
		get_parent().add_child(laika)
		laika.top_level = true  # (anda por su cuenta, no pegada a su dueño)
		laika.global_position = _perra[0]
		laika.rotation.y = _perra[1]
	var antes := laika.global_position
	var salto := antes.distance_to(_perra[0]) > 8.0
	laika.global_position = _perra[0] if salto else antes.lerp(_perra[0], 1.0 - exp(-14.0 * delta))
	laika.rotation.y = lerp_angle(laika.rotation.y, _perra[1], 1.0 - exp(-14.0 * delta))
	if _perra[2] and not _ladraba:
		laika._ladrar()
	_ladraba = _perra[2]
	laika.animar(delta, 0.0 if salto else antes.distance_to(laika.global_position) / maxf(delta, 0.001))


## El modelo se lee del disco en otro hilo, para no dar un tirón al que mira. null = todavía no está.
func _lista(ruta: String) -> PackedScene:
	match ResourceLoader.load_threaded_get_status(ruta):
		ResourceLoader.THREAD_LOAD_LOADED:
			return ResourceLoader.load_threaded_get(ruta)
		ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			if ResourceLoader.has_cached(ruta):
				return load(ruta)
			ResourceLoader.load_threaded_request(ruta)
	return null
