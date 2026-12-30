extends "res://tools/pruebas_tiro/caso.gd"
## Las pruebas de probar.gd (aparte, porque un guion que arranca con -s todavía no conoce los autoloads).
const NUEVAS := ["cuchillo", "bayoneta", "cuchilla", "sable", "espadon", "hachuela", "hacha_bombero", "palanca",
	"cabilla", "tabla", "sarten", "maza", "hockey", "senal", "rodillo", "sopapa"]
const Estilo2 := preload("res://datos/golpes_estilo.gd")
const Botin := preload("res://datos/botin.gd")


func todo() -> void:
	var m = arbol.current_scene
	var j = m.jugador
	var ar = m.arsenal
	for grupo in ["supervivientes", "enemigos"]:
		for x in arbol.get_nodes_in_group(grupo):
			x.queue_free()
	m.reloj.minutos_por_segundo = 0.0
	m.depuracion.inmortal = true
	await cuadros(3)
	var libre: Vector3 = _llano(m)
	campo_libre(m, libre)
	j.global_position = libre
	j.set_physics_process(false)
	j.mirando = 0.0
	var texto_botin := FileAccess.get_file_as_string("res://datos/botin.gd")
	for clave in NUEVAS:
		var nombre: String = ar._nombre_objeto(clave)
		m.mochila.contenido[nombre] = 1
		ar.equipar(clave)
		var d: Dictionary = ar.datos()
		var bien: bool = ar.en_mano == clave and m.OBJETOS.has(clave) and ResourceLoader.exists("res://assets/objetos/%s.png" % clave)
		bien = bien and load("res://assets/armas/suelo/%s.tscn" % clave) != null
		for g in d["golpes"]:
			bien = bien and Estilo2.ESTILOS.has(g)
		ok(bien, "%s: ficha, dibujo y modelo" % clave)
		ok(('"%s"' % clave) in texto_botin or ('"%s"' % nombre) in texto_botin, "%s sale en el botín" % clave)
		# un golpe de verdad, con su tiempo
		var e = await _infectado(m, libre + Vector3(0, 0, -1.1))
		e.salud = 1000.0
		m.supervivencia.energia = 100.0
		j.espera_golpe = 0.0
		var fuerza: float = Personajes.rasgo("golpe")  # antes del golpe: al pegar puede subir de nivel
		ar._golpear()
		for i in 60:
			if e.salud < 1000.0:
				break
			await arbol.process_frame
		var quito: float = 1000.0 - e.salud
		ok(is_equal_approx(quito, float(d["dano"]) * fuerza), "%s: pega %.0f (una sola vez), %s" % [clave, quito, e.estado])
		e.free()
		j.pausa_golpe = 0.0
		j.tiempo_golpe = 0.0
		await cuadros(2)
	# --- empujón, susto y caída
	var cae := 0
	var huye := 0
	var lejos := 0.0
	for i in 20:
		var e = await _infectado(m, libre + Vector3(0, 0, -1.1))
		e.salud = 1000.0
		e.recibir_golpe_arma(10.0, libre, "maza")
		if e.estado == "caido":
			cae += 1
		elif e._asustado > 0.0:
			huye += 1
			if lejos == 0.0:
				var z: float = e.global_position.distance_to(libre)
				e.set_physics_process(true)
				await cuadros(70)
				lejos = e.global_position.distance_to(libre) - z
		e.free()
	ok(cae > 0 and huye > 0, "maza, 20 golpes: %d caen, %d se asustan" % [cae, huye])
	ok(lejos > 0.8, "el asustado se aleja %.1f m en un segundo y pico" % lejos)
	var otros := []
	for i in 6:
		otros.append(await _infectado(m, libre + Vector3(-2.5 + i, 0, -2.5)))
	var v = await _infectado(m, libre + Vector3(0, 0, -1.1))
	v.recibir_golpe_arma(5000.0, libre, "espadon")
	ok(v.salud <= 0.0 and (v.muriendo or v.estado == "caido"), "muere de un golpe: %s" % v.estado)
	ok(otros.any(func(o): return o._asustado > 0.0), "su muerte asusta a %d de 6" % otros.filter(func(o): return o._asustado > 0.0).size())
	for o in otros + [v]:
		o.free()
	# --- pared
	var pared := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = BoxShape3D.new()
	(f.shape as BoxShape3D).size = Vector3(3, 3, 0.3)
	pared.add_child(f)
	m.add_child(pared)
	pared.global_position = libre + Vector3(0, 1.4, -0.9)
	await cuadros(3)
	ar.equipar("palanca")
	ar._golpear()
	ar._pegar()
	ok(ar._rebota, "contra la pared rebota")
	pared.free()
	# --- lo que se siente
	m.depuracion.inmortal = false
	var antes: float = m.supervivencia.salud
	m.jugador_herido(8.0, libre + Vector3(1.5, 0, 0), "golpe")
	ok(m.supervivencia.salud < antes and m.golpes_vista.golpes.size() == 1, "recibir un golpe: arco en pantalla")
	await arbol.process_frame
	await arbol.process_frame
	ok(m.golpes_vista.camara.length() > 0.0005, "y sacude la cámara")
	m.depuracion.inmortal = true
	for clave in Armas.GOLPE:
		var dano: float = Red.extra.dano_amigo(clave)
		if dano <= 0.0 or dano > 30.0:
			ok(false, "daño amigo de %s: %s" % [clave, dano])
	ok(Red.extra.dano_amigo("cualquiera") == 0.0, "un arma inventada por la red no hace nada")
	print("PRUEBA FIN, mal: ", mal)
	arbol.quit()
