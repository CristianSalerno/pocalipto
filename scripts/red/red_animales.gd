## Animales y mascotas en compañía (MS-15). Cada animal lo lleva UN ordenador: los del campo, el anfitrión; cada
## perro, el de su dueño. Quien lo lleva cuenta a los que están cerca dónde está (6 veces por segundo; 2 si anda
## lejos; casi nada si está quieto) y ellos ven un doble (scripts/3d/animales/animal_remoto.gd).
## Golpes, atropellos, carne, leche y huevos se piden a quien lo lleva, y él los da una sola vez.
extends Node

const Remoto := preload("res://scripts/3d/animales/animal_remoto.gd")
const VER := 68.0
const DEJAR := 84.0
const CERCA := 38.0
const CADA := 1.0 / 6.0
const POR_MENSAJE := 50  # 22 bytes cada uno: cabe en un paquete
const TAM := 22
const SIN_CAMBIO := 1.0  # quieto: uno por segundo
const HASTA_DONDE := 7.0  # metros para faenar u ordeñar

var mios := {}  # número -> animal que llevo yo
var ajenos := {}  # dueño -> {número -> doble}
var vistos := {}  # jugador -> {número -> true}: lo que ya le conté
var _numero := 0
var _t := 0.0
var _vuelta := 0
var _mandado := {}  # número -> [bytes, cuándo]
var _fichas := {}  # número -> última ficha
var _pego := 0  # quién acaba de golpear (ese ya lo vio)
var _huevos: Array = []
var _por_crear := {}  # "dueño:número" -> ya se fue antes de nacer


func limpiar() -> void:
	for d in ajenos.values():
		for a in d.values():
			if is_instance_valid(a):
				a.queue_free()
	for a in mios.values():
		if is_instance_valid(a):
			a.red_id = 0
	for x in [mios, ajenos, vistos, _mandado, _fichas, _por_crear]:
		x.clear()
	_huevos = []


func _koljos() -> Node3D:
	var m: Node = Red.mundo.modulo("animales")
	return m.koljos if m else null


func estado() -> Dictionary:
	if Red.mundo == null:
		return {}
	var k := _koljos()
	var puertas := []
	for p in get_tree().get_nodes_in_group("tranqueras"):
		puertas.append(p.abierta)
	return {"huevos": k.huevos if k else [], "puertas": puertas}


func aplicar(d: Dictionary) -> void:
	if d.is_empty():
		return
	_poner_huevos(d.get("huevos", []))
	var puertas: Array = d.get("puertas", [])
	var aqui := get_tree().get_nodes_in_group("tranqueras")
	for i in mini(puertas.size(), aqui.size()):
		if puertas[i] != aqui[i].abierta:
			aqui[i].mover(puertas[i], aqui[i].to_global(Vector3(0, 0, 1)))


# ---------------------------------------------------------------- para la cabeza de los animales

## (quien lo lleva) El jugador que tiene más cerca.
func mas_cercano(a: Node3D) -> Node3D:
	var mejor: Node3D = Red.mundo.jugador
	if "mia" in a:
		return mejor
	for q in Red.objetivos():
		if q.global_position.distance_squared_to(a.global_position) < mejor.global_position.distance_squared_to(a.global_position):
			mejor = q
	return mejor


## Los invitados que andan a más de tantos metros de aquí.
func lejanos(p: Vector3, radio: float) -> Array:
	var hay := []
	for r in Red.remotos.values():
		if is_instance_valid(r) and not r.muerto and r.global_position.distance_to(p) > radio:
			hay.append(r)
	return hay


## ¿Hay cerca un perro abandonado que lleva otro? (así no salen dos)
func hay_callejero(p: Vector3) -> bool:
	for d in ajenos.values():
		for a in d.values():
			if is_instance_valid(a) and a.es_mascota and not a.mia and a.estado != "muerto" and a.global_position.distance_to(p) < 130.0:
				return true
	return false


# ---------------------------------------------------------------- contar los míos

