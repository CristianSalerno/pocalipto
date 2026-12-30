class_name ModeloVehiculo
extends Node3D
## EL DIBUJO DE UN VEHÍCULO: carga el .glb hecho en Blender, le pone la pintura, y deja a mano sus
## piezas ("puerta_1i", "rueda_di"…) y marcas ("asiento_1", "faro_i"…). Aquí se rompe, se abolla,
## se raja, se quema y se enciende. No sabe nada de manejar: eso es scripts/3d/vehiculo_3d.gd.

const DATOS := preload("res://datos/vehiculos.gd")
const GOLPES_MAX := 6
## Dibujo lejano: a partir de aquí no se dibuja lo de adentro
const INTERIOR_HASTA := 45.0
const VEHICULO_HASTA := 260.0

static var _escenas := {}
static var _manchas: Texture2D
static var _sombreado: Shader
static var _sombreado_vidrio: Shader

var clave := ""
var piezas := {}  # nombre → Node3D
var marcas := {}  # nombre → Transform3D dentro del vehículo
var caja := AABB()  # medida del vehículo entero
var mat: ShaderMaterial
var mat_vidrio: ShaderMaterial
var color := Color.WHITE
var perdidas := {}  # piezas arrancadas o vidrios rotos (nombre → true)
var golpes: Array[Vector4] = []
var _reposo := {}  # nombre → Transform3D de fábrica (puertas, capó, volante)
var _giros := {}  # nombre → giro actual de lo que se abre


static func escena(cual: String) -> PackedScene:
	if not _escenas.has(cual):
		_escenas[cual] = load(DATOS.CARPETA + cual + ".glb")
	return _escenas[cual]


static func manchas() -> Texture2D:
	if _manchas == null:
		# tres ruidos en un dibujo (rojo, verde, azul), hechos una vez al cargar
		var r := FastNoiseLite.new()
		r.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		r.frequency = 0.02
		r.fractal_octaves = 5
		var capas: Array[Image] = []
		for i in 3:
			r.seed = 11 + i * 7
			capas.append(r.get_seamless_image(256, 256))
		var im := Image.create(256, 256, true, Image.FORMAT_RGB8)
		for y in 256:
			for x in 256:
				im.set_pixel(x, y, Color(capas[0].get_pixel(x, y).r, capas[1].get_pixel(x, y).r, capas[2].get_pixel(x, y).r))
		im.generate_mipmaps()
		_manchas = ImageTexture.create_from_image(im)
	return _manchas


func armar(cual: String, semilla: int, color_elegido = null) -> void:
	clave = cual
	var d: Dictionary = DATOS.de(cual)
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	color = color_elegido if color_elegido is Color else d.colores[azar.randi() % d.colores.size()]
	if _sombreado == null:
		_sombreado = load("res://assets/shaders/vehiculo.gdshader")
		_sombreado_vidrio = load("res://assets/shaders/vehiculo_vidrio.gdshader")
	mat = ShaderMaterial.new()
	mat.shader = _sombreado
	mat_vidrio = ShaderMaterial.new()
	mat_vidrio.shader = _sombreado_vidrio
	for m in [mat, mat_vidrio]:
		m.set_shader_parameter("manchas", manchas())
		m.set_shader_parameter("semilla", float(semilla % 97))
		m.set_shader_parameter("mojado", 0.0)
	mat.set_shader_parameter("color_pintura", color)
	mat.set_shader_parameter("color_segundo", d.color2)
	var raiz: Node = escena(cual).instantiate()
	_recorrer(raiz, Transform3D.IDENTITY)
	# las piezas cuelgan de este nodo, sin la raíz del archivo
	for h in raiz.get_children():
		if piezas.has(String(h.name)):
			raiz.remove_child(h)
			h.owner = null
			_sin_duenio(h)
			add_child(h)
	raiz.free()
	desgaste(0.3, 0.4)


func _sin_duenio(n: Node) -> void:
	for h in n.get_children():
		h.owner = null
		_sin_duenio(h)


