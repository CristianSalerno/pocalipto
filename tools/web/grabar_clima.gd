extends SceneTree
## VIDEO DEL CLIMA PARA LA PÁGINA: cámara quieta (o un travelling lento) y las horas y los climas pasando rápido.
## Lo usa tools/web/grabar_clima.sh (ventana invisible: no toma el foco ni el ratón). Nunca en primera persona.
##   -- TOMA carpeta      graba una toma de TOMAS
##   -- buscar carpeta    fotos de los lugares hacia los cuatro lados, para elegir el encuadre

const CALENTAR := 170  # fotogramas de preparación (se recortan del video)

## Cada toma: el lugar, hacia dónde mira la cámara (grados: 0 = norte, 90 = oeste, 180 = sur, 270 = este), la cámara
## respecto de Guido (atrás, al costado, alto), cuánto se corre durante la toma, y lo que pasa:
##   horas: [segundo, hora] · climas: [segundo en que empieza, segundos que tarda, clima] · nieve: [segundo, cuánta]
const TOMAS := {
	"amanecer": {"lugar": "dachas", "grados": 270.0, "cam": [6.0, 1.8, 2.1], "corre": [1.2, 0.0, 0.5],
		"horas": [[0.0, 6.2], [3.5, 7.3], [8.5, 9.0]], "empieza": "niebla_densa", "climas": [[2.5, 4.5, "despejado"]]},
	"lago": {"lugar": "orilla", "grados": 90.0, "costado": -1.2, "cam": [6.0, 0.3, 2.2], "corre": [0.7, 0.0, 0.3],
		"horas": [[0.0, 15.8], [1.5, 17.6], [6.5, 19.9], [9.0, 20.8]], "empieza": "despejado"},
	"tormenta": {"lugar": "farolas", "grados": 90.0, "cam": [5.5, 1.4, 2.0], "corre": [0.8, 0.0, 0.0],
		"horas": [[0.0, 17.3], [4.0, 19.2], [10.5, 20.6]], "empieza": "despejado", "climas": [[0.0, 3.8, "tormenta"]],
		"rayos": [[5.6, 130.0], [7.4, 90.0], [9.0, 200.0]], "luz": 4.6},
	"acida": {"lugar": "microdistrito", "grados": 0.0, "cam": [5.5, 1.6, 2.1], "corre": [0.8, 0.0, 0.2],
		"horas": [[0.0, 11.0], [6.0, 14.0]], "empieza": "nublado", "climas": [[0.0, 3.0, "acida"]]},
	"nieve": {"lugar": "microdistrito", "grados": 180.0, "cam": [5.8, 1.4, 2.3], "corre": [0.8, 0.0, 0.3],
		"horas": [[0.0, 11.0], [9.5, 16.0]], "empieza": "despejado", "climas": [[0.0, 3.0, "nevada"], [6.5, 2.5, "despejado"]],
		"nieve": [[1.2, 0.0], [6.5, 1.0]]},
}
const LUGARES := ["dachas", "pueblo", "avenida", "microdistrito", "koljos", "lago", "playa", "bosque", "campo", "farola"]

var toma := ""
var carpeta := ""
var n := 0
var m: Node = null
var j: Node = null
var foto := 0
var _d := {}
var cuadros := 0
var hechos := 0
var ultimo_n := 0
var guia: FileAccess = null


## Guarda el cuadro recién dibujado, y dónde quedó Guido (de 0 a 1 a lo ancho) para el recorte vertical
func guardar_cuadro() -> void:
	if n < CALENTAR or n == ultimo_n or hechos >= cuadros:
		return
	ultimo_n = n
	var im := root.get_texture().get_image()
	if hechos == 0:
		print("tamaño ", im.get_size())
	im.save_jpg("%s/c_%04d.jpg" % [carpeta, hechos], 0.95)
	var q: Vector2 = m.camara.unproject_position(j.global_position + Vector3.UP)
	guia.store_line("%d,%.4f" % [n - CALENTAR, q.x / root.get_visible_rect().size.x])
	hechos += 1
	if hechos == cuadros:
		guia.close()
		quit()


