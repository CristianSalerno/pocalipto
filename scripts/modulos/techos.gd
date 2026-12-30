extends Node3D
## MÓDULO TECHOS (MS-techos): escaleras por fuera, azoteas, áticos y las entradas de arriba.
## Qué lleva cada planta: datos/techos.gd. Cómo se hace: scripts/3d/techos/. Interruptor "techos" del menú F2.
## Cada edificio decide con su propio azar qué escalera le toca; el plano se calcula en otro hilo al acercarse.

const Hilos := preload("res://scripts/hilos.gd")
const Datos = preload("res://datos/techos.gd")
const Plan = preload("res://scripts/3d/techos/plan_techo.gd")
const TechoEdificio = preload("res://scripts/3d/techos/techo_edificio.gd")
const Muebles = preload("res://scripts/3d/techos/muebles_techo.gd")
const PasoTecho = preload("res://scripts/3d/techos/paso_techo.gd")
const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")
const PuertaCasa = preload("res://scripts/3d/casas/puerta_casa.gd")
const Malla = preload("res://scripts/3d/casas/malla_casa.gd")
const HACER_A := 235.0  # m: desde aquí ya se ve la escalera
const YA := 60.0
const CON_INFECTADO := 0.18
const SIN_DANO := 3.3  # m que se caen sin hacerse nada (un piso, colgándose)
const DANO_METRO := 11.0
const SE_ANDA := 0.72  # pendiente a partir de la que resbalas

var mundo: Node3D
var activo := false
var techos: Array = []  # techo_edificio.gd ya hechos
var variantes := {}  # edificio -> {sub, lado...}
var forzando := false
var _de_casilla := {}  # casilla -> [techo_edificio...]
var _cambios := {}  # clave -> estado (lo que se guarda)
var _visitados := {}
var _cola: Array = []
var _tarea := -1
var _haciendo: Node3D
var _hecho := {}
var _cuenta := 0.0
var _paso_dado := 0.0
var _antes := Vector3.ZERO
var _resbala := 0.0
static var _cuerda: ArrayMesh
static var _mat_polvo: ParticleProcessMaterial
static var _malla_polvo: QuadMesh


func _exit_tree() -> void:
	Hilos.cerrando = true
	if _tarea >= 0:
		Hilos.esperar(_tarea)
		_tarea = -1
	if MundoVivo.techos == self:
		MundoVivo.techos = null


# ---------------------------------------------------------------- qué lleva cada edificio

func poner_lugares() -> void:
	if not Fisica.on("techos") or mundo.modulo("casas") == null or not mundo.modulo("casas").activo:
		return
	activo = true
	MundoVivo.techos = self
	for n in Muebles.PIEZAS + ["gato_tramo", "gato_aros", "gato_cima", "incendio_tramo", "incendio_rellano", "incendio_paso", "madera_tramo",
			"madera_rellano", "mano_corta", "mano_larga", "plegable", "brocal", "marco_atico", "marco_ventana_atico", "puerta_dermatina"]:
		Mat.pieza(n)
	for n in ["oxido", "madera", "madera_suelo", "tabla", "hormigon", "metal", "yeso", "pintura", "chapa_techo"]:
		Mat.mat(n)
	# Las hojas de color fijo (cada una se arma una vez y guardada queda), la cuerda y el polvo
	for h in [["trampilla_metal", Color(0.8, 0.8, 0.8)], ["trampilla_madera", Color(0.8, 0.8, 0.8)], ["puerta_atico", Color(0.34, 0.4, 0.38)],
			["plegable", Color(0.42, 0.44, 0.42)], ["plegable", Color.WHITE]]:
		PuertaCasa._malla_hoja(h[0], h[1])
	malla_cuerda()
	polvo_nuevo({"x0": 0.0, "x1": 1.0, "y": 0.0, "bm": 0.0}).free()
	for e in mundo.modulo("casas").edificios:
		if Datos.CASAS.has(e.obra.nombre_planta):
			Mat.mat(e.obra.piel["muro"])
			for n in ["puerta_atico", "hoja_ventana_atico"]:  # (hacer la hoja en mitad de la partida era un tirón)
				PuertaCasa._malla_hoja(n, e.obra.tinte_marco)
			variantes[e] = _elegir(e)
			_cola.append(e)


