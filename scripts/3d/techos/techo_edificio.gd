extends Node3D
## EL TECHO DE UN EDIFICIO puesto en el mundo: cuelga del edificio (edificio.alto) y usa su misma posición.
## La forma y lo que se pisa lo calcula plan_techo.gd (compartido); aquí van las hojas que se abren, los choques,
## los puntos de uso, lo que se esconde según dónde esté el jugador y los caminos de los infectados.

const PasoTecho = preload("res://scripts/3d/techos/paso_techo.gd")
const PuntoUso = preload("res://scripts/3d/techos/punto_uso.gd")
const Trepar = preload("res://scripts/3d/techos/trepar.gd")
const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")
const CorteCamara = preload("res://scripts/3d/corte_camara.gd")
const PuertaCasa = preload("res://scripts/3d/casas/puerta_casa.gd")
const CHOCA_A := 45.0
const MONTAR_YA := 12.0  # m: si llegas tan cerca y no terminó de montarse, se termina de golpe

var modulo: Node3D
var edificio: Node3D
var plan: RefCounted
var trastos: Dictionary  # muebles_techo.gd
var sitio := ""  # dónde está el jugador de este ordenador: "", fuera, techo, atico, hueco
var zona := ""
var abiertas := {}  # trampillas abiertas (número de paso)
var pasos: Array = []
var _z := {}  # zona -> Node3D
var _cuerpo: StaticBody3D
var _luz: OmniLight3D
var _polvo: GPUParticles3D
var _cartel: MeshInstance3D
var _pedido := false
var _hallazgos := false
var hallazgos: Array = []  # [mochila o valija, altura]: se ven solo cuando se ve su sitio


var de_golpe := true  # false: se monta por trozos, uno por encargo (interruptor "creacion_fina")
var _faltan: Array[Callable] = []  # lo que queda por montar


func _ready() -> void:
	name = "Alto"
	for k in plan.mallas:
		_faltan.append(_dibujo.bind(plan.mallas[k], k))
	for k in ["atico", "techo"]:
		if trastos.has(k):
			_faltan.append(_dibujo.bind(trastos[k], k))
	if trastos.has("colgante"):  # la bombilla del ático
		_faltan.append(_dibujo.bind(trastos["colgante"], "vigas"))
	if trastos.has("cartel"):
		_faltan.append(func(): _cartel = _dibujo(trastos["cartel"], "cartel"))
	for i in plan.pasos.size():
		_faltan.append(_poner_paso.bind(i))
	for x in plan.escalas:
		if not x["dentro"]:
			_faltan.append(_puntos_escala.bind(x))
	_faltan.append(_poner_ambiente)
	if de_golpe:
		terminar_ya()
	else:
		Reparto.encargar(_seguir, 1)


## Alrededor de 1 ms de montaje; lo demás, en otro encargo.
func _seguir() -> void:
	if not is_inside_tree() or _faltan.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	while not _faltan.is_empty() and Time.get_ticks_usec() - t0 < 1000:
		_un_trozo()
	if not _faltan.is_empty():
		Reparto.encargar(_seguir, 1)


func _un_trozo() -> void:
	(_faltan.pop_front() as Callable).call()
	edificio.techo.set_meta("fantasma", -1.0)  # (si el tejado ya estaba escondido, que esconda también lo nuevo)


## Lo que falte, ahora mismo (el jugador ya está al lado).
func terminar_ya() -> void:
	while not _faltan.is_empty():
		_un_trozo()


func _puntos_escala(x: Dictionary) -> void:
	_punto(x["pie"] + x["n"] * 0.4, _texto_pie.bind(x), _subir.bind(x, false))
	_punto(x["salida"], _texto_cima.bind(x), _subir.bind(x, true))


## Cómo está un paso, aunque su hoja todavía no esté montada.
func _estado(i: int) -> int:
	return pasos[i].estado if i < pasos.size() else modulo.estado_inicial(self, i)


func _poner_ambiente() -> void:
	if trastos.get("luz", Vector3.INF) != Vector3.INF:
		_luz = OmniLight3D.new()
		_luz.light_color = Color(1.0, 0.7, 0.4)
		_luz.light_energy = 0.9
		_luz.omni_range = 5.5
		_luz.position = trastos["luz"]
		_nodo_de("atico").add_child(_luz)
	if not plan.atico.is_empty():
		_polvo = modulo.polvo_nuevo(plan.atico)
		_nodo_de("atico").add_child(_polvo)


