class_name EfectosTiro
extends EfectosDisparo
## EL TIRO, versión nueva (interruptor "efectos_tiro"; apagado queda todo como en efectos_disparo.gd):
##  - fogonazo con forma propia por arma (pistola compacta, AK con chorros a los lados, escopeta gorda, Mosin
##    larga) que no se repite; una luz corta que de noche alumbra y da sombra, y otra chica para el arma y la mano;
##  - chispas, humo que queda en el aire, hilo de humo que sale del caño caliente y aire que tiembla;
##  - vainas (casquillos.gd) e impactos por material (impactos.gd).
## De día todo eso se nota poco; de noche, mucho. Nada se crea al disparar.

const Casquillos := preload("res://scripts/3d/armas/casquillos.gd")
const Impactos := preload("res://scripts/3d/armas/impactos.gd")
## forma: frente (m), largo y ancho de la lengua, chorros a los lados, chispas (0..1), humo (0..1), calor por tiro
const FORMAS := {
	"pistola": {"frente": 0.17, "largo": 0.2, "ancho": 0.11, "lados": 0.0, "chispas": 0.35, "humo": 0.35, "calor": 0.1},
	"asalto": {"frente": 0.15, "largo": 0.26, "ancho": 0.11, "lados": 0.2, "chispas": 0.3, "humo": 0.4, "calor": 0.085},
	"escopeta": {"frente": 0.36, "largo": 0.52, "ancho": 0.34, "lados": 0.0, "chispas": 1.0, "humo": 1.0, "calor": 0.4},
	"fusil": {"frente": 0.24, "largo": 0.66, "ancho": 0.17, "lados": 0.0, "chispas": 0.6, "humo": 0.8, "calor": 0.4},
}
const VARIANTES := 4

var mundo: Node3D
var propio := true             # ¿el tiro que viene es de este jugador? (lo pone disparos.gd)
var casquillos: Casquillos
var impactos: Impactos
var _calor := 0.0              # el caño: sube con cada tiro y baja solo
var _callado := 9.0            # segundos desde el último tiro propio
var _luz_mano: OmniLight3D
var _mano_fuerza := 0.0
var _vieja: Node3D
var _nueva: Node3D
var _frente: MeshInstance3D
var _lenguas: Array[MeshInstance3D] = []
var _lados: Array[MeshInstance3D] = []
var _dibujos := {}             # boca -> [[material de frente, material de lengua], …]
var _ultima_forma := -1
var _chispas: Array = []
var _nubes: Array = []
var _va_chispa := 0
var _rebotes: Array = []
var _va_rebote := 0
var _va_nube := 0
var _hilo: GPUParticles3D
var _temblor: MeshInstance3D
var _mat_agujero: Material
var _cano := Callable()


func _ready() -> void:
	super()
	casquillos = Casquillos.new()
	casquillos.efectos = self
	casquillos.mundo = mundo
	add_child(casquillos)
	impactos = Impactos.new()
	impactos.efectos = self
	impactos.mundo = mundo
	add_child(impactos)
	_mat_agujero = _agujeros[0].material_override
	for t in Impactos.TIPOS.values():
		for s in t[6]:
			_cargar(s)
	for s in ["cuerpo_golpe", "golpe_seco"]:
		_cargar(s)
	_crear_fogonazo()
	_crear_chispas()
	_crear_humo_que_queda()


static func nuevos() -> bool:
	return Fisica.on("efectos_tiro")


## La clave ("asalto") de una ficha de datos/armas.gd; "" si no es de ahí (la torreta).
static func clave_de(ficha: Dictionary) -> String:
	for c in Armas.ARMAS:
		if Armas.ARMAS[c]["nombre"] == ficha.get("nombre", ""):
			return c
	return ""


# ------------------------------------------------------------------ los sonidos: aquí se enchufan los nuevos
## Los pide a SonidoVivo.arma_*() (datos/armas_sonido.gd); si no están o no tienen ese, false: suena el de antes.
func _sonido_vivo(que: String, con: Array) -> bool:
	return SonidoVivo.has_method(que) and SonidoVivo.callv(que, con) == true


