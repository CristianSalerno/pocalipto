extends RefCounted
## Lo común de las pruebas de casas: cargar el mundo siempre igual, montar un edificio entero y "inundarlo" andando.
const PASO := 0.2

var t: SceneTree
var m: Node3D
var casas: Node3D
var ventanas: Node  # hogar/ventana_uso.gd
var empujando := false  # true = los muebles sueltos no cuentan (se apartan andando contra ellos)
var _forma := PhysicsShapeQueryParameters3D.new()


func cargar(arbol: SceneTree) -> void:
	t = arbol
	var j = t.root.get_node("Ajustes")
	j.mapa_aleatorio = false; j.intro = false; j.patio_vehiculos = false; j.hora_inicio = 12; j.semilla_pruebas = 4321
	t.change_scene_to_file("res://escenas/mundo_3d.tscn")
	await cuadros(60)
	m = t.current_scene
	while m.precalentando():
		await t.process_frame
	m.reloj.minutos_por_segundo = 0
	m.supervivencia.salud = 100.0
	for q in ["limosna"]:  # (el inspector abre diálogos y frena la prueba)
		if m.modulo(q):
			m.modulo(q).set_process(false)
	for b in t.get_nodes_in_group("animales"):
		b.queue_free()
	t.process_frame.connect(_sano)
	casas = m.modulo("casas")
	ventanas = m.modulo("hogar").ventanas
	var c := CapsuleShape3D.new()
	c.radius = 0.29
	c.height = 1.4
	_forma.shape = c
	_forma.collision_mask = 1 | 4 | 16


## Nadie se muere ni se cansa a mitad de una prueba.
func _sano() -> void:
	if is_instance_valid(m) and m.supervivencia:
		m.supervivencia.salud = 100.0
		m.supervivencia.energia = 100.0


func cuadros(n: int) -> void:
	for i in n:
		await t.process_frame


## El edificio entero ya: interior, muebles, rutas y techos.
func montar(e: Node3D) -> void:
	m.jugador.global_position = e.global_transform * Vector3(e.obra.ancho / 2.0, 0, e.obra.fondo + 2.5)
	m.jugador.velocity = Vector3.ZERO
	e.montar(0)
	Reparto.terminar_todo()
	var tope := 400
	while (e._pasos_pendientes > 0 or not e.montada) and tope > 0:
		tope -= 1
		OS.delay_msec(4)
		await t.process_frame
	for h in habitaciones(e):
		h.ya()
		while h.fase != "puesta" and tope > 0:  # (otro hilo la está pensando)
			tope -= 1
			OS.delay_msec(4)
			await t.process_frame
		h.ya()
	if e.alto == null and m.modulo("techos"):
		m.modulo("techos")._ya(m.jugador.global_position)  # (el ático se hace más tarde, de a poco)
	if e.alto:
		e.alto.terminar_ya()
	Reparto.terminar_todo()
	await cuadros(3)
	await t.physics_frame
	await t.physics_frame


func habitaciones(e: Node3D) -> Array:
	return m.modulo("muebles").habitaciones.filter(func(h): return is_instance_valid(h) and h.hab.get("edificio") == e)


func suelo(p: Vector3) -> float:
	return ventanas.suelo(p, p.y)


## Lo que choca con el jugador de pie en p (vacío = cabe).
func choca(p: Vector3) -> Array:
	_forma.exclude = [m.jugador.get_rid()]
	_forma.transform = Transform3D(Basis(), p + Vector3(0, 0.92, 0))
	var l := m.get_world_3d().direct_space_state.intersect_shape(_forma, 12)
	return l.filter(func(c): return not c["collider"] is RigidBody3D) if empujando else l


