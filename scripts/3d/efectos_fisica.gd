extends Node3D
## EFECTOS DE LA FÍSICA NUEVA: todo lo que hace que un golpe o una frenada "se sienta".
## Vive dentro del mundo (mundo_3d.gd lo crea) y lo usan el coche, la bici, el jugador y los objetos.
##   - Cámara: temblor por "trauma" (técnica de Squirrel Eiserloh, GDC 2016: temblor = trauma²
##     con ruido suave), apertura del campo de visión con la velocidad y una micro-pausa
##     ("hitstop") de unas centésimas en los golpes fuertes.
##   - Partículas: chispas al rozar chapa contra pared y polvo/tierra al derrapar.
##   - Marcas de frenada: tiras oscuras en el suelo que se van borrando.
##   - Sonidos: golpes en el sitio del golpe (3D) y ayudas para crear bucles (motor, ruedas...).
## Todo respeta los interruptores de Fisica ("camara", "efectos", "sonido").

const CARPETA_SFX := "res://assets/audio/sfx/"
const MAX_TRAMOS := 900  # trozos de marca de frenada que se guardan (los más viejos se borran)
const VIDA_MARCA := 40.0  # segundos que tarda una marca en desaparecer

var trauma := 0.0  # 0..1: cuánto tiembla la cámara (baja solo)
var empuje_fov := 0.0  # grados extra de campo de visión (lo piden los vehículos según la velocidad)
var _fov_cuando := -10.0
var _fov_suave := 0.0
var _ruido := FastNoiseLite.new()
var _t := 0.0
var _en_pausa := false
var _sonidos := {}  # nombre -> AudioStream (cargados una vez)
var _voces: Array[AudioStreamPlayer3D] = []  # reproductores reutilizables para golpes
var _chispas: Array[GPUParticles3D] = []
var _polvos: Array[GPUParticles3D] = []
var _sangres: Array[GPUParticles3D] = []
var _siguiente_sangre := 0
var _siguiente_chispa := 0
var _siguiente_polvo := 0
var _marcas_malla: ImmediateMesh
var _marcas: Array = []  # [a_izq, a_der, b_izq, b_der, nacimiento, fuerza]
var _ultimo_punto := {}  # id de rueda -> [posición, tiempo]
var _marcas_sucias := false
var _ultima_vez_marcas := 0.0


func _ready() -> void:
	add_to_group("efectos_fisica")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ruido.seed = 11
	_ruido.frequency = 1.0
	_ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	for i in 10:
		var v := AudioStreamPlayer3D.new()
		v.bus = &"Master"
		v.unit_size = 6.0
		v.max_distance = 60.0
		v.attenuation_filter_cutoff_hz = 9000.0
		add_child(v)
		_voces.append(v)
	for i in 6:
		_chispas.append(_crear_chispas())
		_polvos.append(_crear_polvo())
	var gota := _malla_gota()
	for i in 5:
		_sangres.append(_crear_sangre(gota))
	var mi := MeshInstance3D.new()
	_marcas_malla = ImmediateMesh.new()
	mi.mesh = _marcas_malla
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 1, 1, 1)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	add_child(mi)


## El efecto más fácil de pedir: un vistazo a dónde está (para los demás scripts).
static func de(nodo: Node) -> Node:
	return nodo.get_tree().get_first_node_in_group("efectos_fisica") if nodo.is_inside_tree() else null


# ------------------------------------------------------------------ cámara
## Añade "trauma" (0..1). Un roce: 0.1 · un golpe fuerte: 0.5 · un choque brutal: 0.9.
func sacudir(cantidad: float) -> void:
	if not Fisica.on("camara"):
		return
	trauma = clampf(trauma + cantidad, 0.0, 1.0)


## Micro-pausa del juego en un golpe fuerte (de 0.03 a 0.12 s): el impacto "pesa".
func pausa_impacto(segundos: float) -> void:
	if not Fisica.on("camara") or _en_pausa:
		return
	_en_pausa = true
	Engine.time_scale = 0.06
	await get_tree().create_timer(clampf(segundos, 0.02, 0.15), true, false, true).timeout
	Engine.time_scale = 1.0
	_en_pausa = false


## Un vehículo pide abrir la cámara unos grados (cada fotograma mientras va rápido).
func pedir_fov(grados: float) -> void:
	empuje_fov = grados
	_fov_cuando = Time.get_ticks_msec() / 1000.0


