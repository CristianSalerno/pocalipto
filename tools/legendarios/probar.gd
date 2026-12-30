extends SceneTree
## Prueba de los objetos legendarios (LEG): lugares, escalera, cofre, los diez paneles jugados por un robot, y fotos.
##   Godot --headless --fixed-fps 30 --path . -s res://tools/legendarios/probar.gd -- CARPETA [parte ...]
##   QUIETO_MAX=600 tools/capturas_luz/godot_quieto.sh --fixed-fps 30 --path . -s res://tools/legendarios/probar.gd -- CARPETA
## Partes: lugares, paneles, puestos, guardar, fotos (sin ninguna, todas)


var carpeta := "/tmp"
var partes: PackedStringArray
var mundo: Node
var leg: Node
var j: Node3D
var camara: Camera3D
var fallos := 0
var Fichas: GDScript  # (se carga después de los autoload)
var vivo: Node  # el autoload MundoVivo (desde un SceneTree no se ve por su nombre)


func _initialize() -> void:
	root.disable_3d = true
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var a := OS.get_cmdline_user_args()
	carpeta = a[0]
	partes = a.slice(1)
	vivo = root.get_node("MundoVivo")
	var aj := root.get_node("Ajustes")
	aj.mapa_aleatorio = false
	aj.intro = false
	aj.hora_inicio = 8
	aj.ahorro["precalentar"] = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_todo.call_deferred()


func espera(n := 4) -> void:
	for i in n:
		await process_frame


func toca(parte: String) -> bool:
	return partes.is_empty() or parte in partes


## Sin nada elegido se prueban todos; si no, solo los pedidos ("torre", "leg_tesla"…).
func elegido(cual: String) -> bool:
	var l := Array(partes).filter(func(x): return x.begins_with("leg_") or x in ["torre", "tanque", "puno", "trampolin", "capsula"])
	return l.is_empty() or cual in l


func mira(que: String, bien: bool) -> void:
	print("OK   " if bien else "MAL  ", que)
	if not bien:
		fallos += 1


func foto(nombre: String, de := Vector3.INF, a := Vector3.ZERO, fov := 55.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if de != Vector3.INF:
		camara.global_position = de
		camara.look_at(a)
		camara.fov = fov
		camara.current = true
	root.disable_3d = false
	await espera(16)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [carpeta, nombre], 0.9)
	print("FOTO %s a los %d s" % [nombre, Time.get_ticks_msec() / 1000])
	root.disable_3d = true
	camara.current = false
	if is_instance_valid(mundo.camara_arriba):
		mundo.camara.make_current()


func ir(p: Vector3, cuadros := 90) -> void:
	j.global_position = p
	j._cae_vy = 0.0
	await espera(cuadros)


func limpiar_infectados() -> void:
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	await espera(3)