func _process(delta: float) -> void:
	if not Red.extra.en_marcha():
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = CADA
	_vuelta += 1
	_apuntar()
	for id in vistos.keys():
		if Red.extra.remoto(id) == null:
			vistos.erase(id)
	var ahora := Time.get_ticks_msec() / 1000.0
	var bytes := {}
	for n in mios:
		var a: Node3D = mios[n]
		var b := _empacar(n, a)
		var viejo: Array = _mandado.get(n, [PackedByteArray(), 0.0])
		bytes[n] = [b, b != viejo[0] or ahora - viejo[1] > SIN_CAMBIO]
		if bytes[n][1]:
			_mandado[n] = [b, ahora]
	for id in Red.remotos:
		var r: Node3D = Red.extra.remoto(id)
		if r:
			_contar_a(id, r.global_position, bytes)
	if Red.es_anfitrion():
		var k := _koljos()
		if k and k.huevos != _huevos:
			_huevos = k.huevos.duplicate()
			_llegan_huevos.rpc(_huevos)


func _apuntar() -> void:
	for n in mios.keys():
		var a = mios[n]
		if not is_instance_valid(a) or a.is_queued_for_deletion():
			mios.erase(n)
			_mandado.erase(n)
			_fichas.erase(n)
	for grupo in ["animales", "mascotas", "cadaveres_animales"]:
		for a in get_tree().get_nodes_in_group(grupo):
			if a is Remoto or a.red_id > 0 or a.is_queued_for_deletion():
				continue
			_numero += 1
			a.red_id = _numero
			mios[_numero] = a
	for n in mios:
		var f := _ficha(mios[n])
		if _fichas.has(n) and _fichas[n] != f:
			for id in _quienes(n):
				_cambia_ficha.rpc_id(id, n, f)
		_fichas[n] = f


func _ficha(a: Node3D) -> Dictionary:
	if not "mia" in a:
		return {"ordenada": a.ordenada}
	return {"nombre": a.nombre, "mia": a.mia, "collar": a.con_collar,
		"coche": String(a._coche.name) if a.en_coche and is_instance_valid(a._coche) else ""}


func _contar_a(id: int, donde: Vector3, bytes: Dictionary) -> void:
	if not vistos.has(id):
		vistos[id] = {}
	var v: Dictionary = vistos[id]
	for n in v.keys():
		if not mios.has(n):
			v.erase(n)
			_se_va.rpc_id(id, n)
	var junto := PackedByteArray()
	for n in mios:
		var a: Node3D = mios[n]
		var d := donde.distance_to(a.global_position)
		if not v.has(n):
			if d < VER:
				v[n] = true
				_nace.rpc_id(id, n, {"e": a.especie, "a": a.aspecto, "i": a.infectado, "m": a.estado == "muerto",
					"p": a.global_position, "g": a.rotation.y, "f": _ficha(a), "perro": "mia" in a})
			continue
		if d > DEJAR:
			v.erase(n)
			_se_va.rpc_id(id, n)
			continue
		if not bytes[n][1] or d > CERCA and (_vuelta + n) % 3 != 0 and Time.get_ticks_msec() / 1000.0 - _mandado[n][1] < 0.01 and a.velocity.length() > 0.1:
			continue
		junto.append_array(bytes[n][0])
		if junto.size() >= POR_MENSAJE * TAM:
			_estan.rpc_id(id, junto)
			junto = PackedByteArray()
	if not junto.is_empty():
		_estan.rpc_id(id, junto)


func _animaciones(a: Node3D) -> PackedStringArray:
	return a.modelo.anim.get_animation_list()


func _empacar(n: int, a: Node3D) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(TAM)
	var montado: bool = "en_coche" in a and a.en_coche and is_instance_valid(a._coche)
	var p: Vector3 = a._coche.to_local(a.global_position) if montado else a.global_position
	b.encode_u32(0, n)
	b.encode_float(4, snappedf(p.x, 0.01))
	b.encode_float(8, snappedf(p.y, 0.01))
	b.encode_float(12, snappedf(p.z, 0.01))
	b.encode_s16(16, roundi(wrapf(a.rotation.y, -PI, PI) * 1000.0))
	b.encode_u8(18, clampi(roundi(Vector2(a.velocity.x, a.velocity.z).length() * 10.0), 0, 255))
	var cual := _animaciones(a).find(a.modelo.actual)
	b.encode_u8(19, cual if cual >= 0 else 255)
	b.encode_u8(20, (1 if a.estado in ["huir", "caido", "huye"] else 0) | (2 if "_contento" in a and a._contento > 0.0 else 0))
	return b


