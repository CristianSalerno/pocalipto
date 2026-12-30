class_name RopaInvierno
extends RefCounted
## Lo que la ropa de invierno necesita además de sus mallas (MS-06):
##   vestir_brazo(brazo, receta, con_manga)   guantes o mitones sobre la mano de BrazoGuido (y, en primera persona, la
##                                            manga del abrigo). Es otra malla con el mismo esqueleto: no cambia ni la
##                                            pose ni el ángulo de la mano.
##   despejar(parte, d, c, cara, minimo)      un pasamontañas separado lo mismo de la piel en todas las cabezas.
##   sobre_abrigo(malla, nombre, abrigo)      la bufanda con las puntas por fuera del abrigo que se lleve.
##   cortada(malla, nombre, alto)             un pantalón sin lo que va adentro de la caña de una bota alta.
## Las mallas y los materiales se hacen una sola vez y se comparten.

const GROSOR_GUANTE := 0.0034
## Lo que engorda la manga de cada abrigo (m) y su tejido en manga_abrigo.gdshader
const MANGAS := {"telogreika": [0.017, 1], "tapado": [0.015, 2], "piel": [0.024, 3], "deportiva": [0.010, 4], "nuclear": [0.018, 5]}
const FALANGES := ["Indice2", "Indice3", "Medio2", "Medio3", "Anular2", "Anular3", "Menique2", "Menique3", "Pulgar2"]

static var _cortadas := {}
static var _guantes := {}
static var _mangas := {}
static var _materiales := {}


# ---------------------------------------------------------------- guantes y mangas

static func vestir_brazo(b: Node3D, receta: Dictionary, con_manga := false) -> void:
	var op: String = receta.get("manos", "")
	if op == "nuclear":   # goma amarilla con el trébol en el dorso: no se tiñe
		_colgar(b, _guante(b, false, true), _material(6, Color("#ffe000"), Color("#26272a")))
	elif op != "":
		_colgar(b, _guante(b, op == "mitones"), _material(0, receta.get("color_manos", Color("#2f3036")), Color.WHITE))
	var torso: String = receta.get("torso", "")
	if con_manga and torso == "nuclear":
		_colgar(b, _manga(b, MANGAS[torso][0]), _material(5, Color("#eceae0"), Color("#ffe000")))
	elif con_manga and MANGAS.has(torso):
		var c1: Color = receta.get("color_torso", Color("#5f6142"))
		var c2: Color = receta.get("color2_torso", Color("#e6e0cf") if torso == "deportiva" else c1.darkened(0.25))
		_colgar(b, _manga(b, MANGAS[torso][0]), _material(MANGAS[torso][1], c1, c2))


static func _colgar(b: Node3D, malla: ArrayMesh, material: Material) -> void:
	var m := MeshInstance3D.new()
	m.name = "Abrigo"
	m.mesh = malla
	m.skin = b.malla.skin
	m.transform = b.malla.transform
	m.layers = b.malla.layers
	m.cast_shadow = b.malla.cast_shadow
	m.material_override = material
	m.set_meta(&"heridas_guido", true)
	b.malla.get_parent().add_child(m)
	m.skeleton = NodePath("..")
	b.encima.append(m)


static func _material(tejido: int, c1: Color, c2: Color) -> ShaderMaterial:
	var clave := "%d|%s|%s" % [tejido, c1.to_html(), c2.to_html()]
	if not _materiales.has(clave):
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/3d/personajes/manga_abrigo.gdshader")
		m.set_shader_parameter("tejido", tejido)
		m.set_shader_parameter("color1", c1)
		m.set_shader_parameter("color2", c2)
		_materiales[clave] = m
	return _materiales[clave]


## Los vértices del brazo ya con su complexión (flaco o fuerte) puesta
static func _puntos(b: Node3D, s: int, a: Array) -> PackedVector3Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX].duplicate()
	var m: Mesh = b.malla.mesh
	for f in m.get_blend_shape_count():
		if b.malla.get_blend_shape_value(f) > 0.5:
			var otra: PackedVector3Array = m.surface_get_blend_shape_arrays(s)[f][Mesh.ARRAY_VERTEX]
			var relativa: bool = m is ArrayMesh and (m as ArrayMesh).blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
			for i in v.size():
				v[i] = v[i] + otra[i] if relativa else otra[i]
	return v


