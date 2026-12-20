extends SceneTree
## PRUEBA DE HUMO (sin ventana): carga la partida, corre unos segundos, cruza parcelas de campo a
## toda velocidad, lanza la horda y cuenta las piezas de un infectado. Sirve para cazar errores
## rápido después de tocar el rendimiento. Sale con código 1 si algo falla.
##   godot --headless --path . -s res://tools/rendimiento/humo.gd

var mundo: Node = null
var cuadros := 0
var fallos: Array[String] = []


func _initialize() -> void:
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 23
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(delta: float) -> bool:
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	cuadros += 1
	var j: Node3D = mundo.jugador
	if cuadros == 5:
		j.collision_mask = 0
		j.collision_layer = 0
		mundo.tope_enemigos = 999
		mundo.noches_con_horda = 99
		mundo._lanzar_horda()
	if cuadros > 5 and cuadros < 400:
		j.global_position += Vector3.RIGHT * 40.0 * 0.016
	if cuadros == 420:
		_revisar()
		quit(1 if not fallos.is_empty() else 0)
	return false


func _revisar() -> void:
	var enemigos := get_nodes_in_group("enemigos")
	print("HUMO: infectados ", enemigos.size(), " · pendientes en el Reparto ", root.get_node("Reparto").pendientes)
	var piezas_max := 0
	var piezas_min := 9999
	for e in enemigos:
		var n: int = e.find_children("*", "MeshInstance3D", true, false).size()
		piezas_max = maxi(piezas_max, n)
		piezas_min = mini(piezas_min, n)
	print("HUMO: piezas por infectado entre ", piezas_min, " y ", piezas_max)
	var mg = mundo.get("mundo_grande")
	if mg:
		var vacias := 0
		for c in mg.parcelas:
			if mg.parcelas[c] == null:
				vacias += 1
		print("HUMO: parcelas ", mg.parcelas.size(), " (aún encargadas: ", vacias, ") · choques ", mg.con_fisica.size())
	if enemigos.is_empty():
		fallos.append("no hay infectados")
	print("HUMO: ", "OK" if fallos.is_empty() else "FALLOS " + str(fallos))
