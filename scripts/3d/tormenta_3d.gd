extends Node3D
## LA TORMENTA (y todo lo que el clima hace sonar y destellar), alrededor del jugador:
##   · RAYOS que se ven de verdad (scripts/3d/rayo_3d.gd): casi siempre lejos, a veces a media distancia
##     y, en tormenta, alguno encima tuyo. Caen más hacia donde mira la cámara, para verlos.
##   · El FOGONAZO: la pantalla destella, el ambiente se aclara y una luz desde el rayo hace sombras
##     de un instante (las casas y los árboles proyectan sombra con cada rayo).
##   · El TRUENO llega después, a la velocidad del sonido (a 340 m tarda 1 s): seco y fuerte si cayó
##     cerca, un retumbe a media distancia, un rumor si fue en el horizonte. Suena del lado del rayo.
##   · Un rayo muy cerca: tiembla la cámara, chispas y una quemadura negra en el suelo.
##   · LLUVIA que suena (más o menos fuerte según llueva); bajo techo o en el coche, la lluvia
##     golpeando el techo (más apagada). VIENTO de fondo y RÁFAGAS que aúllan con viento fuerte.
##   · SALPICADURAS de las gotas en el suelo (no dentro de las casas).
## Ideas y sonidos traídos de Freedom Fleet (tormenta.gd y rayo.gd). Sonidos CC0 de Freesound
## (lista en assets/audio/clima/CREDITOS_SONIDOS_CLIMA.md).
## Cada parte se puede apagar desde la vitrina del clima (F7) para comparar: ver OPCIONES.

const RAYO := preload("res://scripts/3d/rayo_3d.gd")
const SONIDOS := "res://assets/audio/clima/"
const VELOCIDAD_SONIDO := 343.0  # (m/s)

## Interruptores (la vitrina los cambia): [clave, texto en pantalla]
const OPCIONES := [
	["rayos", "Visible lightning bolts"],
	["sombras_rayo", "Lightning casts shadows"],
	["fogonazo", "Screen flash"],
	["truenos", "Thunder"],
	["sonido_lluvia", "Rain and wind sounds"],
	["salpicaduras", "Rain splashes on the ground"],
	["lluvia_viento", "Wind bends the rain"],
	["lluvia_luces", "Lights light up the rain"],
]
static var activo := {
	"rayos": true, "sombras_rayo": true, "fogonazo": true, "truenos": true,
	"sonido_lluvia": true, "salpicaduras": true, "lluvia_viento": true, "lluvia_luces": true,
}
static var volumen := 1.0  # (de la vitrina) volumen de todo lo de la tormenta

## Volúmenes (dB) con todo al máximo.
const DB_LLUVIA := -9.0
const DB_LLUVIA_TECHO := -11.0
const DB_VIENTO := -14.0
const DB_RAFAGA := -12.0
const DB_TRUENO := 0.0  # (el de cerca; los de lejos, menos)

var mundo: Node3D
var clima: Node
var _snd_lluvia: AudioStreamPlayer
var _snd_techo: AudioStreamPlayer
var _snd_viento: AudioStreamPlayer
var _rafagas: Array[AudioStream] = []
var _truenos_cerca: Array[AudioStream] = []
var _truenos_medio: Array[AudioStream] = []
var _truenos_lejos: Array[AudioStream] = []
var _fogonazo: ColorRect
var _luz_rayo: DirectionalLight3D
var _salpicaduras: GPUParticles3D
var _rayo: Node3D  # el rayo que está destellando
var _rayo_cerca := 0.0  # (0 horizonte, 1 encima) el del rayo que destella
var _espera_rayo := 4.0
var _truenos_pendientes: Array = []  # [segundos que faltan, distancia, dirección]
var _espera_rafaga := 8.0
var _techo := 0.0  # 1 = bajo techo (de a poco, sin saltos)
var _bajo_tierra := 0.0  # 1 = en el búnker