func _nodo_de(k: String) -> Node3D:
	if not _z.has(k):
		var n := Node3D.new()
		n.name = "Techos_" + k
		(edificio.techo if k == "techo" else self).add_child(n)  # (lo de la azotea se funde con el tejado)
		_z[k] = n
	return _z[k]


func _dibujo(m: Mesh, k: String) -> MeshInstance3D:
	var d := MeshInstance3D.new()
	d.mesh = m
	d.visibility_range_end = 70.0 if k == "atico" or k == "vigas" or k.begins_with("hueco") else 260.0
	_nodo_de(k).add_child(d)
	return d


func _poner_paso(i: int) -> void:
	var d: Dictionary = plan.pasos[i]
	var q := PasoTecho.new()
	q.techo = self
	q.d = d
	q.indice = i
	q.estado = modulo.estado_inicial(self, i)
	if d["tipo"] == "trampilla":
		var esc := MeshInstance3D.new()
		esc.mesh = PuertaCasa._malla_hoja("plegable", Color(0.42, 0.44, 0.42) if d["zona"] != "atico" else Color.WHITE)
		var x: Dictionary = plan.escalas.filter(func(z): return z["paso"] == i and z["dentro"])[0]
		var a: Vector3 = x["cima"] - x["pie"]
		esc.basis = Basis(Vector3(1, 0, 0), -atan2(-a.z, a.y))
		esc.position = x["pie"]
		esc.set_meta("sitio", x["pie"])
		esc.visibility_range_end = 40.0
		_nodo_de("escalas").add_child(esc)
		q.escala = esc
		if d["zona"] == "atico":  # la anilla de la que se tira, colgando del techo
			var c := MeshInstance3D.new()
			c.mesh = modulo.malla_cuerda()
			c.position = Vector3(d["c"].x + 0.3, d["y"] - 0.2, d["c"].y)
			c.visibility_range_end = 30.0
			_nodo_de("escalas").add_child(c)
			q.cuerda = c
		_punto(Vector3(d["c"].x, d["suelo"], d["c"].y + 0.55), _texto_bajo.bind(i), _usar_bajo.bind(i, x))
		_punto(Vector3(d["c"].x, d["y"], d["c"].y), _texto_sobre.bind(i), _usar_sobre.bind(i, x))
	else:
		_punto(d["t"] * Vector3(0.05 if d["tipo"] == "puerta" else 0.41, 0, 0) - Vector3(0, d["y"] - d["suelo"], 0), _texto_hoja.bind(i), _usar_hoja.bind(i))
	_nodo_de("caseton" if d["zona"] == "caseton" else ("techo" if d["tipo"] == "trampilla" and d["zona"] == "techo" else ("atico" if d["zona"] == "atico" else "marcos"))).add_child(q)
	pasos.append(q)


func _punto(p: Vector3, texto: Callable, uso: Callable) -> void:
	var q := PuntoUso.new()
	q.texto = texto
	q.al_usar = uso
	add_child(q)
	q.position = p


func clave(i: int) -> String:
	return "%d_%d:%d" % [int(edificio.rect.position.x), int(edificio.rect.position.y), i]


# ---------------------------------------------------------------- lo que se puede hacer

func _agachado() -> bool:
	return Input.is_action_pressed("agacharse")


func _texto_pie(_x: Dictionary) -> String:
	return "Climb the ladder" if modulo.mundo.jugador.trepando == null else ""


func _texto_cima(x: Dictionary) -> String:
	if modulo.mundo.jugador.trepando != null or (x["paso"] >= 0 and pasos[x["paso"]].estado < PasoTecho.ABIERTA):
		return ""
	return "Climb down the ladder"


func _subir(x: Dictionary, desde_arriba: bool) -> void:
	Trepar.agarrar(modulo.mundo.jugador, self, x, desde_arriba)


func _texto_bajo(i: int) -> String:
	if modulo.mundo.jugador.trepando != null:
		return ""
	var q: Node3D = pasos[i]
	if q.d["zona"] != "atico":
		return "Climb to the roof"
	if q.estado == PasoTecho.TRABADA:
		return "Force the attic hatch (noisy)" if q.golpes == 0 else "Hit it again (%d left)" % (PasoTecho.GOLPES - q.golpes)
	if q.estado == PasoTecho.CERRADA:
		return "Pull down the attic ladder"
	return "Push the ladder back up" if _agachado() else "Climb to the attic"


