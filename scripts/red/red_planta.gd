## La planta nuclear en compañía (MS-10c). Los pasos los da cualquiera, pero quien los apunta es el anfitrión:
## el invitado pide ("un fusible", "la llave"...), el anfitrión mira si toca y contesta, y reparte cómo quedó todo.
## Así dos que lleguen a la vez no gastan ni cobran lo mismo dos veces. Lo que se hace y se ve: scripts/modulos/planta.gd.
extends Node

const CADA_AVANCE := 0.16  # segundos entre avisos de cómo baja la tapa
const CADA_GIRO := 0.2
const SUELTA := 0.9  # segundos sin noticias de la mano de alguien: la soltó

var _manos := {}  # (anfitrión) jugador -> cuándo avisó por última vez de que gira
var _t_avance := 0.0
var _t_giro := 0.0
var _giraba := false


func limpiar() -> void:
	_manos.clear()
	_giraba = false


func _modulo() -> Node3D:
	return Red.mundo.modulo("planta")


## ¿Hay compañía y planta construida en este ordenador?
func _en_marcha() -> bool:
	return Red.extra.en_marcha() and _modulo() != null and _modulo().recinto != null


func _anfitrion() -> bool:
	return Red.es_anfitrion() and _en_marcha()


func estado() -> Dictionary:
	return _modulo().estado_red() if _en_marcha() else {}


func aplicar(d: Dictionary) -> void:
	if not d.is_empty() and _en_marcha():
		_modulo().poner_estado(d, true)


# ---------------------------------------------------------------- los pasos

## (invitado) Quiero dar este paso.
func pedir(que: String, clave := "") -> void:
	if _en_marcha():
		_pide.rpc_id(1, que, clave)


@rpc("any_peer", "reliable")
func _pide(que: String, clave: String) -> void:
	if not Red.es_anfitrion():
		return
	var id := multiplayer.get_remote_sender_id()
	var r: Node3D = Red.extra.remoto(id)
	var bien: bool = _en_marcha() and r != null and not r.muerto and _modulo()._dentro(r.global_position) and _modulo().atender(que, clave)
	_responde.rpc_id(id, que, clave, bien)


@rpc("authority", "reliable")
func _responde(que: String, clave: String, bien: bool) -> void:
	if _en_marcha():
		_modulo().respuesta(que, clave, bien)


## (anfitrión) Algo cambió: que lo sepan todos.
func repartir() -> void:
	if _anfitrion():
		_estado.rpc(_modulo().estado_red())


@rpc("authority", "reliable")
func _estado(d: Dictionary) -> void:
	if Red._para_luego(_estado.bind(d)):
		return
	if _en_marcha():
		_modulo().poner_estado(d, false)


# ---------------------------------------------------------------- la manivela

## (invitado) Tengo (o suelto) la manivela. Se llama en cada fotograma del ataque.
func girar(si: bool, delta: float) -> void:
	if not Red.es_cliente() or not _en_marcha():
		return
	_t_giro -= delta
	if si == _giraba and (not si or _t_giro > 0.0):
		return
	_giraba = si
	_t_giro = CADA_GIRO
	_giro.rpc_id(1, si)


@rpc("any_peer", "unreliable_ordered")
func _giro(si: bool) -> void:
	if not _anfitrion():
		return
	var id := multiplayer.get_remote_sender_id()
	if si:
		_manos[id] = Time.get_ticks_msec()
	else:
		_manos.erase(id)


## (anfitrión) Cuántos invitados giran ahora mismo, de verdad al lado y de pie.
func manos() -> int:
	if not _anfitrion():
		return 0
	var n := 0
	for id in _manos.keys():
		var r: Node3D = Red.extra.remoto(id)
		if r == null or r.muerto or Time.get_ticks_msec() - _manos[id] > SUELTA * 1000.0:
			_manos.erase(id)
		elif _modulo().junto_a_la_manivela(r.global_position, 1.2):
			n += 1
	return n


## (anfitrión) Cómo va la tapa, varias veces por segundo mientras dura el ataque.
func avance(delta: float, progreso: float, ritmo: float, gente: int) -> void:
	if not _anfitrion():
		return
	_t_avance -= delta
	if _t_avance <= 0.0:
		_t_avance = CADA_AVANCE
		_avance.rpc(progreso, ritmo, gente)


@rpc("authority", "unreliable_ordered")
func _avance(progreso: float, ritmo: float, gente: int) -> void:
	if _en_marcha():
		_modulo().poner_avance(progreso, ritmo, gente)


## (anfitrión) Lo que miente el altavoz, a la vez para todos.
func voz(i: int) -> void:
	if _anfitrion():
		_voz.rpc(i)


@rpc("authority", "reliable")
func _voz(i: int) -> void:
	if _en_marcha():
		_modulo().decir_mentira(i)


# ---------------------------------------------------------------- el final

## (anfitrión) La tapa cerró: el final empieza para todos con la misma hoja.
func ganar(resumen: Dictionary) -> void:
	if _anfitrion():
		_final.rpc(resumen)


@rpc("authority", "reliable")
func _final(resumen: Dictionary) -> void:
	if Red._para_luego(_final.bind(resumen)):
		return
	if _en_marcha():
		_modulo().ganar_de_red(resumen)
