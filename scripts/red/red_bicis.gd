## Las bicis en compañía (P3-59): quién va montado, por dónde va y cómo queda al dejarla (de pie, apoyada o tirada,
## con su batería y si tiene la cadena salida). El anfitrión decide quién se la lleva si dos se suben a la vez; quien la lleva manda dónde está.
## Se nota sola: mira cada fotograma en qué bici vas (mundo.bici_actual), así subir, bajar y tirarse en marcha
## siguen igual que jugando solo. Una bici que vino de lejos se crea al acercarse, repartida entre fotogramas.
extends Node

const CERCA := 130.0
const CADA := 1.0 / 15.0
const RENDIDA := 4.0  # segundos como mucho que sigo mandando la bici de la que me tiré

const PEDALEA := 1
const FRENA := 2
const MONTADO := 4
const SIN_CADENA := 8

var fichas := {}  # nombre → [posición, giro, tipo, color, desgaste, batería, apoyada, tumbada, cadena salida]
var jinetes := {}  # nombre → quién la lleva
var _a_pie := {}  # bicis que todavía ruedan solas: su jinete ya saltó
var _mias := {}  # nombre → segundos desde que la dejé (menos de 0: voy montado)
var _vistas := {}  # (anfitrión) cómo estaba cada bici la última vez que miré
var _encargadas := {}
var _t := 0.0
var _t_cerca := 0.0
var _t_repaso := 0.0


func limpiar() -> void:
	for d in [fichas, jinetes, _a_pie, _mias, _vistas, _encargadas]:
		d.clear()


func hay() -> bool:
	return Red.extra.en_marcha() and Fisica.on("bicis_online")


func nodo(nombre: String) -> Node3D:
	if nombre == "" or Red.mundo == null or not is_instance_valid(Red.mundo):
		return null
	var b: Node = Red.mundo.get_node_or_null(NodePath(nombre))
	return b if b and b.is_in_group("bicis") and not b.is_queued_for_deletion() else null


## La bici en la que va montado otro jugador (o null).
func de(quien: int) -> Node3D:
	for nombre in jinetes:
		if jinetes[nombre] == quien and not _a_pie.has(nombre):
			return nodo(nombre)
	return null


## Por qué no me puedo subir ("" = sí puedo).
func pega(b: Node3D) -> String:
	if not Fisica.on("bicis_online"):
		return "Bikes don't work in online games yet"
	if jinetes.get(String(b.name), Red.mi_id()) != Red.mi_id():
		return "A comrade is already riding it."
	return ""


func ficha(b: Node3D) -> Array:
	return [b.global_position, b.rotation, b.tipo, b.color_cuadro.to_html(), b.desgaste, b.bateria, b.apoyada, b.tumbada, b.cadena_salida]


## (anfitrión) Todas las bicis: las que tiene puestas y las que alguien se llevó lejos.
func estado() -> Dictionary:
	var todas := fichas.duplicate()
	for b in get_tree().get_nodes_in_group("bicis"):
		if not b.is_queued_for_deletion() and not String(b.name).begins_with("@"):  # (las del precalentado)
			todas[String(b.name)] = ficha(b)
	return {"fichas": todas, "jinetes": jinetes.duplicate(), "a_pie": _a_pie.duplicate()}


## (invitado)
func aplicar(d: Dictionary) -> void:
	fichas = d.get("fichas", {}).duplicate()
	jinetes = d.get("jinetes", {}).duplicate()
	_a_pie = d.get("a_pie", {}).duplicate()
	for nombre in fichas:
		var b := nodo(nombre)
		if b:
			_poner(b)


## (anfitrión) Al guardar: las que ahora no están puestas en su mundo, como las guarda mundo_3d.gd.
func para_guardar() -> Array:
	var l := []
	if hay():
		for nombre in fichas:
			if nodo(nombre) == null:
				var f: Array = fichas[nombre]
				l.append([nombre, f[0], f[1], f[2], f[3], f[5], f[4], f[6], f[7], f[8]])
	return l


## El mundo acaba de poner una bici (al cargar una zona): si alguien la movió, va donde la dejó.
func nacida(b: Node3D) -> void:
	if is_instance_valid(b) and hay() and fichas.has(String(b.name)):
		_poner(b)