func _usar_bajo(i: int, x: Dictionary) -> void:
	var q: Node3D = pasos[i]
	if q.d["zona"] != "atico":
		_subir(x, false)
	elif q.estado == PasoTecho.TRABADA:
		q.forzar()
	elif q.estado == PasoTecho.CERRADA:
		q.cambiar(PasoTecho.ABIERTA)
	elif _agachado():
		q.cambiar(PasoTecho.CERRADA)
	else:
		_subir(x, false)


func _texto_sobre(i: int) -> String:
	if modulo.mundo.jugador.trepando != null:
		return ""
	var q: Node3D = pasos[i]
	if q.estado == PasoTecho.TRABADA and q.d["zona"] != "atico":
		return "Force the hatch (noisy)" if q.golpes == 0 else "Hit it again (%d left)" % (PasoTecho.GOLPES - q.golpes)
	if q.estado <= PasoTecho.CERRADA:
		return "Unlock the hatch" if q.estado == PasoTecho.TRABADA else "Open the hatch"
	return "Close the hatch" if _agachado() else "Climb down"


func _usar_sobre(i: int, x: Dictionary) -> void:
	var q: Node3D = pasos[i]
	if q.estado == PasoTecho.TRABADA and q.d["zona"] != "atico":
		q.forzar()
	elif q.estado <= PasoTecho.CERRADA:
		q.cambiar(PasoTecho.ABIERTA)
	elif _agachado():
		q.cambiar(PasoTecho.CERRADA)
	else:
		_subir(x, true)


## ¿Está del lado de fuera de esa puerta?
func _por_fuera(i: int) -> bool:
	var l: Vector3 = edificio.a_local(modulo.mundo.jugador.global_position)
	var d: Dictionary = pasos[i].d
	return (Vector2(l.x, l.z) - d["c"]).dot(Vector2(d["n"].x, d["n"].z)) > 0.0


func _texto_hoja(i: int) -> String:
	if modulo.mundo.jugador.trepando != null:
		return ""
	var q: Node3D = pasos[i]
	var que := "window" if q.d["tipo"] == "ventana" else "door"
	match q.estado:
		PasoTecho.TRABADA:
			if _por_fuera(i):
				return "Force the %s (noisy)" % que if q.golpes == 0 else "Hit it again (%d left)" % (PasoTecho.GOLPES - q.golpes)
			return "Unlock the " + que
		PasoTecho.CERRADA:
			return "Open the " + que
		PasoTecho.ABIERTA:
			if que == "window" and not _agachado() and not _por_fuera(i):
				return "" if _con_escala(i) else "Climb out and drop"
			return "Close the " + que
	return "Climb out and drop" if que == "window" and not _con_escala(i) else ""


func _con_escala(i: int) -> bool:
	return plan.escalas.any(func(x): return x["paso"] == i and not x["dentro"])


func _usar_hoja(i: int) -> void:
	var q: Node3D = pasos[i]
	if q.estado == PasoTecho.TRABADA and _por_fuera(i):
		q.forzar()
	elif q.estado <= PasoTecho.CERRADA:
		q.cambiar(PasoTecho.ABIERTA)
	elif q.d["tipo"] == "ventana" and (q.estado == PasoTecho.ROTA or not _agachado()):
		_descolgarse(q.d)
	else:
		q.cambiar(PasoTecho.CERRADA)


## Sale por la ventana del ático: pasa la pierna, se cuelga del marco y se deja caer.
func _descolgarse(d: Dictionary) -> void:
	if _tapado_abajo(d):
		modulo.mundo.mostrar_mensaje("There's something built right below: nowhere to land", 2.0)
		return
	var c := Vector3(d["c"].x, d["suelo"], d["c"].y)
	var x := {"pie": Vector3(c.x, 0, c.z) + d["n"] * 0.05, "cima": c + Vector3(0, 0.55, 0) + d["n"] * 0.05, "salida": c - d["n"] * 0.7,
		"sobre": c + Vector3(0, 0.55, 0), "n": d["n"], "tipo": "madera", "paso": -1, "dentro": false, "colgado": true}
	Trepar.agarrar(modulo.mundo.jugador, self, x, true)


