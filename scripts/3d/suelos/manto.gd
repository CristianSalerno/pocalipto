class_name Manto
extends RefCounted
## MANTO: la única manera de poner en el mundo "suelo de tal material con tal forma" sin que se vea
## un rectángulo. Se piden formas (tramos, rectángulos, discos, líneas o casillas) de cuatro
## materiales y se tienden todas juntas en UNA capa que se funde con el campo (shaders/manto.gdshader):
##
##     var m := Manto.new()
##     m.tramo(Manto.ASFALTO, Vector2(0, 0), Vector2(60, 0), 3.5)   # calle de 7 m de ancho
##     m.rect(Manto.BALDOSA, Rect2(10, 10, 14, 14))
##     m.tender(self, 0.02)
##
## Las medidas son metros del MUNDO (x, z). Se puede calcular en la carga: no crea nada después.

const Sombreador = preload("res://shaders/manto.gdshader")
const Pintura = preload("res://shaders/pintura_suelo.gdshader")
const ASFALTO := 0
const BALDOSA := 1
const TIERRA := 2
const HORMIGON := 3
const PX := 0.5       # metros por píxel de la textura de distancias
const ALCANCE := 4.0  # metros que se guardan a cada lado del borde
const CELDA := 2.0    # cuadros de la malla (los mismos triángulos que el suelo del campo)
const VAIVEN := 0.85  # metros que se tuerce el trazado, como mucho

var formas := []       # [material, clase, datos, caja]
var sitio := Transform2D.IDENTITY  # de los metros en que se pide a los del mundo
var huecos: Array[Rect2] = []  # donde no va manto (suelos de casas): solo cuadros enteros
var vaiven := VAIVEN
var minimo := -INF  # con relieve, sobre esta losa ("losa") la capa no baja de esta altura
var losa := Rect2()
var parametros := {}   # los del sombreador que cambian (rodada, tinte_tierra, quemado…)

static var _ruido: Texture2D
static var _serpentea: FastNoiseLite
static var _pinturas := {}


static func ruido() -> Texture2D:
	if _ruido == null:
		_ruido = load("res://scripts/3d/relieve.gd").textura_ruido()
	return _ruido


## Cuánto se tuerce el trazado en un punto del mundo (igual para suelos, cordones y consultas).
static func desvio(x: float, z: float) -> Vector2:
	if _serpentea == null:
		var r := FastNoiseLite.new()
		r.seed = 31
		r.frequency = 0.034
		r.fractal_octaves = 2
		_serpentea = r
	return Vector2(clampf(_serpentea.get_noise_2d(x, z) * 2.0, -1.0, 1.0), clampf(_serpentea.get_noise_2d(x + 517.0, z - 211.0) * 2.0, -1.0, 1.0))


## Un manto que se dibuja con las medidas del nodo (sus metros locales, con su giro), y no con las del mundo.
static func de(padre: Node3D) -> Manto:
	var m := Manto.new()
	var t := padre.global_transform if padre.is_inside_tree() else padre.transform
	m.sitio = Transform2D(Vector2(t.basis.x.x, t.basis.x.z), Vector2(t.basis.z.x, t.basis.z.z), Vector2(t.origin.x, t.origin.z))
	return m


func vacio() -> bool:
	return formas.is_empty()


## Una calle o senda recta de "medio" metros a cada lado (el vaivén ya la tuerce). Las puntas son redondas.
func tramo(material: int, a: Vector2, b: Vector2, medio: float) -> void:
	a = sitio * a
	b = sitio * b
	formas.append([material, "tramo", [a, b, medio], Rect2(a, Vector2.ZERO).expand(b).grow(medio)])


func linea(material: int, puntos: PackedVector2Array, medio: float) -> void:
	for i in puntos.size() - 1:
		tramo(material, puntos[i], puntos[i + 1], medio)


func rect(material: int, r: Rect2, redondeo := 1.5) -> void:
	r = sitio * r
	formas.append([material, "rect", [r.get_center(), r.size / 2.0, minf(redondeo, minf(r.size.x, r.size.y) / 2.0)], r])


func disco(material: int, centro: Vector2, radio: float) -> void:
	tramo(material, centro, centro, radio)