func _todo() -> void:
	await espera(5)
	Fichas = load("res://datos/legendarios.gd")
	mundo = current_scene
	while mundo == null or mundo.get("jugador") == null or mundo.get("arsenal") == null:
		await espera(5)
		mundo = current_scene
	await espera(20)
	print("CARGADO en %d s" % (Time.get_ticks_msec() / 1000))
	root.size = Vector2i(1280, 720)
	mundo.depuracion.inmortal = true
	mundo.supervivencia.intocable = true
	mundo.clima.poner("despejado", 9000.0)
	mundo.reloj.minutos = 8 * 60.0
	for r in mundo.find_children("*", "Node", true, false).filter(func(n): return n.get_script() and n.get_script().resource_path.ends_with("raton_fp.gd")):
		r.process_mode = Node.PROCESS_MODE_DISABLED
	leg = mundo.modulo("legendarios")
	j = mundo.jugador
	camara = Camera3D.new()
	camara.far = 4000.0
	mundo.add_child(camara)
	mira("diez lugares (hay %d)" % leg.sitios.size(), leg.sitios.size() == 10)
	mira("uno de cada objeto", leg.sitios.map(func(s): return s["clave"]).filter(func(c): return c in Fichas.CLAVES).size() == 10)
	for s in leg.sitios:
		var cen: Vector3 = mundo.mundo_grande.centro
		var n: Vector3 = s["nodo"].global_position
		var base := INF
		for k in 8:
			base = minf(base, vivo.altura(Vector3(n.x + cos(k * TAU / 8) * 112, 999, n.z + sin(k * TAU / 8) * 112)))
		var peor := 0.0
		for m in range(4, 110, 2):
			var a: float = vivo.altura(Vector3(n.x + m, 999, n.z))
			var b: float = vivo.altura(Vector3(n.x + m + 2, 999, n.z))
			var g := rad_to_deg(atan(absf(a - b) / 2.0))
			if g > 45.0:
				print("    empinado a %d m de la cima: %.1f -> %.1f (relieve %.1f)" % [m, a - n.y, b - n.y, mundo.mundo_grande.relieve.altura(n.x + m, n.z) - n.y])
			peor = maxf(peor, g)
		print("  %-14s %-10s a %4d m · alto %.0f m · pendiente %.0f°" % [s["clave"], s["tipo"], Vector2(n.x - cen.x, n.z - cen.z).length(), n.y - base, peor])
	for s in leg.sitios:
		var n: Vector3 = s["nodo"].global_position
		var rel: RefCounted = mundo.mundo_grande.relieve
		var hoy: float = rel.altura(n.x, n.z)
		mira("%s: el cerro sigue debajo" % s["clave"], absf(hoy - n.y) < 0.5)
		var brusco := 0.0
		for k in 16:
			for m in range(4, 116, 2):
				var u := Vector2.from_angle(k * TAU / 16)
				var q := Vector2(n.x, n.z) + u * m
				var paso: float = absf(rel.altura(q.x, q.y) - rel.altura(q.x + u.x * 2, q.y + u.y * 2))
				brusco = maxf(brusco, paso)
				if paso >= 2.9:
					var mg: Node3D = mundo.mundo_grande
					print("  leg: %s pared a %d m: suelo %.1f, llano %.2f, orilla %.2f, mar %.0f, río %.0f, reservado %s" % [s["clave"], m, rel.altura(q.x, q.y) - n.y, rel._cuanto_relieve(q.x, q.y), rel._orilla_lago(q.x, q.y), mg.costa.mar(q.x, q.y), mg.costa.rio_dentro(q.x, q.y), mg._reservado(q.x, q.y, 5.0)])
		mira("%s: sin paredes en la ladera (%.0f°)" % [s["clave"], rad_to_deg(atan(brusco / 2.0))], brusco < 2.9)
		if absf(hoy - n.y) >= 0.5:
			print("  leg: cuanto %.2f, suelo %.1f, sitio %.1f; reservas cerca: %s" % [rel._cuanto_relieve(n.x, n.z), hoy, n.y, mundo.mundo_grande.reservas.filter(func(r): return r.grow(60).has_point(Vector2(n.x, n.z)))])
	print("PISTA: " + leg.pista(j.global_position))
	var casa: Vector3 = j.global_position
	if toca("lugares"):
		await _lugares()
	await ir(casa)
	if toca("paneles"):
		await _paneles()
	if toca("puestos"):
		await _puestos()
	if toca("guardar"):
		await _guardar()
	print("FIN fallos=%d a los %d s" % [fallos, Time.get_ticks_msec() / 1000])
	quit(1 if fallos > 0 else 0)


# ---------------------------------------------------------------- lugares

