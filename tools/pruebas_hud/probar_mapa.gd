extends SceneTree
## PRUEBA SIN VENTANA DEL MAPA DE PAPEL (HUD nuevo): carga una partida nueva, anda un poco
## (destapa celdas), pone notas, abre y cierra el mapa, y comprueba que guardar y cargar
## conserva lo descubierto y las notas (en un archivo aparte: NO toca tu partida guardada).
## Sale con código 1 si algo falla.
##   godot --headless --path . -s res://tools/pruebas_hud/probar_mapa.gd

var mundo: Node = null
var cuadros := 0
var fallos: Array[String] = []
var d: Node
var celdas_al_empezar := 0
var mini: Control
var dibujos := {}  # cuántas veces se dibujó cada capa (para saber que el dibujo corre sin errores)


func _initialize() -> void:
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 12
	ajustes.hud_nuevo = true
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _comprobar(si: bool, que: String) -> void:
	print(("  ok    " if si else "  FALLO ") + que)
	if not si:
		fallos.append(que)


func _process(_delta: float) -> bool:
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	cuadros += 1
	var j: Node3D = mundo.jugador
	if cuadros == 10:
		d = mundo.get_node_or_null("Descubierto")
		_comprobar(d != null, "existe el nodo Descubierto")
		_comprobar(str(mundo.ventana_mapa.get_script().resource_path).ends_with("hud/mapa_papel.gd"), "el mapa es el de papel")
		if d == null:
			quit(1)
			return true
		celdas_al_empezar = d.mascara.count(255)
		print("MAPA: celdas descubiertas al empezar ", celdas_al_empezar)
		_comprobar(d.visto(j.global_position.x, j.global_position.z), "donde estás está descubierto")
		_comprobar(not d.visto(j.global_position.x + 2000.0, j.global_position.z), "a 2 km no está descubierto")
		j.collision_mask = 0
		j.collision_layer = 0
		mini = load("res://scripts/hud/minimapa_papel.gd").new()
		var capa := CanvasLayer.new()
		root.add_child(capa)
		mini.mundo = mundo
		capa.add_child(mini)
		mini.capa.draw.connect(func(): dibujos["minimapa"] = dibujos.get("minimapa", 0) + 1)
	if cuadros > 10 and cuadros < 200:
		j.global_position += Vector3.RIGHT * 2.0  # ~380 m al este
	if cuadros == 230:
		var ahora: int = d.mascara.count(255)
		print("MAPA: celdas descubiertas después de andar ", ahora)
		_comprobar(ahora > celdas_al_empezar + 50, "andando se destapan celdas")
		_comprobar(d.visto(j.global_position.x, j.global_position.z), "lo de ahora está descubierto")
		var sin_terreno := 0
		for i in d.mascara.size():
			if d.mascara[i] != 0 and d.biomas[i] == 0:
				sin_terreno += 1
		print("MAPA: celdas descubiertas sin terreno calculado ", sin_terreno)
		_comprobar(sin_terreno == 0, "todas las celdas descubiertas tienen terreno")
		# Notas
		d.nueva_nota(j.global_position.x + 10.0, j.global_position.z, "peligro", "Zombies here!")
		d.nueva_nota(j.global_position.x - 20.0, j.global_position.z + 5.0, "botin", "Loot?")
		_comprobar(d.notas.size() == 2, "se crean dos notas")
		# Abrir el mapa, poner una nota con la ventanita, mover, hacer zoom, cerrar
		var m: CanvasLayer = mundo.ventana_mapa
		for nombre in ["capa", "capa_notas", "viva", "marco"]:
			m.get(nombre).draw.connect(func(): dibujos[nombre] = dibujos.get(nombre, 0) + 1)
		m.alternar()
		_comprobar(m.abierta and paused, "el mapa se abre y pausa el juego")
	if cuadros == 235:
		var m: CanvasLayer = mundo.ventana_mapa
		m._punto_nueva = m.centro + Vector2(30, 30)
		m._abrir_ventanita(null, Vector2(400, 300))
		m._icono_elegido = "agua"
		m._texto_nota.text = "Clean water"
		m._guardar_nota()
		_comprobar(d.notas.size() == 3 and d.notas[2]["icono"] == "agua" and d.notas[2]["texto"] == "Clean water", "la ventanita crea una nota")
		m._abrir_ventanita(d.notas[2], Vector2(400, 300))
		m._boton_borrar.pressed.emit()
		_comprobar(d.notas.size() == 2, "la ventanita borra una nota")
		m._zoom(3.0, Vector2(100, 100))
		m._zoom(0.2, Vector2(100, 100))
		m.centro += Vector2(500, 0)
	if cuadros == 245:
		var m: CanvasLayer = mundo.ventana_mapa
		print("MAPA: dibujos ", dibujos)
		_comprobar(dibujos.size() == 5, "se dibujan las capas del mapa y del minimapa")
		m.alternar()
		_comprobar(not m.abierta and not paused, "el mapa se cierra")
		_guardar_y_cargar()
	if cuadros == 260:
		print("MAPA: ", "OK" if fallos.is_empty() else "FALLOS " + str(fallos))
		quit(1 if not fallos.is_empty() else 0)
	return false


func _guardar_y_cargar() -> void:
	var datos: Dictionary = d.datos_guardar()
	print("MAPA: tamaño de lo descubierto guardado ", str(datos["descubierto"]).length(), " letras (base64)")
	var cfg := ConfigFile.new()
	cfg.set_value("datos", "mapa_papel", datos)
	var ruta := "user://prueba_mapa_papel.cfg"
	_comprobar(cfg.save(ruta) == OK, "se guarda")
	var leido := ConfigFile.new()
	_comprobar(leido.load(ruta) == OK, "se lee")
	var otro: Node = load("res://scripts/hud/descubierto.gd").new()
	otro.mundo = mundo
	otro.origen = d.origen
	otro.mascara.resize(d.mascara.size())
	otro.biomas.resize(d.biomas.size())
	otro.cargar_datos(leido.get_value("datos", "mapa_papel"))
	_comprobar(otro.mascara == d.mascara, "lo descubierto se carga igual")
	_comprobar(otro.notas.size() == 2 and otro.notas[0]["texto"] == "Zombies here!" and otro.notas[1]["icono"] == "botin", "las notas se cargan igual")
	# Unir con el mapa de otro (a futuro, compartir): lo de los dos queda descubierto
	var vacio: Node = load("res://scripts/hud/descubierto.gd").new()
	vacio.mundo = mundo
	vacio.origen = d.origen
	vacio.mascara.resize(d.mascara.size())
	vacio.biomas.resize(d.biomas.size())
	vacio.mascara[0] = 255
	_comprobar(vacio.unir(datos) and vacio.mascara[0] == 255 and vacio.mascara.count(255) == d.mascara.count(255) + (0 if d.mascara[0] else 1), "unir mapas suma lo de los dos")
	otro.free()
	vacio.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
