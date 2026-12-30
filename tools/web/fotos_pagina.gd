extends SceneTree
## FOTOS PARA LA GALERÍA DE LA PÁGINA: prepara una escena, la actúa y saca varias tomas desde distintos ángulos.
## Las ayudas son las mismas de grabar.gd (copiadas: aquí se sacan fotos, allá se graba el video).
##   QUIETO_MAX=300 tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 --resolution 1920x1080 \
##     --quit-after 500 -s res://tools/web/fotos_pagina.gd -- ESCENA CARPETA

const HORAS := {"bosque": 16.8, "nieve": 15.5, "bote": 17.6, "moto": 16.5, "auto": 9.0, "looteo": 14.0,
	"hacha": 13.0, "noche": 23.5, "infectados": 23.5, "cisne": 10.0, "granja": 9.0}
const CLIMAS := {}
const CON_LUZ := ["noche", "infectados"]
const CALENTAR := 90

var clip := ""
var fotos := ""
var n := 0
var m: Node = null
var j: Node = null
var enemigos: Array = []
var cosa = null
var origen := Vector3.ZERO
var rumbo := Vector3.FORWARD
var perro = null


class Ultimo extends Node:
	var dueno
	func _process(_d: float) -> void:
		dueno.actuar()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	clip = args[0]
	fotos = args[1]
	seed(11)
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
	for x in root.find_children("*", "", true, false):  # la cruz de la mira y la marca de acierto
		if x.get_script() and x.get_script().resource_path.get_file() in ["cruz_mira.gd", "marca_mira.gd"]:
			if x.get("_dibujo"):
				x._dibujo.visible = false
	m.supervivencia.salud = 100.0
	m.supervivencia.energia = 100.0
	if clip in CON_LUZ and m.movil:
		m.movil.carga = 100.0
		m.movil.luz_encendida = true
	if m.modulo("limosna"):
		for l in m.modulo("limosna")._letras:
			l.visible = false
	if n < CALENTAR and enemigos.is_empty():
		for x in get_nodes_in_group("enemigos"):
			x.queue_free()
	call("clip_" + clip, n - CALENTAR)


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
	if clave in ["hacha", "hozymartillo"]:  # las de golpe salen de la mochila
		for x in (["hoz", "martillo"] if clave == "hozymartillo" else [clave]):
			m.mochila.anadir(x, 1)
		m.arsenal.equipar(clave, true)
		return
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

## Desde el fotograma `desde_t` y cada 12, una toma nueva: [adelante, al costado, alto, alto de la mira, fov, adelanto de la mira]
## medido desde `p` con el frente `d`. Cada ángulo se sostiene 12 fotogramas antes de la foto. Vuelve a empezar al terminar.
func tomas(t: int, desde_t: int, p: Vector3, d: Vector3, lista: Array, con_suelo := true) -> void:
	if t < desde_t:
		t = desde_t
	var i := (t - desde_t) / 12
	var l := d.cross(Vector3.UP)
	var a: Array = lista[i % lista.size()]
	var c: Vector3 = p + d * a[0] + l * a[1]
	c.y = (maxf(p.y, suelo(c).y) if con_suelo else p.y) + a[2]
	camara(c, p + d * a[5] + Vector3.UP * a[3], a[4])
	if (t - desde_t) % 12 == 11:
		_foto("%s_%02d" % [clip, i])


## Lo más metido en un bioma, cerca de donde está Guido
func _adentro(tipo: String, r := 90.0) -> Vector3:
	var mejor: Vector3 = j.global_position
	var puntos := -1
	for i in 400:
		var p: Vector3 = j.global_position + Vector3(randf_range(-r, r), 0, randf_range(-r, r))
		var k := 0
		for a in 12:
			for d in [8.0, 18.0, 30.0]:
				if m.mundo_grande.bioma(p.x + cos(a * TAU / 12) * d, p.z + sin(a * TAU / 12) * d) == tipo:
					k += 1
		if k > puntos:
			puntos = k
			mejor = p
	return suelo(mejor)


