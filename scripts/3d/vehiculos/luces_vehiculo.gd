class_name LucesVehiculo
extends RefCounted
## RUEDAS Y ÓPTICAS CON DETALLE (VR-01): le dice al dibujo del vehículo dónde están sus lámparas, las prende
## y apaga como una bombita de verdad (calienta y se enfría), hace parpadear los giros, y pone halos y el
## resplandor rojo de atrás. Las lámparas de cada modelo están en datos/opticas.gd (salen solas del modelo:
## tools/vehiculos_opticas.gd). Interruptores (F2): "vr_ruedas" y "vr_opticas".

const OPTICAS := preload("res://datos/opticas.gd")
const HALO := preload("res://assets/shaders/halo_luz.gdshader")
const LETRAS := preload("res://assets/texturas/vehiculos/cubierta_letras.png")
const HAZ := preload("res://assets/texturas/vehiculos/haz_faro.png")
const TIBIO := Color(1.0, 0.80, 0.52)
const ROJO := Color(1.0, 0.05, 0.02)
const AMBAR := Color(1.0, 0.42, 0.05)
const PARPADEO := 0.72  # segundos de cada tic-tac de los giros

static var _mat_halo: ShaderMaterial
static var _malla: QuadMesh

var v: Node3D
var luz := 0.0  # 0 apagadas … 1 encendidas del todo
var freno := 0.0
var reversa := 0.0
var giro := [0.0, 0.0]  # izquierda, derecha
var _ruedas: Array = []  # [pieza, radio, medio ancho, tipo, borrosa puesta]
var _halos: Array = []  # [malla, clase, lado]
var _roja: OmniLight3D
var _con_opticas := false
var _con_ruedas := false
var _quiere := 0.0  # segundos que lleva doblando para el mismo lado
var _reloj := 0.0
var _puesto := {}


func _init(vehiculo: Node3D) -> void:
	v = vehiculo
	v.dibujo.mat.set_shader_parameter("letras", LETRAS)
	var tacos: float = 2.0 if v.peso.man.tacos == 1 else 1.0
	for n in v.dibujo.piezas:
		if String(n).begins_with("rueda_"):
			var m: MeshInstance3D = v.dibujo.piezas[n]
			var c := m.get_aabb().size
			if c.y > 0.15:
				_ruedas.append([m, c.y * 0.5, maxf(c.x * 0.5, 0.01), tacos, -1.0])
	var o: Dictionary = OPTICAS.de(v.modelo)
	var focos := PackedVector4Array()
	for f in o.get("faros", []).slice(0, 6):
		focos.append(Vector4(f[0], f[1], f[2], maxf(f[3], 0.012)))
	focos.resize(6)
	var pilotos := PackedVector4Array()
	for tipo in ["rojas", "giros", "blancas"]:
		for f in o.get(tipo, []).slice(0, 4 if tipo != "blancas" else 2):
			pilotos.append(Vector4(f[0], f[1], f[2], clampf(maxf(f[3], f[4]), 0.015, 0.09)))
	pilotos.resize(10)
	v.dibujo.mat.set_shader_parameter("focos", focos)
	v.dibujo.mat_vidrio.set_shader_parameter("focos", focos)
	v.dibujo.mat.set_shader_parameter("pilotos", pilotos)
	repasar()


## Alguien tocó un interruptor (o el vehículo es nuevo).
func repasar() -> void:
	_con_ruedas = PesoVehiculo.on("ruedas")
	_con_opticas = PesoVehiculo.on("opticas")
	for r in _ruedas:
		r[4] = 0.0
		r[0].set_instance_shader_parameter("rueda", Vector4(r[1], r[2], 0.0, r[3]) if _con_ruedas else Vector4.ZERO)
	_puesto.clear()
	_poner("opticas", 1.0 if _con_opticas else 0.0)
	for f in v.faros:
		_haz(f)
	if not _con_opticas:
		_poner("giro_i", 0.0)
		_poner("giro_d", 0.0)
		for h in _halos:
			h[0].visible = false
		if _roja:
			_roja.visible = false


func _haz(f: SpotLight3D) -> void:
	f.light_projector = HAZ if _con_opticas else null


func _poner(que: String, cuanto: float) -> void:
	if _puesto.get(que, -1.0) != cuanto:
		_puesto[que] = cuanto
		v.dibujo.poner(que, cuanto)


## Todavía hay algo prendido o enfriándose: el vehículo no se puede dormir.
func despiertas() -> bool:
	return _con_opticas and (freno > 0.0 or reversa > 0.0 or giro[0] > 0.0 or giro[1] > 0.0 or luz != _meta_luz())


func _meta_luz() -> float:
	return 1.0 if v.luces_on and not v.explotado and not v.le_falta("bateria") else 0.0


static func _bombita(ahora: float, hasta: float, delta: float) -> float:
	var r := lerpf(ahora, hasta, 1.0 - exp(-(24.0 if hasta > ahora else 13.0) * delta))
	return hasta if absf(r - hasta) < 0.01 else r