## Todo lo que se alcanza andando desde fuera. {Vector3i: posición}. caidas = bordes por los que te irías abajo.
func inundar(e: Node3D, desde: Array, caidas := []) -> Dictionary:
	var visto := {}
	var cola: Array[Vector3] = []
	var base: Vector3 = e.global_position
	var zona: Rect2 = e.rect.grow(2.0)
	var clave := func(p: Vector3) -> Vector3i:
		return Vector3i(roundi((p.x - base.x) / PASO), roundi(p.y / 0.3), roundi((p.z - base.z) / PASO))
	for d in desde:
		var p := Vector3(base.x + roundf((d.x - base.x) / PASO) * PASO, d.y, base.z + roundf((d.z - base.z) / PASO) * PASO)
		p.y = suelo(p)
		if choca(p).is_empty():
			visto[clave.call(p)] = p
			cola.append(p)
	while not cola.is_empty():
		var p: Vector3 = cola.pop_back()
		for d in [Vector3(PASO, 0, 0), Vector3(-PASO, 0, 0), Vector3(0, 0, PASO), Vector3(0, 0, -PASO)]:
			var q: Vector3 = p + d
			if not zona.has_point(Vector2(q.x, q.z)):
				continue
			q.y = suelo(q)
			var k: Vector3i = clave.call(q)
			if visto.has(k) or not choca(q).is_empty():
				continue
			if absf(q.y - p.y) > 0.4:
				if q.y < p.y - 0.6:
					caidas.append([p, q])
				continue
			visto[k] = q
			cola.append(q)
	return visto


func cerca(visto: Dictionary, p: Vector3, radio: float) -> bool:
	for q in visto.values():
		if absf(q.y - p.y) < 0.6 and Vector2(q.x - p.x, q.z - p.z).length() < radio:
			return true
	return false


func quien(p: Vector3) -> String:
	var s := []
	for c in choca(p):
		var n = c["collider"]
		s.append(String(n.id) if n.get("id") is String and n.id != "" else String(m.get_path_to(n)).right(48))
	return ",".join(s)


func caja(id: String) -> AABB:
	var c: Mesh = ModelosMuebles.dar(id).get("malla")
	return c.get_aabb() if c else AABB()


func altura(p: Vector3) -> float:  # (los guiones de -s no ven los autoload por su nombre)
	return MundoVivo.altura(p)


## Un sitio llano y despejado del campo, fuera del agua, para grabar cosas sin paredes delante.
func claro() -> Vector3:
	var mg: Node3D = m.mundo_grande
	for r in range(70, 400, 15):
		for i in 24:
			var p: Vector3 = mg.centro + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 24.0) * r
			var bien: bool = not mg.barrio.grow(6.0).has_point(Vector2(p.x, p.z))
			p.y = altura(p)
			for d in [Vector3.ZERO, Vector3(7, 0, 0), Vector3(-7, 0, 0), Vector3(0, 0, 7), Vector3(0, 0, -7)]:
				var q: Vector3 = p + d
				bien = bien and mg.bioma(q.x, q.z) in ["pradera", "secarral"] and absf(altura(q) - p.y) < 0.25 and not mg.en_carretera(q.x, q.z, 1.0) and casas.en(q) == null
			if bien and p.y > -0.05:
				return p
	return Vector3.ZERO


## Camino a pie por las casillas de inundar(), de la más cercana a "desde" a la más cercana a "hasta".
func camino(visto: Dictionary, desde: Vector3, hasta: Vector3) -> PackedVector3Array:
	var de = null
	var a = null
	for k in visto:
		var q: Vector3 = visto[k]
		if de == null or q.distance_squared_to(desde) < visto[de].distance_squared_to(desde):
			de = k
		if a == null or q.distance_squared_to(hasta) < visto[a].distance_squared_to(hasta):
			a = k
	var viene := {a: a}  # se busca al revés para salir ya ordenado
	var cola := [a]
	var i := 0
	while i < cola.size() and not viene.has(de):
		var k: Vector3i = cola[i]
		i += 1
		for d in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			for y in [0, 1, -1, 2, -2]:
				var n: Vector3i = k + d + Vector3i(0, y, 0)
				if visto.has(n) and not viene.has(n) and absf(visto[n].y - visto[k].y) <= 0.4:
					viene[n] = k
					cola.append(n)
	var r := PackedVector3Array()
	if not viene.has(de):
		return r
	var k: Vector3i = de
	while k != a:
		k = viene[k]
		r.append(visto[k])
	return r
