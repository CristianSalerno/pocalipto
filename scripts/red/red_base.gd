## La base en compañía (P3-59): almacén, huerto, lámparas, daños y arreglos de la obra, búnker y objetos del suelo.
## Manda el anfitrión. El invitado hace lo suyo al momento y se lo cuenta; si otro llegó antes (los dos sacan la misma
## lata), el anfitrión se lo descuenta: nada se duplica. Lo que cambia mientras alguien carga el mundo se guarda
## con Red._para_luego y se le aplica al terminar.
extends Node

const CERCA_VEHICULO := 130.0

var _t_vehiculos := 0.0
var _encargados := {}  # vehículos que están en la cola de Reparto


func limpiar() -> void:
	_t_vehiculos = 0.0
	_encargados.clear()


## ÚNICO sitio donde nace un vehículo que trajo otro (un garaje o un pueblo que yo no pisé, o uno que acaba de poner
## el anfitrión con Red.vehiculo_nuevo): lo que se sabe de él está en Red.vehiculos, y se crea al acercarse,
## repartido entre fotogramas. Por eso no hay autos dobles, entre uno cuando entre.
func _process(delta: float) -> void:
	_t_vehiculos -= delta
	if _t_vehiculos > 0.0 or not _hay():
		return
	_t_vehiculos = 0.25
	var j: Vector3 = Red.mundo.jugador.global_position
	for nombre in Red.vehiculos:
		var p: Vector3 = Red.vehiculos[nombre].get("p", Vector3.INF)
		if not _encargados.has(nombre) and Vector2(p.x - j.x, p.z - j.z).length() < CERCA_VEHICULO \
				and Red.mundo.vehiculo_llamado(nombre) == null:
			_encargados[nombre] = true
			Reparto.encargar(_crear_vehiculo.bind(nombre), Reparto.por_distancia(Reparto.NORMAL, p, Red.mundo.jugador))


func _crear_vehiculo(nombre: String) -> void:
	_encargados.erase(nombre)
	if _hay() and Red.vehiculos.has(nombre) and Red.mundo.vehiculo_llamado(nombre) == null:
		Red.mundo.crear_vehiculo_guardado(nombre, Red.vehiculos[nombre])


func _hay() -> bool:
	return Red.extra.en_marcha()


## ¿Hay que contarlo? (no mientras se aplica lo que ha dicho otro)
func _cuento() -> bool:
	return _hay() and not Red.aplicando


func estado() -> Dictionary:
	var m: Node = Red.mundo
	var huertos := []
	for p in get_tree().get_nodes_in_group("huertos"):
		if not p.is_queued_for_deletion() and p.plantado:
			huertos.append([p.casilla, p.nivel, p.cultivo_guardar()])
	return {"almacen": m.almacen.duplicate(), "notas": m.notas_almacen.duplicate(), "huertos": huertos,
		"cavadas": m.bunker.excavadas.keys(), "revestidas": m.bunker.revestidas.keys()}


## (invitado) Antes de poner la obra: el búnker tiene que estar cavado.
func aplicar_antes(d: Dictionary) -> void:
	Red.mundo.bunker.excavadas.clear()
	Red.mundo.bunker.revestidas.clear()
	Red.mundo.bunker.cargar(d.get("cavadas", []), d.get("revestidas", []))


func aplicar(d: Dictionary) -> void:
	Red.mundo.almacen = d.get("almacen", {}).duplicate()
	Red.mundo.notas_almacen = d.get("notas", []).duplicate()
	for h in d.get("huertos", []):
		_poner_huerto(h[0], h[1], h[2])


# ---------------------------------------------------------------- "un compañero fue más rápido"

## (anfitrión) Eso ya no estaba: que lo quite de su mochila.
func devolver(quien: int, tipo: String, n: int) -> void:
	if n > 0 and Red.es_anfitrion():
		_devuelve.rpc_id(quien, tipo, n)


@rpc("authority", "reliable")
func _devuelve(tipo: String, n: int) -> void:
	quitar_de_mas(tipo, n)