func _ready() -> void:
	top_level = true
	_snd_lluvia = _bucle("lluvia.wav")
	_snd_techo = _bucle("lluvia_techo.wav")
	_snd_viento = _bucle("viento_tormenta.wav")
	for i in 4:
		_rafagas.append(load(SONIDOS + "rafaga_%d.wav" % (i + 1)))
	_truenos_cerca = [load(SONIDOS + "trueno.wav"), load(SONIDOS + "trueno_cerca_2.wav")]
	_truenos_medio = [load(SONIDOS + "trueno_medio_1.wav"), load(SONIDOS + "trueno_medio_2.wav")]
	_truenos_lejos = [load(SONIDOS + "trueno_lejos_1.wav"), load(SONIDOS + "trueno_lejos_2.wav")]
	# El fogonazo de la pantalla (encima del mundo, debajo del HUD)
	var capa := CanvasLayer.new()
	capa.layer = -1
	add_child(capa)
	_fogonazo = ColorRect.new()
	_fogonazo.color = Color(0.85, 0.9, 1.0, 0.0)
	_fogonazo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fogonazo.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.add_child(_fogonazo)
	# La luz del rayo: como un sol azulado de un instante, desde donde cayó (con sombras)
	_luz_rayo = DirectionalLight3D.new()
	_luz_rayo.light_color = Color(0.78, 0.84, 1.0)
	_luz_rayo.shadow_enabled = true
	_luz_rayo.directional_shadow_max_distance = 60.0
	_luz_rayo.light_energy = 0.0
	_luz_rayo.visible = false
	add_child(_luz_rayo)
	_crear_salpicaduras()
	_calentar_rayo.call_deferred()


## (El sombreador del rayo se prepara la primera vez que se dibuja: si no, el primer rayo de la partida
## tarda o no se ve.) Uno apagado, delante de la cámara, una vez.
func _calentar_rayo() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var r := RAYO.caer(get_parent(), cam.global_position - cam.global_basis.z * 40.0, 20.0, 1.0, 1, 0.0)
	r.apagado = true


func _bucle(archivo: String) -> AudioStreamPlayer:
	var original: AudioStreamWAV = load(SONIDOS + archivo)
	var bucle := original.duplicate() as AudioStreamWAV
	bucle.loop_mode = AudioStreamWAV.LOOP_FORWARD
	bucle.loop_begin = 0
	bucle.loop_end = int(bucle.get_length() * bucle.mix_rate)
	var p := AudioStreamPlayer.new()
	p.stream = bucle
	p.volume_db = -80.0
	add_child(p)
	return p


func _process(delta: float) -> void:
	if mundo == null or clima == null or mundo.jugador == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var jugador: Node3D = mundo.jugador
	_bajo_tierra = move_toward(_bajo_tierra, 1.0 if jugador.suelo_y < -1.0 else 0.0, delta * 2.0)
	_techo = move_toward(_techo, 1.0 if mundo.a_cubierto() else 0.0, delta * 3.0)
	var lluvia: float = clima.valor("lluvia")
	var viento: float = clima.valor("viento")
	_sonidos(lluvia, viento, delta)
	_rayos(cam, delta)
	_seguir_truenos(cam, delta)
	_seguir_destello()
	if _salpicaduras:
		# (la máscara de tejados cambia al construir: la misma que usa la lluvia)
		var techos = (mundo.lluvia.process_material as ShaderMaterial).get_shader_parameter("techos")
		var pm := _salpicaduras.process_material as ShaderMaterial
		if pm.get_shader_parameter("techos") != techos:
			pm.set_shader_parameter("techos", techos)
		var p := jugador.global_position
		_salpicaduras.global_position = Vector3(p.x, jugador.suelo_y + 0.03, p.z)
		_salpicaduras.amount_ratio = lluvia
		_salpicaduras.emitting = activo.salpicaduras and lluvia > 0.05 and _bajo_tierra < 0.5


# ---------------------------------------------------------------- sonidos

func _sonidos(lluvia: float, viento: float, delta: float) -> void:
	var fuera := (1.0 - _techo) * (1.0 - _bajo_tierra)
	var dentro := _techo * (1.0 - _bajo_tierra * 0.8)
	var on := 1.0 if activo.sonido_lluvia else 0.0
	# El sonido vivo ya pone la lluvia de cada lugar (hojas, calle, techo del auto): esta queda por debajo
	var propia := 1.0
	var techo_propio := 1.0
	if SonidoVivo.on("ambiente") and SonidoVivo.on("lluvia_lugar"):
		propia = 0.45
		if mundo != null and mundo.get("coche_actual") != null:
			techo_propio = 0.3
	_poner_volumen(_snd_lluvia, lluvia * fuera * on * propia, DB_LLUVIA)
	_poner_volumen(_snd_techo, lluvia * dentro * on * techo_propio, DB_LLUVIA_TECHO)
	# El viento de fondo: se oye con viento fuerte (dentro, apagado)
	var v := clampf((viento - 0.25) / 0.75, 0.0, 1.0)
	_poner_volumen(_snd_viento, v * lerpf(1.0, 0.35, _techo) * (1.0 - _bajo_tierra) * on, DB_VIENTO)
	# Las ráfagas que aúllan, cada tanto
	_espera_rafaga -= delta
	if _espera_rafaga <= 0.0:
		_espera_rafaga = lerpf(18.0, 6.0, viento) * randf_range(0.7, 1.5)
		if viento > 0.45 and on > 0.0 and _bajo_tierra < 0.5:
			var r := AudioStreamPlayer.new()
			r.stream = _rafagas.pick_random()
			r.volume_db = DB_RAFAGA + linear_to_db(lerpf(0.5, 1.0, viento) * volumen) - 8.0 * _techo
			r.pitch_scale = randf_range(0.9, 1.08)
			r.finished.connect(r.queue_free)
			add_child(r)
			r.play()


