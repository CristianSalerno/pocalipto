extends Node3D
## LLUVIA EN LOS VIDRIOS Y LIMPIAPARABRISAS (interruptor "lluvia_vidrio" de scripts/fisica.gd, menú F2).
## Cuelga de cada vehículo con vidrios (lo pone vehiculo_3d.gd con LluviaVidrio.poner_en(self)).
##   · El agua la dibuja shaders/vidrio_lluvia.gdshader como segunda pasada del material del vidrio. Con todo seco
##     o de lejos esa pasada se quita, así que no cuesta nada. Aquí solo se llevan las cuentas (cuánta agua hay,
##     cuánto corrieron los chorros, por dónde va la escobilla).
##   · Los brazos se miden sobre la pieza "vidrio_parabrisas" de cada modelo (ancho, alto, inclinación y curva):
##     no hay nada puesto a mano para un auto en particular.
##   · Barren solos con lluvia y el motor en marcha, más rápido cuanto más llueve. Motor apagado: terminan la
##     vuelta y se guardan. Sin batería: se quedan clavados donde están.

const CERCA := 45.0  # metros: más lejos no se dibuja el agua ni se mueven los brazos
const VENTANA_LLUVIA := 0.04
const SE_MOJA := 0.16  # por segundo con lluvia fuerte
const SE_SECA := 1.0 / 70.0
const ANCHO_BRAZOS := 0.8  # vidrios más angostos (moto, lancha) no llevan

static var _sombreado: Shader
static var _planos := {}  # modelo → {pieza → medidas}
static var _malla: ArrayMesh
static var _mat_brazo: StandardMaterial3D

var v: Node3D  # el vehículo
var agua := 0.0
var _mat: ShaderMaterial
var _reloj := 0.0
var _corridas := Vector4.ZERO
var _sentido := 1.0
var _lados := 0.0
var _vuelta := 0.0
var _ritmo := 3.0
var _guardadas := 1000.0
var _trabadas := 0.0
var _espera := 0.0
var _brazos: Array = []  # [malla, medidas, x del eje]
var _puesto := false
var _mirar := 0.0
var _bajo_techo := false
var _junta := 0.0
var _cerca := false
var _snd: AudioStreamPlayer3D
var _ultimo_rel := Vector3.ZERO


## Lo llama cada vehículo al nacer. Si no tiene vidrios, no pone nada.
static func poner_en(vehiculo: Node3D) -> void:
	var medidas := _medir_modelo(vehiculo.dibujo, vehiculo.modelo)
	if medidas.is_empty():
		return
	var n := new()
	n.name = "LluviaVidrio"
	n.v = vehiculo
	vehiculo.dibujo.add_child(n)
	n._preparar(medidas)


static func sombreado() -> Shader:
	if _sombreado == null:
		_sombreado = load("res://shaders/vidrio_lluvia.gdshader")
		if not Ajustes.calidad_alta:  # (compus lentas y web: sin copiar la pantalla para la refracción)
			_sombreado = _sombreado.duplicate()
			_sombreado.code = _sombreado.code.replace("#define REFRACTA\n", "")
	return _sombreado


func _preparar(medidas: Dictionary) -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = sombreado()
	_mat.render_priority = 1  # siempre después del vidrio seco
	for nombre in medidas:
		var m: Dictionary = medidas[nombre]
		var mi: MeshInstance3D = v.dibujo.piezas[nombre]
		mi.set_instance_shader_parameter("gota_plano", Vector4(m.normal.x, m.normal.y, m.normal.z, m.tipo))
		mi.set_instance_shader_parameter("gota_centro", m.centro)
		if m.largo <= 0.0:
			continue
		mi.set_instance_shader_parameter("gota_brazos", Vector4(m.ejes[0], m.ejes[-1], m.eje_y, m.largo))
		mi.set_instance_shader_parameter("gota_angulos", Vector2(m.desde, m.hasta))
		for x in m.ejes:
			var b := MeshInstance3D.new()
			b.mesh = _malla_brazo()
			b.material_override = _mat_brazo
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			b.visibility_range_end = CERCA
			mi.add_child(b)
			_brazos.append([b, m, x, mi])
	_poner_brazos()
	Fisica.cambiada.connect(_interruptor)
	_interruptor("lluvia_vidrio", Fisica.on("lluvia_vidrio"))


