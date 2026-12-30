extends SceneTree
## FOTOS DEL AGUA, antes y después (una sola partida saca todas; ventana invisible, sin tocar el ratón):
##   QUIETO_MAX=170 tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 -s res://tools/pruebas_agua/fotos_agua.gd -- <carpeta> [mar,mar_noche,...] [solo_nueva]
## Sitios: mar, mar_tarde, mar_noche, rio, rio_lluvia, fuente, fuente_noche, lago, orilla,
## canal, volado, isla, ria, pileta (y con _tarde, _noche o _lluvia detrás).

const ESPERA := 45  # fotogramas entre poner la cámara y la foto

var carpeta := "/tmp/agua"
var cuales: PackedStringArray = ["mar", "mar_tarde", "mar_noche", "rio", "fuente"]
var solo_nueva := false
var n := 0
var paso := -1
var desde := 0
var mundo: Node
var cam := Camera3D.new()
var cola: Array = []
var _pies := Vector3.INF


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: carpeta = a[0]
	if a.size() > 1: cuales = a[1].split(",")
	solo_nueva = a.size() > 2
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = true
	ajustes.intro = false
	ajustes.calidad_alta = true
	for c in cuales:
		if not solo_nueva:
			cola.append([c, false])
		cola.append([c, true])
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_d: float) -> bool:
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null or (mundo.has_method("precalentando") and mundo.precalentando()):
		return false
	n += 1
	if n < 5:
		return false
	mundo.hud.visible = false
	if mundo.get("tutorial") and mundo.tutorial:
		mundo.tutorial.visible = false
	for g in ["enemigos", "supervivientes"]:
		for x in get_nodes_in_group(g):
			x.queue_free()
	if n == 5:
		mundo.add_child(cam)
		cam.fov = 50.0
		cam.far = 900.0
		_siguiente()
	cam.make_current()
	if _pies != Vector3.INF:
		var ang := n * 0.05
		var p := _pies + Vector3(cos(ang), 0, sin(ang)) * 1.3
		mundo.agua.estela(1, p, 0.8, 0.32)
		if n % 14 == 0:
			mundo.agua.onda(p, 0.5)
	if n == desde + ESPERA:
		RenderingServer.frame_post_draw.connect(_guardar, CONNECT_ONE_SHOT)
	return false


func _guardar() -> void:
	var c: Array = cola[paso]
	DirAccess.make_dir_recursive_absolute(carpeta)
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [carpeta, c[0], "nueva" if c[1] else "antes"])
	print("FOTO ", c)
	if mundo.agua._vivas:  # ¿las ondas vivas están sanas? (altura menor, mayor y media)
		var im: Image = mundo.agua._vivas.textura.get_image()
		var v := Vector3(9, -9, 0)
		for y in range(0, im.get_height(), 4):
			for x in range(0, im.get_width(), 4):
				var a := im.get_pixel(x, y).r
				v = Vector3(minf(v.x, a), maxf(v.y, a), v.z + a / 4096.0)
		print("ONDAS ", v, " ", im.get_format(), " fila ", range(0, 40, 3).map(func(k): return snappedf(im.get_pixel(k, 128).r, 0.0001)))
	_siguiente()


func _siguiente() -> void:
	paso += 1
	if paso >= cola.size():
		quit()
		return
	desde = n
	var c: Array = cola[paso]
	root.get_node("Fisica").activas["agua_blender"] = c[1]
	if paso > 0 and cola[paso - 1][0] == c[0]:
		return
	var sitio: String = c[0]
	var mg = mundo.mundo_grande
	var costa = mg.costa
	var hora := 11.0
	if sitio.ends_with("noche"): hora = 23.5
	if sitio.ends_with("tarde"): hora = 18.6
	mundo.reloj.minutos_por_segundo = 0.0
	mundo.reloj.minutos = hora * 60.0
	mundo.clima.poner("llovizna" if sitio.ends_with("lluvia") else "despejado", 300)
	mundo.clima.mezcla = 1.0
	_pies = Vector3.INF
	var ojo := Vector3.ZERO
	var mira := Vector3.ZERO
	var base := sitio.get_slice("_", 0)
	match base:
		"mar", "orilla":
			var x: float = mg.centro.x + 260.0
			for k in 60:
				if costa.tipo_costa(x).x < 0.5: break
				x += 15.0
			var z: float = costa.z_costa + 60.0
			while costa.mar(x, z) < 1.0: z -= 1.0
			if base == "mar":
				ojo = Vector3(x, 2.6, z - 30.0); mira = Vector3(x + 40.0, 0.0, z - 75.0)
			else:
				ojo = Vector3(x, 7.0, z + 5.0); mira = Vector3(x + 1.0, 0.0, z - 3.0)
				_pies = Vector3(x + 1.0, 0.0, z - 3.0)
		"rio":
			var z: float = costa.z_costa + 330.0
			var x: float = costa.rio(z).x
			ojo = Vector3(x - 15.0, 5.0, z + 14.0); mira = Vector3(x + 2.0, 0.0, z - 10.0)
		"fuente":
			var f: Node3D = get_nodes_in_group("fuentes")[0]
			ojo = f.global_position + Vector3(1.5, 4.2, 5.2); mira = f.global_position
			_pies = f.global_position + Vector3(1.8, 0, 1.4)
		"canal":  # la ciudad partida, desde el aire
			var z: float = costa.z_puente_ciudad
			var x: float = costa.canal.en(z).x
			ojo = Vector3(x - 34.0, 27.0, z + 62.0); mira = Vector3(x + 6.0, 0.0, z - 14.0)
		"volado":  # el puente volado, desde un bote
			var z: float = costa.z_puente_ciudad
			var x: float = costa.canal.en(z + 26.0).x
			ojo = Vector3(x - 5.0, 2.2, z + 27.0); mira = Vector3(x + 1.0, 2.0, z)
		"isla":
			var i: Vector2 = costa.lagunas[0].isla
			ojo = Vector3(i.x - 44.0, 6.0, i.y - 34.0); mira = Vector3(i.x, 1.5, i.y)
		"ria":
			var z: float = costa.brazos[0].z0 + 90.0
			var x: float = costa.brazos[0].en(z).x
			ojo = Vector3(x - 10.0, 16.0, z + 40.0); mira = Vector3(x, 0.0, z - 30.0)
		"pileta":
			for i in root.find_children("*", "Node3D", true, false):
				if i.get_script() and String(i.get_script().resource_path).ends_with("/piscina.gd"):
					ojo = i.global_position + Vector3(-3.5, 5.5, 5.0); mira = i.global_position
					if i.get("fuente"):
						i.fuente.dato()["q"] = "clean"
						i.nivel_cambiado()
					break
		"lago":
			for radio in range(150, 2500, 25):
				for k in 48:
					var p: Vector3 = mg.centro + Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 48.0) * radio
					if ojo == Vector3.ZERO and costa.agua(p.x, p.z) <= 0.0 and mg.agua_en(p.x, p.z).x > 0.55:
						mira = p; ojo = p + Vector3(-8, 5, 9)
	if sitio == "mar_luna_noche":  # de cara a la luna
		var l: Vector3 = mundo.luna.global_basis.z
		mira = ojo + Vector3(l.x, 0, l.z).normalized() * 50.0 - Vector3(0, 6, 0)
	print("SITIO ", sitio, " ojo ", ojo, " mira ", mira)
	mundo.jugador.global_position = Vector3(ojo.x, 0.1, ojo.z)
	cam.look_at_from_position(ojo, mira)
	mg.crear_todo_ya()