func quitar_de_mas(tipo: String, n: int) -> void:
	var o: Dictionary = load("res://datos/objetos.gd").OBJETOS
	if not _hay() or not o.has(tipo):
		return
	Red.mundo.mochila.quitar(o[tipo]["nombre"], n)
	Red.mundo.mostrar_mensaje("A comrade was faster.", 2.0)


## (anfitrión) Le da algo a otro jugador: a la mochila, y lo que no quepa, al suelo.
func dar(quien: int, tipo: String, n: int) -> void:
	if n <= 0:
		return
	if quien == Red.mi_id():
		_toma(tipo, n)
	else:
		_toma.rpc_id(quien, tipo, n)


@rpc("authority", "reliable")
func _toma(tipo: String, n: int) -> void:
	if _hay():
		Red.mundo.soltar_en_suelo(tipo, n - Red.mundo.recoger(tipo, n))


# ---------------------------------------------------------------- objetos del suelo

## Alguien ha dejado algo en el suelo (nace en todos lados; no se junta con otro igual que ya hubiera).
func objeto_nace(tipo: String, pos: Vector3, cantidad: int) -> void:
	if _cuento():
		_nace.rpc(tipo, pos, cantidad)


@rpc("any_peer", "reliable")
func _nace(tipo: String, pos: Vector3, cantidad: int) -> void:
	if Red._para_luego(_nace.bind(tipo, pos, cantidad)) or cantidad <= 0:
		return
	var antes: bool = Red.aplicando
	Red.aplicando = true
	Red.mundo._crear_objeto(tipo, pos, cantidad)
	Red.aplicando = antes


## He cogido n de un montón en el que quedan "queda".
func objeto_cogido(tipo: String, pos: Vector3, n: int, queda: int) -> void:
	if not _cuento() or n <= 0:
		return
	if Red.es_anfitrion():
		_queda_objeto.rpc(tipo, pos, queda)
	else:
		_coge.rpc_id(1, tipo, pos, n)


@rpc("any_peer", "reliable")
func _coge(tipo: String, pos: Vector3, n: int) -> void:
	if not Red.es_anfitrion() or not _hay() or n <= 0:
		return
	var o := _objeto_en(tipo, pos)
	var hay: int = o.cantidad if o else 0
	devolver(multiplayer.get_remote_sender_id(), tipo, n - hay)
	if o:
		_poner_cantidad(o, maxi(hay - n, 0))
	_queda_objeto.rpc(tipo, pos, maxi(hay - n, 0))


@rpc("authority", "reliable")
func _queda_objeto(tipo: String, pos: Vector3, queda: int) -> void:
	if Red._para_luego(_queda_objeto.bind(tipo, pos, queda)):
		return
	var o := _objeto_en(tipo, pos)
	if o:
		_poner_cantidad(o, queda)
	elif queda > 0:  # (yo lo había cogido entero y aún quedaba)
		_nace(tipo, pos, queda)


func _poner_cantidad(o: Node3D, queda: int) -> void:
	o.cantidad = queda
	if queda <= 0:
		o.remove_from_group("interactuables")
		o.queue_free()


func _objeto_en(tipo: String, pos: Vector3) -> Node3D:
	var mejor: Node3D = null
	var dist := 0.3
	for cosa in get_tree().get_nodes_in_group("interactuables"):
		if cosa.get("tipo") is String and cosa.tipo == tipo and cosa.get("cantidad") != null and not cosa.is_queued_for_deletion():
			var d: float = cosa.global_position.distance_to(pos)
			if d < dist:
				dist = d
				mejor = cosa
	return mejor


# ---------------------------------------------------------------- almacén

## Metí (cuantos > 0) o saqué (cuantos < 0) algo del almacén de la base.
func almacen_mueve(tipo: String, cuantos: int) -> void:
	if not _cuento() or cuantos == 0:
		return
	if Red.es_anfitrion():
		_queda_almacen.rpc(tipo, Red.mundo.almacen_cuantos(tipo))
	else:
		_mueve_almacen.rpc_id(1, tipo, cuantos)


