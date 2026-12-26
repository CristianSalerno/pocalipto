extends Node3D
## LAS CASAS DEL BARRIO DONDE EMPIEZAS también tienen cocina y baño (MS-20).
## Ese barrio es de letras (datos/mapa.gd) y casi siempre sale al azar (generador_mapa.gd), así que aquí se busca,
## casa por casa, un tramo de pared libre para cada cosa. Los muebles de siempre (armarios, cajoneras, cajas) no se
## tocan: siguen en su casilla y las partidas viejas cargan igual. Con el mismo mapa sale siempre lo mismo.

const CARA := 0.88  # del centro de la casilla a la cara de la pared de al lado
const LITROS := Vector2(60, 140)  # lo que queda en el tanque de cada casa: alcanza para arrancar, no para siempre

## Muebles por grupos: [id, ancho, distancia de su centro a la pared, giro extra, lo que cuelga encima [id, y, distancia]]
## Los de un grupo van pegados; si no entran juntos se parte el grupo.
const COCINA := [
	[["heladera_crema", 0.72, 0.31, 0.0, []], ["cocina_gas", 0.6, 0.36, 0.0, []],
		["mesada_pileta_celeste", 1.12, 0.3, 0.0, ["alacena_celeste", 1.5, 0.16]], ["mesada_celeste", 0.93, 0.3, 0.0, ["alacena_vidrio", 1.5, 0.16]]]]
const COCINA_CHICA := [
	[["heladera_verde", 0.64, 0.31, 0.0, []], ["cocina_gas", 0.6, 0.36, 0.0, []], ["mesada_pileta_celeste", 1.12, 0.3, 0.0, ["alacena_celeste", 1.5, 0.16]]]]
const BANO := [
	[["banera_patas", 1.75, 0.42, PI / 2.0, []]],
	[["lavabo_pie", 0.72, 0.26, 0.0, ["espejo_bano", 1.2, 0.005]], ["inodoro_cadena", 0.62, 0.27, 0.0, ["botiquin", 1.35, 0.02]]]]
const BANO_CHICO := [
	[["ducha", 0.85, 0.02, 0.0, []]],
	[["lavabo_pie", 0.72, 0.26, 0.0, ["espejo_bano", 1.2, 0.005]], ["inodoro_cadena", 0.62, 0.27, 0.0, ["botiquin", 1.35, 0.02]]]]
const BANO_MINIMO := [
	[["lavabo_pie", 0.72, 0.26, 0.0, ["espejo_bano", 1.2, 0.005]]], [["inodoro_cadena", 0.62, 0.27, 0.0, []]]]
## Al norte primero: es la pared que mejor se ve desde la cámara
const LADOS := [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]

var mundo: Node3D
var casas: Array = []  # una por casa: {"nodo", "cocina": Rect2i, "bano": Rect2i, "piezas": n}
var _ocupadas := {}  # casillas que quedan tapadas (los infectados las rodean)
var _colgados: Array = []  # [mueble, pared que lo sostiene]
var _espera := 0.0


func poner() -> void:
	if mundo.modulo("muebles") == null:
		return
	for salas in _buscar_casas():
		_amueblar(salas)


## Lo llama el módulo cuando el mapa de caminos ya está hecho.
func ocupar() -> void:
	for c in _ocupadas:
		if mundo.rejilla.is_in_boundsv(c):
			mundo.rejilla.set_point_solid(c, true)
			mundo.rejilla_romper.set_point_solid(c, true)


# ---------------------------------------------------------------- mirar el mapa

func _es_suelo(c: Vector2i) -> bool:
	var l: String = mundo._letra(c.x, c.y)
	return l != "D" and l in mundo.INTERIOR


## Las casas del mapa: cada una es una lista de habitaciones, y cada habitación un diccionario de casillas.
func _buscar_casas() -> Array:
	var de_quien := {}  # casilla -> número de habitación
	var salas: Array = []
	for y in mundo.MAPA.size():
		for x in String(mundo.MAPA[y]).length():
			var c := Vector2i(x, y)
			if de_quien.has(c) or not _es_suelo(c):
				continue
			var sala := {c: true}
			var cola: Array = [c]
			de_quien[c] = salas.size()
			while not cola.is_empty():
				var q: Vector2i = cola.pop_back()
				for d in LADOS:
					var v: Vector2i = q + d
					if not de_quien.has(v) and _es_suelo(v):
						de_quien[v] = salas.size()
						sala[v] = true
						cola.append(v)
			salas.append(sala)
	# Dos habitaciones con una puerta en medio son de la misma casa
	var grupo: Array = range(salas.size())
	for y in mundo.MAPA.size():
		for x in String(mundo.MAPA[y]).length():
			if mundo._letra(x, y) != "D":
				continue
			var juntas: Array = []
			for d in LADOS:
				var v := Vector2i(x, y) + Vector2i(d)
				if de_quien.has(v):
					juntas.append(grupo[de_quien[v]])
			for g in juntas:
				for i in grupo.size():
					if grupo[i] == g:
						grupo[i] = juntas[0]
	var por_casa := {}
	for i in salas.size():
		if not por_casa.has(grupo[i]):
			por_casa[grupo[i]] = []
		por_casa[grupo[i]].append(salas[i])
	return por_casa.values()


