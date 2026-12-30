extends Node3D
## LUZ, AIRE E IMAGEN (lote 7 de MUNDO_VIVO.md). Tres interruptores en F2:
##   - "cielo":  un cielo de verdad (degradé, sol con halo, nubes que pasan, estrellas) en vez del
##               fondo de un solo color; de día, menos bruma y menos sepia (se ve más lejos y el aire
##               es gris azulado, no marrón); lo lejano toma el color del cielo (perspectiva aérea).
##   - "aire":   rayos de sol en el bosque y con el sol bajo (niebla con volumen), niebla baja por la
##               mañana en las hondonadas, polvo y pelusas flotando a pleno sol, y columnas de humo
##               a lo lejos (algo se quema en el horizonte).
##   - "imagen": acabado de color (sombras un poco frías, luces cálidas, más contraste) y viñeta.
##   - "cielo_noche_ff" (en el menú de Física): el cielo de noche de Freedom Fleet: luna grande con
##               halo, sus estrellas y las nubes iluminadas por la luna. Cuando una nube del cielo
##               tapa la luna, la luz de la luna en el suelo baja (nunca sube: la noche queda igual).
## Las telas al viento (interruptor "telas") están en ambiente.gd.
## mundo_3d.gd llama a aplicar() al final de su cambio de día y noche: esto solo retoca lo que
## él ya calculó, así que apagando todo queda exactamente como antes.

const SEPARACION_HUMO := 260.0  # cada cuánto puede haber una columna de humo (una de cada tres celdas)
const HUMO_CERCA := 90.0
const HUMO_LEJOS := 330.0
const COLUMNAS := 4

const CENIT_DIA := Color(0.33, 0.45, 0.6)
const CENIT_NOCHE := Color(0.004, 0.006, 0.014)

var mundo: Node  # mundo_3d.gd
var cielo: Sky
var mat_cielo := ShaderMaterial.new()
var polvo: GPUParticles3D
var _proceso_polvo := ParticleProcessMaterial.new()
var humos: Array[GPUParticles3D] = []
var _mat_humo := StandardMaterial3D.new()
var vineta: CanvasLayer
var _correccion: GradientTexture1D
var _con_cielo := false
var _con_imagen := false
var _bosque := 0.0  # cuánto bosque hay alrededor del jugador (0 a 1), para los rayos de sol
var _abierto := 0.0  # cuánto campo abierto (pradera, secarral, campo)
var _reloj := 0.0
var _ruido_cielo: NoiseTexture2D
var _img_ruido: Image  # la misma textura de las nubes del cielo, para saber si una tapa la luna
var _con_ff := false
## Cuánto tapan las nubes a la luna ahora (0 nada, 1 todo), suavizado: la luz baja y sube de a poco.
var tapa_luna := 0.0

## La luna del cielo no sube más que esto (grados): la luz de verdad viene de 55°, y tan alta en
## primera persona no se ve. Misma dirección (rumbo), un poco más baja.
const LUNA_ALTURA_MAX := 32.0
## Con la luna tapada del todo, cuánta luz de luna queda (0,3 = el 30 %).
const LUNA_TAPADA := 0.3
## Las noches de Freedom Fleet con luna: cuántas estrellas.
const FF_ESTRELLAS := 0.6
## Luz de borde: cuánto da la luna y cuánto una lámpara que esté detrás.
const BORDE_LUNA := 3.0
const BORDE_LAMPARA := 0.6


func configurar(p_mundo: Node) -> void:
	mundo = p_mundo
	name = "Aire"
	# --- Cielo
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.008
	ruido.fractal_octaves = 5
	var tex := NoiseTexture2D.new()
	tex.noise = ruido
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	tex.generate_mipmaps = true
	mat_cielo.shader = load("res://shaders/cielo.gdshader")
	mat_cielo.set_shader_parameter("ruido", tex)
	_ruido_cielo = tex
	mat_cielo.set_shader_parameter("mapa_estrellas", _estrellas_ff())
	cielo = Sky.new()
	cielo.sky_material = mat_cielo
	cielo.radiance_size = Sky.RADIANCE_SIZE_64
	cielo.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	# --- Corrección de color: curva por canal (sombras un pelo frías, luces cálidas, contraste suave)
	var g := Gradient.new()
	g.set_color(0, Color(0.012, 0.018, 0.03))
	g.set_color(1, Color(1.0, 0.985, 0.95))
	g.add_point(0.25, Color(0.2, 0.215, 0.23))
	g.add_point(0.5, Color(0.5, 0.5, 0.49))
	g.add_point(0.75, Color(0.79, 0.775, 0.75))
	_correccion = GradientTexture1D.new()
	_correccion.gradient = g
	_correccion.width = 256
	vineta = CanvasLayer.new()
	vineta.layer = -5  # encima del 3D, debajo del HUD
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mv := ShaderMaterial.new()
	mv.shader = load("res://shaders/vineta.gdshader")
	rect.material = mv
	vineta.add_child(rect)
	vineta.visible = false
	add_child(vineta)
	_crear_polvo()
	_crear_humo()