static func _clave_brazo(b: Node3D) -> String:
	var s := str(b.malla.mesh.get_rid().get_id())
	for f in b.malla.mesh.get_blend_shape_count():
		s += "|%d" % int(b.malla.get_blend_shape_value(f) > 0.5)
	return s


## La mano (y un puño de 3 cm sobre la muñeca) un poco más gorda. Los mitones dejan libres las puntas de los dedos.
## El nuclear es más grueso, con el puño más largo, y lleva en UV2 dónde cae cada punto en el dorso (para el trébol).
static func _guante(b: Node3D, sin_dedos: bool, nuclear := false) -> ArrayMesh:
	var clave := _clave_brazo(b) + str(sin_dedos) + str(nuclear)
	if _guantes.has(clave):
		return _guantes[clave]
	var esq: Skeleton3D = b.esqueleto
	var codo := esq.get_bone_global_rest(esq.find_bone("Antebrazo")).origin
	var muneca := esq.get_bone_global_rest(esq.find_bone("Muneca")).origin
	var eje := (muneca - codo).normalized()
	var puno := 0.09 if nuclear else 0.032
	var limite := codo.distance_to(muneca) - puno
	var mano := _ejes_mano(esq, muneca, eje) if nuclear else []
	var puntas := {}
	var skin: Skin = b.malla.skin
	for i in skin.get_bind_count():
		if String(skin.get_bind_name(i)) in FALANGES:
			puntas[i] = true
	var fuera := ArrayMesh.new()
	for s in b.malla.mesh.get_surface_count():
		if s > 0 and sin_dedos:
			continue   # las uñas quedan a la vista
		var a: Array = b.malla.mesh.surface_get_arrays(s)
		var v := _puntos(b, s, a)
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var h: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var usa := PackedByteArray()
		usa.resize(v.size())
		var uv := PackedVector2Array()
		uv.resize(v.size())
		var uv2 := PackedVector2Array()
		var lado := eje.cross(Vector3.FORWARD).normalized()
		var otro := eje.cross(lado)
		for i in v.size():
			var d := v[i] - codo
			var alto := d.dot(eje)
			var punta := 0.0
			for k in 4:
				if puntas.has(h[i * 4 + k]):
					punta += w[i * 4 + k]
			usa[i] = 1 if alto > limite and not (sin_dedos and punta > 0.5) else 0
			uv[i] = Vector2(atan2(d.dot(lado), d.dot(otro)) * 0.035, alto)
			if nuclear:   # x e y en metros desde el centro del dorso; del lado de la palma, lejos
				uv[i].y = alto - limite
				var c: Vector3 = v[i] - mano[0]
				uv2.append(Vector2(c.dot(mano[1]), c.dot(eje)) if n[i].dot(mano[2]) > 0.15 else Vector2(1, 1))
		var idx := PackedInt32Array()
		var viejo: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, viejo.size(), 3):
			if usa[viejo[t]] + usa[viejo[t + 1]] + usa[viejo[t + 2]] == 3:
				idx.append_array(viejo.slice(t, t + 3))
		if idx.is_empty():
			continue
		# el borde se cierra contra la piel: cada arista suelta baja hasta el brazo
		var vistas := {}
		for t in range(0, idx.size(), 3):
			for k in 3:
				var p := Vector2i(idx[t + k], idx[t + (k + 1) % 3])
				var q := [v[p.x].snapped(Vector3.ONE * 0.0001), v[p.y].snapped(Vector3.ONE * 0.0001)]
				var suelta := str(q[0], q[1])
				if vistas.has(str(q[1], q[0])):
					vistas.erase(str(q[1], q[0]))
				else:
					vistas[suelta] = p
		var v2 := PackedVector3Array()
		for i in v.size():
			var gordo := GROSOR_GUANTE * (1.5 if nuclear else 1.0) + ((0.006 if nuclear else 0.0016) if (v[i] - codo).dot(eje) < limite + 0.022 else 0.0)
			v2.append(v[i] + n[i] * gordo)
		var n2 := n.duplicate()
		var h2 := h.duplicate()
		var w2 := w.duplicate()
		for p: Vector2i in vistas.values():
			var desde := v2.size()
			for i in [p.x, p.y]:
				v2.append(v[i] - n[i] * 0.001)
				n2.append(n[i])
				uv.append(uv[i])
				if nuclear:
					uv2.append(uv2[i])
				h2.append_array(h.slice(i * 4, i * 4 + 4))
				w2.append_array(w.slice(i * 4, i * 4 + 4))
			idx.append_array(PackedInt32Array([p.y, p.x, desde, p.y, desde, desde + 1]))
		_agregar(fuera, v2, n2, uv, h2, w2, idx, uv2)
	_guantes[clave] = fuera
	return fuera


