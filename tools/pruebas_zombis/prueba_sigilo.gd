extends SceneTree
## PRUEBA DEL SIGILO: cuánto tarda un infectado en descubrirte en distintas situaciones,
## y cómo se van sumando los demás cuando uno gruñe.
##   godot --headless --path . -s res://tools/pruebas_zombis/prueba_sigilo.gd
## Con ventana y capturas (salen en _capturas_fisica/sigilo_*.png):
##   tools/pruebas_fisica/godot_quieto.sh --path . -s res://tools/pruebas_zombis/prueba_sigilo.gd -- foto

var mundo: Node
var Fisica: Node
var foto := false
var sitio := Vector3.ZERO  # un sitio despejado donde hacer las pruebas


func _initialize() -> void:
	foto = "foto" in OS.get_cmdline_user_args()
	root.get_node("Ajustes").hora_inicio = 13
	root.get_node("Ajustes").intro = false  # sin la llegada en bici
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_probar.call_deferred()


func _esperar(seg: float) -> void:
	for i in int(seg * 60.0):
		await physics_frame


func _probar() -> void:
	await _esperar(2.0)
	mundo = current_scene
	Fisica = root.get_node("Fisica")
	mundo.depuracion.inmortal = true
	if mundo.get("clima"):
		mundo.clima.poner("despejado", 600.0)
	_borrar_zombis()
	sitio = _buscar_sitio_despejado()
	print("sitio de pruebas: ", sitio)
	print("--- Segundos hasta que te descubre (máximo 12; '-' = no te descubre) ---")
	await _caso("Día, de pie, a 8 m", 13, 8.0, false, false)
	await _caso("Día, de pie, a 8 m (SIN sigilo: como antes)", 13, 8.0, false, false, "", true)
	await _caso("Día, agachado y quieto, a 6 m", 13, 6.0, true, false)
	await _caso("Día, agachado, a 4 m", 13, 4.0, true, false)
	await _caso("Día, de pie, a 8 m, de reojo (70°)", 13, 8.0, false, false, "reojo")
	await _caso("Noche, sin linterna, de pie, a 6 m", 23, 6.0, false, false)
	await _caso("Noche, sin linterna, agachado, a 4 m", 23, 4.0, true, false)
	await _caso("Noche, CON linterna, de pie, a 10 m", 23, 10.0, false, true)
	await _caso("Día, agachado en un arbusto, a 4 m", 13, 4.0, true, false, "arbusto")
	await _caso("Día, de pie en un arbusto, a 6 m", 13, 6.0, false, false, "arbusto")
	await _cadena()
	await _perderlo()
	quit()


func _borrar_zombis() -> void:
	for e in get_nodes_in_group("enemigos"):
		e.remove_from_group("enemigos")
		e.queue_free()


## Un sitio sin nada en 12 m a la redonda (para que no tapen paredes ni troncos).
func _buscar_sitio_despejado() -> Vector3:
	var espacio: PhysicsDirectSpaceState3D = mundo.get_world_3d().direct_space_state
	var base: Vector3 = mundo.jugador.global_position
	for r in range(0, 80, 6):
		for k in 12:
			var p := base + Vector3(cos(k * TAU / 12.0), 0, sin(k * TAU / 12.0)) * r
			p.y = 0
			var libre := true
			for a in 16:
				var fin := p + Vector3(cos(a * TAU / 16.0), 0, sin(a * TAU / 16.0)) * 12.0
				var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.3, 0), fin + Vector3(0, 0.3, 0))
				q.collision_mask = 1
				q.exclude = [mundo.jugador.get_rid()]
				if not espacio.intersect_ray(q).is_empty():
					libre = false
					break
			if libre:
				return p
	return base


func _poner_hora(hora: int) -> void:
	mundo.reloj.minutos = hora * 60.0