func _process(delta: float) -> void:
	_reloj -= delta
	if _reloj > 0.0 or mundo.jugador == null:
		return
	_reloj = 1.0
	var p: Vector3 = mundo.jugador.global_position
	var mg: Node = mundo.mundo_grande
	var bosque := 0
	var abierto := 0
	if mg:
		for d in [Vector2.ZERO, Vector2(16, 0), Vector2(-16, 0), Vector2(0, 16), Vector2(0, -16)]:
			var b: String = mg.bioma(p.x + d.x, p.z + d.y)
			if b == "bosque":
				bosque += 1
			elif b in ["pradera", "secarral", "campo"]:
				abierto += 1
	_bosque = bosque / 5.0
	_abierto = abierto / 5.0
	_colocar_humo(p)


## Retoca el entorno que acaba de calcular mundo_3d (día y noche, clima). dia: 0 noche, 1 día.
func aplicar(dia: float, luz_clima: float, bruma: float) -> void:
	var e: Environment = mundo.entorno
	var bajo_tierra: bool = mundo.jugador.suelo_y < -1.0
	var hora: float = mundo.reloj.hora()
	# Sol bajo (mañana y tarde): 1 al salir y al ponerse, 0 al mediodía
	var sol_bajo := clampf(1.0 - absf(hora - 13.0) / 7.0, 0.0, 1.0)
	sol_bajo = 1.0 - sol_bajo
	# ---------------- Cielo
	var con_cielo := MundoVivo.on("cielo") and not bajo_tierra
	if con_cielo != _con_cielo:
		_con_cielo = con_cielo
		e.background_mode = Environment.BG_SKY if con_cielo else Environment.BG_COLOR
		e.sky = cielo if con_cielo else null
		e.fog_aerial_perspective = 0.5 if con_cielo else 0.0
		e.fog_sky_affect = 0.35 if con_cielo else 1.0
	if con_cielo:
		# Menos bruma de día (de noche se queda igual: la oscuridad tapa el final del mapa)
		e.fog_density *= lerpf(1.0, 0.5, dia * clampf(1.0 - bruma * 20.0, 0.0, 1.0))
		# Menos sepia: el color de la bruma se va hacia un gris apenas azulado
		var niebla: Color = e.fog_light_color
		var gris := Color(niebla.get_luminance() * 0.97, niebla.get_luminance(), niebla.get_luminance() * 1.04)
		e.fog_light_color = niebla.lerp(gris, 0.6 * dia)
		var cenit := CENIT_NOCHE.lerp(CENIT_DIA, dia)
		var nublado := Color(0.48, 0.5, 0.53) * lerpf(0.06, 1.0, dia)
		cenit = cenit.lerp(nublado, clampf((1.0 - luz_clima) * 1.2, 0.0, 1.0))
		var horizonte: Color = e.fog_light_color.lerp(Color(1.0, 0.62, 0.38), sol_bajo * dia * 0.35 * luz_clima)
		mat_cielo.set_shader_parameter("cenit", cenit)
		mat_cielo.set_shader_parameter("horizonte", horizonte)
		mat_cielo.set_shader_parameter("color_nubes", Color(0.9, 0.88, 0.85).lerp(horizonte, 0.35) * lerpf(0.05, 1.0, dia))
		mat_cielo.set_shader_parameter("nubes", clampf(0.35 + mundo.clima.valor("nubes") * 0.6, 0.0, 1.0))
		mat_cielo.set_shader_parameter("noche", 1.0 - dia)
		mat_cielo.set_shader_parameter("fuerza_sol", dia * luz_clima)
	_cielo_noche_ff(con_cielo, dia, luz_clima)
	_poner_borde(dia, luz_clima, sol_bajo, bajo_tierra)
	_poner_reflejo(con_cielo)
	# ---------------- Aire
	var con_aire := MundoVivo.on("aire") and not bajo_tierra
	if con_aire:
		# Rayos de sol: un poco de niebla con volumen en el bosque y con el sol bajo
		var rayos := dia * luz_clima * (_bosque * 0.025 + sol_bajo * 0.006)
		e.volumetric_fog_density += rayos * lerpf(1.0, 0.3, mundo._dentro_de_casa)
		# Niebla baja de la mañana (de 5 a 10), pegada al suelo en las hondonadas
		var manana := clampf(1.0 - absf(hora - 6.5) / 3.5, 0.0, 1.0)
		e.fog_height = 0.6
		e.fog_height_density += manana * 0.22
	_actualizar_polvo(con_aire, dia, luz_clima)
	for h in humos:
		h.visible = con_aire and h.has_meta("sitio")
		h.emitting = h.visible
	_mat_humo.albedo_color = Color(0.2, 0.19, 0.18, 0.55).lerp(Color(0.02, 0.02, 0.025, 0.5), 1.0 - dia)
	# ---------------- Imagen
	var con_imagen := MundoVivo.on("imagen")
	if con_imagen != _con_imagen:
		_con_imagen = con_imagen
		e.adjustment_color_correction = _correccion if con_imagen else null
		vineta.visible = con_imagen
	if con_imagen:
		e.adjustment_contrast = 1.1
		e.adjustment_saturation += 0.1 * dia * luz_clima
	else:
		e.adjustment_contrast = 1.06


