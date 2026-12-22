extends "res://tools/personajes/vitrina.gd"
## VITRINA del lado del juego: el personaje barato al lado del detallado, infectados y la pantalla del editor.
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/personajes/vitrina_juego.gd -- <modo>
## modos: lado (detallado atrás, barato adelante) | azar (12 al azar, baratos) | infectados (detallado y barato)
##        cerca (caras: detallado, barato, y los dos infectados) | lejos (cada versión de lejos) | medir | editor
## Fotos en _capturas_personajes/juego_*.png

var _receta_s: GDScript
var _barato: GDScript
var _zombi: GDScript


func _armar() -> void:
	# se cargan aquí porque usan autoloads, que todavía no existen cuando arranca el script
	_receta_s = load("res://datos/personajes/receta.gd")
	_barato = load("res://scripts/3d/personajes/personaje_barato.gd")
	_zombi = load("res://scripts/3d/personajes/zombificar.gd")
	super()


func _de(i: int, cambios := {}) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + i
	var r: Dictionary = _receta_s.azar(rng)
	r["cuerpo"] = CUERPOS[i % 6]
	r["cara"] = CARAS[[0, 1, 2, 5, 3, 4][i % 6]]
	return _receta_s.para_armar(r.merged(cambios, true))


func _poner_barato(receta: Dictionary, x: float, giro := 0.0) -> Dictionary:
	var raiz := Node3D.new()
	raiz.position.x = x
	raiz.rotation.y = giro
	mundo.add_child(raiz)
	var rig: Dictionary = _barato.construir(raiz, receta)
	rig["raiz"] = raiz
	rigs.append(rig)
	return rig


func _lado() -> void:
	for i in 6:
		_poner(_de(i), (2.5 - i) * 1.1 + 0.27)
		_poner_barato(_de(i), (2.5 - i) * 1.1 - 0.27)
	await _frames(8)
	for v in [["frente", 0.0], ["espalda", PI - 0.4], ["andando", -0.7]]:
		for r in rigs:
			r.raiz.rotation.y = v[1]
			if v[0] == "andando":
				_posar(r)
		await _foto("juego_lado_" + v[0], Vector3(0, 1.25, -8.5), Vector3(0, 0.92, 0), 27)


func _azar() -> void:
	for i in 12:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7 + i
		var r := _poner_barato(_receta_s.para_armar(_receta_s.azar(rng)), (2.5 - i % 6) * 0.95, 0.15)
		r.raiz.position.z = 1.4 * (i / 6)
	await _frames(8)
	await _foto("juego_azar", Vector3(0, 2.2, -8.5), Vector3(0, 0.95, 0.4), 24)


func _infectados() -> void:
	for i in 6:
		_poner(_zombi.receta(_de(i), i * 31 + 5), (2.5 - i) * 1.1 + 0.27, 0.2)
		_poner_barato(_zombi.receta(_de(i), i * 31 + 5), (2.5 - i) * 1.1 - 0.27, 0.2)
	await _frames(8)
	await _foto("juego_infectados", Vector3(0, 1.25, -8.5), Vector3(0, 0.92, 0), 27)


func _cerca() -> void:
	for i in 3:
		for j in 4:
			var r := _de([1, 2, 4][i])
			if j >= 2:
				r = _zombi.receta(r, i * 31 + 5)
			var rig: Dictionary = _poner(r, (1.5 - j) * 0.5, 0.3) if j % 2 == 0 else _poner_barato(r, (1.5 - j) * 0.5, 0.3)
			rig.raiz.position.y = 1.5 - rig.personaje.cuerpo.art["Cabeza"].y
			rig.raiz.position.z = i * 20.0
	await _frames(8)
	for i in 3:
		await _foto("juego_cerca_%d" % i, Vector3(0, 1.66, -4.0 + i * 20.0), Vector3(0, 1.55, i * 20.0), 16)


## Cada peinado: detallado arriba, barato abajo
func _pelos() -> void:
	var op := ["rapado", "corto", "rulos", "melena", "coleta", "costados"]
	for i in 6:
		var r := _de(i, {"pelo": op[i], "sombrero": "", "color_pelo": "#8d5a34", "color_barba": "#8d5a34", "piel": "#dba178",
			"barba": ["", "barba", "bigote", "chiva", "", "bigote"][i], "cejas": ["finas", "gruesas", "unicejo"][i % 3]})
		for j in 2:
			var rig: Dictionary = _poner(r, (2.5 - i) * 0.42, 0.4) if j == 0 else _poner_barato(r, (2.5 - i) * 0.42, 0.4)
			rig.raiz.position.y = 1.5 - rig.personaje.cuerpo.art["Cabeza"].y
			rig.raiz.position.z = j * 20.0
	await _frames(8)
	for j in 2:
		await _foto("juego_pelos_%d" % j, Vector3(0, 1.68, -4.0 + j * 20.0), Vector3(0, 1.6, j * 20.0), 17)


