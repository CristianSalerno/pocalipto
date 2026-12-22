extends RefCounted
## CORTEZA Y TRONCOS (interruptor "arboles_nuevos" de scripts/fisica.gd):
##   - Un material compartido de corteza para todos los troncos hechos por código (shaders/planta.gdshader
##     en "modo_corteza" 2), con la textura de corteza de Quaternius (CC0, ya estaba en el proyecto)
##     y su relieve de verdad. El color de cada tronco va en el color de los vértices.
##   - "Tubos": troncos y ramas redondos de 6 a 14 lados que se afinan, se doblan un poco y tienen
##     bultos (nada de cilindros perfectos).
##   - Piezas nuevas del campo: tronco caído grande, árbol viejo (sin hojas, copa rota), rama grande
##     en el suelo, tocón, y el árbol seco del barrio.
## Las mallas se hacen una vez al cargar y se guardan (se dibujan muchas copias con MultiMesh).

const Flora = preload("res://scripts/3d/flora.gd")
const SHADER := preload("res://shaders/planta.gdshader")
const TEX_CORTEZA := "res://assets/mundo/modelos/dead_tree_3_Bark_DeadTree.png"
const TEX_RELIEVE := "res://assets/mundo/modelos/dead_tree_3_Bark_DeadTree_Normal.png"
## Colores de corteza (en sRGB, a ojo): marrón oscuro, gris viejo, marrón rojizo
const TONOS := [Color(0.6, 0.47, 0.36), Color(0.58, 0.54, 0.48), Color(0.62, 0.45, 0.33)]
const MADERA := Color(0.78, 0.63, 0.44)  # madera cortada o rota (la cara de adentro)

static var _material: ShaderMaterial = null
static var _media := -1.0
static var _mallas := {}


## ¿Está encendido el interruptor "arboles_nuevos"? (se pregunta así, sin nombrar el autoload,
## para que también funcione en herramientas que cargan este script sin la partida)
static func encendido() -> bool:
	var arbol := Engine.get_main_loop() as SceneTree
	var fisica: Node = arbol.root.get_node_or_null("Fisica") if arbol else null
	return fisica == null or fisica.on("arboles_nuevos")


## Brillo medio de la textura de corteza (para que el detalle no oscurezca el color).
static func media() -> float:
	if _media < 0.0:
		var img: Image = (load(TEX_CORTEZA) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.resize(1, 1, Image.INTERPOLATE_CUBIC)
		var c := img.get_pixel(0, 0)
		_media = clampf((c.r + c.g + c.b) / 3.0, 0.05, 1.0)
	return _media


## El material de corteza de las mallas de este script (uno solo para todas).
static func material() -> ShaderMaterial:
	if _material:
		return _material
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("modo_corteza", 2)
	m.set_shader_parameter("corteza_tex", load(TEX_CORTEZA))
	m.set_shader_parameter("corteza_relieve", load(TEX_RELIEVE))
	m.set_shader_parameter("corteza_media", media())
	m.set_shader_parameter("corteza_contraste", 0.85)
	m.set_shader_parameter("rigidez", 999.0)  # los troncos no se mueven con el viento
	m.set_shader_parameter("alto_modelo", 6.0)
	Flora.materiales.append(m)  # así también se vuelve transparente si tapa al jugador
	_material = m
	return m


# ------------------------------------------------------------------ constructor de mallas

## Junta vértices de muchos tubos y al final hace una sola malla.
class Obra:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()

	func malla(mat: Material) -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_COLOR] = col
		arr[Mesh.ARRAY_INDEX] = idx
		var tmp := ArrayMesh.new()
		tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var st := SurfaceTool.new()
		st.create_from(tmp, 0)
		st.generate_tangents()
		var m := st.commit()
		m.surface_set_material(0, mat)
		return Flora.con_lods(m)