func _recorrer(n: Node, donde: Transform3D) -> void:
	for h in n.get_children():
		if not h is Node3D:
			continue
		var t: Transform3D = donde * (h as Node3D).transform
		if h is MeshInstance3D:
			var mi := h as MeshInstance3D
			piezas[String(h.name)] = mi
			_reposo[String(h.name)] = mi.transform
			for i in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(i)
				var es_vidrio: bool = m != null and String(m.resource_name).ends_with("vidrio")
				mi.set_surface_override_material(i, mat_vidrio if es_vidrio else mat)
			mi.set_instance_shader_parameter("pieza_en", t.origin)
			mi.visibility_range_end = INTERIOR_HASTA if String(h.name) in ["interior", "volante", "manillar"] else VEHICULO_HASTA
			if String(h.name).begins_with("vidrio") or String(h.name).begins_with("lente") or String(h.name) in ["interior", "volante"]:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var a := t * mi.get_aabb()
			caja = a if caja.size == Vector3.ZERO else caja.merge(a)
		else:
			marcas[String(h.name)] = t
		_recorrer(h, t)


func pieza(nombre: String) -> MeshInstance3D:
	return piezas.get(nombre)


func tiene(nombre: String) -> bool:
	return piezas.has(nombre) and not perdidas.has(nombre)


func marca(nombre: String, si_no := Vector3.ZERO) -> Vector3:
	return marcas[nombre].origin if marcas.has(nombre) else si_no


## Cuántos lugares tiene (cuenta las marcas asiento_1, asiento_2…)
func asientos() -> int:
	var n := 0
	while marcas.has("asiento_%d" % (n + 1)):
		n += 1
	return maxi(n, 1)


## Las ruedas, en orden (di, dd, ti, td… o d, t).
func ruedas() -> Array[Node3D]:
	var r: Array[Node3D] = []
	for n in piezas:
		if String(n).begins_with("rueda_") and not perdidas.has(n):
			r.append(piezas[n])
	return r


func desgaste(oxido: float, mugre: float) -> void:
	mat.set_shader_parameter("oxido", oxido)
	mat.set_shader_parameter("suciedad", mugre)
	mat_vidrio.set_shader_parameter("suciedad", mugre)


func poner(que: String, cuanto: float) -> void:
	mat.set_shader_parameter(que, cuanto)
	if que in ["dentro", "luces", "opticas"]:
		mat_vidrio.set_shader_parameter(que, cuanto)


## Una abolladura en ese punto del vehículo. Si ya hay una cerca, se hunde más.
func abollar(punto: Vector3, hondo: float) -> void:
	var cual := -1
	for i in golpes.size():
		if Vector3(golpes[i].x, golpes[i].y, golpes[i].z).distance_to(punto) < 0.6:
			cual = i
	if cual < 0:
		if golpes.size() < GOLPES_MAX:
			golpes.append(Vector4(punto.x, punto.y, punto.z, 0.0))
			cual = golpes.size() - 1
		else:
			cual = 0
			for i in golpes.size():
				if golpes[i].w < golpes[cual].w:
					cual = i
			if golpes[cual].w > hondo:
				return
			golpes[cual] = Vector4(punto.x, punto.y, punto.z, 0.0)
	golpes[cual].w = minf(golpes[cual].w + hondo, 0.27)
	_pasar_golpes()


func desabollar(queda := 0.35) -> void:
	for i in golpes.size():
		golpes[i].w *= queda
	_pasar_golpes()


func _pasar_golpes() -> void:
	var a := PackedVector4Array()
	for i in GOLPES_MAX:
		a.append(golpes[i] if i < golpes.size() else Vector4.ZERO)
	mat.set_shader_parameter("golpes", a)


## Quita una pieza (y con ella lo que lleve puesto: la puerta se va con su vidrio).
func quitar(nombre: String) -> bool:
	if not tiene(nombre):
		return false
	perdidas[nombre] = true
	(piezas[nombre] as Node3D).visible = false
	for h in (piezas[nombre] as Node3D).get_children():
		if piezas.has(String(h.name)):
			perdidas[String(h.name)] = true
	return true


