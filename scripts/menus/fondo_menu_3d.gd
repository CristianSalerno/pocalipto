extends Node3D
## FONDO 3D DEL MENÚ PRINCIPAL (escenas/fondo_menu_3d.tscn), pedido por Conie el 20/12/2026.
## Una calle del barrio de noche, vista a la altura de los ojos (no desde arriba como en la partida),
## hecha con las mismas piezas del juego (scripts/3d/atrezo.gd, techo_3d.gd, enemigo_3d.gd):
##   - Luna grande arriba a la derecha y el horizonte rojizo de la ciudad que arde (cielo_menu.gdshader).
##   - Casas del barrio delante, casas más altas detrás y edificios de la ciudad a lo lejos,
##     que se ven como siluetas contra el resplandor.
##   - Farolas que de vez en cuando parpadean (una está medio rota) y alguna ventana encendida.
##   - Un infectado que cruza la calle muy despacio, de un lado al otro, gimiendo bajito,
##     y otro más lejos.
##   - Bruma baja que pasa despacio y la cámara que "respira" un poco.
## Todo se crea una vez al cargar (materiales incluidos): cada fotograma solo se mueven cosas.
## La izquierda de la pantalla se deja más vacía: ahí van el título y los botones.

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const Techo3D = preload("res://scripts/3d/techo_3d.gd")
const Afiches = preload("res://scripts/3d/propaganda/afiches.gd")
const ENEMIGO := "res://scripts/3d/enemigo_3d.gd"
const SONIDOS_ZOMBI := ["deambula_3.ogg", "deambula_4.ogg", "deambula_5.ogg", "deambula_7.ogg", "deambula_8.ogg", "quieto_1.ogg", "quieto_2.ogg"]
const VOLUMEN_ZOMBI := -17.0  # dB: muy bajito
const VELOCIDAD_ZOMBI := 0.32  # m/s (los del juego pasean a más del doble)
const ACERA_Z := -8.6  # por dónde cruza el infectado de delante
const COLOR_FAROLA := Color(1.0, 0.62, 0.32)  # sodio, anaranjada (como luces_terror.gd)
const COLOR_VENTANA := Color(1.0, 0.66, 0.36)

const VAIVEN_CALLE := 0.45  # cuánto serpentea la calle del menú, en metros

var camara: Camera3D
var luna: DirectionalLight3D
var tiempo := 0.0
var farolas := []  # [{luz, bombilla, cono, energia, espera, rota, pasos}]
var zombis := []  # [{cuerpo, dir, velocidad, desde, hasta, giro, sonido, espera}]
var brumas := []  # [MeshInstance3D, velocidad]
var _azar := RandomNumberGenerator.new()
var _sonidos: Array[AudioStream] = []
var _mat_ventana_luz: StandardMaterial3D
var _mat_ventana_oscura: StandardMaterial3D
var _mat_marco: StandardMaterial3D
var _mat_puerta: StandardMaterial3D
var _mat_tejado: StandardMaterial3D
var _mat_techo: StandardMaterial3D
var _mat_cono: ShaderMaterial
var _mat_bruma: ShaderMaterial
var _mat_antena: StandardMaterial3D  # la luz roja de la antena, que se enciende y se apaga
var _malla_cono: CylinderMesh


func _ready() -> void:
	_azar.seed = 2026
	_crear_materiales()
	_crear_camara()
	_crear_entorno()
	_crear_suelo()
	_crear_casas()
	_crear_ciudad()
	_crear_calle()
	_crear_bruma()
	# Los infectados, un fotograma después: así la calle sale antes (mientras se aclara el negro)
	await get_tree().process_frame
	_crear_zombis()


# ---------------------------------------------------------------- materiales (una vez, al cargar)