## [centro del dorso, hacia el meñique, hacia afuera del dorso]. El pulgar siempre queda del lado de la palma.
static func _ejes_mano(esq: Skeleton3D, muneca: Vector3, eje: Vector3) -> Array:
	var lugar := func(h: String) -> Vector3: return esq.get_bone_global_rest(esq.find_bone(h)).origin
	var medio: Vector3 = lugar.call("Medio1")
	var ancho: Vector3 = lugar.call("Menique1") - lugar.call("Indice1")
	ancho = (ancho - eje * ancho.dot(eje)).normalized()
	var fuera := eje.cross(ancho).normalized()
	if fuera.dot(lugar.call("Pulgar2") - muneca) > 0.0:
		fuera = -fuera
	return [muneca.lerp(medio, 0.6), ancho, fuera]


## Un tubo de tela del codo a la muñeca, con el grosor del antebrazo más el del abrigo.
static func _manga(b: Node3D, gordo: float) -> ArrayMesh:
	const VUELTA := 32
	const ANILLOS := 26
	var clave := "%s|%.3f" % [_clave_brazo(b), gordo]
	if _mangas.has(clave):
		return _mangas[clave]
	var esq: Skeleton3D = b.esqueleto
	var codo := esq.get_bone_global_rest(esq.find_bone("Antebrazo")).origin
	var muneca := esq.get_bone_global_rest(esq.find_bone("Muneca")).origin
	var eje := (muneca - codo).normalized()
	var largo := codo.distance_to(muneca)
	var lado := eje.cross(Vector3.FORWARD).normalized()
	var otro := eje.cross(lado)
	var v := _puntos(b, 0, b.malla.mesh.surface_get_arrays(0))
	var medidas := []   # [alto, ángulo, radio] de cada punto del antebrazo
	var arriba := 0.0
	for p in v:
		var d := p - codo
		var alto := d.dot(eje)
		arriba = minf(arriba, alto)
		if alto < largo + 0.01:
			medidas.append([alto, atan2(d.dot(lado), d.dot(otro)), Vector2(d.dot(lado), d.dot(otro)).length()])
	var hueso := 0
	for i in b.malla.skin.get_bind_count():
		if b.malla.skin.get_bind_name(i) == &"Antebrazo":
			hueso = i
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var uv := PackedVector2Array()
	var h2 := PackedInt32Array()
	var w2 := PackedFloat32Array()
	var idx := PackedInt32Array()
	var fin := largo - 0.018
	for r in ANILLOS + 2:   # los dos últimos doblan la boca de la manga hacia adentro
		var k := minf(float(r) / (ANILLOS - 1), 1.0)
		var alto := lerpf(arriba - 0.01, fin, k)
		for i in VUELTA + 1:
			var ang := TAU * (i % VUELTA) / VUELTA - PI
			var suma := 0.0
			var peso := 0.0001
			for m in medidas:
				var da := angle_difference(m[1], ang) / 0.45
				var dy: float = (m[0] - alto) / 0.022
				var e := exp(-da * da - dy * dy)
				suma += m[2] * e
				peso += e
			var radio := suma / peso
			var arruga := sin(alto * 95.0 + sin(ang * 2.0) * 1.6) * 0.0022 * smoothstep(0.0, 0.3, k) * (1.0 - smoothstep(0.9, 1.0, k))
			var g := gordo * lerpf(1.15, 0.92, k) + arruga
			if r == ANILLOS:
				g = gordo * 0.45
			elif r == ANILLOS + 1:
				g = 0.0005
				alto = fin - 0.02
			var hacia := lado * sin(ang) + otro * cos(ang)
			v2.append(codo + eje * alto + hacia * (radio + g))
			n2.append(hacia if r < ANILLOS else (hacia * 0.3 + eje).normalized())
			uv.append(Vector2(float(i) / VUELTA, alto - fin))
			h2.append_array(PackedInt32Array([hueso, 0, 0, 0]))
			w2.append_array(PackedFloat32Array([1, 0, 0, 0]))
	for r in ANILLOS + 1:
		for i in VUELTA:
			var p := r * (VUELTA + 1) + i
			idx.append_array(PackedInt32Array([p, p + 1, p + VUELTA + 1, p + 1, p + VUELTA + 2, p + VUELTA + 1]))
	var fuera := ArrayMesh.new()
	_agregar(fuera, v2, n2, uv, h2, w2, idx)
	_mangas[clave] = fuera
	return fuera