func _lejos() -> void:
	for d in [4.0, 8.0, 16.0, 32.0, 64.0]:
		for i in 6:
			var r := _poner_barato(_de(i), (2.5 - i) * 0.95, 0.3)
			r.raiz.position.z = d - 4.0
		await _frames(8)
		await _foto("juego_lejos_%d" % int(d), Vector3(0, 1.25, -4.0), Vector3(0, 0.92, d - 4.0), 2.0 * rad_to_deg(atan(1.7 / d)))
		print("a %d m (con zoom): %d triángulos en pantalla" % [d, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		for r in rigs:
			r.raiz.free()
		rigs.clear()


func _medir() -> void:
	for i in 12:
		var r := _de(i)
		var t0 := Time.get_ticks_usec()
		_barato._leer_prendas(r)
		var t1 := Time.get_ticks_usec()
		var m: ArrayMesh = _barato.malla_de(r)
		var t2 := Time.get_ticks_usec()
		var raiz := Node3D.new()
		mundo.add_child(raiz)
		_barato.construir(raiz, r)
		var t3 := Time.get_ticks_usec()
		var s := ""
		var total := 0
		for k in m.get_surface_count():
			var n := m.surface_get_array_index_len(k) / 3
			total += n
			s += " %s %d" % [m.surface_get_name(k), n]
			for l in RenderingServer.mesh_get_surface(m.get_rid(), k).get("lods", []):
				s += "/%d" % ((l["index_data"] as PackedByteArray).size() / 6)
		print("%s: %d triángulos (%s) | leer ropa %.1f ms, malla %.1f ms, construir %.1f ms" % [r.cuerpo, total, s.strip_edges(), (t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0])
	var hilo := _de(2, {"pelo": "corto", "cara": "pera"})
	var t := Time.get_ticks_usec()
	_barato.preparar(hilo)
	print("preparar en hilo: %.1f ms en el principal" % ((Time.get_ticks_usec() - t) / 1000.0))
	while not _barato.esta_lista(hilo):
		await process_frame
	print("lista a los %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0))


func _datos() -> void:
	var rasgos: GDScript = load("res://datos/personajes/rasgos.gd")
	var viejo: GDScript = load("res://datos/personaje.gd")
	var ini: Dictionary = _receta_s.inicial()
	print("ida y vuelta igual: ", _receta_s.a_texto(_receta_s.de_texto(JSON.parse_string(JSON.stringify(ini)))) == ini)
	print("desde vieja: ", _receta_s.desde_vieja(viejo.INICIAL))
	print("numeros: ", rasgos.numeros(ini))
	for x in rasgos.lista(ini):
		print("  ", "+ " if x.bueno else "- ", x.texto)
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 5
	b.seed = 5
	print("azar repetible: ", _receta_s.azar(a) == _receta_s.azar(b))
	await _frames(1)


func _editor() -> void:
	root.gui_disable_input = false
	var e := Control.new()
	e.set_script(load("res://scripts/menus/editor_personaje.gd"))
	root.add_child(e)
	mundo.visible = false
	await _frames(40)
	for p in e.PESTANAS.size():
		e.abrir_pestana(p)
		await create_timer(0.9).timeout
		_guardar("juego_editor_%d" % p)
	e.al_azar()
	await create_timer(3.0).timeout
	_guardar("juego_editor_azar")
	# cuánto tarda cada cambio (la primera vez y al volver)
	for vuelta in 2:
		var peor := 0.0
		for c in [["cuerpo", "gordo"], ["cara", "pera"], ["pelo", "melena"], ["cuerpo", "flaco"], ["pelo", "rulos"], ["barba", "barba"], ["sombrero", "gorra"]]:
			e._poner(c[0], c[1])
			var t := Time.get_ticks_usec()
			if e._rehacer:
				e._armar_muneco()
			peor = maxf(peor, (Time.get_ticks_usec() - t) / 1000.0)
			await _frames(3)
		print("peor cambio, vuelta %d: %.1f ms" % [vuelta, peor])
	for c in ["piel", "ojos", "color_pelo", "color_barba", "color_sombrero"]:
		e._poner(c, "#a3342a")
	print("guardaría: ", JSON.stringify(e.para_guardar()))


func _guardar(nombre: String) -> void:
	root.get_texture().get_image().save_png(carpeta + nombre + ".png")