## ¿Hay algo hecho donde caerías? Un garage pegado a la casa no tiene techo que pise: se acababa dentro, sobre sus
## muebles. (La gente, los infectados y lo que se empuja no cuentan.)
func _tapado_abajo(d: Dictionary) -> bool:
	var p: Vector3 = edificio.global_transform * (Vector3(d["c"].x, 0, d["c"].y) + d["n"] * 0.95)
	p.y = MundoVivo.altura(p)
	var pueblos: Node = modulo.mundo.modulo("pueblos")
	if pueblos:
		for g in pueblos.garages.values():
			if g.dentro(p):
				return true
	var forma := CapsuleShape3D.new()
	forma.radius = 0.3
	forma.height = 1.6
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.collision_mask = 1
	q.exclude = [modulo.mundo.jugador.get_rid()]
	q.transform = Transform3D(Basis(), p + Vector3(0, 0.95, 0))
	for c in get_world_3d().direct_space_state.intersect_shape(q, 8):
		if c["collider"] is StaticBody3D:
			return true
	return false


## Quien llega trepando abre lo que haya. Trabado: le da golpes. Devuelve si se puede pasar.
func abrir_para(i: int, por_fuera := false) -> bool:
	var q: Node3D = pasos[i]
	if q.estado >= PasoTecho.ABIERTA:
		return true
	if q.estado == PasoTecho.TRABADA and por_fuera and not (q.d["tipo"] == "trampilla" and q.d["zona"] != "atico"):
		q.forzar()
	else:
		q.cambiar(PasoTecho.ABIERTA)
	return false


# ---------------------------------------------------------------- cada fotograma

func actualizar(j: Vector3, cam: Vector3, d: float, primera: bool, delta: float) -> void:
	if not _faltan.is_empty():
		if d > MONTAR_YA:
			return
		terminar_ya()
	var l: Vector3 = edificio.a_local(j)
	_mirar_sitio(l, d)
	if d < CHOCA_A and _cuerpo == null and not _pedido:
		_pedido = true
		Reparto.encargar(_poner_choques, 0)
	elif d > CHOCA_A * 2 and _cuerpo != null:
		_cuerpo.queue_free()
		_cuerpo = null
		_pedido = false
	var fundido: float = edificio.techo.get_meta("fundido", 0.0)
	var cerca := d < 70.0
	var aire := sitio == "atico" and not primera
	_ver("atico", cerca and (sitio == "atico" or fundido < 0.01))
	_ver("vigas", cerca and not aire and (fundido < 0.01 or sitio == "atico"))
	_ver("marcos", sitio == "atico" or fundido < 0.5)
	_ver("escalas", cerca)
	var en: bool = sitio == "hueco" or edificio.dentro(j)
	for i in 4:
		_ver("hueco%d" % i, cerca and ((en and (primera or 3.0 + i * 3.0 <= l.y + 0.6)) or (i == 3 and sitio == "techo")))
	if _z.has("caseton"):
		var en_caseta: bool = sitio == "hueco" or plan.caseton.has_point(Vector2(l.x, l.z))
		var c: Rect2 = plan.caseton
		var delante := AABB(Vector3(c.position.x, plan.azotea["y"], c.position.y), Vector3(c.size.x, 2.6, c.size.y)).intersects_segment(l + Vector3(0, 1, 0), edificio.a_local(cam)) != null
		CorteCamara.fundir(_z["caseton"], primera or not (en_caseta or delante or fundido > 0.5), delta)
	if _cartel != null:
		var b := _cartel.get_aabb().grow(0.2)
		CorteCamara.fundir(_z["cartel"], primera or (fundido < 0.5 and not b.intersects_segment(l + Vector3(0, 1, 0), edificio.a_local(cam)) != null), delta)
	if _luz != null:
		_luz.visible = d < 25.0 and _z["atico"].visible
	if _polvo != null:
		_polvo.emitting = sitio == "atico"
	for h in hallazgos:
		if is_instance_valid(h[0]):
			var se_ve: bool = _z["atico"].visible if not plan.atico.is_empty() else fundido < 0.5
			if h[0].visible != se_ve:
				h[0].visible = se_ve
	if not _hallazgos and d < 60.0:
		_hallazgos = true
		Reparto.encargar(modulo.poner_botin.bind(self), 1)