func _poner_volumen(p: AudioStreamPlayer, cuanto: float, db: float) -> void:
	cuanto *= volumen
	if cuanto < 0.01:
		if p.playing:
			p.stop()
		return
	p.volume_db = db + linear_to_db(cuanto)
	if not p.playing:
		p.play(randf() * p.stream.get_length() * 0.8)  # (cada vez desde otro punto)


# ---------------------------------------------------------------- rayos

func _rayos(cam: Camera3D, delta: float) -> void:
	var rayos: float = clima.valor("rayos")
	if rayos < 0.02:
		_espera_rayo = minf(_espera_rayo, 6.0)
		return
	_espera_rayo -= delta
	if _espera_rayo > 0.0:
		return
	# Con rayos = 1 (tormenta), uno cada ~3 s de media; con menos, más espaciados
	_espera_rayo = randf_range(1.2, 5.0) / rayos
	lanzar_rayo(-1.0, cam)


## Cae un rayo. `distancia` en metros (si es negativa, al azar según el clima: casi siempre lejos).
## Lo usa también la vitrina para probar ("rayo cerca", "rayo lejos"...).
func lanzar_rayo(distancia := -1.0, cam: Camera3D = null) -> void:
	if cam == null:
		cam = get_viewport().get_camera_3d()
	if cam == null or mundo == null:
		return
	if distancia < 0.0:
		var tirada := randf()
		var cerca: float = clima.valor("rayos_cerca")
		if tirada < 0.1 * cerca:
			distancia = randf_range(18.0, 60.0)  # encima
		elif tirada < 0.4:
			distancia = randf_range(60.0, 260.0)  # a media distancia
		else:
			distancia = randf_range(260.0, 900.0)  # en el horizonte
	# Hacia dónde: casi siempre por delante de la cámara (así se ve), a veces por cualquier lado
	var adelante := -cam.global_basis.z
	adelante.y = 0.0
	adelante = adelante.normalized() if adelante.length() > 0.01 else Vector3.FORWARD
	var angulo := randf_range(-1.0, 1.0) * (1.1 if randf() < 0.7 else PI)
	var dir := adelante.rotated(Vector3.UP, angulo)
	var centro: Vector3 = mundo.jugador.global_position
	var suelo := centro + dir * distancia
	suelo.y = 0.0
	var lejos := clampf((distancia - 18.0) / 880.0, 0.0, 1.0)  # 0 encima, 1 horizonte
	var cerca := clampf(1.0 - distancia / 200.0, 0.0, 1.0)
	if activo.rayos and _bajo_tierra < 0.5:
		if is_instance_valid(_rayo):
			_rayo.queue_free()
		var alto := lerpf(90.0, 380.0, lejos)
		var ancho := maxf(0.35, distancia * 0.012)
		# La cámara no dibuja más allá de donde la niebla tapa todo (camara.far): un rayo lejano se dibuja
		# más cerca y más chico, del mismo tamaño en pantalla (como una maqueta), y así se ve igual.
		var tope := maxf(cam.far * 0.8, 30.0)
		var dibujo := suelo
		if distancia > tope:
			var k := tope / distancia
			alto *= k
			ancho *= k
			dibujo = Vector3(cam.global_position.x, 0.0, cam.global_position.z) + dir * tope
		_rayo = RAYO.caer(get_parent(), dibujo, alto, ancho, randi(), cerca)
	else:
		_rayo = null
	_rayo_cerca = 1.0 - lejos
	_rayo_dir = dir
	_rayo_t = 0.0
	if distancia < 45.0:
		_impacto(suelo, distancia)
	if activo.truenos:
		_truenos_pendientes.append([distancia / VELOCIDAD_SONIDO, distancia, dir])


var _rayo_dir := Vector3.FORWARD
var _rayo_t := 10.0  # tiempo desde el último rayo (para el fogonazo aunque no se dibuje el rayo)


