## La gente viva en compañía (P3-59): supervivientes, aliados y sus refugios.
## Los mueve el anfitrión; cada invitado ve muñecos ("remoto") que siguen lo que él manda diez veces por segundo.
## Hablar es de uno en uno: el invitado pide turno, conversa con su muñeco (la mochila es la suya) y va contando lo que
## cambia (confianza, regalos, lo que le queda para cambiar y las órdenes). La confianza es una sola para todo el grupo;
## un aliado sigue a quien se lo pidió. El baúl de un refugio lo reparte el anfitrión, como el almacén (red_base.gd).
extends Node

const RADIO := 130.0  # metros alrededor de cada invitado en los que se manda a la gente
const POR_ENVIO := 8  # personas por mensaje (que quepan en un paquete)
const OLVIDO := 3000  # ms sin noticias para quitar un muñeco
const LEJOS_CHARLA := 9.0  # si el que habla se aleja más, se acabó la conversación

var _t := 0.0
var _t_turnos := 0.0
var _visto := {}  # número en la lista -> cuándo se supo de él
var _munecos := {}  # número en la lista -> muñeco
var _encargados := {}  # muñecos que están en la cola de Reparto
var _pedido := 0  # cuándo pedí hablar con alguien


func limpiar() -> void:
	_visto.clear()
	_munecos.clear()
	_encargados.clear()


func _hay() -> bool:
	return Red.extra.en_marcha()


func _lista() -> Array:
	return load("res://datos/supervivientes.gd").todos()


func _numero(nombre: String) -> int:
	var l := _lista()
	for i in l.size():
		if l[i]["nombre"] == nombre:
			return i
	return -1


func persona(nombre: String) -> Node3D:
	for s in get_tree().get_nodes_in_group("supervivientes"):
		if s.nombre == nombre and not s.is_queued_for_deletion():
			return s
	return null


func _refugio(nombre: String) -> Node3D:
	for r in get_tree().get_nodes_in_group("refugios"):
		if r.dueno_nombre == nombre:
			return r
	return null


## El personaje de un jugador en este ordenador.
func _de(id: int) -> Node3D:
	return Red.mundo.jugador if id == Red.mi_id() else Red.extra.remoto(id)


# ---------------------------------------------------------------- entrar

func estado() -> Dictionary:
	var d := {}
	for r in get_tree().get_nodes_in_group("refugios"):
		d[r.dueno_nombre] = r.para_red()
	return d


func aplicar(d: Dictionary) -> void:
	for nombre in d:
		var r := _refugio(nombre)
		if r:
			r.poner_de_red(d[nombre])


## (anfitrión) Se fue alguien: suelta la conversación y sus aliados se quedan donde están, de guardia.
func se_fue(id: int) -> void:
	if not Red.es_anfitrion() or not _hay():
		return
	for s in get_tree().get_nodes_in_group("supervivientes"):
		if s.ocupado_con == id:
			s.liberar()
		if s.aliado and s.lider == id:
			s.vigilar_aqui()
			s.decir("They're gone... I'll wait here, comrade.", 3.0)


# ---------------------------------------------------------------- moverlos

func _process(delta: float) -> void:
	if not _hay():
		return
	if Red.es_cliente():
		_olvidar()
		return
	_t -= delta
	_t_turnos -= delta
	if _t_turnos <= 0.0:
		_t_turnos = 1.0
		_revisar_turnos()
	if _t > 0.0 or Red.remotos.is_empty():
		return
	_t = 0.1
	var lote := []
	for s in get_tree().get_nodes_in_group("supervivientes"):
		if Red.extra.invitados_cerca(s.global_position, RADIO).is_empty():
			continue
		var bits := int(s.aliado) | int(s.enfadado) << 1 | int(s.ayudado) << 2
		lote.append([_numero(s.nombre), s.global_position, s.mirando, s.estado, bits, s.confianza, s.salud, s.lider, s.orden])
		if lote.size() == POR_ENVIO:
			_gente.rpc(lote)
			lote = []
	if not lote.is_empty():
		_gente.rpc(lote)