func sonar_tiro(arma: Dictionary, boca: Vector3, tono := 1.0) -> void:
	if not _sonido_vivo("arma_tiro", [clave, boca, propio]):
		super(arma, boca, tono)


## La mecánica: sacar, meter, corredera, vacio… `db` y el nombre viejo, por si no hay sonido nuevo.
func sonar_evento(arma: Dictionary, evento: String, punto: Vector3, db: float) -> void:
	if _sonido_vivo("arma_evento", [clave_de(arma), evento, punto, db + 4.0]):
		return
	if arma["sonidos"].has(evento):
		sonar(arma["sonidos"][evento], punto, db, randf_range(0.97, 1.03))


# ------------------------------------------------------------------ lo que se llama desde disparos.gd
## 0 = pleno día al sol, 1 = noche o un cuarto oscuro.
func _oscuro(p: Vector3) -> float:
	if mundo == null or mundo.get("reloj") == null:
		return 1.0
	var o: float = 1.0 - mundo.reloj.luz_del_dia()
	return maxf(o, 0.45) if o < 0.45 and SonidoVivo.bajo_techo(p) else o


func tiro(arma: Dictionary, boca: Vector3, dir: Vector3, fin: Vector3, tono := 1.0, boca_viva := Callable()) -> void:
	_llama.visible = false
	if not nuevos():
		_llama = _vieja
		_luz.shadow_enabled = false
		_mano_fuerza = 0.0
		super(arma, boca, dir, fin, tono, boca_viva)
		return
	_llama = _nueva
	var tipo: String = arma.get("boca", "pistola")
	var f: Dictionary = FORMAS[tipo]
	var oscuro := _oscuro(boca)
	var azar := randf_range(0.82, 1.18)
	_boca_viva = boca_viva
	_cuadro_tiro = Engine.get_process_frames()
	# La luz: un poco delante de la punta, para que el arma no la tape. De día casi no hace falta
	_luz.global_position = boca + dir * 0.22 + Vector3(0, 0.06, 0)
	# (y más adelante, para que las manos no queden blancas: tan lejos como deje lo que haya delante)
	_luz.global_position += dir * clampf(boca.distance_to(fin) * 0.4, 0.0, 1.1 if oscuro > 0.35 else 0.0)
	# Al aire libre no hay paredes que devuelvan la luz: de noche necesita llegar más lejos
	var fuera: bool = oscuro > 0.35 and not SonidoVivo.bajo_techo(boca)
	_luz.omni_range = float(arma["luz_radio"]) * lerpf(0.6, 1.0, oscuro) * (1.7 if fuera else 1.0)
	_luz.shadow_enabled = oscuro > 0.35
	_luz_fuerza = float(arma["luz"]) * azar * lerpf(0.22, 0.62, oscuro) * (2.6 if fuera else 1.0)
	_luz.light_energy = _luz_fuerza
	_luz.visible = true
	_luz_queda = 0.075
	_mano_fuerza = lerpf(0.2, 0.55, oscuro) * azar * (0.35 if fuera else 1.0)
	_luz_mano.global_position = boca - dir * 0.1 + Vector3(0, 0.16, 0)
	# La forma: cualquiera menos la última, girada y estirada
	var v := randi() % VARIANTES
	if v == _ultima_forma:
		v = (v + 1 + randi() % (VARIANTES - 1)) % VARIANTES
	_ultima_forma = v
	var mats: Array = _dibujos[tipo][v]
	var brillo := lerpf(0.6, 1.0, oscuro)
	for m in mats:
		(m as StandardMaterial3D).albedo_color = Color(2.7 * brillo, 1.75 * brillo, 0.95 * brillo)
	_frente.material_override = mats[0]
	_frente.scale = Vector3.ONE * float(f["frente"]) * randf_range(0.8, 1.2) * lerpf(0.72, 1.0, oscuro)
	_frente.rotation.z = randf() * TAU
	var largo: float = float(f["largo"]) * randf_range(0.7, 1.25) * lerpf(0.7, 1.0, oscuro)
	for i in _lenguas.size():
		_lenguas[i].material_override = mats[1]
		_lenguas[i].scale = Vector3(float(f["ancho"]) * randf_range(0.85, 1.2), largo, 1)
		_lenguas[i].position.z = -largo * 0.5 + 0.02
	var lados: float = f["lados"]
	for i in _lados.size():
		_lados[i].visible = lados > 0.0
		if lados > 0.0:
			var l := lados * randf_range(0.6, 1.15)
			_lados[i].material_override = mats[1]
			_lados[i].scale = Vector3(0.075, l, 1)
			_lados[i].position = Vector3((l * 0.5 - 0.01) * (1.0 if i % 2 == 0 else -1.0), 0, -0.02)
	_llama_queda = 0.05
	_llama.global_transform = Transform3D(_mirando(dir), boca)
	_llama.visible = true
	# Chispas y humo
	var ch: GPUParticles3D = _chispas[_va_chispa]
	_va_chispa = (_va_chispa + 1) % _chispas.size()
	ch.global_position = boca + dir * 0.03
	ch.amount_ratio = clampf(float(f["chispas"]) * randf_range(0.6, 1.3), 0.1, 1.0)
	(ch.process_material as ParticleProcessMaterial).direction = dir
	ch.restart()
	_soplar_humo(boca, dir)
	if randf() < float(f["humo"]):
		var n: GPUParticles3D = _nubes[_va_nube]
		_va_nube = (_va_nube + 1) % _nubes.size()
		n.global_position = boca + dir * 0.3
		n.amount_ratio = clampf(float(f["humo"]) + 0.2, 0.3, 1.0)
		(n.process_material as ParticleProcessMaterial).direction = dir
		n.restart()
	if boca_viva.is_valid():  # el arma de aquí: el caño se calienta
		_calor = minf(1.0, _calor + float(f["calor"]))
		_callado = 0.0
		_cano = boca_viva
	if not arma.has("cohete"):  # (el cohete se ve volar: no lleva estela de bala)
		_lanzar_estela(boca, fin)
	sonar_tiro(arma, boca, tono)