func _lugares() -> void:
	var vistos := {}
	for i in leg.sitios.size():
		var s: Dictionary = leg.sitios[i]
		if vistos.has(s["tipo"]) or not elegido(s["tipo"]):
			continue
		vistos[s["tipo"]] = true
		var n: Node3D = s["nodo"]
		var t: String = s["tipo"]
		var lejos: Vector3 = n.to_global(Vector3(40, 0, 60))
		lejos.y = vivo.altura(lejos + Vector3.UP * 200)
		await limpiar_infectados()
		await ir(lejos, 60)
		var esp := 0
		while (n.cofre == null or get_nodes_in_group("enemigos").size() < 4) and esp < 1800:
			esp += 1
			await process_frame
		var guardianes := get_nodes_in_group("enemigos").filter(func(e): return e.global_position.distance_to(n.global_position) < 30.0).size()
		print("  %s: tardó %d cuadros en armarse" % [t, esp])
		var o := n.global_position
		if toca("fotos"):
			mundo.hud.visible = false
			var c: Vector3 = n.to_global(Vector3(110, 0, 170))
			c.y = maxf(vivo.altura(c + Vector3.UP * 300) + 26.0, o.y - 22.0)
			await espera(150)
			await foto("%s_1_lejos" % t, c, o + Vector3.UP * 6.0, 45)
			var arr: float = maxf(4.0, n.d["piso"])
			await foto("%s_2_cerca" % t, n.to_global(Vector3(arr * 0.9, arr * 0.75 + 2.0, arr * 1.3 + 4)), o + Vector3.UP * arr * 0.55, 60)
			mundo.hud.visible = true
		mira("%s: modelo y cofre armados" % t, n._modelo != null and n.cofre != null)
		mira("%s: llegaron guardianes (%d)" % [t, guardianes], guardianes >= 4)
		if n.cofre == null:
			continue
		var pie: Vector3 = n.to_global(Vector3(0, 0, n.d["escala"] + 1.0))
		pie.y = vivo.altura(pie)
		await ir(pie, 60)
		if toca("fotos"):
			await foto("%s_3_guardianes" % t)
		await limpiar_infectados()
		if t != "capsula":
			var q: Array = get_nodes_in_group("interactuables").filter(func(x): return x.has_method("texto_accion") and String(x.texto_accion()) == "Climb the ladder" and x.distancia_uso(j.global_position) < 2.0)
			mira("%s: sale 'Climb the ladder'" % t, q.size() == 1)
			if q.is_empty():
				continue
			q[0].usar(mundo)
			await espera(5)
			mira("%s: agarrado" % t, j.trepando != null)
			Input.action_press("mover_arriba")
			var k := 0
			while j.trepando != null and k < 1200:
				k += 1
				await process_frame
			Input.action_release("mover_arriba")
			await espera(30)
			mira("%s: arriba (%.1f de %.1f m, %d s)" % [t, j.global_position.y - o.y, n.d["piso"], k / 30], absf(j.global_position.y - o.y - n.d["piso"]) < 0.3)
		# caminar hasta el cofre con las teclas, para saber que nada lo tapa
		var cof: Node3D = n.cofre
		var inicio := j.global_position
		var kk := 0
		# (el mástil y el tanque están en medio: se rodean por el costado)
		var ruta: Array = [cof.global_position]
		if t in ["torre", "tanque"]:
			var x: float = n.d["rect"].end.x - 0.45
			ruta = [n.to_global(Vector3(x, 0, n.to_local(inicio).z)), n.to_global(Vector3(x, 0, n.d["cofre"].z)), cof.global_position]
		while cof.distancia_uso(j.global_position) == INF and kk < 400:
			kk += 1
			var v: Vector3 = ruta[0] - j.global_position
			if ruta.size() > 1 and Vector2(v.x, v.z).length() < 0.2:
				ruta.pop_front()
			v.y = 0
			j.velocity = v.normalized() * 2.5
			j.move_and_slide()
			await process_frame
		mira("%s: se llega al cofre caminando (%d cuadros, de %s a %s)" % [t, kk, n.to_local(inicio).snappedf(0.1), n.to_local(j.global_position).snappedf(0.1)], cof.distancia_uso(j.global_position) < INF)
		if cof.distancia_uso(j.global_position) == INF:
			await ir(cof.to_global(Vector3(0, 0, 1.1)), 20)
		if toca("fotos"):
			await foto("%s_4_cofre" % t, n.to_global(n.d["cofre"] + Vector3(2.2, 2.0, 0) + Vector3(0, 0, 3.0).rotated(Vector3.UP, n.d["giro"])), cof.global_position + Vector3.UP * 0.5, 60)
		j.velocity = Vector3.ZERO
		await espera(20)
		cof.usar(mundo)
		await espera(230)
		print("  %s: abierto=%s registrado=%s" % [t, leg.abierto(i), cof.registrado])
		var suelo := mundo.find_children("*", "Node3D", true, false).filter(func(x): return x.get("tipo") is String and x.get("tipo") == s["clave"] and x.global_position.distance_to(j.global_position) < 3.0 and x.get_parent() != leg).size()
		print("  %s: en la mochila %d, en el suelo %d (%s)" % [t, mundo.mochila.cantidad(nombre(s["clave"])), suelo, mundo.mochila.motivo_lleno(s["clave"])])
		mira("%s: cofre abierto y da %s" % [t, s["clave"]], leg.abierto(i) and mundo.mochila.cantidad(nombre(s["clave"])) + suelo == 1)
		mundo.mochila.quitar(nombre(s["clave"]), 5)
		if toca("fotos"):
			await foto("%s_5_abierto" % t)
		await espera(230)
		if t != "capsula":
			var qb: Array = get_nodes_in_group("interactuables").filter(func(x): return x.has_method("texto_accion") and String(x.texto_accion()) == "Climb down the ladder")
			mira("%s: escalera para bajar (%s)" % [t, qb.map(func(x): return "%s a %.1f m" % [x.name, x.global_position.distance_to(j.global_position)])], qb.any(func(x): return x.global_position.distance_to(n.global_position) < 40.0))
	for c in Fichas.CLAVES:
		mundo.mochila.quitar(nombre(c), 5)