## A quiénes les conté ya ese animal.
func _quienes(n: int) -> Array:
	var hay := []
	for id in vistos:
		if vistos[id].has(n) and Red.extra.remoto(id) != null:
			hay.append(id)
	return hay


# Avisos sueltos: los llama animal_3d.gd

func gesto(a: Node3D, cual: String, vel: float) -> void:
	for id in _quienes(a.red_id):
		_hace.rpc_id(id, a.red_id, cual, vel)


func voz(a: Node3D, cual: int, db: float, alcance: float) -> void:
	for id in _quienes(a.red_id):
		if Red.extra.remoto(id).global_position.distance_to(a.global_position) < alcance:
			_dice.rpc_id(id, a.red_id, cual, db, alcance)


func golpeado(a: Node3D, desde: Vector3) -> void:
	for id in _quienes(a.red_id):
		if id != _pego:
			_duele.rpc_id(id, a.red_id, desde)


func tumbado(a: Node3D, vel: Vector3, vy: float, eje: Vector3) -> void:
	for id in _quienes(a.red_id):
		if id != _pego:
			_cae.rpc_id(id, a.red_id, vel, vy, eje)


func muerto(a: Node3D) -> void:
	for id in _quienes(a.red_id):
		_muere.rpc_id(id, a.red_id)


# ---------------------------------------------------------------- los de otros

func _doble(n: int) -> Node3D:
	var a = ajenos.get(multiplayer.get_remote_sender_id(), {}).get(n)
	return a if is_instance_valid(a) else null


@rpc("any_peer", "reliable")
func _nace(n: int, d: Dictionary) -> void:
	var quien := multiplayer.get_remote_sender_id()
	if not Red.extra.en_marcha() or not Remoto.DATOS.LISTA.has(d.get("e", "")):
		return
	# Los animales del campo solo los pone el anfitrión; un invitado, solo su perro
	if quien != 1 and not (d.get("perro", false) and String(d["e"]).begins_with("perro_")):
		return
	if not ajenos.has(quien):
		ajenos[quien] = {}
	var clave := "%d:%d" % [quien, n]
	_por_crear[clave] = d
	Reparto.encargar(_crear.bind(quien, n, clave), Reparto.por_distancia(Reparto.NORMAL, d["p"], Red.mundo.jugador))


func _crear(quien: int, n: int, clave: String) -> void:
	if not _por_crear.has(clave) or not Red.extra.en_marcha() or not ajenos.has(quien):
		return
	var d: Dictionary = _por_crear[clave]
	_por_crear.erase(clave)
	_quitar(quien, n)
	var a := Remoto.new()
	a.dueno = quien
	a.numero = n
	a.preparar(Red.mundo, d["e"], int(d["a"][0]), d["i"], int(d["a"][1]))
	if d["perro"]:
		a.volverse_mascota()
	Red.mundo.add_child(a)
	a.colocar(d["p"], d["g"])
	a.aplicar_ficha(d["f"])
	if d["m"]:
		a.morir_de_verdad(true)
	ajenos[quien][n] = a


func _quitar(quien: int, n: int) -> void:
	var a = ajenos.get(quien, {}).get(n)
	if is_instance_valid(a):
		Reparto.borrar(a)
	if ajenos.has(quien):
		ajenos[quien].erase(n)


## Un jugador se fue: sus animales también.
func se_fue(quien: int) -> void:
	for n in ajenos.get(quien, {}).keys():
		_quitar(quien, n)
	ajenos.erase(quien)
	vistos.erase(quien)


@rpc("any_peer", "reliable")
func _se_va(n: int) -> void:
	var quien := multiplayer.get_remote_sender_id()
	_por_crear.erase("%d:%d" % [quien, n])
	_quitar(quien, n)