## Franja desigual a caballo del borde de un rectángulo (una losa o un piso de verdad que no se puede romper):
## unas veces entra mucho y otras casi nada, así el canto recto deja de verse. "lados" = "nsoe" (z-, z+, x-, x+).
func orla(material: int, r: Rect2, medio: float, lados := "nsoe") -> void:
	var a := r.position
	var b := r.end
	var esquinas := {"n": [a, Vector2(b.x, a.y)], "s": [Vector2(a.x, b.y), b], "o": [a, Vector2(a.x, b.y)], "e": [Vector2(b.x, a.y), b]}
	for lado: String in esquinas:
		if not lados.contains(lado):
			continue
		var p: Vector2 = esquinas[lado][0]
		var q: Vector2 = esquinas[lado][1]
		var fuera := (q - p).orthogonal().normalized()
		var n := maxi(ceili(p.distance_to(q) / 2.2), 1)
		var antes := p
		for i in n + 1:
			var c := p.lerp(q, float(i) / n)
			var w := sitio * c
			var s := sin(w.x * 1.31 + w.y * 0.77) * 0.6 + sin(w.x * 0.43 - w.y * 0.59 + 1.7) * 0.4
			c += fuera * s * medio * 0.6
			tramo(material, antes, c, medio * (0.95 + 0.4 * sin(w.x * 0.9 + w.y * 1.13)))
			antes = c


## Calle de asfalto con vereda a los lados: los cordones salen después con cordones_de_calles().
func calle(a: Vector2, b: Vector2, medio: float, vereda := 1.8) -> void:
	tramo(ASFALTO, a, b, medio)
	if vereda > 0.0:
		tramo(BALDOSA, a, b, medio + vereda)


## A qué distancia del borde de un material está un punto (positivo = dentro), sin contar el vaivén.
func dentro_de(material: int, p: Vector2, salvo := -1) -> float:
	var d := -INF
	for i in formas.size():
		var f: Array = formas[i]
		if f[0] != material or i == salvo or f[1] == "casillas":
			continue
		var a: Vector2 = f[2][0]
		var b: Vector2 = f[2][1]
		var m: float = f[2][2]
		if f[1] == "tramo":
			d = maxf(d, m - Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p))
		else:
			var q := (p - a).abs() - (b - Vector2(m, m))
			d = maxf(d, m - q.max(Vector2.ZERO).length() - minf(maxf(q.x, q.y), 0.0))
	return d


## Los trozos [desde, hasta] donde el asfalto toca la vereda (sin los que cruzan otra calle).
func bordes_de_calles() -> Array:
	var lista := []
	for i in formas.size():
		var f: Array = formas[i]
		if f[0] != ASFALTO or f[1] != "tramo" or f[2][0] == f[2][1]:
			continue
		var a: Vector2 = f[2][0]
		var b: Vector2 = f[2][1]
		var l: Vector2 = (b - a).orthogonal().normalized() * (f[2][2] + 0.05)
		var n := roundi(a.distance_to(b))
		for lado: float in [-1.0, 1.0]:
			for k in n:
				var p := a.lerp(b, float(k) / n) + l * lado
				var q := a.lerp(b, float(k + 1) / n) + l * lado
				var medio := (p + q) / 2.0
				if dentro_de(ASFALTO, medio, i) < -0.3 and dentro_de(BALDOSA, medio + l.normalized() * lado * 0.5) > 0.3:
					lista.append([p, q])
	return lista


## Casillas de un metro sueltas (el mapa de texto del barrio): se funden en una sola forma.
func casillas(material: int, lista: Array) -> void:
	if lista.is_empty():
		return
	var caja := Rect2(Vector2(lista[0]), Vector2.ONE)
	var hay := {}
	for c in lista:
		hay[Vector2i(c)] = true
		caja = caja.merge(Rect2(Vector2(c), Vector2.ONE))
	formas.append([material, "casillas", hay, caja])


## Lo mismo pero al terminar de colocar los lugares, pegado al relieve de verdad: los lugares se levantan antes
## de reservar su sitio, y si cerca hay una laguna la orilla sube unos centímetros y cortaría el manto en recto.
func tender_en(mundo: Node, padre: Node3D, alto: float) -> void:
	# "self" va atado a la llamada: si no, nadie sujeta el manto y se libera antes de tenderse
	_tender_luego.bind(self).call_deferred(mundo, padre, alto)


func _tender_luego(mundo: Node, padre: Node3D, alto: float, _yo: RefCounted) -> void:
	if not is_instance_valid(padre) or not is_instance_valid(mundo):
		return
	var mg = mundo.get("mundo_grande")
	tender(padre, alto, mg.relieve if mg and absf(padre.global_position.y) < 0.01 else null)