func _crear_materiales() -> void:
	_mat_ventana_luz = StandardMaterial3D.new()
	_mat_ventana_luz.albedo_color = COLOR_VENTANA
	_mat_ventana_luz.emission_enabled = true
	_mat_ventana_luz.emission = COLOR_VENTANA
	_mat_ventana_luz.emission_energy_multiplier = 1.6
	_mat_ventana_oscura = Atrezo.color(Color(0.06, 0.07, 0.09), 0.15, 0.3)
	_mat_marco = Atrezo.color(Color(0.32, 0.3, 0.28), 0.9)
	_mat_puerta = Atrezo.mat("madera_mueble", Color(0.5, 0.4, 0.33))
	_mat_tejado = Atrezo.mat("tejado", Color.WHITE, 1.0).duplicate()
	_mat_tejado.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_techo = Atrezo.color(Color(0.8, 0.78, 0.72), 0.95)
	_mat_cono = ShaderMaterial.new()
	_mat_cono.shader = load("res://scripts/menus/cono_luz.gdshader")
	_mat_cono.set_shader_parameter("color", COLOR_FAROLA)
	_mat_bruma = ShaderMaterial.new()
	_mat_bruma.shader = load("res://scripts/menus/bruma_menu.gdshader")
	_malla_cono = CylinderMesh.new()
	_malla_cono.top_radius = 0.12
	_malla_cono.bottom_radius = 2.6
	_malla_cono.height = 3.2
	_malla_cono.radial_segments = 20
	_malla_cono.rings = 1
	_malla_cono.cap_top = false
	_malla_cono.cap_bottom = false
	for nombre in SONIDOS_ZOMBI:
		var ruta: String = "res://assets/audio/mundo/zombi/" + nombre
		if ResourceLoader.exists(ruta):
			_sonidos.append(load(ruta))


# ---------------------------------------------------------------- cámara, cielo y luces

func _crear_camara() -> void:
	camara = Camera3D.new()
	camara.fov = 55.0
	camara.near = 0.1
	camara.far = 400.0
	camara.position = Vector3(0.0, 1.55, 3.0)
	# Mirando a la calle y un poco hacia arriba: el horizonte queda bajo y se ve mucho cielo
	camara.rotation_degrees = Vector3(11.0, 4.0, 0.0)
	add_child(camara)
	camara.current = true


func _crear_entorno() -> void:
	var cielo_mat := ShaderMaterial.new()
	cielo_mat.shader = load("res://scripts/menus/cielo_menu.gdshader")
	# La luna arriba a la derecha (como en el fondo dibujado de antes: 78 % a lo ancho, 20 % de alto)
	var tan_v := tan(deg_to_rad(camara.fov / 2.0))
	var en_pantalla := Vector3(0.56 * tan_v * 16.0 / 9.0, 0.6 * tan_v, -1.0)
	var dir_luna := (camara.basis * en_pantalla).normalized()
	cielo_mat.set_shader_parameter("dir_luna", dir_luna)
	cielo_mat.set_shader_parameter("radio_luna", 0.068)
	cielo_mat.set_shader_parameter("cam_delante", -camara.basis.z)
	cielo_mat.set_shader_parameter("cam_derecha", camara.basis.x)
	cielo_mat.set_shader_parameter("cam_arriba", camara.basis.y)
	var cielo := Sky.new()
	cielo.sky_material = cielo_mat
	cielo.radiance_size = Sky.RADIANCE_SIZE_64
	cielo.process_mode = Sky.PROCESS_MODE_QUALITY  # se calcula una vez (el cielo no cambia)

	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = cielo
	# Luz de ambiente azulada y bastante alta: de noche, pero que se lea todo
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.34, 0.38, 0.6)
	e.ambient_light_energy = 0.55
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.1
	e.glow_enabled = true
	e.glow_intensity = 0.7
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.0
	# Niebla que tiñe lo lejano del color del horizonte: siluetas por capas, como en el dibujo de antes
	e.fog_enabled = true
	e.fog_light_color = Color(0.2, 0.09, 0.07)
	e.fog_density = 0.011
	e.fog_aerial_perspective = 0.4
	e.fog_sky_affect = 0.0
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.05
	e.adjustment_saturation = 1.05
	var mundo := WorldEnvironment.new()
	mundo.environment = e
	add_child(mundo)

	# Luna: contraluz desde detrás de las casas (los bordes de las cosas brillan azulados)
	luna = DirectionalLight3D.new()
	luna.light_color = Color(0.62, 0.7, 1.0)
	luna.light_energy = 0.75
	luna.shadow_enabled = true
	luna.directional_shadow_max_distance = 45.0
	luna.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	luna.shadow_blur = 1.5
	add_child(luna)
	luna.look_at_from_position(Vector3.ZERO, -dir_luna, Vector3.UP)
	# Relleno suave desde nuestro lado (sin sombras): que las fachadas no queden negras
	var relleno := DirectionalLight3D.new()
	relleno.light_color = Color(0.5, 0.56, 0.85)
	relleno.light_energy = 0.28
	add_child(relleno)
	relleno.look_at_from_position(Vector3.ZERO, Vector3(-0.3, -0.5, -1.0), Vector3.UP)


