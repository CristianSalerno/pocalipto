extends SceneTree
## PRUEBA (sin ventana) de las pistas de teclas dentro de una partida: arranca el mundo, sube a un
## coche, cambia de vista, saca la pistola y la pala, entra en el modo construcción y se baja.
## Con el HUD nuevo comprueba que hud.pistas recibe pistas; con el viejo, solo que no hay errores.
##   godot --headless --path . --fixed-fps 60 -s res://tools/pruebas_hud/probar_partida.gd
## Para ver los errores de script: busca "SCRIPT ERROR" en la salida.

var mundo: Node = null
var cuadro := 0
var vistas := {}  # qué textos de pistas han salido
const ARCHIVO_PISTAS := "user://pistas.cfg"  # lo aprendido: se guarda antes y se deja como estaba
var _guardado := PackedByteArray()
var _habia := false


func _initialize() -> void:
	_habia = FileAccess.file_exists(ARCHIVO_PISTAS)
	if _habia:
		_guardado = FileAccess.get_file_as_bytes(ARCHIVO_PISTAS)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 12
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_delta: float) -> bool:
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	cuadro += 1
	var pistas = mundo.hud.get("pistas")
	if pistas:
		for p in pistas._declarada:
			vistas[p.get("texto", "")] = true
	match cuadro:
		30:
			var coches := get_nodes_in_group("vehiculos")
			if not coches.is_empty():
				mundo.subir_al_coche(coches[0])
		90:
			mundo.cambiar_vista()
		150:
			mundo.cambiar_vista()
			if mundo.coche_actual:
				mundo.bajar_del_coche()
		200:
			mundo.alternar_pistola()
		260:
			mundo.alternar_pala()
		320:
			mundo.construccion.entrar()
		400:
			mundo.construccion.salir()
		460:
			print("PRUEBA PARTIDA: HUD ", "nuevo (con pistas)" if pistas else "viejo (sin pistas)")
			if pistas:
				print("PRUEBA PARTIDA: pistas que salieron: ", vistas.keys())
				# Las pistas de cada tipo de cosa usable que hay en el mundo (una de cada script)
				var por_tipo := {}
				for cosa in get_nodes_in_group("interactuables"):
					var guion: String = cosa.get_script().resource_path.get_file() if cosa.get_script() else "?"
					if por_tipo.has(guion):
						continue
					por_tipo[guion] = mundo._pistas_de_cosa(cosa)
					for p in por_tipo[guion]:
						if String(p.get("texto", "")) == "":
							print("PRUEBA PARTIDA: FALLO pista sin texto en ", guion)
				for g in por_tipo:
					print("PRUEBA PARTIDA:   ", g, " → ", por_tipo[g])
			DirAccess.remove_absolute(ARCHIVO_PISTAS)
			if _habia:
				FileAccess.open(ARCHIVO_PISTAS, FileAccess.WRITE).store_buffer(_guardado)
			quit(0)
	return false