## Vuelve a poner la corrección de color y la viñeta (al apagar tratamiento.gd, que las quita).
func reponer_imagen() -> void:
	mundo.entorno.adjustment_color_correction = _correccion if _con_imagen else null
	vineta.visible = _con_imagen


# ---------------------------------------------------------------- luz de borde y reflejos

## El filo de luz de personajes y animales, y el contraluz de las plantas (shaders/borde.gdshaderinc).
## Bajo techo casi no hay cielo: queda sobre todo el que dan las lámparas.
func _poner_borde(dia: float, luz_clima: float, sol_bajo: float, bajo_tierra: bool) -> void:
	if not Fisica.on("luz_borde"):
		apagar_borde()
		return
	var sol: DirectionalLight3D = mundo.sol
	var luna: DirectionalLight3D = mundo.luna
	var bruma: Color = mundo.entorno.fog_light_color
	var c := bruma * (0.4 * dia) + sol.light_color * (sol.light_energy * 0.16)
	c += luna.light_color * (luna.light_energy * BORDE_LUNA)
	c *= lerpf(1.0, 0.15, mundo._dentro_de_casa) * (0.0 if bajo_tierra else 1.0)
	var hacia := sol.global_basis.z if dia > 0.5 else luna.global_basis.z
	RenderingServer.global_shader_parameter_set("borde_color", Vector3(c.r, c.g, c.b))
	RenderingServer.global_shader_parameter_set("borde_dir", Vector4(hacia.x, hacia.y, hacia.z, BORDE_LAMPARA))
	var s := sol.global_basis.z
	RenderingServer.global_shader_parameter_set("contraluz", Vector4(s.x, s.y, s.z, 1.6 * sol_bajo * dia * luz_clima))


