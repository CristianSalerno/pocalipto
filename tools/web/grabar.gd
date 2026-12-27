extends SceneTree
## VIDEOS Y CAPTURAS PARA LA PÁGINA WEB: abre la partida en una escena preparada y la actúa sola.
## Lo usa tools/web/grabar.sh (ventana invisible: no toma el foco ni el ratón).
##   -- CLIP carpeta_de_fotos
## Graba --write-movie; además guarda PNG sueltos en los fotogramas de FOTOS.

const HORAS := {"tiros": 19.6, "calle": 21.0, "coche": 21.5, "coche_dia": 18.6, "bici": 17.5, "bunker": 12.0, "tormenta": 11.0,
	"barrio": 19.6, "zona": 20.0, "planta": 18.8, "granja": 16.0, "casa": 22.0, "horda": 20.6,
	"bosque": 9.0, "lago": 18.7, "nieve": 10.0, "playa": 17.8, "secarral": 17.0, "campo": 8.0, "dachas": 17.5, "microdistrito": 16.0,
	"avenida": 18.5, "pueblo": 17.0, "auto_fuera": 17.8, "auto_dentro": 16.5, "atropello": 17.0, "bici_ruta": 17.8, "escopeta": 15.0,
	"botin": 16.0, "mochila": 16.0, "linterna": 1.0, "linterna_casa": 1.0, "linterna_zombis": 1.0, "editor": 12.0}
const CLIMAS := {"tormenta": "tormenta", "coche": "tormenta"}
const CON_LUZ := ["linterna", "linterna_casa", "linterna_zombis", "tiros", "horda", "calle"]
const SIN_LETRAS := ["linterna", "linterna_casa", "linterna_zombis", "botin", "escopeta", "atropello"]  # lo que dicen tapa la toma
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
	if clip != "editor":
		change_scene_to_file("res://escenas/mundo_3d.tscn")
	var u := Ultimo.new()
	u.dueno = self
	u.process_priority = 1000
	u.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(u)


func actuar() -> void:
	if clip == "editor":
		n += 1
		var aj = root.get_node("Ajustes")
		if aj.get("_texto_fps"):
			aj._texto_fps.visible = false
		clip_editor(n - CALENTAR)
		if n > CALENTAR and (n - CALENTAR) % 30 == 15:
			_foto("%s_%03d" % [clip, n - CALENTAR])
		return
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
	if clip in CON_LUZ and m.movil:  # la única linterna es la luz del celular
		m.movil.carga = 100.0
		m.movil.luz_encendida = true
	if clip in SIN_LETRAS and m.modulo("limosna"):
		for l in m.modulo("limosna")._letras:
			l.visible = false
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
	for l in ["gasolinera", "granja", "pueblo", "dachas", "microdistrito", "koljos", "avenida", "parada_nada", "gasolinera_media", "gasolinera_chica"]:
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


## Lleva al jugador a un sitio lejano y crea todo lo que hay alrededor
func ir(p: Vector3) -> void:
	m.depuracion.teletransportar(p, "")
	m.mundo_grande.crear_todo_ya()


func suelo(p: Vector3) -> Vector3:
	return Vector3(p.x, m.mundo_grande.altura(p.x, p.z), p.z)


## Camina en cualquier dirección (vista de arriba)
func caminar(d: Vector3) -> void:
	for par in [["mover_izquierda", -d.x], ["mover_derecha", d.x], ["mover_arriba", -d.z], ["mover_abajo", d.z]]:
		if par[1] > 0.02:
			Input.action_press(par[0], par[1])
		else:
			Input.action_release(par[0])


## Hacia dónde está lo que se busca (por ejemplo el agua), mirando alrededor
func hacia_bioma(tipo: String, r := 14.0) -> Vector3:
	var suma := Vector3.ZERO
	for a in 24:
		var d := Vector3(cos(a * TAU / 24.0), 0, sin(a * TAU / 24.0))
		if m.mundo_grande.bioma(j.global_position.x + d.x * r, j.global_position.z + d.z * r) == tipo:
			suma += d
	return suma.normalized() if suma.length() > 0.1 else Vector3.FORWARD


## Guido camina y la cámara lo sigue de atrás, a la altura de los hombros
var _cam := Vector3.ZERO
func paseo(t: int, d: Vector3, atras := 4.0, lado := 1.3, alto := 1.75) -> void:
	if t == -60:
		caminar(d)
	if t < -61:
		return
	var p: Vector3 = j.global_position
	var l := d.cross(Vector3.UP)
	var c := p - d * atras + l * lado
	c.y = maxf(p.y, suelo(c).y) + alto
	_cam = c if t < -40 else _cam.lerp(c, 0.12)
	camara(_cam, p + d * 5.0 + Vector3.UP * 1.25, 55)


func lugar(tipo: String) -> Node3D:
	for l in get_nodes_in_group("lugares"):
		if l.get("tipo") == tipo:
			return l
	return null