func paso(delta: float) -> void:
	if _con_ruedas:
		_borrosas()
	if not _con_opticas:
		_poner("luces", _meta_luz())
		_poner("freno", 1.0 if v.frenando_ahora and v.conducido else 0.0)
		_poner("reversa", 1.0 if v.conducido and v.velocidad < -0.4 else 0.0)
		return
	var hay: bool = not v.explotado and not v.le_falta("bateria")
	luz = _bombita(luz, _meta_luz(), delta)
	freno = _bombita(freno, 1.0 if hay and v.conducido and v.frenando_ahora else 0.0, delta)
	reversa = _bombita(reversa, 1.0 if hay and v.conducido and v.velocidad < -0.4 else 0.0, delta)
	_paso_giros(hay, delta)
	_poner("luces", luz)
	_poner("freno", freno)
	_poner("reversa", reversa)
	_poner("giro_i", giro[0])
	_poner("giro_d", giro[1])
	_paso_halos()


## Los giros se prenden solos al doblar sostenido; volcado, parpadean los dos (balizas).
func _paso_giros(hay: bool, delta: float) -> void:
	var dobla: float = v.giro_volante if v.conducido and absf(v.velocidad) < 17.0 else 0.0
	if absf(dobla) > 0.45:
		_quiere = clampf(_quiere + signf(dobla) * delta, -1.4, 1.4)
	else:
		_quiere = move_toward(_quiere, 0.0, delta)
	var balizas: bool = hay and v.volcado and v.tomado
	var i: bool = hay and (_quiere > 0.35 or balizas)
	var d: bool = hay and (_quiere < -0.35 or balizas)
	_reloj = fposmod(_reloj + delta, PARPADEO) if i or d else 0.0
	var tic := _reloj < PARPADEO * 0.5
	giro[0] = _bombita(giro[0], 1.0 if i and tic else 0.0, delta)
	giro[1] = _bombita(giro[1], 1.0 if d and tic else 0.0, delta)


## Cuanto más rápido gira la rueda, más se mezcla su dibujo (si no, parece girar para atrás).
func _borrosas() -> void:
	for r in _ruedas:
		var eje := 1 if String(r[0].name).contains("_t") else 0
		var rapidez: float = absf(v.peso.giran[eje] if v.peso.usa_suspension() else v.velocidad) / r[1]
		var b := smoothstep(11.0, 42.0, rapidez)
		if absf(b - r[4]) > 0.02 or (b == 0.0 and r[4] != 0.0):
			r[4] = b
			r[0].set_instance_shader_parameter("rueda", Vector4(r[1], r[2], b, r[3]))


func _paso_halos() -> void:
	var algo: float = maxf(maxf(luz, freno), maxf(maxf(giro[0], giro[1]), reversa))
	if algo > 0.0 and _halos.is_empty():
		_crear_halos()
	var noche: float = clampf(v.factor_luz * 1.4, 0.0, 1.0)
	var vivo := lerpf(0.30, 1.0, noche)
	for h in _halos:
		var fuerza := 0.0
		match int(h[1]):
			0: fuerza = luz * 1.0
			1: fuerza = luz * 0.35 * noche + freno * 1.1
			2: fuerza = float(giro[h[2]]) * 0.9
			3: fuerza = reversa * 0.7
		if h[3] != "" and v.dibujo.piezas.has(h[3]) and not v.dibujo.tiene(h[3]):
			fuerza = 0.0
		fuerza *= vivo
		if h[5] != fuerza:
			h[5] = fuerza
			h[0].visible = fuerza > 0.01
			h[0].set_instance_shader_parameter("mira", Vector4(h[4].x, h[4].y, h[4].z, fuerza))
	var roja: float = (luz * 0.16 + freno * 0.55) * noche if v.conducido else 0.0
	if roja > 0.01 and _roja == null and v.modelo in OPTICAS.LISTA and not OPTICAS.de(v.modelo).get("rojas", []).is_empty():
		_roja = OmniLight3D.new()
		_roja.light_color = Color(1.0, 0.10, 0.05)
		_roja.omni_range = 5.0
		_roja.omni_attenuation = 1.4
		_roja.shadow_enabled = false
		_roja.light_volumetric_fog_energy = 0.0
		_roja.light_specular = 0.3
		_roja.position = Vector3(0.0, 0.7, v._caja.end.z + 0.45)
		v.cuerpo.add_child(_roja)
	if _roja:
		_roja.visible = roja > 0.01
		_roja.light_energy = roja


func _crear_halos() -> void:
	if _mat_halo == null:
		_mat_halo = ShaderMaterial.new()
		_mat_halo.shader = HALO
		_malla = QuadMesh.new()
		_malla.size = Vector2.ONE
	var o: Dictionary = OPTICAS.de(v.modelo)
	for f in o.get("faros", []).slice(0, 4):
		_halo(f, 0, TIBIO, 0.62)
	for f in o.get("rojas", []).slice(0, 2):
		_halo(f, 1, ROJO, 0.46)
	for f in o.get("giros", []).slice(0, 4):
		_halo(f, 2, AMBAR, 0.36)
	for f in o.get("blancas", []).slice(0, 2):
		_halo(f, 3, Color(1.0, 0.95, 0.85), 0.36)


func _halo(f: Array, clase: int, tono: Color, talla: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = _malla
	m.material_override = _mat_halo
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 150.0
	m.extra_cull_margin = 1.0
	m.position = Vector3(f[0], f[1], f[2])
	m.scale = Vector3.ONE * talla
	m.visible = false
	v.cuerpo.add_child(m)
	m.set_instance_shader_parameter("tono", tono)
	var lente := ""
	if clase == 0:
		lente = "lente_d" + ("i" if f[0] < 0.0 else "d")
	_halos.append([m, clase, 0 if f[0] < 0.0 else 1, lente, Vector3(0, 0, -1 if f[2] < 0.0 else 1), -1.0])
