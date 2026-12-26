extends SceneTree
## Anda de verdad (con las teclas) por una casa de cada plantilla: entra, va a cada cuarto, y sube y baja cada
## escalera de mano hasta el ático o la azotea. Uso (sin ventana): -- salida.tsv [plantillas separadas por comas]
const RAPIDEZ := 1.0  # (con más, cada paso es tan largo que se pasa de largo los puntos de la ruta: usar --fixed-fps 60)
var a
var m: Node3D
var suelo_libre := {}
var j: CharacterBody3D
var lineas: PackedStringArray = []


func _initialize() -> void:
	await process_frame
	a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	m = a.m
	j = m.jugador
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	if OS.get_environment("SIN_GENTE") != "":
		process_frame.connect(_vaciar)
	var g := OS.get_cmdline_user_args()
	var t0 := Time.get_ticks_msec()
	Engine.time_scale = RAPIDEZ
	Engine.max_physics_steps_per_frame = 16
	var vistas := {}
	var quiero: PackedStringArray = g[1].split(",") if g.size() > 1 else PackedStringArray()
	for e in a.casas.edificios:
		if vistas.has(e.nombre) or (not quiero.is_empty() and not quiero.has(e.nombre)):
			continue
		if Time.get_ticks_msec() - t0 > (maxi(int(OS.get_environment("TOPE_S")), 60) * 1000):
			print("SIN TIEMPO: falta ", e.nombre)
			vistas[e.nombre] = true
			continue
		vistas[e.nombre] = true
		await _uno(e)
	print("PLANTILLAS ", vistas.size(), " ", ",".join(vistas.keys()))
	quit()


func apunta(e: Node3D, que: String, bien: bool, detalle: String) -> void:
	lineas.append("%s\t%s\t%s\t%s" % [e.nombre, que, "ok" if bien else "MAL", detalle])
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.READ_WRITE if FileAccess.file_exists(OS.get_cmdline_user_args()[0]) else FileAccess.WRITE)
	f.seek_end()
	f.store_line(lineas[-1])
	f.close()
	if not bien:
		print(lineas[-1])


## SIN_GENTE=1: también quita a los que aparecen durante la prueba (así se ve si el estorbo era el edificio).
func _vaciar() -> void:
	for e in get_nodes_in_group("enemigos") + get_nodes_in_group("supervivientes"):
		if e.global_position.distance_to(j.global_position) < 40.0:
			e.queue_free()


func teclas(v: Vector2) -> void:
	for q in [["mover_izquierda", -v.x], ["mover_derecha", v.x], ["mover_arriba", -v.y], ["mover_abajo", v.y]]:
		if q[1] > 0.05:
			Input.action_press(q[0], minf(q[1], 1.0))
		else:
			Input.action_release(q[0])


## Anda hasta p siguiendo la ruta de la casa. Devuelve si llega.
func ir(p: Vector3, radio := 0.5, tope := 24.0) -> bool:
	var t := 0.0
	var antes := j.global_position
	var parado := 0.0
	var ruta := PackedVector3Array()
	var i := 0
	var ancla := antes
	var atasco := 0.0
	while t < tope:
		if ruta.is_empty() or fmod(t, 2.0) < 0.017:
			ruta = a.camino(suelo_libre, j.global_position, p)
			i = 0
		var va: Vector3 = p
		var cerca := INF  # la casilla del camino más cercana, y se apunta dos más allá
		for k in range(i, mini(i + 8, ruta.size())):
			var l: float = ruta[k].distance_to(j.global_position)
			if l < cerca:
				cerca = l
				i = k
		# Si no avanza (la esquina de un marco), apunta más cerca: dos casillas más allá la recorta
		if j.global_position.distance_to(ancla) > 0.5:
			ancla = j.global_position
			atasco = 0.0
		atasco += 1.0 / 60.0
		var salto := 2 if atasco < 1.2 else (1 if atasco < 2.4 else 0)
		if atasco > 3.6:
			atasco = 0.0
		if i + salto < ruta.size():
			va = ruta[i + salto]
		var d := Vector2(va.x - j.global_position.x, va.z - j.global_position.z)
		if Vector2(p.x - j.global_position.x, p.z - j.global_position.z).length() < radio and absf(p.y - j.global_position.y) < 0.6:
			teclas(Vector2.ZERO)
			return true
		teclas(d.normalized())
		await physics_frame
		t += 1.0 / 60.0
		parado = parado + 1.0 / 60.0 if j.global_position.distance_to(antes) < 0.004 else 0.0
		antes = j.global_position
		if parado > 2.5:
			break
	teclas(Vector2.ZERO)
	print("   no llega: parado=%.1f muerto=%s puede=%s ruta=%d/%d subir=%s ventana=%s" % [parado, j.muerto, j.puede_moverse, i, ruta.size(), m.subir_bajar.ocupado, m.jugador.modo])
	ruta = a.camino(suelo_libre, j.global_position, p)
	for k in mini(5, ruta.size()):
		print("      sigue ", ruta[k], " choca ", a.choca(ruta[k]))
	for c in j.get_slide_collision_count():
		print("      toca ", j.get_slide_collision(c).get_collider().get_path(), " ", j.get_slide_collision(c).get_collider().get_groups(), " normal ", j.get_slide_collision(c).get_normal())
	return false