## Un bosque lejos de la fábrica y del barrio
func _bosque_lejos() -> Vector3:
	var c: Vector3 = m.mundo_grande.centro
	var mejor: Vector3 = j.global_position
	var puntos := -1
	for i in 1500:
		var p := c + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(220, 480)
		var k := 0
		for a in 12:
			for d in [10.0, 25.0, 45.0]:
				if m.mundo_grande.bioma(p.x + cos(a * TAU / 12) * d, p.z + sin(a * TAU / 12) * d) == "bosque":
					k += 1
		if k > puntos:
			puntos = k
			mejor = p
	print("agua: bosque ", puntos, " ", mejor)
	return mejor


## El sitio con más árboles alrededor (sin uno encima)
func _mas_arboles() -> Vector3:
	var ps: Array[Vector3] = []
	for x in m.mundo_grande.find_children("Arbol_*", "MultiMeshInstance3D", true, false):
		for i in x.multimesh.instance_count:
			var p: Vector3 = x.global_transform * x.multimesh.get_instance_transform(i).origin
			if p.distance_to(j.global_position) < 70.0:
				ps.append(p)
	var mejor: Vector3 = j.global_position
	var puntos := -1
	for i in 500:
		var q: Vector3 = suelo(j.global_position + Vector3(randf_range(-50, 50), 0, randf_range(-50, 50)))
		var k := 0
		for p in ps:
			var d := p.distance_to(q)
			if d < 1.8:
				k -= 8
			elif d < 14.0:
				k += 1
		if k > puntos:
			puntos = k
			mejor = q
	print("agua: arboles ", ps.size(), " cerca ", puntos)
	return mejor


func _frente(d: Vector3) -> void:
	girar(atan2(-d.x, -d.z))


func clip_bosque(t: int) -> void:
	if n == 3:
		m.depuracion._ir_a_bioma("bosque")
		ir(_bosque_lejos())
		ir(_mas_arboles())
	rumbo = Vector3(-0.6, 0, -0.8)
	if n == 20:
		arma("hacha")
	if t == -60:
		caminar(rumbo)
	if t == -30:
		caminar(Vector3.ZERO)
	tomas(t, -28, j.global_position, rumbo, [
		[4.0, 1.4, 1.5, 1.0, 55, 0.0], [3.2, -2.6, 1.6, 1.0, 55, 0.0], [1.0, 4.0, 1.5, 1.0, 55, 0.4], [0.5, -4.0, 1.5, 1.0, 55, 0.4],
		[-3.6, 1.0, 1.9, 1.2, 60, 4.0], [-3.4, -1.4, 1.9, 1.2, 60, 4.0], [5.5, 0.0, 2.2, 1.0, 50, 0.0], [2.4, 3.6, 2.0, 1.0, 55, 0.0],
		[-1.5, 3.6, 1.6, 1.1, 58, 1.5], [-1.5, -3.6, 1.6, 1.1, 58, 1.5], [3.0, 0.4, 1.4, 1.1, 60, 0.0], [2.2, -4.2, 2.2, 1.0, 52, 0.0]])


func clip_nieve(t: int) -> void:
	if n == 3:
		ir(load("res://scripts/3d/invierno/nevada.gd").actual.centro_nevado())
	if n == 8:
		rumbo = Vector3(0.5, 0, -0.85).normalized()
		origen = suelo(j.global_position + rumbo * 1.5)
		m.modulo("animales").poner_fogon(origen, 900.0)
		perro = m.modulo("mascota")._crear({"raza": "perro_laika", "pelaje": 1, "semilla": 3, "vida": 60.0}, suelo(origen + rumbo.cross(Vector3.UP) * 1.4), 0.0)
		m.modulo("mascota").adoptar(perro, "Belka")
	_frente(rumbo)
	j.gesto_abajo = false
	tomas(t, -30, origen, rumbo, [
		[3.4, 2.6, 1.4, 0.7, 48, -0.2], [2.8, 3.4, 1.6, 0.6, 46, -0.3], [1.8, 4.0, 1.7, 0.6, 46, -0.4], [3.9, 1.9, 1.7, 0.6, 46, -0.2],
		[-1.8, 3.6, 1.5, 0.7, 50, 0.2], [-2.4, -2.6, 1.6, 0.7, 50, 0.4], [3.0, 2.8, 2.3, 0.5, 46, -0.3], [4.4, 2.8, 1.3, 0.8, 42, -0.2]])


