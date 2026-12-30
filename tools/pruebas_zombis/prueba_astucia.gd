extends SceneTree
## PRUEBA DE LOS ZOMBIS ASTUTOS (scripts/modulos/astucia.gd): emboscada, falso muerto, abrazo, pierna,
## robo del arma, rodeo y perderlos de vista. Dice BIEN o MAL en cada una.
##   godot --headless --path . -s res://tools/pruebas_zombis/prueba_astucia.gd
## Solo algunas (más rápido):  ... prueba_astucia.gd -- abrazo robo
## Con fotos (salen en _capturas_fisica/astucia_*.png):
##   QUIETO_MAX=200 tools/capturas_luz/godot_quieto.sh --path . -s res://tools/pruebas_zombis/prueba_astucia.gd -- foto

var mundo: Node
var Fisica: Node
var a: Node
var j: Node3D
var foto := false
var sitio := Vector3.ZERO
var fallos := 0


func _initialize() -> void:
	foto = "foto" in OS.get_cmdline_user_args()
	root.get_node("Ajustes").hora_inicio = 13
	root.get_node("Ajustes").intro = false
	RenderingServer.render_loop_enabled = false  # solo dibuja al sacar cada foto: así no carga la tarjeta gráfica
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_probar.call_deferred()


func _esperar(seg: float) -> void:
	for i in int(seg * 60.0):
		await physics_frame


func _ver(que: String, bien: bool, detalle := "") -> void:
	if not bien:
		fallos += 1
	print("%s  %s  %s" % ["BIEN" if bien else "MAL ", que, detalle])


func _tecla(accion: String) -> void:
	Input.action_press(accion)
	await _esperar(0.05)
	Input.action_release(accion)
	await _esperar(0.07)


func _limpiar() -> void:
	for e in get_nodes_in_group("enemigos"):
		e.remove_from_group("enemigos")
		e.queue_free()
	await _esperar(0.3)
	j.global_position = sitio
	j.velocity = Vector3.ZERO
	mundo.supervivencia.salud = 100.0
	mundo.supervivencia.energia = 100.0
	a._espera_agarre = 0.0
	a._espera_robo = 999.0
	a._espera_emboscada = 999.0


func _zombi(donde: Vector3, estado := "perseguir") -> Node3D:
	var z: Node3D = mundo.crear_enemigo(donde)
	await physics_frame
	z.estado = estado
	z.origen = z.global_position
	z.sospecha = 100.0 if estado == "perseguir" else 0.0
	return z


func _foto(nombre: String, hacia := Vector3.INF) -> void:
	if not foto:
		return
	if mundo.ventana_inventario.visible:
		mundo.ventana_inventario.alternar()
	# Una cámara de cerca, a la altura de los ojos (la del juego no se toca)
	var antes := root.get_camera_3d()
	var cam := Camera3D.new()
	mundo.add_child(cam)
	cam.fov = 55.0
	var mira: Vector3 = (hacia if hacia != Vector3.INF else j.global_position) + Vector3(0, 0.8, 0)
	cam.look_at_from_position(mira + Vector3(2.6, 0.9, 1.6), mira)
	cam.make_current()
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await process_frame
	var carpeta := ProjectSettings.globalize_path("res://_capturas_fisica/")
	DirAccess.make_dir_recursive_absolute(carpeta)
	root.get_texture().get_image().save_png(carpeta + "astucia_" + nombre + ".png")
	RenderingServer.render_loop_enabled = false
	if antes:
		antes.make_current()
	cam.queue_free()


func _probar() -> void:
	await _esperar(2.5)
	mundo = current_scene
	Fisica = root.get_node("Fisica")
	a = mundo.modulo("astucia")
	j = mundo.jugador
	if a == null:
		print("MAL   el módulo no cargó")
		quit(1)
		return
	if mundo.get("clima"):
		mundo.clima.poner("despejado", 600.0)
	sitio = _despejado()
	# Sin nombres, todas; con nombres (abrazo pierna robo...), solo esas: así se pueden correr a la vez
	var pedidas := Array(OS.get_cmdline_user_args()).filter(func(x): return x != "foto")
	for cual in ["abrazo", "pierna", "robo", "emboscada", "falso_muerto", "rodeo", "perderlos", "reencuentro", "reencuentro_viejo", "apagado"]:
		if pedidas.is_empty() or cual in pedidas:
			await call("_" + cual)
	print("FALLOS: ", fallos)
	quit(1 if fallos else 0)


