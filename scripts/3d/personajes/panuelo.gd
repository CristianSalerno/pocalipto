class_name PanueloRival
extends RefCounted
## El pañuelo de los rivales (personajes nuevos): una tela que tapa la nariz y la boca, cuelga en punta sobre
## el pecho y se ata en la nuca. Se cose midiendo la cara y el cuello de cada cuerpo, así no los atraviesa.
##   PanueloRival.poner(rig, color, capa)

const COLUMNAS := 40
const FILAS := 12
const HOLGURA := 0.007    # metros entre la piel y la tela
const CUELGA := 0.075     # lo que baja la punta por debajo del mentón

static var _mallas := {}      # cuerpo+cara -> malla (se comparte)
static var _materiales := {}  # color -> material
static var _lunares: ImageTexture


static func poner(rig: Dictionary, color: Color, capa: int) -> void:
	var p: PersonajeBarato = rig["personaje"]
	var m := MeshInstance3D.new()
	m.name = "Panuelo"
	m.mesh = de_cuerpo(p.cuerpo, p.receta["cara"])
	m.material_override = material(color)
	m.layers = capa
	m.position = -(p.cuerpo.art["Cabeza"] as Vector3)
	rig["cabeza"].add_child(m)


static func material(color: Color) -> StandardMaterial3D:
	if not _materiales.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.albedo_texture = _tela_de_lunares()
		m.roughness = 0.95
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materiales[color] = m
	return _materiales[color]


static func de_cuerpo(c: CuerpoPersonaje, cara: String) -> ArrayMesh:
	var clave := c.nombre + "/" + cara
	if not _mallas.has(clave):
		_mallas[clave] = _coser(c, cara)
	return _mallas[clave]


static func _coser(c: CuerpoPersonaje, cara: String) -> ArrayMesh:
	var piel := c.cabeza.vertices(0, cara)
	var nariz := piel[0]
	var menton := 9.0
	var atras := -9.0
	for v in piel:
		if v.z < nariz.z:
			nariz = v
		menton = minf(menton, v.y)
		atras = maxf(atras, v.z)
	piel.append_array(c.arreglos[Mesh.ARRAY_VERTEX])
	var centro := Vector2(0.0, lerpf(nariz.z, atras, 0.55))
	var arriba := nariz.y + 0.014
	var abajo := menton - CUELGA
	# Cuánto sobresale la piel en cada dirección y a cada altura
	const ALTURAS := 22
	var radio := PackedFloat32Array()
	radio.resize(COLUMNAS * ALTURAS)
	for v in piel:
		if v.y < abajo - 0.01 or v.y > arriba + 0.01:
			continue
		var d := Vector2(v.x, v.z) - centro
		if d.length() > 0.24:
			continue   # (hombros)
		var col := int(roundf(atan2(d.x, -d.y) / TAU * COLUMNAS))
		var fila := int(roundf((arriba - v.y) / (arriba - abajo) * (ALTURAS - 1)))
		for i in range(col - 1, col + 2):
			for j in range(maxi(fila - 1, 0), mini(fila + 2, ALTURAS)):
				var k := j * COLUMNAS + posmod(i, COLUMNAS)
				radio[k] = maxf(radio[k], d.length())
	# La tela no sigue los huecos: cuelga casi recta desde lo que sobresale arriba
	var baja := (arriba - abajo) / (ALTURAS - 1)
	for i in COLUMNAS:
		for j in range(1, ALTURAS):
			var k := j * COLUMNAS + i
			radio[k] = maxf(radio[k], radio[k - COLUMNAS] - baja * 0.45)
	for vuelta in 2:
		var antes := radio.duplicate()
		for j in ALTURAS:
			for i in COLUMNAS:
				var vecinos := (antes[j * COLUMNAS + posmod(i - 1, COLUMNAS)] + antes[j * COLUMNAS + (i + 1) % COLUMNAS]) / 2.0
				radio[j * COLUMNAS + i] = maxf(antes[j * COLUMNAS + i] * 0.5 + vecinos * 0.5, antes[j * COLUMNAS + i] - 0.004)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in FILAS + 1:
		for i in COLUMNAS + 1:
			var giro := (float(i) / COLUMNAS - 0.5) * TAU       # 0 = delante
			var lado := absf(giro) / PI
			var techo := arriba - 0.022 * smoothstep(0.0, 0.45, lado)
			var piso := lerpf(abajo, nariz.y - 0.055, minf(lado / 0.5, 1.0))
			var y := lerpf(techo, piso, float(f) / FILAS)
			var h := clampf((arriba - y) / baja, 0.0, ALTURAS - 1.001)
			var col := posmod(i - COLUMNAS / 2, COLUMNAS)
			var r := lerpf(radio[int(h) * COLUMNAS + col], radio[(int(h) + 1) * COLUMNAS + col], h - floorf(h))
			var arruga := sin(giro * 9.0 + y * 60.0) * 0.0022 + sin(y * 150.0 + absf(giro) * 5.0) * 0.0018 * minf(lado * 4.0, 1.0)
			r += HOLGURA + arruga * (0.4 + 0.6 * float(f) / FILAS)
			st.set_smooth_group(0)
			st.set_uv(Vector2(giro * 0.12, y) / 0.045)
			st.add_vertex(Vector3(centro.x + sin(giro) * r, y, centro.y - cos(giro) * r))
	for f in FILAS:
		for i in COLUMNAS:
			var a := f * (COLUMNAS + 1) + i
			var b := a + COLUMNAS + 1
			for k in [a, a + 1, b, a + 1, b + 1, b]:
				st.add_index(k)
	st.generate_normals()
	var m := st.commit()
	# El nudo de la nuca, con sus dos puntas
	var atado := Vector3(0, nariz.y - 0.035, centro.y + radio[4 * COLUMNAS + COLUMNAS / 2] + 0.012)
	var bola := SphereMesh.new()
	bola.radius = 0.018
	bola.height = 0.03
	bola.radial_segments = 10
	bola.rings = 5
	var punta := PrismMesh.new()
	punta.size = Vector3(0.035, 0.085, 0.006)
	var nudo := SurfaceTool.new()
	nudo.append_from(bola, 0, Transform3D(Basis(), atado))
	for l in [-1.0, 1.0]:
		nudo.append_from(punta, 0, Transform3D(Basis.from_euler(Vector3(0.35, 0, l * 0.45)), atado + Vector3(l * 0.022, -0.04, 0.012)))
	nudo.commit(m)
	return m


static func _tela_de_lunares() -> ImageTexture:
	if _lunares == null:
		var im := Image.create(64, 64, true, Image.FORMAT_RGB8)
		for y in 64:
			for x in 64:
				var p := Vector2(x, y)
				var d := minf(p.distance_to(Vector2(32, 32)), minf(p.distance_to(Vector2(0, 0)), minf(p.distance_to(Vector2(64, 0)),
					minf(p.distance_to(Vector2(0, 64)), p.distance_to(Vector2(64, 64))))))
				var gris := lerpf(1.0, 0.72, smoothstep(4.0, 6.0, d))
				im.set_pixel(x, y, Color(gris, gris, gris))
		im.generate_mipmaps()
		_lunares = ImageTexture.create_from_image(im)
	return _lunares
