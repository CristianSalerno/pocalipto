extends SceneTree
## Lo que falta probar de los edificios que no son casas.  -s res://tools/destruccion/suelta2.gd -- PRUEBA
## rejilla: los infectados encuentran camino por el agujero.   auto: un auto a fondo entra en un garage.
## guardar ARCHIVO y después leer ARCHIVO (otro mundo recién abierto): los agujeros y el derrumbe vuelven.
var a
var des: Node3D
var su: RefCounted
var fallos := 0


func ver(bien: bool, que: String) -> void:
	print("  %s %s" % ["bien" if bien else "MAL ", que])
	fallos += int(not bien)


func _initialize() -> void:
	_todo()
	await create_timer(95.0, true, false, true).timeout
	print("FALLOS se acabó el tiempo")
	OS.kill(OS.get_process_id())


## Paredes derechas de verdad: [caja, cuerpo]
func paredes(vale_sitio: Callable) -> Array:
	var l: Array = []
	for n in a.m.find_children("*", "StaticBody3D", true, false):
		if not su.vale(n):
			continue
		for c: Array in su.enteras(n):
			if c[1].y > 1.9 and minf(c[1].x, c[1].z) < 0.7 and maxf(c[1].x, c[1].z) > 2.5 and absf(c[0].basis.y.y) > 0.9 and vale_sitio.call(c, n):
				l.append([c, n])
	return l


func normal(c: Array) -> Vector3:
	return (c[0].basis.z if c[1].x >= c[1].z else c[0].basis.x).normalized()


func cabe(g: Dictionary, n: Vector3) -> int:
	var k := 0
	for v in [0.0, 0.3, -0.3, 0.6, -0.6]:
		var libre := true
		for w in 9:
			var q: Vector3 = g["p"] + n * ((w - 4) * 0.2) + n.cross(Vector3.UP) * v
			q.y = g["y0"] + 0.08
			libre = libre and a.choca(q).is_empty()
		k += int(libre)
	return k


func largo(r: PackedVector3Array) -> float:
	var x := 0.0
	for i in range(1, r.size()):
		x += Vector2(r[i].x - r[i - 1].x, r[i].z - r[i - 1].z).length()
	return x


func _todo() -> void:
	await process_frame
	a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	des = a.m.modulo("destruccion")
	su = des.suelta
	var u := OS.get_cmdline_user_args()
	match u[0]:
		"rejilla":
			await _rejilla()
		"auto":
			await _auto()
		"guardar":
			await _guardar(u[1])
		"leer":
			await _leer(u[1])
	print("FALLOS %d" % fallos)
	OS.kill(OS.get_process_id())


func _rejilla() -> void:
	var rej: AStarGrid2D = a.m.rejilla
	var l := paredes(func(c: Array, _n: Node) -> bool:
		var o: Vector3 = c[0].origin
		var k := Vector2i(floori(o.x), floori(o.z))
		return rej.is_in_boundsv(k) and rej.is_point_solid(k))
	print("--- rejilla: %d paredes con la casilla cerrada" % l.size())
	var dentro := paredes(func(c: Array, _n: Node) -> bool: return rej.is_in_boundsv(Vector2i(floori(c[0].origin.x), floori(c[0].origin.z))))
	var cuantos := {}
	for x in dentro:
		var k := str(a.m.get_path_to(x[1])).left(60)
		cuantos[k] = cuantos.get(k, 0) + 1
	print("  paredes sueltas en la zona de la rejilla: ", cuantos)
	var hechas := 0
	for x: Array in l:
		if hechas >= 4:
			break
		var n := normal(x[0])
		var o: Vector3 = x[0][0].origin
		o.y = x[0][0].origin.y - x[0][1].y / 2.0 + 1.2
		var f := o + n * 2.0
		var d := o - n * 2.0
		var cf := Vector2i(floori(f.x), floori(f.z))
		var cd := Vector2i(floori(d.x), floori(d.z))
		if not rej.is_in_boundsv(cf) or not rej.is_in_boundsv(cd) or rej.is_point_solid(cf) or rej.is_point_solid(cd):
			continue
		var antes: PackedVector2Array = rej.get_point_path(cf, cd)
		if antes.size() > 0 and antes.size() < 7:
			continue
		hechas += 1
		a.m.jugador.global_position = o + n * 9.0
		await a.cuadros(10)
		var g: Dictionary = des.explotar(o + n * 0.2, "carga")
		des.terminar_ya()
		await create_timer(2.0).timeout
		var c := Vector2i(floori(o.x), floori(o.z))
		var luego: PackedVector2Array = rej.get_point_path(cf, cd)
		ver(g["sueltos"].size() > 0 and luego.size() > 0 and luego.size() < 8, "%s %s: camino de %d casillas a %d (golpes %d, casilla %s)" % [
			x[1].name, c, antes.size(), luego.size(), g["sueltos"].size(), "cerrada" if rej.is_point_solid(c) else "libre"])
	print("  probadas %d (sin paredes sueltas en la rejilla no hay nada que probar)" % hechas)