func nombre(tipo: String) -> String:
	return load("res://datos/objetos.gd").OBJETOS[tipo]["nombre"]


# ---------------------------------------------------------------- paneles: un robot juega cada paso de verdad

func _jugar(a: Node3D) -> bool:
	var clave: String = a.clave
	a.usar(mundo)
	await espera(3)
	var pan = a.panel
	var k := 0
	var visto := -1
	var dicho := false
	while is_instance_valid(pan) and not pan.cerrando and k < 4500:
		k += 1
		var p: Dictionary = pan.p
		var paso: int = a.estado["paso"]
		if paso != visto:
			visto = paso
			dicho = false
			pan.pulsado.clear()
			await espera(8)
			if toca("fotos"):
				await foto("panel_%s_%d_%s" % [clave, paso, p["tipo"]])
			if not is_instance_valid(pan) or pan.cerrando:
				break
			continue
		match String(p["tipo"]):
			"material":
				if not dicho:
					dicho = true
					pan.apretar("ok")  # sin nada: tiene que avisar
					if a.estado["paso"] == paso and mundo.mochila.cantidad(nombre(p["que"])) < int(p["n"]):
						mundo.mochila.anadir(p["que"], int(p["n"]))
						if mundo.mochila.cantidad(nombre(p["que"])) < int(p["n"]):
							print("  no entra ", p["que"], " en la mochila")
							return false
				else:
					pan.apretar("ok")
			"bombear":
				if k % 5 == 0: pan.apretar("ok")
			"dial":
				if p["i"] < 2: pan.apretar("der")
				else: pan.apretar("ok")
			"objeto":
				if p["lista"].is_empty():
					return false
				pan.apretar("ok")
			"aguja":
				if absf(pan._aguja() - float(p["zona"])) < float(p["ancho"]) * 0.3: pan.apretar("ok")
			"frecuencia":
				pan.pulsado.clear()
				if absf(p["v"] - p["meta"]) > 0.01: pan.pulsado["der" if p["v"] < p["meta"] else "izq"] = true
			"codigo":
				if pan._t >= p["mira"]: pan.apretar(p["flechas"][p["i"]])
			"ritmo":
				for i in p["flechas"].size():
					if p["notas"][i] == 0 and absf(pan._t - i * float(p["paso"])) < 0.03:
						pan.apretar(p["flechas"][i])
						break
			"equilibrio":
				pan.pulsado.clear()
				var va: float = p["v"] + p["vel"] * 0.35
				if absf(va) > 0.04: pan.pulsado["izq" if va > 0 else "der"] = true
			"llaves":
				pan.pulsado = {"izq": true, "der": true}
		await process_frame
	print("  %s: panel resuelto en %.0f s de juego" % [clave, k / 30.0])
	return k < 4500 and visto == Fichas.FICHAS[clave]["pasos"].size() - 1


