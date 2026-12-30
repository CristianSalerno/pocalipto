extends Node3D
## LOS RASTROS DE UNA ALDEA (AL-05): dos huellas de ruedas enormes desde la entrada hasta la ruta más cercana,
## con latas de gaseosa y alambrados con mechones rubios al costado. Salen de la posición de la aldea, sin azar
## nuevo: por eso todos ven lo mismo online y no hace falta guardarlos.
## Las huellas son una sola malla y las latas un solo MultiMesh: casi no cuestan nada al dibujar.

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const LARGO := 420.0  # hasta dónde siguen, como mucho: si la ruta está más lejos o tapada, se pierden en el bosque
const ANCHO := 0.85  # cada huella (las ruedas de Big Bertha)
const SEPARADAS := 1.35  # del centro a cada huella
const LATAS := 40
const CADA_ALAMBRADO := 34.0
const VER := 260.0
const SE_NOTAN := 5.0

var mundo: Node3D
var aldea: Node3D
var camino: Array[Vector3] = []  # el centro de las huellas, un punto por metro
var alambrados: Array[Vector3] = []
var vistos := false
var ruta_a := INF  # a cuántos metros está la ruta más cercana
var _t := 0.0


func poner(p_aldea: Node3D) -> void:
	aldea = p_aldea
	mundo = aldea.mundo
	top_level = true
	global_transform = Transform3D.IDENTITY
	_trazar()
	if camino.size() < 8:
		return
	_huellas()
	_latas()
	for i in range(int(CADA_ALAMBRADO * 0.6), camino.size() - 4, int(CADA_ALAMBRADO)):
		_alambrado(i, 1.0 if (i / int(CADA_ALAMBRADO)) % 2 == 0 else -1.0)


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or mundo == null or mundo.jugador == null or camino.is_empty():
		return
	_t = 0.7
	var j: Vector3 = mundo.jugador.global_position
	var d := INF
	for i in range(0, camino.size(), 4):
		d = minf(d, Vector2(j.x - camino[i].x, j.z - camino[i].z).length())
	visible = d < VER
	if d < SE_NOTAN and not vistos and aldea.union and not aldea.union.encontrada:
		vistos = true
		mundo.mostrar_mensaje(aldea.union.textos.get("rastros", ""), 5.0)


## De la entrada (sur de la aldea) a la ruta: sale derecho y después dobla. Prueba con cada ruta, de la más cercana a la
## más lejana, y se queda con la primera a la que se llega sin pasar por encima de otro lugar ni del agua.
func _trazar() -> void:
	var mg: Node3D = mundo.mundo_grande
	var sale: Vector3 = aldea.to_global(Vector3(0, 0, aldea.datos["lado"] / 2.0 - 4.0))
	var a := Vector2(sale.x, sale.z)
	var fuera := Vector2(aldea.global_basis.z.x, aldea.global_basis.z.z)
	var metas: Array[Vector2] = []
	if mg.red:
		metas = _rutas_cerca(a)
	for desvio in [] if mg.red else [0.0, 70.0, -70.0, 150.0, -150.0]:  # si algo estorba en el medio, dar un rodeo
		for z in mg.carreteras_x:
			metas.append(Vector2(a.x + fuera.x * 25.0 + desvio, z))
		for x in mg.carreteras_z:
			metas.append(Vector2(x, a.y + fuera.y * 25.0 + desvio))
	metas.sort_custom(func(p, q): return a.distance_squared_to(p) < a.distance_squared_to(q))
	ruta_a = a.distance_to(metas[0]) if metas else INF
	for b in metas:
		var linea := _curva(a, a + fuera * minf(45.0, a.distance_to(b) * 0.5 + 12.0), b)
		if linea.size() > camino.size():
			camino = linea
		if _llega:
			camino = linea
			break
	# sin árboles ni matas encima: el camión ya pasó por ahí (tramos de 9 m, para no llenar la lista de zonas)
	for i in range(0, camino.size(), 9):
		var zona := Rect2(camino[i].x, camino[i].z, 0, 0)
		for k in range(i, mini(i + 10, camino.size())):
			zona = zona.expand(Vector2(camino[k].x, camino[k].z))
		if mg.red:
			mg.cumbres.append(zona.grow(2.3))  # solo despejar: aplanar aquí movería el suelo de las calles ya trazadas
		else:
			mg.reservar(zona.grow(2.3))
	if mg.red:
		mg.olvidar_suelo()