func casquillo(arma: Dictionary, donde: Vector3, dir: Vector3, suelo: float, empuje := Vector3.ZERO) -> void:
	if nuevos():
		casquillos.soltar(arma, donde, dir, empuje, clave_de(arma))
	else:
		super(arma, donde, dir, suelo, empuje)


func impacto(punto: Vector3, normal: Vector3, quieto: bool, metal: bool, cuerpo: CollisionObject3D = null, forma := -1) -> void:
	if nuevos():
		impactos.dar(punto, normal, quieto, metal, cuerpo, forma)
		return
	var n := _siguiente_agujero
	super(punto, normal, quieto, metal, cuerpo, forma)
	if quieto:
		_agujeros[n].material_override = _mat_agujero


## La marca acaba de cambiar de tamaño: que lo recuerde si va pegada a una puerta.
func recordar_marca() -> void:
	var n := (_siguiente_agujero - 1 + AGUJEROS) % AGUJEROS
	if not _pegado[n].is_empty():
		_pegado[n].rel = (_pegado[n].donde as Transform3D).affine_inverse() * _agujeros[n].global_transform


func carne(punto: Vector3, dir: Vector3, zona: String) -> void:
	if nuevos():
		impactos.carne(punto, dir, zona)
		return
	var fisica = EfectosFisica.de(self)
	if fisica:
		fisica.sangre(punto, dir, 0.5)


func remate(punto: Vector3, dir: Vector3) -> void:
	if nuevos():
		impactos.remate(punto, dir)