func apagar_borde() -> void:
	RenderingServer.global_shader_parameter_set("borde_color", Vector3.ZERO)
	RenderingServer.global_shader_parameter_set("borde_dir", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("contraluz", Vector4.ZERO)


## El agua usa los mismos colores y nubes que el cielo (shaders/reflejo_cielo.gdshaderinc).
func _poner_reflejo(con_cielo: bool) -> void:
	if mundo.agua == null or mundo.agua.material == null:
		return
	var m: ShaderMaterial = mundo.agua.material
	var si := con_cielo and Fisica.on("reflejo_agua")
	m.set_shader_parameter("reflejo", 1.0 if si else 0.0)
	if si:
		for u in ["cenit", "horizonte", "color_nubes", "nubes"]:
			m.set_shader_parameter(u, mat_cielo.get_shader_parameter(u))
		m.set_shader_parameter("ruido_cielo", _ruido_cielo)


func _exit_tree() -> void:
	apagar_borde()  # el menú y la creación de personaje, como siempre


# ---------------------------------------------------------------- cielo de noche (Freedom Fleet)

## La luna, las estrellas y las nubes con luna (traído de Freedom Fleet, barco/cielo.gd e
## isla_barco.gd). Lo dibuja shaders/cielo.gdshader; acá se le pasa dónde está la luna y cuánto se
## ve. Y la luz de la luna en el suelo baja cuando una nube del cielo pasa por delante.
func _cielo_noche_ff(con_cielo: bool, dia: float, luz_clima: float) -> void:
	var si := con_cielo and Fisica.on("cielo_noche_ff")
	if si != _con_ff:
		_con_ff = si
		mat_cielo.set_shader_parameter("ff", 1.0 if si else 0.0)
	if not si:
		tapa_luna = 0.0
		return
	var noche := 1.0 - dia
	# La luna se ve con la noche cerrada; con el cielo muy cubierto (lluvia, tormenta) se apaga
	var se_ve := smoothstep(0.3, 0.8, noche) * clampf(luz_clima * 1.4 - 0.2, 0.0, 1.0)
	var real: Vector3 = mundo.luna.global_basis.z  # hacia la luna (la luz)
	var rumbo := Vector2(real.x, real.z).normalized()
	var alto := minf(asin(clampf(real.y, -1.0, 1.0)), deg_to_rad(LUNA_ALTURA_MAX))
	var dir := Vector3(rumbo.x * cos(alto), sin(alto), rumbo.y * cos(alto))
	mat_cielo.set_shader_parameter("dir_luna", dir)
	mat_cielo.set_shader_parameter("color_luna", Color(0.9, 0.93, 1.0))
	mat_cielo.set_shader_parameter("luna", se_ve)
	mat_cielo.set_shader_parameter("estrellas", smoothstep(0.3, 0.85, noche) * FF_ESTRELLAS)
	# ¿Una nube del cielo tapa la luna? La misma cuenta que hace el shader en ese punto del cielo.
	var tapa := _nube_en(dir)
	tapa_luna = lerpf(tapa_luna, tapa, minf(1.0, mundo._delta_dia * 1.2))
	# Se suma a la baja por clima que ya hizo mundo_3d (luz_clima): solo baja, nunca sube.
	mundo.luna.light_energy *= lerpf(1.0, LUNA_TAPADA, tapa_luna)


## Cuánto tapan las nubes del cielo en esa dirección (0 a 1), como en shaders/cielo.gdshader.
func _nube_en(d: Vector3) -> float:
	if d.y <= 0.0:
		return 0.0
	if _img_ruido == null:
		_img_ruido = _ruido_cielo.get_image()  # (la textura se arma en otro hilo: hasta que esté, nada)
		if _img_ruido == null:
			return 0.0
		if _img_ruido.is_compressed():
			_img_ruido.decompress()
	var cuantas: float = mat_cielo.get_shader_parameter("nubes")
	var p := Vector2(d.x, d.z) / (d.y + 0.12) * 0.18
	var corre: Vector2 = MundoVivo.nubes_corridas
	var n := _ruido_en(p + corre) * 0.65 + _ruido_en(p * 2.6 + corre * 2.2 + Vector2(0.37, 0.37)) * 0.35
	var tapa := smoothstep(1.0 - cuantas * 0.8 - 0.1, 1.0 - cuantas * 0.8 + 0.22, n)
	return clampf(tapa * smoothstep(0.0, 0.1, d.y), 0.0, 1.0)


## El valor de la textura de ruido en uv (que se repite), mezclando los 4 píxeles de alrededor.
func _ruido_en(uv: Vector2) -> float:
	var w := _img_ruido.get_width()
	var h := _img_ruido.get_height()
	var x := fposmod(uv.x * w - 0.5, w)
	var y := fposmod(uv.y * h - 0.5, h)
	var x0 := int(x)
	var y0 := int(y)
	var fx := x - x0
	var fy := y - y0
	var x1 := (x0 + 1) % w
	var y1 := (y0 + 1) % h
	var a := lerpf(_img_ruido.get_pixel(x0, y0).r, _img_ruido.get_pixel(x1, y0).r, fx)
	var b := lerpf(_img_ruido.get_pixel(x0, y1).r, _img_ruido.get_pixel(x1, y1).r, fx)
	return lerpf(a, b, fy)


## Las estrellas de Freedom Fleet (isla_barco.gd _stars, hecho por Pablo): 2600 puntitos en una
## textura del cielo entero, más juntos hacia arriba, casi ninguno cerca del horizonte, y algunos
## (el 12 %) más grandes, con una crucecita.
static func _estrellas_ff() -> ImageTexture:
	var w := 2048
	var h := 1024
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for k in 2600:
		var y := int(pow(rng.randf(), 1.4) * h * 0.46)
		var x := rng.randi() % w
		var b := rng.randf_range(0.35, 1.0)
		var col := Color(b, b, b * rng.randf_range(0.9, 1.1), 1.0)
		img.set_pixel(x, y, col)
		if rng.randf() < 0.12:
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				img.set_pixel(posmod(x + d.x, w), clampi(y + d.y, 0, h - 1), col * 0.6)
	return ImageTexture.create_from_image(img)


# ---------------------------------------------------------------- polvo

## Puntitos de polvo y pelusas que flotan a pleno sol alrededor del jugador (de noche, nada).
func _crear_polvo() -> void:
	polvo = GPUParticles3D.new()
	polvo.name = "Polvo"
	polvo.amount = 260
	polvo.lifetime = 10.0
	polvo.preprocess = 10.0
	polvo.visibility_aabb = AABB(Vector3(-16, -6, -16), Vector3(32, 12, 32))
	var pm := _proceso_polvo
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(13, 3.0, 13)
	pm.direction = Vector3(1, 0.2, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.12
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 2.5
	pm.turbulence_influence_min = 0.02
	pm.turbulence_influence_max = 0.06
	pm.scale_min = 0.5
	pm.scale_max = 1.5
	var rampa := Gradient.new()
	rampa.set_color(0, Color(1, 1, 1, 0))
	rampa.add_point(0.2, Color(1, 1, 1, 1))
	rampa.add_point(0.8, Color(1, 1, 1, 1))
	rampa.set_color(rampa.get_point_count() - 1, Color(1, 1, 1, 0))
	var rt := GradientTexture1D.new()
	rt.gradient = rampa
	pm.color_ramp = rt
	polvo.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.025, 0.025)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.0, 0.95, 0.82, 0.55)
	m.albedo_texture = _textura_blanda(16)
	quad.material = m
	polvo.draw_pass_1 = quad
	polvo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	polvo.emitting = false
	add_child(polvo)