## Tiende la capa. "relieve" (o null) es el del mundo grande: con él la capa sigue las lomas.
func tender(padre: Node3D, alto: float, relieve = null, lejos := 420.0) -> MeshInstance3D:
	if formas.is_empty():
		return null
	var caja: Rect2 = formas[0][3]
	for f in formas:
		caja = caja.merge(f[3])
	caja = caja.grow(ALCANCE)
	var o := (caja.position / CELDA).floor() * CELDA
	caja = Rect2(o, ((caja.end - o) / CELDA).ceil() * CELDA)
	var ancho := int(caja.size.x / PX)
	var alto_px := int(caja.size.y / PX)
	var torcidos := PackedVector2Array()  # dónde cae cada píxel, ya torcido
	torcidos.resize(ancho * alto_px)
	for j in alto_px:
		for i in ancho:
			var p := o + Vector2(i + 0.5, j + 0.5) * PX
			torcidos[j * ancho + i] = p + desvio(p.x, p.y) * vaiven
	var datos := PackedByteArray()
	datos.resize(ancho * alto_px * 4)
	for f in formas:
		if f[1] == "casillas":
			datos = _pintar_casillas(datos, torcidos, ancho, alto_px, f)
		else:
			datos = _pintar(datos, torcidos, ancho, alto_px, o, f)
	# La calle manda: la vereda llega hasta el asfalto y no lo pisa (así los cruces salen solos)
	for k in range(0, datos.size(), 4):
		if datos[k] > 0 and datos[k + 1] > 255 - datos[k]:
			datos[k + 1] = 255 - datos[k]
	var malla := _malla(datos, ancho, caja, alto, relieve, padre.global_position if padre.is_inside_tree() else Vector3.ZERO)
	if malla == null:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = Sombreador
	mat.render_priority = -10
	mat.set_shader_parameter("distancia", ImageTexture.create_from_image(Image.create_from_data(ancho, alto_px, false, Image.FORMAT_RGBA8, datos)))
	mat.set_shader_parameter("origen", o)
	mat.set_shader_parameter("tamano", caja.size)
	mat.set_shader_parameter("alcance", ALCANCE)
	mat.set_shader_parameter("mojado", 0.0)  # (lo mueve mojado_3d.gd cuando llueve)
	mat.set_shader_parameter("ruido", ruido())
	mat.set_shader_parameter("capas_color", load("res://assets/mundo/suelo/suelo_color.jpg"))
	mat.set_shader_parameter("capas_relieve", load("res://assets/mundo/suelo/suelo_relieve.jpg"))
	mat.set_shader_parameter("asfalto", load("res://assets/texturas/asfalto.png"))
	mat.set_shader_parameter("asfalto_r", load("res://assets/texturas/asfalto_relieve.png"))
	mat.set_shader_parameter("baldosa", load("res://assets/casas/texturas/baldosa.jpg"))
	mat.set_shader_parameter("baldosa_r", load("res://assets/casas/texturas/baldosa_relieve.jpg"))
	mat.set_shader_parameter("hormigon", load("res://assets/energia/texturas/hormigon.jpg"))
	mat.set_shader_parameter("hormigon_r", load("res://assets/energia/texturas/hormigon_relieve.jpg"))
	for clave in parametros:
		mat.set_shader_parameter(clave, parametros[clave])
	var mi := MeshInstance3D.new()
	mi.name = "Manto"
	mi.mesh = malla
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = lejos
	mi.add_to_group("mantos")
	padre.add_child(mi)
	if mi.is_inside_tree():
		mi.global_transform = Transform3D(Basis(), Vector3(0, padre.global_position.y, 0))
	return mi


func _pintar(datos: PackedByteArray, torcidos: PackedVector2Array, ancho: int, alto: int, o: Vector2, f: Array) -> PackedByteArray:
	var canal: int = f[0]
	var zona: Rect2 = (f[3] as Rect2).grow(ALCANCE + vaiven)
	var i0 := clampi(floori((zona.position.x - o.x) / PX), 0, ancho)
	var i1 := clampi(ceili((zona.end.x - o.x) / PX), 0, ancho)
	var j0 := clampi(floori((zona.position.y - o.y) / PX), 0, alto)
	var j1 := clampi(ceili((zona.end.y - o.y) / PX), 0, alto)
	var es_tramo: bool = f[1] == "tramo"
	var a: Vector2 = f[2][0]
	var b: Vector2 = f[2][1]  # (punta del tramo, o medio tamaño del rectángulo)
	var m: float = f[2][2]    # (medio ancho, o redondeo)
	var ab := b - a
	var largo2 := maxf(ab.length_squared(), 0.0001)
	var dentro := b - Vector2(m, m)
	for j in range(j0, j1):
		for i in range(i0, i1):
			var k := j * ancho + i
			var p := torcidos[k] - a
			var d: float
			if es_tramo:
				d = m - (p - ab * clampf(p.dot(ab) / largo2, 0.0, 1.0)).length()
			else:
				var q := p.abs() - dentro
				d = m - q.max(Vector2.ZERO).length() - minf(maxf(q.x, q.y), 0.0)
			if d > -ALCANCE:
				var v := mini(int((d / ALCANCE + 1.0) * 127.5), 255)
				if v > datos[k * 4 + canal]:
					datos[k * 4 + canal] = v
	return datos