func _paneles() -> void:
	mundo.mochila.anadir("a", 2)
	for clave in Fichas.CLAVES:
		if not elegido(clave):
			continue
		await limpiar_infectados()
		mundo.mochila.anadir(clave, 1)
		mira(clave + ": entra en la mochila", mundo.mochila.cantidad(nombre(clave)) == 1)
		var puso: bool = leg.usar_objeto(clave, {})
		mira(clave + ": se apoya", puso)
		mundo.mochila.quitar(nombre(clave), 1)
		if not puso:
			continue
		var a: Node3D = leg.aparatos.back()
		await espera(6)
		mira(clave + ": texto '%s'" % a.texto_accion(), a.texto_accion() != "")
		if toca("fotos"):
			await foto("objeto_" + clave, a.to_global(Vector3(1.1, 1.1, 1.7)), a.global_position + Vector3.UP * 0.45, 45)
		# un infectado cerca para ver el efecto
		mundo.crear_enemigo(a.global_position + Vector3(4, 0, 0), false)
		await espera(5)
		var vida0: float = j.get("vida") if j.get("vida") != null else 0.0
		if clave == "leg_samovar":
			mundo.supervivencia.hambre = 20.0
			mundo.supervivencia.sed = 20.0
		mira(clave + ": panel resuelto por el robot", await _jugar(a))
		await espera(20)
		if toca("fotos"):
			await foto("efecto_" + clave)
		var presa: Node3D = null
		if clave in ["leg_tesla", "leg_laika", "leg_acordeon"]:  # uno fresco, para seguirlo a él
			var habia := get_nodes_in_group("enemigos")
			mundo.crear_enemigo((a.global_position if is_instance_valid(a) else j.global_position) + Vector3(-4, 0, 1), false)
			await espera(3)
			for e in get_nodes_in_group("enemigos"):
				if not habia.has(e):
					presa = e
			mira(clave + ": hay un infectado de prueba", presa != null)
		var salud0: float = presa.salud if presa != null else 0.0
		var vivos := get_nodes_in_group("enemigos").size()
		match clave:
			"leg_clima":
				await espera(150)
				mira("clima: cambió a tormenta (%s)" % mundo.clima.actual, mundo.clima.actual == "tormenta")
				mundo.clima.poner("despejado", 9000.0)
				mira("clima: quedan 2 cargas", int(leg.estado_de(clave)["cargas"]) == 2)
			"leg_tesla":
				await espera(300)
				mira("tesla: mató al infectado", not is_instance_valid(presa) or presa.muriendo)
			"leg_sputnik":
				mira("sputnik: gastado hoy", a.gastado_hoy())
				await espera(560)
				if toca("fotos"):
					await foto("efecto_orbital", a.to_global(Vector3(3, 6, 14)), a.to_global(Vector3(0, 3, -50)), 60)
				await espera(200)
			"leg_samovar":
				await espera(30)
				mira("samovar: cura todo (hambre %.0f, sed %.0f)" % [mundo.supervivencia.hambre, mundo.supervivencia.sed], mundo.supervivencia.hambre > 95.0 and mundo.supervivencia.sed > 95.0)
			"leg_acordeon":
				# el de antes pudo morir durante el panel: se toca de nuevo con uno fresco
				leg.efectos.hacer("baile", a.global_position, {})
				var donde := presa.global_position
				await espera(60)
				mira("acordeón: baila en el lugar", is_instance_valid(presa) and leg.efectos._bailan.has(presa) and presa.global_position.distance_to(donde) < 0.5)
				mira("acordeón: hay infectados bailando (%d)" % leg.efectos._bailan.size(), leg.efectos._bailan.size() > 0)
				if toca("fotos"):
					await foto("efecto_baile")
			"leg_exo", "leg_cohete":
				mira(clave + ": puesto", leg.puesto != null and leg.puesto.clave == clave)
				leg.quitarse()
				await espera(4)
				mira(clave + ": vuelve a la mochila", mundo.mochila.cantidad(nombre(clave)) == 1 and leg.puesto == null)
				mira(clave + ": sin efecto pegado", not j.efectos.has("legendario") and j.vuelo == null)
				mundo.mochila.quitar(nombre(clave), 1)
			"leg_laika":
				mira("laika: despierta", leg.laika != null)
				await espera(250)
				if toca("fotos") and leg.laika != null:
					await foto("efecto_laika2", leg.laika.to_global(Vector3(1.6, 1.0, 1.8)), leg.laika.global_position + Vector3.UP * 0.4, 45)
				mira("laika: mata o muerde al infectado", not is_instance_valid(presa) or presa.muriendo or presa.salud < salud0)
				leg.dormir_laika(false)
				await espera(4)
				mira("laika: se duerme y queda apoyada", leg.laika == null and leg.aparatos.size() == 1)
			"leg_valija":
				for i in 5:
					mundo.crear_enemigo(j.global_position + Vector3(20 + i * 3, 0, 8), false)
				var antes := get_nodes_in_group("enemigos").size()
				await espera(30 * 58)
				if toca("fotos"):
					for i in 5:
						await espera(20)
						await foto("efecto_bomba_%d" % i, j.global_position + Vector3(70, 34, 90), j.global_position + Vector3.UP * 14, 60)
				await espera(240)
				mira("bomba: limpió (%d -> %d)" % [antes, get_nodes_in_group("enemigos").size()], get_nodes_in_group("enemigos").size() < antes)
				mira("bomba: se gastó", leg.aparatos.is_empty() and not leg.estados.has(clave))
				mira("bomba: queda el hongo", leg.hongos.size() == 1)
			"leg_copiadora":
				await espera(10)
				mira("copiadora: gastó una carga y dejó la copia", int(leg.estado_de(clave)["cargas"]) == 2 and _en_suelo_cerca(a.global_position) > 0)
		for x in leg.aparatos.duplicate():
			leg.recoger(x)
		await espera(4)
		mundo.mochila.quitar(nombre(clave), 5)
	mira("nada quedó apoyado", leg.aparatos.is_empty())


