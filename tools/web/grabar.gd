extends SceneTree
## VIDEOS Y CAPTURAS PARA LA PÁGINA WEB: abre la partida en una escena preparada y la actúa sola.
## Lo usa tools/web/grabar.sh (ventana invisible: no toma el foco ni el ratón).
##   -- CLIP carpeta_de_fotos
## Graba --write-movie; además guarda PNG sueltos en los fotogramas de FOTOS.

const HORAS := {"tiros": 19.6, "calle": 21.0, "coche": 21.5, "coche_dia": 18.6, "bici": 17.5, "bunker": 12.0, "tormenta": 11.0,
	"barrio": 19.6, "zona": 20.0, "planta": 18.8, "granja": 16.0, "casa": 22.0, "horda": 20.6}
const CLIMAS := {"tormenta": "tormenta", "coche": "tormenta"}
const CALENTAR := 90  # fotogramas antes de empezar a actuar (se recortan del video)

var clip := "tiros"
var fotos := ""
var n := 0
var m: Node = null
var j: Node = null
var enemigos: Array = []
var cosa = null
var origen := Vector3.ZERO


class Ultimo extends Node:
	## Va después del mundo en cada fotograma: así se puede mover la cámara a mano.
	var dueno
	func _process(_d: float) -> void:
		dueno.actuar()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	clip = args[0]
	fotos = args[1]
	seed(7)
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var a = root.get_node("Ajustes")
	a.mapa_aleatorio = false
	a.intro = false
	a.calidad_alta = true
	a.mostrar_fps = false
	a.hora_inicio = int(HORAS[clip])
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	var u := Ultimo.new()
	u.dueno = self
	u.process_priority = 1000
	u.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(u)


func actuar() -> void:
	m = current_scene
	if m == null or m.get("jugador") == null:
		return
	j = m.jugador
	n += 1
	if n == 2:
		preparar()
	if n < 3:
		return
	var a = root.get_node("Ajustes")
	if a.get("_texto_fps"):
		a._texto_fps.visible = false
	m.hud.visible = false
	if root.has_node("VersionVisible"):
		root.get_node("VersionVisible").visible = false
	if m.get("tutorial") and m.tutorial:
		m.tutorial.visible = false
	for x in root.find_children("*", "Control", true, false):
		if x.get_script() and String(x.get_script().resource_path).ends_with("ojo_sigilo.gd"):
			x.visible = false
	m.supervivencia.salud = 100.0
	if n < CALENTAR and enemigos.is_empty():
		for x in get_nodes_in_group("enemigos"):
			x.queue_free()
	call("clip_" + clip, n - CALENTAR)
	if n > CALENTAR and (n - CALENTAR) % 30 == 15:
		_foto("%s_%03d" % [clip, n - CALENTAR])


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [fotos, nombre], 0.95)


func preparar() -> void:
	m.reloj.minutos_por_segundo = 0.0
	m.reloj.minutos = float(HORAS[clip]) * 60.0
	m.clima.poner(CLIMAS.get(clip, "despejado"), 300)
	m.clima.fijo = true
	for g in ["supervivientes", "enemigos"]:
		for x in get_nodes_in_group(g):
			x.queue_free()
	m.vinetas_vistas.append("fabrica")
	for x in ["vertedero", "cisterna", "crater"]:
		m.vinetas_vistas.append("zona_" + x)
	for l in ["gasolinera", "granja", "pueblo"]:
		m.vinetas_vistas.append("lugar_" + l)


# ---------- ayudas ----------

func farola() -> Node3D:
	return cerca("farolas")


func cerca(grupo: String) -> Node3D:
	var mejor: Node3D = null
	for f in get_nodes_in_group(grupo):
		if mejor == null or f.global_position.distance_to(j.global_position) < mejor.global_position.distance_to(j.global_position):
			mejor = f
	return mejor


## La carretera que sale del barrio hacia el este, mirando al barrio (y al sol cuando se pone)
func en_la_ruta(x := 45.0) -> void:
	j.global_position = Vector3(m.tamano_mapa.x + x, 0, m.mundo_grande.carreteras_x[0] + 1.0)
	m.mundo_grande.crear_todo_ya()
	girar(PI / 2)


func ojos() -> void:
	if m.raton_fp:
		m.raton_fp.set_process(false)
		m.raton_fp.set_process_input(false)
	if not m.primera_persona:
		m.cambiar_vista()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func girar(r: float) -> void:
	j.mirando = r
	j.modelo.rotation.y = r


func arma(clave: String) -> void:
	if clave == "pistola":
		m.arsenal.guardar_arma(true)
		if not m.lleva_pistola:
			m.alternar_pistola()
	else:
		m.arsenal.equipar(clave, true)
	if m.disparos.arma.clave != clave:
		m.disparos.poner_arma(clave)
	m.disparos.arma.balas = int(m.disparos.arma.d["cargador"])


