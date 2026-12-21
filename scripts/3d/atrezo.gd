extends RefCounted
## ATREZO: fabrica las piezas de decorado en 3D (muebles, valla, farola, árboles...).
## Cada función crea la pieza dentro de "padre", en la posición y giro indicados.
## Las piezas que no se pueden atravesar llevan su propio cuerpo de choque.
## Todo está hecho con formas sencillas y las texturas de assets/texturas/.

const TEX := "res://assets/texturas/"
static var _materiales := {}


# ------------------------------------------------------------------ materiales

## Material con textura (y relieve) de assets/texturas/. "tinte" cambia su color.
static func mat(nombre: String, tinte := Color.WHITE, escala := 1.0, mundo := false) -> StandardMaterial3D:
	var clave := "%s_%s_%s_%s" % [nombre, tinte.to_html(), escala, mundo]
	if _materiales.has(clave):
		return _materiales[clave]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX + nombre + ".png")
	m.albedo_color = tinte
	var relieve := TEX + nombre + "_relieve.png"
	if ResourceLoader.exists(relieve):
		m.normal_enabled = true
		m.normal_texture = load(relieve)
		m.normal_scale = 0.8
	m.roughness = 0.88
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if mundo:
		# La textura se pega según la posición en el mundo: así continúa sin cortes
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * escala
	else:
		m.uv1_scale = Vector3.ONE * escala
	_materiales[clave] = m
	return m


static func color(c: Color, rugosidad := 0.85, metal := 0.0) -> StandardMaterial3D:
	var clave := "c_%s_%s_%s" % [c.to_html(), rugosidad, metal]
	if _materiales.has(clave):
		return _materiales[clave]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rugosidad
	m.metallic = metal
	_materiales[clave] = m
	return m


# ------------------------------------------------------------------ cajas con los bordes redondeados
## Nada en el mundo real tiene aristas perfectas: todas las cajas del juego (paredes, muebles,
## tablas, coches...) llevan los cantos un poco redondeados. Así la luz brilla en los bordes
## y todo parece menos "hecho de cubos". Las mallas se guardan por tamaño y se reutilizan.
static var _cajas := {}


static func caja_redondeada(tam: Vector3) -> Mesh:
	var minimo := minf(tam.x, minf(tam.y, tam.z))
	if minimo < 0.02:
		var b := BoxMesh.new()  # muy finas (yeso, cintas...): caja normal
		b.size = tam
		return b
	var clave := "%.3f_%.3f_%.3f" % [tam.x, tam.y, tam.z]
	if _cajas.has(clave):
		return _cajas[clave]
	var r := clampf(minimo * 0.2, 0.004, 0.035)  # radio del redondeo
	var h := tam / 2.0
	var interior := h - Vector3(r, r, r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Cada cara: una rejilla con más puntos cerca de los bordes (donde se redondea)
	var caras := [[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP],
		[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD],
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP]]
	for cara in caras:
		var n: Vector3 = cara[0]
		var u: Vector3 = cara[1]
		var v: Vector3 = cara[2]
		var hn := absf(h.dot(n))
		var hu := absf(h.dot(u))
		var hv := absf(h.dot(v))
		var us := [-hu, -hu + r * 0.35, -hu + r, hu - r, hu - r * 0.35, hu]
		var vs := [-hv, -hv + r * 0.35, -hv + r, hv - r, hv - r * 0.35, hv]
		var puntos := []
		var normales := []
		var uvs := []
		for j in vs.size():
			for i in us.size():
				var p: Vector3 = n * hn + u * us[i] + v * vs[j]
				var dentro := p.clamp(-interior, interior)
				var d := p - dentro
				var normal := d.normalized() if d.length() > 0.00001 else n
				puntos.append(dentro + normal * r)
				normales.append(normal)
				uvs.append(Vector2((us[i] + hu) / (2 * hu), 1.0 - (vs[j] + hv) / (2 * hv)))
		var w := us.size()
		var al_reves := u.cross(v).dot(n) < 0.0  # para que todas las caras miren hacia fuera
		for j in vs.size() - 1:
			for i in w - 1:
				var a := j * w + i
				var orden := [a, a + 1, a + w, a + 1, a + w + 1, a + w] if al_reves else [a, a + w, a + 1, a + 1, a + w, a + w + 1]
				for k in orden:
					st.set_normal(normales[k])
					st.set_uv(uvs[k])
					st.add_vertex(puntos[k])
	st.generate_tangents()
	var malla := st.commit()
	_cajas[clave] = malla
	return malla