static func _agregar(m: ArrayMesh, v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, h: PackedInt32Array, w: PackedFloat32Array, idx: PackedInt32Array, uv2 := PackedVector2Array()) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	if not uv2.is_empty():
		a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_BONES] = h
	a[Mesh.ARRAY_WEIGHTS] = w
	a[Mesh.ARRAY_INDEX] = idx
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)


# ---------------------------------------------------------------- pantalón metido en la bota

## Los triángulos que asoman por encima de "alto"
static func sobre(idx: PackedInt32Array, v: PackedVector3Array, alto: float) -> PackedInt32Array:
	var s := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if v[idx[t]].y > alto or v[idx[t + 1]].y > alto or v[idx[t + 2]].y > alto:
			s.append(idx[t])
			s.append(idx[t + 1])
			s.append(idx[t + 2])
	return s


static func cortada(malla: ArrayMesh, nombre: String, alto: float) -> ArrayMesh:
	if not _cortadas.has(nombre):
		var m := ArrayMesh.new()
		for i in malla.get_surface_count():
			var a := malla.surface_get_arrays(i)
			a[Mesh.ARRAY_INDEX] = sobre(a[Mesh.ARRAY_INDEX], a[Mesh.ARRAY_VERTEX], alto)
			if (a[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
				continue
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			m.surface_set_name(m.get_surface_count() - 1, malla.surface_get_name(i))
		m.set_meta(&"datos", malla.get_meta(&"datos", {}))
		_cortadas[nombre] = m
	return _cortadas[nombre]


# ---------------------------------------------------------------- pasamontañas: que no asome la cara

## d = lo que se mueve cada vértice con la cabeza de debajo. Los cachetes gordos además crecen hacia afuera entre
## ancla y ancla: se repone, a lo largo de la piel, la separación que tenía en la cabeza neutra (al menos "minimo").
static func despejar(parte: Dictionary, d: PackedVector3Array, c: CuerpoPersonaje, cara: String, minimo := 0.0055) -> void:
	var neutro: CuerpoPersonaje = load("res://assets/personajes/cuerpos/neutro.res")
	var v: PackedVector3Array = parte["arreglos"][Mesh.ARRAY_VERTEX]
	var ancla: PackedInt32Array = parte["ancla"]
	var peso: PackedFloat32Array = parte["ancla_peso"]
	var desde := neutro.cabeza.vertices(0, "comun")
	var n0 := _normales(neutro.cabeza, "comun")
	var n1 := _normales(c.cabeza, cara)
	var k := ancla.size() / v.size()
	for i in v.size():
		var a := Vector3.ZERO
		var na := Vector3.ZERO
		var nb := Vector3.ZERO
		for j in range(i * k, i * k + k):
			a += desde[ancla[j]] * peso[j]
			na += n0[ancla[j]] * peso[j]
			nb += n1[ancla[j]] * peso[j]
		nb = nb.normalized()
		var habia := na.normalized().dot(v[i] - a)
		if habia > -0.002 and habia < 0.03:   # los bordes metidos hacia adentro quedan como están
			d[i] += nb * maxf(maxf(habia, minimo) - nb.dot(v[i] - a), 0.0)


static func _normales(p: PiezaPersonaje, forma: String) -> PackedVector3Array:
	var f := p.forma_de(forma)
	if not f.is_empty() and f[0].has("n"):
		return f[0]["n"]
	return p.partes[0]["arreglos"][Mesh.ARRAY_NORMAL]


# ---------------------------------------------------------------- bufanda por fuera del abrigo

const CELDA := 0.012

## Cuánto hay que adelantar (-Z) cada vértice de la bufanda para que quede delante del abrigo. "telas" son los
## arreglos del abrigo. Se mide con una rejilla del frente del abrigo y se suaviza para no quebrar el tejido.
static func adelantar(v: PackedVector3Array, telas: Array) -> PackedVector3Array:
	var frente := {}   # Vector2i(x, y) -> la z más adelantada
	var espalda := {}
	for a: Array in telas:
		var t: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for q in range(0, idx.size(), 3):
			for p: Vector3 in [t[idx[q]], t[idx[q + 1]], t[idx[q + 2]], (t[idx[q]] + t[idx[q + 1]]) * 0.5,
					(t[idx[q + 1]] + t[idx[q + 2]]) * 0.5, (t[idx[q]] + t[idx[q + 2]]) * 0.5, (t[idx[q]] + t[idx[q + 1]] + t[idx[q + 2]]) / 3.0]:
				if absf(p.x) > 0.22:
					continue
				var c := Vector2i(floori(p.x / CELDA), floori(p.y / CELDA))
				frente[c] = minf(frente.get(c, 9.0), p.z)
				espalda[c] = maxf(espalda.get(c, -9.0), p.z)
	# cuánto falta en cada celda, mirando el vértice más hundido
	var falta := {}
	for p in v:
		var c := Vector2i(floori(p.x / CELDA), floori(p.y / CELDA))
		if not frente.has(c):
			continue
		var medio: float = (frente[c] + espalda[c]) * 0.5
		if p.z < medio:
			falta[c] = maxf(falta.get(c, 0.0), p.z - frente[c] + 0.007)
	var s := v.duplicate()
	for i in v.size():
		var c := Vector2i(floori(v[i].x / CELDA), floori(v[i].y / CELDA))
		if frente.has(c) and v[i].z > (frente[c] + espalda[c]) * 0.5:
			continue
		var mayor := 0.0
		var suma := 0.0
		var pesos := 0.0
		for y in range(-3, 4):
			for x in range(-2, 3):
				var f: float = falta.get(c + Vector2i(x, y), 0.0)
				var w := exp(-(x * x + y * y) / 4.0)
				suma += f * w
				pesos += w
				if absi(x) + absi(y) <= 1:
					mayor = maxf(mayor, f)
		s[i].z -= maxf(mayor, suma / pesos)
	return s


static func sobre_abrigo(malla: ArrayMesh, nombre: String, abrigo: ArrayMesh) -> ArrayMesh:
	if not _cortadas.has(nombre):
		var telas := []
		for i in abrigo.get_surface_count():
			telas.append(abrigo.surface_get_arrays(i))
		var m := ArrayMesh.new()
		for i in malla.get_surface_count():
			var a := malla.surface_get_arrays(i)
			a[Mesh.ARRAY_VERTEX] = adelantar(a[Mesh.ARRAY_VERTEX], telas)
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			m.surface_set_name(i, malla.surface_get_name(i))
		m.set_meta(&"datos", malla.get_meta(&"datos", {}))
		_cortadas[nombre] = m
	return _cortadas[nombre]