func _actualizar_polvo(si: bool, dia: float, luz_clima: float) -> void:
	var cuanto: float = dia * luz_clima * (0.35 + _abierto * 0.65) * (1.0 - mundo._dentro_de_casa)
	if not si or cuanto < 0.05 or mundo.clima.valor("lluvia") > 0.1:
		polvo.emitting = false
		return
	var p: Vector3 = mundo.jugador.global_position
	polvo.global_position = p + Vector3(0, 1.8, 0)
	polvo.amount_ratio = cuanto
	var v: Vector2 = MundoVivo.viento_direccion * (0.1 + MundoVivo.viento_fuerza * 0.5)
	_proceso_polvo.gravity = Vector3(v.x, 0.01, v.y)
	polvo.emitting = true


# ---------------------------------------------------------------- humo lejano

func _crear_humo() -> void:
	_mat_humo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_humo.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_mat_humo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_humo.vertex_color_use_as_albedo = true
	_mat_humo.albedo_texture = _textura_blanda(64, true)
	_mat_humo.albedo_color = Color(0.2, 0.19, 0.18, 0.55)
	_mat_humo.disable_receive_shadows = true
	var quad := QuadMesh.new()
	quad.size = Vector2(5, 5)
	quad.material = _mat_humo
	for i in COLUMNAS:
		var h := GPUParticles3D.new()
		h.name = "Humo%d" % i
		h.amount = 46
		h.lifetime = 26.0
		h.preprocess = 26.0
		h.visibility_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 90, 120))
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 1.5
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 8.0
		pm.initial_velocity_min = 2.2
		pm.initial_velocity_max = 3.2
		pm.damping_min = 0.04
		pm.damping_max = 0.08
		pm.gravity = Vector3(0.6, 0.1, 0.4)
		pm.angle_min = 0.0
		pm.angle_max = 360.0
		pm.angular_velocity_min = -8.0
		pm.angular_velocity_max = 8.0
		pm.scale_min = 0.8
		pm.scale_max = 1.3
		var crece := Curve.new()
		crece.add_point(Vector2(0, 0.6))
		crece.add_point(Vector2(1, 4.5))
		var ct := CurveTexture.new()
		ct.curve = crece
		pm.scale_curve = ct
		var rampa := Gradient.new()
		rampa.set_color(0, Color(1, 1, 1, 0))
		rampa.add_point(0.08, Color(0.75, 0.72, 0.7, 1))
		rampa.add_point(0.5, Color(1, 1, 1, 0.7))
		rampa.set_color(rampa.get_point_count() - 1, Color(1.25, 1.25, 1.25, 0))
		var rt := GradientTexture1D.new()
		rt.gradient = rampa
		pm.color_ramp = rt
		h.process_material = pm
		h.draw_pass_1 = quad
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.visible = false
		h.emitting = false
		humos.append(h)
		add_child(h)