# ------------------------------------------------------------------ ayudantes

static func caja(padre: Node3D, tam: Vector3, pos: Vector3, material: Material, giro := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = caja_redondeada(tam)
	mi.material_override = material
	mi.position = pos
	mi.rotation = giro
	padre.add_child(mi)
	return mi


static func cilindro(padre: Node3D, arriba: float, abajo: float, alto: float, pos: Vector3, material: Material, giro := Vector3.ZERO, lados := 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = arriba
	c.bottom_radius = abajo
	c.height = alto
	c.radial_segments = lados
	mi.mesh = c
	mi.material_override = material
	mi.position = pos
	mi.rotation = giro
	padre.add_child(mi)
	return mi


static func esfera(padre: Node3D, radio: float, pos: Vector3, material: Material, escala := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = radio
	e.height = radio * 2.0
	mi.mesh = e
	mi.material_override = material
	mi.position = pos
	mi.scale = escala
	padre.add_child(mi)
	return mi


## Nodo vacío colocado en el mundo, que hace de "raíz" de una pieza.
## RENDIMIENTO: la luz se apaga suavemente cuando la cámara está lejos (a partir de `hasta` metros)
## y su sombra antes (a partir de `sombra_hasta`). Una luz con sombra obliga a dibujar otra vez lo
## que tiene alrededor, así que las sombras de luces lejanas (que casi no se ven) son muy caras.
static func luz_cercana(luz: Light3D, hasta := 40.0, sombra_hasta := 22.0) -> void:
	luz.distance_fade_enabled = true
	luz.distance_fade_begin = hasta
	luz.distance_fade_length = 8.0
	luz.distance_fade_shadow = sombra_hasta
	luz.distance_fade_enabled = Ajustes.con_ahorro("luces_lejos")
	luz.add_to_group("luces_cercanas")  # para poder apagar esta mejora desde F2


static func raiz(padre: Node3D, pos: Vector3, giro_y := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = giro_y
	padre.add_child(n)
	return n


## Cuerpo de choque con forma de caja (medidas en el sistema de la pieza).
static func choque_caja(raiz_pieza: Node3D, tam: Vector3, centro: Vector3) -> StaticBody3D:
	var cuerpo := StaticBody3D.new()
	raiz_pieza.add_child(cuerpo)
	var forma := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	forma.shape = b
	forma.position = centro
	cuerpo.add_child(forma)
	return cuerpo


static func choque_cilindro(raiz_pieza: Node3D, radio: float, alto: float) -> void:
	var cuerpo := StaticBody3D.new()
	raiz_pieza.add_child(cuerpo)
	var forma := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = radio
	c.height = alto
	forma.shape = c
	forma.position.y = alto / 2.0
	cuerpo.add_child(forma)


## Esfera abollada (para rocas, arbustos y bolsas): deforma los puntos con ruido.
static func bulto(padre: Node3D, radio: float, pos: Vector3, material: Material, escala: Vector3, semilla: int, abollado := 0.25) -> MeshInstance3D:
	var esf := SphereMesh.new()
	esf.radius = radio
	esf.height = radio * 2.0
	esf.radial_segments = 14
	esf.rings = 8
	var datos := esf.get_mesh_arrays()
	var ruido := FastNoiseLite.new()
	ruido.seed = semilla
	ruido.frequency = 2.2
	var puntos: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	for i in puntos.size():
		var p := puntos[i]
		puntos[i] = p * (1.0 + ruido.get_noise_3dv(p * 1.5) * abollado * 2.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var indices: PackedInt32Array = datos[Mesh.ARRAY_INDEX]
	for idx in indices:
		st.add_vertex(puntos[idx])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = material
	mi.position = pos
	mi.scale = escala
	padre.add_child(mi)
	return mi


# ------------------------------------------------------------------ muebles de casa

## Cama de 1 x 2 m. El cabecero queda en z = -1 (contra la pared) y la cama avanza hacia +z.
static func cama(padre: Node3D, pos: Vector3, giro: float, semilla: int) -> Node3D:
	var r := raiz(padre, pos, giro)
	var madera := mat("madera_mueble", Color(0.9, 0.85, 0.8), 1.5)
	caja(r, Vector3(1.0, 0.25, 2.0), Vector3(0, 0.2, 0), madera)  # somier
	caja(r, Vector3(1.05, 0.85, 0.08), Vector3(0, 0.42, -0.98), madera)  # cabecero
	caja(r, Vector3(1.05, 0.4, 0.06), Vector3(0, 0.25, 0.98), madera)  # pie
	var sabana := mat("tela", Color(0.85, 0.83, 0.78), 2.0)
	caja(r, Vector3(0.94, 0.16, 1.9), Vector3(0, 0.4, 0), sabana)  # colchón
	bulto(r, 0.2, Vector3(0, 0.52, -0.72), sabana, Vector3(1.8, 0.45, 0.9), semilla)  # almohada
	var manta_color: Color = [Color(0.35, 0.42, 0.55), Color(0.55, 0.3, 0.25), Color(0.35, 0.45, 0.32)][semilla % 3]
	var manta := mat("tela", manta_color, 2.0)
	var m := caja(r, Vector3(1.0, 0.08, 1.25), Vector3(0, 0.5, 0.35), manta)  # manta revuelta
	m.rotation.z = 0.04
	bulto(r, 0.25, Vector3(0.15, 0.54, -0.1), manta, Vector3(1.6, 0.35, 0.8), semilla + 1)
	choque_caja(r, Vector3(1.0, 0.6, 2.0), Vector3(0, 0.3, 0))
	return r


## Sofá de 2 x 0.9 m. El respaldo queda en z negativo (contra la pared).
static func sofa(padre: Node3D, pos: Vector3, giro: float, semilla: int) -> Node3D:
	var r := raiz(padre, pos, giro)
	var tapizado := mat("tela", [Color(0.45, 0.35, 0.25), Color(0.3, 0.38, 0.3), Color(0.5, 0.25, 0.22)][semilla % 3], 2.5)
	caja(r, Vector3(2.0, 0.42, 0.85), Vector3(0, 0.21, 0), tapizado)  # base
	caja(r, Vector3(2.0, 0.5, 0.22), Vector3(0, 0.62, -0.32), tapizado)  # respaldo
	for lado in [-1, 1]:
		caja(r, Vector3(0.2, 0.28, 0.85), Vector3(lado * 0.9, 0.56, 0), tapizado)  # brazos
	for i in [-1, 1]:
		var cojin := bulto(r, 0.3, Vector3(i * 0.42, 0.5, 0.06), tapizado, Vector3(1.35, 0.32, 1.15), semilla + i)
		cojin.rotation.y = i * 0.05
	bulto(r, 0.14, Vector3(0.55, 0.64, -0.12), mat("tela", Color(0.8, 0.7, 0.4), 3.0), Vector3(1.2, 1, 0.5), semilla + 5)  # cojín pequeño
	choque_caja(r, Vector3(2.0, 0.8, 0.85), Vector3(0, 0.4, 0))
	return r


## Mesa con 4 sillas (una volcada).
static func mesa(padre: Node3D, pos: Vector3, giro: float, semilla: int) -> Node3D:
	var r := raiz(padre, pos, giro)
	var madera := mat("madera_mueble", Color.WHITE, 1.5)
	caja(r, Vector3(1.3, 0.05, 0.85), Vector3(0, 0.75, 0), madera)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			caja(r, Vector3(0.06, 0.72, 0.06), Vector3(sx * 0.58, 0.36, sz * 0.36), madera)
	# Cosas encima: un plato, una botella y una vela
	cilindro(r, 0.11, 0.09, 0.02, Vector3(-0.3, 0.785, 0.1), color(Color(0.85, 0.85, 0.8), 0.4))
	cilindro(r, 0.03, 0.04, 0.25, Vector3(0.35, 0.9, -0.15), color(Color(0.2, 0.4, 0.25, 0.8), 0.1))
	cilindro(r, 0.025, 0.025, 0.08, Vector3(0.1, 0.815, 0.2), color(Color(0.9, 0.88, 0.8)))
	choque_caja(r, Vector3(1.3, 0.8, 0.85), Vector3(0, 0.4, 0))
	var sitios := [[Vector3(0, 0, -0.62), 0.0], [Vector3(0, 0, 0.62), PI], [Vector3(-0.85, 0, 0), PI / 2], [Vector3(0.85, 0, 0), -PI / 2]]
	for i in sitios.size():
		var s := raiz(r, sitios[i][0], sitios[i][1] + randf_range(-0.2, 0.2))
		if i == semilla % 4:
			# Silla volcada
			s.rotation.x = PI / 2
			s.position.y = 0.21
			s.position.z += 0.3 * (1 if i % 2 == 0 else -1)
		_silla(s, madera)
	return r


static func _silla(r: Node3D, madera: Material) -> void:
	caja(r, Vector3(0.42, 0.04, 0.42), Vector3(0, 0.45, 0), madera)
	caja(r, Vector3(0.42, 0.45, 0.04), Vector3(0, 0.7, -0.2), madera)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			caja(r, Vector3(0.04, 0.45, 0.04), Vector3(sx * 0.18, 0.22, sz * 0.18), madera)


## Estantería de 1 m de ancho con libros (algunos caídos). La espalda queda en z negativo.
static func estanteria(padre: Node3D, pos: Vector3, giro: float, semilla: int) -> Node3D:
	var r := raiz(padre, pos, giro)
	var madera := mat("madera_mueble", Color(0.75, 0.7, 0.65), 1.5)
	caja(r, Vector3(1.0, 1.8, 0.04), Vector3(0, 0.9, -0.16), madera)
	for lado in [-1, 1]:
		caja(r, Vector3(0.04, 1.8, 0.35), Vector3(lado * 0.48, 0.9, 0), madera)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var colores := [Color(0.5, 0.15, 0.12), Color(0.15, 0.25, 0.45), Color(0.2, 0.35, 0.2), Color(0.6, 0.5, 0.3), Color(0.25, 0.2, 0.18)]
	for estante in 5:
		var y := 0.06 + estante * 0.42
		caja(r, Vector3(0.92, 0.03, 0.32), Vector3(0, y, 0), madera)
		if estante == 4:
			continue
		var x := -0.42
		while x < 0.4:
			var ancho := rnd.randf_range(0.03, 0.07)
			var alto := rnd.randf_range(0.2, 0.3)
			if rnd.randf() < 0.12:
				x += 0.08  # hueco
				continue
			var libro := caja(r, Vector3(ancho, alto, 0.22), Vector3(x + ancho / 2, y + alto / 2 + 0.015, 0.02), color(colores[rnd.randi() % colores.size()]))
			if rnd.randf() < 0.15:
				libro.rotation.z = rnd.randf_range(0.3, 0.5)  # libro inclinado
			x += ancho + 0.005
	# Libros tirados en el suelo
	for i in 3:
		caja(r, Vector3(0.18, 0.04, 0.25), Vector3(rnd.randf_range(-0.4, 0.4), 0.02 + i * 0.04, rnd.randf_range(0.35, 0.6)), color(colores[rnd.randi() % colores.size()]), Vector3(0, rnd.randf_range(0, 3), 0))
	choque_caja(r, Vector3(1.0, 1.8, 0.35), Vector3(0, 0.9, 0))
	return r


## Alfombra (no se choca con ella).
static func alfombra(padre: Node3D, pos: Vector3, giro: float, tam := Vector2(2.2, 1.5)) -> void:
	var r := raiz(padre, pos, giro)
	var mi := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = tam
	mi.mesh = p
	mi.material_override = mat("alfombra")
	mi.position.y = 0.012
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(mi)


## Montón de cajas de cartón.
static func cajas(padre: Node3D, pos: Vector3, semilla: int) -> Node3D:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var r := raiz(padre, pos, rnd.randf_range(0, TAU))
	var carton := mat("tela", Color(0.62, 0.45, 0.28), 1.0)
	var cinta := color(Color(0.72, 0.62, 0.42), 0.5)
	var montones := [[Vector3(-0.2, 0, -0.1), 0.5], [Vector3(0.25, 0, 0.12), 0.42], [Vector3(-0.15, 0.5, -0.05), 0.38]]
	for m in montones:
		var t: float = m[1]
		var c := caja(r, Vector3(t, t * 0.85, t), m[0] + Vector3(0, t * 0.425, 0), carton, Vector3(0, rnd.randf_range(-0.3, 0.3), 0))
		caja(c, Vector3(t * 0.15, 0.005, t + 0.005), Vector3(0, t * 0.425, 0), cinta)
	choque_caja(r, Vector3(1.0, 0.9, 0.8), Vector3(0, 0.45, 0))
	return r


# ------------------------------------------------------------------ exterior

## Tramo de valla de madera. "conectar" = lados con valla vecina [norte, sur, este, oeste].
static func valla(padre: Node3D, pos: Vector3, conectar: Array, semilla: int) -> void:
	var r := raiz(padre, pos)
	var madera := mat("madera_mueble", Color(0.75, 0.68, 0.6), 2.0)
	cilindro(r, 0.05, 0.06, 1.1, Vector3(0, 0.55, 0), madera, Vector3.ZERO, 6)  # poste
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var dirs := [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]
	for i in 4:
		if not conectar[i]:
			continue
		var d: Vector3 = dirs[i]
		for altura in [0.35, 0.8]:
			if rnd.randf() < 0.12:
				continue  # tabla rota
			var tam := Vector3(0.5, 0.12, 0.03) if d.x != 0 else Vector3(0.03, 0.12, 0.5)
			var tabla := caja(r, tam, d * 0.25 + Vector3(0, altura, 0), madera)
			tabla.rotation.z = rnd.randf_range(-0.04, 0.04)
		var tam_choque := Vector3(0.5, 1.1, 0.1) if d.x != 0 else Vector3(0.1, 1.1, 0.5)
		var cuerpo := choque_caja(r, tam_choque, d * 0.25 + Vector3(0, 0.55, 0))
		cuerpo.add_to_group("valla")  # el jugador puede saltarla


const EstiloLuces = preload("res://scripts/3d/estilo_luces.gd")


## Farola con luz que se enciende de noche (grupo "farolas").
static func farola(padre: Node3D, pos: Vector3, giro: float) -> void:
	var r := raiz(padre, pos, giro)
	var metal := color(Color(0.2, 0.22, 0.22), 0.6, 0.6)
	cilindro(r, 0.06, 0.09, 3.4, Vector3(0, 1.7, 0), metal, Vector3.ZERO, 10)
	cilindro(r, 0.15, 0.17, 0.3, Vector3(0, 0.15, 0), metal, Vector3.ZERO, 10)
	caja(r, Vector3(0.06, 0.06, 0.9), Vector3(0, 3.35, -0.42), metal)  # brazo
	caja(r, Vector3(0.28, 0.12, 0.42), Vector3(0, 3.3, -0.85), metal)  # cabeza
	var bombilla := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.22, 0.02, 0.34)
	bombilla.mesh = b
	var brillo := StandardMaterial3D.new()
	brillo.albedo_color = Color(1.0, 0.85, 0.6)
	brillo.emission_enabled = true
	brillo.emission = Color(1.0, 0.8, 0.5)
	bombilla.material_override = brillo
	bombilla.position = Vector3(0, 3.23, -0.85)
	r.add_child(bombilla)
	var luz := SpotLight3D.new()
	luz.position = Vector3(0, 3.2, -0.85)
	luz.rotation.x = -PI / 2
	luz.spot_range = 7.0
	luz.spot_angle = 55.0
	luz.light_color = Color(1.0, 0.78, 0.5)
	luz.light_energy = 0.0
	luz.shadow_enabled = true
	EstiloLuces.farola(luz)  # alcance, color y bruma según "luces nuevas" (ver estilo_luces.gd)
	luz_cercana(luz)
	luz.add_to_group("farolas")
	luz.set_meta("bombilla", brillo)
	r.add_child(luz)
	if EstiloLuces.nuevas():
		# El rayo de luz que baja (una malla en cono, no niebla): cuelga de la luz y se apaga con ella
		var cono := MeshInstance3D.new()
		cono.mesh = _malla_cono_farola()
		cono.material_override = _mat_cono_farola()
		cono.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cono.rotation.x = PI / 2.0  # la punta en la bombilla y lo ancho hacia el suelo (-Z de la luz)
		cono.position.z = -1.6
		luz.add_child(cono)
		luz.set_meta("cono", cono)
	choque_cilindro(r, 0.12, 3.4)


static var _cono_farola: CylinderMesh
static var _mat_farola: ShaderMaterial


static func _malla_cono_farola() -> CylinderMesh:
	if _cono_farola == null:
		_cono_farola = CylinderMesh.new()
		_cono_farola.top_radius = 0.18
		_cono_farola.bottom_radius = 3.0
		_cono_farola.height = 3.2
		_cono_farola.radial_segments = 24
		_cono_farola.rings = 1
		_cono_farola.cap_top = false
		_cono_farola.cap_bottom = false
	return _cono_farola


static func _mat_cono_farola() -> ShaderMaterial:
	if _mat_farola == null:
		_mat_farola = ShaderMaterial.new()
		_mat_farola.shader = load("res://scripts/3d/cono_farola.gdshader")
	return _mat_farola


## Raíz que es un objeto con física (ver objeto_empujable.gd): empieza quieto y se suelta al golpearlo.
static func raiz_empujable(padre: Node3D, pos: Vector3, giro_y: float, masa: float, sonido: String) -> RigidBody3D:
	var r := RigidBody3D.new()
	r.set_script(load("res://scripts/3d/objeto_empujable.gd"))
	r.position = pos
	r.rotation.y = giro_y
	r.mass = masa
	r.set("sonido_golpe", sonido)
	padre.add_child(r)
	return r


## Forma de choque puesta directamente en el objeto con física (no un cuerpo aparte).
static func forma_en(r: Node3D, forma_choque: Shape3D, centro: Vector3, giro := Vector3.ZERO) -> void:
	var f := CollisionShape3D.new()
	f.shape = forma_choque
	f.position = centro
	f.rotation = giro
	r.add_child(f)


static func barril(padre: Node3D, pos: Vector3, semilla: int) -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var r := raiz_empujable(padre, pos, rnd.randf_range(0, TAU), 30.0, "barril")
	var tono: Color = [Color(0.45, 0.2, 0.12), Color(0.2, 0.3, 0.35), Color(0.4, 0.38, 0.15)][semilla % 3]
	var chapa := color(tono, 0.55, 0.4)
	if rnd.randf() < 0.3:
		# Barril tumbado
		var b := cilindro(r, 0.3, 0.3, 0.88, Vector3(0, 0.3, 0), chapa, Vector3(0, 0, PI / 2))
		for x in [-0.3, 0.3]:
			cilindro(b, 0.31, 0.31, 0.04, Vector3(0, x, 0), color(tono.darkened(0.3), 0.5, 0.5))
		var tumbado := CylinderShape3D.new()
		tumbado.radius = 0.3
		tumbado.height = 0.88
		forma_en(r, tumbado, Vector3(0, 0.3, 0), Vector3(0, 0, PI / 2))
	else:
		cilindro(r, 0.3, 0.3, 0.88, Vector3(0, 0.44, 0), chapa)
		for y in [0.2, 0.68]:
			cilindro(r, 0.31, 0.31, 0.04, Vector3(0, y, 0), color(tono.darkened(0.3), 0.5, 0.5))
		cilindro(r, 0.27, 0.27, 0.01, Vector3(0, 0.885, 0), color(tono.darkened(0.5), 0.6, 0.4))
		var de_pie := CylinderShape3D.new()
		de_pie.radius = 0.3
		de_pie.height = 0.88
		forma_en(r, de_pie, Vector3(0, 0.44, 0))


static func neumaticos(padre: Node3D, pos: Vector3, semilla: int) -> void:
	var r := raiz_empujable(padre, pos, semilla * 0.7, 27.0, "neumatico_golpe")
	var goma := color(Color(0.07, 0.07, 0.07), 0.9)
	for i in 3:
		var t := MeshInstance3D.new()
		var toro := TorusMesh.new()
		toro.inner_radius = 0.18
		toro.outer_radius = 0.36
		t.mesh = toro
		t.material_override = goma
		t.position = Vector3(randf_range(-0.04, 0.04), 0.09 + i * 0.18, randf_range(-0.04, 0.04))
		t.scale = Vector3(1, 1.0, 1)
		r.add_child(t)
	var monton := CylinderShape3D.new()
	monton.radius = 0.36
	monton.height = 0.55
	forma_en(r, monton, Vector3(0, 0.275, 0))


## Contenedor de basura con bolsas alrededor.
static func contenedor(padre: Node3D, pos: Vector3, giro: float, semilla: int) -> void:
	var r := raiz(padre, pos, giro)
	var verde := color(Color(0.16, 0.3, 0.2), 0.6, 0.3)
	caja(r, Vector3(1.4, 1.05, 0.85), Vector3(0, 0.6, 0), verde)
	var tapa := caja(r, Vector3(1.42, 0.06, 0.88), Vector3(0, 1.14, -0.05), color(Color(0.1, 0.18, 0.12), 0.6, 0.3))
	tapa.rotation.x = -0.25  # tapa entreabierta
	for x in [-0.55, 0.55]:
		cilindro(r, 0.07, 0.07, 0.05, Vector3(x, 0.07, 0.3), color(Color(0.05, 0.05, 0.05)), Vector3(PI / 2, 0, 0))
	var bolsa := color(Color(0.06, 0.06, 0.07), 0.25)
	for i in 4:
		bulto(r, 0.25, Vector3(-0.6 + i * 0.4, 0.2, 0.62 + (i % 2) * 0.15), bolsa, Vector3(1, 0.85, 1), semilla + i, 0.3)
	choque_caja(r, Vector3(1.4, 1.2, 0.85), Vector3(0, 0.6, 0))


## Árbol seco con ramas que se dividen.
static func arbol_seco(padre: Node3D, pos: Vector3, semilla: int) -> Node3D:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var r := raiz(padre, pos, rnd.randf_range(0, TAU))
	if load("res://scripts/3d/corteza.gd").encendido():
		# Versión nueva: tronco redondo que se afina y se dobla, con corteza (scripts/3d/corteza.gd)
		var mi := MeshInstance3D.new()
		mi.mesh = load("res://scripts/3d/corteza.gd").arbol_seco(semilla)
		r.add_child(mi)
		choque_cilindro(r, 0.25, 2.5)
		return r
	var corteza := color(Color(0.3, 0.24, 0.19), 0.95)
	var tronco := cilindro(r, 0.13, 0.26, 2.4, Vector3(0, 1.2, 0), corteza, Vector3(rnd.randf_range(-0.06, 0.06), 0, rnd.randf_range(-0.06, 0.06)), 10)
	# Raíces
	for k in 4:
		var raiz_arbol := cilindro(r, 0.04, 0.12, 0.7, Vector3.ZERO, corteza, Vector3.ZERO, 6)
		raiz_arbol.rotation = Vector3(0, k * TAU / 4 + 0.4, 1.25)
		raiz_arbol.position = Vector3(cos(k * TAU / 4 + 0.4) * 0.3, 0.08, -sin(k * TAU / 4 + 0.4) * 0.3)
	var punta := Node3D.new()
	punta.position = Vector3(0, 1.2, 0)
	tronco.add_child(punta)
	_rama(punta, 0.11, 1.4, 0, rnd, corteza)
	choque_cilindro(r, 0.25, 2.5)
	return r


static func _rama(base: Node3D, grosor: float, largo: float, nivel: int, rnd: RandomNumberGenerator, corteza: Material) -> void:
	var hijos := 3 if nivel == 0 else 2
	for i in hijos:
		var nodo := Node3D.new()
		nodo.rotation = Vector3(rnd.randf_range(0.35, 0.9), i * TAU / hijos + rnd.randf_range(-0.5, 0.5), 0)
		base.add_child(nodo)
		cilindro(nodo, grosor * 0.55, grosor, largo, Vector3(0, largo / 2, 0), corteza, Vector3.ZERO, 6)
		if nivel < 2:
			var fin := Node3D.new()
			fin.position = Vector3(0, largo, 0)
			nodo.add_child(fin)
			_rama(fin, grosor * 0.55, largo * 0.65, nivel + 1, rnd, corteza)


static func roca(padre: Node3D, pos: Vector3, semilla: int) -> void:
	var r := raiz(padre, pos, semilla * 1.3)
	var piedra := color(Color(0.42, 0.41, 0.39), 0.95)
	bulto(r, 0.35, Vector3(0, 0.1, 0), piedra, Vector3(1.3, 0.75, 1.0), semilla, 0.3)
	bulto(r, 0.16, Vector3(0.38, 0.04, 0.2), piedra, Vector3(1, 0.7, 1), semilla + 3, 0.3)
	choque_cilindro(r, 0.4, 0.4)


static func arbusto(padre: Node3D, pos: Vector3, semilla: int) -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var r := raiz(padre, pos, rnd.randf_range(0, TAU))
	r.add_to_group("arbustos")  # para esconderse dentro (scripts/3d/sigilo.gd)
	var tonos := [Color(0.2, 0.27, 0.12), Color(0.27, 0.32, 0.14), Color(0.33, 0.3, 0.15)]
	for k in 6:
		var radio := rnd.randf_range(0.22, 0.34)
		bulto(r, radio, Vector3(rnd.randf_range(-0.3, 0.3), radio * 0.7, rnd.randf_range(-0.3, 0.3)), color(tonos[k % 3], 0.95), Vector3.ONE, semilla + k, 0.35)


## Coche abandonado, oxidado, con una rueda pinchada.
static func coche(padre: Node3D, pos: Vector3, giro: float) -> void:
	var r := raiz(padre, pos, giro)
	var chapa := color(Color(0.48, 0.18, 0.13), 0.55, 0.35)
	var oxido := color(Color(0.42, 0.24, 0.12), 0.95)
	var cristal := color(Color(0.15, 0.18, 0.22), 0.1, 0.2)
	var negro := color(Color(0.06, 0.06, 0.06), 0.8)
	var cromo := color(Color(0.6, 0.6, 0.6), 0.3, 0.8)
	var cuerpo := raiz(r, Vector3(0, 0, 0), 0.0)
	cuerpo.rotation.z = 0.035  # inclinado por la rueda pinchada
	caja(cuerpo, Vector3(3.6, 0.55, 1.65), Vector3(0, 0.55, 0), chapa)  # carrocería
	caja(cuerpo, Vector3(1.1, 0.12, 1.6), Vector3(1.15, 0.86, 0), chapa, Vector3(0, 0, -0.08))  # capó
	caja(cuerpo, Vector3(0.9, 0.12, 1.6), Vector3(-1.3, 0.86, 0), chapa)  # maletero
	caja(cuerpo, Vector3(1.6, 0.5, 1.45), Vector3(-0.2, 1.1, 0), cristal)  # cabina (cristales)
	caja(cuerpo, Vector3(1.4, 0.06, 1.42), Vector3(-0.25, 1.37, 0), chapa)  # techo
	for x in [-0.95, 0.55]:  # pilares
		for z in [-0.7, 0.7]:
			caja(cuerpo, Vector3(0.08, 0.5, 0.06), Vector3(x, 1.1, z), chapa)
	for z in [-0.83, 0.83]:  # manchas de óxido en los laterales
		caja(cuerpo, Vector3(0.6, 0.25, 0.01), Vector3(-0.8, 0.5, z), oxido)
		caja(cuerpo, Vector3(0.4, 0.18, 0.01), Vector3(0.9, 0.62, z), oxido)
	caja(cuerpo, Vector3(0.1, 0.18, 1.7), Vector3(1.82, 0.42, 0), cromo)  # parachoques
	caja(cuerpo, Vector3(0.1, 0.18, 1.7), Vector3(-1.82, 0.42, 0), cromo)
	for z in [-0.58, 0.58]:
		caja(cuerpo, Vector3(0.04, 0.12, 0.25), Vector3(1.81, 0.62, z), color(Color(0.9, 0.88, 0.75), 0.2))  # faros
	for p in [Vector3(1.15, 0.33, 0.78), Vector3(-1.15, 0.33, 0.78), Vector3(1.15, 0.33, -0.78), Vector3(-1.15, 0.28, -0.78)]:
		var rueda := cilindro(r, 0.33, 0.33, 0.22, p, negro, Vector3(PI / 2, 0, 0))
		cilindro(rueda, 0.17, 0.17, 0.23, Vector3.ZERO, cromo)
	choque_caja(r, Vector3(3.7, 1.4, 1.7), Vector3(0, 0.7, 0))
