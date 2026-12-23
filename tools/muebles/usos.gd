extends RefCounted
# PRUEBA: usa todos los muebles que se pueden tocar y comprueba que hacen lo suyo. Líneas "# MAL" = algo falla.
# Con el lanzador invisible (tools/capturas_luz/godot_quieto.sh). Saca fotos de los que cambian al usarlos.
var t
const Y := 80.0


class Enchufe:
	extends Node3D
	var si := true
	func pasar(_a, _b) -> void:
		pass
	func con_corriente() -> bool:
		return si


func ver(que: String, bien: bool) -> void:
	print("# %s %s" % ["bien" if bien else "MAL", que])


func correr(m) -> void:
	var mod = m.modulo("muebles")
	m.hud.visible = false
	var base := StaticBody3D.new()
	m.add_child(base)
	base.position = Vector3(0, Y, 0)
	base.add_child(MueblesNuevos.forma(Transform3D(Basis(), Vector3(30, -0.1, 30)), Vector3(100, 0.2, 100)))
	var suelo := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(100, 0.2, 100)
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.4, 0.38, 0.34)
	bm.material = ms
	suelo.mesh = bm
	suelo.position = Vector3(30, -0.1, 30)
	base.add_child(suelo)
	var cam := Camera3D.new()
	m.add_child(cam)
	cam.fov = 45
	cam.near = 0.05
	cam.current = true
	var enchufe := Enchufe.new()
	base.add_child(enchufe)
	enchufe.add_to_group("enchufes")
	var j = m.jugador
	j.set_physics_process(false)
	m.mochila.anadir("fosforos", 3)
	# 1. Todo lo que tiene uso o guarda algo, una vez cada uno
	var ids: Array = MueblesMedidas.M.keys().filter(func(i): return MueblesNuevos.uso(i) != "" or MueblesNuevos.guarda(i))
	var usos := {}
	var n := 0
	for id in ids:
		var nodo = mod.crear(id, base, Transform3D(Basis(), Vector3((n % 14) * 4.0, 0, (n / 14) * 4.0)))
		n += 1
		usos[id] = nodo
	await t.q(5)
	print("# %d piezas con uso o botín" % ids.size())
	var vivos := {}
	for v in m.get_tree().get_nodes_in_group("vivos_mueble"):
		if v.global_position.y > Y - 1.0:
			vivos[v.id] = v
	var faltan := ids.filter(func(i): return not vivos.has(i))
	ver("todas tienen su parte viva %s" % [faltan], faltan.is_empty())
	var sin_texto := []
	var no_abre := []
	for id in vivos:
		var v = vivos[id]
		enchufe.global_position = v.global_position
		j.global_position = v.global_position + Vector3(0, 0.05, 1.2)
		j.global_position.y = Y + 0.05
		if v.guarda:
			v.usar(m)
			if not v.registrado:
				no_abre.append(id)
		if v.uso == "" or v.uso == "techo" or v.uso == "dormir" or v.uso == "leer":
			continue
		if v.texto_accion() == "":
			sin_texto.append(id)
		v.usar(m)
		if v.uso in ["tele", "radio", "radio_punto", "tocadiscos", "lampara"]:
			ver("enciende " + id, v.encendido)
		if v.uso == "sentarse":
			mod.levantarse()
	ver("todos dan texto %s" % [sin_texto], sin_texto.is_empty())
	ver("todos se registran %s" % [no_abre], no_abre.is_empty())
	await t.q(50)
	j.visible = false
	for g in [["abiertos1", ["ropero", "comoda", "registradora", "cocina_gas"]], ["prendidos", ["televisor", "televisor_patas", "radio_valvulas", "tocadiscos", "lampara_pie", "lampara_mesa"]], ["aguas", ["mesada_pileta", "lavabo_pie", "banera_patas", "ducha", "cocina_dos_hornallas"]]]:
		var k := 0
		for id in g[1]:
			if not vivos.has(id):
				print("# (no hay vivo %s)" % id)
				continue
			var v = vivos[id]
			if v.uso == "canilla":
				v._ocupado = 0.0
				v.usar(m)
				await t.q(12)
			var caja: AABB = v._caja
			var alto := caja.end.y if g[0] == "aguas" else caja.get_center().y
			cam.global_position = v.global_position + Vector3(1.0, alto + 0.7, 0.7 + maxf(caja.size.y, caja.size.x))
			cam.look_at(v.global_position + Vector3(0, alto - 0.1, 0))
			await t.q(4)
			await t.foto("%s_%d" % [g[0], k])
			k += 1
	j.visible = true
	var r = vivos["registradora"]
	print("# registradora: ", r._partes.keys(), " abierto=", r.abierto, " z=", r._partes["cj1"].position if r._partes.has("cj1") else null)
	cam.global_position = r.global_position + Vector3(0.6, 0.7, 1.0)
	cam.look_at(r.global_position + Vector3(0, 0.2, 0))
	await t.q(4)
	await t.foto("caja")
	# Los objetos nuevos, tirados en el suelo
	j.global_position = base.global_position + Vector3(74, 0, 30)
	var ko := 0
	for tipo in ["moneda", "bombilla", "jabon", "sello", "periodico", "medalla", "engranaje", "despertador"]:
		m._crear_objeto(tipo, base.global_position + Vector3(72 + (ko % 4) * 0.6, 0, 30 + (ko / 4) * 0.6), 1)
		ko += 1
	cam.global_position = base.global_position + Vector3(73, 1.8, 32.4)
	cam.look_at(base.global_position + Vector3(73, 0, 30.3))
	await t.q(10)
	await t.foto("suelo")
	# 2. Sin corriente se apaga
	enchufe.si = false
	vivos["televisor"].encender(false)
	vivos["televisor"]._ocupado = 0.0
	vivos["televisor"].usar(m)
	ver("sin corriente no enciende", not vivos["televisor"].encendido)
	enchufe.si = true
	# 3. Sentarse de verdad y levantarse
	var ns := 0
	for id in ["silla_cocina", "sofa_rojo", "taburete_bar", "banco_plaza"]:
		var v = vivos[id]
		j.global_position = v.global_position + Vector3(0, 0.05, 1.0)
		j.global_position.y = Y + 0.05
		await t.q(6)
		v._ocupado = 0.0
		v.usar(m)
		ver("sentado en " + id, mod.sentado_en == v)
		await t.q(40)
		cam.global_position = v.global_position + Vector3(1.9, 1.5, 2.3)
		cam.look_at(v.global_position + Vector3(0, 0.65, 0))
		await t.q(3)
		await t.foto("sentado_%d" % ns)
		ns += 1
		Input.action_press("abajo" if InputMap.has_action("abajo") else "mover_abajo")
		await t.q(20)
		for a in ["abajo", "mover_abajo"]:
			if InputMap.has_action(a):
				Input.action_release(a)
		ver("levantado de " + id, mod.sentado_en == null)
		await t.q(20)
		j.set_physics_process(false)
	# 4. Leer y cerrar
	var hoja = null
	for id in vivos:
		if vivos[id].uso == "leer":
			vivos[id].usar(m)
			break
	await t.q(30)
	await t.foto("hoja")
	for h in m.get_tree().get_nodes_in_group("dialogo_abierto"):
		if h.has_method("cerrar"):
			hoja = h
	ver("se abre la hoja", hoja != null)
	if hoja:
		hoja.cerrar()
	await t.q(30)
	ver("al cerrar se puede andar", j.puede_moverse)
	# 5. Cosas sueltas: empujar, romper, tiro
	var antes := {}
	var sueltas := {}
	for id in ["olla", "botella_leche", "silla_cocina", "frasco_pepinos", "tetera"]:
		if not MueblesMedidas.M.has(id):
			print("# (no existe %s)" % id)
			continue
		var s = mod.crear(id, base, Transform3D(Basis(), Vector3(70, 0.02, sueltas.size() * 2.0)))
		if s is RigidBody3D:
			sueltas[id] = s
			antes[id] = s.global_position
	j.global_position = Vector3(73, Y + 0.05, 4)
	await t.q(10)
	var quietas := true
	for id in sueltas:
		quietas = quietas and sueltas[id].global_position.distance_to(antes[id]) < 0.02
	ver("quietas hasta que las tocan", quietas)
	for id in sueltas:
		if not sueltas[id].vidrio:
			sueltas[id].empujar(Vector3(2.5, 1.0, 0))
	await t.q(90)
	for id in sueltas:
		var s = sueltas[id]
		if not s.vidrio:
			ver("%s se mueve %.2f m y no se hunde (y=%.2f)" % [id, s.global_position.distance_to(antes[id]), s.global_position.y - Y], s.global_position.distance_to(antes[id]) > 0.15 and s.global_position.y > Y - 0.1)
		else:
			s.al_tiro(s.global_position, Vector3.RIGHT)
	await t.q(5)
	for id in sueltas:
		if is_instance_valid(sueltas[id]) and sueltas[id].vidrio:
			ver("%s se rompe" % id, sueltas[id].is_queued_for_deletion())
	# 6. Un cuarto por el camino normal (en otro hilo), guardar, olvidar y cargar
	var casa := Node3D.new()
	base.add_child(casa)
	casa.position = Vector3(66, 0, 60)
	var h = mod.amueblar({"padre": casa, "tipo": "cocina", "rect": Rect2(-2, -2, 4, 4), "y": 0.0, "alto": 2.6, "piso": 0, "puertas": [{"pos": Vector2(0, 2), "lado": "s", "ancho": 1.0}], "ventanas": [], "huecos": [], "semilla": 3, "riqueza": 0.8, "estado": 0.1})[0]
	j.set_physics_process(false)
	j.global_position = casa.global_position + Vector3(0, 0.05, 1.5)
	var t0 := Time.get_ticks_msec()
	while h.fase != "puesta" and Time.get_ticks_msec() - t0 < 8000:
		await t.q(1)
	ver("cuarto puesto solo en %d ms" % (Time.get_ticks_msec() - t0), h.fase == "puesta")
	await t.q(60)
	var guarda = null
	for v in m.get_tree().get_nodes_in_group("vivos_mueble"):
		if h.is_ancestor_of(v) and v.guarda:
			guarda = v
	var clave: String = guarda.clave()
	guarda.usar(m)
	var rota := ""
	var movida := ""
	for s in m.get_tree().get_nodes_in_group("sueltos_mueble"):
		if h.is_ancestor_of(s):
			if s.vidrio and rota == "":
				rota = s.clave()
				s.romper()
			elif not s.vidrio and movida == "":
				movida = s.clave()
				s.empujar(Vector3(0.8, 0.6, 0.8))
	for _k in 40:
		await t.q(10)
		if mod.movidos.has(movida):
			break
	var d = JSON.parse_string(JSON.stringify(mod.guardar()))
	ver("se guarda: registrado, roto y movido", clave in d["registrados"] and rota in d["rotos"] and d["movidos"].has(movida))
	var donde: Array = d["movidos"].get(movida, [])
	mod.registrados = {}
	mod.rotos = {}
	mod.movidos = {}
	mod.cargar(d)
	t0 = Time.get_ticks_msec()
	while (h.fase != "puesta" or h.cosas == null) and Time.get_ticks_msec() - t0 < 8000:
		await t.q(1)
	await t.q(60)
	var ok := false
	var rota_sigue := false
	var en_su_sitio := false
	for v in m.get_tree().get_nodes_in_group("vivos_mueble"):
		if h.is_ancestor_of(v) and v.clave() == clave:
			ok = v.registrado and v.abierto
	for s in m.get_tree().get_nodes_in_group("sueltos_mueble"):
		if h.is_ancestor_of(s):
			rota_sigue = rota_sigue or s.clave() == rota
			if s.clave() == movida and donde.size() == 12:
				en_su_sitio = s.global_position.distance_to(Vector3(donde[9], donde[10], donde[11])) < 0.1
	ver("al cargar sigue registrado y abierto", ok)
	ver("al cargar lo roto no vuelve", not rota_sigue)
	ver("al cargar lo movido sigue donde quedó", en_su_sitio)
	j.global_position = casa.global_position + Vector3(0, 0, 90)
	await t.q(60)
	ver("al alejarse se borra", h.fase == "nada")
	# 7. Objetos de la mochila
	for tipo in ["sello", "jabon", "fosforos", "medalla", "despertador"]:
		print("# usar %s -> %s" % [tipo, mod.usar_objeto(tipo, {})])
	await t.q(10)