## La llama el mundo después de colocar la cámara: le suma el temblor y el campo de visión.
func aplicar_a_camara(camara: Camera3D, delta: float) -> void:
	_t += delta
	trauma = maxf(0.0, trauma - 0.9 * delta)
	var reciente := Time.get_ticks_msec() / 1000.0 - _fov_cuando < 0.15
	var objetivo := empuje_fov if Fisica.on("camara") and reciente else 0.0
	_fov_suave = lerpf(_fov_suave, objetivo, 1.0 - exp(-5.0 * delta))
	camara.fov += _fov_suave
	if trauma <= 0.0 or not Fisica.on("camara"):
		return
	var s := trauma * trauma
	var f := 22.0
	var giro := Vector3(_ruido.get_noise_2d(_t * f, 0.0), _ruido.get_noise_2d(_t * f, 100.0), _ruido.get_noise_2d(_t * f, 200.0))
	camara.rotate_object_local(Vector3.RIGHT, giro.x * s * 0.045)
	camara.rotate_object_local(Vector3.UP, giro.y * s * 0.045)
	camara.rotate_object_local(Vector3.FORWARD, giro.z * s * 0.06)
	camara.global_position += camara.global_basis * Vector3(giro.y, giro.x, 0.0) * s * 0.12


# ------------------------------------------------------------------ sonido
func sonido(nombre: String) -> AudioStream:
	if _sonidos.has(nombre):
		return _sonidos[nombre]
	var ruta := CARPETA_SFX + nombre + ".wav"
	var s: AudioStream = load(ruta) if ResourceLoader.exists(ruta) else null
	_sonidos[nombre] = s
	return s


## Un golpe que suena una vez en un punto del mundo. volumen 0..1, tono ~1.
func sonar(nombre: String, punto: Vector3, volumen := 1.0, tono := 1.0) -> void:
	if not Fisica.on("sonido") or volumen <= 0.01:
		return
	var s := sonido(nombre)
	if s == null:
		return
	var voz: AudioStreamPlayer3D = null
	for v in _voces:
		if not v.playing:
			voz = v
			break
	if voz == null:
		voz = _voces[0]
	voz.stream = s
	voz.global_position = punto
	voz.volume_db = linear_to_db(clampf(volumen, 0.0, 1.5))
	voz.pitch_scale = clampf(tono * randf_range(0.94, 1.06), 0.3, 3.0)
	voz.play()


## Uno de varios sonidos parecidos al azar ("arbol_golpe" → arbol_golpe_1, _2...), para que no
## suene siempre igual.
func sonar_uno(base: String, cuantos: int, punto: Vector3, volumen := 1.0, tono := 1.0) -> void:
	sonar("%s_%d" % [base, randi() % cuantos + 1], punto, volumen, tono)


## ¿Contra qué se ha chocado? Mira el objeto y sus padres: "arbol", "auto", "bici", "cuerpo",
## "objeto" (barriles, neumáticos) o "pared" (todo lo demás: paredes, vallas, ruinas).
static func material_de(otro: Object) -> String:
	var n := otro as Node
	for i in 5:
		if n == null:
			break
		if n.is_in_group("arboles"):
			return "arbol"
		if n.is_in_group("vehiculos"):
			return "auto"
		if n.is_in_group("bicis"):
			return "bici"
		if n.is_in_group("enemigos") or n.is_in_group("jugador"):
			return "cuerpo"
		if n is RigidBody3D:
			return "objeto"
		n = n.get_parent()
	return "pared"