func _caso(nombre: String, hora: int, distancia: float, agachado: bool, linterna: bool, extra := "", sin_sigilo := false) -> void:
	for k in ["sigilo_sospecha", "sigilo_cobertura", "sigilo_luz", "sigilo_escondites", "sigilo_cadena"]:
		Fisica.poner(k, not sin_sigilo)
	_poner_hora(hora)
	mundo.lleva_linterna = linterna
	var j: Node3D = mundo.jugador
	var donde := sitio
	if extra == "arbusto":
		var arbustos := get_nodes_in_group("arbustos")
		if arbustos.is_empty():
			print("%-45s (no hay arbustos en el barrio)" % nombre)
			return
		donde = arbustos[0].global_position
	j.global_position = donde
	j.velocity = Vector3.ZERO
	if agachado:
		Input.action_press("agacharse")
	await _esperar(3.5)  # se queda quieto (cuenta para el sigilo) y se actualiza la luz
	var z = mundo.crear_enemigo(donde + Vector3(0, 0, -distancia))
	await physics_frame
	z.origen = z.global_position
	z.objetivo = z.global_position
	z.pausa = 99.0
	z.ruta = PackedVector3Array()
	# Mirando hacia el jugador (o de reojo)
	var giro := deg_to_rad(70.0) if extra == "reojo" else 0.0
	z.mirando = PI + giro  # mirando = atan2(-dx, -dz): hacia +z es PI
	var t := 0.0
	var descubierto := -1.0
	var visto_dudoso := -1.0
	while t < 12.0:
		await physics_frame
		t += 1.0 / 60.0
		if visto_dudoso < 0.0 and z.estado in ["sospechar", "investigar"]:
			visto_dudoso = t
		if z.estado in ["perseguir", "atacar", "acechar"]:
			descubierto = t
			break
	var sig = mundo.get_node_or_null("Sigilo")
	var vis: float = sig.visibilidad if sig else 1.0
	var luz: float = sig.luz if sig else 1.0
	print("%-48s '?' a los %s s · '!' a los %s s   (visibilidad %.2f, luz %.2f%s)" % [nombre,
		"-" if visto_dudoso < 0.0 else "%.1f" % visto_dudoso, "-" if descubierto < 0.0 else "%.1f" % descubierto,
		vis, luz, ", en arbusto" if sig and sig.en_arbusto else ""])
	if foto and extra == "arbusto" and agachado:
		await _foto("sigilo_arbusto")
	Input.action_release("agacharse")
	z.remove_from_group("enemigos")
	z.queue_free()
	await _esperar(0.3)


## Uno te ve y gruñe; ocho más alrededor, de espaldas a ti, se van sumando de a poco.
func _cadena() -> void:
	for k in ["sigilo_sospecha", "sigilo_cobertura", "sigilo_luz", "sigilo_escondites", "sigilo_cadena"]:
		Fisica.poner(k, true)
	_poner_hora(13)
	mundo.lleva_linterna = false
	var j: Node3D = mundo.jugador
	j.global_position = sitio
	await _esperar(0.5)
	var zombis := []
	var vigia = mundo.crear_enemigo(sitio + Vector3(0, 0, -6))
	zombis.append(vigia)
	for i in 8:
		var a := i * TAU / 8.0
		zombis.append(mundo.crear_enemigo(sitio + Vector3(0, 0, -12) + Vector3(cos(a), 0, sin(a)) * 4.5))
	await physics_frame
	for z in zombis:
		z.origen = z.global_position
		z.objetivo = z.global_position
		z.pausa = 99.0
		z.mirando = 0.0  # de espaldas al jugador (mirando hacia -z)
	vigia.mirando = PI
	print("--- Aviso en cadena: 1 vigía te ve; 8 más, a 10-16 m y de espaldas ---")
	var linea := ""
	for paso in 16:
		await _esperar(0.5)
		var persiguen := 0
		var acechan := 0
		var miran := 0
		for z in zombis:
			match z.estado:
				"perseguir", "atacar": persiguen += 1
				"acechar": acechan += 1
				"investigar", "sospechar": miran += 1
		linea += "  %.1fs: %d!/%d~/%d?" % [(paso + 1) * 0.5, persiguen, acechan, miran]
		if foto and paso == 7:
			await _foto("sigilo_cadena")
	print(linea)
	print("(! = te persiguen, ~ = te acechan de lejos porque ya hay 5, ? = van a mirar)")


func _foto(nombre: String) -> void:
	if mundo.ventana_inventario.visible:
		mundo.ventana_inventario.alternar()
	await _esperar(0.2)
	var carpeta := ProjectSettings.globalize_path("res://_capturas_fisica/")
	DirAccess.make_dir_recursive_absolute(carpeta)
	root.get_texture().get_image().save_png(carpeta + nombre + ".png")


## Te persigue; de noche y agachado te alejas 20 m: te busca por donde te vio y se rinde.
func _perderlo() -> void:
	_borrar_zombis()
	await _esperar(0.3)
	_poner_hora(23)
	var j: Node3D = mundo.jugador
	j.global_position = sitio
	var z = mundo.crear_enemigo(sitio + Vector3(0, 0, -3))
	await physics_frame
	z.estado = "perseguir"
	z.sospecha = 100.0
	await _esperar(0.5)
	j.global_position = sitio + Vector3(20, 0, 0)
	Input.action_press("agacharse")
	var linea := ""
	var antes := ""
	for paso in 50:
		await _esperar(0.5)
		if z.estado != antes:
			linea += "  %.1fs: %s" % [(paso + 1) * 0.5, z.estado]
			antes = z.estado
	Input.action_release("agacharse")
	print("--- Perderlo de vista (de noche, agachado, a 20 m) ---")
	print(linea)