@rpc("any_peer", "reliable")
func _mueve_almacen(tipo: String, cuantos: int) -> void:
	if not Red.es_anfitrion() or not _hay() or not load("res://datos/objetos.gd").OBJETOS.has(tipo):
		return
	var hay: int = Red.mundo.almacen_cuantos(tipo)
	if hay + cuantos < 0:
		devolver(multiplayer.get_remote_sender_id(), tipo, -(hay + cuantos))
	_poner_almacen(tipo, maxi(hay + cuantos, 0))
	_queda_almacen.rpc(tipo, maxi(hay + cuantos, 0))


@rpc("authority", "reliable")
func _queda_almacen(tipo: String, cuantos: int) -> void:
	if not Red._para_luego(_queda_almacen.bind(tipo, cuantos)):
		_poner_almacen(tipo, cuantos)


func _poner_almacen(tipo: String, cuantos: int) -> void:
	if cuantos > 0:
		Red.mundo.almacen[tipo] = cuantos
	else:
		Red.mundo.almacen.erase(tipo)
	for v in get_tree().get_nodes_in_group("ventana_almacen"):
		v._actualizar()


## Lo último que hizo un aliado con el almacén.
func almacen_notas() -> void:
	if _cuento() and Red.es_anfitrion():
		_notas.rpc(Red.mundo.notas_almacen)


@rpc("authority", "reliable")
func _notas(lista: Array) -> void:
	if not Red._para_luego(_notas.bind(lista)):
		Red.mundo.notas_almacen = lista


# ---------------------------------------------------------------- obra: huerto, lámparas, daños y arreglos

func _pieza(pieza: String, casilla: Vector2i, nivel: float) -> Node3D:
	var p: Node3D = Red.mundo.construccion_en(casilla, nivel)
	return p if p and p.pieza == pieza else null


## (anfitrión) Algo ha cambiado en un huerto: así está ahora.
func huerto_cambio(p: Node3D) -> void:
	if _cuento() and Red.es_anfitrion():
		_queda_huerto.rpc(p.casilla, p.nivel, p.cultivo_guardar())


@rpc("authority", "reliable")
func _queda_huerto(casilla: Vector2i, nivel: float, d: Dictionary) -> void:
	if not Red._para_luego(_queda_huerto.bind(casilla, nivel, d)):
		_poner_huerto(casilla, nivel, d)


func _poner_huerto(casilla: Vector2i, nivel: float, d: Dictionary) -> void:
	var p := _pieza("huerto", casilla, nivel)
	if p:
		p.cultivo_cargar(d)
		p.plantado = not d.is_empty()
		p._dibujar_cultivo()


## (invitado) Planto ("s"), riego ("a") o cosecho (""): la semilla y el agua ya salieron de mi mochila.
func huerto_pide(p: Node3D, que: String) -> void:
	_usa_huerto.rpc_id(1, p.casilla, p.nivel, que)


@rpc("any_peer", "reliable")
func _usa_huerto(casilla: Vector2i, nivel: float, que: String) -> void:
	if not Red.es_anfitrion() or not _hay():
		return
	var quien := multiplayer.get_remote_sender_id()
	var p := _pieza("huerto", casilla, nivel)
	var vale := false
	if p and que == "s" and not p.plantado:
		p.plantar()
		vale = true
	elif p and que == "a" and p.plantado and not p.regado and not p.listo():
		p.regar()
		vale = true
	elif p and que == "" and p.listo():
		var da: Array = p.cosechar()
		dar(quien, "g", da[0])
		dar(quien, "s", da[1])
		return
	if not vale and que in ["s", "a"]:
		dar(quien, que, 1)  # otro lo hizo antes: su semilla o su agua vuelve
		if p:
			_queda_huerto.rpc_id(quien, casilla, nivel, p.cultivo_guardar())


func lampara(p: Node3D) -> void:
	if _cuento():
		_lampara.rpc(p.casilla, p.nivel, p.abierta)