@rpc("any_peer", "reliable")
func _cambia_ficha(n: int, f: Dictionary) -> void:
	var a := _doble(n)
	if a:
		a.aplicar_ficha(f)
	else:
		var clave := "%d:%d" % [multiplayer.get_remote_sender_id(), n]
		if _por_crear.has(clave):
			_por_crear[clave]["f"] = f


@rpc("any_peer", "unreliable_ordered")
func _estan(b: PackedByteArray) -> void:
	for i in range(0, b.size() - TAM + 1, TAM):
		var a := _doble(b.decode_u32(i))
		if a == null:
			continue
		var p := Vector3(b.decode_float(i + 4), b.decode_float(i + 8), b.decode_float(i + 12))
		if not p.is_finite():
			continue
		var lista := _animaciones(a)
		var cual := b.decode_u8(i + 19)
		a.recibir(p, b.decode_s16(i + 16) / 1000.0, b.decode_u8(i + 18) / 10.0, lista[cual] if cual < lista.size() else "quieto", b.decode_u8(i + 20))


@rpc("any_peer", "reliable")
func _hace(n: int, cual: String, vel: float) -> void:
	var a := _doble(n)
	if a and a.estado != "muerto" and a.modelo.anim.has_animation(cual):
		a.modelo.gesto(cual, 0.1, clampf(vel, 0.2, 4.0))


@rpc("any_peer", "unreliable")
func _dice(n: int, cual: int, db: float, alcance: float) -> void:
	var a := _doble(n)
	if a:
		a.sonar(cual, db, alcance)


@rpc("any_peer", "reliable")
func _duele(n: int, desde: Vector3) -> void:
	var a := _doble(n)
	if a:
		a.doler(desde)


@rpc("any_peer", "reliable")
func _cae(n: int, vel: Vector3, vy: float, eje: Vector3) -> void:
	var a := _doble(n)
	if a and vel.is_finite():
		a.tumbar(vel.limit_length(45.0), clampf(vy, 0.0, 12.0), eje if eje.is_normalized() else Vector3.RIGHT)


@rpc("any_peer", "reliable")
func _muere(n: int) -> void:
	var a := _doble(n)
	if a:
		a.morir_de_verdad(false)
	else:
		var clave := "%d:%d" % [multiplayer.get_remote_sender_id(), n]
		if _por_crear.has(clave):
			_por_crear[clave]["m"] = true


# ---------------------------------------------------------------- pedirle algo a quien lo lleva

func pegar(a: Node3D, dano: float, desde: Vector3) -> void:
	_pega.rpc_id(a.dueno, a.numero, dano, desde)


@rpc("any_peer", "reliable")
func _pega(n: int, dano: float, desde: Vector3) -> void:
	var a = mios.get(n)
	if not is_instance_valid(a) or not is_finite(dano) or not desde.is_finite():
		return
	_pego = multiplayer.get_remote_sender_id()
	a.recibir_golpe(clampf(dano, 0.0, 600.0), desde)
	_pego = 0


func atropellar(a: Node3D, previa: Vector3, n: Vector3, golpe: float, v: Node3D, punto: Vector3) -> void:
	_atropella.rpc_id(a.dueno, a.numero, previa, n, golpe, String(v.name), punto)


@rpc("any_peer", "reliable")
func _atropella(n: int, previa: Vector3, normal: Vector3, golpe: float, vehiculo: String, punto: Vector3) -> void:
	var a = mios.get(n)
	if not is_instance_valid(a) or not previa.is_finite() or not normal.is_finite() or not is_finite(golpe) or not punto.is_finite():
		return
	golpe = clampf(golpe, 0.0, 60.0)
	_pego = multiplayer.get_remote_sender_id()
	var v: Node3D = Red.mundo.vehiculo_llamado(vehiculo)
	if v:
		a.atropellado(previa.limit_length(45.0), normal.limit_length(1.0), golpe, v, punto)
	else:
		a.recibir_golpe(golpe * 9.0, punto)
	_pego = 0


func acariciar(a: Node3D) -> void:
	_mima.rpc_id(a.dueno, a.numero)