## El sonido de un choque de un vehículo ("auto" o "bici") contra algo, según lo fuerte (m/s
## contra el obstáculo) y el material. Cada golpe mezcla dos capas: el obstáculo y el vehículo.
##   árbol: golpe sordo de madera y hojas que se sacuden (nada de metal)
##   pared: golpe seco del muro + la chapa (o el cuadro de la bici) según lo fuerte
func choque_vehiculo(quien: String, material: String, impacto: float, punto: Vector3) -> void:
	var f := clampf(impacto / 12.0, 0.0, 1.0)  # 0: un toque · 1: un golpe muy fuerte
	match material:
		"arbol":
			sonar_uno("arbol_golpe", 3, punto, 0.35 + 0.65 * f, 0.9 - f * 0.15)
			sonar("arbol_hojas", punto + Vector3.UP * 2.0, 0.25 + 0.6 * f)
		"cuerpo":
			sonar("cuerpo_golpe", punto, 0.4 + 0.6 * f)
		"pared":
			sonar_uno("pared_golpe", 2, punto, 0.3 + 0.6 * f, 0.85)
		"objeto":
			pass  # el barril o los neumáticos ya suenan solos (objeto_empujable.gd)
	if material == "arbol" or material == "pared" or material == "auto":
		var capa := 0.45 if material == "arbol" else 1.0  # contra un árbol manda la madera
		if quien == "auto":
			if impacto < 4.0:
				sonar_uno("choque_auto_leve", 2, punto, (0.35 + impacto * 0.1) * capa)
			elif impacto < 9.0:
				sonar_uno("choque_auto_medio", 2, punto, (0.55 + (impacto - 4.0) * 0.06) * capa)
			else:
				sonar_uno("choque_auto_fuerte", 2, punto, 0.9 * capa)
		elif impacto > 2.0:
			sonar_uno("bici_choque", 2, punto, (0.25 + 0.6 * f) * capa, 1.05)


## Un vehículo ("auto" o "bici") contra un infectado: el cuerpo (golpe sordo) más la chapa que se hunde
## (o el cuadro de la bici), y sangre y polvo. nivel: "suave", "medio", "fuerte" o "pisado" (ver enemigo_3d.gd).
func atropello(quien: String, nivel: String, golpe: float, punto: Vector3, hacia: Vector3) -> void:
	var f := clampf(golpe / 12.0, 0.0, 1.0)
	match nivel:
		"suave":
			sonar_uno("atropello_suave", 2, punto, 0.6 + f)
		"medio":
			sonar_uno("atropello_medio", 2, punto, 0.95 + 0.4 * f)
			sangre(punto, hacia, 0.35)
			polvo(Vector3(punto.x, punto.y - 0.5, punto.z), 0.5)
		"fuerte":
			sonar_uno("atropello_fuerte", 2, punto, 1.2 + 0.3 * f, 1.0 - 0.08 * f)
			sangre(punto, hacia, 1.0)
			polvo(Vector3(punto.x, punto.y - 0.5, punto.z), 1.0)
		"pisado":
			sonar("atropello_pisado", punto, 0.7 + 0.4 * f)
			sangre(punto, hacia, 0.3)
	if quien == "bici":
		if nivel == "medio" or nivel == "fuerte":
			sonar_uno("bici_choque", 2, punto, 0.5 + 0.4 * f, 1.05)
	elif nivel == "medio":
		sonar_uno("choque_auto_leve", 2, punto, 0.5 + 0.3 * f, 0.9)
	elif nivel == "fuerte":
		sonar_uno("choque_auto_medio", 2, punto, 0.55 + 0.3 * f, 0.92)


## Un bucle (motor, ruedas, viento...) pegado a un nodo. Empieza en silencio.
static func crear_bucle(padre: Node3D, nombre: String, alcance := 40.0, bus := &"Master") -> AudioStreamPlayer3D:
	return crear_bucle_de(padre, CARPETA_SFX + nombre + ".wav", alcance, bus)


## Un bucle desde cualquier archivo (ruta completa), que se repite ENTERO. Ojo: el final NO se puede sacar
## de data.size()/2, porque los .wav se importan comprimidos (QOA) y así solo se repetía el primer 20 %
## del sonido (el motor del auto era un pedacito de 0,2 s en círculo: por eso se notaba tanto).
static func crear_bucle_de(padre: Node3D, ruta: String, alcance := 20.0, bus := &"Master") -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = bus
	p.unit_size = 5.0
	p.max_distance = alcance
	p.volume_db = -80.0
	if bus != &"Master":
		p.max_db = 0.0             # pegado a la cámara no suena más fuerte de lo que se pide
		p.panning_strength = 0.35  # al mirar a los lados no salta de una oreja a la otra
	if ResourceLoader.exists(ruta):
		var s: AudioStreamWAV = (load(ruta) as AudioStreamWAV).duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
		p.stream = s
	padre.add_child(p)
	return p


