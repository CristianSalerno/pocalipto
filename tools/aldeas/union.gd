extends SceneTree
## PRUEBA de encontrar una aldea y unirse (AL-05), dentro de una partida: radio, rastros, guardiana, perro, sombrero, precio,
## encargo y guardar/cargar. Con ventana, además saca fotos de los rastros y del jugador con el sombrero.
##   POCALIPTO_SEMILLA=11 POCALIPTO_ALDEA=fort_mullet godot --headless --path . -s res://tools/aldeas/union.gd
##   Fotos: lo mismo con tools/capturas_luz/godot_quieto.sh → _capturas_personajes/aldea_union_*.png

var mundo: Node
var fallos := 0


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var a := root.get_node("Ajustes")
	a.mapa_aleatorio = true
	a.intro = false
	a.hora_inicio = 13
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_probar.call_deferred()
	create_timer(280.0).timeout.connect(func():
		print("FALLA la prueba no terminó")
		quit(1))


func _esperar(n: int) -> void:
	for i in n:
		await physics_frame


func _ver(que: String, bien: bool, dato = "") -> void:
	print("  ok  " if bien else "FALLA ", que, "  ", dato)
	if not bien:
		fallos += 1


func _ids(pantalla: Dictionary) -> Array:
	return pantalla.get("opciones", []).map(func(o): return o["id"])


func _probar() -> void:
	await _esperar(120)
	mundo = current_scene
	mundo.depuracion.inmortal = true
	var m = mundo.modulo("aldeas")
	if m.aldeas.is_empty():
		print("sin aldea")
		quit(1)
		return
	var a: Node3D = m.aldeas.values()[0]
	var u: Node = a.union
	for i in 300:
		if a.rastros and not a.rastros.camino.is_empty():
			break
		await physics_frame
	var r: Node3D = a.rastros
	_ver("rastros puestos", r != null and r.camino.size() > 7, r.camino.size() if r else 0)
	var fin: Vector3 = r.camino.back() + (r.camino.back() - r.camino[-3]).normalized() * 1.5
	# lo normal es llegar a la ruta; si está lejos o hay un lugar grande en el medio, siguen hasta el tope por el bosque
	var llega: bool = mundo.mundo_grande.en_carretera(fin.x, fin.z, 1.0)
	_ver("las huellas llegan a la ruta, o al tope", llega or r.camino.size() >= int(r.LARGO),
		"%s, %d m (la ruta a %d m)" % ["llegan" if llega else "se pierden en el bosque", r.camino.size(), r.ruta_a])
	_ver("alambrados", r.alambrados.size() > 0, r.alambrados.size())
	var pisan := 0
	for p in r.camino:
		if mundo.mundo_grande.en_carretera(p.x, p.z, 0.0):
			pisan += 1
	_ver("las huellas no pisan la ruta", pisan == 0, pisan)

	# la radio: de día nada, la primera noche seguro
	_ver("de día Earl calla", m.por_radio().is_empty())
	mundo.reloj.minutos = 23 * 60.0
	await _esperar(5)
	var habla: Array = m.por_radio()
	_ver("de noche Earl habla", habla.size() == 1 and ResourceLoader.exists(habla[0]["ruta"]))
	if habla.size():
		for l in habla[0]["letra"]:
			print("        ", l)
		_ver("sin huecos en el texto", habla[0]["letra"].all(func(l): return not "{" in l[1]))
	mundo.reloj.minutos = 13 * 60.0

	mundo.jugador.global_position = r._suelo(r.camino[r.camino.size() / 2]) + Vector3.UP * 0.2
	await _esperar(100)
	_ver("avisa de los rastros", r.vistos)
	if DisplayServer.get_name() != "headless":
		await _fotos_rastros(r)

	# llegar: Rhonda te frena
	mundo.jugador.global_position = a.to_global(Vector3(0, 0.2, 24))
	for i in 900:
		if u.frenado:
			break
		await physics_frame
	_ver("encontrada y frenado", u.encontrada and u.frenado)
	for i in 600:
		if a.gente.size() >= 7:
			break
		await physics_frame
	var jefe: Node = a.gente[u.textos.jefe]
	var charla = jefe.conversacion
	_ver("Dwayne tiene la opción", "aldea:sombrero" in _ids(charla.empezar()))
	_ver("sin Duke no hay sombrero", not "aldea:si" in _ids(charla.elegir("aldea:sombrero")))
	_ver("no se puede colar el sí", not u.unido and charla.elegir("aldea:si") != null and not u.unido)
	u.acariciado()
	_ver("Duke no te quiere sin confianza", not u.perro_te_quiere, a.confianza_media())
	for s in a.gente.values():
		s.confianza = 30
	await _esperar(120)  # (la aldea la vuelve a contar cada tanto)
	a.perro.usar(mundo)
	_ver("Duke te acepta", u.perro_te_quiere, a.confianza_media())
	var oferta: Dictionary = charla.elegir("aldea:sombrero")
	_ver("te ofrece el sombrero", "aldea:si" in _ids(oferta) and "aldea:no" in _ids(oferta))
	_ver("decir que no no te une", charla.elegir("aldea:no").has("opciones") and not u.unido)
	var vendedora: Node = a.gente[u.textos.vendedora]
	var antes: float = vendedora.conversacion._margen()
	charla.elegir("aldea:si")
	_ver("unido", u.unido and m.traidor() == a)
	await _esperar(10)
	var ropero = mundo.modulo("equipo")._ropero()
	_ver("te da la chaqueta de la planta", u.pieza_dada and mundo.mochila.cantidad(mundo.OBJETOS["chaqueta_nuclear"].nombre) > 0)
	_ver("sombrero puesto", str(ropero.puesto("sombrero")).contains("vaquero"), ropero.puesto("sombrero"))
	_ver("Darlene rebaja", vendedora.conversacion._margen() < antes, [antes, vendedora.conversacion._margen()])
	_ver("tiendas cerradas", m.tienda_cerrada())
	_ver("todos te aprecian", a.gente.values().all(func(s): return s.confianza >= 60))

	# el encargo
	var e: Dictionary = u._hoy()
	_ver("encargo sin material", not "aldea:entregar" in _ids(charla.elegir("aldea:trabajo")))
	mundo.mochila.quitar(u._nombre(e.pide), 99)
	mundo.recoger(e.pide, e.n)
	_ver("encargo con material", "aldea:entregar" in _ids(charla.elegir("aldea:trabajo")), mundo.mochila.cantidad(u._nombre(e.pide)))
	print("        ", charla.elegir("aldea:entregar").get("texto"))
	_ver("encargo hecho", u.dia_encargo == mundo.reloj.dia and mundo.mochila.cantidad(u._nombre(e.pide)) == 0)
	_ver("uno por día", not "aldea:entregar" in _ids(charla.elegir("aldea:trabajo")))

	# guardar y cargar
	var d = JSON.parse_string(JSON.stringify(a.datos_guardar()))
	u.unido = false
	u.encontrada = false
	a.cargar(d)
	_ver("se guarda", u.unido and u.encontrada and int(u.dia_encargo) == mundo.reloj.dia)
	var l: Node = mundo.modulo("limosna")
	m.al_nuevo_dia(2)
	_ver("recaudador adelantado", l._t_recaudador <= 60.0, l._t_recaudador)
	if DisplayServer.get_name() != "headless":
		await _foto_sombrero()
	print("FALLOS: ", fallos)
	quit(1 if fallos else 0)


