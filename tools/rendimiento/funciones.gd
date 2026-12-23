extends SceneTree
## PRUEBA DE QUE TODO SIGUE ANDANDO (sin ventana) después de los cambios de rendimiento:
## desmontar un mueble, construir y romper una valla, subir y bajar del coche y de la bici,
## que las paredes bajen cuando tapan, la horda, y guardar y cargar la partida.
## OJO: guarda una partida, así que se lanza con otra carpeta de datos (para no pisar la de verdad):
##   printf '[application]\nconfig/custom_user_dir_name="Pocalipto-Pruebas-Rendimiento"\n' > override.cfg
##   godot --headless --path . -s res://tools/rendimiento/funciones.gd ; rm override.cfg
## Sale con código 1 si algo falla.

var mundo: Node = null
var cuadros := 0
var fase := 1
var fallos: Array[String] = []
var _mueble_casilla := Vector2i(-1, -1)
var _valla: Node3D = null
var _pared: Node3D = null


func _initialize() -> void:
	if not OS.get_user_data_dir().contains("Pruebas"):
		print("FUNCIONES: falta el override.cfg (no se guarda una partida en la carpeta de verdad)")
		quit(1)
		return
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 13
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _comprobar(ok: bool, que: String) -> void:
	print("FUNCIONES: ", "ok    " if ok else "FALLA ", que)
	if not ok:
		fallos.append(que)


func _process(_delta: float) -> bool:
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	cuadros += 1
	if fase == 1:
		_fase_1()
	else:
		_fase_2()
	return false


func _fase_1() -> void:
	var m = mundo
	var j: Node3D = m.jugador
	match cuadros:
		5:
			# Desmontar un mueble fundido por dentro (cama, sofá, estantería...)
			for casilla in m.desmontables:
				var d = m.desmontables[casilla]
				if is_instance_valid(d) and d.get_script() == null:
					_mueble_casilla = casilla
					m.desmontar_mueble(d)
					break
			_comprobar(_mueble_casilla != Vector2i(-1, -1), "hay muebles desmontables")
		8:
			_comprobar(m.mueble_en_casilla(_mueble_casilla) == null, "el mueble desmontado ya no está")
			# Construir una valla al lado del jugador
			var c := Vector2i(floori(j.global_position.x) + 2, floori(j.global_position.z))
			_valla = m.crear_construccion("valla", c, true)
			_comprobar(is_instance_valid(_valla), "construir una valla")
		10:
			if is_instance_valid(_valla):
				_valla.recibir_dano(99999.0)
		40:
			_comprobar(not is_instance_valid(_valla) or _valla.is_queued_for_deletion() or _valla.get("roto") == true, "romper la valla")
			# Coche
			var coche: Node3D = null
			for v in get_nodes_in_group("vehiculos"):
				coche = v
				break
			if coche:
				m.subir_al_coche(coche)
				_comprobar(m.coche_actual == coche, "subir al coche")
		50:
			if m.coche_actual:
				m.bajar_del_coche()
				_comprobar(m.coche_actual == null, "bajar del coche")
			if m.bici:
				m.subir_a_bici(m.bici)
				_comprobar(m.bici_actual != null, "subir a la bici")
		60:
			if m.bici_actual:
				m.bajar_de_bici()
				_comprobar(m.bici_actual == null, "bajar de la bici")
			# Una pared que tape: el jugador justo detrás (al norte) de una pared
			var p: Array = m.paredes[m.paredes.size() / 2]
			_pared = p[0]
			j.global_position = Vector3(p[1], 0, p[2] - 2.0)
			for i in 30:
				m._bajar_paredes_que_tapan(0.05)
			_comprobar(_pared.scale.y < 0.5, "la pared que tapa baja (escala %.2f)" % _pared.scale.y)
			# Horda
			var antes := get_nodes_in_group("enemigos").size()
			m.tope_enemigos = 999
			m.noches_con_horda = 99
			m._lanzar_horda()
			set_meta("antes", antes)
		120:
			var ahora := get_nodes_in_group("enemigos").size()
			_comprobar(ahora > int(get_meta("antes")), "sale la horda (%d → %d infectados)" % [get_meta("antes"), ahora])
			j.global_position = m.refugio
			var r: String = m.guardar_partida()
			print("FUNCIONES: guardar → ", r)
			_comprobar(FileAccess.file_exists(load("res://scripts/partida.gd").RUTA), "guardar la partida")
			root.get_node("Ajustes").cargar_partida = true
			fase = 2
			cuadros = 0
			change_scene_to_file("res://escenas/mundo_3d.tscn")


func _fase_2() -> void:
	if cuadros == 10:
		var m = mundo
		_comprobar(not m.datos_cargados.is_empty(), "cargar la partida")
		_comprobar(_mueble_casilla in m.muebles_desmontados and m.mueble_en_casilla(_mueble_casilla) == null, "el mueble sigue desmontado al cargar")
		print("FUNCIONES: ", "TODO OK" if fallos.is_empty() else "FALLOS: " + str(fallos))
		quit(1 if not fallos.is_empty() else 0)
