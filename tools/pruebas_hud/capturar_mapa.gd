extends SceneTree
## FOTOS DEL MAPA DE PAPEL (HUD nuevo). Necesita ventana (para dibujar); usa el lanzador quieto:
##   tools/rendimiento/godot_quieto.sh --path . -s res://tools/pruebas_hud/capturar_mapa.gd -- /tmp/mapa_papel
## Anda un recorrido (destapa el mapa), pone unas notas y guarda en la carpeta:
##   minimapa.png      el juego con el minimapa de papel (arriba a la derecha)
##   mapa_cerca.png    el mapa abierto, cerca (el barrio)
##   mapa_medio.png    el mapa abierto, más lejos (lo recorrido y el negro de alrededor)
##   mapa_lejos.png    todo el mundo
##   mapa_nota.png     la ventanita para escribir una nota
## No toca la partida guardada.

var carpeta := "/tmp/mapa_papel"
var n := 0
var mundo: Node = null
var recorrido: Array[Vector3] = []
var paso := 0
var inicio := Vector3.ZERO


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		carpeta = args[0]
	DirAccess.make_dir_recursive_absolute(carpeta)
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 13
	ajustes.hud_nuevo = true
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_delta: float) -> bool:
	n += 1
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	var j: Node3D = mundo.jugador
	if n == 5:
		mundo.reloj.minutos_por_segundo = 0.0
		for clave in ["fabrica"]:  # (que la viñeta de la fábrica no tape las fotos)
			if not clave in mundo.vinetas_vistas:
				mundo.vinetas_vistas.append(clave)
		mundo.tutorial_paso = 99
		j.collision_mask = 0
		j.collision_layer = 0
		inicio = j.global_position
		# Un paseo: al este por la carretera, un rodeo al norte y vuelta (unos 1,5 km)
		var puntos := [Vector3(0, 0, 0), Vector3(450, 0, 0), Vector3(450, 0, -350), Vector3(150, 0, -500), Vector3(-200, 0, -300), Vector3(-150, 0, 40)]
		for i in range(1, puntos.size()):
			var a: Vector3 = inicio + puntos[i - 1]
			var b: Vector3 = inicio + puntos[i]
			var trozos := int(a.distance_to(b) / 6.0)
			for k in trozos:
				recorrido.append(a.lerp(b, float(k) / trozos))
	if n > 5 and paso < recorrido.size():
		j.global_position = recorrido[paso] + Vector3(0, 0.2, 0)
		var d: Node = mundo.get_node_or_null("Descubierto")
		if d:
			d.destapar(j.global_position, d.radio_vista())  # (sin esperar al cuarto de segundo)
		paso += 1
		return false
	if n > 5 and paso >= recorrido.size() and not has_meta("fin_paseo"):
		set_meta("fin_paseo", n)
		print("paseo hecho en el cuadro ", n)
		j.global_position = inicio + Vector3(200, 0.2, -10)
		var d: Node = mundo.get_node("Descubierto")
		d.nueva_nota(inicio.x + 450, inicio.z - 350, "peligro", "Horde sleeps here")
		d.nueva_nota(inicio.x + 150, inicio.z - 500, "botin", "Crates in the barn?")
		d.nueva_nota(inicio.x - 200, inicio.z - 300, "agua", "Clean pond")
		d.nueva_nota(inicio.x + 230, inicio.z + 5, "coche", "")
		d.nueva_nota(inicio.x + 60, inicio.z - 60, "cruz", "")
	if not has_meta("fin_paseo"):
		return false
	var t: int = n - int(get_meta("fin_paseo"))
	var m: CanvasLayer = mundo.ventana_mapa
	match t:
		120:
			_foto("minimapa")
		125:
			m.alternar()
			m.mpp = 0.35
			m.centro = Vector2(inicio.x, inicio.z - 20)
			m._rehacer_capas()
		150:
			_foto("mapa_cerca")
		155:
			m.mpp = 1.4
			m.centro = Vector2(inicio.x + 120, inicio.z - 200)
			m._rehacer_capas()
		180:
			_foto("mapa_medio")
		185:
			m.mpp = 9.0
			m.centro = Vector2(inicio.x, inicio.z)
			m._rehacer_capas()
		210:
			_foto("mapa_lejos")
		215:
			m.mpp = 1.0
			m.centro = Vector2(inicio.x + 200, inicio.z - 200)
			m._rehacer_capas()
			m._punto_nueva = m.centro
			m._abrir_ventanita(null, m.raiz.size / 2.0)
			m._icono_elegido = "comida"
			m._texto_nota.text = "Canned food in the shop"
		240:
			_foto("mapa_nota")
		250:
			print("FOTOS en ", carpeta)
			quit(0)
	return false


func _foto(nombre: String) -> void:
	RenderingServer.frame_post_draw.connect(func():
		root.get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])
		print("foto ", nombre), CONNECT_ONE_SHOT)