func _foto(nombre: String, desde: Vector3, hacia: Vector3, angulo: float, espera := 40) -> void:
	var visor := SubViewport.new()
	visor.size = Vector2i(1280, 720)
	visor.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(visor)
	var camara := Camera3D.new()
	visor.add_child(camara)
	camara.current = true
	camara.fov = angulo
	camara.look_at_from_position(desde, hacia)
	await _esperar(espera)
	await RenderingServer.frame_post_draw
	visor.get_texture().get_image().save_png("res://_capturas_personajes/aldea_union_%s.png" % nombre)
	visor.queue_free()


func _fotos_rastros(r: Node3D) -> void:
	mundo.clima.poner("despejado", 600.0)
	var i: int = clampi(20, 0, r.camino.size() - 6)
	var c: Vector3 = r._suelo(r.camino[i])
	var va: Vector3 = (r.camino[i + 5] - r.camino[i]).normalized()
	await _foto("huellas", c - va * 7.0 + Vector3.UP * 2.6, c + va * 6.0, 60.0, 360)
	if r.alambrados.size():
		var p: Vector3 = r.alambrados[0]
		var al: Vector3 = (c - p).normalized()
		await _foto("alambrado", p + al * 3.2 + Vector3.UP * 1.5, p + Vector3.UP * 0.7, 50.0)


func _foto_sombrero() -> void:
	var j: Node3D = mundo.jugador
	await _esperar(300)  # que termine de acariciar a Duke
	var cabeza: Vector3 = j.global_position + Vector3.UP * 1.6
	for i in 4:
		var de := Vector3(sin(i * PI / 2.0), 0.15, cos(i * PI / 2.0))
		await _foto("sombrero%d" % i, cabeza + de * 1.5, cabeza + Vector3.DOWN * 0.1, 45.0)
