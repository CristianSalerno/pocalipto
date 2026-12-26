extends SceneTree
## Una copia del juego manejada desde fuera, para probar el online (la abre piloto.py, sin ventana).
##   godot --headless --path . -s res://tools/pruebas_online/copia.gd -- <rol> <carpeta>
## rol "host" crea la partida; cualquier otro nombre entra como invitado (127.0.0.1, puerto POCALIPTO_PUERTO).
## Lee órdenes de <carpeta>/<rol>.in (el cuerpo de una función de GDScript con m = el mundo, red y arbol) y deja
## lo que devuelve en <carpeta>/<rol>.out como JSON.

var rol := "host"
var carpeta := ""
var n := 0
var listo := false
var _intento := 0.0
var _conectando := false
var _turno := -1


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	rol = args[0]
	carpeta = args[1]
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	Engine.max_fps = 60
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 12
	ajustes.personaje = {"nombre": rol.capitalize()}


func _process(delta: float) -> bool:
	n += 1
	var red = root.get_node("Red")
	if rol == "host" and n == 2:
		var error: String = red.crear()
		if error != "":
			print("NO SE PUDO CREAR: ", error)
			quit(1)
			return false
		change_scene_to_file("res://escenas/mundo_3d.tscn")
	elif rol != "host" and (current_scene == null or not current_scene.has_method("cambiar_movil")):
		_intento -= delta
		if n > 2 and not _conectando and _intento <= 0.0:
			_intento = 2.0
			_conectando = true
			red.fallo.connect(func(_m): _conectando = false, CONNECT_ONE_SHOT)
			red.conectado.connect(func(): change_scene_to_file("res://escenas/mundo_3d.tscn"), CONNECT_ONE_SHOT)
			if red.unirse(red.codigo_de("127.0.0.1", int(OS.get_environment("POCALIPTO_PUERTO")))) != "":
				_conectando = false
	if not listo:
		var m = current_scene
		if m and m.get("jugador") != null and m.get("depuracion") != null and red.mundo == m:
			m.depuracion.inmortal = true
			listo = true
			_dejar(0, "listo")
		return false
	_orden()
	return false


func _orden() -> void:
	var f := FileAccess.open(carpeta + "/" + rol + ".in", FileAccess.READ)
	if f == null:
		return
	var linea := f.get_line()
	if not linea.is_valid_int() or int(linea) == _turno:
		return
	var cuerpo := f.get_as_text().split("\n", true, 1)[1]
	_turno = int(linea)
	var este := _turno
	var s := GDScript.new()
	s.source_code = "extends RefCounted\nfunc f(m, red, arbol):\n\t" + cuerpo.replace("\n", "\n\t") + "\n"
	if s.reload() != OK:
		_dejar(este, "ERROR: no compila")
		return
	_dejar(este, await s.new().f(current_scene, root.get_node("Red"), self))


func _dejar(turno: int, que) -> void:
	var f := FileAccess.open(carpeta + "/" + rol + ".tmp", FileAccess.WRITE)
	f.store_string(JSON.stringify([turno, que]))
	f.close()
	DirAccess.rename_absolute(carpeta + "/" + rol + ".tmp", carpeta + "/" + rol + ".out")