# ---------------------------------------------------------------- suelo y calle

func _plano(material: Material, centro: Vector3, tam: Vector2) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = tam
	mi.mesh = p
	mi.material_override = material
	mi.position = centro
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _crear_suelo() -> void:
	# Hierba seca hasta el horizonte y, encima, un solo manto con la calle, las veredas y la tierra pisada
	# (scripts/3d/suelos/manto.gd): todo se funde con lo de al lado, sin bordes rectos.
	_plano(Atrezo.mat("hierba", Color(0.7, 0.7, 0.62), 0.22, true), Vector3(0, -0.03, -80), Vector2(500, 300))
	var manto := Manto.new()
	manto.vaiven = VAIVEN_CALLE
	manto.parametros = {"tinte_tierra": Vector3(0.55, 0.5, 0.46)}  # (con la luna quedaba blanca)
	manto.calle(Vector2(-75, -9.5), Vector2(75, -9.5), 3.0, 1.7)
	# La tierra pisada de los frentes de las casas y del lado de la cámara
	for m: Array in [[-46, -17.5, 5.0], [-30, -19, 6.0], [-14, -17, 4.0], [1, -18.5, 5.5], [15, -16.5, 3.5], [29, -19, 6.0], [47, -18, 5.0], [-24, -2.5, 2.6], [-6, -1.6, 2.2], [9, -2.2, 3.0], [26, -1.5, 2.4]]:
		manto.linea(Manto.TIERRA, [Vector2(m[0] - m[2] * 0.8, m[1]), Vector2(m[0] + m[2] * 0.8, m[1] + 0.8)], m[2])
	manto.tender(self, 0.0)
	Manto.cordones(self, manto.bordes_de_calles(), 0.0, Atrezo.mat("hormigon", Color(0.7, 0.68, 0.66), 0.5, true), VAIVEN_CALLE)
	# Línea discontinua en medio de la calle, gastada
	var rayas := []
	var x := -60.0
	while x < 60.0:
		rayas.append([Vector2(x - 0.8, -9.5), Vector2(x + 0.8, -9.5), 0.12])
		x += 3.6
	Manto.rayas(self, rayas, 0.012, Color(0.75, 0.7, 0.55), VAIVEN_CALLE)


# ---------------------------------------------------------------- casas