## Cuánto destella ahora el último rayo (0 a 1).
func _destello_ahora() -> float:
	if is_instance_valid(_rayo):
		return _rayo.destello()
	# (sin rayo dibujado, el mismo parpadeo: prende de golpe y se apaga)
	return exp(-_rayo_t * 18.0) if _rayo_t < 1.0 else 0.0


func _seguir_destello() -> void:
	_rayo_t += get_process_delta_time()
	var g := _destello_ahora() * (1.0 - _bajo_tierra)
	var fuerza := lerpf(0.12, 1.0, _rayo_cerca)  # el del horizonte apenas ilumina
	var bajo_techo := 1.0 - _techo * 0.6
	clima.destello = maxf(clima.destello, g * fuerza * bajo_techo)
	_fogonazo.color.a = g * lerpf(0.04, 0.28, _rayo_cerca) * bajo_techo if activo.fogonazo else 0.0
	# La luz desde el rayo: llega baja y de costado, así las sombras se estiran
	var e := g * fuerza * 1.6 * bajo_techo
	_luz_rayo.visible = activo.sombras_rayo and e > 0.02
	if _luz_rayo.visible:
		_luz_rayo.light_energy = e
		var desde := (_rayo_dir + Vector3.UP * 1.3).normalized()  # (hacia arriba y hacia el rayo)
		_luz_rayo.global_transform = Transform3D(Basis.looking_at(-desde, Vector3.UP if absf(desde.y) < 0.99 else Vector3.FORWARD), Vector3.ZERO)


func _seguir_truenos(cam: Camera3D, delta: float) -> void:
	for t in _truenos_pendientes.duplicate():
		t[0] -= delta
		if t[0] > 0.0:
			continue
		_truenos_pendientes.erase(t)
		var distancia: float = t[1]
		var lista: Array = _truenos_cerca if distancia < 90.0 else (_truenos_medio if distancia < 300.0 else _truenos_lejos)
		var trueno := AudioStreamPlayer3D.new()
		trueno.stream = lista.pick_random()
		trueno.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED  # (el volumen ya va por la distancia)
		var lejos := clampf((distancia - 18.0) / 880.0, 0.0, 1.0)
		trueno.volume_db = DB_TRUENO - 14.0 * lejos + linear_to_db(maxf(volumen, 0.001)) - 6.0 * _techo - 12.0 * _bajo_tierra
		trueno.pitch_scale = randf_range(0.92, 1.06)
		trueno.finished.connect(trueno.queue_free)
		add_child(trueno)
		trueno.global_position = cam.global_position + (t[2] as Vector3) * 20.0  # (del lado del rayo)
		trueno.play()


## Un rayo muy cerca: tiembla la cámara, chispas y una quemadura en el suelo que se borra en un rato.
func _impacto(suelo: Vector3, distancia: float) -> void:
	if _bajo_tierra > 0.5:
		return
	var k := clampf(1.0 - distancia / 45.0, 0.0, 1.0)
	if mundo.get("camara_arriba"):
		mundo.camara_arriba.sacudir(0.25 + 0.5 * k)
	# Quemadura negra
	var marca := Decal.new()
	marca.texture_albedo = _textura_quemadura()
	marca.size = Vector3(3.0, 2.0, 3.0)
	marca.modulate = Color(1, 1, 1, 0.9)
	marca.cull_mask = 1 | (1 << 2) | (1 << 5)  # (capa 3: muebles bajo techo)
	get_parent().add_child(marca)
	marca.global_position = suelo + Vector3.UP * 0.5
	var t := marca.create_tween()
	t.tween_interval(25.0)
	t.tween_property(marca, "modulate:a", 0.0, 10.0)
	t.tween_callback(marca.queue_free)
	# Chispas
	var chispas := GPUParticles3D.new()
	chispas.one_shot = true
	chispas.amount = 40
	chispas.lifetime = 0.9
	chispas.explosiveness = 0.95
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 70.0
	pm.initial_velocity_min = 4.0
	pm.initial_velocity_max = 10.0
	pm.gravity = Vector3(0, -14, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	chispas.process_material = pm
	var malla := QuadMesh.new()
	malla.size = Vector2(0.05, 0.05)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color(0.85, 0.9, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.7, 0.8, 1.0)
	mat.emission_energy_multiplier = 6.0
	malla.material = mat
	chispas.draw_pass_1 = malla
	chispas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(chispas)
	chispas.global_position = suelo + Vector3.UP * 0.2
	chispas.emitting = true
	chispas.finished.connect(chispas.queue_free)


static var _quemadura: ImageTexture


static func _textura_quemadura() -> ImageTexture:
	if _quemadura:
		return _quemadura
	var tam := 64
	var img := Image.create(tam, tam, false, Image.FORMAT_RGBA8)
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.09
	for x in tam:
		for y in tam:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(tam, tam) / 2.0) / (tam / 2.0)
			var a := clampf((1.0 - d + ruido.get_noise_2d(x, y) * 0.45) * 1.6, 0.0, 1.0)
			img.set_pixel(x, y, Color(0.03, 0.025, 0.02, a * 0.9))
	img.generate_mipmaps()
	_quemadura = ImageTexture.create_from_image(img)
	return _quemadura