## Un tubo que sigue los puntos "eje" con los radios dados. lados: cuántas caras alrededor.
## rugoso: cuánto se abolla. tapa_inicio / tapa_fin: cierra la punta con madera clara (cortada o rota).
static func tubo(o: Obra, eje: PackedVector3Array, radios: PackedFloat32Array, lados: int, tono: Color, semilla: int, rugoso := 0.08, tapa_inicio := false, tapa_fin := false) -> void:
	var anillos := eje.size()
	var base := o.v.size()
	var vueltas := maxf(1.0, roundf(TAU * radios[0] * 1.6))  # cuántas veces se repite la textura alrededor
	var largo := 0.0
	var lineal := tono.srgb_to_linear()  # los colores de arriba están en sRGB; el shader los quiere lineales
	var ref := Vector3.UP
	var d0 := (eje[1] - eje[0]).normalized()
	if absf(d0.dot(ref)) > 0.9:
		ref = Vector3.RIGHT
	var lado_a := d0.cross(ref).normalized()
	var centros := []
	var ejes_a := []
	var ejes_b := []
	for i in anillos:
		var d: Vector3
		if i == 0:
			d = eje[1] - eje[0]
		elif i == anillos - 1:
			d = eje[i] - eje[i - 1]
		else:
			d = eje[i + 1] - eje[i - 1]
		d = d.normalized()
		# El lado se arrastra de un anillo al siguiente (así el tubo no se retuerce)
		lado_a = (lado_a - d * lado_a.dot(d)).normalized()
		var lado_b := d.cross(lado_a).normalized()
		if i > 0:
			largo += eje[i].distance_to(eje[i - 1])
		centros.append(eje[i])
		ejes_a.append(lado_a)
		ejes_b.append(lado_b)
		for k in lados + 1:
			var a := float(k) / lados * TAU
			var radial: Vector3 = lado_a * cos(a) + lado_b * sin(a)
			# Bultos: costillas a lo largo (más marcadas) y nudos sueltos
			var bulto := 1.0 + rugoso * (sin(a * 3.0 + semilla) * 0.5 + sin(a * 5.0 + i * 0.7 + semilla * 1.3) * 0.35 + sin(a * 2.0 - i * 1.1 + semilla * 0.4) * 0.4)
			o.v.append(eje[i] + radial * radios[i] * bulto)
			o.n.append(radial)
			o.uv.append(Vector2(float(k) / lados * vueltas, largo * 1.25))
			o.col.append(Color(lineal.r, lineal.g, lineal.b, 1.0))
	for i in anillos - 1:
		for k in lados:
			var a := base + i * (lados + 1) + k
			var b := a + lados + 1
			o.idx.append_array([a, b, a + 1, a + 1, b, b + 1])
	if tapa_inicio:
		_tapa(o, centros[0], -(eje[1] - eje[0]).normalized(), ejes_a[0], ejes_b[0], radios[0], lados)
	if tapa_fin:
		_tapa(o, centros[anillos - 1], (eje[anillos - 1] - eje[anillos - 2]).normalized(), ejes_a[anillos - 1], ejes_b[anillos - 1], radios[anillos - 1], lados)


## Punta cortada: un disco de madera clara, más oscuro en el borde (parecen los anillos).
static func _tapa(o: Obra, centro: Vector3, hacia: Vector3, a: Vector3, b: Vector3, radio: float, lados: int) -> void:
	var base := o.v.size()
	o.v.append(centro + hacia * radio * 0.05)
	o.n.append(hacia)
	o.uv.append(Vector2.ZERO)
	var claro := MADERA.srgb_to_linear()
	o.col.append(Color(claro.r, claro.g, claro.b, 0.0))
	var borde := MADERA.darkened(0.45).srgb_to_linear()
	for k in lados + 1:
		var ang := float(k) / lados * TAU
		o.v.append(centro + (a * cos(ang) + b * sin(ang)) * radio * 0.97)
		o.n.append(hacia)
		o.uv.append(Vector2.ZERO)
		o.col.append(Color(borde.r, borde.g, borde.b, 0.0))
	for k in lados:
		# El sentido depende de hacia dónde mira la tapa
		o.idx.append_array([base, base + 1 + k, base + 2 + k] if hacia.dot(a.cross(b)) < 0.0 else [base, base + 2 + k, base + 1 + k])