# ---------------------------------------------------------------- lo que se lleva puesto

func _puestos() -> void:
	await limpiar_infectados()
	leg.ponerse("leg_exo", 240.0)
	await espera(20)
	mira("exo: pega triple", is_equal_approx(j.efecto("golpe"), 3.0))
	if toca("fotos"):
		await foto("exo", j.to_global(Vector3.ZERO) + Vector3(1.4, 1.5, 2.2), j.global_position + Vector3.UP * 0.95, 45)
		await foto("exo_atras", j.global_position + Vector3(-1.4, 1.5, -2.2), j.global_position + Vector3.UP * 0.95, 45)
		await foto("exo_juego")
	leg.quitarse()
	leg.ponerse("leg_cohete", 45.0)
	await espera(5)
	var y0 := j.global_position.y
	Input.action_press("rodar")
	await espera(75)
	var y1 := j.global_position.y
	mira("cohete: sube (%.1f m)" % (y1 - y0), y1 - y0 > 6.0)
	if toca("fotos"):
		await foto("cohete", j.global_position + Vector3(2.0, 0.3, 3.4), j.global_position + Vector3.UP * 0.6, 50)
		await foto("cohete_juego")
	Input.action_release("rodar")
	await espera(150)
	mira("cohete: baja al suelo (%.2f)" % (j.global_position.y - y0), absf(j.global_position.y - y0) < 1.0 and not leg.puesto.volando)
	leg.quitarse()
	await espera(4)


func _guardar() -> void:
	leg.estado_de("leg_tesla")["paso"] = 1
	leg._apoyar("leg_tesla", j.global_position + Vector3(2, 0, 0), 0.5)
	leg.ponerse("leg_cohete", 20.0)
	var g: Dictionary = str_to_var(var_to_str(leg.guardar()))
	mira("guardar: %s" % str(g).left(200), g["aparatos"].size() == 1 and g["puesto"][0] == "leg_cohete" and not g.has("no"))
	for x in leg.aparatos.duplicate():
		leg._quitar_del_suelo(x)
	leg.quitarse()
	leg.estados = {}
	leg.cargar(g)
	await espera(10)
	mira("cargar: vuelve apoyado, a medias y puesto", leg.aparatos.size() == 1 and leg.aparatos[0].estado["paso"] == 1 and leg.puesto != null)
	leg.quitarse()
	await espera(3)


func _en_suelo_cerca(p: Vector3) -> int:
	var n := 0
	for o in get_nodes_in_group("interactuables"):
		if o.get("tipo") is String and o.global_position.distance_to(p) < 3.0:
			n += 1
	return n