# ---------------------------------------------------------------- salpicaduras

## Gotitas que rebotan en el suelo alrededor del jugador (con la misma máscara de tejados que la lluvia:
## dentro de las casas no salpica).
func _crear_salpicaduras() -> void:
	if mundo == null or mundo.lluvia == null or not (mundo.lluvia.process_material is ShaderMaterial):
		return
	var lluvia_pm := mundo.lluvia.process_material as ShaderMaterial
	var sombreador := Shader.new()
	sombreador.code = """
shader_type particles;
uniform sampler2D techos : filter_nearest;
uniform vec2 tam_mapa;
uniform float radio = 14.0;

float azar(uint n) {
	n = (n << 13u) ^ n;
	n = n * (n * n * 15731u + 789221u) + 1376312589u;
	return float(n & 0x7fffffffu) / float(0x7fffffff);
}

bool bajo_techo(vec3 p) {
	vec2 c = floor(p.xz);
	if (c.x < 0.0 || c.y < 0.0 || c.x >= tam_mapa.x || c.y >= tam_mapa.y) return false;
	return texture(techos, (c + 0.5) / tam_mapa).r > 0.5;
}

void start() {
	uint s = INDEX * 7919u + NUMBER * 104729u + RANDOM_SEED;
	vec2 d = vec2(azar(s), azar(s + 1u)) * 2.0 - 1.0;
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = EMISSION_TRANSFORM[3].xyz + vec3(d.x, 0.0, d.y) * radio;
	VELOCITY = vec3(0.0);
	CUSTOM.x = 0.0;
	if (bajo_techo(TRANSFORM[3].xyz)) {
		ACTIVE = false;
	}
}

void process() {
	CUSTOM.x += DELTA / LIFETIME;
	float k = CUSTOM.x;
	float s = 0.4 + k * 1.6;
	TRANSFORM[0].xyz = vec3(s, 0.0, 0.0);
	TRANSFORM[1].xyz = vec3(0.0, 1.0, 0.0);
	TRANSFORM[2].xyz = vec3(0.0, 0.0, s);
	COLOR = vec4(1.0, 1.0, 1.0, (1.0 - k) * 0.55);
}
"""
	var pm := ShaderMaterial.new()
	pm.shader = sombreador
	pm.set_shader_parameter("techos", lluvia_pm.get_shader_parameter("techos"))
	pm.set_shader_parameter("tam_mapa", lluvia_pm.get_shader_parameter("tam_mapa"))
	_salpicaduras = GPUParticles3D.new()
	_salpicaduras.amount = 900 if Ajustes.calidad_alta else 350
	_salpicaduras.lifetime = 0.35
	_salpicaduras.local_coords = false
	_salpicaduras.process_material = pm
	_salpicaduras.visibility_aabb = AABB(Vector3(-16, -2, -16), Vector3(32, 4, 32))
	var aro := QuadMesh.new()
	aro.size = Vector2(0.14, 0.14)
	aro.orientation = PlaneMesh.FACE_Y
	var mat := StandardMaterial3D.new()
	# (con luz: de noche solo se ven donde hay una farola o un faro, como el agua de verdad)
	mat.roughness = 0.15
	mat.metallic_specular = 1.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _textura_aro()
	mat.albedo_color = Color(0.8, 0.85, 0.95)
	aro.material = mat
	_salpicaduras.draw_pass_1 = aro
	_salpicaduras.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_salpicaduras.emitting = false
	add_child(_salpicaduras)


static func _textura_aro() -> ImageTexture:
	var tam := 32
	var img := Image.create(tam, tam, false, Image.FORMAT_RGBA8)
	for x in tam:
		for y in tam:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(tam, tam) / 2.0) / (tam / 2.0)
			var a := clampf(1.0 - absf(d - 0.75) * 6.0, 0.0, 1.0) + clampf(1.0 - d * 4.0, 0.0, 1.0) * 0.6
			img.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0.0, 1.0)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
