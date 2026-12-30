extends Node3D
## PASTO 3D EN TODO EL CAMPO (lote 2 de MUNDO_VIVO.md), interruptor "pasto" en F2.
##
## Cómo funciona (pensado para gastar poco):
##   - Dos "anillos" de matas alrededor del jugador: uno cercano y tupido (briznas finas con curva)
##     y otro lejano con menos matas pero más grandes. Cada anillo es UN solo MultiMesh con la
##     misma rejilla de siempre: aquí solo se mueve a saltos para que siga al jugador.
##   - Lo demás (si en ese sitio hay pasto, cuánto mide, si está seco, cómo lo mueve el viento,
##     si alguien lo pisa) lo decide la tarjeta de video en shaders/pasto.gdshader.
##   - El shader sabe qué hay en cada sitio por una textura chica (96 × 96 píxeles, 2 m cada uno)
##     que se arma con los datos de las 3 × 3 parcelas de alrededor (scripts/3d/relieve.gd).
##   - En el barrio (que no tiene relieve) usa una máscara con las casillas de hierba del mapa,
##     y esconde la hierba vieja (scripts/3d/hierba_3d.gd).

const SHADER := preload("res://shaders/pasto.gdshader")
const LADO := 96  # píxeles de la textura de datos (3 parcelas de 32)

var mg: Node  # mundo_grande.gd
var _anillos: Array[Node3D] = []
var _material_cerca: ShaderMaterial
var _material_lejos: ShaderMaterial
var _otros_materiales: Array[ShaderMaterial] = []  # (pasto tupido: el anillo del medio)
var _imagen: Image
var _textura: ImageTexture
var _parcela := Vector2i(999999, 999999)
var _con_datos := -1  # cuántas de las 9 parcelas tenían datos la última vez (para rehacer al llegar más)
var _pisadas := PackedVector4Array()


func configurar(p_mg: Node) -> void:
	mg = p_mg
	name = "PastoVivo"
	_imagen = Image.create_empty(LADO, LADO, false, Image.FORMAT_RGBAF)
	_textura = ImageTexture.create_from_image(_imagen)
	var alta: bool = Ajustes.calidad_alta
	if Fisica.on("pasto_tupido"):
		# PASTO TUPIDO: tres anillos. Cerca, muchas matas finas con curva (lo que se ve de verdad);
		# al medio, menos detalle; lejos, matas grandes y simples. Cuanto más lejos, menos triángulos
		# por metro: así se ve un campo espeso sin dibujar millones de briznas que nadie distingue.
		var flojo: bool = Ajustes.con_flojo("flojo_pasto")
		var f := 1.0 if alta else (1.9 if flojo else 1.35)  # calidad baja: matas más separadas
		var fin := 42.0 if alta else (26.0 if flojo else 32.0)
		# RENDIMIENTO (26/12/2026, mejora "pasto_justo"): un tercio menos de matas en los dos anillos de
		# cerca, con briznas algo más anchas y matas más abiertas para que el suelo quede igual de tapado.
		var justo: bool = Ajustes.con_ahorro("pasto_justo")
		var cerca := (0.208 if justo else 0.17) * f
		var en_medio := (0.39 if justo else 0.32) * f
		var gordas := 1.25 if justo else 1.0
		# Cerca: 7 briznas con curva cada 17 cm (21 con el ahorro), hasta 12,5 m
		_material_cerca = _material(cerca, 0.0, 12.5, 1.0, 0.0, 5.0, 1.8)
		_anillos.append(_anillo(_mata(7, 2, 0.155 if justo else 0.13, 99, gordas), _material_cerca, cerca, 12.5))
		# Medio: 5 briznas rectas cada 32 cm (39 con el ahorro), de 3 a 26 m
		var medio := _material(en_medio, 3.0, 26.0, 1.25, 10.5, 13.0, 3.0)
		medio.set_shader_parameter("con_pisadas", false)
		_anillos.append(_anillo(_mata(5, 1, 0.18 if justo else 0.15, 31, gordas), medio, en_medio, 26.0, 3.0))
		_otros_materiales.append(medio)
		# Lejos: 4 briznas cada 60 cm, de 12 a 42 m (unos 75.000)
		_material_lejos = _material(0.6 * f, 12.0, fin, 1.6, 23.0, 20.0, 6.0)
		_material_lejos.set_shader_parameter("con_pisadas", false)
		_anillos.append(_anillo(_mata(4, 1, 0.16, 7), _material_lejos, 0.6 * f, fin, 12.0))
	else:
		# Anillo cercano: matas de 6 briznas con curva cada 25 cm, hasta 11 m (unos 160.000 triángulos)
		_material_cerca = _material(0.25 if alta else 0.32, 0.0, 11.0, 1.0, 0.0, 4.5, 1.8)
		_anillos.append(_anillo(_mata(6, 2, 0.12, 99), _material_cerca, 0.25 if alta else 0.32, 11.0))
		# Anillo lejano: matas de 4 briznas rectas cada 60 cm, de 4 a 38 m (unos 150.000 triángulos)
		_material_lejos = _material(0.6 if alta else 0.75, 4.0, 38.0 if alta else 30.0, 1.5, 10.0, 18.0, 5.0)
		_material_lejos.set_shader_parameter("con_pisadas", false)  # tan lejos nadie pisa lo que se ve
		_anillos.append(_anillo(_mata(4, 1, 0.16, 7), _material_lejos, 0.6 if alta else 0.75, 38.0 if alta else 30.0, 4.0))
	for m in _todos_materiales():
		m.set_shader_parameter("tupido", Fisica.on("pasto_tupido"))
	_pisadas.resize(8)
	_poner_barrio()
	MundoVivo.cambiada.connect(func(clave: String, _v: bool): if clave == "pasto": _ver())
	_ver()