## Agua con sitio alrededor, cerca de Guido
func _agua_ancha() -> Vector3:
	var mejor := Vector3.ZERO
	var puntos := -1.0
	for i in 3000:
		var p: Vector3 = j.global_position + Vector3(randf_range(-150, 150), 0, randf_range(-150, 150))
		if m.mundo_grande.agua_en(p.x, p.z).x < 0.6:
			continue
		var k := 0.0
		for a in 12:
			for d in [5.0, 10.0]:
				if m.mundo_grande.agua_en(p.x + cos(a * TAU / 12) * d, p.z + sin(a * TAU / 12) * d).x > 0.4:
					k += 1.0
		if k > puntos:
			puntos = k
			mejor = p
	print("agua: ", puntos, " en ", mejor)
	return Vector3(mejor.x, m.mundo_grande.agua_y(), mejor.z)


func _en_barco(t: int, modelo: String) -> void:
	if n == 3:
		m.depuracion._ir_a_bioma("lago")
		m.mundo_grande.crear_todo_ya()
		origen = _agua_ancha()
		m.mundo_grande.crear_todo_ya()
		auto_nuevo(origen, PI / 2 if modelo == "bote" else 0.6, modelo)
	if n == 30:
		m.subir_al_coche(cosa)
	if t == -30:
		Input.action_press("mover_arriba")
	if n > 31:
		var d: Vector3 = -cosa.global_basis.z
		d.y = 0
		tomas(t, -20, cosa.global_position, d.normalized(), [
			[3.8, 2.4, 1.6, 0.7, 50, 0.0], [0.5, 5.0, 1.5, 0.7, 50, 0.0], [-4.6, 1.6, 2.3, 0.8, 55, 2.5],
			[4.4, -2.0, 1.0, 0.9, 50, 0.0], [0.0, -5.5, 2.4, 0.6, 50, 0.0], [6.5, 3.5, 3.0, 0.6, 45, 0.0]], false)


func clip_bote(t: int) -> void:
	_en_barco(t, "bote")


func clip_cisne(t: int) -> void:
	_en_barco(t, "cisne")


const EN_MARCHA := [[4.2, 2.6, 1.1, 0.8, 50, 0.0], [0.6, 4.6, 1.0, 0.8, 50, 0.3], [-5.0, 1.8, 1.9, 0.9, 55, 3.0],
	[4.6, -2.4, 0.7, 0.9, 52, 0.0], [0.4, -4.8, 1.5, 0.8, 50, 0.3], [6.5, 1.0, 1.9, 0.7, 45, 0.0]]


func clip_moto(t: int) -> void:
	if n == 3:
		var c = m.mundo_grande.costa
		var x: float = c.cx + 72.0
		origen = suelo(Vector3(x, 0, c.orilla_mar(x) - 7.0))
		ir(origen + Vector3(0, 0, -3))
		auto_nuevo(origen, PI / 2, "sidecar")
	if n == 30:
		m.subir_al_coche(cosa)
	if t == -40:
		Input.action_press("mover_arriba")
	if n > 31:
		var d: Vector3 = -cosa.global_basis.z
		d.y = 0
		tomas(t, -10, cosa.global_position, d.normalized(), EN_MARCHA)