func _elegir(e: Node3D) -> Dictionary:
	var r: RandomNumberGenerator = mundo.modulos.azar(e.semilla, "techos")
	var d: Dictionary = Datos.CASAS[e.obra.nombre_planta]
	var pesos: Dictionary = d["subidas"]
	var n := r.randf() * 100.0
	var sub := "nada"
	for k in pesos:
		n -= pesos[k]
		if n <= 0.0:
			sub = k
			break
	var orden := [sub]
	for k in pesos:  # si esa no cabe, prueba las otras
		if k != sub and k != "nada" and sub != "nada":
			orden.append(k)
	var p := Plan.new()
	p.obra = e.obra
	var lados := ["n", "e", "o"]
	if r.randf() < 0.5:
		lados = ["e", "o", "n"]
	elif r.randf() < 0.5:
		lados = ["o", "e", "n"]
	var esp := r.randf() < 0.5
	var rota := r.randf() < 0.2
	var vent := r.randf() < 0.45
	for s in orden:
		match s:
			"incendio":
				for l in lados:
					var largo: float = e.obra.ancho if l in ["n", "s"] else e.obra.fondo
					if largo >= 7.0 and _cabe(e, l, 0.0, largo, 2.7):
						return {"sub": s, "lado": l, "esp": esp, "rota": rota}
			"gato":
				for l in lados:
					var u: float = p.libre(l)
					if u >= 0.0 and _cabe(e, l, u - 0.5, u + 0.5, 1.3):
						return {"sub": s, "lado": l}
			"madera":
				var l: String = d["atico"][0]["puerta"]
				var bm: float = _medio(e, d)
				for k in [esp, not esp]:
					# +x del marco: en "o" va hacia +z; el tramo sale hacia -x del marco
					var hacia := (-1.0 if l == "o" else 1.0) * (-1.0 if k else 1.0)
					if _cabe(e, l, minf(bm + hacia * 4.7, bm - hacia * 0.8), maxf(bm + hacia * 4.7, bm - hacia * 0.8), 1.4):
						return {"sub": s, "esp": k}
			"mano":
				if d.has("atico"):
					var v: bool = vent and d["atico"][0]["ventana"] != ""
					var bm: float = _medio(e, d)
					for k in [v, not v]:
						var l: String = d["atico"][0]["ventana" if k else "puerta"]
						if l != "" and _cabe(e, l, bm - 0.5, bm + 0.5, 1.9):
							return {"sub": s, "vent": k}
				else:
					for l in lados:
						var u: float = p.libre(l, 0.3)
						if u >= 0.0 and _cabe(e, l, u - 0.5, u + 0.5, 1.9):
							return {"sub": s, "lado": l}
	return {"sub": "nada"}


func _medio(e: Node3D, d: Dictionary) -> float:
	var r: Array = e.obra.planta["tejados"][d["atico"][0]["t"]]["r"]
	return r[1] + r[3] / 2.0


## El punto que queda a "v" metros de esa pared, a la altura "u" (en el sitio de la casa).
func _afuera(e: Node3D, lado: String, u: float, v: float) -> Vector3:
	match lado:
		"n": return Vector3(u, 0, -v)
		"s": return Vector3(u, 0, e.obra.fondo + v)
		"o": return Vector3(-v, 0, u)
	return Vector3(e.obra.ancho + v, 0, u)


