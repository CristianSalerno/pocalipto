## Las casas jugando en compañía (MS-20, MS-24): ventanas, agua, baldes, luces, puertas de casas y fuegos apagados se
## ven igual en todos los ordenadores, y lo que uno hace con las manos suena también en los demás.
## Quien cambia algo lo cuenta a los demás; quien entra a media partida recibe todo lo cambiado (estado()).
extends Node

const LEJOS := 14.0  # m: nadie cambia algo de una casa en la que no está
const SONIDOS := ["techos/", "hogar/", "invierno/", "equipo/"]  # las carpetas de donde puede pedir sonidos otro jugador

var _baldes := {}  # (anfitrión) id del jugador -> [litros, calidad] del balde que lleva


func limpiar() -> void:
	_baldes.clear()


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