## Casa de una planta con el tejado plano del juego (techo_3d.gd) o de dos aguas.
## x0, z_frente: esquina de la fachada (la que mira a la calle). Medidas en metros enteros.
func _casa(x0: int, z_frente: int, ancho: int, fondo: int, pisos: int, dos_aguas: bool, rota: bool, encendidas: float) -> void:
	var alto := 3.0 * pisos
	var pared: Material = Atrezo.mat("ladrillo", Color.WHITE, 0.8, true) if _azar.randf() < 0.55 else Atrezo.mat("yeso", Color(0.82, 0.8, 0.75), 0.4, true)
	var centro := Vector3(x0 + ancho / 2.0, alto / 2.0, z_frente - fondo / 2.0)
	Atrezo.caja(self, Vector3(ancho, alto, fondo), centro, pared)
	Atrezo.caja(self, Vector3(ancho + 0.04, 0.45, fondo + 0.04), Vector3(centro.x, 0.22, centro.z), Atrezo.mat("hormigon", Color(0.7, 0.68, 0.66), 0.5, true))
	# Puerta y ventanas en la fachada
	var frente := float(z_frente) + 0.03
	var puerta_x := x0 + ancho * _azar.randf_range(0.25, 0.75)
	Atrezo.caja(self, Vector3(1.0, 2.1, 0.08), Vector3(puerta_x, 1.05, frente), _mat_puerta)
	Atrezo.caja(self, Vector3(1.2, 0.12, 0.12), Vector3(puerta_x, 2.15, frente + 0.02), _mat_marco)
	for piso in pisos:
		var y := piso * 3.0 + 1.6
		var vx := x0 + 1.1
		while vx < x0 + ancho - 0.8:
			if piso > 0 or absf(vx - puerta_x) > 1.3:
				_ventana(Vector3(vx, y, frente), _azar.randf() < encendidas)
			vx += _azar.randf_range(2.0, 2.8)
	# Tejado
	if dos_aguas:
		var tejado := MeshInstance3D.new()
		var prisma := PrismMesh.new()
		prisma.size = Vector3(ancho + 0.6, _azar.randf_range(1.6, 2.4), fondo + 0.5)
		prisma.left_to_right = 0.3 if rota else 0.5
		tejado.mesh = prisma
		tejado.material_override = _mat_tejado
		tejado.position = Vector3(centro.x, alto + prisma.size.y / 2.0, centro.z)
		if rota:
			tejado.rotation.z = _azar.randf_range(-0.12, 0.12)
			tejado.scale.y = 0.6
		add_child(tejado)
		if _azar.randf() < 0.6:  # chimenea
			Atrezo.caja(self, Vector3(0.5, 1.6, 0.5), Vector3(x0 + ancho * 0.75, alto + 1.2, centro.z), pared)
	else:
		var casillas := {}
		var interior := {}
		for cx in range(x0, x0 + ancho):
			for cz in range(z_frente - fondo, z_frente):
				casillas[Vector2i(cx, cz)] = true
				interior[Vector2i(cx, cz)] = true
		var techo := Node3D.new()
		techo.set_script(Techo3D)
		techo.configurar(casillas, interior, _mat_tejado, _mat_techo, x0 * 31 + z_frente)
		techo.position.y = alto - 3.0  # techo_3d lo pone a 3 m (una planta)
		add_child(techo)


func _ventana(pos: Vector3, encendida: bool) -> void:
	Atrezo.caja(self, Vector3(1.0, 1.15, 0.06), pos, _mat_marco)
	var cristal := Atrezo.caja(self, Vector3(0.82, 0.97, 0.06), pos + Vector3(0, 0, 0.02), _mat_ventana_luz if encendida else _mat_ventana_oscura)
	cristal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if encendida:
		# Un poco de luz cálida que sale por la ventana a la acera
		var luz := OmniLight3D.new()
		luz.light_color = COLOR_VENTANA
		luz.light_energy = 0.6
		luz.omni_range = 3.5
		luz.position = pos + Vector3(0, -0.2, 0.8)
		add_child(luz)
	elif _azar.randf() < 0.35:
		# Tablas clavadas en algunas ventanas apagadas
		for k in 2:
			Atrezo.caja(self, Vector3(1.15, 0.14, 0.05), pos + Vector3(0, -0.2 + k * 0.4, 0.06), _mat_puerta, Vector3(0, 0, _azar.randf_range(-0.25, 0.25)))