func _interruptor(clave: String, si: bool) -> void:
	if clave != "lluvia_vidrio":
		return
	set_process(si)
	for b in _brazos:
		b[0].visible = si
	_esconder_fijas(si)
	if not si:
		agua = 0.0
		_vuelta = 0.0
		_guardadas = 1000.0
		_mostrar(false)


## Los modelos traen limpiaparabrisas esculpidos, quietos: mientras están los que barren, esos no se dibujan
## (el sombreador los reconoce por el color y por estar en la base del vidrio).
func _esconder_fijas(si: bool) -> void:
	if _brazos.is_empty():
		return
	var caja := AABB()
	var panios := 0
	for nombre: String in v.dibujo.piezas:
		if nombre.begins_with("vidrio_parabrisas"):
			var mi: MeshInstance3D = v.dibujo.piezas[nombre]
			var en: Vector3 = mi.get_instance_shader_parameter("pieza_en")
			var a := AABB(mi.get_aabb().position + en, mi.get_aabb().size)
			caja = a if panios == 0 else caja.merge(a)
			panios += 1
	var abajo: float = 0.12 if panios > 1 else (-0.02 if v.modelo == "suv" else 0.03)  # (en la suv hay una moldura negra pegada)
	var desde := caja.position + Vector3(0.045, -abajo, -0.12)
	var hasta := caja.end - Vector3(0.045, 0, 0)
	if panios == 1:
		hasta.y = caja.position.y + 0.16
	v.dibujo.mat.set_shader_parameter("fijas_desde", desde if si else Vector3.ZERO)
	v.dibujo.mat.set_shader_parameter("fijas_hasta", hasta if si else Vector3.ZERO)


func _mostrar(si: bool) -> void:
	if si == _puesto:
		return
	_puesto = si
	v.dibujo.mat_vidrio.next_pass = _mat if si else null


func _process(delta: float) -> void:
	var clima: Node = v.mundo.clima if v.mundo and v.mundo.get("clima") else null
	if clima == null:
		return
	paso(delta, clima.valor("lluvia"))


## Un fotograma con esta lluvia encima (0..1). Suelto para poder probarlo sin la partida.
func paso(delta: float, cae: float) -> void:
	if agua <= 0.0 and cae < VENTANA_LLUVIA and _vuelta == 0.0:
		_mostrar(false)
		return
	_mirar -= delta
	if _mirar <= 0.0:
		_mirar = randf_range(0.3, 0.5)
		var cam := get_viewport().get_camera_3d()
		_cerca = cam != null and cam.global_position.distance_to(global_position) < CERCA
		_bajo_techo = _hay_techo()
	if _bajo_techo:
		cae = 0.0
	if cae >= VENTANA_LLUVIA:
		agua = move_toward(agua, clampf(0.45 + cae * 0.6, 0.0, 1.0), delta * SE_MOJA * (0.35 + cae))
	else:
		cae = 0.0
		agua = move_toward(agua, 0.0, delta * SE_SECA * (1.0 + absf(v.velocidad) * 0.06))
	if not _cerca:
		_reloj += delta * cae
		_mostrar(false)
		return
	# De lejos basta con un paso cada tanto: casi no se nota y son muchos autos
	_junta += delta
	if not v.conduzco and not v.conducido and Engine.get_process_frames() % 2 != get_instance_id() % 2:
		return
	delta = _junta
	_junta = 0.0
	_reloj = fmod(_reloj + delta * cae, 8192.0)
	var anda: float = v.velocidad
	var viento := clampf(absf(anda) / 13.0, 0.0, 1.6) * signf(anda)  # a unos 45 km/h el viento le gana al peso
	_sentido = lerpf(_sentido, clampf(1.0 - viento * 1.25, -1.0, 1.0), 1.0 - exp(-delta * 1.5))
	_lados = lerpf(_lados, smoothstep(5.0, 14.0, anda), 1.0 - exp(-delta * 1.2))
	var peso := 0.05 + 0.06 * agua
	_corridas.x += delta * _sentido * (peso + maxf(-_sentido, 0.0) * absf(anda) * 0.012)
	_corridas.y += delta * peso
	_corridas.z += delta * _lados * (0.05 + absf(anda) * 0.014)
	_corridas.w += delta * peso
	_barrer(delta, cae)
	_mostrar(agua > 0.002)
	if _puesto:
		_mat.set_shader_parameter("agua", agua)
		_mat.set_shader_parameter("reloj", _reloj)
		_mat.set_shader_parameter("lluvia", cae)
		_mat.set_shader_parameter("corridas", _corridas)
		_mat.set_shader_parameter("viento", Vector2(_sentido, _lados))
		_mat.set_shader_parameter("barrido", Vector4(_vuelta, _ritmo, _guardadas, _trabadas))