class Ultimo extends Node:
	## Va después del mundo en cada fotograma: así se puede mover la cámara a mano.
	var dueno
	func _process(_d: float) -> void:
		dueno.actuar()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	toma = args[0]
	carpeta = args[1]
	seed(7)
	# --write-movie graba siempre a 1280x720 (el tamaño del proyecto): acá se guarda cada cuadro como foto, del tamaño
	# que llega como tercer dato. El cuarto son los segundos.
	if args.size() > 2:
		root.size = Vector2i(int(args[2].get_slice("x", 0)), int(args[2].get_slice("x", 1)))
		cuadros = int(args[3]) * 30
		guia = FileAccess.open(carpeta + "/guido.csv", FileAccess.WRITE)
		RenderingServer.frame_post_draw.connect(guardar_cuadro)
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var a = root.get_node("Ajustes")
	a.mapa_aleatorio = false
	a.intro = false
	a.calidad_alta = true
	a.mostrar_fps = false
	a.hora_inicio = 12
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
	esconder()
	if toma == "buscar":
		buscar()
	else:
		filmar(float(n - CALENTAR) / 30.0)


func preparar() -> void:
	m.reloj.minutos_por_segundo = 0.0
	m.clima.fijo = true
	m.clima.poner("despejado", 9999)
	m.vinetas_vistas.append("fabrica")
	for x in ["vertedero", "cisterna", "crater"]:
		m.vinetas_vistas.append("zona_" + x)
	for l in ["gasolinera", "granja", "pueblo", "dachas", "microdistrito", "koljos", "avenida", "parada_nada", "gasolinera_media", "gasolinera_chica"]:
		m.vinetas_vistas.append("lugar_" + l)


## Nada de carteles, letras ni infectados: el que actúa es el cielo
func esconder() -> void:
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
	if m.modulo("limosna"):
		for l in m.modulo("limosna")._letras:
			l.visible = false
	for g in ["supervivientes", "enemigos"]:
		for x in get_nodes_in_group(g):
			x.queue_free()


func girar(r: float) -> void:
	j.mirando = r
	j.modelo.rotation.y = r


func ir(p: Vector3) -> void:
	m.depuracion.teletransportar(p, "")
	m.mundo_grande.crear_todo_ya()


func ir_a(lugar: String) -> void:
	match lugar:
		"lago", "bosque", "campo", "secarral":
			m.depuracion._ir_a_bioma(lugar)
			m.mundo_grande.crear_todo_ya()
		"playa":
			var c = m.mundo_grande.costa
			var x: float = c.cx + 60.0
			ir(Vector3(x, 0, c.orilla_mar(x) - 9.0))
		"farola":
			var mejor: Node3D = null
			for f in get_nodes_in_group("farolas"):
				if mejor == null or f.global_position.distance_to(j.global_position) < mejor.global_position.distance_to(j.global_position):
					mejor = f
			ir(Vector3(mejor.global_position.x + 4.0, 0, mejor.global_position.z + 1.5))
		_:
			for l in get_nodes_in_group("lugares"):
				if l.get("tipo") == lugar:
					ir(l.global_position + l.global_basis.z * 14)
					return
			print("sin lugar: ", lugar)


func suelo(p: Vector3) -> float:
	return m.mundo_grande.altura(p.x, p.z)


func encuadrar(grados: float, atras: float, lado: float, alto: float, mira := 1.6, fov := 55.0) -> void:
	var d := Vector3(-sin(deg_to_rad(grados)), 0, -cos(deg_to_rad(grados)))
	var p: Vector3 = j.global_position
	var c := p - d * atras + d.cross(Vector3.UP) * lado
	c.y = maxf(p.y, suelo(c)) + alto
	m.camara.fov = fov
	m.camara.global_position = c
	m.camara.look_at(c + d * 10.0 + Vector3.UP * (mira - alto + 0.6))


func buscar() -> void:
	var i := foto / 4
	if i >= LUGARES.size():
		quit()
		return
	var k := (n - 3) % 25
	if k == 0 and foto % 4 == 0:
		ir_a(LUGARES[i])
		m.reloj.minutos = 17.5 * 60.0
	girar(deg_to_rad(foto % 4 * 90.0))
	encuadrar(foto % 4 * 90.0, 5.5, 1.6, 2.2)
	if k == 24:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [carpeta, LUGARES[i], foto % 4 * 90], 0.9)
		foto += 1