func _revisar_turnos() -> void:
	for s in get_tree().get_nodes_in_group("supervivientes"):
		if s.ocupado_con > 1:
			var j := _de(s.ocupado_con)
			if j == null or j.global_position.distance_to(s.global_position) > LEJOS_CHARLA:
				s.liberar()


@rpc("authority", "unreliable")
func _gente(lote: Array) -> void:
	if not _hay():
		return
	for d in lote:
		var i: int = d[0]
		if i < 0 or i >= _lista().size():
			continue
		_visto[i] = Time.get_ticks_msec()
		var s = _munecos.get(i)
		if is_instance_valid(s):
			if not s.muerto:
				s.objetivo_red(d)
		elif not _encargados.has(i):
			if Reparto.activo():
				_encargados[i] = true
				Reparto.encargar(_crear.bind(i, d), Reparto.por_distancia(Reparto.NORMAL, d[1], Red.mundo.jugador))
			else:
				_crear(i, d)


func _crear(i: int, d: Array) -> void:
	_encargados.erase(i)
	if not _hay():
		return
	var p: Dictionary = _lista()[i]
	var s := CharacterBody3D.new()
	s.set_script(load(p.get("guion", "res://scripts/3d/superviviente_3d.gd")))
	s.remoto = true
	s.position = d[1]
	s.mundo = Red.mundo
	s.jugador = Red.mundo.jugador
	s.nombre = p["nombre"]
	s.ropa = p["ropa"]
	s.pantalon = p["pantalon"]
	s.sin_gafas = not p["gafas"]
	s.frases = p["frases"]
	s.refugio = _refugio(p["nombre"])
	Red.mundo.add_child(s)
	_munecos[i] = s
	s.objetivo_red(d)


func _olvidar() -> void:
	var ahora := Time.get_ticks_msec()
	for i in _munecos.keys():
		var s = _munecos[i]
		if not is_instance_valid(s):
			_munecos.erase(i)
		elif ahora - _visto.get(i, ahora) > OLVIDO and not s.muerto and not s.hablo_yo:
			s.remove_from_group("supervivientes")
			s.remove_from_group("interactuables")
			s.queue_free()
			_munecos.erase(i)


# ---------------------------------------------------------------- lo que se ve y se oye

## Alguien de los vivos dice algo: lo oyen los que están cerca (y a quien acompaña).
func dice(s: Node3D, frase: String, segundos: float) -> void:
	if not _hay():
		return
	if Red.es_anfitrion():
		_dice.rpc(s.nombre, frase, segundos)
	else:
		_pide_decir.rpc_id(1, s.nombre, frase.left(200), segundos)


@rpc("any_peer", "reliable")
func _pide_decir(nombre: String, frase: String, segundos: float) -> void:
	var s := _mio(nombre)
	if s == null:
		return
	s.decir_aqui(frase, segundos)
	for id in Red.remotos:
		if id != multiplayer.get_remote_sender_id():
			_dice.rpc_id(id, nombre, frase, segundos)


@rpc("authority", "reliable")
func _dice(nombre: String, frase: String, segundos: float) -> void:
	var s := persona(nombre) if _hay() else null
	if s:
		s.decir_aqui(frase, segundos)


## (anfitrión) Un gesto suelto: "golpe", "saludo", "alegria", "susto" o "muere".
func gesto(s: Node3D, cual: String) -> void:
	if Red.es_anfitrion() and _hay():
		if cual == "muere":
			_muere.rpc(s.nombre)
		else:
			_gesto.rpc(s.nombre, cual)


@rpc("authority", "unreliable")
func _gesto(nombre: String, cual: String) -> void:
	var s := persona(nombre) if _hay() else null
	if s:
		s.gesto_de_red(cual)


