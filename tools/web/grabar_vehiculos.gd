extends SceneTree
## VIDEO DE LOS VEHÍCULOS PARA LA PÁGINA: una toma por vez, actuada sola, con la cámara puesta a mano.
## La ventana es invisible (godot_quieto.sh) y nunca se usa la primera persona. Los primeros CALENTAR fotogramas se recortan.
##   QUIETO_MAX=500 tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 --resolution 1920x1080 \
##     -s res://tools/web/grabar_vehiculos.gd -- bus CARPETA_FOTOS CARPETA_CUADROS
## En CARPETA_FOTOS deja una foto limpia en los fotogramas de FOTOS. En CARPETA_CUADROS, todos los cuadros de la
## toma en 1920x1080 (--write-movie sale siempre en 1280x720, el tamaño del proyecto), y se cierra sola.

const HORAS := {"moto": 16.5, "auto": 9.0, "bus": 9.0, "lancha": 10.0, "cisne": 10.0, "salchicha": 9.0, "inodoro": 16.0}
const EN_PATIO := ["patio", "capo", "baul"]
const CALENTAR := 90
## Fotogramas (contados después de CALENTAR) en los que se saca foto
const FOTOS := {"patio": [30, 75, 120, 160], "capo": [68, 75, 85, 95, 150, 190], "baul": [40, 90, 150],
	"moto": [40, 100], "auto": [40, 100], "bus": [40, 100], "lancha": [40, 100], "cisne": [40, 100],
	"salchicha": [40, 100], "inodoro": [40, 100]}

## Largo de cada toma en fotogramas
const CUADROS := {"capo": 240, "patio": 190, "baul": 200, "auto": 190, "moto": 190, "bus": 150, "lancha": 150, "cisne": 150}

var clip := ""
var fotos := ""
var cuadros := ""
var n := 0
var m: Node = null
var j: Node = null
var cosa: Node3D = null
var origen := Vector3.ZERO


class Ultimo extends Node:
	## Va después del mundo en cada fotograma: así se puede mover la cámara a mano.
	var dueno
	func _process(_d: float) -> void:
		dueno.actuar()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	clip = args[0]
	fotos = args[1] if args.size() > 1 else ""
	cuadros = args[2] if args.size() > 2 else ""
	seed(11)
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var a = root.get_node("Ajustes")
	a.mapa_aleatorio = false
	a.semilla_pruebas = 11  # la misma partida cada vez: así la prueba y la toma final son iguales
	a.intro = false
	a.calidad_alta = true
	a.mostrar_fps = false
	a.hora_inicio = int(HORAS.get(clip, 10.0))
	a.patio_vehiculos = clip in EN_PATIO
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
	limpiar()
	var t := n - CALENTAR
	if t == 0:
		print("cero en el segundo %.2f" % (Engine.get_frames_drawn() / 30.0))  # desde acá sirve la toma
	call("clip_" + clip, t)
	if fotos != "" and t in FOTOS[clip]:
		_foto("%s/%s_%03d.jpg" % [fotos, clip, t])
	if cuadros != "" and t >= 0:
		if t > CUADROS.get(clip, 170):
			quit()
			return
		_foto("%s/%04d.jpg" % [cuadros, t])
		_caja(t)


## Anota entre qué columnas de la imagen se ve el vehículo: sirve para que el recorte vertical lo siga
func _caja(t: int) -> void:
	if cosa == null:
		return
	var x0 := INF
	var x1 := -INF
	for e in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
		var p: Vector3 = cosa.to_global(Vector3(e.x * 0.8, 0.8, e.y * cosa.medio_largo))
		if m.camara.is_position_behind(p):
			return
		var x: float = m.camara.unproject_position(p).x / root.get_visible_rect().size.x
		x0 = minf(x0, x)
		x1 = maxf(x1, x)
	print("caja %d %.4f %.4f" % [t, x0, x1])