@rpc("any_peer", "reliable")
func _mima(n: int) -> void:
	var a = mios.get(n)
	if not is_instance_valid(a) or a.estado in ["muerto", "huir", "caido", "pelea"]:
		return
	if "_contento" in a:
		a._contento = 5.0
		a._ladrido(-4.0)
		return
	a._parar()
	a._veces = 24
	a._cambiar("pastar")
	a._t_gesto = 5.0 if a.especie == "vaca" else 1.6
	a.modelo.poner("quieto", 0.3)
	a._hablar(0, -2.0, 22.0)


func pedir(a: Node3D, que: String) -> void:
	_pide.rpc_id(a.dueno, a.numero, que)


@rpc("any_peer", "reliable")
func _pide(n: int, que: String) -> void:
	var a = mios.get(n)
	var id := multiplayer.get_remote_sender_id()
	var r: Node3D = Red.extra.remoto(id)
	if not is_instance_valid(a) or a.is_queued_for_deletion() or r == null or "mia" in a:
		return
	if r.global_position.distance_to(a.global_position) > HASTA_DONDE:
		return
	if que == "faenar" and a.estado == "muerto" and not a.infectado and not a._repartido:
		a._repartido = true
		_toma.rpc_id(id, a.datos.da, "")
		a.remove_from_group("interactuables")
		Reparto.borrar(a)
	elif que == "ordenar" and a.especie == "vaca" and a.esta_vivo() and a.ordenada != Red.mundo.reloj.dia:
		a.ordenada = Red.mundo.reloj.dia
		a._hablar(0, 0.0, 24.0)
		_toma.rpc_id(id, {"leche": 1}, "")


## (invitado) Lo que me tocó. Lo que no cabe cae al suelo.
@rpc("authority", "reliable")
func _toma(cosas: Dictionary, texto: String) -> void:
	if not Red.extra.en_marcha():
		return
	var m: Node3D = Red.mundo
	for tipo in cosas:
		var n: int = cosas[tipo]
		var metidos: int = m.recoger(tipo, n)
		if metidos < n:
			m.soltar_en_suelo(tipo, n - metidos)
		if metidos > 0:
			m.mostrar_mensaje(texto if texto != "" else "+%d %s" % [metidos, m.OBJETOS[tipo]["nombre"]], 2.2, "botin")


# ---------------------------------------------------------------- la granja: huevos y tranqueras

func pedir_huevos(nido: int) -> void:
	Red.mundo.jugador.gesto_abajo = false
	Red.mundo.jugador.gesto_mano = 0.8
	_pide_huevos.rpc_id(1, nido)


@rpc("any_peer", "reliable")
func _pide_huevos(nido: int) -> void:
	if not Red.es_anfitrion() or not Red.extra.en_marcha():
		return
	var k := _koljos()
	if k == null or nido < 0 or nido >= k.huevos.size() or not k.huevos[nido]:
		return
	k.huevos[nido] = false
	k._nidos[nido].refrescar()
	_toma.rpc_id(multiplayer.get_remote_sender_id(), {"huevo": 2}, "+2 Egg. The hen will file a complaint.")


@rpc("authority", "reliable")
func _llegan_huevos(lista: Array) -> void:
	if Red.extra.en_marcha():
		_poner_huevos(lista)


func _poner_huevos(lista: Array) -> void:
	var k := _koljos()
	if k == null or lista.size() != k.huevos.size():
		return
	for i in lista.size():
		k.huevos[i] = lista[i]
	for nido in k._nidos:
		nido.refrescar()


func tranquera(t: Node3D, desde: Vector3) -> void:
	if Red.extra.en_marcha():
		_mueve_tranquera.rpc(get_tree().get_nodes_in_group("tranqueras").find(t), t.abierta, desde)


@rpc("any_peer", "reliable")
func _mueve_tranquera(cual: int, abrir: bool, desde: Vector3) -> void:
	var hay := get_tree().get_nodes_in_group("tranqueras")
	if cual >= 0 and cual < hay.size() and hay[cual].abierta != abrir:
		hay[cual].mover(abrir, desde)