## Las columnas de humo están fijas en el mundo: una de cada tres celdas de 260 m tiene una, en un
## punto al azar de la celda (fuera del barrio y de los lagos). Se ven las que quedan entre 90 y
## 330 m del jugador, como mucho 4 a la vez.
func _colocar_humo(p: Vector3) -> void:
	var mg: Node = mundo.mundo_grande
	if mg == null:
		return
	var sitios: Array = []
	var c0 := Vector2i(floori(p.x / SEPARACION_HUMO), floori(p.z / SEPARACION_HUMO))
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var c := c0 + Vector2i(dx, dz)
			var h := absi(hash(c * 7 + Vector2i(13, 5)))
			if h % 3 != 0:
				continue
			var s := Vector3((c.x + 0.15 + (h % 997) / 997.0 * 0.7) * SEPARACION_HUMO, 0, (c.y + 0.15 + (h / 997 % 991) / 991.0 * 0.7) * SEPARACION_HUMO)
			var lejos := Vector2(s.x - p.x, s.z - p.z).length()
			if lejos < HUMO_CERCA or lejos > HUMO_LEJOS or mg.barrio.grow(30.0).has_point(Vector2(s.x, s.z)) or mg.bioma(s.x, s.z) == "lago":
				continue
			s.y = MundoVivo.altura(s)
			sitios.append([lejos, s])
	sitios.sort_custom(func(a, b): return a[0] < b[0])
	# Las columnas que ya están en un sitio que sigue valiendo no se tocan (no "saltan")
	var libres: Array[GPUParticles3D] = []
	var usados: Array = []
	for h in humos:
		var vale := false
		if h.has_meta("sitio"):
			for s in sitios.slice(0, COLUMNAS):
				if s[1].distance_to(h.get_meta("sitio")) < 1.0:
					vale = true
					usados.append(s[1])
		if not vale:
			h.remove_meta("sitio")
			libres.append(h)
	for s in sitios.slice(0, COLUMNAS):
		if libres.is_empty():
			break
		if usados.any(func(u): return u.distance_to(s[1]) < 1.0):
			continue
		var h: GPUParticles3D = libres.pop_back()
		h.set_meta("sitio", s[1])
		h.global_position = s[1]
		h.restart()
	# El viento tuerce las columnas
	var v: Vector2 = MundoVivo.viento_direccion * (0.3 + MundoVivo.viento_fuerza * 1.6)
	for h in humos:
		(h.process_material as ParticleProcessMaterial).gravity = Vector3(v.x, 0.12, v.y)


## Un círculo blanco que se desvanece hacia el borde; con "nube", además con grumos de ruido.
func _textura_blanda(tam: int, nube := false) -> ImageTexture:
	var img := Image.create(tam, tam, false, Image.FORMAT_RGBA8)
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.09
	for y in tam:
		for x in tam:
			var d := Vector2(x + 0.5 - tam / 2.0, y + 0.5 - tam / 2.0).length() / (tam / 2.0)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			if nube:
				a *= clampf(0.55 + ruido.get_noise_2d(x, y) * 0.9, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
