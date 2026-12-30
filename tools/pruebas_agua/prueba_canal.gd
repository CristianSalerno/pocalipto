extends SceneTree
## PRUEBA DEL AGUA QUE ENTRA (sin ventana): el canal, la ría, las lagunas y la ciudad partida.
##   godot --headless --path . -s res://tools/pruebas_agua/prueba_canal.gd -- [semilla]
## Al final escribe "TODO BIEN" o los fallos.

var n := 0
var fallos := []


func _initialize() -> void:
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = true
	var a := OS.get_cmdline_user_args()
	ajustes.semilla_pruebas = int(a[0]) if a.size() > 0 else 1234
	ajustes.intro = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _comprobar(cond: bool, que: String) -> void:
	print(("  ok    " if cond else "  FALLO ") + que)
	if not cond:
		fallos.append(que)


func _physics_process(_delta: float) -> bool:
	n += 1
	var mundo := current_scene
	if mundo == null or mundo.get("jugador") == null or n < 40:
		return false
	var mg = mundo.mundo_grande
	var costa = mg.costa
	print("SEMILLA ", mundo.semilla_mapa, " carreteras_x ", mg.carreteras_x, " carreteras_z ", mg.carreteras_z)
	_comprobar(costa.canal != null, "hay canal")
	if costa.canal == null:
		return _fin()
	for b in mundo.modulo("casas").barrios:
		print("  barrio '", b.clave, "' en ", b.position)
	for clave in costa.ciudad:
		var hay := false
		for b in mundo.modulo("casas").barrios:
			if b.clave == clave and Vector2(b.position.x, b.position.z).distance_to(costa.ciudad[clave].position) < 2.0:
				hay = true
		_comprobar(hay, "'%s' está en su orilla (%s)" % [clave, costa.ciudad[clave]])
	var z: float = costa.z_puente_ciudad
	var xc: float = costa.canal.en(z).x
	_comprobar(mundo.agua.en(Vector3(xc, 0.0, z)).x > 1.5, "bajo el puente volado se nada (%.2f)" % mundo.agua.en(Vector3(xc, 0.0, z)).x)
	for d: float in [-60.0, -25.0, -17.0, -8.0, 0.0, 8.0, 17.0, 25.0, 60.0]:
		print("    x%+.0f: suelo %.2f, agua %.2f, pisable %.2f" % [d, mg.relieve.altura(xc + d, z), mundo.agua.en(Vector3(xc + d, 0, z)).x, mg.relieve.pisable(xc + d, z)])
	var vivo := root.get_node("MundoVivo")
	_comprobar(vivo.altura(Vector3(xc - 9.0, 3.8, z)) > 3.0 and vivo.altura(Vector3(xc + 9.0, 3.8, z)) > 3.0, "se anda por las dos mitades")
	_comprobar(vivo.altura(Vector3(xc, 3.8, z)) < 1.0, "en medio falta el tablero")
	for calle in costa.calles_ciudad:
		var alto := -INF
		for p: Vector2 in calle:
			alto = maxf(alto, absf(vivo.altura(Vector3(p.x, 3.8, p.y)) - mg.relieve.altura(p.x, p.y)))
		_comprobar(alto < 0.6, "la calle de %s a %s pisa tierra firme (%.2f)" % [calle[0], calle[-1], alto])
	var piletas := 0
	for i in root.find_children("*", "Node3D", true, false):
		if i.get_script() and String(i.get_script().resource_path).ends_with("/piscina.gd"):
			piletas += 1
			print("  piscina en ", i.global_position)
	_comprobar(piletas >= 6, "hay piscinas en los patios (%d)" % piletas)
	for l in costa.lagunas:
		print("  laguna ", l.c, " radio ", l.radio, " agua ", mundo.agua.en(Vector3(l.c.x - l.radio * 0.5, 0, l.c.y - l.radio * 0.4)).x)
	var isla: Vector2 = costa.lagunas[0].isla
	_comprobar(mg.relieve.altura(isla.x, isla.y) > 0.3, "la isla asoma (%.2f)" % mg.relieve.altura(isla.x, isla.y))
	# los barrios, los lugares y las aldeas, en seco (los del mar pueden mojarse los pies)
	var casas_mojadas := 0
	for e in mundo.modulo("casas").edificios:
		if not e.bajo_tierra and _mojados(mundo, e.rect) > 0:
			casas_mojadas += 1
			print("  casa en el agua: ", e.nombre, " ", e.rect)
	_comprobar(casas_mojadas == 0, "ninguna casa está en el agua (%d)" % casas_mojadas)
	for b in mundo.modulo("casas").barrios:
		if b.clave == "":
			continue  # (casas sueltas: ya se miraron arriba)
		var plano: Dictionary = b.get("plano") if b.get("plano") is Dictionary else {}
		var tam: Vector2 = plano.get("tam", Vector2(60, 60))
		var mojados := _mojados(mundo, Rect2(b.position.x, b.position.z, tam.x, tam.y))
		if mojados > 0:
			print("  '%s' pisa agua en %d de 1600 puntos (mar: %s)" % [b.clave, mojados, plano.get("mar", false)])
		_comprobar(mojados == 0 or plano.get("mar", false), "'%s' está en seco" % b.clave)
	var aldeas = mundo.modulo("aldeas")
	if aldeas:
		for id in aldeas.aldeas:
			var c: Vector3 = aldeas.aldeas[id].global_position
			_comprobar(_mojados(mundo, Rect2(c.x - 30, c.z - 30, 60, 60)) == 0, "la aldea '%s' está en seco" % id)
	return _fin()


func _mojados(mundo: Node, z: Rect2) -> int:
	var cuantos := 0
	for i in 40:
		for j in 40:
			var p := z.position + z.size * Vector2(i, j) / 39.0
			if mundo.mundo_grande.costa.agua(p.x, p.y) > 0.0:
				cuantos += 1
	return cuantos


func _fin() -> bool:
	print("TODO BIEN" if fallos.is_empty() else "FALLOS: %s" % [fallos])
	quit()
	return true