## ¿Ese trozo de pared tiene sitio delante? (ni otra casa, ni valla, ni la propia casa en L, ni garages o trastos)
func _cabe(e: Node3D, lado: String, u0: float, u1: float, fondo: float) -> bool:
	var casas: Node3D = mundo.modulo("casas")
	var pueblos: Node3D = mundo.modulo("pueblos")
	if pueblos:  # garages, autos y trastos de patio (menos lo que pisa la propia casa: ella misma, sus caminos)
		var ca: Vector3 = e.transform * _afuera(e, lado, u0, 0.1)
		var cb: Vector3 = e.transform * _afuera(e, lado, u1, fondo)
		var hueco := Rect2(ca.x, ca.z, 0, 0).expand(Vector2(cb.x, cb.z))
		var c0: Vector3 = e.transform * Vector3(0.5, 0, 0.5)
		var c1: Vector3 = e.transform * Vector3(e.obra.ancho - 0.5, 0, e.obra.fondo - 0.5)
		var casa := Rect2(c0.x, c0.z, 0, 0).expand(Vector2(c1.x, c1.z))
		for o: Rect2 in pueblos.ocupados:
			if o.intersects(hueco) and not o.intersects(casa):
				return false
	var u := u0
	while true:
		var v := 0.4
		while v <= fondo:
			var g: Vector3 = e.transform * _afuera(e, lado, u, v)
			var c := Vector2i(floori(g.x), floori(g.z))
			if casas.de_casilla.has(c) or casas.vallas.has(c):
				return false
			v += 0.75
		if u >= u1:
			return true
		u = minf(u + 0.7, u1)
	return true


# ---------------------------------------------------------------- hacerlos

func empezar(_nueva: bool) -> void:
	if activo:
		_ya(mundo.jugador.global_position)


## Lo de al lado, sin esperar (al empezar o al cargar encima de un techo).
func _ya(p: Vector3) -> void:
	for e in _cola.duplicate():
		if mundo.modulo("casas")._lejos_de(e, p) < YA and e != _haciendo:
			_cola.erase(e)
			var plan: RefCounted = Plan.pedir(e.obra, variantes[e])
			_montar(e, plan, Muebles.calcular(plan, e.semilla), true)


func _calcular(obra: RefCounted, v: Dictionary, semilla: int, hecho: RefCounted) -> void:
	var plan := hecho if hecho != null else Plan.calcular(obra, v)
	_hecho = {"plan": plan, "trastos": Muebles.calcular(plan, semilla)}


func _montar(e: Node3D, plan: RefCounted, trastos: Dictionary, ya := false) -> void:
	if not is_instance_valid(e) or e.alto != null:
		return
	if e.rotura != null and e.rotura.caido < 99:  # (se vino abajo: ya no tiene azotea)
		return
	var t := TechoEdificio.new()
	t.modulo = self
	t.edificio = e
	t.plan = plan
	t.trastos = trastos
	t.de_golpe = ya or not Reparto.activo() or not Ajustes.con_ahorro("creacion_fina")
	e.alto = t
	e.add_child(t)
	techos.append(t)
	var g: Transform3D = e.transform
	var a: Vector3 = g * Vector3(plan.zona_total.position.x, 0, plan.zona_total.position.y)
	var b: Vector3 = g * Vector3(plan.zona_total.end.x, 0, plan.zona_total.end.y)
	for x in range(floori(minf(a.x, b.x)), ceili(maxf(a.x, b.x))):
		for z in range(floori(minf(a.z, b.z)), ceili(maxf(a.z, b.z))):
			var c := Vector2i(x, z)
			if not _de_casilla.has(c):
				_de_casilla[c] = []
			_de_casilla[c].append(t)