func _garage() -> Array:
	var mejor: Array = []
	for x: Array in paredes(func(_c: Array, n: Node) -> bool: return str(a.m.get_path_to(n)).contains("Garage")):
		var o: Vector3 = x[0][0].origin
		var n := normal(x[0])
		for s in [1.0, -1.0]:
			# afuera tiene que haber lugar para tomar carrera
			var q := PhysicsRayQueryParameters3D.create(o + n * s * 0.4, o + n * s * 9.0, 1)
			var arriba := PhysicsRayQueryParameters3D.create(o + n * s * 2.0, o + n * s * 2.0 + Vector3(0, 9, 0), 1)
			var e: PhysicsDirectSpaceState3D = a.m.get_world_3d().direct_space_state
			if e.intersect_ray(q).is_empty() and e.intersect_ray(arriba).is_empty() and (mejor.is_empty() or maxf(x[0][1].x, x[0][1].z) > mejor[2]):
				mejor = [x, n * s, maxf(x[0][1].x, x[0][1].z)]
	return mejor


func _auto() -> void:
	var g := _garage()
	if g.is_empty():
		ver(false, "hay un garage con lugar afuera")
		return
	var caja: Array = g[0][0]
	var n: Vector3 = g[1]
	var c: Vector3 = caja[0].origin
	var material: String = des.material_pared(g[0][1], c)
	a.m.jugador.global_position = c + n * 14.0 + Vector3(0, 1, 0)
	await a.cuadros(20)
	var auto: Node3D = a.m.crear_coche(c + n * 6.0, 0.0, Vector2i.ZERO, true, "blanco", "sedan", {"estado": "sano", "salud": 1.0, "faltan": [], "energia": 0.5, "roto": 0.0})
	print("--- auto contra garage, ", material)
	for caso in [["despacio", sqrt(des.CHOQUE[material] * 2000.0 / auto.masa) * 0.6, false], ["a fondo", 13.5, true]]:
		var p := c + n * 4.5
		p.y = a.suelo(p) + 0.15
		auto.global_transform = Transform3D(Basis.looking_at(-n, Vector3.UP), p)
		auto.salud = 100.0
		auto.vel = Vector3.ZERO
		for i in 20:
			await physics_frame
		var antes: int = su.golpes.size()
		auto.conducido = true
		auto.gas = 0.4
		var dentro := INF
		for i in 110:
			if su.golpes.size() == antes and (auto.global_position - c).dot(n) > 2.75:
				auto.vel = -n * caso[1]
			await physics_frame
			dentro = minf(dentro, (auto.global_position - c).dot(n))
			if OS.has_environment("VER") and caso[2] and (i % 12 == 0 or auto.get_slide_collision_count() > 0):
				var t := "    %d a %.2f vel %.1f:" % [i, (auto.global_position - c).dot(n), auto.vel.length()]
				for k in auto.get_slide_collision_count():
					var x: KinematicCollision3D = auto.get_slide_collision(k)
					t += " | %s n%s p%s" % [str(x.get_collider().get_path()).right(40), x.get_normal().snappedf(0.1), (x.get_position() - c).snappedf(0.1)]
				print(t)
		auto.conducido = false
		auto.gas = 0.0
		ver((su.golpes.size() > antes) == caso[2], "%s (%.0f km/h): golpes %d, llega a %.1f m de la pared" % [caso[0], caso[1] * 3.6, su.golpes.size() - antes, dentro])
		if caso[2]:
			if OS.has_environment("VER") and su.golpes.size() > antes:
				var gg: Dictionary = su.golpes[antes]
				print("    golpe ", gg)
				for f in auto.find_children("*", "CollisionShape3D", false, false):
					print("    auto ", f.shape, " ", f.shape.size if f.shape is BoxShape3D else "", " en ", f.position)
				for q in su.cuerpos_en(su.hoyos[antes].aabb(), 1 | 4):
					for f in q.get_children():
						if f is CollisionShape3D and not f.disabled and f.shape is BoxShape3D:
							var o: Vector3 = f.global_position - gg["p"]
							if o.length() < 3.5:
								print("    queda ", q.name, " ", o.snappedf(0.01), " ", (f.global_basis * f.shape.size).snappedf(0.01))
			ver(dentro < 0.4, "la trompa entra 2 m o más (adentro la frena el auto guardado)")
			des.terminar_ya()
			auto.global_position += Vector3(0, 60, 0)
			auto.set_physics_process(false)
			await a.cuadros(3)
			if su.golpes.size() > antes:
				var alto: float = su.golpes[antes]["y0"] - a.suelo(c + n * 2.0)
				ver(alto < 0.4, "el agujero llega al piso (empieza a %.2f m)" % alto)
				ver(cabe(su.golpes[antes], n) > 0, "después se pasa a pie")