func _crear_casas() -> void:
	# Primera fila, al otro lado de la calle (fachadas hacia nosotros). A la izquierda, detrás del
	# título, más bajas y apagadas; a la derecha las que se ven bien.
	var x := -30
	while x < 34:
		var ancho := _azar.randi_range(7, 10)
		var fondo := _azar.randi_range(7, 9)
		var dos_aguas := _azar.randf() < 0.5
		_casa(x, -15, ancho, fondo, 1, dos_aguas, dos_aguas and _azar.randf() < 0.3, 0.05 if x < -6 else 0.22)
		x += ancho + _azar.randi_range(2, 5)
	# Segunda fila, más altas (dos plantas)
	x = -40
	while x < 50:
		var ancho := _azar.randi_range(8, 12)
		_casa(x, -30, ancho, 9, _azar.randi_range(1, 2), _azar.randf() < 0.65, _azar.randf() < 0.25, 0.12)
		x += ancho + _azar.randi_range(1, 4)


## Edificios lejanos de la ciudad: bloques altos que se ven como siluetas contra el horizonte,
## con alguna ventana encendida. Comparten material (pocos dibujos).
func _crear_ciudad() -> void:
	var hormigon := Atrezo.mat("hormigon", Color(0.4, 0.38, 0.42), 0.25, true)
	var x := -140.0
	while x < 170.0:
		var ancho := _azar.randf_range(8.0, 18.0)
		var alto := _azar.randf_range(9.0, 30.0)
		var z := _azar.randf_range(-95.0, -140.0)
		Atrezo.caja(self, Vector3(ancho, alto, 10.0), Vector3(x, alto / 2.0, z), hormigon)
		# Ventanas encendidas sueltas
		for i in _azar.randi_range(0, 4):
			var v := Atrezo.caja(self, Vector3(1.2, 1.4, 0.1), Vector3(x + _azar.randf_range(-ancho, ancho) * 0.4, _azar.randf_range(2.0, alto - 2.0), z + 5.05), _mat_ventana_luz)
			v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		x += ancho + _azar.randf_range(2.0, 9.0)
	# Una torre de agua y una antena de radio con su luz roja, para que la silueta no sea solo cajas
	var metal := Atrezo.color(Color(0.18, 0.17, 0.18), 0.7, 0.4)
	Atrezo.cilindro(self, 4.0, 4.0, 5.0, Vector3(58, 24, -110), metal)
	for p in [Vector3(55, 10.75, -107), Vector3(61, 10.75, -107), Vector3(55, 10.75, -113), Vector3(61, 10.75, -113)]:
		Atrezo.caja(self, Vector3(0.6, 21.5, 0.6), p, metal)
	Atrezo.cilindro(self, 0.3, 1.4, 48.0, Vector3(22, 24, -135), metal, Vector3.ZERO, 6)
	_mat_antena = StandardMaterial3D.new()
	_mat_antena.albedo_color = Color(1.0, 0.15, 0.1)
	_mat_antena.emission_enabled = true
	_mat_antena.emission = Color(1.0, 0.12, 0.08)
	var piloto := Atrezo.esfera(self, 0.7, Vector3(22, 48.6, -135), _mat_antena)
	piloto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- calle: farolas, coche, árboles...