func _tiene(sala: Dictionary, letras: String) -> bool:
	for c in sala:
		if mundo._letra(c.x, c.y) in letras:
			return true
	return false


## ¿Se puede poner algo en esta casilla? Vacía, lejos de las puertas y sin una cama, un sofá o una mesa que la pise.
func _libre(sala: Dictionary, c: Vector2i) -> bool:
	if not sala.has(c) or _ocupadas.has(c) or mundo._letra(c.x, c.y) != ".":
		return false
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var l: String = mundo._letra(c.x + dx, c.y + dy)
			if l == "D" or l == "W" or (l in "BS" and (dx == 0 or dy == 0)):
				return false
	return true


## Los tramos de pared lisa (sin ventana) con el suelo libre delante: [lado, primera casilla, cuántas].
func _tramos(sala: Dictionary) -> Array:
	var r := _caja(sala)
	var lista: Array = []
	for d in LADOS:
		var a_lo_largo := Vector2i(absi(d.y), absi(d.x))
		var fila := Vector2i(1, 1) - a_lo_largo
		for j in (r.size.y if d.x == 0 else r.size.x):
			var largo := 0
			for i in (r.size.x if d.x == 0 else r.size.y) + 1:
				var c: Vector2i = r.position + a_lo_largo * i + fila * j
				if _libre(sala, c) and mundo._letra(c.x + d.x, c.y + d.y) == "#":
					largo += 1
				elif largo > 0:
					lista.append([d, c - a_lo_largo * largo, largo])
					largo = 0
	return lista


func _caja(sala: Dictionary) -> Rect2i:
	var r := Rect2i(sala.keys()[0], Vector2i.ONE)
	for c in sala:
		r = r.expand(c).expand(c + Vector2i.ONE)
	return r


## Después de poner algo hay que seguir pudiendo llegar a todo el suelo que queda.
func _se_camina(sala: Dictionary, tapadas: Dictionary) -> bool:
	var libres := {}
	for c in sala:
		if not tapadas.has(c) and not _ocupadas.has(c) and not mundo._letra(c.x, c.y) in mundo.BLOQUEA_ENEMIGOS:
			libres[c] = true
	if libres.is_empty():
		return false
	var cola: Array = [libres.keys()[0]]
	var vistas := {cola[0]: true}
	while not cola.is_empty():
		var q: Vector2i = cola.pop_back()
		for d in LADOS:
			if libres.has(q + d) and not vistas.has(q + d):
				vistas[q + d] = true
				cola.append(q + d)
	return vistas.size() == libres.size()


# ---------------------------------------------------------------- repartir

## Busca sitio en la habitación para todos los grupos. Devuelve lo que hay que poner, o [] si no entra.
func _probar(sala: Dictionary, grupos: Array) -> Array:
	var puestos: Array = []
	var mias: Array = []
	for g in grupos:
		var ancho := 0.0
		for p in g:
			ancho += p[1]
		var hecho := false
		for t in _tramos(sala):
			var n := ceili(ancho - 0.3)  # contra una esquina sobra un poco: el muro va por dentro de su casilla
			if t[2] < n:
				continue
			var a_lo_largo := Vector2i(absi(t[0].y), absi(t[0].x))
			var tapadas := {}
			for i in n:
				tapadas[t[1] + a_lo_largo * i] = true
			if not _se_camina(sala, tapadas):
				continue
			for c in tapadas:
				_ocupadas[c] = true
				mias.append(c)
			# Si el tramo empieza en una esquina, se arrima a ella
			var en_esquina: bool = mundo._es_pared(t[1].x - a_lo_largo.x, t[1].y - a_lo_largo.y)
			var s: float = -CARA + 0.03 if en_esquina else -0.5 + maxf(0.0, (n - ancho) / 2.0)
			for p in g:
				puestos.append([p, t[0], t[1], s + p[1] / 2.0])
				s += p[1]
			hecho = true
			break
		if not hecho:
			for c in mias:
				_ocupadas.erase(c)
			return []
	return puestos


## Grupo partido en dos: para habitaciones con las paredes muy cortadas.
func _partido(grupos: Array) -> Array:
	var r: Array = []
	for g in grupos:
		var medio := ceili(g.size() / 2.0)
		r.append(g.slice(0, medio))
		if medio < g.size():
			r.append(g.slice(medio))
	return r