func _ver(k: String, si: bool) -> void:
	if _z.has(k) and _z[k].visible != si:
		_z[k].visible = si


func _mirar_sitio(l: Vector3, d: float) -> void:
	zona = ""
	sitio = ""
	if d > 8.0:
		return
	var s: Dictionary = plan.superficie(l.x, l.z, l.y)
	if s.is_empty() or l.y - plan.altura(l.x, l.z, l.y, {}) > 3.4:
		if modulo.mundo.jugador.trepando != null and l.y > 1.0:
			sitio = "fuera" if not edificio.dentro(modulo.mundo.jugador.global_position) else ""
		return
	zona = s["zona"]
	sitio = "hueco" if zona.begins_with("hueco") or zona == "caseton" else zona


func _poner_choques() -> void:
	if not is_inside_tree():
		return
	_cuerpo = StaticBody3D.new()
	_cuerpo.collision_mask = 0
	var listas: Array = plan.choques.values()
	listas.append(trastos.get("choques", []))
	for lista in listas:
		for c in lista:
			var f := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = c[1]
			f.shape = b
			f.transform = c[0]
			_cuerpo.add_child(f)
	add_child(_cuerpo)


## ¿Hay que dejar de dibujar a alguien que está ahí arriba? (el tejado ya no se ve y tú estás en otro sitio)
func tapa_a(p: Vector3) -> bool:
	if edificio.techo.get_meta("fundido", 0.0) < 0.5:
		return false
	var s := zona_de(p)
	if s in ["", "fuera"]:
		return false
	return ("hueco" if s.begins_with("hueco") or s == "caseton" else s) != sitio


func zona_de(p: Vector3) -> String:
	var l: Vector3 = edificio.a_local(p)
	var s: Dictionary = plan.superficie(l.x, l.z, l.y + 0.2)
	if s.is_empty() or l.y - plan.altura(l.x, l.z, l.y + 0.2, {}) > 1.0:
		return ""
	return s["zona"]


# ---------------------------------------------------------------- caminos (infectados y compañía)

## [distancias, de dónde] a todos los nodos, saliendo desde ese punto (local).
func _repartir(l: Vector3, romper: bool) -> Array:
	var dist := {}
	var viene := {}
	var mejor := INF
	var cual := -1
	for i in plan.tramos.size():
		var a: Vector3 = plan.nodos[plan.tramos[i][0]]["p"]
		var b: Vector3 = plan.nodos[plan.tramos[i][1]]["p"]
		var c := Geometry3D.get_closest_point_to_segment(l, a, b)
		var d := Vector3(c.x - l.x, (c.y - l.y) * 4.0, c.z - l.z).length()
		if d < mejor:
			mejor = d
			cual = i
	if cual < 0 or mejor > 45.0:  # (las azoteas grandes pasan de 20 m)
		return [dist, viene, -1]
	for k in 2:
		var u: int = plan.tramos[cual][k]
		dist[u] = l.distance_to(plan.nodos[u]["p"])
		viene[u] = -1
	var cola := dist.keys()
	while not cola.is_empty():
		cola.sort_custom(func(p, q): return dist[p] < dist[q])
		var u: int = cola.pop_front()
		for t in plan.tramos:
			if u != t[0] and u != t[1]:
				continue
			var w: int = t[1] if u == t[0] else t[0]
			var mas := 0.0
			if t[2] >= 0 and _estado(t[2]) < PasoTecho.ABIERTA:
				if not romper:
					continue
				mas = 8.0
			var nd: float = dist[u] + mas + plan.nodos[u]["p"].distance_to(plan.nodos[w]["p"])
			if nd < dist.get(w, INF) - 0.001:
				dist[w] = nd
				viene[w] = u
				if not w in cola:
					cola.append(w)
	return [dist, viene, cual]


func _camino(viene: Dictionary, hasta: int) -> Array:
	var l := []
	while hasta >= 0:
		l.append(hasta)
		hasta = viene[hasta]
	return l


func _plano(l: Vector3) -> Vector3:
	var g: Vector3 = edificio.global_transform * l
	return Vector3(g.x, 0, g.z)


