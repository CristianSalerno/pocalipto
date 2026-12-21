extends SceneTree
## PRUEBA (sin ventana) de las pistas de teclas del HUD nuevo (scripts/hud/pistas_teclas.gd).
## Crea el nodo solo, le pone listas, comprueba las teclas que dibuja, las lecciones y que no
## cree nodos. Sale con código 1 si algo falla.
##   godot --headless --path . -s res://tools/pruebas_hud/probar_pistas.gd
## (Usa un archivo de lecciones aparte en user:// y lo borra al terminar: no toca el tuyo.)

## (Se carga en _initialize, no con preload: el script usa el autoload Ajustes, que aún no existe al compilar esto.)
var Pistas: GDScript

var pistas: Control
var cuadro := 0
var fallos: Array[String] = []
var _guardado := PackedByteArray()


func _initialize() -> void:
	Pistas = load("res://scripts/hud/pistas_teclas.gd")
	# Las acciones de la partida (en el juego las crea mundo_3d.gd al empezar)
	var acciones := {"interactuar": KEY_E, "vista": KEY_V, "rodar": KEY_SPACE, "reparar": KEY_R,
		"mover_arriba": KEY_W, "mover_abajo": KEY_S, "mover_izquierda": KEY_A, "mover_derecha": KEY_D,
		"disparar": KEY_K, "construir": KEY_B, "agacharse": KEY_CTRL}
	for a in acciones:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
		var e := InputEventKey.new()
		e.physical_keycode = acciones[a]
		InputMap.action_add_event(a, e)
	# Que la prueba no borre lo aprendido de verdad
	if FileAccess.file_exists(Pistas.ARCHIVO):
		_guardado = FileAccess.get_file_as_bytes(Pistas.ARCHIVO)
		DirAccess.remove_absolute(Pistas.ARCHIVO)
	pistas = Control.new()
	pistas.set_script(Pistas)
	root.add_child(pistas)


func _process(delta: float) -> bool:
	cuadro += 1
	if cuadro > 2000 or Pistas == null or not Pistas.can_instantiate():
		print("PISTAS: FALLOS (no carga o se colgó)")
		quit(1)
		return true
	match cuadro:
		2:
			_igual(Pistas.tecla_de("interactuar"), "E", "tecla de interactuar")
			_igual(Pistas.tecla_de("rodar"), "Space", "tecla de rodar")
			_igual(Pistas.tecla_de("@mover"), "WASD", "tecla compuesta de moverse")
			_igual(Pistas.tecla_de("@acelerar"), "W/S", "tecla compuesta de acelerar")
			_igual(Pistas.tecla_de("agacharse"), "Ctrl", "nombre corto de Control")
			var d: Dictionary = Pistas.desde_frase("interactuar", "chop tree (takes 5 s and makes noise · gives 5 wood)")
			_igual(d.texto, "Chop tree", "verbo partido")
			_igual(d.detalle, "takes 5 s and makes noise · gives 5 wood", "detalle partido")
			d = Pistas.desde_frase("interactuar", "get in the car  ·  BROKEN: flat tyre (R: fix with 1 scrap)")
			_igual(d.texto, "Get in the car", "verbo con ·")
			# Con el mando: los botones (Ajustes añade los del mando al arrancar, scripts/mando.gd)
			var ajustes = root.get_node("Ajustes")
			ajustes.usando_mando = true
			_igual(Pistas.tecla_de("interactuar"), "cruz", "mando: interactuar")
			_igual(Pistas.tecla_de("disparar"), "R2", "mando: disparar")
			_igual(Pistas.tecla_de("@mover"), "L-stick", "mando: moverse")
			_igual(Pistas.tecla_de("vista"), "R3", "mando: vista")
			ajustes.usando_mando = false
		3, 4, 5, 6, 7, 8, 9, 10:
			pistas.poner([
				{"accion": "interactuar", "texto": "Open door"},
				{"accion": "reparar", "texto": "Fix", "detalle": "1 scrap, 2 rag"},
				{"accion": "@acelerar", "texto": "Drive", "aprender": "prueba_conducir"},
				{"accion": "vista", "texto": "View"},
				{"accion": "rodar", "texto": "Jump fence"},
			])
		11:
			_igual(pistas._items.size(), 4, "como mucho 4 pistas")
			_igual(pistas.get_child_count(), 0, "sin nodos hijos")
		12:
			pass  # nadie llama a poner(): se tienen que ir
		40:
			_igual(pistas._items.size(), 0, "se van solas si nadie las pide")
	# Lección: la pedimos durante 9 s seguidos → se acaba y cuenta una vez
	if cuadro >= 50 and cuadro < 50 + 9 * 60:
		pistas.poner([{"accion": "@girar", "texto": "Steer", "aprender": "prueba_girar"}])
	if cuadro == 50 + 9 * 60:
		_igual(pistas._veces.get("prueba_girar", 0), 1, "la lección cuenta una vez")
		_igual(pistas._items.filter(func(it): return it.meta > 0.0).size(), 0, "la lección se esconde al acabar")
	if cuadro == 50 + 9 * 60 + 5:
		pistas.olvidar_lecciones()
		DirAccess.remove_absolute(Pistas.ARCHIVO)
		if not _guardado.is_empty():
			var f := FileAccess.open(Pistas.ARCHIVO, FileAccess.WRITE)
			f.store_buffer(_guardado)
		print("PISTAS: ", "OK" if fallos.is_empty() else "FALLOS " + str(fallos))
		quit(1 if not fallos.is_empty() else 0)
	return false


func _igual(a, b, que: String) -> void:
	if a != b:
		fallos.append("%s: %s (esperaba %s)" % [que, str(a), str(b)])