func auto_nuevo(p: Vector3, giro: float, modelo: String) -> void:
	cosa = m.crear_coche(p, giro, Vector2i.ZERO, false, "web_auto", modelo, {"salud": 1.0, "energia": 1.0, "faltan": [], "roto": 0.15, "estado": "bien"})


# ---------- escenas ----------

func _bioma(t: int, tipo: String) -> void:
	if n == 3:
		m.depuracion._ir_a_bioma(tipo)
		m.mundo_grande.crear_todo_ya()
	paseo(t, Vector3(-0.6, 0, -0.8))


func clip_bosque(t: int) -> void:
	_bioma(t, "bosque")


func clip_campo(t: int) -> void:
	_bioma(t, "campo")


func clip_secarral(t: int) -> void:
	_bioma(t, "secarral")


func _orilla(t: int) -> void:
	if n == 6:
		var agua := hacia_bioma("lago")
		origen = (agua.cross(Vector3.UP) + agua * 0.12).normalized()
		set_meta("lado", signf(agua.dot(origen.cross(Vector3.UP))))
	if n > 6:
		paseo(t, origen, 4.2, -2.6 * float(get_meta("lado")))


func clip_lago(t: int) -> void:
	if n == 3:
		m.depuracion._ir_a_bioma("lago")
		m.mundo_grande.crear_todo_ya()
	_orilla(t)


func clip_playa(t: int) -> void:
	if n == 3:
		var c = m.mundo_grande.costa
		var x: float = c.cx + 60.0
		ir(Vector3(x, 0, c.orilla_mar(x) - 9.0))
	_orilla(t)


func clip_nieve(t: int) -> void:
	if n == 3:
		ir(load("res://scripts/3d/invierno/nevada.gd").actual.centro_nevado())  # por ruta: nombrarla aquí la compila antes que Ajustes
	paseo(t, Vector3(-0.6, 0, -0.8))


func _calle_de(t: int, tipo: String, d := Vector3(-1, 0, 0)) -> void:
	if n == 3:
		var l := lugar(tipo)
		ir(l.global_position + l.global_basis.z * 14)
	paseo(t, d)


func clip_dachas(t: int) -> void:
	_calle_de(t, "dachas")


func clip_microdistrito(t: int) -> void:
	_calle_de(t, "microdistrito")


func clip_avenida(t: int) -> void:
	_calle_de(t, "avenida")


func clip_pueblo(t: int) -> void:
	_calle_de(t, "pueblo")


func _en_ruta_auto(modelo: String) -> void:
	var via: float = m.mundo_grande.carreteras_x[0]
	origen = Vector3(m.tamano_mapa.x + 70.0, 0, via + 1.6)
	ir(origen + Vector3(0, 0, 3))
	auto_nuevo(origen, -PI / 2, modelo)


## El auto por la ruta, visto de afuera
func clip_auto_fuera(t: int) -> void:
	if n == 3:
		_en_ruta_auto("sedan")
	if n == 30:
		m.subir_al_coche(cosa)
	if t == -50:
		Input.action_press("mover_arriba")
	if n > 31:
		var p: Vector3 = cosa.global_position
		var k := clampf(t / 180.0, 0.0, 1.0)
		camara(p + Vector3(6.0 - k * 11.0, 1.1 + k * 0.6, 4.6), p + Vector3(0, 0.8, 0), 52)


## Sentado al volante, de día
func clip_auto_dentro(t: int) -> void:
	if n == 3:
		_en_ruta_auto("sedan")
	if n == 30:
		m.subir_al_coche(cosa)
	if n == 50:
		ojos()
	if t == -20:
		Input.action_press("mover_arriba")


## Contra los que están en medio de la ruta
func clip_atropello(t: int) -> void:
	clip_auto_dentro(t)
	if t == -15:
		for k in 7:
			zombi(origen + Vector3(40 + k * 5.0, 0, sin(k * 2.3) * 0.9))


func clip_bici_ruta(t: int) -> void:
	if n == 3:
		var via: float = m.mundo_grande.carreteras_x[0]
		origen = Vector3(m.tamano_mapa.x + 60.0, 0, via + 1.5)
		ir(origen + Vector3(0, 0, 2))
	if n == 30:
		cosa = m.crear_bici(origen, -PI / 2, "bici_web", "ebike")
	if n == 45:
		m.subir_a_bici(cosa)
	if t == -30:
		Input.action_press("mover_arriba")
	if n > 46:
		var p: Vector3 = cosa.global_position
		var k := t / 150.0
		camara(p + Vector3(3.6 - k * 5.5, 1.35, 3.2), p + Vector3(0, 0.95, 0), 48)


## De día, con la de dos caños, muy cerca
func clip_escopeta(t: int) -> void:
	if n == 3:
		var l := lugar("dachas")
		ir(l.global_position + l.global_basis.z * 14)
		girar(PI / 2)
		ojos()
	if n == 20:
		arma("doscanos")
	if t == -30:
		for k in 5:
			zombi(j.global_position + Vector3(-6.0 - k * 2.4, 0, sin(k * 2.3) * 1.2))
	if t > -30:
		if apuntar(0.2, 1.2) < 0.06 and t > 15 and t % 36 == 0:
			m.disparos.gatillo()
			m.disparos.arma.balas = 2