func clip_auto(t: int) -> void:
	if n == 3:
		var x: float = m.mundo_grande.carreteras_z[0] if not m.mundo_grande.carreteras_z.is_empty() else 0.0
		origen = suelo(Vector3(x + 1.6, 0, -260.0))
		ir(origen + Vector3(3, 0, 0))
		auto_nuevo(origen, 0.0, "cupe")
	if n == 30:
		m.subir_al_coche(cosa)
	if t == -40:
		Input.action_press("mover_arriba")
	if n > 31:
		var d: Vector3 = -cosa.global_basis.z
		d.y = 0
		var lista := EN_MARCHA.map(func(a): return [a[0] * 1.35, a[1] * 1.3, a[2] * 1.1, a[3], a[4], a[5]])
		tomas(t, -10, cosa.global_position, d.normalized(), lista)


## Revisa los muebles con llave o cajones de una casa (nunca la heladera: esa es del video)
var _muebles: Array = []
func clip_looteo(t: int) -> void:
	if n == 3:
		for l in get_nodes_in_group("luces"):
			if l.get("casillas") != null and not l.encendida:
				l.alternar()
	if t == -80:
		for v in get_nodes_in_group("vivos_mueble"):
			if not v.guarda or v.registrado or String(v.id).begins_with("heladera"):
				continue
			if not _libre(v, 2.2):
				continue
			_muebles.append(v)
		var ids := {}
		_muebles = _muebles.filter(func(v):
			if ids.has(v.id):
				return false
			ids[v.id] = true
			return true)
		_muebles.sort_custom(func(a, b): return _gusta(a) > _gusta(b))
		print("muebles: ", _muebles.map(func(v): return v.id))
	if t < 0 or _muebles.is_empty():
		return
	var i := t / 70
	if i >= _muebles.size():
		return
	var u := t % 70
	cosa = _muebles[i]
	var z: Vector3 = cosa.global_basis.z
	var x: Vector3 = cosa.global_basis.x
	var p: Vector3 = cosa.global_position
	if u == 0:
		j.global_position = p + z * 0.95 - x * 0.35 + Vector3.UP * 0.05
	_frente(-z)
	if u == 12:
		cosa.usar(m)
	if u > 12:
		j.gesto_abajo = false
		j.gesto_mano = 1.0
	var otra := u >= 52
	# las alacenas cuelgan de la pared: la altura de la cámara sale del piso de Guido
	var base := Vector3(p.x, j.global_position.y, p.z)
	camara(base + z * 2.05 + x * (1.1 if not otra else -1.7) + Vector3.UP * 1.75, base + z * 0.35 + Vector3.UP * 1.15, 62)
	if u == 48 or u == 66:
		_foto("looteo_%02d_%s_%s" % [i, cosa.id, "b" if otra else "a"])


func _gusta(v) -> int:
	for i in ["ropero", "armario", "aparador", "comoda", "alacena", "bufet", "mesada", "cocina"].size():
		if String(v.id).contains(["ropero", "armario", "aparador", "comoda", "alacena", "bufet", "mesada", "cocina"][i]):
			return 10 - i
	return 0


func _libre(v: Node3D, d: float) -> bool:
	var de: Vector3 = v.global_position + v.global_basis.z * 0.5 + Vector3.UP * 1.5
	for lado in [-1.2, 0.0, 1.2]:
		var q := PhysicsRayQueryParameters3D.create(de, de + v.global_basis.z * d + v.global_basis.x * lado)
		if not v.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			return false
	return true


## Hacia dónde viaja la luz del sol, en el suelo: quien mira a Guido desde ahí tiene el sol de frente
func _con_el_sol() -> Vector3:
	for l in root.find_children("*", "DirectionalLight3D", true, false):
		if l.visible and l.light_energy > 0.05:
			var d: Vector3 = -l.global_basis.z
			d.y = 0
			return d.normalized()
	return Vector3(-0.8, 0, -0.6)


