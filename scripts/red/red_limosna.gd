## La limosna en compañía (MS-13). La moneda de cualquiera vuela en todas las pantallas, pero quién va a por ella y
## dónde acaba lo decide el anfitrión. El recaudador puede ir a por un invitado: el invitado paga de su mochila, el
## anfitrión guarda lo cobrado y, si el recaudador cae, el maletín está para todos y se vacía una sola vez.
extends Node

const PROPIO_CADA := 3  # veces seguidas, como mucho, que le toca al anfitrión habiendo invitados

var _numero := 0
var _debe := 0  # (anfitrión) a quién se le está cobrando
var _pregunto := 0  # a quién le pregunté si tiene con qué
var _cobrador_aqui := 0


func limpiar() -> void:
	_debe = 0
	_pregunto = 0


func _modulo() -> Node3D:
	return Red.mundo.modulo("limosna")


func _en_marcha() -> bool:
	return Red.extra.en_marcha() and _modulo() != null


func _anfitrion() -> bool:
	return Red.es_anfitrion() and _en_marcha()


func estado() -> Dictionary:
	if Red.mundo == null or _modulo() == null:
		return {}
	var l := []
	for m in _modulo()._maletines:
		if is_instance_valid(m) and not m.is_queued_for_deletion():
			l.append([m.numero, m.global_position])
	return {"maletines": l}


func aplicar(d: Dictionary) -> void:
	for x in d.get("maletines", []):
		_poner(x[0], x[1])


# ---------------------------------------------------------------- monedas

func tirada(m: Node3D) -> void:
	if not Red.extra.en_marcha():
		return
	_numero += 1
	m.clave = "%d:%d" % [multiplayer.get_unique_id(), _numero]
	_vuela.rpc(_numero, m.global_position, m.velocidad)


@rpc("any_peer", "reliable")
func _vuela(n: int, pos: Vector3, vel: Vector3) -> void:
	var id := multiplayer.get_remote_sender_id()
	var r: Node3D = Red.extra.remoto(id)
	if not _en_marcha() or r == null or not pos.is_finite() or not vel.is_finite() or pos.distance_to(r.global_position) > 12.0:
		return
	var clave := "%d:%d" % [id, n]
	if _moneda(clave):
		return
	var m: Node3D = _modulo().lanzar_desde(pos, vel.limit_length(12.0))
	m.ajena = true
	m.clave = clave
	if Red.es_anfitrion() and Red.mundo.modulo("planta"):
		Red.mundo.modulo("planta").moneda_dada()  # la hoja del final cuenta las de todos


func _moneda(clave: String) -> Node3D:
	for m in _modulo()._monedas:
		if is_instance_valid(m) and m.clave == clave:
			return m
	return null


## (anfitrión) Se la quedó un infectado, o quedó en el suelo (y entonces ya es un objeto más).
func acaba(m: Node3D, cogida: bool) -> void:
	if _anfitrion() and m.clave != "":
		_acaba.rpc(m.clave, cogida)


@rpc("authority", "reliable")
func _acaba(clave: String, cogida: bool) -> void:
	var m := _moneda(clave) if _en_marcha() else null
	if m == null:
		return
	_modulo()._monedas.erase(m)
	m.visible = false
	if cogida:
		m.tintinear(-4.0)
	get_tree().create_timer(1.5).timeout.connect(m.queue_free)


## (anfitrión) Lo que dicen al pelearse o al cobrar se oye en todas partes. Lo de pedir, cada uno lo oye del que tiene al lado.
func frase(e: Node3D, f: Dictionary) -> void:
	if not _anfitrion() or not f.cuando in ["pelea", "impuesto"] or e.red_id == 0:
		return
	for id in Red.extra.invitados_cerca(e.global_position, 40.0):
		_dice.rpc_id(id, e.red_id, f.id)


@rpc("authority", "reliable")
func _dice(quien: int, cual: String) -> void:
	var e = Red.zombis.get(quien)
	if not _en_marcha() or not is_instance_valid(e) or not Fisica.on("limosna"):
		return
	var m := _modulo()
	for f in m.Datos.FRASES:
		if f.id == cual:
			m._decir_frase(e, m._voz_de(e), f)
			return


# ---------------------------------------------------------------- el recaudador

## (anfitrión) Toca visita del recaudador: ¿a un invitado? Se le pregunta si tiene con qué pagar.
func le_toca_a_otro() -> bool:
	var ids := []
	for id in Red.remotos:
		var r: Node3D = Red.extra.remoto(id)
		if r and not r.muerto and r.vehiculo == null:
			ids.append(id)
	if ids.is_empty() or randi() % (ids.size() + 1) == 0 and _cobrador_aqui < PROPIO_CADA:
		_cobrador_aqui += 1
		return false
	_cobrador_aqui = 0
	_pregunto = ids.pick_random()
	_tienes.rpc_id(_pregunto)
	return true