func _abrazo() -> void:
	await _limpiar()
	j.mirando = 0.0
	var z := await _zombi(sitio + Vector3(0, 0, 0.9), "atacar")
	z.espera_golpe = 0.0
	z._golpear()
	_ver("te abraza por la espalda", a.abrazado == z)
	await _esperar(1.2)
	_ver("sigue pegado", z.global_position.distance_to(j.global_position) < 0.8, "%.2f m" % z.global_position.distance_to(j.global_position))
	_ver("te frena", j.efecto("correr") < 0.5)
	await _foto("abrazo")
	var salud: float = mundo.supervivencia.salud
	await _esperar(1.0)
	_ver("muerde", mundo.supervivencia.salud < salud or salud < 100.0, "salud %.0f" % mundo.supervivencia.salud)
	var golpes := 0
	while a.abrazado and golpes < 20:
		await _tecla("golpear")
		golpes += 1
	_ver("con F te lo sacas", golpes < 12, "%d golpes" % golpes)
	await _esperar(0.2)
	_ver("sale volando", z.estado == "caido", z.estado)
	_ver("vuelves a correr normal", is_equal_approx(j.efecto("correr"), 1.0) or not j.efectos.has("astucia"))
	await _esperar(6.0)
	_ver("se levanta con el choque puesto", not z.forma.disabled, z.estado)
	# Sin hacer nada: se suelta solo
	await _limpiar()
	z = await _zombi(sitio + Vector3(0, 0, 0.9), "atacar")
	z._golpear()
	await _esperar(7.5)
	_ver("sin hacer nada, se suelta solo y sigues vivo", a.abrazado == null and mundo.supervivencia.salud > 0.0, "salud %.0f" % mundo.supervivencia.salud)
	# Lo matan mientras te abraza
	await _limpiar()
	z = await _zombi(sitio + Vector3(0, 0, 0.9), "atacar")
	z._golpear()
	await _esperar(0.3)
	z.salud = 1.0
	z.recibir_golpe(50.0, j.global_position)
	await _esperar(0.3)
	_ver("si muere, te suelta", a.abrazado == null and not j.efectos.has("astucia"))


func _pierna() -> void:
	await _limpiar()
	j.mirando = 0.0
	var z := await _zombi(sitio + Vector3(0, 0, -0.9))
	a.agarrar_pierna(z)
	Input.action_press("mover_arriba" if InputMap.has_action("mover_arriba") else "arriba")
	Input.action_press("correr")
	var desde := j.global_position
	await _esperar(1.5)
	var v := Vector2(j.velocity.x, j.velocity.z).length()
	_ver("corres con uno colgado", v > 2.0 and a.en_pierna == z, "%.1f m/s, %.1f m" % [v, desde.distance_to(j.global_position)])
	await _foto("pierna")
	Input.action_release("correr")
	Input.action_release("mover_arriba" if InputMap.has_action("mover_arriba") else "arriba")
	var golpes := 0
	while a.en_pierna and golpes < 20:
		await _tecla("golpear")
		golpes += 1
	_ver("con F lo pateas", golpes < 10, "%d patadas" % golpes)
	await _limpiar()
	z = await _zombi(sitio + Vector3(0, 0, -0.9))
	a.agarrar_pierna(z)
	await _esperar(0.3)
	await _tecla("rodar")
	_ver("rodando se suelta", a.en_pierna == null)
	await _esperar(1.0)