## Distancia al borde de un montón de casillas: dos pasadas hacia fuera y dos hacia dentro.
func _pintar_casillas(datos: PackedByteArray, torcidos: PackedVector2Array, ancho: int, alto: int, f: Array) -> PackedByteArray:
	var hay: Dictionary = f[2]
	var canal: int = f[0]
	var n := ancho * alto
	var fuera := PackedFloat32Array()
	var dentro := PackedFloat32Array()
	fuera.resize(n)
	dentro.resize(n)
	var tope := ALCANCE + 1.0
	for k in n:
		var si: bool = hay.has(Vector2i(torcidos[k].floor()))
		fuera[k] = 0.0 if si else tope
		dentro[k] = tope if si else 0.0
	fuera = _distancias(fuera, ancho, alto)
	dentro = _distancias(dentro, ancho, alto)
	for k in n:
		var d := dentro[k] - fuera[k]
		if d > -ALCANCE:
			var v := clampi(int((d / ALCANCE + 1.0) * 127.5), 0, 255)
			if v > datos[k * 4 + canal]:
				datos[k * 4 + canal] = v
	return datos


static func _distancias(d: PackedFloat32Array, ancho: int, alto: int) -> PackedFloat32Array:
	var recto := PX
	var esquina := PX * 1.414
	for j in range(1, alto):
		for i in range(1, ancho - 1):
			var k := j * ancho + i
			d[k] = minf(minf(d[k], d[k - 1] + recto), minf(d[k - ancho] + recto, minf(d[k - ancho - 1], d[k - ancho + 1]) + esquina))
	for j in range(alto - 2, -1, -1):
		for i in range(ancho - 2, 0, -1):
			var k := j * ancho + i
			d[k] = minf(minf(d[k], d[k + 1] + recto), minf(d[k + ancho] + recto, minf(d[k + ancho - 1], d[k + ancho + 1]) + esquina))
	return d