## Un canal de sonido con un filtro que apaga los agudos por encima de "corte" (se crea una sola vez).
static func canal_con_filtro(nombre: StringName, corte: float, volumen_db := 0.0) -> StringName:
	if AudioServer.get_bus_index(nombre) < 0:
		var i := AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, nombre)
		AudioServer.set_bus_send(i, &"Master")
		AudioServer.set_bus_volume_db(i, volumen_db)
		var filtro := AudioEffectLowPassFilter.new()
		filtro.cutoff_hz = corte
		filtro.resonance = 0.4
		AudioServer.add_bus_effect(i, filtro)
	return nombre


static func corte_de_canal(nombre: StringName, corte: float) -> void:
	var i := AudioServer.get_bus_index(nombre)
	if i >= 0:
		(AudioServer.get_bus_effect(i, 0) as AudioEffectLowPassFilter).cutoff_hz = corte


## Ajusta un bucle: volumen 0..1 (suave) y tono. Si el sonido está apagado, calla.
static func ajustar_bucle(p: AudioStreamPlayer3D, volumen: float, tono: float, delta: float) -> void:
	if p == null or p.stream == null:
		return
	var v := volumen if Fisica.on("sonido") else 0.0
	var actual := db_to_linear(p.volume_db)
	actual = lerpf(actual, v, 1.0 - exp(-10.0 * delta))
	p.volume_db = linear_to_db(maxf(actual, 0.0001))
	p.pitch_scale = clampf(tono, 0.2, 4.0)
	if actual > 0.003 and not p.playing:
		p.play(randf() * 0.5)
	elif actual <= 0.003 and p.playing:
		p.stop()


# ------------------------------------------------------------------ partículas
func chispas(punto: Vector3, normal: Vector3, fuerza: float) -> void:
	if not Fisica.on("efectos"):
		return
	var p := _chispas[_siguiente_chispa]
	_siguiente_chispa = (_siguiente_chispa + 1) % _chispas.size()
	p.global_position = punto
	var mat := p.process_material as ParticleProcessMaterial
	mat.direction = (normal + Vector3.UP * 0.6).normalized()
	p.amount_ratio = clampf(fuerza, 0.15, 1.0)
	p.restart()


func polvo(punto: Vector3, fuerza: float, color := Color(0.45, 0.4, 0.33)) -> void:
	if not Fisica.on("efectos"):
		return
	var p := _polvos[_siguiente_polvo]
	_siguiente_polvo = (_siguiente_polvo + 1) % _polvos.size()
	p.global_position = punto
	(p.process_material as ParticleProcessMaterial).color = Color(color, 0.35)
	p.amount_ratio = clampf(fuerza, 0.2, 1.0)
	p.restart()


## Gotas que saltan en la dirección del golpe (a es fuerza 0..1).
func sangre(punto: Vector3, hacia: Vector3, a: float) -> void:
	if not Fisica.on("efectos"):
		return
	var p := _sangres[_siguiente_sangre]
	_siguiente_sangre = (_siguiente_sangre + 1) % _sangres.size()
	p.global_position = punto
	var mat := p.process_material as ParticleProcessMaterial
	mat.direction = (Vector3(hacia.x, 0.0, hacia.z).normalized() + Vector3.UP * 0.7).normalized()
	var v := Vector2(hacia.x, hacia.z).length()
	mat.initial_velocity_min = 1.0 + v * 0.3
	mat.initial_velocity_max = 2.5 + v * 0.9
	p.amount_ratio = clampf(a, 0.15, 1.0)
	p.restart()


## La gota: una malla y un material para todas (se crean al cargar).
func _malla_gota() -> Mesh:
	var malla := SphereMesh.new()
	malla.radius = 0.028
	malla.height = 0.056
	malla.radial_segments = 6
	malla.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.27, 0.015, 0.012)
	m.roughness = 0.35
	malla.material = m
	return malla


func _crear_sangre(malla: Mesh) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = 46
	p.lifetime = 0.8
	p.explosiveness = 0.97
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.spread = 38.0
	m.gravity = Vector3(0, -11.0, 0)
	m.scale_min = 0.35
	m.scale_max = 1.3
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.15
	p.process_material = m
	p.draw_pass_1 = malla
	add_child(p)
	return p