func _guardar(archivo: String) -> void:
	var g := _garage()
	var n: Vector3 = g[1]
	var c: Vector3 = g[0][0][0].origin
	c.y += 1.2 - g[0][0][1].y / 2.0
	a.m.jugador.global_position = c + n * 9.0 + Vector3(0, 1, 0)
	await a.cuadros(20)
	var d: Dictionary = des.explotar(c + n * 0.15, "cohete")
	des.terminar_ya()
	await a.cuadros(5)
	ver(d["sueltos"].size() > 0 and cabe(d["sueltos"][0], n) > 0, "agujero en el garage")
	# y una casa del barrio con otro agujero
	var e: Node3D = load("res://tools/destruccion/casa.gd").elegir(a, 4)
	await a.montar(e)
	var w: Array = load("res://tools/destruccion/casa.gd").pared(a, e)
	des.explotar(e.global_transform * (w[0] as Vector3), "cohete")
	des.terminar_ya()
	await a.cuadros(3)
	var f := ConfigFile.new()
	f.set_value("p", "des", des.guardar())
	f.set_value("p", "n", n)
	f.set_value("p", "g", d["sueltos"][0])
	f.set_value("p", "casa", [e.indice, e.rotura.golpes.size()])
	f.save(archivo)
	ver(e.rotura.golpes.size() > 0, "agujero en la casa")


func _leer(archivo: String) -> void:
	var f := ConfigFile.new()
	f.load(archivo)
	var g: Dictionary = f.get_value("p", "g")
	var n: Vector3 = f.get_value("p", "n")
	a.m.jugador.global_position = g["p"] + n * 9.0 + Vector3(0, 1, 0)
	await create_timer(2.0).timeout
	print("--- leer: antes de cargar caben %d pasos" % cabe(g, n))
	des.cargar(f.get_value("p", "des"))
	await create_timer(4.0).timeout
	des.terminar_ya()
	await a.cuadros(3)
	ver(cabe(g, n) > 0, "el agujero del garage volvió (%d pasos de 5)" % cabe(g, n))
	ver(su._cantos.size() > 0, "con su canto roto")
	var casa: Array = f.get_value("p", "casa")
	var e: Node3D = a.casas.edificios[casa[0]]
	await a.montar(e)
	des.terminar_ya()
	ver(e.rotura != null and e.rotura.golpes.size() == casa[1], "el agujero de la casa volvió")
