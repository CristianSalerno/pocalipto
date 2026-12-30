extends RefCounted
## Junta muchas piezas quietas en UNA sola malla por color: un edificio entero son unas pocas cosas que
## dibujar en vez de cientos. Se usa al cargar el mundo (no en mitad de la partida).
##   var o := Obra.new(raiz)      o.caja(tam, pos, material)  …  o.cerrar()

const Atrezo = preload("res://scripts/3d/atrezo.gd")

static var _brillos := {}
static var _indexadas := {}

var raiz: Node3D
var base := Transform3D.IDENTITY  # lo que se ponga ahora sale movido así (para repetir una pieza en varios sitios)
var _mallas := {}  # material -> SurfaceTool


func _init(p_raiz: Node3D) -> void:
	raiz = p_raiz


func poner(malla: Mesh, donde: Transform3D, material: Material) -> void:
	if not _mallas.has(material):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_mallas[material] = st
	for s in malla.get_surface_count():
		_mallas[material].append_from(_con_indices(malla, s), s, base * donde)


## SurfaceTool pierde los triángulos de una malla sin índices si se junta con otras que sí los tienen (las cajas
## redondeadas desaparecían): se le ponen antes.
static func _con_indices(malla: Mesh, s: int) -> Mesh:
	if malla is PrimitiveMesh or malla.surface_get_arrays(s)[Mesh.ARRAY_INDEX] != null:
		return malla
	if not _indexadas.has(malla):
		var nueva := ArrayMesh.new()
		for i in malla.get_surface_count():
			var st := SurfaceTool.new()
			st.create_from(malla, i)
			st.index()
			st.commit(nueva)
		_indexadas[malla] = nueva
	return _indexadas[malla]


func caja(tam: Vector3, pos: Vector3, material: Material, giro := Vector3.ZERO) -> void:
	var b := BoxMesh.new()
	b.size = tam
	poner(b, Transform3D(Basis.from_euler(giro), pos), material)


## Con los cantos redondeados (la forma de siempre del juego); para lo que se ve de cerca.
func blanda(tam: Vector3, pos: Vector3, material: Material, giro := Vector3.ZERO) -> void:
	poner(Atrezo.caja_redondeada(tam), Transform3D(Basis.from_euler(giro), pos), material)


func cilindro(arriba: float, abajo: float, alto: float, pos: Vector3, material: Material, giro := Vector3.ZERO, lados := 14) -> void:
	var c := CylinderMesh.new()
	c.top_radius = arriba
	c.bottom_radius = abajo
	c.height = alto
	c.radial_segments = lados
	c.rings = 1
	poner(c, Transform3D(Basis.from_euler(giro), pos), material)


func bola(radio: float, pos: Vector3, material: Material, escala := Vector3.ONE, lados := 14) -> void:
	var e := SphereMesh.new()
	e.radius = radio
	e.height = radio * 2.0
	e.radial_segments = lados
	e.rings = maxi(3, lados / 2)
	poner(e, Transform3D(Basis.from_scale(escala), pos), material)


## Una barra entre dos puntos (cables, caños, guirnaldas).
func barra(a: Vector3, b: Vector3, radio: float, material: Material, lados := 6) -> void:
	var eje := (b - a).normalized()
	var lado := eje.cross(Vector3.FORWARD if absf(eje.z) < 0.9 else Vector3.RIGHT).normalized()
	var c := CylinderMesh.new()
	c.top_radius = radio
	c.bottom_radius = radio
	c.height = a.distance_to(b)
	c.radial_segments = lados
	c.rings = 1
	poner(c, Transform3D(Basis(lado, eje, lado.cross(eje)), (a + b) / 2.0), material)


## Franjas de color una sobre otra, de arriba abajo (banderas).
func bandera(ancho: float, alto: float, pos: Vector3, colores: Array, giro_y := 0.0, grueso := 0.03) -> void:
	var h := alto / colores.size()
	for i in colores.size():
		caja(Vector3(ancho, h, grueso), pos + Vector3(0, alto / 2.0 - h * (i + 0.5), 0), Atrezo.color(colores[i]), Vector3(0, giro_y, 0))


func choque(tam: Vector3, centro: Vector3) -> void:
	Atrezo.choque_caja(raiz, tam, centro)


## Convierte lo juntado en mallas. "hasta": metros a los que deja de dibujarse (0 = siempre).
func cerrar(hasta := 0.0, sombra := true) -> void:
	for m in _mallas:
		var mi := MeshInstance3D.new()
		mi.mesh = _mallas[m].commit()
		mi.material_override = m
		if hasta > 0.0:
			mi.visibility_range_end = hasta
		if not sombra:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mi)
	_mallas.clear()


## Un color que da luz propia (neón, pantallas, bombitas). Uno por color, compartido.
static func brillo(c: Color, fuerza := 1.2) -> StandardMaterial3D:
	var clave := "%s_%s" % [c.to_html(), fuerza]
	if not _brillos.has(clave):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = fuerza
		m.roughness = 0.5
		_brillos[clave] = m
	return _brillos[clave]


static func vidrio(c := Color(0.75, 0.92, 0.98, 0.22)) -> StandardMaterial3D:
	var clave := "v_" + c.to_html()
	if not _brillos.has(clave):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.08
		m.metallic = 0.2
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_brillos[clave] = m
	return _brillos[clave]