func _crear_calle() -> void:
	# Farolas: [posición, giro, rota]. Las del otro lado miran hacia nosotros.
	_farola(Vector3(5.2, 0.02, -5.4), 0.0, false)  # la de delante, a la derecha: casi siempre bien
	_farola(Vector3(-2.0, 0.02, -13.6), PI, false)  # junto a los botones: parpadea a menudo
	_farola(Vector3(17.5, 0.02, -13.6), PI, true)  # medio rota
	_farola(Vector3(32.0, 0.02, -5.4), 0.0, false)
	# Coche abandonado en la calle, árboles secos, contenedor, barriles, vallas
	Atrezo.coche(self, Vector3(-3.5, 0.0, -11.2), 0.12)
	Atrezo.coche(self, Vector3(23.0, 0.0, -7.8), PI + 0.3, "camioneta")
	Atrezo.arbol_seco(self, Vector3(9.5, 0.02, -14.0), 7)
	Atrezo.arbol_seco(self, Vector3(-17.0, 0.02, -14.2), 11)
	Atrezo.arbol_seco(self, Vector3(13.0, 0.0, -2.5), 3)
	Atrezo.contenedor(self, Vector3(2.0, 0.02, -13.6), PI, 4)
	Atrezo.barril(self, Vector3(7.2, 0.02, -5.0), 2)
	Atrezo.neumaticos(self, Vector3(-11.0, 0.02, -5.2), 5)
	Atrezo.arbusto(self, Vector3(8.5, 0.0, -1.0), 9)
	Atrezo.arbusto(self, Vector3(-6.0, 0.0, -2.0), 12)
	Atrezo.roca(self, Vector3(3.0, 0.0, -1.2), 6)
	for i in 4:  # valla de madera (conectar: norte, sur, este, oeste)
		Atrezo.valla(self, Vector3(10.0 + i, 0.0, -3.6), [false, false, i < 3, i > 0], i + 1)
	_crear_propaganda()
	# Los cuerpos de choque de las piezas no hacen falta en el menú
	for cuerpo in find_children("*", "StaticBody3D", true, false):
		cuerpo.queue_free()
	for cuerpo in find_children("*", "RigidBody3D", true, false):
		cuerpo.freeze = true  # barriles y neumáticos: quietos (aquí no hay suelo con física)


