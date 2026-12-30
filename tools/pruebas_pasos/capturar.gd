extends SceneTree
## Prueba de los pasos (scripts/3d/zancada.gd): Guido anda de izquierda a derecha delante de una
## cámara quieta, de costado. Mide cuánto PATINA el pie que está en el suelo (cm por paso: 0 = perfecto)
## y guarda una foto cada pocos fotogramas para montar la comparación antes / después.
##   tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 60 -s res://tools/pruebas_pasos/capturar.gd -- CARPETA andar|correr|agachado nuevo|viejo [hd|caricatura] [altura] [fotos|sinfotos] [normal|delgado|fuerte] [suave|brusco] [rigido] [frente]
##   (rigido = sin el andar natural, para comparar; frente = la cámara le mira de cara)
## Sin ventana (solo los números): godot --headless --path . --fixed-fps 60 -s res://tools/pruebas_pasos/capturar.gd -- CARPETA andar nuevo hd 1.0 sinfotos

var carpeta := "/tmp/pasos"
var forma := "andar"
var nuevo := true
var hd := true
var altura := 1.0
var fotos := true
var complexion := "normal"
var suave := true
var natural := true  # "rigido": sin el andar natural (para comparar)
var frente := false  # "frente": la cámara mira a Guido de cara, no de costado
var _cabeza_min := INF  # cuánto sube y baja la cabeza al andar
var _cabeza_max := -INF
var n := 0
var mundo: Node = null
var j: Node = null
var inicio := Vector3.ZERO
var foto := 0
var _pie_antes := [Vector3.ZERO, Vector3.ZERO]
var _patina := 0.0  # metros que se movió el pie más bajo mientras pisaba
var _camino := 0.0  # metros que avanzó el cuerpo
var _alto_pie := 0.0  # altura media del pie que pisa (0 = en el suelo)
var _cuentas := 0
var _ciclo0 := 0.0
var _fase0 := 0.0

const EMPIEZA := 40  # fotogramas para que se acomode todo
const MIDE := 150  # fotogramas midiendo (2,5 s)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1: carpeta = args[0]
	if args.size() >= 2: forma = args[1]
	if args.size() >= 3: nuevo = args[2] != "viejo"
	if args.size() >= 4: hd = args[3] != "caricatura"
	if args.size() >= 5: altura = float(args[4])
	if args.size() >= 6: fotos = args[5] != "sinfotos"
	if args.size() >= 7: complexion = args[6]
	if args.size() >= 8: suave = args[7] != "brusco"  # "brusco": sin el andar suave (para comparar)
	natural = not "rigido" in args
	frente = "frente" in args
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 13
	ajustes.ahorro["precalentar"] = false  # (carga 40 s antes)
	ajustes.guido_hd = hd
	ajustes.personaje = {"altura": altura, "complexion": complexion}  # (solo en memoria: no se guarda)
	var fisica = root.get_node("Fisica")
	fisica.poner("pasos", nuevo)
	fisica.poner("andar_suave", suave)
	fisica.poner("andar_natural", natural)
	fisica.poner("suavizado", false)
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_delta: float) -> bool:
	n += 1
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	j = mundo.jugador
	if n == 3:
		mundo.reloj.minutos_por_segundo = 0.0
		mundo.reloj.minutos = 13 * 60
		for capa in mundo.find_children("*", "CanvasLayer", true, false):
			capa.visible = false
		j.global_position = _sitio_libre(j.global_position)
		j.suelo_y = j.global_position.y
		inicio = j.global_position
		if j.supervivencia:
			j.supervivencia.energia = 100.0
		for z in mundo.get_tree().get_nodes_in_group("enemigos"):
			z.queue_free()
	if n < 5:
		return false
	# Anda hacia la derecha (+X); la cámara mira de costado desde +Z
	Input.action_press("mover_derecha")
	if forma == "correr":
		Input.action_press("correr")
	if forma == "agachado":
		Input.action_press("agacharse")
	if j.supervivencia:
		j.supervivencia.energia = 100.0
	var cam: Camera3D = mundo.camara
	if n == 5:
		mundo.set_process(false)
		if mundo.get("mat_silueta"):  # (con el mundo parado la silueta no sabe dónde está Guido y se le dibuja encima)
			mundo.mat_silueta.set_shader_parameter("activa", 0.0)
	cam.fov = 40.0
	var mira := Vector3(j.global_position.x if n < EMPIEZA else inicio.x + _x_camara(), j.global_position.y + 0.7, inicio.z)
	cam.global_position = mira + Vector3(0, 0.15, 4.2)
	if frente:
		mira = j.global_position + Vector3(0, 0.9, 0)
		cam.global_position = mira + Vector3(3.6, 0.1, 0)
	cam.look_at(mira, Vector3.UP)
	_medir()
	if n >= EMPIEZA and j.get("cabeza"):
		_cabeza_min = minf(_cabeza_min, j.cabeza.global_position.y)
		_cabeza_max = maxf(_cabeza_max, j.cabeza.global_position.y)
	if fotos and n >= EMPIEZA and n < EMPIEZA + MIDE and (n - EMPIEZA) % 3 == 0:
		RenderingServer.frame_post_draw.connect(_guardar.bind(foto), CONNECT_ONE_SHOT)
		foto += 1
	if n == EMPIEZA + MIDE:
		var pasos: float = (j.fase_paso - _fase0) / PI  # (fase_paso: medio giro por paso, en lo nuevo y en lo viejo)
		print("RESULTADO forma=%s %s %s altura=%.2f velocidad=%.2f m/s  patina=%.1f cm por paso  pie_que_pisa_a=%.1f cm del suelo  pasos/s=%.2f  cabeza_sube_y_baja=%.1f cm" % [
			forma, "nuevo" if nuevo else "viejo", "hd" if hd else "caricatura", altura,
			_camino / (MIDE / 60.0), _patina / maxf(pasos, 1.0) * 100.0, _alto_pie / maxf(_cuentas, 1) * 100.0, pasos / (MIDE / 60.0), (_cabeza_max - _cabeza_min) * 100.0])
		quit()
	return false