# ------------------------------------------------------------------ cada fotograma
func _process(delta: float) -> void:
	super(delta)
	# La luz del arma baja a la par de la grande
	var parte := _luz.light_energy / _luz_fuerza if _luz.visible and _luz_fuerza > 0.0 else 0.0
	_luz_mano.visible = parte > 0.0 and _mano_fuerza > 0.0
	_luz_mano.light_energy = _mano_fuerza * parte
	if _callado > 8.0:
		return
	# El caño caliente: hilo de humo cuando se deja de tirar, y el aire que tiembla encima
	_callado += delta
	_calor = maxf(0.0, _calor - delta * 0.16)
	var humea: bool = _calor > 0.22 and _callado > 0.12 and _callado < 5.0 and _cano.is_valid() and mundo.lleva_pistola
	_hilo.emitting = humea
	var tiembla: bool = _calor > 0.5 and _cano.is_valid() and mundo.lleva_pistola and mundo.primera_persona
	_temblor.visible = tiembla
	if humea or tiembla:
		var p: Vector3 = _cano.call()
		_hilo.global_position = p
		_hilo.amount_ratio = clampf(_calor * 1.2, 0.3, 1.0)
		_temblor.global_position = p + Vector3(0, 0.05, 0)
		_temblor.set_instance_shader_parameter("fuerza", clampf((_calor - 0.5) * 2.0, 0.0, 1.0))


# ------------------------------------------------------------------ crear las piezas (al cargar)
func _crear_fogonazo() -> void:
	_luz.light_color = Color(1.0, 0.72, 0.4)
	_luz.omni_attenuation = 1.15
	_luz.light_size = 0.0
	_luz.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	_luz.shadow_bias = 0.06
	_luz.shadow_blur = 1.4
	_luz.light_volumetric_fog_energy = 1.5
	_luz_mano = OmniLight3D.new()
	_luz_mano.light_color = Color(1.0, 0.7, 0.38)
	_luz_mano.omni_range = 1.5
	_luz_mano.omni_attenuation = 1.0
	_luz_mano.visible = false
	add_child(_luz_mano)
	_vieja = _llama
	_nueva = Node3D.new()
	_nueva.visible = false
	add_child(_nueva)
	var cuadro := QuadMesh.new()
	_frente = _malla(cuadro, null, _nueva)
	_frente.position.z = -0.03
	for i in 2:  # dos lenguas cruzadas: se ven de cualquier lado
		var m := _malla(cuadro, null, _nueva)
		m.basis = Basis(Vector3.FORWARD, PI / 2 * i + 0.4) * Basis(Vector3.RIGHT, -PI / 2)
		_lenguas.append(m)
	for i in 4:  # los chorros del freno de boca del AK: a derecha e izquierda, cada uno en dos planos
		var m := _malla(cuadro, null, _nueva)
		m.basis = Basis(Vector3.FORWARD, PI / 2 * (1.0 if i % 2 == 0 else -1.0)) * Basis(Vector3.UP, PI / 2 * (i / 2))
		_lados.append(m)
	for tipo in FORMAS:
		var lista: Array = []
		for v in VARIANTES:
			var semilla := hash(tipo) % 1000 + v * 17
			lista.append([_luminoso(_dibujo_frente(tipo, semilla), Color.WHITE), _luminoso(_dibujo_lengua(tipo, semilla), Color.WHITE)])
		_dibujos[tipo] = lista


static func _de_fuego(f: float) -> Color:
	f = clampf(f, 0.0, 1.0)
	return Color(1.0, lerpf(0.36, 1.0, f), lerpf(0.06, 0.86, f * f), f)