## ¿Tiene corriente para mover las escobillas?
func _con_bateria() -> bool:
	return not v.explotado and not v.le_falta("bateria")


func _barrer(delta: float, cae: float) -> void:
	if _brazos.is_empty():
		return
	var anda: bool = v.motor_andando() and _con_bateria()
	if _vuelta == 0.0:
		_guardadas = minf(_guardadas + delta, 900.0)
		_espera -= delta
		if not anda or cae <= 0.0 or agua < 0.12 or _espera > 0.0 or not _alguno_sano():
			return
		# Llovizna: una pasada tranquila y descansa. Tormenta: sin parar.
		_ritmo = lerpf(3.4, 7.6, clampf(cae, 0.0, 1.0))
		_vuelta = 0.0001
		_trabadas = 0.0
		_sonar(0)
	elif not _con_bateria():
		_trabadas = minf(_trabadas + delta, 900.0)  # clavadas a medio camino
		return
	var antes := _vuelta
	_vuelta += _ritmo * delta
	if antes < PI and _vuelta >= PI:
		_sonar(1)
	if _vuelta >= TAU:
		_vuelta = 0.0
		_guardadas = 0.0
		_trabadas = 0.0
		_espera = maxf(lerpf(3.2, -0.6, clampf(cae, 0.0, 1.0)), 0.0)
	_poner_brazos()


func _alguno_sano() -> bool:
	for b in _brazos:
		if v.dibujo.tiene(b[3].name):
			return true
	return false


func _sonar(vuelta: int) -> void:
	if not Fisica.on("sonido") or DisplayServer.get_name() == "headless":
		return
	if _snd == null:
		_snd = AudioStreamPlayer3D.new()
		_snd.bus = &"Ambiente" if AudioServer.get_bus_index(&"Ambiente") >= 0 else &"Master"
		_snd.unit_size = 1.6
		_snd.max_distance = 14.0
		add_child(_snd)
		_snd.global_position = _brazos[0][3].to_global(_brazos[0][1].centro)
	_snd.stream = load("res://assets/audio/mundo/lluvia/escobilla_%d.wav" % (vuelta + 1))
	_snd.volume_db = -9.0
	_snd.pitch_scale = clampf(_ritmo / 5.2, 0.7, 1.4) * randf_range(0.97, 1.03)
	_snd.play()


## Los brazos siguen la curva del vidrio: van apoyados en dos puntos de su superficie.
func _poner_brazos() -> void:
	var cuanto := 0.5 - 0.5 * cos(_vuelta)
	for b in _brazos:
		var m: Dictionary = b[1]
		var a: float = lerpf(m.desde, m.hasta, cuanto)
		var dir := Vector2(cos(a), sin(a))
		var eje := Vector2(b[2], m.eje_y)
		var p0: Vector3 = _punto(m, eje + dir * m.largo * 0.3)
		var p1 := _punto(m, eje + dir * m.largo * 0.98)
		var y := (p1 - p0).normalized()
		var x := y.cross(m.normal).normalized()
		var z := x.cross(y)
		var origen: Vector3 = p0 - y * m.largo * 0.3
		b[0].transform = Transform3D(Basis(x, y * m.largo, z), origen + z * 0.008)


static func _punto(m: Dictionary, p: Vector2) -> Vector3:
	var c: Array = m.curva
	var h: float = c[0] + c[1] * p.x * p.x + c[2] * p.y + c[3] * p.y * p.y
	return m.centro + m.ex * p.x + m.ey * p.y + m.normal * h