@rpc("authority", "reliable")
func _muere(nombre: String) -> void:
	var s := persona(nombre) if _hay() else null
	if s and s.remoto:
		s._morir()


## (invitado) Le he dado con una bala a alguien: el anfitrión le quita la salud y decide cómo se lo toma.
func disparo(s: Node3D, dano: float, desde: Vector3) -> void:
	if _hay():
		_disparo.rpc_id(1, s.nombre, dano, desde)


@rpc("any_peer", "reliable")
func _disparo(nombre: String, dano: float, desde: Vector3) -> void:
	var s := _mio(nombre)
	var j := _de(multiplayer.get_remote_sender_id())
	if s and j and desde.is_finite() and is_finite(dano):
		s.recibir_golpe(clampf(dano, 0.0, 500.0), desde, j)


# ---------------------------------------------------------------- hablar

## (anfitrión) Esa persona, si la muevo yo y sigue viva.
func _mio(nombre: String) -> Node3D:
	if not Red.es_anfitrion() or not _hay():
		return null
	var s := persona(nombre)
	return s if s and not s.muerto else null


## (anfitrión) ...y además el que manda el mensaje es quien tiene el turno de hablar con ella.
func _hablando_con(nombre: String) -> Node3D:
	var s := _mio(nombre)
	return s if s and s.ocupado_con == multiplayer.get_remote_sender_id() else null


## (invitado) Quiero hablar con esa persona.
func pedir_charla(s: Node3D) -> void:
	if Time.get_ticks_msec() - _pedido < 800:
		return
	_pedido = Time.get_ticks_msec()
	_pide_charla.rpc_id(1, s.nombre)


@rpc("any_peer", "reliable")
func _pide_charla(nombre: String) -> void:
	var quien := multiplayer.get_remote_sender_id()
	var s := _mio(nombre)
	var j := _de(quien)
	if s == null or j == null or s.enfadado or s.estado == "huir":
		return
	if s.ocupado_con != 0:
		_charla_no.rpc_id(quien, nombre)
		return
	s.empezar_charla(quien, j)
	_charla_si.rpc_id(quien, nombre, [s.confianza, s.salud, s.ayudado, s.aliado, s.orden, s.punto_guardia], s.conversacion.memoria())


@rpc("authority", "reliable")
func _charla_no(nombre: String) -> void:
	if _hay():
		Red.mundo.mostrar_mensaje("%s is busy talking to a comrade." % nombre, 2.0)


@rpc("authority", "reliable")
func _charla_si(nombre: String, datos: Array, memoria: Array) -> void:
	_pedido = 0
	var s := persona(nombre) if _hay() else null
	if s == null or Red.mundo.supervivencia.esta_muerto:
		_fin_charla.rpc_id(1, nombre)
		return
	s.abrir_charla_de_red(datos, memoria)


## (invitado) Lo que ha cambiado hablando: cuánto sube la confianza, cuánto le he curado, y lo que recuerda.
func charla_cambio(s: Node3D, confianza: int, cura: float) -> void:
	if _hay():
		_charla_cambio.rpc_id(1, s.nombre, confianza, cura, s.ayudado, s.enfadado, s.conversacion.memoria())


@rpc("any_peer", "reliable")
func _charla_cambio(nombre: String, confianza: int, cura: float, ayudado: bool, enfadado: bool, memoria: Array) -> void:
	var s := _hablando_con(nombre)
	if s == null:
		return
	s.confianza = clampi(s.confianza + confianza, -100, 100)
	s.salud = clampf(s.salud + cura, 0.0, 100.0)
	s.ayudado = ayudado
	s.enfadado = enfadado
	s.conversacion.recordar(memoria)


## (invitado) Una orden o una reacción: "aliarse", "separarse", "seguir", "vigilar", "construir", "huir", "alegria" o "susto".
func orden(s: Node3D, cual: String) -> void:
	if _hay():
		_orden.rpc_id(1, s.nombre, cual)