## Valla iluminada, columna de afiches, altavoz, carteles en las fachadas y, al fondo, la planta que "no explotó".
func _crear_propaganda() -> void:
	var valla := Afiches.modelo(self, "valla", Vector3(11.5, 0.0, -14.6), -0.12)
	Afiches.crear(valla, "vallas", 0, 4.0, 0.22, 0.5, 3.0, 0.75).position = Vector3(0, 4.5, 0.12)
	var foco := SpotLight3D.new()
	foco.position = Vector3(0, 2.4, 3.2)
	foco.rotation.x = 0.55
	foco.light_color = COLOR_FAROLA
	foco.light_energy = 2.2
	foco.spot_range = 9.0
	foco.spot_angle = 55.0
	valla.add_child(foco)
	var columna := Afiches.modelo(self, "columna", Vector3(2.75, 0.02, -4.9), 0.0)
	for i in 4:
		var c := Afiches.crear_curvo(columna, [3, 19, 1, 22][i], 1.28, 0.612, 0.3, 5.0 + i)
		c.position.y = 1.62 + (0.05 if i % 2 else 0.0)
		c.rotation.y = -0.45 + i * 1.6
	Afiches.modelo(self, "altavoz", Vector3(7.9, 0.02, -5.6), -0.35)
	for d in [[0, -5.0], [2, -3.9], [10, 4.6], [13, 5.65], [8, 20.0], [11, 21.1]]:
		Afiches.crear(self, "afiches", d[0], 1.35, 0.5, 0.6, float(d[1])).position = Vector3(d[1], 1.55, -14.93)
	# La planta: torres de enfriamiento y el reactor roto con su resplandor verde
	var hormigon := Atrezo.mat("hormigon", Color(0.34, 0.33, 0.36), 0.12, true)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 13:
		var h := j / 12.0
		var r := 11.0 * sqrt(0.36 + pow((h - 0.72) * 1.15, 2.0))
		for i in 29:
			var a := TAU * i / 28.0
			st.set_uv(Vector2(i / 28.0, h))
			st.add_vertex(Vector3(cos(a) * r, h * 34.0, sin(a) * r))
	for j in 12:
		for i in 28:
			var k := j * 29 + i
			for n in [k, k + 29, k + 1, k + 1, k + 29, k + 30]:
				st.add_index(n)
	st.generate_normals()
	var torre := st.commit()
	for p in [Vector3(33, 0, -118), Vector3(72, 0, -128)]:
		var t := MeshInstance3D.new()
		t.mesh = torre
		t.material_override = hormigon
		t.position = p
		add_child(t)
	Atrezo.caja(self, Vector3(17, 15, 14), Vector3(52, 7.5, -122), hormigon)
	Atrezo.caja(self, Vector3(7, 9, 12), Vector3(47, 19, -122), hormigon, Vector3(0, 0, 0.08))
	Atrezo.cilindro(self, 0.9, 1.3, 42.0, Vector3(59.5, 21, -120), hormigon, Vector3.ZERO, 10)
	var verde := ShaderMaterial.new()
	verde.shader = load("res://scripts/menus/resplandor_planta.gdshader")
	var halo := _plano(verde, Vector3(53, 30, -116), Vector2(70, 60))
	halo.rotation = Vector3(PI / 2.0, 0, 0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _farola(pos: Vector3, giro: float, rota: bool) -> void:
	var soporte := Node3D.new()
	add_child(soporte)
	Atrezo.farola(soporte, pos, giro)
	var luz: SpotLight3D = soporte.find_children("*", "SpotLight3D", true, false)[0]
	luz.remove_from_group("farolas")
	luz.distance_fade_enabled = false
	luz.light_color = COLOR_FAROLA
	luz.spot_range = 11.0
	luz.spot_angle = 52.0
	luz.spot_angle_attenuation = 1.2
	luz.shadow_enabled = pos.z > -8.0  # solo la de delante hace sombra (las sombras cuestan)
	var bombilla: StandardMaterial3D = luz.get_meta("bombilla")
	var cono := MeshInstance3D.new()
	cono.mesh = _malla_cono
	cono.material_override = _mat_cono
	cono.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cono.position = luz.global_position - Vector3(0, 1.6, 0)
	add_child(cono)
	farolas.append({"luz": luz, "bombilla": bombilla, "cono": cono, "energia": 3.2, "rota": rota,
		"espera": _azar.randf_range(1.5, 6.0), "pasos": []})


# ---------------------------------------------------------------- bruma

func _crear_bruma() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(26, 4.5)
	for i in 5:
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = _mat_bruma
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(_azar.randf_range(-30, 30), 1.0, -6.0 - i * 4.5)
		mi.set_instance_shader_parameter("opacidad", _azar.randf_range(0.07, 0.13))
		add_child(mi)
		brumas.append([mi, _azar.randf_range(0.25, 0.6) * (1 if i % 2 == 0 else -1)])


# ---------------------------------------------------------------- infectados

func _crear_zombis() -> void:
	_zombi(Vector3(1.0, 0.0, ACERA_Z), 1.0, VELOCIDAD_ZOMBI, -8.0, 17.0, true)
	_zombi(Vector3(14.0, 0.02, -13.4), -1.0, VELOCIDAD_ZOMBI * 0.7, -6.0, 26.0, false)


func _zombi(pos: Vector3, dir: float, velocidad: float, desde: float, hasta: float, con_voz: bool) -> void:
	var z := CharacterBody3D.new()
	z.set_script(load(ENEMIGO))
	z.position = pos
	add_child(z)
	z.set_physics_process(false)  # aquí no piensa: solo anda de un lado al otro
	z.remove_from_group("enemigos")  # que no lo cuenten la radio, los sonidos ni el online
	z.collision_layer = 0
	z.collision_mask = 0
	z.modelo.rotation.y = -PI / 2.0 * dir
	var voz: AudioStreamPlayer3D = null
	if con_voz and not _sonidos.is_empty():
		voz = AudioStreamPlayer3D.new()
		voz.position = Vector3(0, 1.55, 0)
		voz.volume_db = VOLUMEN_ZOMBI
		voz.unit_size = 6.0
		voz.max_db = VOLUMEN_ZOMBI + 4.0
		z.add_child(voz)
	zombis.append({"cuerpo": z, "dir": dir, "velocidad": velocidad, "desde": desde, "hasta": hasta,
		"giro": 0.0, "voz": voz, "espera": _azar.randf_range(2.0, 5.0)})


# ---------------------------------------------------------------- cada fotograma

func _process(delta: float) -> void:
	tiempo += delta
	# La cámara "respira": se mece muy poco, para que la imagen no esté congelada
	camara.rotation_degrees.y = 4.0 + sin(tiempo * 0.13) * 0.8
	camara.rotation_degrees.x = 11.0 + sin(tiempo * 0.21) * 0.25
	for f in farolas:
		_animar_farola(f, delta)
	_mat_antena.emission_energy_multiplier = 4.0 if fmod(tiempo, 2.4) < 0.5 else 0.05
	for b in brumas:
		var mi: MeshInstance3D = b[0]
		mi.position.x += b[1] * delta
		if mi.position.x > 45.0:
			mi.position.x = -45.0
		elif mi.position.x < -45.0:
			mi.position.x = 45.0
	for z in zombis:
		_animar_zombi(z, delta)


## Las farolas están encendidas y de vez en cuando parpadean: una racha de apagones cortos.
## La rota casi no alumbra y a ratos se enciende un instante.
func _animar_farola(f: Dictionary, delta: float) -> void:
	var factor := 1.0
	if f["rota"]:
		factor = 0.12 + 0.05 * sin(tiempo * 23.0)
	var pasos: Array = f["pasos"]
	if not pasos.is_empty():
		pasos[0][0] -= delta
		factor = pasos[0][1]
		if pasos[0][0] <= 0.0:
			pasos.pop_front()
	else:
		f["espera"] -= delta
		if f["espera"] <= 0.0:
			# Nueva racha de parpadeos
			for i in _azar.randi_range(2, 6):
				pasos.append([_azar.randf_range(0.04, 0.16), _azar.randf_range(0.0, 0.25) if not f["rota"] else 1.0])
				pasos.append([_azar.randf_range(0.03, 0.2), 1.0 if not f["rota"] else 0.1])
			f["espera"] = _azar.randf_range(1.5, 4.0) if f["rota"] else _azar.randf_range(3.5, 11.0)
	var luz: SpotLight3D = f["luz"]
	luz.light_energy = f["energia"] * factor
	var bombilla: StandardMaterial3D = f["bombilla"]
	bombilla.emission_energy_multiplier = 0.15 + 3.5 * factor
	var cono: MeshInstance3D = f["cono"]
	cono.set_instance_shader_parameter("fuerza", factor)


func _animar_zombi(z: Dictionary, delta: float) -> void:
	var cuerpo: CharacterBody3D = z["cuerpo"]
	var dir: float = z["dir"]
	if z["giro"] > 0.0:
		# Se da la vuelta despacio en la punta del camino (y se queda un momento quieto)
		z["giro"] -= delta
		var objetivo := -PI / 2.0 * dir
		cuerpo.modelo.rotation.y = lerp_angle(cuerpo.modelo.rotation.y, objetivo, 1.0 - exp(-1.5 * delta))
		cuerpo.velocity = Vector3.ZERO
	else:
		cuerpo.position.x += dir * z["velocidad"] * delta
		cuerpo.velocity = Vector3(dir * z["velocidad"], 0, 0)
		if (dir > 0.0 and cuerpo.position.x > z["hasta"]) or (dir < 0.0 and cuerpo.position.x < z["desde"]):
			z["dir"] = -dir
			z["giro"] = 3.5
	cuerpo._animar(delta)
	# Gemido bajito de vez en cuando
	var voz: AudioStreamPlayer3D = z["voz"]
	if voz:
		z["espera"] -= delta
		if z["espera"] <= 0.0 and not voz.playing:
			voz.stream = _sonidos[_azar.randi() % _sonidos.size()]
			voz.pitch_scale = _azar.randf_range(0.85, 1.0)
			voz.play()
			z["espera"] = _azar.randf_range(7.0, 15.0)