func _elegir(salas: Array, puntos: Callable, planes: Array) -> Array:
	var orden := salas.duplicate()
	orden.sort_custom(func(a, b): return puntos.call(a) > puntos.call(b))
	for plan in planes:
		for sala in orden:
			var puestos := _probar(sala, plan)
			if not puestos.is_empty():
				return [sala, puestos]
	return []


## El baño: primero un cuarto sin cama, sofá ni mesa, aunque solo entre el baño chico; si no hay, un dormitorio.
## Nunca en la sala ni el comedor: antes se buscaba sitio para la bañera en toda la casa y terminaba junto al sofá.
func _elegir_bano(salas: Array) -> Array:
	for con_cama in [false, true]:
		var valen := salas.filter(func(s): return not _tiene(s, "SW") and _tiene(s, "B") == con_cama)
		var bano := _elegir(valen, func(s): return -s.size(), [BANO, BANO_CHICO, BANO_MINIMO])
		if not bano.is_empty():
			return bano
	return []


func _amueblar(salas: Array) -> void:
	var bano := _elegir_bano(salas)
	var resto := salas.filter(func(s): return bano.is_empty() or s != bano[0])
	if resto.is_empty():
		resto = salas
	# La cocina, donde ya hay mesa; si no, en el cuarto más grande que no sea dormitorio
	var cocina := _elegir(resto, func(s): return s.size() + (200 if _tiene(s, "W") else 0) - (100 if _tiene(s, "B") else 0),
			[COCINA, _partido(COCINA), COCINA_CHICA, _partido(COCINA_CHICA)])
	if bano.is_empty() and cocina.is_empty():
		return
	var caja := _caja(salas[0])
	for s in salas:
		caja = caja.merge(_caja(s))
	var centro := Vector3(caja.position.x + caja.size.x / 2.0, 0, caja.position.y + caja.size.y / 2.0)
	var nodo := Node3D.new()
	nodo.name = "Casa_%d_%d" % [roundi(centro.x), roundi(centro.z)]
	nodo.set_meta("casa_agua", centro)  # todas sus canillas comparten el mismo tanque
	add_child(nodo)
	var agua: Node = mundo.modulo("hogar").agua
	var rnd := RandomNumberGenerator.new()
	rnd.seed = hash(nodo.name)
	agua.casas[agua._casa(centro)] = {"l": snappedf(rnd.randf_range(LITROS.x, LITROS.y), 1.0), "q": "cloudy" if rnd.randf() < 0.5 else "clean"}
	var ficha := {"nodo": nodo, "piezas": 0}
	for cuarto in [["cocina", cocina, "linoleo"], ["bano", bano, "baldosa"]]:
		if cuarto[1].is_empty():
			continue
		ficha[cuarto[0]] = _caja(cuarto[1][0])
		_piso(nodo, ficha[cuarto[0]], cuarto[2])
		for q in cuarto[1][1]:
			_pieza(nodo, q)
			ficha["piezas"] += 1
	casas.append(ficha)


func _piso(nodo: Node3D, r: Rect2i, material: String) -> void:
	var mi := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(r.size) + Vector2.ONE * (CARA - 0.5) * 2.0
	mi.mesh = p
	mi.material_override = load("res://scripts/3d/casas/materiales_casa.gd").mat(material)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(r.position.x + r.size.x / 2.0, 0.006, r.position.y + r.size.y / 2.0)
	nodo.add_child(mi)


func _pieza(nodo: Node3D, q: Array) -> void:
	var p: Array = q[0]
	var d := Vector3(q[1].x, 0, q[1].y)  # hacia la pared
	var a_lo_largo: Vector3 = Vector3(absf(d.z), 0, absf(d.x))
	var cara: Vector3 = Vector3(q[2].x + 0.5, 0, q[2].y + 0.5) + a_lo_largo * q[3] + d * CARA
	var giro := atan2(-d.x, -d.z)
	var m: Node = mundo.modulo("muebles")
	m.crear(p[0], nodo, Transform3D(Basis(Vector3.UP, giro + p[3]), cara - d * p[2]))
	if p[4].is_empty():
		return
	var n: Node3D = m.crear(p[4][0], nodo, Transform3D(Basis(Vector3.UP, giro), cara - d * p[4][2] + Vector3.UP * p[4][1]))
	var c := Vector2i(floori(cara.x + d.x * 0.1), floori(cara.z + d.z * 0.1))
	for w in mundo.paredes:
		if n and floori(w[1]) == c.x and floori(w[2]) == c.y:
			_colgados.append([n, w[0]])
			break


## Lo que cuelga de una pared se esconde con ella cuando la pared se quita para dejarte ver.
func _process(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0:
		return
	_espera = 0.1
	for c in _colgados:
		if is_instance_valid(c[0]) and is_instance_valid(c[1]):
			c[0].visible = float(c[1].get_meta("fantasma_pared", 0.0)) < 0.5 and c[1].scale.y > 0.7