func _robo() -> void:
	await _limpiar()
	mundo.mochila.infinito = false
	if not mundo.lleva_pistola:
		mundo.alternar_pistola()
	_ver("llevas la pistola", mundo.lleva_pistola)
	var z := await _zombi(sitio + Vector3(0, 0, -0.9))
	_ver("te roba la pistola", a.robar(z) and not mundo.lleva_pistola)
	mundo.alternar_pistola()
	_ver("no puedes volver a sacarla", not mundo.lleva_pistola)
	await _esperar(1.5)
	await _foto("ladron", z.global_position)
	var d := z.global_position.distance_to(j.global_position)
	_ver("sale corriendo", d > 3.0 and z.estado == "ladron", "%.1f m, %s" % [d, z.estado])
	z.recibir_golpe(10.0, j.global_position)
	await _esperar(0.3)
	_ver("al pegarle la suelta", a.suelta)
	await _foto("arma_suelo", a.suelta_en)
	var d_guardado: Dictionary = a.guardar()
	_ver("se guarda en la partida", d_guardado["robada"] == "pistola")
	z.queue_free()
	j.global_position = a.suelta_en
	await _esperar(0.3)
	_ver("la recuperas al pasar por encima", a.robada == "" and mundo.lleva_pistola)
	# Un arma de la mochila, y la suelta sola
	mundo.alternar_pistola()
	await _limpiar()
	mundo.mochila.anadir("hacha", 1)
	mundo.arsenal.equipar("hacha", true)
	await _esperar(0.3)
	var habia: int = mundo.mochila.cantidad(a._nombre("hacha"))
	z = await _zombi(sitio + Vector3(0, 0, -0.9))
	_ver("te roba el hacha", a.robar(z) and mundo.mochila.cantidad(a._nombre("hacha")) == habia - 1, "en mano: %s" % mundo.arsenal.en_mano)
	await _esperar(1.5)  # que se aleje: al lado tuyo, la recogerías al instante
	z.queue_free()
	await _esperar(0.3)
	_ver("si el ladrón desaparece, el arma queda", a.suelta)
	j.global_position = a.suelta_en
	await _esperar(0.4)
	_ver("vuelve a tu mano", mundo.arsenal.en_mano == "hacha" and mundo.mochila.cantidad(a._nombre("hacha")) == habia)
	mundo.arsenal.guardar_arma(true)


func _emboscada() -> void:
	await _limpiar()
	var z := await _zombi(sitio + Vector3(0, 0, -10), "deambular")
	a.mandar_a_esconderse(z, sitio + Vector3(1, 0, -7))
	await _esperar(4.0)
	_ver("va y se esconde", z.estado == "escondido", z.estado)
	await _foto("escondido", z.global_position)
	Input.action_press("agacharse")
	await _esperar(0.3)
	j.global_position = z.global_position + Vector3(0, 0, 2.4)
	await _esperar(0.7)
	_ver("agachado a 2,4 m no te salta", z.estado == "escondido", z.estado)
	Input.action_release("agacharse")
	await _esperar(0.4)
	_ver("de pie a 2,4 m, ¡bu!", z.estado in ["perseguir", "atacar", "abrazo", "pierna"], z.estado)
	await _foto("susto")
	# El director solo: ¿encuentra dónde esconderlos en el barrio?
	await _limpiar()
	var casa: Vector3 = mundo.jugador.global_position
	var idos := 0
	for i in 12:
		var ang := i * TAU / 12.0
		var c: Vector2i = mundo.casilla_libre(mundo.rejilla, casa + Vector3(cos(ang), 0, sin(ang)) * 24.0, 3)
		if c != Vector2i.MAX:
			await _zombi(Vector3(c.x + 0.5, 0, c.y + 0.5), "deambular")
	for i in 10:
		a._preparar_emboscada()
	for e in get_nodes_in_group("enemigos"):
		if e.estado in ["esconderse", "escondido", "falso_muerto"]:
			idos += 1
	_ver("el director prepara emboscadas (máximo 3)", idos <= 3, "%d preparadas aquí" % idos)


func _falso_muerto() -> void:
	await _limpiar()
	var z := await _zombi(sitio + Vector3(0, 0, -4), "deambular")
	a.hacerse_el_muerto(z)
	await _esperar(1.0)
	await _foto("falso_muerto", z.global_position)
	_ver("se hace el muerto", z.estado == "falso_muerto")
	j.global_position = z.global_position + Vector3(0, 0, 0.8)
	await _esperar(0.3)
	_ver("te agarra al pasar al lado", a.en_pierna == z, z.estado)
	await _tecla("rodar")
	await _esperar(1.0)


func _rodeo() -> void:
	await _limpiar()
	mundo.depuracion.inmortal = true
	j.mirando = 0.0
	var zs := []
	for i in 4:
		zs.append(await _zombi(sitio + Vector3(-1.5 + i, 0, -9 - i * 0.6)))
	a._espera_agarre = 999.0
	await _esperar(0.7)
	var puestos := zs.map(func(z): return a._puesto_en_rodeo.get(z, 0))
	_ver("se reparten: uno de frente y otros por los lados y atrás", puestos.count(0) == 1 and 2 in puestos, str(puestos))
	await _esperar(3.0)
	await _foto("rodeo")
	mundo.depuracion.inmortal = false