## Techo o puente encima: el mapa de cobijos (que ya usa la lluvia) y, si no dice nada, un rayo hacia arriba.
func _hay_techo() -> bool:
	if not is_instance_valid(v.mundo) or not v.mundo is Node3D:
		return false
	var p: Vector3 = v.global_position + Vector3.UP * 1.2
	var cobijos: Node = v.mundo.get_node_or_null("Cobijos")
	var j: Node3D = v.mundo.get("jugador")
	if cobijos and j and j.global_position.distance_to(p) < 55.0 and p.y < cobijos.alto(p):
		return true
	if not _cerca:
		return false
	var rayo := PhysicsRayQueryParameters3D.create(p + Vector3.UP * v.alto_choque, p + Vector3.UP * 14.0)
	rayo.exclude = [v.get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(rayo).is_empty()


# --- Medidas (una sola vez por modelo) ------------------------------------------

static func _medir_modelo(dibujo: Node3D, modelo: String) -> Dictionary:
	if _planos.has(modelo):
		return _planos[modelo]
	var todas := {}
	for nombre: String in dibujo.piezas:
		if not nombre.begins_with("vidrio_"):
			continue
		var mi: MeshInstance3D = dibujo.piezas[nombre]
		for s in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s)
			if mat and String(mat.resource_name).ends_with("vidrio"):
				var m := _medir(mi.mesh.surface_get_arrays(s), nombre, mi, dibujo)
				if not m.is_empty():
					todas[nombre] = m
				break
	_planos[modelo] = todas
	return todas


static func _medir(datos: Array, nombre: String, mi: MeshInstance3D, dibujo: Node3D) -> Dictionary:
	var pts: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	if pts.size() < 3:
		return {}
	var idx := PackedInt32Array()
	if datos[Mesh.ARRAY_INDEX] != null:
		idx = datos[Mesh.ARRAY_INDEX]
	else:
		idx.resize(pts.size())
		for i in pts.size():
			idx[i] = i
	var tipo := 2
	var guia := Vector3.RIGHT
	if nombre.contains("parabrisas"):
		tipo = 1
		guia = Vector3.FORWARD
	elif nombre.contains("luneta") or nombre.contains("tras"):
		tipo = 3
		guia = Vector3.BACK
	else:
		var en: Vector3 = mi.position
		var p: Node = mi.get_parent()
		while p and p != dibujo and p is Node3D:
			en += p.position
			p = p.get_parent()
		if en.x + mi.get_aabb().get_center().x < 0.0:
			guia = Vector3.LEFT
	var n := Vector3.ZERO
	for i in range(0, idx.size() - 2, 3):
		var c := (pts[idx[i + 1]] - pts[idx[i]]).cross(pts[idx[i + 2]] - pts[idx[i]])
		n += c * signf(c.dot(guia))
	if n.length() < 0.00001 or absf(n.normalized().y) > 0.985:
		return {}
	n = n.normalized()
	var ey := (Vector3.UP - n * n.y).normalized()
	var ex := n.cross(ey)
	var mn := Vector2.INF
	var mx := -Vector2.INF
	for p in pts:
		var q := Vector2(p.dot(ex), p.dot(ey))
		mn = mn.min(q)
		mx = mx.max(q)
	var medio := (mn + mx) * 0.5
	var fondo := 0.0
	for p in pts:
		fondo += p.dot(n) / pts.size()
	var centro := ex * medio.x + ey * medio.y + n * fondo
	var m := {"tipo": tipo, "normal": n, "centro": centro, "ex": ex, "ey": ey, "largo": 0.0, "ejes": []}
	var a := (mx.x - mn.x) * 0.5
	var b := (mx.y - mn.y) * 0.5
	if tipo != 1 or a * 2.0 < ANCHO_BRAZOS or b * 2.0 < 0.3:
		return m
	m["curva"] = _curva(pts, centro, ex, ey, n)
	# El parabrisas se angosta arriba: la escobilla no puede pasarse del parante
	var arriba := 0.0
	for p in pts:
		if (p - centro).dot(ey) > b * 0.55:
			arriba = maxf(arriba, absf((p - centro).dot(ex)))
	m["eje_y"] = -b - 0.015
	m["desde"] = 0.075
	if a * 2.0 < 1.15:  # uno solo, desde el medio
		m.largo = minf(b * 2.0 * 0.92, a * 0.93)
		m.ejes = [0.0]
		m["desde"] = 0.12
		m["hasta"] = PI - 0.12
	else:
		m.largo = minf(b * 2.0 * 0.92, a * 0.92)
		var x2 := minf(a * 0.95 - m.largo, a * 0.2)
		var x1 := maxf(x2 - maxf(m.largo * 1.0, a * 0.75), -a * 0.82)
		m.ejes = [x1, x2]
		m["hasta"] = clampf(acos(clampf((-arriba * 0.94 - x1) / m.largo, -0.6, 0.35)), deg_to_rad(75), deg_to_rad(118))
	return m


