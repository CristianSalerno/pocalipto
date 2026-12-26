## Las casas jugando en compañía (MS-20, MS-24): ventanas, agua, baldes, luces, puertas de casas y fuegos apagados se
## ven igual en todos los ordenadores, y lo que uno hace con las manos suena también en los demás.
## Quien cambia algo lo cuenta a los demás; quien entra a media partida recibe todo lo cambiado (estado()).
extends Node

const LEJOS := 14.0  # m: nadie cambia algo de una casa en la que no está
const SONIDOS := ["techos/", "hogar/", "invierno/", "equipo/", "pisadas/"]  # las carpetas de donde puede pedir sonidos otro jugador

var _baldes := {}  # (anfitrión) id del jugador -> [litros, calidad] del balde que lleva
var _por_dar := {}  # (invitado) mueble que acabo de vaciar -> qué hacer si el anfitrión dice que fui el primero


func limpiar() -> void:
	_baldes.clear()
	_por_dar.clear()


func _hogar() -> Node3D:
	return Red.mundo.modulo("hogar") if Red.extra.en_marcha() else null


# ---------------------------------------------------------------- quien entra a media partida

func estado() -> Dictionary:
	var h := _hogar()
	var d: Dictionary = h.guardar() if h else {}
	if d.has("baldes"):
		d["baldes"]["mano"] = []  # el balde que lleva el anfitrión es suyo
	if h and d.has("agua"):  # la partida guardada cierra los grifos; quien entra los encuentra como están
		for k in d["agua"]["fuentes"]:
			for que in ["abierta", "tapon"]:
				if h.agua.datos[k].has(que):
					d["agua"]["fuentes"][k][que] = h.agua.datos[k][que]
	var m: Node3D = Red.mundo.modulo("muebles") if Red.mundo else null
	if m:
		d["muebles"] = m.guardar()
	var c: Node3D = Red.mundo.modulo("casas") if Red.mundo else null
	if c:
		d["casas"] = c.guardar()
		d["casas"].erase("visitadas")  # las que ha visto cada uno son cosa suya
	var luces := {}
	for l in get_tree().get_nodes_in_group("luces"):
		if l.clave.x < 100000:  # (las de las casas nuevas van con su casa)
			luces[l.clave] = l.encendida
	d["luces"] = luces
	d["desmontados"] = Red.mundo.muebles_desmontados.duplicate() if Red.mundo else []
	return d


func aplicar(d: Dictionary) -> void:
	var h := _hogar()
	if h == null or d.is_empty():
		return
	if Red.mundo.modulo("muebles") and d.has("muebles"):
		Red.mundo.modulo("muebles").cargar(d["muebles"])
	if Red.mundo.modulo("casas") and d.has("casas"):
		Red.mundo.modulo("casas").cargar(d["casas"])
	var luces: Dictionary = d.get("luces", {})
	for l in get_tree().get_nodes_in_group("luces"):
		if luces.has(l.clave):
			l.tocada = true  # manda el anfitrión: luces_terror.gd ya no la vuelve a encender por su cuenta
			if l.encendida != luces[l.clave]:
				l.alternar()
	for casilla in d.get("desmontados", []):
		_quitar_mueble(casilla)
	h.cargar(d)


# ---------------------------------------------------------------- lo que cambia

func decir(que: String, clave: String, valor, pos: Vector3) -> void:
	if Red.extra.en_marcha():
		_cambio.rpc(que, clave, valor, pos)


@rpc("any_peer", "reliable")
func _cambio(que: String, clave: String, valor, pos: Vector3) -> void:
	if not pos.is_finite() or clave.length() > 60:
		return
	var id := multiplayer.get_remote_sender_id()
	if Red._para_luego(_aplica.bind(que, clave, valor)):
		return
	if _hogar() == null:
		return
	if id != 1:  # (el anfitrión también cuenta lo que rompen sus infectados, estén donde estén)
		var r: Node3D = Red.extra.remoto(id)
		if r == null or r.global_position.distance_to(pos) > LEJOS:
			return
	if que == "balde" and valor is Array and Red.es_anfitrion():
		if valor.is_empty():
			if Red.mundo.modulo("muebles").rotos.has(clave):  # otro lo agarró un instante antes
				_balde_tarde.rpc_id(id)
				return
			_baldes[id] = _hogar().balde.contenido(clave)
		elif valor.size() == 3:
			_baldes.erase(id)
	_aplica(que, clave, valor)


func _aplica(que: String, clave: String, valor) -> void:
	var h := _hogar()
	if h:
		h.recibir(que, clave, valor)


## (anfitrión) Alguien se fue de la partida con un balde en la mano: queda en el suelo, donde estaba.
func se_fue(id: int) -> void:
	var h := _hogar()
	if h and Red.es_anfitrion() and _baldes.has(id) and is_instance_valid(Red.remotos.get(id)):
		h.balde.abandonar(Red.remotos[id].global_position, _baldes[id][0], _baldes[id][1])
	_baldes.erase(id)


@rpc("authority", "reliable")
func _balde_tarde() -> void:
	var h := _hogar()
	if h and h.balde._lleva:
		h.balde._soltar_manos()
		_otro_antes()


# ---------------------------------------------------------------- lo que solo se lleva uno
# Quien saca algo lo ve al momento y se lo dice al anfitrión, que hace la cuenta: si dos agarran lo mismo a la vez,
# el segundo lo devuelve.

func _otro_antes() -> void:
	Red.mundo.mostrar_mensaje("A comrade was faster.", 2.0)