## De frente: bola con puntas. La de la escopeta es más redonda y rota; la del Mosin, con puntas finas.
static func _dibujo_frente(tipo: String, semilla: int) -> ImageTexture:
	const N := 64
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	var ruido := FastNoiseLite.new()
	ruido.seed = semilla
	ruido.frequency = 0.055
	var gorda := tipo == "escopeta"
	var puntas: Array[Vector2] = []
	var n: int = {"pistola": rng.randi_range(4, 6), "asalto": 3 + rng.randi() % 3, "escopeta": rng.randi_range(8, 11), "fusil": rng.randi_range(6, 8)}[tipo]
	for i in n:
		puntas.append(Vector2(TAU * (i + rng.randf_range(-0.35, 0.35)) / n, rng.randf_range(0.4, 0.98)))
	var img := Image.create(N, N, true, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var p := Vector2(x + 0.5, y + 0.5) / (N * 0.5) - Vector2.ONE
			var r := p.length()
			var roto := ruido.get_noise_2d(x, y)
			var f := exp(-r * r * (7.0 if gorda else 15.0)) * 1.25
			for punta in puntas:
				var ancho := (0.2 if gorda else 0.12) * maxf(0.0, 1.0 - r / punta.y)
				if ancho > 0.0:
					f += exp(-pow(absf(angle_difference(p.angle(), punta.x)) * r / ancho, 2.0) * 1.6) * (1.0 - r / punta.y) * 0.8
			f *= clampf(1.0 + roto * (1.6 if gorda else 0.9) * smoothstep(0.1, 0.6, r), 0.0, 1.6)
			img.set_pixel(x, y, _de_fuego(f * (1.0 - smoothstep(0.8, 1.0, r))))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## De lado: la lengua que sale del caño (la punta del caño, abajo). Rota por los bordes, como fuego de verdad.
static func _dibujo_lengua(tipo: String, semilla: int) -> ImageTexture:
	const N := 64
	var ruido := FastNoiseLite.new()
	ruido.seed = semilla + 5
	ruido.frequency = 0.06
	var panza: float = {"pistola": 0.45, "asalto": 0.4, "escopeta": 0.75, "fusil": 0.42}[tipo]
	var donde: float = {"pistola": 0.35, "asalto": 0.3, "escopeta": 0.5, "fusil": 0.22}[tipo]
	var img := Image.create(N, N, true, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var u := (x + 0.5) / (N * 0.5) - 1.0
			var v := 1.0 - (y + 0.5) / N
			var roto := ruido.get_noise_2d(x * 1.3, y * 0.7)
			var ancho := panza * (smoothstep(-0.12, donde, v) if v < donde else pow(maxf(0.0, 1.0 - (v - donde) / (1.0 - donde)), 0.8))
			ancho = maxf(0.02, ancho * (1.0 + roto * 1.1))
			var f := exp(-pow((u + roto * 0.25 * v) / ancho, 2.0) * 2.2) * pow(1.0 - v, 0.75) * 1.25
			f *= clampf(1.1 + roto * 2.0 * v, 0.0, 1.5) * smoothstep(0.0, 0.05, v)
			img.set_pixel(x, y, _de_fuego(f * (1.0 - smoothstep(0.8, 1.0, absf(u)))))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _crear_chispas() -> void:
	var caja := BoxMesh.new()
	caja.size = Vector3(0.0035, 0.06, 0.0035)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(3.0, 1.9, 0.9)
	caja.material = mat
	for i in 3:
		var p := _soplo(caja, 14, 0.28, 17.0, Vector2(4.0, 13.0), Vector3(0, -6, 0), Vector2(0.4, 1.0), [1.0, 0.7, 0.0], [Color(1, 1, 1), Color(1, 0.5, 0.2)])
		(p.process_material as ParticleProcessMaterial).particle_flag_align_y = true
		_chispas.append(p)
	for i in 3:  # las que saltan donde pega la bala: hilos finos que rebotan hacia afuera
		var p := _soplo(caja, 16, 0.32, 58.0, Vector2(2.0, 8.0), Vector3(0, -9.8, 0), Vector2(0.35, 1.0), [1.0, 0.7, 0.0], [Color(1, 1, 1), Color(1, 0.45, 0.15)])
		(p.process_material as ParticleProcessMaterial).particle_flag_align_y = true
		_rebotes.append(p)


## Chispas en el sitio del impacto (metal, y a veces piedra).
func chispazo(punto: Vector3, normal: Vector3, cuantas: float) -> void:
	var p: GPUParticles3D = _rebotes[_va_rebote]
	_va_rebote = (_va_rebote + 1) % _rebotes.size()
	p.amount_ratio = cuantas
	p.global_position = punto + normal * 0.01
	(p.process_material as ParticleProcessMaterial).direction = normal
	p.restart()


func _crear_humo_que_queda() -> void:
	# Nubes grandes y tenues que se quedan flotando tras el tiro
	for i in 4:
		var c := QuadMesh.new()
		c.size = Vector2(0.55, 0.55)
		c.material = _mat_humo(Color(0.7, 0.69, 0.67))
		_nubes.append(_soplo(c, 6, 3.2, 14.0, Vector2(0.3, 1.5), Vector3(0, 0.05, 0), Vector2(0.6, 1.3), [0.25, 0.7, 1.0], [Color(1, 1, 1, 0.085), Color(1, 1, 1, 0.0)], 1.8))
	# El hilo que sale del caño caliente
	var h := QuadMesh.new()
	h.size = Vector2(0.06, 0.06)
	h.material = _mat_humo(Color(0.78, 0.77, 0.75))
	_hilo = _soplo(h, 26, 1.5, 6.0, Vector2(0.1, 0.22), Vector3(0, 0.12, 0), Vector2(0.4, 0.8), [0.15, 0.6, 1.4], [Color(1, 1, 1, 0.2), Color(1, 1, 1, 0.0)])
	_hilo.one_shot = false
	_hilo.explosiveness = 0.0
	var pm := _hilo.process_material as ParticleProcessMaterial
	pm.direction = Vector3.UP
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	pm.turbulence_noise_scale = 3.0
	pm.turbulence_influence_min = 0.02
	pm.turbulence_influence_max = 0.06
	# El aire caliente encima del caño
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.14)
	var sombreador := Shader.new()
	sombreador.code = """shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear;
instance uniform float fuerza = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float borde = smoothstep(1.0, 0.3, length(c));
	float onda = sin(UV.y * 30.0 - TIME * 13.0) + sin(UV.y * 17.0 - TIME * 9.0 + UV.x * 8.0);
	ALBEDO = texture(pantalla, SCREEN_UV + vec2(onda * 0.0011, onda * 0.0005) * borde * fuerza).rgb;
	ALPHA = borde;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sombreador
	_temblor = _malla(q, mat, self)
	_temblor.visible = false


func _mat_humo(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _dibujo_suave()
	mat.albedo_color = color
	mat.roughness = 1.0
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	mat.backlight_enabled = true   # el humo deja pasar la luz: si no, tapa el fogonazo como una mancha oscura
	mat.backlight = Color(1, 1, 1)
	return mat


func _soplo(malla: Mesh, cuantas: int, vida: float, abre: float, rapidez: Vector2, cae: Vector3, escala: Vector2, crece: Array, colores: Array, freno := 0.0) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = cuantas
	p.lifetime = vida
	p.one_shot = true
	p.explosiveness = 0.96
	p.emitting = false
	p.draw_pass_1 = malla
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3.ONE * -4, Vector3.ONE * 8)
	var pm := ParticleProcessMaterial.new()
	pm.spread = abre
	pm.initial_velocity_min = rapidez.x
	pm.initial_velocity_max = rapidez.y
	pm.gravity = cae
	pm.damping_min = freno
	pm.damping_max = freno * 1.4
	pm.scale_min = escala.x
	pm.scale_max = escala.y
	var curva := Curve.new()
	curva.max_value = 1.5
	for i in crece.size():
		curva.add_point(Vector2(float(i) / (crece.size() - 1), crece[i]))
	var ct := CurveTexture.new()
	ct.curve = curva
	pm.scale_curve = ct
	var g := Gradient.new()
	g.set_color(0, colores[0])
	g.set_color(1, colores[1])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	add_child(p)
	return p
