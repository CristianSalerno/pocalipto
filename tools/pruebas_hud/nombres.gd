extends "res://tools/inventario/probar.gd"
## Prueba de los nombres (27/12/2026): cartel al subir a vehículos, aviso al agarrar y mochila vieja.
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/pruebas_hud/nombres.gd -- CARPETA 1280 720

func _todo() -> void:
	await espera(5)
	mundo = current_scene
	while mundo == null or mundo.get("jugador") == null or mundo.get("arsenal") == null:
		await espera(5)
		mundo = current_scene
	await espera(60)
	root.size = tam
	var Mochila = load("res://scripts/mochila.gd")
	var Objetos: Dictionary = mundo.OBJETOS
	var nombres := {}
	for t in Objetos:
		nombres[Objetos[t]["nombre"]] = true
	mira("ningún nombre repetido", nombres.size() == Objetos.size())
	var perdidos: Array = Mochila.NOMBRES_VIEJOS.values().filter(func(n): return not nombres.has(n))
	mira("los nombres viejos van a uno que existe %s" % [perdidos], perdidos.is_empty())
	mira("mochila guardada vieja", Mochila.nombres_nuevos({"Wood": 3, "Madera": 2, "Vodka": 1}).get(Objetos["m"]["nombre"]) == 5)
	var Armas = load("res://datos/armas.gd")
	for a in Armas.ARMAS:
		var c: String = Armas.ARMAS[a].get("objeto_cargador", "")
		mira("munición de " + a, c == "" or nombres.has(c))
	mira("pala reconocida", mundo.mochila.tipo_de("Diglater Shovel") == "p")
	# agarrar del suelo
	mundo._crear_objeto("vodka", mundo.jugador.global_position + Vector3(0.5, 0, 0), 1)
	mundo._crear_objeto("m", mundo.jugador.global_position + Vector3(0.6, 0, 0), 3)
	await espera(4)
	var hechos := 0
	for o in mundo.find_children("*", "", true, false):
		if hechos < 2 and o.has_method("texto_accion") and o.get("tipo") in ["vodka", "m"] and o.get("cantidad") != null \
				and o.global_position.distance_to(mundo.jugador.global_position) < 1.2:
			print(o.texto_accion())
			o.usar(mundo)
			hechos += 1
	mira("dos cosas agarradas", hechos == 2)
	# cartel (primero que pase el título del día, que tapa la pantalla)
	await create_timer(9.0).timeout
	var DV = load("res://datos/vehiculos.gd")
	for k in DV.LISTA:
		if not ResourceLoader.exists("res://assets/marcas/%s.png" % k):
			mira("logo de " + k, false)
	var coches := get_nodes_in_group("vehiculos") + get_nodes_in_group("coches")
	print("coches: ", coches.size())
	var vistos := {}
	for c in coches:
		if vistos.size() >= 3:
			break
		if c.get("modelo") == null or vistos.has(c.modelo) or c.asiento_libre() != 1:
			continue
		vistos[c.modelo] = true
		mundo.subir_al_coche(c)
		var t0 := Time.get_ticks_msec()
		while not mundo.hud.cartel.visible and Time.get_ticks_msec() - t0 < 6000:
			await process_frame
		print("tardó ", Time.get_ticks_msec() - t0, " ms")
		await create_timer(0.6).timeout
		mira("cartel de %s: %s" % [c.modelo, c.datos.nombre], mundo.hud.cartel.visible and mundo.hud.cartel.modulate.a > 0.9)
		await foto("cartel_" + c.modelo)
		await create_timer(4.5).timeout
		mira("achicado y abajo", mundo.hud.cartel.visible and mundo.hud.cartel.chico == 1.0)
		await foto("chico_" + c.modelo)
		mundo.bajar_del_coche(true)
		await create_timer(1.5).timeout
		mira("al bajar se va", not mundo.hud.cartel.visible)
	mira("vehículos probados", vistos.size() > 0)
	await dar([["vodka", 2], ["cigarrillos", 5], ["asalto", 1], ["balas_fusil", 30], ["yoduro", 2], ["mochila_militar", 1], ["chaleco_alfombra", 1], ["doscanos", 1], ["z", 1], ["l", 3]])
	mundo.ventana_inventario.abrir() if mundo.ventana_inventario.has_method("abrir") else await tecla(KEY_TAB)
	await foto("mochila")
	print("FALLOS ", fallos)
	quit(1 if fallos else 0)