## Cuánto se comba el vidrio hacia fuera: h = c0 + c1·x² + c2·y + c3·y² (mínimos cuadrados).
static func _curva(pts: PackedVector3Array, centro: Vector3, ex: Vector3, ey: Vector3, n: Vector3) -> Array:
	var f: Array = []
	for i in 4:
		f.append([0.0, 0.0, 0.0, 0.0, 0.0])
		f[i][i] = 0.0001
	for p in pts:
		var d := p - centro
		var x := d.dot(ex)
		var y := d.dot(ey)
		var base := [1.0, x * x, y, y * y]
		for i in 4:
			for j in 4:
				f[i][j] += base[i] * base[j]
			f[i][4] += base[i] * d.dot(n)
	for i in 4:
		for k in 4:
			if k != i:
				var q: float = f[k][i] / f[i][i]
				for j in range(i, 5):
					f[k][j] -= q * f[i][j]
	return [f[0][4] / f[0][0], f[1][4] / f[1][1], f[2][4] / f[2][2], f[3][4] / f[3][3]]


## Un brazo de largo 1 a lo largo de Y, apoyado en z = 0: brazo, muelle y goma. Lo comparten todos.
static func _malla_brazo() -> ArrayMesh:
	if _malla:
		return _malla
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [desde y, hasta y, ancho abajo, ancho arriba, z abajo, z arriba, grosor, corrido en x]
	_barra(st, 0.0, 0.30, 0.008, 0.006, 0.004, 0.020, 0.006)
	_barra(st, 0.30, 0.66, 0.005, 0.004, 0.020, 0.018, 0.005)
	_barra(st, 0.44, 0.84, 0.0035, 0.0035, 0.012, 0.012, 0.006)
	_barra(st, 0.28, 1.0, 0.0035, 0.0035, 0.003, 0.003, 0.010)
	_barra(st, -0.025, 0.025, 0.016, 0.016, 0.006, 0.006, 0.014)
	st.generate_normals()
	_malla = st.commit()
	_mat_brazo = StandardMaterial3D.new()
	_mat_brazo.albedo_color = Color(0.025, 0.025, 0.027)
	_mat_brazo.roughness = 0.45
	return _malla


static func _barra(st: SurfaceTool, y0: float, y1: float, a0: float, a1: float, z0: float, z1: float, g: float) -> void:
	var p := [Vector3(-a0, y0, z0 - g * 0.5), Vector3(a0, y0, z0 - g * 0.5), Vector3(a0, y0, z0 + g * 0.5), Vector3(-a0, y0, z0 + g * 0.5),
		Vector3(-a1, y1, z1 - g * 0.5), Vector3(a1, y1, z1 - g * 0.5), Vector3(a1, y1, z1 + g * 0.5), Vector3(-a1, y1, z1 + g * 0.5)]
	st.set_smooth_group(-1)
	for c in [[0, 1, 2, 3], [7, 6, 5, 4], [4, 5, 1, 0], [5, 6, 2, 1], [6, 7, 3, 2], [7, 4, 0, 3]]:
		for i in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(p[c[i]])


## Para precalentar.gd: el agua no está puesta con todo seco, así que se prepara aquí y no da tirón al empezar a llover.
func materiales_para_precalentar() -> Array:
	return [_mat]