func _perderlos() -> void:
	_agarres(false)
	for caso in [["de noche, agachado y sin luz", 23, true], ["de día, de pie", 13, false]]:
		await _limpiar()
		mundo.reloj.minutos = caso[1] * 60.0
		mundo.lleva_linterna = false
		if caso[2]:
			Input.action_press("agacharse")
		var z := await _zombi(sitio + Vector3(0, 0, -4))
		await _esperar(2.0)
		_ver("  antes te perseguía", z.estado in ["perseguir", "atacar"], z.estado)
		j.global_position = sitio + Vector3(26, 0, 0)
		z._fuerza_vista = 0.0  # te has teletransportado: que no apunte ya al sitio nuevo
		z.espera_ruta = 0.3
		var t := 0.0
		while z.estado in ["perseguir", "atacar"] and t < 12.0:
			await physics_frame
			t += 1.0 / 60.0
		_ver("lo pierdes " + caso[0], t < 6.0, "%.1f s" % t)
		await _esperar(8.0)
		_ver("  y no te vuelve a encontrar enseguida", not z.estado in ["perseguir", "atacar"], z.estado)
		Input.action_release("agacharse")
	mundo.reloj.minutos = 13 * 60.0
	_agarres(true)


## Para medir solo la vista: sin que nadie te agarre ni te robe por el camino.
func _agarres(si: bool) -> void:
	for n in ["astucia_abrazo", "astucia_pierna", "astucia_robo"]:
		Fisica.poner(n, si)


## Quieto y agachado en un descampado de noche, 25 s: ¿cuántas veces te reencuentra?
func _reencuentro(con := true) -> void:
	_agarres(false)
	mundo.reloj.minutos = 23 * 60.0
	mundo.lleva_linterna = false
	Fisica.poner("zombis_astutos", con)
	var veces := 0
	var validas := 0
	var cuando := ""
	for n in 6:
		await _limpiar()
		Input.action_press("agacharse")
		var z := await _zombi(sitio + Vector3(0, 0, -4))
		await _esperar(0.5)
		if z.estado in ["perseguir", "atacar"]:
			validas += 1
		j.global_position = sitio + Vector3(20, 0, 0)
		z._fuerza_vista = 0.0
		z._visto_en = sitio
		z.objetivo = sitio
		z.espera_ruta = 0.3
		var perdido := false
		for paso in 100:
			await _esperar(0.25)
			var va: bool = z.estado in ["perseguir", "atacar"]
			if not va and not perdido:
				perdido = true
				cuando += " [%.1fs" % (paso * 0.25)
			elif va and perdido:
				veces += 1
				cuando += " vuelve %.0fs" % (paso * 0.25)
				break
		cuando += "]" if perdido else " [nunca lo pierde]"
		if not perdido:
			veces += 1
		Input.action_release("agacharse")
	if con:
		_ver("quieto en lo oscuro a 20 m: casi nunca te reencuentra", veces <= 1 and validas == 6, "%d de %d%s" % [veces, validas, cuando])
	else:
		print("      con la mejora apagada: %d de %d%s" % [veces, validas, cuando])
	Fisica.poner("zombis_astutos", true)
	mundo.reloj.minutos = 13 * 60.0
	_agarres(true)


## Lo mismo con la mejora apagada, para comparar.
func _reencuentro_viejo() -> void:
	await _reencuentro(false)


func _apagado() -> void:
	await _limpiar()
	Fisica.poner("zombis_astutos", false)
	var z := await _zombi(sitio + Vector3(0, 0, 0.9), "atacar")
	z._golpear()
	_ver("apagado: pega como antes", a.abrazado == null and mundo.supervivencia.salud < 100.0)
	_ver("apagado: tarda 6 s en olvidarte", is_equal_approx(z._olvida(), 6.0))
	Fisica.poner("zombis_astutos", true)


## Un sitio sin nada en 12 m a la redonda.
func _despejado() -> Vector3:
	var espacio: PhysicsDirectSpaceState3D = mundo.get_world_3d().direct_space_state
	var base: Vector3 = j.global_position
	for r in range(0, 90, 6):
		for k in 12:
			var p := base + Vector3(cos(k * TAU / 12.0), 0, sin(k * TAU / 12.0)) * r
			p.y = 0
			var libre := true
			for n in 16:
				var fin := p + Vector3(cos(n * TAU / 16.0), 0, sin(n * TAU / 16.0)) * 12.0
				var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.3, 0), fin + Vector3(0, 0.3, 0), 1)
				q.exclude = [j.get_rid()]
				if not espacio.intersect_ray(q).is_empty():
					libre = false
					break
			if libre:
				return p
	return base
