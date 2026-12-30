extends SceneTree
## Prueba sin ventana de una casa de verdad:
##   godot --headless --path . -s res://tools/destruccion/casa.gd -- [cuál, 0..4]   (sin número: las cinco)
## Un cohete abre la pared y se pasa por el agujero; la ruta de los infectados también; sigue ahí al desmontar y
## volver a montar; con muchos cohetes se cae entera y se puede andar por los escombros; guardar y cargar.

var a  # ayuda.gd (se carga después de los autoload: antes no compila)
var fallos := 0
var d: Node3D


func _initialize() -> void:
	_todo()
	await create_timer(100.0, true, false, true).timeout
	print("FALLOS se acabó el tiempo")
	OS.kill(OS.get_process_id())


func dice(bien: bool, que: String) -> void:
	print(("  bien  " if bien else "  MAL   ") + que)
	if not bien:
		fallos += 1


## Pared de fuera del piso 0 sin puertas ni ventanas cerca: [punto en la casa, hacia fuera]
## La casa de prueba número cual (una de cada piel).
static func elegir(a: RefCounted, cual: int) -> Node3D:
	var vistas := {}
	for e in a.casas.edificios:
		if not e.bajo_tierra and not vistas.has(e.obra.piel["muro"]):
			if vistas.size() == cual:
				return e
			vistas[e.obra.piel["muro"]] = true
	return null


static func pared(a: RefCounted, e: Node3D, p := 0) -> Array:
	var mejor := []
	for w in e.obra.paredes[p]:
		if not w["fuera"]:
			continue
		var en_x: bool = w["dir"] == "x"
		var u: float = w["a"] + 1.2
		while u < w["b"] - 1.2:
			var c := Vector3(u, p * 3.0 + 1.2, w["k"]) if en_x else Vector3(w["k"], p * 3.0 + 1.2, u)
			var libre := 9.0
			for v in e.obra.puertas + e.obra.ventanas:
				if v["piso"] == p:
					libre = minf(libre, Vector2(v["pos"].x - c.x, v["pos"].z - c.z).length())
			for x in e.obra.paredes[p]:  # ni tabiques que lleguen ahí
				if x["dir"] != w["dir"] and (x["k"] - u) > -1.0 and (x["k"] - u) < 1.0:
					libre = minf(libre, absf(x["k"] - u))
			var n := Vector3(0, 0, 1) if en_x else Vector3(1, 0, 0)
			if e.obra.letra(p, floori((c + n * 0.6).x), floori((c + n * 0.6).z)) != ".":
				n = -n
			var afuera: Vector3 = e.global_transform * (Vector3(c.x, 0, c.z) + n * 0.9)
			afuera.y = a.suelo(afuera)
			if p == 0 and not a.choca(afuera).is_empty():  # (la casa de al lado, un auto...)
				u += 0.5
				continue
			if mejor.is_empty() or libre > mejor[2]:
				mejor = [c, n, libre]
			u += 0.5
	return mejor


## Espera a que los cuartos terminen de quedarse sin lo roto (se piensan en otro hilo).
func _muebles(e: Node3D) -> void:
	var t0 := Time.get_ticks_msec()
	for i in 1500:
		if a.habitaciones(e).all(func(h): return h.fase in ["puesta", "nada"] and not h._otra_vez):
			print("  muebles listos en ", Time.get_ticks_msec() - t0, " ms")
			break
		OS.delay_msec(3)
		root.get_node("Reparto").terminar_todo()
		await process_frame
	await a.cuadros(3)
	await physics_frame
	await physics_frame


func _cruza(e: Node3D, c: Vector3, n: Vector3) -> int:
	var malos := 0
	for k in range(-4, 5):
		var q: Vector3 = e.global_transform * (Vector3(c.x, 0.0, c.z) + n * k * 0.15)
		q.y = a.suelo(q)
		if not a.choca(q).is_empty():
			malos += 1
	return malos


func _todo() -> void:
	await process_frame
	a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	a.empujando = true
	d = a.m.modulo("destruccion")
	dice(d != null, "el módulo existe")
	if d == null:
		quit(1)
		return
	var vistas := {}
	for e in a.casas.edificios:
		if e.bajo_tierra or vistas.has(e.obra.piel["muro"]) or vistas.size() >= 5:
			continue
		vistas[e.obra.piel["muro"]] = true
		var cual := OS.get_cmdline_user_args()
		if cual.is_empty() or int(cual[0]) == vistas.size() - 1:
			await _casa(e)
	print("FALLOS ", fallos)
	OS.kill(OS.get_process_id())  # (con todo montado, salir por las buenas tarda minutos)


