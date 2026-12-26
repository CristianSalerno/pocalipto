## Revisar cuerpos en compañía. Qué lleva cada caído lo sortea el anfitrión y se lo cuenta a todos; quien saca algo
## se lo dice al anfitrión, que lo descuenta una sola vez: si dos agarran lo mismo a la vez, el segundo lo devuelve.
extends Node


func limpiar() -> void:
	pass


func _modulo() -> Node3D:
	return Red.mundo.modulo("botin") if Red.extra.en_marcha() else null


func estado() -> Dictionary:
	if Red.mundo == null or Red.mundo.modulo("botin") == null:
		return {}
	var l := []
	for c in Red.mundo.modulo("botin").cuerpos:
		if not c.maletero.is_empty():
			l.append(_carta(c))
	return {"cuerpos": l}


func aplicar(d: Dictionary) -> void:
	for x in d.get("cuerpos", []):
		_poner(0, x)


func _carta(c: Node3D) -> Array:
	return [c.numero, c.global_position, String(c.datos.nombre), c.maletero.duplicate(), c.ficha.duplicate()]


## (anfitrión) Acaba de caer uno. red_id = el número del infectado, para que cada uno lo una al que ya vio caer.
func nuevo(c: Node3D, red_id: int) -> void:
	if Red.es_anfitrion() and _modulo():
		_poner.rpc(red_id, _carta(c))


@rpc("authority", "reliable")
func _poner(red_id: int, x: Array) -> void:
	if Red._para_luego(_poner.bind(red_id, x)):
		return
	if _modulo():
		_modulo().poner_de_red(red_id, x[0], x[1], x[2], x[3], x[4])


func sacado(c: Node3D, tipo: String, n: int) -> void:
	if _modulo() == null or not Red.activa() or n <= 0:
		return
	if Red.es_anfitrion():
		_queda.rpc(c.numero, c.maletero)
	else:
		_saque.rpc_id(1, c.numero, tipo, n)


func revisado(c: Node3D) -> void:
	if _modulo() == null or not Red.activa():
		return
	if Red.es_anfitrion():
		_queda.rpc(c.numero, c.maletero)
	else:
		_saque.rpc_id(1, c.numero, "", 0)


@rpc("any_peer", "reliable")
func _saque(numero: int, tipo: String, n: int) -> void:
	if not Red.es_anfitrion() or _modulo() == null:
		return
	var quien := multiplayer.get_remote_sender_id()
	var c: Node3D = _modulo().cuerpo_numero(numero)
	var hay := int(c.maletero.get(tipo, 0)) if c else 0
	n = maxi(n, 0)
	if n > hay:
		_devuelve.rpc_id(quien, tipo, n - hay)
	if c:
		if hay > 0 and n > 0:
			c.quitar(tipo, mini(n, hay))
		c.marcar_revisado()
		_queda.rpc(numero, c.maletero)


@rpc("authority", "reliable")
func _queda(numero: int, contenido: Dictionary) -> void:
	if Red._para_luego(_queda.bind(numero, contenido)):
		return
	var c: Node3D = _modulo().cuerpo_numero(numero) if _modulo() else null
	if c:
		c.maletero = contenido
		c.marcar_revisado()


## (invitado) Otro lo había agarrado un instante antes.
@rpc("authority", "reliable")
func _devuelve(tipo: String, n: int) -> void:
	var o: Dictionary = load("res://datos/objetos.gd").OBJETOS
	if Red.extra.en_marcha() and o.has(tipo):
		Red.mundo.mochila.quitar(o[tipo]["nombre"], n)
		Red.mundo.mostrar_mensaje("A comrade was faster.", 2.0)


## (anfitrión) El cuerpo se quita del suelo.
func fuera(c: Node3D) -> void:
	if Red.es_anfitrion() and _modulo():
		_fuera.rpc(c.numero)


@rpc("authority", "reliable")
func _fuera(numero: int) -> void:
	if Red._para_luego(_fuera.bind(numero)):
		return
	var c: Node3D = _modulo().cuerpo_numero(numero) if _modulo() else null
	if c:
		_modulo().retirar(c)


# ---------------------------------------------------------------- desmembrar (scripts/3d/caido.gd)

## Le he arrancado algo a un cuerpo: que lo vean los demás.
func cortado(caido: Node3D, hueso: String, hacia: Vector3) -> void:
	if caido.red_id == 0 or _modulo() == null or not Red.activa():
		return
	if Red.es_anfitrion():
		_corte.rpc(caido.red_id, hueso, hacia)
	else:
		_corte_mio.rpc_id(1, caido.red_id, hueso, hacia)


@rpc("any_peer", "reliable")
func _corte_mio(red_id: int, hueso: String, hacia: Vector3) -> void:
	if not Red.es_anfitrion() or not hacia.is_finite():
		return
	_cortar(red_id, hueso, hacia)
	for id in Red.remotos:
		if id != multiplayer.get_remote_sender_id():
			_corte.rpc_id(id, red_id, hueso, hacia)


@rpc("authority", "reliable")
func _corte(red_id: int, hueso: String, hacia: Vector3) -> void:
	_cortar(red_id, hueso, hacia)


func _cortar(red_id: int, hueso: String, hacia: Vector3) -> void:
	if _modulo() == null:
		return
	for c in get_tree().get_nodes_in_group("caidos"):
		if c.red_id == red_id:
			c.cortar(hueso, hacia)
			return