## La cámara va siguiendo a saltos (cada 1,2 m) para que se vea el pie quieto respecto al suelo.
func _x_camara() -> float:
	return floorf((j.global_position.x - inicio.x) / 1.2) * 1.2 + 0.6


## Suela de cada pie (punto bajo la rodilla, a la altura del suelo en reposo).
func _pies() -> Array:
	var r := []
	for rd in [j.rodilla_izq, j.rodilla_der]:
		var largo: float = 0.95 + j.muslo_izq.position.y + (j.muslo_izq.scale * rd.position).y
		r.append(rd.global_transform * Vector3(0, -largo, 0))
	return r


func _medir() -> void:
	var p := _pies()
	if n == EMPIEZA:
		_fase0 = j.fase_paso
	if n > EMPIEZA and n <= EMPIEZA + MIDE:
		var bajo := 0 if p[0].y < p[1].y else 1
		var suelo: float = j.global_position.y
		var mov: Vector3 = p[bajo] - _pie_antes[bajo]
		mov.y = 0.0
		# Solo cuenta si ese pie está en el suelo (corriendo hay momentos con los dos en el aire)
		if p[bajo].y - suelo < 0.012 or not nuevo:  # (el viejo nunca llega al suelo: cuenta siempre)
			_patina += mov.length()
		_alto_pie += p[bajo].y - suelo
		_cuentas += 1
		_camino += Vector2(j.get_real_velocity().x, j.get_real_velocity().z).length() / 60.0
	_pie_antes = p


func _sitio_libre(desde: Vector3) -> Vector3:
	for r in range(0, 80, 3):
		for i in 16:
			var a := TAU * i / 16.0
			var p := desde + Vector3(cos(a), 0, sin(a)) * r
			var q := PhysicsShapeQueryParameters3D.new()
			var caja := BoxShape3D.new()
			caja.size = Vector3(16, 2.6, 7)  # pasillo libre de 16 m hacia la derecha (y hasta la cámara)
			q.shape = caja
			q.collision_mask = 0xFFFFFFFF
			q.transform = Transform3D(Basis(), p + Vector3(7, 1.5, 2.2))
			q.exclude = [mundo.jugador.get_rid()]
			if mundo.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				return p
	return desde


func _guardar(i: int) -> void:
	DirAccess.make_dir_recursive_absolute(carpeta)
	root.get_texture().get_image().save_png("%s/%03d.png" % [carpeta, i])