func zombi(p: Vector3, rad := false) -> void:
	var e = m.crear_enemigo(p, rad)
	e.set_meta("de_zona", true)
	e.estado = "perseguir"
	enemigos.append(e)


func vivos() -> Array:
	return enemigos.filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion() and e.is_in_group("enemigos"))


## Gira la vista, suave, hacia el zombi más cercano (que esté delante) y devuelve cuánto falta (radianes)
func apuntar(rapidez := 0.16, alto := 1.35) -> float:
	var mejor = null
	for e in vivos():
		if mejor == null or e.global_position.distance_to(j.global_position) < mejor.global_position.distance_to(j.global_position):
			mejor = e
	if mejor == null:
		return 9.0
	var h: Vector3 = mejor.global_position + Vector3.UP * alto - m.camara.global_position
	var quiere := atan2(-h.x, -h.z)
	girar(lerp_angle(j.mirando, quiere, rapidez))
	m.mirada_vertical = lerpf(m.mirada_vertical, atan2(h.y, Vector2(h.x, h.z).length()), rapidez)
	return absf(angle_difference(j.mirando, quiere))


func camara(desde: Vector3, hacia: Vector3, fov := 50.0) -> void:
	m.camara.fov = fov
	m.camara.global_position = desde
	m.camara.look_at(hacia)


# ---------- escenas ----------

## Primera persona, de noche, con el AK y la linterna: vienen por la calle
func clip_tiros(t: int) -> void:
	if n == 3:
		en_la_ruta()
		ojos()
		m.lleva_linterna = true
	if n == 20:
		arma("asalto")
	if t == -30:
		for k in 7:
			zombi(j.global_position + Vector3(-8.0 - k * 1.9, 0, sin(k * 2.3) * 2.2))
	if t > -30:
		var falta := apuntar()
		if t > 25 and falta < 0.05:
			if t % 45 < 26:
				m.disparos.gatillo()
		if m.disparos.arma.balas < 3:
			m.disparos.arma.balas = 30


## La misma calle con la escopeta, más cerca
func clip_horda(t: int) -> void:
	if n == 3:
		var f := farola()
		print("farola ", f.global_position, " jugador ", j.global_position)
		j.global_position = Vector3(f.global_position.x + 7.0, 0, f.global_position.z + 1.5)
		girar(PI / 2)
		ojos()
		m.lleva_linterna = true
	if n == 20:
		arma("doscanos")
	if t == -20:
		for k in 9:
			zombi(j.global_position + Vector3(-5.5 - k * 1.1, 0, sin(k * 1.9) * 2.0))
	if t > -20:
		if apuntar(0.2) < 0.07 and t > 20 and t % 32 == 0:
			m.disparos.gatillo()
			m.disparos.arma.balas = 2


## Desde arriba: caminas con la linterna y te siguen
func clip_calle(t: int) -> void:
	if n == 3:
		var f := farola()
		j.global_position = Vector3(f.global_position.x + 8.0, 0, f.global_position.z + 1.5)
		m.zoom = 0.75
		m.lleva_linterna = true
		girar(PI / 2)
	if t == -30:
		for k in 6:
			zombi(j.global_position + Vector3(5.5 + k * 1.2, 0, sin(k * 2.0) * 1.8))
	if t == 0:
		Input.action_press("mover_izquierda")


func _al_coche() -> void:
	for c in get_nodes_in_group("vehiculos"):
		if c.has_method("puede_arrancar") and c.puede_arrancar() and c.get("modelo") != "tractor":
			if cosa == null or c.global_position.distance_to(j.global_position) < cosa.global_position.distance_to(j.global_position):
				cosa = c
	if cosa:
		m.subir_al_coche(cosa)


## Manejando bajo la lluvia, sentado al volante
func clip_coche(t: int) -> void:
	if n == 3:
		_al_coche()
	if n == 60:
		ojos()
	if t == 0:
		Input.action_press("mover_arriba")


func clip_coche_dia(t: int) -> void:
	if n == 3:
		m.mundo_grande.crear_todo_ya()
		_al_coche()
		m.zoom = 1.0
	if t == 0:
		Input.action_press("mover_arriba")


func clip_bici(t: int) -> void:
	if n == 3:
		var via: float = m.mundo_grande.carreteras_x[0]
		origen = Vector3(m.tamano_mapa.x + 60.0, 0, via + 1.5)
		j.global_position = origen
		m.mundo_grande.crear_todo_ya()
	if n == 30:
		cosa = m.crear_bici(origen, -PI / 2, "bici_web", "ebike")
	if n == 45:
		m.subir_a_bici(cosa)
	if t == -10:
		Input.action_press("mover_derecha")
		Input.action_press("mover_arriba")
	if t == 5:
		Input.action_release("mover_arriba")
	if n > 46:
		var p: Vector3 = cosa.global_position
		camara(p + Vector3(4.6 - t * 0.012, 1.5, 3.6), p + Vector3(0, 0.95, 0), 48)