# ---------------------------------------------------------------- cada fotograma

func _process(delta: float) -> void:
	if not hay():
		return
	_mirar_la_mia(delta)
	_t_cerca -= delta
	if _t_cerca <= 0.0:
		_t_cerca = 0.25
		_traer_las_de_cerca()
	_t_repaso -= delta
	if _t_repaso <= 0.0:
		_t_repaso = 1.0
		if Red.es_anfitrion():
			_repasar()
		else:
			_contar_carga()


func _mirar_la_mia(delta: float) -> void:
	var actual: Node3D = Red.mundo.bici_actual
	if actual and not _mias.has(String(actual.name)):
		if Red.es_anfitrion():
			_quiere_de(Red.mi_id(), String(actual.name), ficha(actual))
		else:
			_quiere.rpc_id(1, String(actual.name), ficha(actual))
		_mias[String(actual.name)] = -1.0
	_t -= delta
	var toca := _t <= 0.0
	if toca:
		_t = CADA
	for nombre in _mias.keys():
		var b := nodo(nombre)
		if b == null:
			_mias.erase(nombre)
			_la_dejo(nombre, fichas.get(nombre, []))
			continue
		_mias[nombre] = -1.0 if b == actual else maxf(_mias[nombre], 0.0) + delta
		if b != actual:
			var echada: bool = b.tumbada == 0.0 or absf(b.rotation.z) > 1.37
			if (b.vel.length() < 0.05 and echada) or _mias[nombre] > RENDIDA:
				_mias.erase(nombre)
				_la_dejo(nombre, ficha(b))
				continue
		if toca:
			var que := MONTADO if b == actual else 0
			if b == actual and b.velocidad > 0.2 and Input.is_action_pressed("mover_arriba"):
				que |= PEDALEA
			if b == actual and Input.is_action_pressed("mover_abajo"):
				que |= FRENA
			if b.cadena_salida:
				que |= SIN_CADENA
				if b == actual and Input.is_action_pressed("mover_arriba"):
					que |= PEDALEA  # (en el aire)
			_mueve.rpc(nombre, b.global_position, b.rotation, b.vel, b.velocidad, b.giro_manillar, b.fase_pedal,
					b.factor_luz, b.bateria, que)
			fichas[nombre] = ficha(b)


func _la_dejo(nombre: String, f: Array) -> void:
	if f.is_empty():
		return
	if Red.es_anfitrion():
		_deja_de(Red.mi_id(), nombre, f)
	else:
		_deja.rpc_id(1, nombre, f)


## ÚNICO sitio donde nace una bici que trajo otro de una zona que yo no pisé.
func _traer_las_de_cerca() -> void:
	var j: Vector3 = Red.mundo.jugador.global_position
	for nombre in fichas:
		var p: Vector3 = fichas[nombre][0]
		if not _encargadas.has(nombre) and Vector2(p.x - j.x, p.z - j.z).length() < CERCA and nodo(nombre) == null:
			_encargadas[nombre] = true
			Reparto.encargar(_crear.bind(nombre), Reparto.por_distancia(Reparto.NORMAL, p, Red.mundo.jugador))


func _crear(nombre: String) -> void:
	_encargadas.erase(nombre)
	if hay() and fichas.has(nombre) and nodo(nombre) == null:
		var f: Array = fichas[nombre]
		_poner(Red.mundo.crear_bici(f[0], f[1].y, nombre))


## (anfitrión) Las que nadie lleva también cambian: se cargan en un enchufe o le cargan el teléfono a alguien.
func _repasar() -> void:
	for b in get_tree().get_nodes_in_group("bicis"):
		var nombre := String(b.name)
		if nombre.begins_with("@") or jinetes.has(nombre) or b.is_queued_for_deletion():
			_vistas.erase(nombre)
			continue
		var antes: Array = _vistas.get(nombre, [])
		if antes.is_empty():
			_vistas[nombre] = [b.global_position, b.bateria, b.tumbada, b.cadena_salida]
		elif antes[0].distance_to(b.global_position) > 0.15 or absf(antes[1] - b.bateria) > 0.3 or antes[2] != b.tumbada \
				or antes[3] != b.cadena_salida:
			_vistas[nombre] = [b.global_position, b.bateria, b.tumbada, b.cadena_salida]
			fichas[nombre] = ficha(b)
			_aparcada.rpc(nombre, fichas[nombre])