func ruta_bajar(desde: Vector3, hasta: Vector3, romper: bool) -> PackedVector3Array:
	var r := PackedVector3Array()
	var l: Vector3 = edificio.a_local(desde)
	var z := zona_de(desde)
	var mejor := INF
	var cual := -1
	var q := _repartir(l, romper)
	var h: Vector3 = edificio.a_local(hasta)
	for u in q[0]:
		if plan.nodos[u]["suelo"]:
			var d: float = q[0][u] + plan.nodos[u]["p"].distance_to(h)
			if d < mejor:
				mejor = d
				cual = u
	if cual >= 0:
		var c := _camino(q[1], cual)
		c.reverse()
		for u in c:
			r.append(_plano(plan.nodos[u]["p"]))
		return r
	for i in abiertas:  # sin escalones: se deja caer por la trampilla
		if plan.pasos[i]["zona"] == z:
			r.append(_plano(Vector3(plan.pasos[i]["c"].x, 0, plan.pasos[i]["c"].y)))
			return r
	r.append(_plano(l.lerp(Vector3(h.x, l.y, h.z), 0.02)))  # no hay salida: se queda mirando
	return r


func ruta_subir(desde: Vector3, hasta: Vector3, romper: bool) -> PackedVector3Array:
	var r := PackedVector3Array()
	var q := _repartir(edificio.a_local(hasta), romper)
	var a: Vector3 = edificio.a_local(desde)
	var mejor := INF
	var cual := -1
	for u in q[0]:
		if plan.nodos[u]["suelo"]:
			var d: float = q[0][u] + plan.nodos[u]["p"].distance_to(a)
			if d < mejor:
				mejor = d
				cual = u
	var medio := Vector3.INF
	if cual < 0:  # no llega: se juntan al pie de la escalera de mano (o debajo de ti)
		for n in plan.nodos:
			if n.has("pie"):
				medio = n["p"]
		if medio == Vector3.INF:
			return r
	else:
		medio = plan.nodos[cual]["p"]
	var g: Vector3 = edificio.global_transform * medio
	if Vector2(g.x - desde.x, g.z - desde.z).length() > 0.9 or absf(g.y - desde.y) > 1.5:
		r = modulo.mundo.ruta(desde, g, romper)
		if r.is_empty() and absf(g.y - desde.y) < 1.5:
			r.append(_plano(medio))
	if cual >= 0 and not (r.is_empty() and absf(g.y - desde.y) > 1.5):
		for u in _camino(q[1], cual):
			r.append(_plano(plan.nodos[u]["p"]))
		r.append(Vector3(hasta.x, 0, hasta.z))
	elif r.is_empty():
		r.append(Vector3(desde.x, 0, desde.z))
	return r


func ruta_arriba(desde: Vector3, hasta: Vector3, romper: bool) -> PackedVector3Array:
	var r := PackedVector3Array()
	var a: Vector3 = edificio.a_local(desde)
	var b: Vector3 = edificio.a_local(hasta)
	var za := zona_de(desde)
	var zb := zona_de(hasta)
	var recto := za == zb and absf(a.y - b.y) < 0.8 and za != "fuera"
	if recto and plan.caseton.size != Vector2.ZERO and za == "techo":
		recto = AABB(Vector3(plan.caseton.position.x, -1, plan.caseton.position.y), Vector3(plan.caseton.size.x, 99, plan.caseton.size.y)).grow(0.3).intersects_segment(Vector3(a.x, 5, a.z), Vector3(b.x, 5, b.z)) == null
	if recto:
		r.append(Vector3(hasta.x, 0, hasta.z))
		return r
	var p := _repartir(a, romper)
	var q := _repartir(b, romper)
	if p[2] == q[2] and p[2] >= 0:
		r.append(Vector3(hasta.x, 0, hasta.z))
		return r
	var mejor := INF
	var cual := -1
	for u in p[0]:
		if q[0].has(u) and p[0][u] + q[0][u] < mejor:
			mejor = p[0][u] + q[0][u]
			cual = u
	if cual < 0:
		return ruta_bajar(desde, hasta, romper)
	var c := _camino(p[1], cual)
	c.reverse()
	c.append_array(_camino(q[1], cual).slice(1))
	for u in c:
		r.append(_plano(plan.nodos[u]["p"]))
	r.append(Vector3(hasta.x, 0, hasta.z))
	return r