func punto_en(e: Node3D, p: Vector3) -> Node3D:
	for q in e.alto.get_children():
		if q.has_method("texto_accion") and q.position.distance_to(p) < 0.1 and q.texto_accion() != "":
			return q
	return null


func trepar(tecla: String, tope := 14.0) -> bool:
	Input.action_press(tecla)
	var t := 0.0
	while j.trepando != null and t < tope:
		await physics_frame
		t += 1.0 / 60.0
	Input.action_release(tecla)
	var bien: bool = j.trepando == null
	if not bien:
		j.trepando.soltar(false)
	return bien


func _uno(e: Node3D) -> void:
	await a.montar(e)
	for q in e.puertas:
		if not q.abierta and not q.rota:
			q.usar(m)
	await a.cuadros(30)
	# --- cuartos
	var fuera := Vector3.INF
	for i in e.puertas.size():
		var d: Dictionary = e.obra.puertas[i]
		if d["fuera"] and d["piso"] == 0 and fuera == Vector3.INF:
			for s in [1.6, -1.6]:
				var p: Vector3 = e.puertas[i].global_position + e.puertas[i].global_basis.z.normalized() * s
				p.y = a.altura(Vector3(p.x, 0.5, p.z))
				if not e.dentro(p) and a.choca(p).is_empty():
					fuera = p
	if fuera == Vector3.INF:
		apunta(e, "entrar", false, "sin puerta de calle libre")
	else:
		a.empujando = true  # (los muebles que se empujan andando no cuentan)
		var visto: Dictionary = a.inundar(e, [fuera])
		a.empujando = false
		suelo_libre = visto
		j.global_position = fuera
		await a.cuadros(3)
		for h in e.cuartos:
			var c: Vector3 = e.global_transform * Vector3(h["rect"].get_center().x, h["y"], h["rect"].get_center().y)
			var mejor := Vector3.INF  # el sitio libre más cercano al centro del cuarto
			for p in visto.values():
				if absf(p.y - c.y) < 0.4 and (mejor == Vector3.INF or p.distance_squared_to(c) < mejor.distance_squared_to(c)):
					mejor = p
			if mejor == Vector3.INF:
				apunta(e, "cuarto", false, "%s piso %d: no hay sitio" % [h["tipo"], h["piso"]])
				continue
			var llega: bool = await ir(mejor)
			apunta(e, "cuarto", llega, "%s piso %d%s" % [h["tipo"], h["piso"], "" if llega else " quiere %s, está en %s junto a %s" % [e.a_local(mejor), e.a_local(j.global_position), a.quien(j.global_position)]])
			if not llega:
				j.global_position = mejor
				await a.cuadros(4)
		var sale: bool = await ir(fuera, 0.6, 20.0)
		apunta(e, "salir", sale, "" if sale else "se queda en %s" % e.a_local(j.global_position))
	# --- escaleras de mano, trampillas, ático y azotea
	if e.alto == null:
		return
	for i in e.alto.plan.escalas.size():
		var x: Dictionary = e.alto.plan.escalas[i]
		var paso: int = x["paso"]
		var cual := "escalera %d %s paso=%d%s" % [i, x["tipo"], paso, " (tipo %s)" % e.alto.plan.pasos[paso]["tipo"] if paso >= 0 else ""]
		var pie: Vector3 = e.alto.to_global(x["pie"] + x["n"] * 0.55)
		pie.y = a.altura(pie + Vector3(0, 0.3, 0))
		j.global_position = pie
		await a.cuadros(4)
		apunta(e, "pie", a.choca(pie).is_empty(), cual + " " + a.quien(pie))
		var usos := 0
		var textos := []
		while j.trepando == null and usos < 8:
			var q: Node3D = punto_en(e, x["pie"] + x["n"] * 0.4)
			if q == null and paso >= 0:
				var d: Dictionary = e.alto.plan.pasos[paso]
				q = punto_en(e, Vector3(d["c"].x, d["suelo"], d["c"].y + 0.55))
			if q == null:
				break
			textos.append(q.texto_accion())
			q.usar(m)
			usos += 1
			await a.cuadros(25)
		if j.trepando == null:
			apunta(e, "subir", false, cual + ": no se agarra " + str(textos))
			continue
		var bien: bool = await trepar("mover_arriba", 22.0)
		await a.cuadros(12)
		var arriba: Vector3 = e.alto.to_global(x["salida"])
		bien = bien and j.global_position.distance_to(arriba) < 1.2
		apunta(e, "subir", bien, "%s %s llega a %s (salida %s) %s" % [cual, textos, e.alto.to_local(j.global_position), x["salida"], a.quien(j.global_position)])
		if not bien:
			continue
		# lo que se anda arriba sin caerse
		var visto: Dictionary = a.inundar(e, [arriba])
		apunta(e, "arriba", visto.size() > 12, "%s: %d casillas" % [cual, visto.size()])
		j.global_position = arriba
		await a.cuadros(4)
		var q2: Node3D = punto_en(e, x["salida"])
		if q2 == null and paso >= 0:
			var d: Dictionary = e.alto.plan.pasos[paso]
			q2 = punto_en(e, Vector3(d["c"].x, d["y"], d["c"].y))
		if q2 == null:
			apunta(e, "bajar", false, cual + ": arriba no hay acción")
			continue
		var texto: String = q2.texto_accion()
		q2.usar(m)
		await a.cuadros(3)
		var baja: bool = j.trepando != null and await trepar("mover_abajo", 22.0)
		await a.cuadros(12)
		baja = baja and absf(j.global_position.y - pie.y) < 0.5 and a.choca(j.global_position).is_empty()
		apunta(e, "bajar", baja, "%s \"%s\" acaba en %s %s" % [cual, texto, e.alto.to_local(j.global_position), a.quien(j.global_position)])
	# --- ventana del ático: se descuelga
	for i in e.alto.pasos.size():
		var q: Node3D = e.alto.pasos[i]
		if q.d["tipo"] != "ventana" or e.alto._con_escala(i):
			continue
		var dentro: Vector3 = e.alto.to_global(Vector3(q.d["c"].x, q.d["suelo"], q.d["c"].y) - q.d["n"] * 0.7)
		j.global_position = dentro
		await a.cuadros(4)
		e.alto._usar_hoja(i)
		await a.cuadros(25)
		if j.trepando == null:
			e.alto._usar_hoja(i)
			await a.cuadros(3)
		var t: bool = j.trepando != null
		if not t and e.alto._tapado_abajo(q.d):  # (un garage pegado: avisa y no deja saltar)
			apunta(e, "descolgarse", true, "%d no deja: hay algo construido justo abajo" % i)
			continue
		if t:
			await a.cuadros(90)  # (mientras pasa la pierna aún no se puede soltar)
			Input.action_press("rodar")
			await a.cuadros(10)
			Input.action_release("rodar")
			await a.cuadros(150)
		var en_suelo: bool = absf(j.global_position.y - a.altura(Vector3(j.global_position.x, 0.4, j.global_position.z))) < 0.4 and j.trepando == null
		apunta(e, "descolgarse", t and en_suelo and a.choca(j.global_position).is_empty(), "%d acaba en %s %s" % [i, e.alto.to_local(j.global_position), a.quien(j.global_position)])
		if j.trepando != null:
			j.trepando.soltar(false)