@rpc("any_peer", "reliable")
func _lampara(casilla: Vector2i, nivel: float, encendida: bool) -> void:
	if Red._para_luego(_lampara.bind(casilla, nivel, encendida)):
		return
	var p := _pieza("lampara", casilla, nivel)
	if p and p.abierta != encendida:
		p.abierta = encendida
		p._poner_lampara()


## (anfitrión) Le han pegado a una pieza.
func obra_salud(p: Node3D) -> void:
	if _cuento() and Red.es_anfitrion():
		_salud.rpc(p.casilla, p.nivel, p.salud)


@rpc("authority", "reliable")
func _salud(casilla: Vector2i, nivel: float, salud: float) -> void:
	if Red._para_luego(_salud.bind(casilla, nivel, salud)):
		return
	var p: Node3D = Red.mundo.construccion_en(casilla, nivel)
	if p:
		if salud < p.salud:
			p.temblar()
		p.salud = salud
		p._actualizar_barra()


func reparada(p: Node3D) -> void:
	if not _cuento():
		return
	if Red.es_anfitrion():
		obra_salud(p)
	else:
		_repara.rpc_id(1, p.casilla, p.nivel)


@rpc("any_peer", "reliable")
func _repara(casilla: Vector2i, nivel: float) -> void:
	var p: Node3D = Red.mundo.construccion_en(casilla, nivel) if Red.es_anfitrion() and _hay() else null
	if p:
		p.reparar()


## (invitado) Desmonté una pieza y me llevé esto. Si ya no estaba (dos a la vez), se devuelve.
func desmontada(p: Node3D, vuelve: Dictionary) -> void:
	if _cuento() and Red.es_cliente():
		_desmonta.rpc_id(1, p.pieza, p.casilla, p.nivel, vuelve)


@rpc("any_peer", "reliable")
func _desmonta(pieza: String, casilla: Vector2i, nivel: float, vuelve: Dictionary) -> void:
	if Red.es_anfitrion() and _hay() and _pieza(pieza, casilla, nivel) == null:
		for tipo in vuelve:
			devolver(multiplayer.get_remote_sender_id(), tipo, int(vuelve[tipo]))


## (anfitrión) Dos construyeron en la misma casilla: queda la primera y el otro recupera los materiales.
func obra_ocupada(quien: int, pieza: String, casilla: Vector2i, nivel: float) -> void:
	var p: Node3D = Red.mundo.construccion_en(casilla, nivel)
	if p and Red.es_anfitrion() and quien > 1:
		_ocupada.rpc_id(quien, pieza, [p.pieza, p.casilla, p.a_lo_largo_x, p.salud, p.nivel, p.forma_guardada()])


@rpc("authority", "reliable")
func _ocupada(pieza: String, buena: Array) -> void:
	if not _hay():
		return
	var antes: bool = Red.aplicando
	Red.aplicando = true
	var mia: Node3D = Red.mundo.construccion_en(buena[1], buena[4])
	if mia:
		Red.mundo.quitar_construccion(mia)
	Red.mundo.crear_construccion(buena[0], buena[1], buena[2], buena[3], buena[4], buena[5])
	Red.aplicando = antes
	var coste: Dictionary = load("res://datos/construcciones.gd").PIEZAS[pieza]["coste"]
	for tipo in coste:
		_toma(tipo, coste[tipo])
	Red.mundo.mostrar_mensaje("A comrade built there first.", 2.0)


# ---------------------------------------------------------------- búnker

## He cavado (o revestido) estas casillas. Cavar dos veces lo mismo no cambia nada, así que cada uno lo aplica y listo.
func bunker_cambio(casillas: Array, revestir: bool) -> void:
	if _cuento() and not casillas.is_empty():
		_bunker.rpc(casillas, revestir)


@rpc("any_peer", "reliable")
func _bunker(casillas: Array, revestir: bool) -> void:
	if Red._para_luego(_bunker.bind(casillas, revestir)):
		return
	Red.mundo.bunker.cargar([] if revestir else casillas, casillas if revestir else [])