## (invitado) Mi teléfono está enchufado a una bici: su batería baja para todos.
func _contar_carga() -> void:
	var b: Node3D = Red.mundo.movil.bici_cargando if Red.mundo.movil else null
	if is_instance_valid(b) and not jinetes.has(String(b.name)):
		_gasta.rpc_id(1, String(b.name), b.bateria)


@rpc("any_peer", "reliable")
func _gasta(nombre: String, bateria: float) -> void:
	var b := nodo(nombre)
	if not Red.es_anfitrion() or not hay() or jinetes.has(nombre) or not is_finite(bateria):
		return
	if b:
		b.bateria = clampf(bateria, 0.0, b.bateria)  # (solo puede bajar; el repaso lo cuenta)
	elif fichas.has(nombre):
		fichas[nombre][5] = clampf(bateria, 0.0, fichas[nombre][5])
		_aparcada.rpc(nombre, fichas[nombre])


# ---------------------------------------------------------------- subirse

@rpc("any_peer", "reliable")
func _quiere(nombre: String, f: Array) -> void:
	if Red.es_anfitrion() and hay():
		_quiere_de(multiplayer.get_remote_sender_id(), nombre, f)


## (anfitrión) El primero que lo dice se la lleva; al otro se le contesta quién va.
func _quiere_de(quien: int, nombre: String, f: Array) -> void:
	if not _vale(f):
		return
	if jinetes.get(nombre, quien) != quien:
		_jinete.rpc_id(quien, nombre, jinetes[nombre], fichas[nombre])
		return
	_poner_jinete(nombre, quien, f)
	_jinete.rpc(nombre, quien, f)


@rpc("authority", "reliable")
func _jinete(nombre: String, quien: int, f: Array) -> void:
	if not Red._para_luego(_jinete.bind(nombre, quien, f)):
		_poner_jinete(nombre, quien, f)


func _poner_jinete(nombre: String, quien: int, f: Array) -> void:
	jinetes[nombre] = quien
	fichas[nombre] = f
	_a_pie.erase(nombre)
	if quien == Red.mi_id():
		return
	_mias.erase(nombre)
	var b := nodo(nombre)
	if b == null:
		return
	if Red.mundo.bici_actual == b:  # nos subimos los dos a la vez y llegó antes
		Red.mundo.bajar_de_bici()
		Red.mundo.mostrar_mensaje("A comrade was faster.", 2.0)
	_poner(b)


# ---------------------------------------------------------------- por el camino

@rpc("any_peer", "unreliable_ordered")
func _mueve(nombre: String, pos: Vector3, giro: Vector3, vel: Vector3, velocidad: float, manillar: float, fase: float,
		luz: float, bateria: float, que: int) -> void:
	var quien := multiplayer.get_remote_sender_id()
	if not hay() or jinetes.get(nombre, 0) != quien or not fichas.has(nombre) or not pos.is_finite() or not giro.is_finite() \
			or not vel.is_finite() or not is_finite(bateria):
		return
	var f: Array = fichas[nombre]
	f[0] = pos
	f[1] = giro
	f[5] = bateria
	f[6] = 0.0
	f[8] = que & SIN_CADENA != 0
	if que & MONTADO:
		_a_pie.erase(nombre)
	else:
		_a_pie[nombre] = true
	var b := nodo(nombre)
	if b:
		_igualar_cadena(b, f[8])
		b.de_red(pos, giro, vel, velocidad, manillar, fase, luz, bateria, que & PEDALEA != 0, que & FRENA != 0,
				que & MONTADO != 0)


# ---------------------------------------------------------------- dejarla

@rpc("any_peer", "reliable")
func _deja(nombre: String, f: Array) -> void:
	if Red.es_anfitrion() and hay():
		_deja_de(multiplayer.get_remote_sender_id(), nombre, f)


func _deja_de(quien: int, nombre: String, f: Array) -> void:
	if jinetes.get(nombre, 0) != quien or not _vale(f):
		return
	_poner_aparcada(nombre, f)
	_aparcada.rpc(nombre, f)