func _todos_materiales() -> Array:
	var r: Array = [_material_cerca, _material_lejos]
	r.append_array(_otros_materiales)
	return r


func _material(paso: float, dentro: float, fuera: float, tam: float, dentro_fin: float, fuera_ini: float, ancho: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("datos", _textura)
	m.set_shader_parameter("datos_tam", float(LADO))
	m.set_shader_parameter("datos_paso", mg.relieve.PASO)
	m.set_shader_parameter("paso_rejilla", paso)
	m.set_shader_parameter("radio_dentro", dentro)
	m.set_shader_parameter("radio_fuera", fuera)
	m.set_shader_parameter("tam_mata", tam)
	m.set_shader_parameter("dentro_fin", dentro_fin)
	m.set_shader_parameter("fuera_ini", fuera_ini)
	m.set_shader_parameter("ancho_borde", ancho)
	return m


## Una rejilla cuadrada de matas de lado 2 × radio (las de las esquinas las descarta el shader).
## dentro: el radio del anillo de dentro (ahí el shader ya no dibuja nada). RENDIMIENTO (21/12/2026):
## las matas que siempre caerían ahí ni se crean (antes se creaban y el shader las aplastaba a un
## punto: gastaban la tarjeta igual). Se deja un margen de 2 pasos porque la rejilla se mueve a
## saltos y cada mata se corre hasta medio paso: así se ve exactamente igual.
func _anillo(malla: Mesh, material: ShaderMaterial, paso: float, radio: float, dentro := 0.0) -> Node3D:
	var n := ceili(radio * 2.0 / paso) + 1
	var sitios: Array[Vector3] = []
	for j in n:
		for i in n:
			var p := Vector3((i - n / 2) * paso, 0.0, (j - n / 2) * paso)
			var d := Vector2(p.x, p.z).length()
			if d <= radio + paso and (dentro <= 0.0 or d >= dentro - paso * 2.0):
				sitios.append(p)
	var anillo := Node3D.new()
	anillo.set_meta("paso", paso)
	add_child(anillo)
	# RENDIMIENTO (21/12/2026, mejora "pasto_trozos" de F2 → Rendimiento): el anillo en trozos
	# cuadrados (unos 5 × 5), cada uno con su caja. Godot no dibuja los trozos que quedan fuera de la
	# pantalla (detrás de la cámara o a los lados): antes la tarjeta calculaba todas las matas del
	# círculo, también las que no se veían. Las matas son las mismas y en el mismo sitio.
	var lado := radio * 2.0 / 5.0 if Ajustes.con_ahorro("pasto_trozos") else radio * 4.0
	var trozos := {}
	for p in sitios:
		var c := Vector2i(floori(p.x / lado), floori(p.z / lado))
		if not trozos.has(c):
			trozos[c] = []
		trozos[c].append(p)
	for c in trozos:
		var lista: Array = trozos[c]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = malla
		mm.instance_count = lista.size()
		var buffer := PackedFloat32Array()
		buffer.resize(lista.size() * 12)
		var caja := AABB(lista[0], Vector3.ZERO)
		for k in lista.size():
			var o := k * 12
			var p: Vector3 = lista[k]
			buffer[o] = 1.0
			buffer[o + 3] = p.x
			buffer[o + 5] = 1.0
			buffer[o + 10] = 1.0
			buffer[o + 11] = p.z
			caja = caja.expand(p)
		mm.buffer = buffer
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = material
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Caja con margen: cada mata se corre hasta medio paso, se dobla con el viento y crece hasta
		# unos metros; en alto, lo mismo que antes (las matas suben y bajan con el relieve en el shader)
		var margen := 3.0 + paso
		mmi.custom_aabb = AABB(Vector3(caja.position.x - margen, -2.0, caja.position.z - margen), Vector3(caja.size.x + margen * 2.0, 18.0, caja.size.z + margen * 2.0))
		anillo.add_child(mmi)
	return anillo


## Una mata: "briznas" hojas finas en abanico, de 1 m de alto (el shader las achica).
## "tramos" = cuántos trozos tiene cada brizna (más = curva más suave, más triángulos).
func _mata(briznas: int, tramos: int, abierta: float, semilla: int, gordas := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	for b in briznas:
		var ang := b * TAU / briznas + rnd.randf_range(-0.5, 0.5)
		var hacia := Vector3(cos(ang), 0, sin(ang))
		var lado := Vector3(-hacia.z, 0, hacia.x)
		var base := hacia * rnd.randf_range(0.0, abierta)
		var alto := rnd.randf_range(0.55, 1.0)
		var curva := rnd.randf_range(0.12, 0.35)
		var ancho := rnd.randf_range(0.013, 0.022) * (2.2 if tramos == 1 else 1.0) * gordas
		var anterior: Array[Vector3] = []
		for t in tramos + 1:
			var h := float(t) / (tramos + 1)
			var p := base + hacia * curva * h * h + Vector3(0, alto * h, 0)
			var w := ancho * (1.0 - h * 0.8)
			var par: Array[Vector3] = [p - lado * w, p + lado * w]
			if t > 0:
				_quad(st, anterior, par, float(t - 1) / (tramos + 1), h, hacia)
			anterior = par
		var punta := base + hacia * curva + Vector3(0, alto, 0)
		var h0 := float(tramos) / (tramos + 1)
		var n := (lado.cross(Vector3.UP) * -1.0).normalized()
		st.set_normal(n)
		st.set_uv(Vector2(0, h0))
		st.add_vertex(anterior[0])
		st.set_uv(Vector2(1, h0))
		st.add_vertex(anterior[1])
		st.set_uv(Vector2(0.5, 1.0))
		st.add_vertex(punta)
	# RENDIMIENTO (21/12/2026): juntar los vértices repetidos (los de un tramo de brizna y el
	# siguiente son iguales: mismo sitio, normal y coordenadas). Se dibuja igual, pero la tarjeta
	# calcula el viento, las pisadas y los datos del suelo la mitad de veces por mata.
	st.index()
	return st.commit()


func _quad(st: SurfaceTool, a: Array[Vector3], b: Array[Vector3], ha: float, hb: float, hacia: Vector3) -> void:
	var n := (hacia + Vector3(0, 0.3, 0)).normalized()
	for v in [[a[0], ha, 0.0], [a[1], ha, 1.0], [b[0], hb, 0.0], [a[1], ha, 1.0], [b[1], hb, 1.0], [b[0], hb, 0.0]]:
		st.set_normal(n)
		st.set_uv(Vector2(v[2], v[1]))
		st.add_vertex(v[0])


## La máscara del barrio: 1 donde el mapa tiene hierba (las mismas casillas que la hierba vieja).
func _poner_barrio() -> void:
	var sitios: Array = mg.mundo.get("sitios_hierba_barrio") if mg.mundo.get("sitios_hierba_barrio") != null else []
	var tam: Vector2i = mg.mundo.tamano_mapa
	if sitios.is_empty() or tam.x <= 0:
		return
	var img := Image.create_empty(tam.x, tam.y, false, Image.FORMAT_L8)
	for s in sitios:
		if s.x >= 0 and s.y >= 0 and s.x < tam.x and s.y < tam.y:
			img.set_pixel(s.x, s.y, Color(1, 1, 1))
	var tex := ImageTexture.create_from_image(img)
	for m in _todos_materiales():
		m.set_shader_parameter("barrio", tex)
		m.set_shader_parameter("barrio_tam", Vector2(tam))
		m.set_shader_parameter("con_barrio", true)


func _ver() -> void:
	var si := MundoVivo.on("pasto")
	visible = si
	set_process(si)
	for h in get_tree().get_nodes_in_group("hierba_barrio"):
		h.visible = not si
	if si:
		_con_datos = -1


func _process(_delta: float) -> void:
	var jugador: Node3D = mg.mundo.jugador
	if jugador == null:
		return
	var p := jugador.global_position
	if p.y < -1.0:  # en el búnker
		visible = false
		return
	visible = true
	var aqui := Vector2i(floori(p.x / mg.TAM), floori(p.z / mg.TAM))
	var cuantas := 0
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if mg.relieve.datos.has(aqui + Vector2i(dx, dz)):
				cuantas += 1
	if aqui != _parcela or cuantas != _con_datos:
		_parcela = aqui
		_con_datos = cuantas
		_armar_datos()
	for a in _anillos:
		var paso: float = a.get_meta("paso")
		a.global_position = Vector3(roundf(p.x / paso) * paso, 0.0, roundf(p.z / paso) * paso)
	_buscar_pisadas(p)
	for m in _todos_materiales():
		m.set_shader_parameter("camara", p)
		m.set_shader_parameter("pisadas", _pisadas)


## Junta los datos de las 3 × 3 parcelas de alrededor en la textura del shader.
func _armar_datos() -> void:
	_imagen.fill(Color(0, 0, 0, 0))
	var lado: int = mg.relieve.n_lado
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var c := _parcela + Vector2i(dx, dz)
			if mg.relieve.datos.has(c):
				_imagen.blit_rect(mg.relieve.datos[c]["imagen"], Rect2i(0, 0, lado, lado), Vector2i((dx + 1) * lado, (dz + 1) * lado))
	_textura.update(_imagen)
	var origen := Vector2((_parcela.x - 1) * mg.TAM, (_parcela.y - 1) * mg.TAM)
	for m in _todos_materiales():
		m.set_shader_parameter("datos_origen", origen)


## Quién aplasta el pasto: el jugador, los vehículos y la gente cercana (hasta 8).
func _buscar_pisadas(p: Vector3) -> void:
	_pisadas.fill(Vector4.ZERO)
	var lista := [[0.0, Vector4(p.x, p.y, p.z, 0.6)]]
	for v in get_tree().get_nodes_in_group("vehiculos"):
		var d: float = v.global_position.distance_to(p)
		if d < 25.0:
			lista.append([d, Vector4(v.global_position.x, v.global_position.y, v.global_position.z, 1.7)])
	for grupo in ["enemigos", "supervivientes", "mascotas", "animales", "tumbas_mascota"]:
		for e in get_tree().get_nodes_in_group(grupo):
			var d: float = e.global_position.distance_to(p)
			if d < 20.0:
				lista.append([d, Vector4(e.global_position.x, e.global_position.y, e.global_position.z, 0.55)])
	if lista.size() > 8:
		lista.sort_custom(func(a, b): return a[0] < b[0])
	for i in mini(8, lista.size()):
		_pisadas[i] = lista[i][1]
	# Las 4 más cercanas también apartan helechos, arbustos y flores (interruptor "plantas_se_apartan")
	var plantas: bool = Fisica.on("plantas_se_apartan")
	if lista.size() > 1 and lista.size() <= 8:
		lista.sort_custom(func(a, b): return a[0] < b[0])
	for i in 4:
		var v: Vector4 = lista[i][1] if plantas and i < lista.size() else Vector4.ZERO
		RenderingServer.global_shader_parameter_set("pisada_%d" % i, v)