## Camino curvo: de "desde" hacia "dir", "largo" metros en "tramos", doblándose un poco al azar.
static func camino(desde: Vector3, dir: Vector3, largo: float, tramos: int, rnd: RandomNumberGenerator, doblez := 0.15, caida := 0.0) -> PackedVector3Array:
	var p := PackedVector3Array([desde])
	var d := dir.normalized()
	var paso := largo / tramos
	var tuerce := Vector3(rnd.randf_range(-1, 1), rnd.randf_range(-0.3, 0.3), rnd.randf_range(-1, 1)) * doblez
	for i in tramos:
		d = (d + tuerce * 0.35 + Vector3(rnd.randf_range(-1, 1), rnd.randf_range(-1, 1), rnd.randf_range(-1, 1)) * doblez * 0.25 + Vector3.DOWN * caida).normalized()
		p.append(p[p.size() - 1] + d * paso)
	return p


## Radios que se afinan de "r0" a "r1" (con la base algo más ancha si "pie" > 0).
static func radios(n: int, r0: float, r1: float, pie := 0.0) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	for i in n:
		var t := float(i) / maxf(n - 1, 1)
		r.append(lerpf(r0, r1, pow(t, 0.8)) * (1.0 + pie * pow(1.0 - t, 4.0)))
	return r


## Rama con sus hijas (va bajando de nivel hasta "niveles"). Devuelve nada: todo va a la Obra.
static func rama(o: Obra, desde: Vector3, dir: Vector3, largo: float, grosor: float, nivel: int, niveles: int, rnd: RandomNumberGenerator, tono: Color, rota := false) -> void:
	var tramos := 5 if nivel == 0 else 3
	var lados := 9 if grosor > 0.09 else (7 if grosor > 0.045 else 5)
	var eje := camino(desde, dir, largo, tramos, rnd, 0.25, 0.04 * nivel)
	var fin_grosor := grosor * (0.5 if nivel < niveles else 0.15)
	tubo(o, eje, radios(eje.size(), grosor, fin_grosor), lados, tono, rnd.randi() % 1000, 0.06, false, rota and nivel == 0)
	if nivel >= niveles:
		return
	var hijas := 2 if nivel > 0 else 3
	for i in hijas:
		var en := eje[eje.size() - 1] if i == 0 else eje[rnd.randi_range(2, eje.size() - 2)]
		var d := (eje[eje.size() - 1] - eje[eje.size() - 2]).normalized()
		var giro := Basis(d, rnd.randf_range(0, TAU))
		var lado := d.cross(Vector3.UP)
		if lado.length() < 0.1:
			lado = d.cross(Vector3.RIGHT)
		var nueva := (d + giro * lado.normalized() * rnd.randf_range(0.5, 1.1)).normalized()
		if nueva.y < -0.2:
			nueva.y = -nueva.y * 0.5
		rama(o, en, nueva, largo * rnd.randf_range(0.55, 0.7), fin_grosor * 1.05 if i == 0 else grosor * 0.55, nivel + 1, niveles, rnd, tono)


# ------------------------------------------------------------------ piezas

