extends SceneTree
## Prueba de los edificios que no son del módulo casas: agujero, paso, derrumbe y guardado.
## Uso: -s res://tools/destruccion/suelta.gd -- garage|fabrica|gasolinera|recinto|lugar|muro|puerto|aldea
const GUION := {"garage": "garage.gd", "fabrica": "fabrica_3d.gd", "gasolinera": "gasolinera", "recinto": "recinto.gd", "lugar": "lugar_3d.gd",
	"muro": "barrio_casas.gd", "puerto": "puerto.gd", "aldea": "aldea_3d.gd"}
var fallos := 0


func ver(bien: bool, que: String) -> void:
	print("  %s %s" % ["bien" if bien else "MAL ", que])
	if not bien:
		fallos += 1


func duenos(n: Node) -> String:
	var s := ""
	while n != null and n != root:
		s += str(n.name).to_lower() + " "
		if n.get_script():
			s += n.get_script().resource_path.to_lower() + " "
		if n.scene_file_path != "":
			s += n.scene_file_path.to_lower() + " "
		n = n.get_parent()
	return s


func _initialize() -> void:
	await process_frame
	if OS.get_cmdline_user_args()[0] == "aldea":
		OS.set_environment("POCALIPTO_ALDEA", "todas")
	var a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	var cual: String = OS.get_cmdline_user_args()[0]
	var des = a.m.modulo("destruccion")
	var su = des.suelta
	# la pared más larga de ese tipo de edificio
	var mejor: Array = []
	var cuerpo: Node = null
	var cuantas := 0
	for n in a.m.find_children("*", "StaticBody3D", true, false):
		if not su.vale(n) or not duenos(n).contains(GUION[cual]):
			continue
		for c: Array in su.enteras(n):
			var fino := minf(c[1].x, c[1].z)
			if c[1].y < 1.9 or fino > 0.7 or maxf(c[1].x, c[1].z) < 1.8 or absf(c[0].basis.y.y) < 0.9:
				continue
			cuantas += 1
			if mejor.is_empty() or minf(maxf(c[1].x, c[1].z), 9.0) > minf(maxf(mejor[1].x, mejor[1].z), 9.0):
				mejor = c
				cuerpo = n
	print("--- %s: %d paredes" % [cual, cuantas])
	if mejor.is_empty():
		print("FALLOS sin paredes")
		OS.kill(OS.get_process_id())
		return
	print("  pared %s en %s, cuerpo %s, material %s" % [mejor[1], mejor[0].origin.round(), a.m.get_path_to(cuerpo), des.material_pared(cuerpo, mejor[0].origin)])
	var en_x: bool = mejor[1].x >= mejor[1].z
	var n: Vector3 = (mejor[0].basis.z if en_x else mejor[0].basis.x)
	var u: Vector3 = (mejor[0].basis.x if en_x else mejor[0].basis.z)
	var gr: float = minf(mejor[1].x, mejor[1].z)
	a.m.jugador.global_position = mejor[0].origin + n * 9.0 + Vector3(0, 2, 0)
	await a.cuadros(20)
	var p: Vector3 = mejor[0].origin
	p.y = mejor[0].origin.y - mejor[1].y / 2.0 + 1.2
	var d: Dictionary = des.explotar(p + n * (gr / 2.0 + 0.05), "cohete")
	print("  golpes sueltos %d: %s" % [d["sueltos"].size(), d["sueltos"].map(func(g): return [g["m"], snappedf(g["r"], 0.01), snappedf(g["f"], 0.01)])])
	ver(d["sueltos"].size() > 0, "el cohete la golpea")
	var antes := Time.get_ticks_usec()
	des.terminar_ya()
	print("  mallas en %d ms, cantos %d" % [(Time.get_ticks_usec() - antes) / 1000, su._cantos.size()])
	ver(su._cantos.size() > 0, "tiene canto roto")
	await a.cuadros(3)
	if not d["sueltos"].is_empty():
		var g: Dictionary = d["sueltos"][0]
		# por algún lado del ancho del agujero (adentro puede haber una caja o un estante de antes)
		var estorba := "x"
		for v in [0.0, 0.3, -0.3, 0.6, -0.6]:
			var este := ""
			for k in 9:
				var q: Vector3 = g["p"] + n * ((k - 4) * 0.2) + u * v
				q.y = g["y0"] + 0.08
				for y in a.choca(q):
					este += "%s:%s " % [k, y["collider"].name]
			if este == "" or estorba == "x":
				estorba = este
			if este == "":
				break
		ver(estorba == "", "el jugador cabe por el agujero " + estorba.left(420))
	# los infectados entran por el agujero
	if not d["sueltos"].is_empty():
		var g: Dictionary = d["sueltos"][0]
		var antes_r: bool = a.m.rejilla.is_point_solid(Vector2i(floori(g["p"].x), floori(g["p"].z)))
		await create_timer(1.0).timeout
		var fuera: Vector3 = g["p"] + n * 2.5
		var dentro: Vector3 = g["p"] - n * 2.5
		var largo := 0.0
		var ruta: PackedVector3Array = a.m.ruta(fuera, dentro)
		var de := fuera
		for q in ruta:
			largo += Vector2(q.x - de.x, q.z - de.z).length()
			de = q
		print("  ruta por el agujero: %d puntos, %.1f m (dentro de la rejilla: %s, la casilla estaba %s)" % [ruta.size(), largo, a.m.rejilla.is_in_boundsv(Vector2i(floori(g["p"].x), floori(g["p"].z))), "cerrada" if antes_r else "libre"])
	# se va lejos (el lugar se desarma), vuelve, y el agujero sigue
	if not d["sueltos"].is_empty() and OS.get_cmdline_user_args().size() > 1:
		var g: Dictionary = d["sueltos"][0]
		var hay := func() -> int:
			var k := 0
			for v in [0.0, 0.3, -0.3, 0.6, -0.6]:
				var libre := true
				for w in 9:
					var q: Vector3 = g["p"] + n * ((w - 4) * 0.2) + u * v
					q.y = g["y0"] + 0.08
					libre = libre and a.choca(q).is_empty()
				k += int(libre)
			return k
		var aqui: Vector3 = a.m.jugador.global_position
		var pasos_antes: int = hay.call()
		a.m.jugador.global_position = aqui + Vector3(420 if aqui.x < 500 else -420, 5, 0)
		await create_timer(6.0).timeout
		print("  lejos: el cuerpo %s" % ("sigue armado" if is_instance_valid(cuerpo) else "se desarmó"))
		a.m.jugador.global_position = aqui
		await create_timer(8.0).timeout
		des.terminar_ya()
		if hay.call() != pasos_antes:
			for w in 9:
				var q: Vector3 = g["p"] + n * ((w - 4) * 0.2)
				q.y = g["y0"] + 0.08
				for y in a.choca(q):
					print("    estorba %d %s %s caja %s" % [w, a.m.get_path_to(y["collider"]), y["collider"].get_meta("hoyos_g", {}), y["shape"]])
			print("    jugador en %s, era %s" % [a.m.jugador.global_position, aqui])
		ver(hay.call() == pasos_antes, "al volver el agujero sigue (%d pasos de 5, antes %d)" % [hay.call(), pasos_antes])
	# hasta tirarlo abajo
	var r: Dictionary = su.edificio_del(d["sueltos"][0]) if d["sueltos"].size() else {}
	if r.is_empty():
		var g: Dictionary = d["sueltos"][0]
		print("  sin edificio: ", g)
		for c in su.cuerpos_en(AABB(g["p"], Vector3.ZERO).grow(2.0), 1 | 4):
			print("   ", c.name, " ", su.vale(c), " ", su.enteras(c).slice(0, 2), " ", c.get_children().filter(func(q): return q is CollisionShape3D).map(func(q): return str(q.shape).left(28)).slice(0, 4))
	else:
		print("  edificio: %d cajas, %s, cae %s" % [r["cajas"].size(), r["tam"].snapped(Vector3.ONE * 0.1), r["cae"]])
		var tiros := 0
		for c: Array in r["cajas"].duplicate():
			if r["caido"] or not r["cae"] or tiros > 70:
				break
			if c[1].y < 1.2 or maxf(c[1].x, c[1].z) < 0.7:
				continue
			var ex: bool = c[1].x >= c[1].z
			var largo: float = maxf(c[1].x, c[1].z)
			var tr := maxi(1, roundi(largo / 2.2))
			for k in tr:
				if r["caido"]:
					break
				var v := ((k + 0.5) / tr - 0.5) * largo
				var q: Vector3 = c[0] * (Vector3(v, 0, 0) if ex else Vector3(0, 0, v))
				q.y = r["t"].origin.y + 1.3
				var dd: Dictionary = des.explotar(q, "cohete")
				tiros += 1
				if tiros <= 4 and dd["sueltos"].is_empty():
					print("    tiro %d en %s sin golpe; bajo tierra %s; jugador %s" % [tiros, q, a.m.construccion.bajo_tierra(), a.m.jugador.global_position])
					for y in su.cuerpos_en(AABB(q, Vector3.ZERO).grow(1.6), 1 | 4):
						print("      ", a.m.get_path_to(y), " vale ", su.vale(y), " cajas ", su.enteras(y).size())
				await a.cuadros(2)
			var x: Array = su.perdida(r)
			if x[0] >= x[1] * 0.45:
				await create_timer(1.5, false).timeout
		if r["cae"]:
			if not r["caido"]:
				await create_timer(1.5, false).timeout
			ver(r["caido"], "se vino abajo con %d cohetes, pérdida %s" % [tiros, su.perdida(r)])
			des.terminar_ya()
			await a.cuadros(3)
			var q := PhysicsShapeQueryParameters3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(r["tam"].x + 0.4, maxf(0.3, r["tam"].y - 2.3), r["tam"].z + 0.4)
			q.shape = b
			q.transform = r["t"] * Transform3D(Basis.IDENTITY, Vector3(r["tam"].x / 2, r["tam"].y - b.size.y / 2 + 0.1, r["tam"].z / 2))
			q.collision_mask = 1
			var arriba: Array = a.m.get_world_3d().direct_space_state.intersect_shape(q, 40).filter(func(x): return x["collider"] is StaticBody3D and su.vale(x["collider"]))
			ver(arriba.is_empty(), "no queda nada en el aire %s" % str(arriba.slice(0, 3).map(func(x): return str(a.m.get_path_to(x["collider"])))))
	# guardar y volver a leer
	var texto := var_to_str(des.guardar())
	var g2: Dictionary = str_to_var(texto)
	var otra = su.get_script().new(a.m)
	otra.cargar(g2["sueltos"])
	ver(otra.golpes.size() == su.golpes.size() and otra.edificios.size() == su.edificios.size(), "se guarda (%d golpes, %d KB)" % [otra.golpes.size(), texto.length() / 1024])
	print("FALLOS %d" % fallos)
	OS.kill(OS.get_process_id())