## (anfitrión) Se fue o se le cortó: su bici queda tirada donde iba, y cualquiera la puede levantar.
func se_fue(quien: int) -> void:
	if not Red.es_anfitrion() or not Red.extra.en_marcha():
		return
	for nombre in jinetes.keys():
		if jinetes[nombre] == quien:
			var f: Array = fichas[nombre].duplicate()
			f[1] = Vector3(0.0, f[1].y, 0.0)
			f[6] = 0.0
			f[7] = f[7] if f[7] != 0.0 else 1.0
			_poner_aparcada(nombre, f)
			_aparcada.rpc(nombre, f)


@rpc("authority", "reliable")
func _aparcada(nombre: String, f: Array) -> void:
	if not Red._para_luego(_aparcada.bind(nombre, f)):
		_poner_aparcada(nombre, f)


func _poner_aparcada(nombre: String, f: Array) -> void:
	jinetes.erase(nombre)
	_a_pie.erase(nombre)
	fichas[nombre] = f
	if _mias.has(nombre):  # ya me he vuelto a subir: mi aviso va de camino
		return
	var b := nodo(nombre)
	if b:
		_poner(b)
		_vistas[nombre] = [b.global_position, b.bateria, b.tumbada, b.cadena_salida]


# ---------------------------------------------------------------- la cadena

## Alguien le puso la cadena a pie (tecla R, bici_3d.gd).
func cadena_puesta(b: Node3D) -> void:
	if not hay():
		return
	if Red.es_anfitrion():
		_cadena_de(String(b.name), ficha(b))
	else:
		_cadena.rpc_id(1, String(b.name), ficha(b))


@rpc("any_peer", "reliable")
func _cadena(nombre: String, f: Array) -> void:
	if Red.es_anfitrion() and hay() and _vale(f):
		_cadena_de(nombre, f)


func _cadena_de(nombre: String, f: Array) -> void:
	if jinetes.has(nombre):
		return  # (se la llevaron mientras tanto: manda quien va montado)
	var b := nodo(nombre)
	if b:
		f = ficha(b)
	elif fichas.has(nombre):
		f = fichas[nombre]
	f[8] = false
	_poner_aparcada(nombre, f)
	_aparcada.rpc(nombre, f)


## Como la tiene quien la lleva: sin ruido ni mensaje, que eso ya lo vivió él.
func _igualar_cadena(b: Node3D, salida: bool) -> void:
	if b.cadena_salida == salida:
		return
	if salida:
		b.sacar_cadena(true)
	else:
		b.poner_cadena()


# ---------------------------------------------------------------- ayudas

func _vale(f: Array) -> bool:
	return f.size() == 9 and f[8] is bool and f[0] is Vector3 and f[0].is_finite() and f[1] is Vector3 and f[1].is_finite()


## Deja la bici como dice su ficha (la lleve alguien o esté aparcada).
func _poner(b: Node3D) -> void:
	var nombre := String(b.name)
	var f: Array = fichas[nombre]
	var ajena: bool = jinetes.get(nombre, Red.mi_id()) != Red.mi_id()
	if b.tipo != f[2] or b.color_cuadro.to_html() != f[3] or absf(b.desgaste - f[4]) > 0.01:
		b.tipo = f[2]
		b.color_cuadro = Color.html(f[3])
		b.desgaste = f[4]
		b.rehacer_modelo()
	_igualar_cadena(b, f[8])
	b.bateria = f[5]
	b.llevar_otro(ajena)
	if ajena:
		b.de_red(f[0], f[1], Vector3.ZERO, 0.0, 0.0, b.fase_pedal, 0.0, f[5], false, false, true)
		return
	if b.global_position.distance_to(f[0]) < 0.01 and b.rotation.distance_to(f[1]) < 0.02 and b.tumbada == f[7] and b.apoyada == f[6]:
		return
	b.global_position = f[0]
	b.rotation = f[1]
	b.tumbada = 0.0
	b.apoyada = 0.0
	if f[7] != 0.0:
		b.tirar_quieta(f[7])
	elif f[6] != 0.0:
		b.apoyar(f[6])
