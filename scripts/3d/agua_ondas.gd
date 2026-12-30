extends Node
## LAS ONDAS VIVAS: una ventana de 20 × 20 m de agua alrededor del jugador en la que las ondas se
## mueven de verdad: se abren, se cruzan y se apagan. Las mueven los pasos, los chapoteos, los barcos y la
## lluvia. Lo dibuja shaders/ondas_vivas.gdshader en una imagen de 256 × 256 que lee
## shaders/agua_blender.gdshader. Se duerme sola cuando no hay nada que mover.

const LADO := 256
const METROS := 20.0
const PASO := METROS / LADO
const DUERME := 9.0  # segundos sin nada nuevo

var textura: ViewportTexture
var zona := Vector4.ZERO  # lo que necesita el agua: esquina x, z; metros; 1 = encendidas

var _vista := SubViewport.new()
var _mat := ShaderMaterial.new()
var _gotas: Array[Vector4] = []
var _cuerpos := {}  # clave -> Vector4 donde estaba
var _nuevos := {}  # clave -> Vector4 donde está ahora
var _esquina := Vector2.INF  # en casillas enteras, para que la imagen no se deshilache al moverse
var _quieto := 999.0


## Las ondas vivas necesitan imágenes con decimales: en el dibujo compatible (web) no van.
static func se_puede() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility" and DisplayServer.get_name() != "headless"


func _ready() -> void:
	_vista.size = Vector2i(LADO, LADO)
	_vista.disable_3d = true
	_vista.use_hdr_2d = true
	_vista.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	_vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var r := ColorRect.new()
	r.size = Vector2(LADO, LADO)
	_mat.shader = load("res://shaders/ondas_vivas.gdshader")
	_mat.set_shader_parameter("metros", METROS)
	r.material = _mat
	_vista.add_child(r)
	add_child(_vista)
	textura = _vista.get_texture()


## Una gota o un chapoteo en p. fuerza como en Agua.onda: 0.2 un paso, 1.6 te tiras.
func gota(p: Vector3, fuerza: float) -> void:
	if _gotas.size() < 16:
		_gotas.append(Vector4(p.x, p.z, 0.14 + fuerza * 0.16, 0.012 + fuerza * 0.035))


## Algo que se mueve dentro del agua este cuadro (hay que decirlo cada cuadro).
func cuerpo(clave: String, x: float, z: float, radio: float, hunde: float) -> void:
	if _nuevos.size() < 8:
		_nuevos[clave] = Vector4(x, z, radio, hunde)


func avanzar(delta: float, centro: Vector3, lluvia: float) -> void:
	var movido := false
	for k in _nuevos:
		if not _cuerpos.has(k) or (_cuerpos[k] - _nuevos[k]).length() > 0.002:
			movido = true
	for k in _cuerpos:
		if not _nuevos.has(k):
			movido = true
	_quieto = 0.0 if movido or lluvia > 0.02 or not _gotas.is_empty() else _quieto + delta
	if _quieto > DUERME:
		_vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
		zona.w = 0.0
		_esquina = Vector2.INF
		_cuerpos = _nuevos
		_nuevos = {}
		return
	var esquina := (Vector2(centro.x, centro.z) / PASO).round() - Vector2.ONE * (LADO / 2.0)
	var corrido := esquina - _esquina
	var nueva := not _esquina.is_finite() or corrido.length() > LADO
	_esquina = esquina
	var de: Array[Vector4] = []
	var a: Array[Vector4] = []
	for k in _nuevos:
		var v: Vector4 = _nuevos[k]
		var antes: Vector4 = _cuerpos.get(k, Vector4(v.x, v.y, v.z, 0.0))
		if Vector2(antes.x - v.x, antes.y - v.y).length() > 2.0:
			antes = v  # se teletransportó
		de.append(antes)
		a.append(v)
	for k in _cuerpos:
		if not _nuevos.has(k) and de.size() < 8:
			var v: Vector4 = _cuerpos[k]
			de.append(v)
			a.append(Vector4(v.x, v.y, v.z, 0.0))
	_cuerpos = _nuevos
	_nuevos = {}
	_mat.set_shader_parameter("cuantos_cuerpos", de.size())
	_mat.set_shader_parameter("cuantas_gotas", _gotas.size())
	if not de.is_empty():
		_mat.set_shader_parameter("cuerpo_de", PackedVector4Array(de))
		_mat.set_shader_parameter("cuerpo_a", PackedVector4Array(a))
	if not _gotas.is_empty():
		_mat.set_shader_parameter("gotas", PackedVector4Array(_gotas))
	_gotas.clear()
	_mat.set_shader_parameter("borrar", nueva)
	_mat.set_shader_parameter("corrido", Vector2.ZERO if nueva else corrido)
	_mat.set_shader_parameter("esquina", esquina * PASO)
	_mat.set_shader_parameter("dt", clampf(delta, 0.001, 1.0 / 30.0))
	_mat.set_shader_parameter("lluvia", lluvia)
	_mat.set_shader_parameter("azar", randf())
	_vista.render_target_update_mode = SubViewport.UPDATE_ONCE
	zona = Vector4(esquina.x * PASO, esquina.y * PASO, METROS, 1.0)