## Revisar un cuerpo: cae uno, te acercas y le das vuelta los bolsillos
func clip_botin(t: int) -> void:
	if n == 3:
		var l := lugar("dachas")
		ir(l.global_position + l.global_basis.z * 14)
		girar(PI / 2)
		ojos()
	if n == 20:
		arma("pistola")
	if t == -30:
		zombi(j.global_position + Vector3(-8.5, 0, 0))
	if t > -30 and cosa == null:
		if apuntar(0.2, 1.4) < 0.05 and t > 0 and t % 10 == 0:
			m.disparos.gatillo()
			m.disparos.arma.balas = 8
		if t == 44 and not vivos().is_empty():
			vivos()[0].recibir_golpe(999.0, j.global_position)
		var cuerpos = m.modulo("botin").cuerpos
		if not cuerpos.is_empty():
			cosa = cuerpos[0]
			cosa.maletero = {"moneda": 4, "vodka": 1, "racion": 1, "tushonka": 2, "balas_pistola": 8, "abrelatas": 1}
			set_meta("cayo", t)
	if cosa and is_instance_valid(cosa):
		var h: Vector3 = cosa.global_position - j.global_position
		var pasa: int = t - int(get_meta("cayo"))
		if pasa < 75:
			girar(lerp_angle(j.mirando, atan2(-h.x, -h.z), 0.1))
			m.mirada_vertical = lerpf(m.mirada_vertical, -0.55, 0.06)
			if h.length() > 1.5:
				Input.action_press("mover_arriba")
			else:
				Input.action_release("mover_arriba")
		if pasa == 75:
			Input.action_release("mover_arriba")
			cosa.usar(m)


func clip_mochila(t: int) -> void:
	if n == 3:
		var l := lugar("dachas")
		ir(l.global_position + l.global_basis.z * 14)
	if t == 10:
		m.abrir_inventario()


## Noche cerrada: solo se ve lo que toca la linterna
func clip_linterna(t: int) -> void:
	if n == 3:
		m.depuracion._ir_a_bioma("bosque")
		m.mundo_grande.crear_todo_ya()
		ojos()
		m.lleva_linterna = true
		girar(0.6)
	if t == 0:
		Input.action_press("mover_arriba", 0.6)
	if t == 60:
		var d := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
		zombi(j.global_position + d * 11.0 + d.cross(Vector3.UP) * 4.0)
	if t > 0 and t < 80:
		girar(0.6 + sin(t / 26.0) * 0.45)
	if t >= 80:
		apuntar(0.07, 1.3)


## Lo mismo entre las casas
func clip_linterna_casa(t: int) -> void:
	if n == 3:
		var l := lugar("dachas")
		ir(l.global_position + l.global_basis.z * 14)
		ojos()
		m.lleva_linterna = true
	if t == 0:
		Input.action_press("mover_arriba", 0.6)
	if t > 0:
		girar(PI / 2 + sin(t / 30.0) * 0.6)


## Todo negro, la luz barre despacio y los va encontrando: ya venían caminando
func clip_linterna_zombis(t: int) -> void:
	if n == 3:
		var l := lugar("dachas")
		ir(l.global_position + l.global_basis.z * 14)
		ojos()
		m.lleva_linterna = true
		girar(PI / 2 + 1.0)
	if t == -5:
		for k in 8:
			zombi(j.global_position + Vector3(-9.0 - (k % 4) * 1.8, 0, -4.0 + k * 1.15))
	if t > 0 and t < 110:
		girar(PI / 2 + 1.0 - smoothstep(0.0, 1.0, t / 110.0) * 1.5)
		m.mirada_vertical = -0.03
	if t >= 110:
		apuntar(0.08, 1.45)


## El editor de personajes: ruleta, pestañas, poses, luces y el infectado
func clip_editor(t: int) -> void:
	if n == 2:
		if root.has_node("VersionVisible"):
			root.get_node("VersionVisible").visible = false
		cosa = Control.new()
		cosa.set_script(load("res://scripts/menus/editor_personaje.gd"))
		root.add_child(cosa)
	if n < 3:
		return
	if t in [0, 25, 50]:
		cosa.al_azar()
	var pasos := {72: 1, 98: 3, 124: 4, 150: 6}
	if pasos.has(t):
		cosa.abrir_pestana(pasos[t])
	if t > 72 and t < 176 and (t - 72) % 26 in [8, 14, 20]:
		cosa._cambiar(0, 1)
	if t == 178:
		cosa._cambiar_pose()
	if t == 192:
		cosa._cambiar_pose()
	if t == 208:
		cosa._cambiar_infectado()
	if t == 226:
		cosa._cambiar_luz()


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