## Puntos de la red de calles alrededor de la aldea, mirando en anillos cada vez más grandes.
func _rutas_cerca(a: Vector2) -> Array[Vector2]:
	var red: RefCounted = mundo.mundo_grande.red
	var r: Array[Vector2] = []
	for anillo in range(20, int(LARGO), 20):
		for i in 24:
			var p := a + Vector2.from_angle(TAU * i / 24.0) * anillo
			var c: Vector3 = red.cerca(p.x, p.y, 1, 3)
			if c.x > 14.0:
				continue
			var e: PackedVector2Array = red.puntas(int(c.y))
			var q := e[0].lerp(e[1], c.z)
			if not r.any(func(o: Vector2) -> bool: return o.distance_to(q) < 25.0):
				r.append(q)
		if r.size() >= 10:
			break
	return r


var _llega := false  # la última curva llegó a la ruta sin tropezar con nada


func _curva(a: Vector2, m: Vector2, b: Vector2) -> Array[Vector3]:
	var mg: Node3D = mundo.mundo_grande
	var linea: Array[Vector3] = []
	var pasos := int((a.distance_to(m) + m.distance_to(b)) * 1.1)
	var ultimo := a
	_llega = false
	for i in pasos + 1:
		var k := float(i) / pasos
		var p := a.lerp(m, k).lerp(m.lerp(b, k), k)
		if i > 0 and p.distance_to(ultimo) < 1.0:
			continue
		if mg.en_carretera(p.x, p.y, 0.3):
			_llega = true
			break
		if linea.size() >= int(LARGO) or (mg.costa and mg.costa.agua(p.x, p.y) > 0.0) \
				or mg.relieve.en_cerro(p.x, p.y, 4.0):  # (los cerros de los legendarios se rodean)
			break
		var ajeno: bool = mg._reservado(p.x, p.y, 1.5) and not aldea.dentro(Vector3(p.x, 0, p.y))
		if ajeno and p.distance_to(a) > 8.0:
			break
		linea.append(Vector3(p.x, 0, p.y))
		ultimo = p
	return linea


func _lado(i: int) -> Vector3:
	var va := (camino[mini(i + 1, camino.size() - 1)] - camino[maxi(i - 1, 0)]).normalized()
	return Vector3(-va.z, 0, va.x)


func _suelo(p: Vector3) -> Vector3:
	return Vector3(p.x, MundoVivo.altura(p), p.z)


func _huellas() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for lado in [-1.0, 1.0]:
		for i in camino.size():
			var c: Vector3 = camino[i] + _lado(i) * SEPARADAS * lado
			# se van borrando hacia las puntas y a ratos
			var k := clampf(minf(i, camino.size() - 1 - i) / 6.0, 0.0, 1.0) * (0.72 + 0.28 * sin(i * 0.37 + lado))
			for borde in 3:
				var p := _suelo(c + _lado(i) * ANCHO * (borde - 1) * 0.5) + Vector3.UP * 0.035
				st.set_color(Color(1, 1, 1, k))
				st.set_uv(Vector2(borde * 0.5, i * 0.9))
				st.set_normal(Vector3.UP)
				st.add_vertex(p)
			if i > 0:
				for borde in 2:
					var q := n + i * 3 + borde
					for v in [q - 3, q - 2, q, q - 2, q + 1, q]:
						st.add_index(v)
		n += camino.size() * 3
	var malla := MeshInstance3D.new()
	malla.mesh = st.commit()
	malla.material_override = _material_huella()
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(malla)


## Barro oscuro con los tacos de la rueda dibujados (la textura se hace aquí, 32 x 32).
func _material_huella() -> StandardMaterial3D:
	var img := Image.create(32, 32, true, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var al_medio := absf(x - 15.5) / 15.5
			var taco := fposmod(y + al_medio * 7.0, 16.0) < 9.0 and al_medio > 0.12
			var borde := clampf((1.0 - al_medio) * 5.0, 0.0, 1.0)
			var barro := Color(0.045, 0.03, 0.02, 0.95) if taco else Color(0.12, 0.08, 0.055, 0.75)
			if al_medio > 0.8:  # el barro que la rueda empujó a los costados
				barro = Color(0.33, 0.24, 0.16, 0.85)
			img.set_pixel(x, y, Color(barro, barro.a * borde))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.75
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _latas() -> void:
	var lata := CylinderMesh.new()
	lata.top_radius = 0.033
	lata.bottom_radius = 0.033
	lata.height = 0.12
	lata.radial_segments = 10
	lata.rings = 1
	var pinta := Atrezo.color(Color.WHITE, 0.35, 0.5).duplicate() as StandardMaterial3D
	pinta.vertex_color_use_as_albedo = true
	lata.material = pinta
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = lata
	mm.instance_count = LATAS
	var r: RandomNumberGenerator = mundo.modulos.azar(hash(aldea.id), "latas")
	for i in LATAS:
		var c := r.randi_range(1, camino.size() - 2)
		var p := _suelo(camino[c] + _lado(c) * r.randf_range(-3.4, 3.4)) + Vector3.UP * 0.035
		var acostada := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, PI / 2.0)
		mm.set_instance_transform(i, Transform3D(acostada, p))
		mm.set_instance_color(i, [Color("#c0392b"), Color("#d8d4c8"), Color("#2f6fa8")][i % 3])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.visibility_range_end = 45.0
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