## El armario de un garage: acabo de meter (+) o sacar (-) algo.
func deposito_mueve(clave: String, tipo: String, cuanto: int) -> void:
	if not Red.extra.en_marcha() or cuanto == 0:
		return
	if Red.es_anfitrion():
		_queda_deposito.rpc(clave, tipo, _hay_deposito(clave, tipo))
	else:
		_mueve_deposito.rpc_id(1, clave, tipo, cuanto)


func _hay_deposito(clave: String, tipo: String) -> int:
	return int(Red.mundo.modulo("pueblos").depositos.get(clave, {}).get(tipo, 0))


@rpc("any_peer", "reliable")
func _mueve_deposito(clave: String, tipo: String, cuanto: int) -> void:
	if not Red.es_anfitrion() or not Red.extra.en_marcha() or Red.mundo.modulo("pueblos") == null:
		return
	if not Red.mundo.OBJETOS.has(tipo) or not Red.mundo.modulo("pueblos").garages.has(clave):
		return
	var queda := _hay_deposito(clave, tipo) + clampi(cuanto, -9999, 9999)
	if queda < 0:
		_devuelve.rpc_id(multiplayer.get_remote_sender_id(), tipo, -queda)
	_queda_deposito.rpc(clave, tipo, maxi(queda, 0))


@rpc("authority", "call_local", "reliable")
func _queda_deposito(clave: String, tipo: String, queda: int) -> void:
	if Red._para_luego(_queda_deposito.bind(clave, tipo, queda)):
		return
	var p: Node3D = Red.mundo.modulo("pueblos")
	if p == null:
		return
	p.deposito_cambia(clave, tipo, queda - _hay_deposito(clave, tipo), false)
	for v in get_tree().get_nodes_in_group("ventana_almacen"):
		v._actualizar()


@rpc("authority", "reliable")
func _devuelve(tipo: String, n: int) -> void:
	if Red.extra.en_marcha() and Red.mundo.OBJETOS.has(tipo):
		Red.mundo.mochila.quitar(Red.mundo.OBJETOS[tipo]["nombre"], n)
		_otro_antes()


## Registré un mueble (ya se ve abierto). "dar" entrega lo que había: solo se llama si nadie lo registró antes.
func registrar(clave: String, dar: Callable) -> void:
	if Red.extra.en_marcha() and not Red.es_anfitrion():
		_por_dar[clave] = dar
		_registro.rpc_id(1, clave)
		return
	Red.mueble_registrado(clave)
	dar.call()


@rpc("any_peer", "reliable")
func _registro(clave: String) -> void:
	if not Red.es_anfitrion() or not Red.extra.en_marcha() or clave.length() > 60:
		return
	var mu: Node3D = Red.mundo.modulo("muebles")
	var antes: bool = (mu != null and mu.registrados.has(clave)) \
			or get_tree().get_nodes_in_group("muebles").any(func(x): return x.registrado and x.clave() == clave)
	if not antes:
		Red._mueble(clave)
		Red._mueble.rpc(clave)
	_te_toca.rpc_id(multiplayer.get_remote_sender_id(), clave, not antes)


## Desmonté un mueble del barrio. "dar" entrega sus materiales, a uno solo.
func desmontar(casilla: Vector2i, dar: Callable) -> void:
	if Red.extra.en_marcha() and not Red.es_anfitrion():
		_por_dar[str(casilla)] = dar
		_desmonto.rpc_id(1, casilla)
		return
	if Red.extra.en_marcha():
		_sin_mueble.rpc(casilla)
	dar.call()


@rpc("any_peer", "reliable")
func _desmonto(casilla: Vector2i) -> void:
	if not Red.es_anfitrion() or not Red.extra.en_marcha():
		return
	var estaba: bool = Red.mundo.desmontables.has(casilla)
	if estaba:
		_quitar_mueble(casilla)
		_sin_mueble.rpc(casilla)
	_te_toca.rpc_id(multiplayer.get_remote_sender_id(), str(casilla), estaba)


@rpc("authority", "reliable")
func _sin_mueble(casilla: Vector2i) -> void:
	if not Red._para_luego(_sin_mueble.bind(casilla)):
		_quitar_mueble(casilla)


func _quitar_mueble(casilla: Vector2i) -> void:
	if Red.mundo.desmontables.has(casilla):
		Red.mundo.quitar_mueble(Red.mundo.desmontables[casilla])


## (invitado) El anfitrión contesta si fui el primero.
@rpc("authority", "reliable")
func _te_toca(clave: String, si: bool) -> void:
	var dar: Callable = _por_dar.get(clave, Callable())
	_por_dar.erase(clave)
	if not Red.extra.en_marcha() or not dar.is_valid():
		return
	if si:
		dar.call()
	else:
		_otro_antes()


# ---------------------------------------------------------------- sonidos de las manos

## Suena aquí y en los ordenadores de los demás, en el mismo punto.
func emitir(nombre: String, p: Vector3, bus: StringName, db := 0.0, tono := 1.0, alcance := 18.0) -> void:
	SonidoVivo.emitir(nombre, p, bus, db, tono, alcance)
	if Red.extra.en_marcha():
		_suena.rpc(nombre, p, bus, db, tono, alcance)


@rpc("any_peer", "unreliable")
func _suena(nombre: String, p: Vector3, bus: StringName, db: float, tono: float, alcance: float) -> void:
	if not Red.extra.en_marcha() or not p.is_finite() or ".." in nombre or nombre.length() > 40 or AudioServer.get_bus_index(bus) < 0:
		return
	if SONIDOS.any(func(s): return nombre.begins_with(s)):
		SonidoVivo.emitir(nombre, p, bus, clampf(db, -40.0, 4.0), clampf(tono, 0.3, 2.0), clampf(alcance, 1.0, 50.0))