@rpc("any_peer", "reliable")
func _orden(nombre: String, cual: String) -> void:
	var quien := multiplayer.get_remote_sender_id()
	var s := _mio(nombre)
	var j := _de(quien)
	if s == null or j == null:
		return
	if cual == "huir":  # (también si está enfadado y te acercas a hablarle: sin turno)
		s.jugador = j
		s.huir_de_ti()
		return
	if cual == "curar":  # le ha puesto una venda
		if j.global_position.distance_to(s.global_position) < 4.0:
			s.curado()
		return
	if s.ocupado_con != quien:
		return
	match cual:
		"aliarse":
			s.hacerse_aliado()
		"separarse":
			s.dejar_de_ser_aliado()
		"seguir":
			s.seguirte()
		"vigilar":
			s.vigilar_aqui()
		"construir":
			s.construir_aqui()
		"alegria":
			s.alegrarse()
		"susto":
			s.asustarse()
	if cual in ["aliarse", "seguir", "vigilar", "construir"]:
		s.lider = quien
		s.jugador = j
		s._rotular()


func fin_charla(s: Node3D) -> void:
	if _hay():
		_fin_charla.rpc_id(1, s.nombre)


@rpc("any_peer", "reliable")
func _fin_charla(nombre: String) -> void:
	var s := _hablando_con(nombre)
	if s:
		s.liberar()


# ---------------------------------------------------------------- refugios

## Alguien ha robado esto del baúl (en su mochila ya está). El anfitrión comprueba que lo hubiera.
func robado(r: Node3D, cosas: Dictionary) -> void:
	if not _hay():
		return
	if Red.es_anfitrion():
		baul(r)
	else:
		_roba.rpc_id(1, r.dueno_nombre, cosas)


@rpc("any_peer", "reliable")
func _roba(nombre: String, cosas: Dictionary) -> void:
	var r := _refugio(nombre) if Red.es_anfitrion() and _hay() else null
	if r == null:
		return
	var quien := multiplayer.get_remote_sender_id()
	var total := 0
	for letra in cosas:
		var pide := maxi(int(cosas[letra]), 0)
		var hay := mini(pide, int(r.baul.get(letra, 0)))
		Red.extra.base.devolver(quien, letra, pide - hay)
		total += hay
		if hay > 0:
			r.baul[letra] -= hay
			if r.baul[letra] <= 0:
				r.baul.erase(letra)
	r.robado_sin_saber += total
	baul(r)
	if total > 0 and _de(quien):
		r.comprobar_si_te_ven(_de(quien))


## (anfitrión) Así queda el baúl.
func baul(r: Node3D) -> void:
	if Red.es_anfitrion() and _hay():
		_baul.rpc(r.dueno_nombre, r.baul)


@rpc("authority", "reliable")
func _baul(nombre: String, cosas: Dictionary) -> void:
	if Red._para_luego(_baul.bind(nombre, cosas)):
		return
	var r := _refugio(nombre)
	if r:
		r.baul = cosas.duplicate()


## (anfitrión) El dueño ha terminado una pieza.
func pieza_puesta(r: Node3D, i: int) -> void:
	if Red.es_anfitrion() and _hay():
		_pieza.rpc(r.dueno_nombre, i)


@rpc("authority", "reliable")
func _pieza(nombre: String, i: int) -> void:
	if Red._para_luego(_pieza.bind(nombre, i)):
		return
	var r := _refugio(nombre)
	if r:
		r.poner_pieza(i)


## (invitado) He desmontado una pieza de su refugio (la pieza ya la quita scripts/red.gd): el dueño puede verme.
func pieza_robada(r: Node3D) -> void:
	if _hay():
		_pieza_robada.rpc_id(1, r.dueno_nombre)


@rpc("any_peer", "reliable")
func _pieza_robada(nombre: String) -> void:
	var r := _refugio(nombre) if Red.es_anfitrion() and _hay() else null
	var j := _de(multiplayer.get_remote_sender_id())
	if r and j:
		r.falta_una_pieza(j)