func _foto(ruta: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(ruta, 0.95)


func preparar() -> void:
	m.reloj.minutos_por_segundo = 0.0
	m.reloj.minutos = float(HORAS.get(clip, 10.0)) * 60.0
	m.clima.poner("despejado", 300)
	m.clima.fijo = true
	m.vinetas_vistas.append("fabrica")
	for x in ["vertedero", "cisterna", "crater"]:
		m.vinetas_vistas.append("zona_" + x)
	for l in ["gasolinera", "granja", "pueblo", "dachas", "microdistrito", "koljos", "avenida", "parada_nada", "gasolinera_media", "gasolinera_chica"]:
		m.vinetas_vistas.append("lugar_" + l)


## Nada de marcadores, letreros ni infectados encima de la toma
func limpiar() -> void:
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
	m.supervivencia.energia = 100.0
	if m.modulo("limosna"):
		for l in m.modulo("limosna")._letras:
			l.visible = false
	for g in ["supervivientes", "enemigos"]:
		for x in get_nodes_in_group(g):
			if not x.is_queued_for_deletion():
				x.queue_free()
	if cosa:  # sin la nube negra al azar del escape, que tapa la toma
		cosa.set_meta("tos_falta", 999.0)
	if cosa and not clip in EN_PATIO:  # los autos abandonados de la ruta tapan la cámara o se chocan
		for x in get_nodes_in_group("vehiculos"):
			if x != cosa and not x.is_queued_for_deletion() and x.global_position.distance_to(cosa.global_position) < 130.0:
				x.queue_free()
	if clip in EN_PATIO and m.patio:
		for l in m.patio.find_children("*", "Label3D", true, false):
			l.visible = false


# ---------- ayudas ----------

func girar(r: float) -> void:
	j.mirando = r
	j.modelo.rotation.y = r


func camara(desde: Vector3, hacia: Vector3, fov := 50.0) -> void:
	m.camara.fov = fov
	m.camara.global_position = desde
	m.camara.look_at(hacia)


func ir(p: Vector3) -> void:
	m.depuracion.teletransportar(p, "")
	m.mundo_grande.crear_todo_ya()


func suelo(p: Vector3) -> Vector3:
	return Vector3(p.x, m.mundo_grande.altura(p.x, p.z), p.z)


## Una tecla de verdad (las ventanas del capó y del baúl leen el teclado)
func tecla(k: Key, abajo := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = abajo
	Input.parse_input_event(e)


func toque(k: Key) -> void:
	tecla(k)
	tecla(k, false)


func nuevo(p: Vector3, giro: float, modelo: String) -> void:
	cosa = m.crear_coche(p, giro, Vector2i.ZERO, false, "web_" + modelo, modelo, {"salud": 1.0, "energia": 1.0, "faltan": [], "roto": 0.0, "estado": "bien"})


## Guido se sube, arranca, y la cámara va de un punto a otro alrededor del vehículo mientras anda.
## Los puntos son [adelante, al costado, alto, alto de la mira] medidos desde el vehículo, con su frente.
var _rumbo := Vector3.ZERO
func en_marcha(t: int, sale: int, dura: float, desde: Array, hasta: Array, fov := 48.0, en_agua := false) -> void:
	if n == 30:
		m.subir_al_coche(cosa)
	if t == sale:
		Input.action_press("mover_arriba")
	if n < 32:
		return
	var d: Vector3 = -cosa.global_basis.z
	d.y = 0
	d = d.normalized()
	_rumbo = d if _rumbo == Vector3.ZERO else _rumbo.slerp(d, 0.08).normalized()  # si dobla, la cámara lo acompaña con calma
	var l := _rumbo.cross(Vector3.UP)
	var k := smoothstep(0.0, 1.0, clampf(t / dura, 0.0, 1.0))
	var a := []
	for i in 4:
		a.append(lerpf(desde[i], hasta[i], k))
	var p: Vector3 = cosa.global_position
	var c: Vector3 = p + _rumbo * a[0] + l * a[1]
	c.y = (p.y if en_agua else maxf(p.y, suelo(c).y)) + a[2]
	camara(c, p + Vector3.UP * a[3], fov)


## La ruta que sale del barrio hacia el este
func en_la_ruta(modelo: String, x := 190.0) -> void:
	origen = suelo(Vector3(m.tamano_mapa.x + x, 0, m.mundo_grande.carreteras_x[0] + 1.5))
	ir(origen + Vector3(0, 0, 4))
	nuevo(origen, -PI / 2, modelo)


# ---------- tomas ----------

## Vuelo bajo por delante de las dos filas, con el sol de frente a los vehículos
func clip_patio(t: int) -> void:
	if n == 3:
		j.global_position = Vector3(60, 0, 40)
		for x in m.patio.get_children():  # los postes de ayuda del patio, fuera de cuadro
			if x.get_script() == m.patio.Poste:
				x.visible = false
	var k := clampf(t / 170.0, 0.0, 1.0)
	camara(Vector3(76.0 - k * 36.0, 2.2 + k * 4.8, 36.5 + k * 2.0), Vector3(58.0 - k * 26.0, 0.6, 20.0), 55)


func clip_capo(t: int) -> void:
	if n == 3:
		cosa = m.find_child("patio_averiado_0", true, false)
		var f: Vector3 = -cosa.global_basis.z
		j.global_position = cosa.global_position + f * (cosa.medio_largo + 0.7)
		girar(atan2(f.x, f.z))
		m.mochila.anadir("y", 1)
	var p: Vector3 = cosa.global_position
	var fr: Vector3 = -cosa.global_basis.z
	var l := fr.cross(Vector3.UP)
	camara(p + fr * 4.6 + l * 2.9 + Vector3.UP * 1.9, p + fr * 1.6 + Vector3.UP * 0.8, 45)
	if t == 8:
		cosa.mover_pieza("capo", 1.0, 0.5)
	if t == 36:
		m.abrir_capo(cosa)
	if t == 64:
		tecla(KEY_E)
	if t == 112:
		tecla(KEY_E, false)
	if t == 128:  # y ahora se saca el radiador
		toque(KEY_A)
	if t == 146:
		tecla(KEY_E)
	if t == 190:
		tecla(KEY_E, false)


func clip_baul(t: int) -> void:
	if n == 3:
		cosa = m.find_child("patio_lata_familiar", true, false)
		var a: Vector3 = cosa.global_basis.z
		j.global_position = cosa.global_position + a * (cosa.medio_largo + 0.75)
		girar(atan2(a.x, a.z))
		cosa.maletero.clear()
		cosa.maletero_listo = true
		cosa.maletero = {"w": 1, "l": 6, "h": 5}
		for x in [["l", 4], ["a", 3], ["m", 6], ["n", 1], ["x", 1], ["g", 3], ["y", 1]]:
			m.mochila.anadir(x[0], x[1])
	var p: Vector3 = cosa.global_position
	var at: Vector3 = cosa.global_basis.z
	var l := at.cross(Vector3.UP)
	camara(p + at * 5.0 + l * 2.6 + Vector3.UP * 1.9, p + at * 1.6 + Vector3.UP * 0.8, 45)
	if t == 8:
		for x in cosa.partes_del_baul():
			cosa.mover_pieza(x, 1.0, 0.45)
	if t == 45:
		m.abrir_maletero(cosa)
		for x in m.get_children():
			if x.get_script() and String(x.get_script().resource_path).ends_with("ventana_maletero.gd"):
				x.lado = 0  # se empieza por la mochila
				x._actualizar()
	if t >= 62 and t < 160 and (t - 62) % 14 == 0:
		toque(KEY_R)


func clip_moto(t: int) -> void:
	if n == 3:
		en_la_ruta("sidecar", 330.0)
	en_marcha(t, -50, 150.0, [5.2, 2.6, 0.9, 0.8], [0.4, 4.8, 1.3, 0.8])


func clip_auto(t: int) -> void:
	if n == 3:
		origen = suelo(Vector3(m.mundo_grande.carreteras_z[0] + 1.6, 0, -260.0))
		ir(origen + Vector3(3, 0, 0))
		nuevo(origen, 0.0, "lata")
	en_marcha(t, -50, 150.0, [6.4, -3.0, 1.0, 0.7], [-1.5, -6.2, 1.8, 0.7])


func clip_bus(t: int) -> void:
	if n == 3:
		en_la_ruta("bus")
	en_marcha(t, -45, 150.0, [11.0, 4.5, 1.3, 1.5], [3.0, 10.0, 3.0, 1.4])


## El sitio con más agua por delante: [posición, giro]
func _agua_larga() -> Array:
	var mejor := [Vector3.ZERO, 0.0]
	var puntos := -1.0
	for i in 4000:
		var p: Vector3 = j.global_position + Vector3(randf_range(-160, 160), 0, randf_range(-160, 160))
		if m.mundo_grande.agua_en(p.x, p.z).x < 0.6:
			continue
		for a in 12:
			var g := a * TAU / 12.0
			var f := Vector3(-sin(g), 0, -cos(g))
			var l := f.cross(Vector3.UP)
			var k := 0.0
			while k < 120.0:
				var libre := true
				for s in [-4.0, 0.0, 4.0]:
					var q: Vector3 = p + f * k + l * s
					if m.mundo_grande.agua_en(q.x, q.z).x < 0.45:
						libre = false
				if not libre:
					break
				k += 4.0
			if k > puntos:
				puntos = k
				mejor = [p, g]
	print("agua por delante: ", puntos, " m en ", mejor)
	return [Vector3(mejor[0].x, m.mundo_grande.agua_y(), mejor[0].z), mejor[1]]


func _al_agua(modelo: String) -> void:
	m.depuracion._ir_a_bioma("lago")
	m.mundo_grande.crear_todo_ya()
	var s := _agua_larga()
	ir(s[0])
	nuevo(s[0], s[1], modelo)


func clip_lancha(t: int) -> void:
	if n == 3:
		_al_agua("lancha")
	en_marcha(t, -15, 150.0, [7.0, 3.2, 1.3, 0.7], [-2.0, 6.5, 2.2, 0.7], 48, true)


func clip_cisne(t: int) -> void:
	if n == 3:
		_al_agua("cisne")
	en_marcha(t, -40, 150.0, [4.6, 2.6, 1.2, 0.9], [2.0, 4.8, 1.6, 0.9], 48, true)


func clip_salchicha(t: int) -> void:
	if n == 3:
		en_la_ruta("salchicha")
	en_marcha(t, -35, 150.0, [8.0, -3.6, 1.2, 1.2], [0.5, -8.0, 2.0, 1.2])


func clip_inodoro(t: int) -> void:
	if n == 3:
		en_la_ruta("inodoro", 60.0)
	en_marcha(t, -45, 150.0, [3.6, 1.8, 0.9, 0.8], [0.4, 3.6, 1.2, 0.8])