## Un punto de la orilla del lago con el agua hacia el oeste (por donde se pone el sol) y árboles o tierra alrededor
func orilla_oeste() -> Vector3:
	m.depuracion._ir_a_bioma("lago")
	var c: Vector3 = j.global_position
	var mejor := c
	var puntos := -1.0
	for ix in range(-40, 41):
		for iz in range(-40, 41):
			var x := c.x + ix * 4.0
			var z := c.z + iz * 4.0
			if m.mundo_grande.bioma(x, z) == "lago" or m.mundo_grande.bioma(x + 5.0, z) == "lago":
				continue
			var agua := 0
			for k in range(1, 12):
				for l in [-0.35, 0.0, 0.35]:
					if m.mundo_grande.bioma(x - 3.0 - k * 4.0, z + l * k * 4.0) == "lago":
						agua += 1
			var vale: float = agua - Vector2(ix, iz).length() * 0.02
			if vale > puntos:
				puntos = vale
				mejor = Vector3(x, 0, z)
	print("orilla: ", mejor, " agua ", puntos)
	return mejor


## El valor en el segundo t de una lista de [segundo, valor]
func entre(lista: Array, t: float) -> float:
	if t <= lista[0][0]:
		return lista[0][1]
	for i in range(1, lista.size()):
		if t < lista[i][0]:
			return lerpf(lista[i - 1][1], lista[i][1], (t - lista[i - 1][0]) / (lista[i][0] - lista[i - 1][0]))
	return lista[-1][1]


func filmar(t: float) -> void:
	var d: Dictionary = TOMAS[toma]
	if n == 3:
		if d.lugar == "orilla":
			ir(orilla_oeste() + Vector3(0, 0, -float(d.get("costado", 0.0))))
			m.mundo_grande.crear_todo_ya()
		elif d.lugar == "farolas":
			ir(Vector3(55.0, 0, 16.05))  # vereda de la fuente, junto a una farola sana (hay rotas y otras que titilan)
		else:
			ir_a(d.lugar)
			var g := deg_to_rad(d.grados)
			j.global_position += Vector3(-sin(g), 0, -cos(g)) * float(d.get("adelante", 0.0))
		m.clima.poner(d.empieza, 9999)
		m.respiro_niebla_fijo = 0.4
	if n == 40:
		_d = {"p": j.global_position, "clima": -1, "rayo": 0}
	m.reloj.minutos = entre(d.horas, t) * 60.0
	girar(deg_to_rad(d.grados))
	# El clima: el juego hace la mezcla por etapas; acá solo se le dice por dónde va
	var climas: Array = d.get("climas", [])
	for i in climas.size():
		var c: Array = climas[i]
		if t >= c[0] and _d.get("clima", 9) == i - 1:
			m.clima.cambiar_a(c[2])
			_d.clima = i
		if _d.get("clima", -1) == i and m.clima.siguiente == c[2] and m.clima.mezcla < 1.0:
			var k := clampf((t - c[0]) / c[1], 0.0, 1.0)
			if k >= 1.0:
				m.clima.poner(c[2], 9999)
			else:
				m.clima.mezcla = k
	if n == CALENTAR:
		print("arranca en el fotograma ", Engine.get_process_frames(), " · ", root.get_texture().get_size())
	if d.has("nieve"):
		load("res://scripts/3d/invierno/nevada.gd").actual.junta = maxf(0.01 if t < 0.0 else 0.0, entre(d.nieve, t))
	var rayos: Array = d.get("rayos", [])
	if _d.get("rayo", 99) < rayos.size() and t >= rayos[_d.rayo][0]:
		m.tormenta.lanzar_rayo(rayos[_d.rayo][1])
		_d.rayo += 1
	if d.has("luz"):
		m.lleva_linterna = true
		m.movil.carga = 100.0
		m.movil.luz_encendida = t >= d.luz
	if _d.has("p"):
		j.global_position.x = _d.p.x
		j.global_position.z = _d.p.z
	var dura: float = d.horas[-1][0]
	var k := clampf(t / dura, 0.0, 1.0)
	encuadrar(d.grados, d.cam[0] - d.corre[0] * k, d.cam[1] + d.corre[1] * k, d.cam[2] + d.corre[2] * k)