func devolver(nombre: String) -> void:
	if perdidas.erase(nombre):
		(piezas[nombre] as Node3D).visible = true
		for h in (piezas[nombre] as Node3D).get_children():
			perdidas.erase(String(h.name))
			(h as Node3D).visible = true


func rajar(nombre: String, cuanto: float) -> void:
	if piezas.has(nombre):
		(piezas[nombre] as MeshInstance3D).set_instance_shader_parameter("rajado", clampf(cuanto, 0.0, 1.0))


## Todos los vidrios que quedan sanos
func vidrios() -> PackedStringArray:
	var r := PackedStringArray()
	for n in piezas:
		if String(n).begins_with("vidrio_") and not perdidas.has(n):
			r.append(n)
	return r


## Abre algo que tiene bisagra: 0 cerrado … 1 abierto del todo.
func abrir(nombre: String, cuanto: float) -> void:
	if not piezas.has(nombre):
		return
	var n: Node3D = piezas[nombre]
	var t: Transform3D = _reposo[nombre]
	var giro := Basis.IDENTITY
	if nombre == "capo":
		giro = Basis(Vector3.RIGHT, cuanto * 0.95)
	elif nombre in ["cajon", "camilla"]:  # estos no giran: se deslizan hacia atrás
		n.position = t.origin + Vector3(0, 0, cuanto * 1.3)
		_giros[nombre] = cuanto
		return
	elif nombre == "cajon_tapa":
		giro = Basis(Vector3.BACK, cuanto * 1.7)
	elif nombre == "cartel_pare":
		giro = Basis(Vector3.UP, -cuanto * PI * 0.5)
	elif nombre == "baul":
		# la compuerta de la camioneta y la del acoplado tienen las bisagras abajo
		var alto: AABB = (n as MeshInstance3D).get_aabb()
		giro = Basis(Vector3.RIGHT, cuanto * 1.5 if alto.get_center().y > 0.08 and alto.size.y > alto.size.z else -cuanto * 1.15)
	elif nombre == "puerta_1d" and piezas.has("puerta_1d_hoja"):  # el bus: dos hojas que se pliegan
		giro = Basis(Vector3.UP, cuanto * 1.45)
		piezas["puerta_1d_hoja"].transform = _reposo["puerta_1d_hoja"] * Transform3D(Basis(Vector3.UP, -cuanto * 2.8), Vector3.ZERO)
	elif nombre.begins_with("puerta_tras"):
		giro = Basis(Vector3.UP, cuanto * 1.7 * (-1.0 if nombre.ends_with("i") else 1.0))
	else:
		giro = Basis(Vector3.UP, cuanto * 1.15 * (-1.0 if nombre.ends_with("i") else 1.0))
	n.transform = Transform3D(giro * t.basis, t.origin)
	_giros[nombre] = cuanto


func abierto(nombre: String) -> float:
	return _giros.get(nombre, 0.0)


func reposo(nombre: String) -> Transform3D:
	return _reposo.get(nombre, Transform3D.IDENTITY)


## Un pedazo suelto para que salga volando: la malla de la pieza con su pintura.
func copia_de(nombre: String) -> MeshInstance3D:
	var o: MeshInstance3D = piezas[nombre]
	var c := MeshInstance3D.new()
	c.mesh = o.mesh
	for i in o.mesh.get_surface_count():
		c.set_surface_override_material(i, o.get_surface_override_material(i))
	c.set_instance_shader_parameter("pieza_en", o.get_instance_shader_parameter("pieza_en"))
	return c


## Lo deja como un esqueleto quemado: sin vidrios, sin lo que vuela en la explosión.
func quemar(azar: RandomNumberGenerator) -> void:
	poner("quemado", 1.0)
	for v in vidrios():
		quitar(v)
	for n in piezas.keys():
		var s := String(n)
		if s.begins_with("lente") or s.begins_with("espejo") or s.begins_with("paragolpes") and azar.randf() < 0.6 \
				or s in ["capo", "baul"] and azar.randf() < 0.55 or s.begins_with("puerta_") and azar.randf() < 0.35:
			quitar(s)