func _process(delta: float) -> void:
	if not activo or mundo.jugador == null:
		return
	var j: Vector3 = mundo.jugador.global_position
	if _tarea >= 0 and WorkerThreadPool.is_task_completed(_tarea):
		Hilos.esperar(_tarea)
		_tarea = -1
		var k := Plan.clave_de(_haciendo.obra, variantes[_haciendo])
		if not Plan._hechos.has(k):
			Plan._hechos[k] = _hecho["plan"]
		Reparto.encargar(_montar.bind(_haciendo, Plan._hechos[k], _hecho["trastos"]), 1)
		_haciendo = null
	_cuenta -= delta
	if _tarea < 0 and _cuenta <= 0.0:
		var mejor := HACER_A
		for e in _cola:
			var d: float = mundo.modulo("casas")._lejos_de(e, j)
			if d < mejor:
				mejor = d
				_haciendo = e
		if _haciendo != null:
			_cola.erase(_haciendo)
			var e := _haciendo
			_tarea = WorkerThreadPool.add_task(_calcular.bind(e.obra, variantes[e], e.semilla, Plan._hechos.get(Plan.clave_de(e.obra, variantes[e]))), false, "techo")
		else:
			_cuenta = 0.7
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var fino: bool = Ajustes.con_ahorro("calculo_fino")
	var turno := Engine.get_process_frames()
	for t in techos:
		turno += 1
		var d: float = mundo.modulo("casas")._lejos_de(t.edificio, j)
		# A más de 72 m ya está todo apagado: basta con mirarlo uno de cada 8 fotogramas (por turnos)
		if fino and d > 72.0 and turno % 8 != 0 and t.edificio.techo.get_meta("fundido", 0.0) <= 0.0:
			continue
		if d < 95.0:
			t.actualizar(j, cam.global_position, d, mundo.primera_persona, delta)
			if d < 90.0 and not _visitados.has(t.clave(0)):
				_poblar(t, j)
	_sonar(j, delta)


## A veces hay alguien arriba (una vez por partida; en compañía lo pone el anfitrión).
func _poblar(t: Node3D, j: Vector3) -> void:
	_visitados[t.clave(0)] = true
	if Red.activa() and not Red.es_anfitrion():
		return
	var r: RandomNumberGenerator = mundo.modulos.azar(t.edificio.semilla, "arriba")
	if r.randf() > CON_INFECTADO:
		return
	var l := []
	for n in t.plan.nodos:
		if not n["suelo"] and not n.has("puerta") and (n["p"].y > 9.0 or not t.plan.atico.is_empty() or n.has("fin")):
			l.append(n["p"])
	if l.is_empty():
		return
	var g: Vector3 = t.edificio.transform * (l[r.randi() % l.size()] + Vector3(0, 0.05, 0))
	if g.distance_to(j) > 14.0:
		Reparto.encargar(mundo.crear_enemigo.bind(g))


func poner_botin(t: Node3D) -> void:
	var b: Node3D = mundo.modulo("botin")
	if b == null or not t.is_inside_tree():
		return
	for q in t.trastos["botin"]:  # (cuelga del módulo: su clave es la posición en el mundo)
		var h: Node3D = load("res://scripts/3d/botin/hallazgo.gd").poner(self, b, q[0], t.edificio.transform * (q[1] as Vector3), q[2] + t.edificio.rotation.y)
		t.hallazgos.append([h, (q[1] as Vector3).y])
		if t.edificio.rotura != null and t.edificio.rotura.caido < 99:  # (llegó tarde: el techo ya se vino abajo)
			mundo.modulo("destruccion").bajar_hallazgo(t.edificio, h)


# ---------------------------------------------------------------- pisar

# ---------------------------------------------------------------- a cubierto (la nieve no entra en las casas)

func a_cubierto(p: Vector3) -> bool:
	return mundo.modulo("casas").en(p) != null