## Un pedazo de alambrado viejo, de costado a las huellas, con un mechón rubio enganchado.
func _alambrado(i: int, lado: float) -> void:
	var va := _lado(i)
	var centro := camino[i] + va * lado * 4.2
	if mundo.mundo_grande.en_carretera(centro.x, centro.z, 2.0) or aldea.dentro(centro):
		return
	var r: Node3D = Atrezo.raiz(self, _suelo(centro), atan2(va.x, va.z) + PI / 2.0 + 0.12 * lado)
	alambrados.append(r.global_position)
	var madera: Material = Atrezo.color(Color("#5b4a38"), 0.95)
	var alambre: Material = Atrezo.color(Color("#6d6a66"), 0.5, 0.7)
	var pelo: Material = Atrezo.color(Color("#e2b656"), 0.55)
	var puntas: Array[Vector3] = []
	for z in [-1.9, 0.0, 1.9]:
		var y: float = _suelo(r.to_global(Vector3(0, 0, z))).y - r.global_position.y
		Atrezo.cilindro(r, 0.05, 0.065, 1.35, Vector3(0, y + 0.55, z), madera, Vector3(0.05 * z, 0, 0.07 * lado), 7)
		puntas.append(Vector3(0, y, z))
	for t in 2:
		for alto in [0.5, 0.82, 1.1]:
			var a: Vector3 = puntas[t] + Vector3.UP * alto
			var b: Vector3 = puntas[t + 1] + Vector3.UP * alto
			Atrezo.cilindro(r, 0.007, 0.007, a.distance_to(b), (a + b) / 2.0, alambre, Vector3(PI / 2.0 - atan2(b.y - a.y, b.z - a.z), 0, 0), 4)
	# el mechón: unas hebras colgando del alambre de arriba
	var de := (puntas[0] + puntas[1]) / 2.0 + Vector3.UP * 1.1
	var mechon := MeshInstance3D.new()
	mechon.mesh = _mechon()
	mechon.material_override = pelo
	mechon.position = de
	mechon.visibility_range_end = 45.0
	r.add_child(mechon)
	Atrezo.choque_caja(r, Vector3(0.12, 1.2, 3.9), Vector3(0, 0.6, 0))


static var _malla_mechon: ArrayMesh


## Trece hebras anudadas al alambre que cuelgan y se abren, en una sola malla para todos los alambrados.
static func _mechon() -> ArrayMesh:
	if _malla_mechon:
		return _malla_mechon
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for h in 13:
		var abre := (h - 6) * 0.045 + 0.03 * sin(h * 2.3)
		var largo := 0.13 + 0.03 * absf(sin(h * 1.7))
		var nudo := Vector3(0.006 * (h % 3 - 1), 0.01, (h - 6) * 0.004)
		var codo := nudo + Vector3(0.03 * sin(h * 1.3), -largo, abre * 0.45)
		var punta := codo + Vector3(0.05 * sin(h * 0.9 + 1.0), -largo * 0.9, abre * 0.15 + 0.025 * sin(h * 1.1))
		_hebra(st, nudo, codo, 0.007, 0.008)
		_hebra(st, codo, punta, 0.008, 0.001)
	_malla_mechon = st.commit()
	return _malla_mechon


static func _hebra(st: SurfaceTool, a: Vector3, b: Vector3, grueso_a: float, grueso_b: float) -> void:
	var c := CylinderMesh.new()
	c.top_radius = grueso_b
	c.bottom_radius = grueso_a
	c.height = a.distance_to(b)
	c.radial_segments = 4
	c.rings = 0
	st.append_from(c, 0, Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) / 2.0))