## Modo de construcción: el plano en azul y, de golpe, el búnker
func clip_bunker(t: int) -> void:
	if n == 3:
		m.mochila.infinito = true
		j.global_position = Vector3(44.5, 0, 6.5)
		m.construccion.alternar_libre()
		var ml = m.construccion.modo_libre
		var base := Vector2i(52, 9)
		var its = ml._items_plano(1, base)
		var k := 0
		while ml._problema_plano(its) != "" and k < 30:
			base += Vector2i(1, 1)
			its = ml._items_plano(1, base)
			k += 1
		ml._anadir(its)
		origen = Vector3(base.x, 0, base.y)
		ml.foco = origen + Vector3(1.5, 0, 2)
		m.zoom = 0.6
	if t == 45:
		m.construccion.modo_libre.construir_todo()
		for c in get_nodes_in_group("construcciones"):
			if c.pieza == "escotilla":
				c.usar(m)
		m.construccion.modo_libre.foco = origen + Vector3(1.5, -12, 2)


## De día, con tormenta y el cerrojo
func clip_tormenta(t: int) -> void:
	if n == 3:
		en_la_ruta(60.0)
		ojos()
	if n == 20:
		arma("cerrojo")
	if t == -20:
		for k in 5:
			zombi(j.global_position + Vector3(-11 - k * 2.0, 0, sin(k * 2.3) * 1.8))
	if t > -20:
		if apuntar(0.12) < 0.04 and t > 20:
			m.disparos.gatillo()


## Atardecer: la cámara baja por la calle del barrio, con vecinos infectados
func clip_barrio(t: int) -> void:
	if n == 3:
		var f := farola()
		origen = Vector3(f.global_position.x, 0, f.global_position.z + 1.5)
		j.global_position = origen + Vector3(4, 0, 0)
		girar(PI / 2)
	if t == -30:
		for k in 6:
			zombi(origen + Vector3(-6 - k * 1.6, 0, sin(k * 2.6) * 1.9))
	if t > -40:
		var k := t / 180.0
		camara(origen + Vector3(9.5 - k * 2.5, 1.5 + k * 0.6, 2.4), origen + Vector3(-6, 1.7, 0), 52)


## El vertedero radiactivo con mutantes
func clip_zona(t: int) -> void:
	if n == 3:
		for x in get_nodes_in_group("zonas_radiactivas"):
			if x.tipo == "vertedero":
				cosa = x
		j.global_position = cosa.global_position + Vector3(0, 0, 45)
		m.mundo_grande.crear_todo_ya()
	if t == -40:
		for k in 4:
			zombi(cosa.global_position + Vector3(-4 + k * 3, 0, -2 + k), true)
	if t > -50:
		var a := 0.6 + t / 90.0 * 0.35
		var c: Vector3 = cosa.global_position
		camara(c + Vector3(cos(a) * 12, 3.0, sin(a) * 12), c + Vector3(0, 1.0, 0), 52)


func clip_planta(t: int) -> void:
	if n == 3:
		cosa = m.modulo("planta")
		print("planta: ", cosa, " ", cosa.get("centro") if cosa else null)


func clip_granja(t: int) -> void:
	if n == 3:
		for l in get_nodes_in_group("lugares"):
			print("lugar ", l.name, " ", l.get("tipo"), " ", l.global_position)


## Dentro de una casa, de noche, con la lámpara
func clip_casa(t: int) -> void:
	if n == 3:
		for l in get_nodes_in_group("luces"):
			if l.get("casillas") == null or l.casillas.size() < 9:
				continue
			if cosa == null or l.global_position.distance_to(j.global_position) < cosa.global_position.distance_to(j.global_position):
				cosa = l
		if not cosa.encendida:
			cosa.alternar()
		var lejos := Vector2i.ZERO
		var d := -1.0
		for c in cosa.casillas:
			var q := Vector2(c.x + 0.5 - cosa.pos_lampara.x, c.y + 0.5 - cosa.pos_lampara.z).length()
			if q > d:
				d = q
				lejos = c
		j.global_position = Vector3(lejos.x + 0.5, j.global_position.y, lejos.y + 0.5)
		var h: Vector3 = cosa.pos_lampara - j.global_position
		girar(atan2(-h.x, -h.z))
		ojos()
		m.mirada_vertical = -0.1
	if t > 0:
		girar(j.mirando + sin(t / 60.0) * 0.003)