## Hasta qué altura no nieva en esa casilla de una casa: bajo el faldón del ático, bajo la caseta de la azotea
## o, si no hay nada de eso, bajo el tejado (la azotea y las tejas sí se nievan).
func alto_cobijo(p: Vector3) -> float:
	var e: Node3D = mundo.modulo("casas").en(p)
	var l: Vector3 = e.a_local(p)
	var suelo: float = e.global_position.y
	for t in _cerca(p):
		if t.edificio != e:
			continue
		if not t.plan.atico.is_empty():
			var a: Dictionary = t.plan.atico
			var teja: float = a["y"] - 0.04 + a["alto"] - (absf(l.z - a["bm"]) + 0.5) * a["pend"]
			return suelo + maxf(a["y"] + 0.1, teja - 0.1)
		if t.plan.caseton.has_point(Vector2(l.x, l.z)):
			return suelo + t.plan.azotea["y"] + 2.2
	var alto := INF
	for q in e.obra.planta["tejados"]:
		var r := Rect2(q["r"][0], q["r"][1], q["r"][2], q["r"][3])
		if r.has_point(Vector2(l.x, l.z)):
			alto = minf(alto, q["y"] - 0.1)
	return suelo + (alto if alto < INF else 2.4)


func _cerca(p: Vector3) -> Array:
	return _de_casilla.get(Vector2i(floori(p.x), floori(p.z)), [])


func altura(p: Vector3) -> float:
	var mejor := -INF
	for t in _cerca(p):
		var l: Vector3 = t.edificio.a_local(p)
		if t.edificio.rotura != null and t.edificio.rotura.sin_techo(p):
			continue
		mejor = maxf(mejor, t.plan.altura(l.x, l.z, l.y, t.abiertas))
	return mejor


## [superficie, techo] que se está pisando (o []).
func _pisa(p: Vector3) -> Array:
	for t in _cerca(p):
		var l: Vector3 = t.edificio.a_local(p)
		if t.edificio.rotura != null and t.edificio.rotura.sin_techo(p):
			continue
		var s: Dictionary = t.plan.superficie(l.x, l.z, l.y)
		if not s.is_empty() and l.y - t.plan.altura(l.x, l.z, l.y, {}) < 0.3:
			return [s, t]
	return []


## Lo que frenan los escalones y los tejados; de uno empinado te vas resbalando.
func en_cuesta(p: Vector3, objetivo: Vector3) -> Vector3:
	var q := _pisa(p)
	if q.is_empty():
		return objetivo
	var l: Vector3 = q[1].edificio.a_local(p)
	var c := Plan.cuesta(q[0], l.x, l.z)
	var pend := c.length()
	if pend < 0.05:
		return objetivo
	if q[0]["mat"] != "tejado":
		return objetivo * 0.8
	if pend <= SE_ANDA:
		return objetivo * lerpf(0.8, 0.5, pend / SE_ANDA)
	var g: Vector3 = q[1].edificio.transform.basis * Vector3(c.x, 0, c.y).normalized()
	if _resbala <= 0.0:
		_resbala = 0.9
		Red.extra.hogar.emitir("techos/resbala", p, &"Pasos", 0.0, randf_range(0.9, 1.1), 20.0)
	return objetivo * 0.4 + g * 2.4


## El jugador llegó al suelo desde arriba.
func al_caer(j: Node3D, alto: float) -> void:
	if alto < 0.7 or j.muerto:
		return
	Red.extra.hogar.emitir("techos/caida", j.global_position, &"Pasos", clampf(alto * 2.0 - 8.0, -8.0, 4.0), randf_range(0.92, 1.05), 25.0)
	if alto > SIN_DANO:
		mundo.jugador_herido((alto - SIN_DANO) * DANO_METRO + 4.0, j.global_position, "caida")
		atraer(j.global_position, 9.0)