## Tronco caído grande: tumbado a lo largo de x, centrado, apoyado en y = 0. Con raíces arrancadas
## en un extremo (o cortado), muñones de ramas rotas y punta astillada. Guarda "largo" y "radio".
static func tronco_caido(semilla: int) -> ArrayMesh:
	var clave := "caido_%d" % semilla
	if _mallas.has(clave):
		return _mallas[clave]
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var o := Obra.new()
	var largo := rnd.randf_range(5.0, 7.5)
	var r := rnd.randf_range(0.32, 0.45)
	var tono: Color = TONOS[semilla % TONOS.size()]
	var eje := PackedVector3Array()
	var tramos := 16
	var curva := rnd.randf_range(-0.35, 0.35)
	for i in tramos + 1:
		var t := float(i) / tramos
		var x := -largo / 2.0 + t * largo
		var radio_aqui := lerpf(r, r * 0.55, t)
		eje.append(Vector3(x, radio_aqui * 0.85 + sin(t * PI) * 0.04, sin(t * PI) * curva + sin(t * 7.0 + semilla) * 0.03))
	var rad := radios(eje.size(), r, r * 0.55, 0.35)
	var con_raices := semilla % 3 != 2
	tubo(o, eje, rad, 14, tono, semilla, 0.07, not con_raices, true)
	if con_raices:
		# Raíces arrancadas: salen del extremo grueso hacia afuera y hacia los lados
		var pie := eje[0]
		for k in 6:
			var ang := k * TAU / 6.0 + rnd.randf_range(-0.3, 0.3)
			var d := Vector3(-0.6, cos(ang), sin(ang)).normalized()
			var reje := camino(pie + d * r * 0.3, d, rnd.randf_range(0.7, 1.3), 3, rnd, 0.35)
			tubo(o, reje, radios(reje.size(), r * 0.32, r * 0.05), 6, tono.darkened(0.15), semilla + k, 0.1)
	# Muñones de ramas rotas
	for k in rnd.randi_range(2, 4):
		var t := rnd.randf_range(0.3, 0.85)
		var i := int(t * tramos)
		var ang := rnd.randf_range(-0.4, PI + 0.4)  # hacia arriba o a los lados, nunca para abajo
		var d := Vector3(rnd.randf_range(0.2, 0.7), sin(ang), cos(ang)).normalized()
		var reje := camino(eje[i], d, rnd.randf_range(0.5, 1.4), 3, rnd, 0.2)
		tubo(o, reje, radios(reje.size(), rad[i] * 0.35, rad[i] * 0.2), 7, tono, semilla + 10 + k, 0.05, false, true)
	var m := o.malla(material())
	m.set_meta("largo", largo)
	m.set_meta("radio", r)
	_mallas[clave] = m
	return m


## Rama grande caída: de 2,5 a 4 m, con horquillas; tirada en el suelo (base en y = 0).
static func rama_suelo(semilla: int) -> ArrayMesh:
	var clave := "rama_%d" % semilla
	if _mallas.has(clave):
		return _mallas[clave]
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var o := Obra.new()
	var tono: Color = TONOS[(semilla + 1) % TONOS.size()]
	var grosor := rnd.randf_range(0.09, 0.15)
	var largo := rnd.randf_range(2.5, 4.0)
	var eje := PackedVector3Array()
	for i in 8:
		var t := i / 7.0
		eje.append(Vector3(-largo / 2.0 + t * largo, grosor * 0.8 + sin(t * PI) * 0.06, sin(t * 4.0 + semilla) * 0.18))
	tubo(o, eje, radios(8, grosor, grosor * 0.35), 8, tono, semilla, 0.06, true, false)
	for k in rnd.randi_range(2, 4):
		var i := rnd.randi_range(2, 6)
		var lado := 1.0 if k % 2 == 0 else -1.0
		var d := Vector3(0.7, rnd.randf_range(0.05, 0.4), lado * rnd.randf_range(0.5, 1.0)).normalized()
		var sub := camino(eje[i], d, rnd.randf_range(0.6, 1.5), 3, rnd, 0.3, 0.08)
		for j in sub.size():
			sub[j].y = maxf(sub[j].y, 0.03)  # que no se meta bajo tierra
		tubo(o, sub, radios(sub.size(), grosor * 0.45, grosor * 0.1), 5, tono, semilla + k, 0.05)
	var m := o.malla(material())
	_mallas[clave] = m
	return m