func _malla(datos: PackedByteArray, ancho: int, caja: Rect2, alto: float, relieve, _sitio: Vector3) -> ArrayMesh:
	# Sin lomas, los cuadros son de 1 m para poder saltarse los suelos de las casas
	var lado := CELDA if relieve != null or huecos.is_empty() else 1.0
	var nx := int(caja.size.x / lado)
	var nz := int(caja.size.y / lado)
	var por := int(lado / PX)
	var corte := int((1.0 - 3.0 / ALCANCE) * 127.5)  # hasta 3 m por fuera del borde puede haber algo
	var tapado := {}
	for h in huecos:
		for z in range(floori(h.position.y / lado), ceili(h.end.y / lado)):
			for x in range(floori(h.position.x / lado), ceili(h.end.x / lado)):
				if h.grow(0.01).encloses(Rect2(x * lado, z * lado, lado, lado)):
					tapado[Vector2i(x, z)] = true
	var vertices := PackedVector3Array()
	var normales := PackedVector3Array()
	var indices := PackedInt32Array()
	var puestos := {}
	var o := caja.position
	for j in nz:
		for i in nx:
			if not tapado.is_empty() and tapado.has(Vector2i(roundi(o.x / lado) + i, roundi(o.y / lado) + j)):
				continue
			var hay := false
			for v in por:
				for u in por:
					var k := (((j * por) + v) * ancho + i * por + u) * 4
					if maxi(maxi(datos[k], datos[k + 1]), maxi(datos[k + 2], datos[k + 3])) > corte:
						hay = true
						break
				if hay:
					break
			if not hay:
				continue
			var esquinas := PackedInt32Array()
			for e in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1)]:
				if not puestos.has(e):
					puestos[e] = vertices.size()
					var x: float = o.x + e.x * lado
					var z: float = o.y + e.y * lado
					var h: float = alto + (relieve.pisable(x, z) if relieve != null else 0.0)
					if h < minimo and losa.has_point(Vector2(x, z)):
						h = minimo
					vertices.append(Vector3(x, h, z))
					normales.append(relieve.normal(x, z, 1.0) if relieve != null else Vector3.UP)
				esquinas.append(puestos[e])
			indices.append_array([esquinas[0], esquinas[1], esquinas[2], esquinas[1], esquinas[3], esquinas[2]])
	if vertices.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normales
	arrays[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


## Dónde queda en el mundo un punto del trazado después de torcerlo (para cordones y rayas).
static func torcer(p: Vector2, cuanto := VAIVEN) -> Vector2:
	var q := p
	for i in 3:
		q = p - desvio(q.x, q.y) * cuanto
	return q


## Rayas pintadas y gastadas: cada una es [desde, hasta, ancho] en metros del mundo.
static func rayas(padre: Node3D, lista: Array, alto: float, color := Color(0.8, 0.7, 0.33), cuanto := VAIVEN) -> MeshInstance3D:
	if lista.is_empty():
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for r in lista:
		var a := torcer(r[0], cuanto)
		var b := torcer(r[1], cuanto)
		var l: Vector2 = (b - a).orthogonal().normalized() * r[2] / 2.0
		var q := [a - l, b - l, b + l, a + l]
		var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		var orden := [0, 1, 2, 0, 2, 3] if (b - a).cross(l) > 0.0 else [0, 2, 1, 0, 3, 2]
		for i in orden:
			st.set_uv(uv[i])
			st.add_vertex(Vector3(q[i].x, alto, q[i].y))
	if not _pinturas.has(color):
		var m := ShaderMaterial.new()
		m.shader = Pintura
		m.render_priority = -9
		m.set_shader_parameter("ruido", ruido())
		m.set_shader_parameter("color", color)
		_pinturas[color] = m
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _pinturas[color]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 160.0
	padre.add_child(mi)
	if mi.is_inside_tree():
		mi.global_transform = Transform3D(Basis(), Vector3(0, padre.global_position.y, 0))
	return mi


## Cordones de vereda: piezas de hormigón sueltas de un metro, algunas corridas, hundidas o perdidas.
## "tramos" = [desde, hasta] en metros del mundo.
static func cordones(padre: Node3D, tramos: Array, alto: float, material: Material, cuanto := VAIVEN) -> MultiMeshInstance3D:
	var sitios: Array[Transform3D] = []
	var azar := RandomNumberGenerator.new()
	azar.seed = 90 + tramos.size()
	for t in tramos:
		var a: Vector2 = t[0]
		var b: Vector2 = t[1]
		var piezas := maxi(1, roundi(a.distance_to(b)))
		for i in piezas:
			if azar.randf() < 0.1:
				continue
			var p := torcer(a.lerp(b, float(i) / piezas), cuanto)
			var q := torcer(a.lerp(b, float(i + 1) / piezas), cuanto)
			var medio := (p + q) / 2.0
			var giro := Basis(Vector3.UP, -(q - p).angle() + azar.randf_range(-0.035, 0.035))
			giro = giro * Basis(Vector3(0, 0, 1), azar.randf_range(-0.02, 0.02)) * Basis(Vector3(1, 0, 0), azar.randf_range(-0.07, 0.07))
			var hundido := azar.randf_range(0.0, 0.03) + (0.05 if azar.randf() < 0.08 else 0.0)
			sitios.append(Transform3D(giro.scaled_local(Vector3(p.distance_to(q) * azar.randf_range(0.93, 0.985), 1, 1)), Vector3(medio.x, alto - hundido, medio.y)))
	if sitios.is_empty():
		return null
	var caja := BoxMesh.new()
	caja.size = Vector3(1.0, 0.18, 0.17)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = caja
	mm.instance_count = sitios.size()
	for i in sitios.size():
		mm.set_instance_transform(i, sitios[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 120.0
	padre.add_child(mi)
	if mi.is_inside_tree():
		mi.global_transform = Transform3D(Basis(), Vector3(0, padre.global_position.y, 0))
	return mi


## Un charco o una mancha: chata, de borde ondulado (nunca un círculo).
static func mancha(radio: float, suerte: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var orilla := func(i: int) -> Vector3:
		var a := i * TAU / 36.0
		var k := 0.84 + 0.1 * sin(a * 2.0 + suerte) + 0.08 * sin(a * 3.0 + suerte * 2.3) + 0.05 * sin(a * 7.0 + suerte * 5.1)
		return Vector3(cos(a), 0, sin(a)) * radio * k
	for i in 36:
		for v: Vector3 in [Vector3.ZERO, orilla.call(i), orilla.call(i + 1)]:
			st.set_uv(Vector2(v.x, v.z) / radio * 0.5 + Vector2(0.5, 0.5))
			st.add_vertex(v)
	return st.commit()