## Pasos en hierro, tablas y tejas (los de siempre siguen debajo).
func _sonar(j: Vector3, delta: float) -> void:
	_resbala -= delta
	var d := Vector2(j.x - _antes.x, j.z - _antes.z).length()
	_antes = j
	if d > 2.0 or mundo.jugador.trepando != null or SonidoVivo.on("pasos_nuevos"):  # (ya suena la pisada de ese suelo)
		return
	_paso_dado += d
	if _paso_dado < 0.8:
		return
	_paso_dado = 0.0
	var q := _pisa(j)
	if q.is_empty() or q[0]["mat"] == "piedra":
		return
	var flojo := -8.0 if mundo.jugador.modo == "agachado" else 0.0
	Red.extra.hogar.emitir({"metal": "techos/paso_metal", "madera": "techos/peldano_madera", "tejado": "techos/tejado"}[q[0]["mat"]], j, &"Pasos", -4.0 + flojo, randf_range(0.9, 1.1), 20.0)


## ¿El jugador está al aire libre encima de esa casa? (llueve, aunque haya casa en esa casilla)
func al_aire(e: Node3D) -> bool:
	return e != null and e.alto != null and e.alto.sitio == "techo"


# ---------------------------------------------------------------- infectados

## Techo en el que está alguien (null si está en el suelo o dentro de la casa).
func _arriba(p: Vector3) -> Node3D:
	if p.y < 0.5:
		return null
	for t in _cerca(p):
		if t.zona_de(p) != "":
			return t
	return null


func ruta(desde: Vector3, hasta: Vector3, romper: bool) -> PackedVector3Array:
	if not activo:
		return PackedVector3Array()
	var a := _arriba(desde)
	var b := _arriba(hasta)
	if a == null and b == null:
		var j: Node3D = mundo.jugador
		if j.trepando != null and hasta.distance_to(j.global_position) < 0.5 and not j.trepando.e["dentro"]:
			var pie: Vector3 = j.trepando.pie + j.trepando.n * 0.7  # colgado de una escalera: lo esperan abajo
			if desde.distance_to(pie) > 0.8 and hasta.distance_to(Vector3(pie.x, hasta.y, pie.z)) > 0.45:
				return mundo.ruta(desde, Vector3(pie.x, 0, pie.z), romper)
		return PackedVector3Array()
	if a == b:
		return a.ruta_arriba(desde, hasta, romper)
	if a != null:
		return a.ruta_bajar(desde, hasta, romper)
	return b.ruta_subir(desde, hasta, romper)


func obstaculo(pos: Vector3, siguiente: Vector3) -> Node3D:
	if pos.y < 1.5:
		return null
	for t in _cerca(pos):
		for q in t.pasos:
			if q.estado >= PasoTecho.ABIERTA or q.d["tipo"] != "puerta":
				continue
			var g: Vector3 = t.edificio.transform * Vector3(q.d["c"].x, q.d["suelo"], q.d["c"].y)
			if absf(g.y - pos.y) < 1.2 and Vector2(g.x - pos.x, g.z - pos.z).length() < 1.15 and Vector2(g.x - siguiente.x, g.z - siguiente.z).length() < 1.2:
				return q
	return null


## Un ruido fuerte: los infectados de alrededor van a ver.
func atraer(p: Vector3, radio: float) -> void:
	if Red.activa() and not Red.es_anfitrion():
		Red.extra.techos.ruido(p, radio)
		return
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.get("remoto") or not e.has_method("oir_grunido"):
			continue
		var d := Vector2(e.global_position.x - p.x, e.global_position.z - p.z).length()
		if d < radio:
			e.oir_grunido(p, randf_range(0.2, 0.8) + d * 0.04)


# ---------------------------------------------------------------- lo que cambia y se guarda

## Cómo se encuentra cada paso la primera vez.
func estado_inicial(t: Node3D, i: int) -> int:
	var k: String = t.clave(i)
	if _cambios.has(k):
		return _cambios[k]
	var r: RandomNumberGenerator = mundo.modulos.azar(t.edificio.semilla, "paso%d" % i)
	var n := r.randf()
	match t.plan.pasos[i]["tipo"]:
		"trampilla":
			return PasoTecho.TRABADA if n < 0.3 else (PasoTecho.ABIERTA if n > 0.88 else PasoTecho.CERRADA)
		"puerta":
			return PasoTecho.TRABADA if n < 0.35 else (PasoTecho.ABIERTA if n > 0.85 else PasoTecho.CERRADA)
	return PasoTecho.TRABADA if n < 0.4 else PasoTecho.CERRADA