func _casa(e: Node3D) -> void:
	print("--- ", e.nombre, " ", e.obra.piel["muro"], " pisos ", e.obra.pisos, " ", e.obra.ancho, "x", e.obra.fondo)
	await a.montar(e)
	var w := pared(a, e)
	var c: Vector3 = w[0]
	var n: Vector3 = w[1]
	dice(_cruza(e, c, n) > 0, "antes la pared no deja pasar")
	var punto: Vector3 = e.global_transform * (c + n * 0.15)
	var antes: int = e.juntas[0].mesh.get_faces().size() if e.juntas[0].mesh else 0
	var t := Time.get_ticks_usec()
	d.explotar(punto, "cohete")
	print("  explotar: ", (Time.get_ticks_usec() - t) / 1000.0, " ms")
	t = Time.get_ticks_usec()
	d.terminar_ya()
	print("  mallas: ", (Time.get_ticks_usec() - t) / 1000.0, " ms")
	await _muebles(e)
	print("  agujero en ", c, " hacia ", n, " piel ", e.obra.piel)
	var malos := _cruza(e, c, n)
	dice(malos == 0, "por el agujero se pasa (%d puntos chocan)" % malos)
	if malos:
		for k in range(-4, 5):
			var q: Vector3 = e.global_transform * (Vector3(c.x, 0.0, c.z) + n * k * 0.15)
			q.y = a.suelo(q)
			var x: Array = a.choca(q)
			if not x.is_empty():
				for y in x:
					var cu: CollisionObject3D = y["collider"]
					var fo: Node3D = cu.shape_owner_get_owner(cu.shape_find_owner(y["shape"]))
					print("     ", k, " ", cu.get_path().get_concatenated_names().right(60), " ", y["shape"], " en ", e.a_local(fo.global_position), " tam ", fo.shape.get("size"), " giro ", fo.rotation)
	dice(e.juntas[0].mesh != null and e.juntas[0].mesh.get_faces().size() != antes, "la malla de la pared cambió")
	var fuera: Vector3 = e.global_transform * (Vector3(c.x, 0, c.z) + n * 1.5)
	var adentro: Vector3 = e.global_transform * (Vector3(c.x, 0, c.z) - n * 1.5)
	var ruta: Array = Array(a.casas.ruta(fuera, adentro, false))
	var largo := 0.0
	for i in range(1, ruta.size()):
		var u: Variant = ruta[i]
		var v: Variant = ruta[i - 1]
		if u is Vector3 and v is Vector3:
			largo += u.distance_to(v)
	print("  ruta: ", ruta.size(), " pasos, ", snappedf(largo, 0.1), " m")
	# desmontar y volver a montar
	e.desmontar()
	root.get_node("Reparto").terminar_todo()
	await a.cuadros(3)
	await a.montar(e)
	d.terminar_ya()
	await _muebles(e)
	dice(_cruza(e, c, n) == 0, "al volver a montarla el agujero sigue")
	# hasta que se caiga
	var tiros := 0
	while e.rotura.caido > 90 and tiros < 45 and not d._cayendo.has(e.indice):
		var fila: Array = e.obra.paredes[0].filter(func(x): return x["fuera"])
		var x: Dictionary = fila[tiros % fila.size()]
		var u: float = lerpf(x["a"], x["b"], fposmod(0.2 + tiros * 0.37, 1.0))
		var q := Vector3(u, 1.3, x["k"]) if x["dir"] == "x" else Vector3(x["k"], 1.3, u)
		a.m.jugador.global_position = e.global_transform * Vector3(e.obra.ancho / 2.0, 0, e.obra.fondo + 9.0)
		t = Time.get_ticks_usec()
		d.explotar(e.global_transform * q, "cohete")
		tiros += 1
		await a.cuadros(3)
	for i in 200:
		if e.rotura.caido < 90:
			break
		await create_timer(0.05).timeout
	d.terminar_ya()
	await a.cuadros(4)
	dice(e.rotura.caido < 90, "se cayó después de %d cohetes (piso %d)" % [tiros, e.rotura.caido])
	await a.cuadros(20)
	_flotando(e)
	var centro: Vector3 = e.global_transform * Vector3(e.obra.ancho / 2.0, 0, e.obra.fondo / 2.0)
	print("  altura en el medio: ", a.casas.altura(centro + Vector3(0, 0.5, 0)) - e.global_position.y)
	for p in e.obra.pisos:
		print("  piso ", p, " perdió ", e.rotura.perdida(p))
	var g: Dictionary = d.guardar()
	var texto := var_to_str(g)
	dice(texto.length() < 200000 and str_to_var(texto)["casas"][e.indice]["golpes"].size() == e.rotura.golpes.size(), "se guarda (%d KB, %d golpes)" % [texto.length() / 1024, e.rotura.golpes.size()])


## Donde estaba lo que se cayó no puede quedar nada a la vista ni nada con lo que chocar.
func _flotando(e: Node3D) -> void:
	var y0: float = e.rotura.caido * 3.0 + 2.3
	var caja := AABB(Vector3(-0.3, y0, -0.3), Vector3(e.obra.ancho + 0.6, e.obra.alto_total + 6.0 - y0, e.obra.fondo + 0.6))
	var quedan := {}
	for n in a.m.find_children("*", "Node3D", true, false):
		if d.efectos.is_ancestor_of(n) or n is GPUParticles3D or n is Decal or n is Light3D or a.m.jugador.is_ancestor_of(n):
			continue
		var x := AABB()
		if n is VisualInstance3D:
			if not n.is_visible_in_tree() or n.layers == 0:
				continue
			x = n.global_transform * n.get_aabb()
		elif n is CollisionShape3D and n.shape is BoxShape3D and not n.disabled:
			if not n.get_parent() is CollisionObject3D or n.get_parent().collision_layer == 0:
				continue
			x = n.global_transform * AABB(-n.shape.size / 2.0, n.shape.size)
		else:
			continue
		if x.size.length() > 0.02 and x.size.length() < 30.0 and caja.has_point(e.a_local(x.get_center())):
			quedan[str(n.get_path()).right(110)] = x.size
	dice(quedan.is_empty(), "no queda nada flotando (%d)" % quedan.size())
	for k in quedan.keys().slice(0, 12):
		print("     ", k, " ", quedan[k])