@rpc("authority", "reliable")
func _tienes() -> void:
	if not _en_marcha() or not Fisica.on("limosna"):
		return
	var m: Node3D = Red.mundo
	if m.coche_actual or m.bici_actual or m.en_patio() or m.supervivencia.esta_muerto or SonidoVivo.bajo_techo(m.jugador.global_position):
		return
	if _modulo()._gravable() >= 6:
		_tengo.rpc_id(1)


@rpc("any_peer", "reliable")
func _tengo() -> void:
	var id := multiplayer.get_remote_sender_id()
	if not _anfitrion() or id != _pregunto or is_instance_valid(_modulo()._recaudador):
		return
	_pregunto = 0
	var r: Node3D = Red.extra.remoto(id)
	if r:
		_modulo().aparecer_recaudador(r)


## (anfitrión) Alcanzó a un invitado: que pague.
func cobrar_a(r: Node3D) -> void:
	_debe = r.peer
	_cobra.rpc_id(r.peer)


@rpc("authority", "reliable")
func _cobra() -> void:
	if _en_marcha():
		_paga.rpc_id(1, _modulo().quitar_parte())


@rpc("any_peer", "reliable")
func _paga(cosas: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not _anfitrion() or id != _debe:
		return
	_debe = 0
	var limpio := {}
	for tipo in cosas:
		if tipo is String and Red.mundo.OBJETOS.has(tipo) and cosas[tipo] is int and cosas[tipo] > 0:
			limpio[tipo] = cosas[tipo]
	var m := _modulo()
	if m._recaudador == null and not m._maletines.is_empty():   # cayó antes de que llegara el pago
		var c: Dictionary = m._maletines[-1].contenido
		for tipo in limpio:
			c[tipo] = c.get(tipo, 0) + limpio[tipo]
		return
	m.guardar_botin(limpio)


## Un aviso para ese jugador, esté donde esté.
func avisar(quien: Node3D, texto: String, dura: float) -> void:
	if quien != null and "peer" in quien and _anfitrion():
		_aviso.rpc_id(quien.peer, texto, dura)
	elif is_instance_valid(Red.mundo):
		Red.mundo.mostrar_mensaje(texto, dura)


func auditado() -> void:
	if _anfitrion():
		_aviso.rpc("The inspector has been audited.", 3.0)


@rpc("authority", "reliable")
func _aviso(texto: String, dura: float) -> void:
	if _en_marcha():
		Red.mundo.mostrar_mensaje(texto, dura)


# ---------------------------------------------------------------- el maletín

func hay_maletin(m: Node3D) -> void:
	if _anfitrion():
		_pon.rpc(m.numero, m.global_position)


func sin_maletin(n: int) -> void:
	if is_inside_tree() and _anfitrion():
		_quita.rpc(n)


@rpc("authority", "reliable")
func _pon(n: int, pos: Vector3) -> void:
	if not _en_marcha():
		return
	for e in get_tree().get_nodes_in_group("enemigos") + Red.zombis.values():   # ya no lo lleva en la mano
		if is_instance_valid(e) and e.semilla_aspecto == _modulo().Recaudador.SEMILLA:
			var mano: Node3D = e.find_child("Maletin", true, false)
			if mano:
				mano.visible = false
	_poner(n, pos)


func _poner(n: int, pos: Vector3) -> void:
	var m: Node3D = _modulo()._poner_maletin(pos, {})
	m.numero = n


func _el(n: int) -> Node3D:
	for m in _modulo()._maletines:
		if is_instance_valid(m) and m.numero == n and not m.is_queued_for_deletion():
			return m
	return null


@rpc("authority", "reliable")
func _quita(n: int) -> void:
	var m := _el(n) if _en_marcha() else null
	if m:
		m.queue_free()


## (invitado) Lo abro: el anfitrión me da lo de dentro, si nadie se me adelantó.
func abrir(n: int) -> void:
	_abre.rpc_id(1, n)


@rpc("any_peer", "reliable")
func _abre(n: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	var r: Node3D = Red.extra.remoto(id)
	var m := _el(n) if _anfitrion() else null
	if m == null or r == null or r.global_position.distance_to(m.global_position) > 6.0:
		return
	var dentro: Dictionary = m.contenido
	m.contenido = {}
	m.queue_free()
	_reembolso.rpc_id(id, dentro)


@rpc("authority", "reliable")
func _reembolso(dentro: Dictionary) -> void:
	if not _en_marcha():
		return
	var lista: Array[String] = []
	for tipo in dentro:
		var metidos: int = Red.mundo.recoger(tipo, dentro[tipo])
		if metidos > 0:
			lista.append("%s x%d" % [Red.mundo.OBJETOS[tipo]["nombre"], metidos])
		if metidos < dentro[tipo]:
			Red.mundo.soltar_en_suelo(tipo, dentro[tipo] - metidos)
	Red.mundo.mostrar_mensaje("Tax refund approved: " + (", ".join(lista) if not lista.is_empty() else "it did not fit. It is on the floor."), 5.0)