## De día, con la hoz y el martillo, en el koljós
func clip_hacha(t: int) -> void:
	if n == 3:
		var l := lugar("koljos")
		if l == null:
			l = lugar("granja")
		ir(l.global_position + l.global_basis.z * 16)
		origen = j.global_position
		print("agua: ", l.tipo, " ", origen)
	if n == 20:
		arma("hozymartillo")
	if n == 40:
		rumbo = _con_el_sol().rotated(Vector3.UP, 0.6)
	if t == -10:
		for k in 5:
			var a := (k - 2) * 0.5
			zombi(suelo(origen + rumbo.rotated(Vector3.UP, a) * (3.4 + (k % 2) * 2.2)))
	if n < 40:
		return
	_frente(rumbo)
	if t > 0:
		if t % 18 == 0:
			Input.action_press("golpear")
		elif t % 18 == 3:
			Input.action_release("golpear")
	var v: Array = [[-2.6, 1.8, 1.7, 1.1, 55, 1.2], [1.0, 3.8, 1.2, 1.1, 50, 0.8], [1.0, -3.8, 1.4, 1.1, 50, 0.8], [4.2, -1.8, 1.8, 1.1, 50, 0.4]]
	_una(v[(maxi(t, 0) / 36) % 4], j.global_position, rumbo)
	if t > 5 and t % 18 in [3, 6, 9, 12]:
		_foto("hacha_%03d" % t)


func _una(a: Array, p: Vector3, d: Vector3) -> void:
	var c: Vector3 = p + d * a[0] + d.cross(Vector3.UP) * a[1]
	c.y = maxf(p.y, suelo(c).y) + a[2]
	camara(c, p + d * a[5] + Vector3.UP * a[3], a[4])


## De noche, con la luz y la pistola, en el pueblo
func clip_noche(t: int) -> void:
	rumbo = Vector3(-1, 0, 0)
	if n == 3:
		var l := lugar("pueblo")
		ir(l.global_position + l.global_basis.z * 14)
		origen = j.global_position
	if n == 20:
		arma("pistola")
	if t == -10:
		for k in 7:
			zombi(suelo(origen + rumbo * (4.5 + k * 1.1) + Vector3(0, 0, sin(k * 2.3) * 2.0)))
	var blanco: Vector3 = origen + rumbo * 5.0
	for e in vivos():
		if not e.muriendo:
			blanco = e.global_position
			break
	var d: Vector3 = blanco - j.global_position
	d.y = 0
	_frente(d.normalized())
	var v: Array = [[-2.6, 1.1, 1.75, 1.2, 58, 2.5], [-1.2, 3.6, 1.4, 1.1, 55, 2.0], [-1.0, -3.6, 1.5, 1.1, 55, 2.0]]
	_una(v[(maxi(t, 0) / 20) % 3], j.global_position, rumbo)
	if t > 5 and t % 10 == 0:
		m.disparos.gatillo()
		m.disparos.arma.balas = 8
	if t > 5 and t % 10 in [1, 3]:
		_foto("noche_%03d" % t)


## Un grupo que viene de noche hacia la cámara; los alumbra la luz de Guido, que queda detrás de cuadro
func clip_infectados(t: int) -> void:
	rumbo = Vector3(-1, 0, 0)
	if n == 3:
		en_la_ruta(75.0)  # lugar abierto: en el pueblo tapaban las mesas
		origen = j.global_position
	if t == -10:
		for k in 9:
			zombi(suelo(origen + rumbo * (4.5 + (k % 3) * 1.2) + Vector3(0, 0, (k - 4) * 0.8)))
	for e in vivos():
		e.velocidad_perseguir = 0.9
	_frente(rumbo)
	var v: Array = [[1.0, 0.7, 1.5, 1.2, 55, 6.0], [1.2, -1.2, 0.8, 1.2, 60, 6.0]]
	_una(v[(maxi(t, 0) / 15) % 2], origen, rumbo)
	if t > 5 and t % 15 == 10:
		_foto("infectados_%03d" % t)