## Árbol viejo: tronco muy grueso con el pie ancho, inclinado y torcido, copa rota, pocas ramas
## grandes y peladas (sin hojas). La base en y = 0.
static func arbol_viejo(semilla: int) -> ArrayMesh:
	var clave := "viejo_%d" % semilla
	if _mallas.has(clave):
		return _mallas[clave]
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var o := Obra.new()
	var tono: Color = TONOS[semilla % TONOS.size()]
	var alto := rnd.randf_range(3.8, 5.8)
	var r := rnd.randf_range(0.45, 0.6)
	var inclina := Vector3(rnd.randf_range(-0.12, 0.12), 1.0, rnd.randf_range(-0.12, 0.12))
	var eje := camino(Vector3(0, -0.2, 0), inclina, alto, 9, rnd, 0.12)
	var rad := radios(eje.size(), r, r * 0.55, 0.9)
	tubo(o, eje, rad, 14, tono, semilla, 0.11, false, true)
	# Raíces que asoman
	for k in 5:
		var ang := k * TAU / 5.0 + rnd.randf_range(-0.3, 0.3)
		var d := Vector3(cos(ang), -0.35, sin(ang)).normalized()
		var reje := camino(Vector3(cos(ang) * r * 0.6, 0.35, sin(ang) * r * 0.6), d, rnd.randf_range(0.9, 1.5), 3, rnd, 0.1)
		tubo(o, reje, radios(reje.size(), r * 0.38, r * 0.08), 7, tono, semilla + 30 + k, 0.08)
	# Ramas grandes: salen de la mitad para arriba
	for k in rnd.randi_range(3, 5):
		var i := rnd.randi_range(int(eje.size() * 0.45), eje.size() - 2)
		var ang := k * TAU / 4.0 + rnd.randf_range(-0.5, 0.5)
		var d := Vector3(cos(ang), rnd.randf_range(0.5, 1.1), sin(ang)).normalized()
		rama(o, eje[i], d, rnd.randf_range(1.6, 2.6), rad[i] * 0.42, 0, 2, rnd, tono, rnd.randf() < 0.4)
	var m := o.malla(material())
	_mallas[clave] = m
	return m


## Tocón (lo que queda al talar o de un árbol que se rompió): 12 lados, con el corte claro arriba.
static func tocon(semilla := 0) -> ArrayMesh:
	var clave := "tocon_%d" % semilla
	if _mallas.has(clave):
		return _mallas[clave]
	var o := Obra.new()
	var eje := PackedVector3Array([Vector3(0, -0.1, 0), Vector3(0, 0.12, 0), Vector3(0.01, 0.3, 0), Vector3(0.015, 0.42, 0)])
	tubo(o, eje, radios(4, 0.3, 0.24, 0.35), 12, TONOS[0], semilla, 0.09, false, true)
	var m := o.malla(material())
	_mallas[clave] = m
	return m


## Árbol seco del barrio (antes, cilindros de un color): tronco de 12 lados que se afina y se dobla,
## raíces y ramas que se dividen tres veces. Mismas medidas que el de antes (unos 4,5 m).
static func arbol_seco(semilla: int) -> ArrayMesh:
	var clave := "seco_%d" % semilla
	if _mallas.has(clave):
		return _mallas[clave]
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var o := Obra.new()
	var tono: Color = TONOS[absi(semilla) % TONOS.size()]
	var eje := camino(Vector3(0, -0.1, 0), Vector3(rnd.randf_range(-0.06, 0.06), 1, rnd.randf_range(-0.06, 0.06)), 2.5, 7, rnd, 0.08)
	var rad := radios(eje.size(), 0.24, 0.12, 0.5)
	tubo(o, eje, rad, 12, tono, semilla, 0.08)
	for k in 4:
		var ang := k * TAU / 4.0 + 0.4
		var d := Vector3(cos(ang), -0.45, sin(ang)).normalized()
		var reje := camino(Vector3(cos(ang) * 0.12, 0.25, sin(ang) * 0.12), d, 0.75, 3, rnd, 0.1)
		tubo(o, reje, radios(reje.size(), 0.1, 0.02), 6, tono, semilla + k, 0.08)
	var punta := eje[eje.size() - 1]
	for i in 3:
		var ang := i * TAU / 3.0 + rnd.randf_range(-0.5, 0.5)
		var d := Vector3(cos(ang) * rnd.randf_range(0.35, 0.8), 1.0, sin(ang) * rnd.randf_range(0.35, 0.8)).normalized()
		rama(o, punta, d, 1.4, 0.11, 0, 2, rnd, tono)
	var m := o.malla(material())
	_mallas[clave] = m
	return m