func _crear_chispas() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = 24
	p.lifetime = 0.45
	p.explosiveness = 0.95
	p.local_coords = false
	var m := ParticleProcessMaterial.new()
	m.spread = 55.0
	m.initial_velocity_min = 2.5
	m.initial_velocity_max = 6.5
	m.gravity = Vector3(0, -9.8, 0)
	m.scale_min = 0.5
	m.scale_max = 1.0
	m.color = Color(1.0, 0.75, 0.35)
	p.process_material = m
	var malla := QuadMesh.new()
	malla.size = Vector2(0.025, 0.09)
	var brillo := StandardMaterial3D.new()
	brillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brillo.albedo_color = Color(1.0, 0.8, 0.45)
	brillo.emission_enabled = true
	brillo.emission = Color(1.0, 0.6, 0.2)
	brillo.emission_energy_multiplier = 4.0
	brillo.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	brillo.vertex_color_use_as_albedo = true
	malla.material = brillo
	p.draw_pass_1 = malla
	add_child(p)
	return p


func _crear_polvo() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = 14
	p.lifetime = 1.4
	p.explosiveness = 0.85
	p.local_coords = false
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = 70.0
	m.initial_velocity_min = 0.4
	m.initial_velocity_max = 1.4
	m.gravity = Vector3(0, 0.15, 0)
	m.damping_min = 1.0
	m.damping_max = 2.0
	m.scale_min = 0.6
	m.scale_max = 1.4
	var curva := CurveTexture.new()
	var c := Curve.new()
	c.add_point(Vector2(0, 0.4))
	c.add_point(Vector2(1, 1.6))
	curva.curve = c
	m.scale_curve = curva
	var fundido := GradientTexture1D.new()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.8))
	g.set_color(1, Color(1, 1, 1, 0.0))
	fundido.gradient = g
	m.color_ramp = fundido
	m.color = Color(0.45, 0.4, 0.33, 0.35)
	p.process_material = m
	var malla := QuadMesh.new()
	malla.size = Vector2(0.7, 0.7)
	var nube := StandardMaterial3D.new()
	nube.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nube.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nube.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	nube.vertex_color_use_as_albedo = true
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	tex.gradient = gr
	nube.albedo_texture = tex
	malla.material = nube
	p.draw_pass_1 = malla
	add_child(p)
	return p


# ------------------------------------------------------------------ marcas de frenada
## Deja marca de una rueda: llamar cada fotograma mientras patina. id: identifica la rueda.
## fuerza 0..1 (lo oscura que queda). Si deja de llamarse, la tira se corta.
func marcar(id: int, punto: Vector3, lado: Vector3, ancho: float, fuerza: float) -> void:
	if not Fisica.on("efectos"):
		return
	var ahora := Time.get_ticks_msec() / 1000.0
	punto.y = 0.066  # por encima de la acera (0,06 m); el suelo no tiene choque para medir su altura
	var previo: Array = _ultimo_punto.get(id, [])
	_ultimo_punto[id] = [punto, ahora]
	if previo.is_empty() or ahora - previo[1] > 0.12:
		return  # empieza una tira nueva
	var a: Vector3 = previo[0]
	if a.distance_to(punto) < 0.18:
		_ultimo_punto[id] = previo  # aún muy cerca: se espera a avanzar un poco
		return
	var l := lado.normalized() * ancho * 0.5
	_marcas.append([a - l, a + l, punto - l, punto + l, ahora, clampf(fuerza, 0.0, 1.0)])
	if _marcas.size() > MAX_TRAMOS:
		_marcas.pop_front()
	_marcas_sucias = true


func _process(_delta: float) -> void:
	var ahora := Time.get_ticks_msec() / 1000.0
	# Las marcas se redibujan al añadirse o, para que se borren poco a poco, cada medio segundo
	if not _marcas_sucias and ahora - _ultima_vez_marcas < 0.5:
		return
	_marcas_sucias = false
	_ultima_vez_marcas = ahora
	while not _marcas.is_empty() and ahora - _marcas[0][4] > VIDA_MARCA:
		_marcas.pop_front()
	_marcas_malla.clear_surfaces()
	if _marcas.is_empty():
		return
	_marcas_malla.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for m in _marcas:
		var alfa: float = (0.25 + m[5] * 0.55) * (1.0 - (ahora - m[4]) / VIDA_MARCA)
		_marcas_malla.surface_set_color(Color(0.02, 0.02, 0.018, alfa))
		_marcas_malla.surface_set_normal(Vector3.UP)
		for v in [m[0], m[2], m[1], m[1], m[2], m[3]]:
			_marcas_malla.surface_add_vertex(v)
	_marcas_malla.surface_end()