func cambiar(k: String, estado: int, de_red := false) -> void:
	_cambios[k] = estado
	for t in techos:
		for i in t.pasos.size():
			if t.clave(i) == k:
				t.pasos[i].poner_estado(estado, true)
	if not de_red and Red.activa():
		Red.extra.techos.avisar(k, estado)


func guardar() -> Dictionary:
	return {"cambios": _cambios.duplicate(), "visitados": _visitados.keys()}


func cargar(d: Dictionary) -> void:
	for k in d.get("visitados", []):
		_visitados[k] = true
	poner_cambios(d.get("cambios", {}))
	if activo:
		_ya(mundo.jugador.global_position)


func poner_cambios(d: Dictionary) -> void:
	_cambios.merge(d, true)
	for t in techos:
		for i in t.pasos.size():
			if d.has(t.clave(i)):
				t.pasos[i].poner_estado(d[t.clave(i)], false)


func pistas() -> Array:
	if mundo.jugador != null and mundo.jugador.trepando != null:
		return [{"accion": "mover_arriba", "texto": "Climb"}, {"accion": "mover_abajo", "texto": "Down"}, {"accion": "rodar", "texto": "Let go"}]
	return []


# ---------------------------------------------------------------- piezas compartidas

func malla_cuerda() -> ArrayMesh:
	if _cuerda == null:
		var m := Malla.new()
		m.caja("tabla", Vector3(0, -0.3, 0), Vector3(0.018, 0.6, 0.018), Color(0.75, 0.65, 0.45))
		m.caja("madera", Vector3(0, -0.63, 0), Vector3(0.16, 0.05, 0.05), Color(0.7, 0.2, 0.14))
		_cuerda = m.hacer()
	return _cuerda


func polvo_nuevo(a: Dictionary) -> GPUParticles3D:
	if _malla_polvo == null:
		_mat_polvo = ParticleProcessMaterial.new()
		_mat_polvo.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		_mat_polvo.emission_box_extents = Vector3(3.0, 0.9, 1.2)
		_mat_polvo.direction = Vector3(0.3, -1, 0.2)
		_mat_polvo.spread = 90.0
		_mat_polvo.gravity = Vector3.ZERO
		_mat_polvo.initial_velocity_min = 0.02
		_mat_polvo.initial_velocity_max = 0.09
		_malla_polvo = QuadMesh.new()
		_malla_polvo.size = Vector2(0.014, 0.014)
		var m := StandardMaterial3D.new()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.95, 0.88, 0.72, 0.5)
		_malla_polvo.material = m
	var p := GPUParticles3D.new()
	p.amount = 46
	p.lifetime = 7.0
	p.preprocess = 4.0
	p.process_material = _mat_polvo
	p.draw_pass_1 = _malla_polvo
	p.position = Vector3((a["x0"] + a["x1"]) / 2, a["y"] + 1.0, a["bm"])
	p.emitting = false
	return p


## (menú F2) Al pie de la escalera más cercana de esa clase.
func destino(clase: String) -> Vector3:
	var mejor := INF
	var r := Vector3.INF
	for e in variantes:
		if variantes[e]["sub"] != clase:
			continue
		var plan: RefCounted = null
		var d: float = mundo.modulo("casas")._lejos_de(e, mundo.jugador.global_position)
		if d < mejor and d > 1.0:
			mejor = d
			plan = Plan.pedir(e.obra, variantes[e])
			for n in plan.nodos:
				if n["suelo"] and n["p"].y < 0.5 and not e.dentro(e.transform * (n["p"] as Vector3)):
					r = e.transform * (n["p"] as Vector3)
	return r
