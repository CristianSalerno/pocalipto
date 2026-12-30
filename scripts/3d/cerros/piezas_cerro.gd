extends RefCounted
## PIEZAS de los cerros: lo que hay en la cima y lo que te encuentras subiendo.
## Todo en medidas de la raíz del cerro: +Z hacia la carretera, Y desde el suelo de abajo.

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const Obra = preload("res://scripts/3d/cerros/obra.gd")
const Afiches = preload("res://scripts/3d/propaganda/afiches.gd")
const FUENTE = preload("res://assets/fuentes/RussoOne-Regular.ttf")

static var _m := {}
static var _alto_h := 0.0
static var _letrero: StandardMaterial3D
static var luz_roja: StandardMaterial3D  # las balizas (parpadean todas juntas)


static func m(clave: String) -> Material:
	if _m.is_empty():
		_m = {
			"hormigon": Atrezo.mat("hormigon", Color(0.78, 0.77, 0.73), 0.35, true),
			"hormigon_osc": Atrezo.mat("hormigon", Color(0.5, 0.49, 0.47), 0.4, true),
			# (metal_pintado es verde oscuro: con él todo salía verde. Lo pintado de otro color va sobre yeso, que es claro)
			"acero": Atrezo.mat("yeso", Color(0.52, 0.54, 0.62), 0.8, true),
			"oxido": Atrezo.mat("chapa_oxidada", Color(0.72, 0.6, 0.52), 0.5, true),
			"rojo": Atrezo.mat("yeso", Color(0.98, 0.17, 0.13), 0.7, true),
			"blanco": Atrezo.mat("yeso", Color(1.32, 1.32, 1.46), 0.35, true),
			"azul": Atrezo.mat("yeso", Color(0.42, 0.66, 0.85), 0.6, true),
			"verde": Atrezo.mat("metal_pintado", Color(1.0, 1.15, 1.0), 0.6, true),
			"madera": Atrezo.mat("madera_suelo", Color(0.62, 0.5, 0.38), 0.6, true),
			"yeso": Atrezo.mat("yeso", Color(0.8, 0.74, 0.6), 0.5, true),
			"teja": Atrezo.mat("chapa_oxidada", Color(0.5, 0.42, 0.4), 0.7, true),
			"negro": Atrezo.color(Color(0.06, 0.06, 0.065), 0.6),
			"oro": Atrezo.color(Color(0.8, 0.58, 0.18), 0.35, 0.8),
			"vidrio": Atrezo.color(Color(0.12, 0.18, 0.2), 0.15, 0.3),
			"bandera": Atrezo.color(Color(0.62, 0.05, 0.05), 0.9),
			"flores": Atrezo.color(Color(0.75, 0.16, 0.2), 0.9),
		}
	return _m[clave]


## La pintura de las letras gigantes: de noche brilla un poco (cerro_3d.gd le da la fuerza)
static func letrero() -> StandardMaterial3D:
	if _letrero == null:
		_letrero = m("blanco").duplicate()
		_letrero.emission_enabled = true
		_letrero.emission = Color(1.0, 0.82, 0.55)
		_letrero.emission_energy_multiplier = 0.0
	return _letrero


## fuerza 0..1 = cuánto de noche es. Las balizas laten; las letras brillan fijas. (Los usan todos los cerros)
static func de_noche(noche: float, latido: float) -> void:
	letrero().emission_energy_multiplier = 0.55 * noche
	baliza().emission_energy_multiplier = lerpf(2.0, 1.0 + 9.0 * latido, noche)


static func baliza() -> StandardMaterial3D:
	if luz_roja == null:
		luz_roja = StandardMaterial3D.new()
		luz_roja.albedo_color = Color(0.5, 0.03, 0.02)
		luz_roja.emission_enabled = true
		luz_roja.emission = Color(1.0, 0.08, 0.04)
		luz_roja.emission_energy_multiplier = 4.0
	return luz_roja


## Un texto con volumen. alto = metros de una mayúscula. Devuelve [malla, escala, caja].
static func letras(texto: String, alto: float, hondo: float) -> Array:
	if _alto_h == 0.0:
		_alto_h = _texto("H", 1.0).get_aabb().size.y
	var e := alto / _alto_h
	var t := _texto(texto, hondo / e)
	return [t, e, t.get_aabb()]


static func _texto(texto: String, hondo: float) -> TextMesh:
	var t := TextMesh.new()
	t.font = FUENTE
	t.font_size = 48
	t.pixel_size = 0.01
	t.depth = hondo
	t.curve_step = 4.0
	t.text = texto
	return t


## Rótulo pintado: centrado en pos, mirando a +Z (de la obra).
static func rotulo(o: Obra, mat: Material, texto: String, alto: float, pos: Vector3, giro := 0.0, ancho_max := 0.0) -> void:
	var l := letras(texto, alto, 0.03)
	var e: float = l[1]
	if ancho_max > 0.0:
		e = minf(e, ancho_max / maxf(l[2].size.x, 0.01))
	var c: Vector3 = l[2].get_center() * e
	var b := Basis(Vector3.UP, giro)
	o.malla(mat, l[0], Transform3D(b * Basis.from_scale(Vector3(e, e, e)), pos - b * c))


static func estrella(o: Obra, mat: Material, r: float, pos: Vector3, hondo := 0.3, giro := Vector3.ZERO) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := []
	for i in 10:
		var a := PI * i / 5.0
		p.append(Vector3(sin(a), cos(a), 0) * (r if i % 2 == 0 else r * 0.42))
	for z in [hondo, -hondo]:
		for i in 10:
			var a: Vector3 = p[i]
			var b: Vector3 = p[(i + 1) % 10]
			var c := Vector3(0, 0, z)
			if z < 0.0:
				var x := a
				a = b
				b = x
			var n := (b - c).cross(a - c).normalized()
			n = n if n.z * z > 0.0 else -n
			for v in [c, a, b]:  # (de frente, en el sentido de las agujas del reloj)
				s.set_normal(n)
				s.set_uv(Vector2(v.x, v.y))
				s.add_vertex(v)
	o.malla(mat, s.commit(), Transform3D(Basis.from_euler(giro), pos))


# ---------------------------------------------------------------- la cima

## Las letras gigantes sobre su andamio. hueco = x por donde pasa la calle.
static func cartel_del_pueblo(o: Obra, nombre: String, y: float, z: float, hueco: float, rnd: RandomNumberGenerator) -> void:
	var piezas := []
	var ancho := 0.0
	for ch in nombre:
		var l := letras(ch, 8.0, 0.9)
		piezas.append(l)
		ancho += l[2].size.x * l[1] + 1.1
	ancho -= 1.1
	var k := minf(1.0, 62.0 / ancho)
	var base := y + 5.4
	var x := -ancho * k * 0.5
	var fundida := absi(hash(nombre + str(int(y)))) % piezas.size()  # (una letra no enciende: no hubo presupuesto)
	for i in piezas.size():
		var l: Array = piezas[i]
		var e: float = l[1] * k
		var caja: AABB = l[2]
		var w: float = caja.size.x * e
		var ladeo := 0.0
		var baja := 0.0
		if rnd.randf() < 0.3:  # (algunas se fueron torciendo)
			ladeo = rnd.randf_range(-0.09, 0.09)
			baja = -0.12
		var b := Basis(Vector3.BACK, ladeo)
		var centro := Vector3(x + w * 0.5, base + baja + caja.size.y * e * 0.5, z + rnd.randf_range(-0.12, 0.12))
		o.malla(m("blanco") if i == fundida else letrero(), l[0], Transform3D(b * Basis.from_scale(Vector3(e, e, e)), centro - b * (caja.get_center() * e)))
		o.choque(Vector3(w, caja.size.y * e, 0.9), centro)
		# Los puntales que la sujetan por detrás
		for f in [0.25, 0.75]:
			var px: float = x + w * f
			o.viga(m("acero"), Vector3(px, base, z - 0.7), Vector3(px, base + 7.0 * k, z - 0.7), 0.16)
			o.viga(m("acero"), Vector3(px, base + 5.6 * k, z - 0.7), Vector3(px, base, z - 3.0), 0.12)
		x += w + 1.1 * k
	var medio := ancho * k * 0.5 + 0.6
	# Andamio: dos vigas maestras a todo lo largo y patas, menos donde pasa la calle
	for d in [0.0, -3.0]:
		for h in [5.2, 4.2]:
			o.viga(m("oxido"), Vector3(-medio, y + h, z + d), Vector3(medio, y + h, z + d), 0.22)
	o.caja(m("madera"), Vector3(medio * 2.0, 0.07, 1.6), Vector3(0, y + 5.33, z - 2.0))
	var n := int(medio * 2.0 / 4.6)
	var antes := INF
	var xs := []
	for i in n + 1:
		var px := lerpf(-medio + 0.2, medio - 0.2, float(i) / n)
		if absf(px - hueco) >= 4.4:
			xs.append(px)
	for lado in [-4.5, 4.5]:
		if absf(hueco + lado) < medio:
			xs.append(hueco + lado)
	xs.sort()
	for px: float in xs:
		for d in [0.0, -3.0]:
			o.viga(m("oxido"), Vector3(px, y - 3.0, z + d), Vector3(px, y + 5.2, z + d), 0.26, true)
			o.caja(m("hormigon"), Vector3(0.8, 0.9, 0.8), Vector3(px, y + 0.05, z + d))
		o.viga(m("acero"), Vector3(px, y + 0.3, z), Vector3(px, y + 4.2, z - 3.0), 0.1)
		if antes != INF and px - antes < 6.0:
			o.viga(m("acero"), Vector3(antes, y + 0.3, z), Vector3(px, y + 4.2, z), 0.1)
			o.viga(m("acero"), Vector3(antes, y + 4.2, z), Vector3(px, y + 0.3, z), 0.1)
		antes = px
	for i in n * 2:
		var a := lerpf(-medio, medio, i / (n * 2.0))
		var b := lerpf(-medio, medio, (i + 1) / (n * 2.0))
		o.viga(m("acero"), Vector3(a, y + (4.2 if i % 2 == 0 else 5.2), z), Vector3(b, y + (5.2 if i % 2 == 0 else 4.2), z), 0.09)
	# El letrero de la puerta, colgado sobre la calle
	o.caja(m("rojo"), Vector3(5.4, 1.0, 0.12), Vector3(hueco, y + 4.7, z + 0.2))
	rotulo(o, m("blanco"), "ДОБРО ПОЖАЛОВАТЬ · GO HOME", 0.5, Vector3(hueco, y + 4.7, z + 0.29), 0.0, 5.0)


static func pararrayos(o: Obra, pos: Vector3, alto: float) -> void:
	o.caja(m("hormigon"), Vector3(1.3, 1.0, 1.3), pos + Vector3(0, 0.1, 0), Vector3.ZERO, true)
	o.tubo(m("acero"), 0.16, 0.1, alto * 0.6, pos + Vector3(0, alto * 0.3, 0), Vector3.ZERO, 8, true)
	o.tubo(m("acero"), 0.09, 0.05, alto * 0.4, pos + Vector3(0, alto * 0.8, 0), Vector3.ZERO, 8)
	o.tubo(m("oro"), 0.07, 0.005, 1.4, pos + Vector3(0, alto + 0.7, 0), Vector3.ZERO, 8)
	for i in 4:  # la corona de puntas
		var a := i * PI * 0.5 + 0.4
		o.viga(m("oro"), pos + Vector3(0, alto - 0.1, 0), pos + Vector3(cos(a) * 0.7, alto + 0.6, sin(a) * 0.7), 0.035)
	for i in 3:  # vientos
		var a := i * TAU / 3.0
		o.viga(m("negro"), pos + Vector3(0, alto * 0.62, 0), pos + Vector3(cos(a) * alto * 0.32, 0, sin(a) * alto * 0.32), 0.03)
	o.viga(m("oro"), pos + Vector3(0.14, 0, 0.1), pos + Vector3(0.1, alto, 0.05), 0.03)  # la bajada a tierra


static func antena_tele(o: Obra, pos: Vector3, alto: float, giro := 0.0) -> void:
	o.tubo(m("acero"), 0.04, 0.03, alto, pos + Vector3(0, alto * 0.5, 0), Vector3.ZERO, 6)
	var d := Vector3(cos(giro), 0, sin(giro))
	var l := Vector3(-d.z, 0, d.x)
	var c := pos + Vector3(0, alto - 0.1, 0)
	o.viga(m("acero"), c - d * 0.8, c + d * 0.8, 0.03)
	for i in 6:
		var q := c + d * (-0.75 + i * 0.3)
		o.viga(m("acero"), q - l * (0.65 - i * 0.07), q + l * (0.65 - i * 0.07), 0.02)


## Plato de antena: abierto hacia "mira".
static func plato(o: Obra, pos: Vector3, r: float, mira: Vector3) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cara in [1.0, -1.0]:
		for i in 4:
			for k in 20:
				var q := []
				for e in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
					var f: float = e[0] / 4.0
					var a: float = e[1] * TAU / 20.0
					q.append(Vector3(cos(a) * f * r, sin(a) * f * r, f * f * r * 0.36))
				for t in ([0, 1, 2, 0, 2, 3] if cara > 0.0 else [0, 2, 1, 0, 3, 2]):
					var v: Vector3 = q[t]
					s.set_normal(Vector3(-v.x * 0.72 / r, -v.y * 0.72 / r, 1.0).normalized() * cara)
					s.set_uv(Vector2(v.x, v.y))
					s.add_vertex(v)
	var b := Basis.looking_at(-mira.normalized(), Vector3.UP)
	o.malla(m("blanco"), s.commit(), Transform3D(b, pos))
	var foco := pos + b * Vector3(0, 0, r * 0.62)
	for i in 3:
		var a := i * TAU / 3.0
		o.viga(m("acero"), pos + b * Vector3(cos(a) * r * 0.9, sin(a) * r * 0.9, r * 0.3), foco, 0.05)
	o.caja(m("rojo"), Vector3.ONE * 0.3, foco)
	o.tubo(m("acero"), r * 0.22, r * 0.22, 0.6, pos - b.z * 0.3, b.get_euler() + Vector3(PI * 0.5, 0, 0), 10)


static func torre_radio(o: Obra, pos: Vector3, alto: float) -> void:
	for x in [-1, 1]:
		for z in [-1, 1]:
			o.caja(m("hormigon"), Vector3(1.6, 1.6, 1.6), pos + Vector3(x * 2.5, 0.2, z * 2.5), Vector3.ZERO, true)
	o.torre([m("rojo"), m("blanco")], pos + Vector3(0, 0.6, 0), 3.55, 0.7, alto * 0.82, 11, 0.2)
	o.tubo(m("rojo"), 0.22, 0.14, alto * 0.18, pos + Vector3(0, alto * 0.91, 0), Vector3.ZERO, 8)
	for f in [0.45, 0.82]:
		var r := lerpf(3.55, 0.7, f / 0.82) * 0.72 + 0.9
		o.caja(m("acero"), Vector3(r * 2, 0.1, r * 2), pos + Vector3(0, alto * f + 0.6, 0))
		for i in 4:
			var a := Vector3(r, 0, r).rotated(Vector3.UP, i * PI * 0.5) + pos + Vector3(0, alto * f + 0.6, 0)
			var b := Vector3(r, 0, r).rotated(Vector3.UP, (i + 1) * PI * 0.5) + pos + Vector3(0, alto * f + 0.6, 0)
			o.viga(m("acero"), a + Vector3(0, 1, 0), b + Vector3(0, 1, 0), 0.05)
			o.viga(m("acero"), a, a + Vector3(0, 1, 0), 0.05)
	plato(o, pos + Vector3(0, alto * 0.53, 2.7), 1.9, Vector3(0.2, 0.1, 1))
	plato(o, pos + Vector3(2.4, alto * 0.62, 0), 1.4, Vector3(1, 0.05, 0.3))
	plato(o, pos + Vector3(-2.2, alto * 0.7, 0.5), 1.2, Vector3(-1, 0.1, 0.6))
	for i in 5:
		o.viga(m("blanco"), pos + Vector3(-0.9, alto * (0.86 + i * 0.024), 0), pos + Vector3(0.9, alto * (0.86 + i * 0.024), 0), 0.05)
	luces(o, pos, [alto + 0.15, alto * 0.62, alto * 0.36])


static func luces(o: Obra, pos: Vector3, alturas: Array) -> void:
	for h in alturas:
		o.tubo(baliza(), 0.24, 0.16, 0.4, pos + Vector3(0, h, 0), Vector3.ZERO, 8)


static func observatorio(o: Obra, pos: Vector3) -> void:
	var r := 7.5
	o.tubo(m("hormigon"), r + 0.8, r + 0.8, 1.6, pos, Vector3.ZERO, 28, true)
	o.tubo(m("yeso"), r, r, 5.4, pos + Vector3(0, 3.0, 0), Vector3.ZERO, 28, true)
	o.tubo(m("rojo"), r + 0.18, r + 0.18, 0.5, pos + Vector3(0, 5.6, 0), Vector3.ZERO, 28)
	for i in 12:
		var a := i * TAU / 12.0 + 0.26
		o.caja(m("hormigon"), Vector3(0.7, 5.2, 0.5), pos + Vector3(sin(a) * r, 2.9, cos(a) * r), Vector3(0, a, 0))
		if i % 2 == 0:
			var b := a + TAU / 24.0
			o.caja(m("vidrio"), Vector3(1.4, 1.8, 0.16), pos + Vector3(sin(b) * r, 3.4, cos(b) * r), Vector3(0, b, 0))
	# Cúpula de gajos, con la ranura abierta hacia el frente
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cara in [1.0, -1.0]:
		for k in 32:
			if k == 0 or k == 31:
				continue
			for j in 10:
				var q := []
				for e in [[j, k], [j, k + 1], [j + 1, k + 1], [j + 1, k]]:
					var u: float = e[0] * PI * 0.5 / 10.0
					var a: float = e[1] * TAU / 32.0
					q.append(Vector3(sin(a) * cos(u), sin(u), cos(a) * cos(u)))
				for t in ([0, 2, 1, 0, 3, 2] if cara > 0.0 else [0, 1, 2, 0, 2, 3]):
					s.set_normal(q[t] * cara)
					s.set_uv(Vector2(q[t].x, q[t].y))
					s.add_vertex(q[t] * (r + 0.1 if cara > 0.0 else r - 0.1))
	o.malla(m("blanco"), s.commit(), Transform3D(Basis.IDENTITY, pos + Vector3(0, 5.8, 0)))
	var a0 := pos + Vector3(0, 6.8, -1.0)
	var dir := Vector3(0, 0.75, 1.0).normalized()
	o.tubo(m("acero"), 1.0, 1.0, 7.0, a0 + dir * 3.8, Vector3(atan2(dir.z, dir.y), 0, 0), 16)
	o.tubo(m("rojo"), 1.15, 1.15, 0.8, a0 + dir * 7.4, Vector3(atan2(dir.z, dir.y), 0, 0), 16)
	o.caja(m("madera"), Vector3(1.8, 2.8, 0.2), pos + Vector3(0, 2.1, r + 0.02))
	for i in 3:
		o.caja(m("hormigon"), Vector3(3.0, 0.27, 0.5), pos + Vector3(0, 0.66 - i * 0.27, r + 1.0 + i * 0.4))
	rotulo(o, m("rojo"), "PEOPLE'S OBSERVATORY", 0.42, pos + Vector3(0, 4.3, r + 0.3), 0.0, 5.2)
	rotulo(o, m("negro"), "ALL STARS ARE RED", 0.26, pos + Vector3(0, 3.8, r + 0.3), 0.0, 4.6)
	luces(o, pos, [5.8 + r + 0.2])


static func monumento(o: Obra, pos: Vector3) -> void:
	for i in 4:
		var w := 13.0 - i * 2.2
		o.caja(m("hormigon"), Vector3(w, 0.8, w), pos + Vector3(0, 0.1 + i * 0.6, 0), Vector3.ZERO, true)
	o.caja(m("hormigon_osc"), Vector3(5.0, 4.0, 5.0), pos + Vector3(0, 4.2, 0), Vector3.ZERO, true)
	var alto := 21.0
	o.malla(m("hormigon"), Obra._tubo_base(0.42, 4), Transform3D(Basis(Vector3.UP, PI * 0.25) * Basis.from_scale(Vector3(2.7, alto, 2.7)), pos + Vector3(0, 6.2 + alto * 0.5, 0)))
	var c := pos + Vector3(0, 6.2 + alto + 2.2, 0)
	estrella(o, m("rojo"), 2.8, c, 0.6)
	o.tubo(m("oro"), 0.9, 0.7, 0.6, c - Vector3(0, 2.0, 0), Vector3.ZERO, 12)
	rotulo(o, m("oro"), "TO THE UNKNOWN QUEUE", 0.4, pos + Vector3(0, 5.2, 2.56), 0.0, 4.5)
	rotulo(o, m("oro"), "СТОЯЛИ. СТОИМ.", 0.36, pos + Vector3(0, 4.5, 2.56), 0.0, 4.3)
	rotulo(o, m("oro"), "THEY WAITED SO YOU COULD WAIT", 0.24, pos + Vector3(0, 3.9, 2.56), 0.0, 4.5)
	# La cola: siluetas de hormigón, una detrás de otra
	for i in 6:
		var q := pos + Vector3(-5.0 + i * 1.5, 0.5, 5.6)
		var h := 1.75 + (i * 37 % 5) * 0.09
		o.caja(m("hormigon_osc"), Vector3(0.55, h * 0.52, 0.36), q + Vector3(0, h * 0.62, 0), Vector3(0, 0.25, 0), true)
		o.caja(m("hormigon_osc"), Vector3(0.42, h * 0.4, 0.3), q + Vector3(0, h * 0.2, 0), Vector3(0, 0.25, 0))
		o.tubo(m("hormigon_osc"), 0.17, 0.14, 0.32, q + Vector3(0, h * 0.98, 0), Vector3.ZERO, 8)
	luces(o, c, [2.9])


static func tanque_agua(o: Obra, pos: Vector3, alto := 9.0, r := 2.6) -> void:
	o.torre([m("oxido")], pos, r * 0.95, r * 0.8, alto, 3, 0.2)
	o.caja(m("madera"), Vector3(r * 2.2, 0.15, r * 2.2), pos + Vector3(0, alto, 0))
	o.tubo(m("azul"), r, r, 3.6, pos + Vector3(0, alto + 1.9, 0), Vector3.ZERO, 20)
	o.tubo(m("teja"), r + 0.25, 0.15, 1.1, pos + Vector3(0, alto + 4.2, 0), Vector3.ZERO, 20)
	for h in [0.6, 1.9, 3.2]:
		o.tubo(m("oxido"), r + 0.05, r + 0.05, 0.12, pos + Vector3(0, alto + h, 0), Vector3.ZERO, 20)
	o.viga(m("acero"), pos + Vector3(0, 0, 0), pos + Vector3(0, alto, 0), 0.22, true)
	rotulo(o, m("blanco"), "ВОДА?", 1.1, pos + Vector3(0, alto + 1.9, r + 0.04), 0.0, r * 1.1)
	for i in int(alto / 0.45):
		o.viga(m("acero"), pos + Vector3(-0.25, i * 0.45 + 0.3, r * 0.72), pos + Vector3(0.25, i * 0.45 + 0.3, r * 0.72), 0.04)
	for x in [-0.25, 0.25]:
		o.viga(m("acero"), pos + Vector3(x, 0, r * 0.72), pos + Vector3(x, alto + 1, r * 0.72), 0.05)


## Valla de propaganda grande sobre patas. ancho = 2 x alto.
static func valla(o: Obra, nodo: Node3D, cual: int, alto: float, patas: float, pos: Vector3, giro: float, semilla: float) -> void:
	var antes := o.base
	o.base = antes * Transform3D(Basis(Vector3.UP, giro), pos)
	var a := alto * 2.0
	o.caja(m("madera"), Vector3(a + 0.1, alto + 0.1, 0.12), Vector3(0, patas + alto * 0.5, -0.1), Vector3.ZERO, true)
	for s in [-1.0, 1.0]:
		o.caja(m("rojo"), Vector3(a + 0.5, 0.25, 0.3), Vector3(0, patas + alto * 0.5 + s * (alto * 0.5 + 0.1), 0))
		o.caja(m("rojo"), Vector3(0.25, alto + 0.4, 0.3), Vector3(s * (a * 0.5 + 0.1), patas + alto * 0.5, 0))
	for i in 4:
		var x := (i / 3.0 - 0.5) * a * 0.86
		o.viga(m("acero"), Vector3(x, -1.5, -0.35), Vector3(x, patas + alto, -0.35), 0.24, true)
		o.viga(m("acero"), Vector3(x, -1.0, -alto * 0.55), Vector3(x, patas + alto * 0.7, -0.35), 0.16)
	estrella(o, m("rojo"), alto * 0.16, Vector3(0, patas + alto * 1.17, 0), 0.12)
	o.base = antes
	var n := Node3D.new()
	n.transform = Transform3D(Basis(Vector3.UP, giro), pos + Vector3(0, patas + alto * 0.5, 0))
	n.translate_object_local(Vector3(0, 0, 0.02))
	nodo.add_child(n)
	Afiches.crear(n, "vallas", cual, alto, 0.35, 0.3, semilla, 0.15).visibility_range_end = 700.0


static func bandera(o: Obra, pos: Vector3, alto := 9.0) -> void:
	o.tubo(m("acero"), 0.09, 0.05, alto, pos + Vector3(0, alto * 0.5, 0), Vector3.ZERO, 8, true)
	o.tubo(m("oro"), 0.13, 0.02, 0.3, pos + Vector3(0, alto + 0.15, 0), Vector3.ZERO, 8)
	for i in 8:
		var a := sin(i * 0.9) * 0.16
		var b := sin((i + 1) * 0.9) * 0.16
		var p := pos + Vector3(0.05 + i * 0.32, alto - 0.95 - i * 0.03, a)
		o.caja(m("bandera"), Vector3(0.35, 1.7, 0.03), p + Vector3(0.16, 0, (b - a) * 0.5), Vector3(0, -atan2(b - a, 0.32), 0))


## Casita de una pieza en la que se entra (puerta a +Z). El techo va aparte para poder esconderlo.
## Devuelve {"t": transform, "x": medio ancho, "z": medio fondo, "alto", "techo": Node3D}
static func caseta(o: Obra, raiz: Node3D, t: Transform3D, w: float, d: float, pared: String, texto: String, semilla: int) -> Dictionary:
	var antes := o.base
	o.base = antes * t
	var h := 2.7
	var g := 0.18
	o.caja(m("hormigon"), Vector3(w + 0.5, 1.2, d + 0.5), Vector3(0, -0.56, 0))
	var p := m(pared)
	for s in [-1.0, 1.0]:
		var x: float = s * (w * 0.5 - g * 0.5)
		# lados, con ventana
		o.caja(p, Vector3(g, 0.95, d), Vector3(x, 0.48, 0))
		o.caja(p, Vector3(g, h - 1.95, d), Vector3(x, h - (h - 1.95) * 0.5, 0))
		var hz := (d - 1.3) * 0.5
		for q in [-1.0, 1.0]:
			o.caja(p, Vector3(g, 1.0, hz), Vector3(x, 1.45, q * (d - hz) * 0.5))
		o.caja(m("vidrio"), Vector3(0.03, 1.0, 1.3), Vector3(x, 1.45, 0))
		o.caja(m("madera"), Vector3(g + 0.1, 0.07, 1.4), Vector3(x, 0.95, 0))
		o.caja(m("madera"), Vector3(0.05, 1.0, 0.05), Vector3(x, 1.45, 0))
		o.choque(Vector3(g, h, d), Vector3(x, h * 0.5, 0))
		# frente, a cada lado de la puerta
		var lx := (w - 1.3) * 0.5
		o.caja(p, Vector3(lx, h, g), Vector3(s * (w - lx) * 0.5, h * 0.5, d * 0.5 - g * 0.5), Vector3.ZERO, true)
		o.caja(m("madera"), Vector3(0.1, 2.2, g + 0.08), Vector3(s * 0.65, 1.1, d * 0.5 - g * 0.5))
	o.caja(p, Vector3(w, h, g), Vector3(0, h * 0.5, -d * 0.5 + g * 0.5), Vector3.ZERO, true)
	o.caja(p, Vector3(1.3, h - 2.15, g), Vector3(0, h - (h - 2.15) * 0.5, d * 0.5 - g * 0.5))
	# La puerta, abierta contra la pared
	o.caja(m("verde"), Vector3(0.06, 2.1, 1.1), Vector3(-0.68, 1.05, d * 0.5 + 0.5), Vector3(0, 0.2, 0))
	o.base = antes
	var lugar := Node3D.new()
	lugar.transform = t
	raiz.add_child(lugar)
	var techo := Node3D.new()
	lugar.add_child(techo)
	var ot := Obra.new()
	ot.caja(m("teja"), Vector3(w + 1.0, 0.12, d * 0.5 + 0.75), Vector3(0, h + 0.42, d * 0.25 + 0.1), Vector3(0.32, 0, 0))
	ot.caja(m("teja"), Vector3(w + 1.0, 0.12, d * 0.5 + 0.75), Vector3(0, h + 0.42, -d * 0.25 - 0.1), Vector3(-0.32, 0, 0))
	ot.caja(m("madera"), Vector3(w - 0.05, 0.1, d - 0.05), Vector3(0, h + 0.02, 0))
	for s in [-1.0, 1.0]:
		for i in 4:
			ot.caja(p, Vector3(g, 0.2, d * (0.86 - i * 0.24)), Vector3(s * (w * 0.5 - g * 0.5), h + 0.12 + i * 0.19, 0))
	ot.tubo(m("oxido"), 0.14, 0.14, 1.4, Vector3(w * 0.3, h + 1.1, -d * 0.2), Vector3.ZERO, 8)
	antena_tele(ot, Vector3(-w * 0.32, h + 0.5, -d * 0.2), 2.4, semilla % 7)
	if texto != "":
		ot.caja(m("rojo"), Vector3(minf(w * 0.85, 4.4), 0.6, 0.08), Vector3(0, h - 0.2, d * 0.5 + 0.08))
		rotulo(ot, m("blanco"), texto, 0.32, Vector3(0, h - 0.2, d * 0.5 + 0.14), 0.0, minf(w * 0.78, 4.0))
	ot.terminar(techo, 320.0)
	# Dentro
	Atrezo.cama(lugar, Vector3(-w * 0.5 + 0.85, 0.05, -d * 0.5 + 1.25), 0.0, semilla)
	Atrezo.estanteria(lugar, Vector3(w * 0.5 - 1.0, 0.05, -d * 0.5 + 0.45), 0.0, semilla + 1)
	Atrezo.alfombra(lugar, Vector3(0, 0.06, 0.2), 0.0)
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 2.3, 0)
	luz.light_color = Color(1.0, 0.78, 0.5)
	luz.light_energy = 0.9
	luz.omni_range = 5.5
	Atrezo.luz_cercana(luz, 45.0)
	lugar.add_child(luz)
	return {"t": t, "x": w * 0.5, "z": d * 0.5, "alto": h + 0.3, "techo": techo}


# ---------------------------------------------------------------- lo que hay subiendo (en su propio sitio: +Z mira a la calle)

static func barandilla(o: Obra, a: Vector3, b: Vector3) -> void:
	var n := maxi(1, int(a.distance_to(b) / 1.6))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		o.viga(m("oxido"), p - Vector3(0, 0.4, 0), p + Vector3(0, 1.05, 0), 0.08)
	for h in [1.05, 0.6]:
		o.viga(m("oxido"), a + Vector3(0, h, 0), b + Vector3(0, h, 0), 0.06)
	var d := b - a
	o.choque(Vector3(0.1, 1.1, a.distance_to(b)), (a + b) * 0.5 + Vector3(0, 0.55, 0), Vector3(0, atan2(d.x, d.z), 0))


static func garita(o: Obra) -> void:
	var c := Vector3(-2.5, 0, 1.0)
	for i in 5:
		o.caja(m("rojo" if i % 2 == 0 else "blanco"), Vector3(1.7, 0.24, 1.7), c + Vector3(0, 0.12 + i * 0.24, 0))
	for x in [-0.78, 0.78]:
		for z in [-0.78, 0.78]:
			o.viga(m("blanco"), c + Vector3(x, 1.2, z), c + Vector3(x, 2.5, z), 0.12)
	o.caja(m("vidrio"), Vector3(1.55, 1.2, 1.55), c + Vector3(0, 1.8, 0))
	o.caja(m("teja"), Vector3(2.3, 0.14, 2.3), c + Vector3(0, 2.55, 0))
	o.choque(Vector3(1.7, 2.6, 1.7), c + Vector3(0, 1.3, 0))
	estrella(o, m("rojo"), 0.32, c + Vector3(0, 2.95, 0), 0.06)
	# La barrera, subida para siempre
	o.caja(m("hormigon"), Vector3(0.6, 1.1, 0.6), Vector3(1.2, 0.5, 3.0), Vector3.ZERO, true)
	for i in 6:
		var a := Vector3(1.2, 1.0, 3.0) + Vector3(-0.18, 0.95, 0.1) * i * 0.9
		o.viga(m("rojo" if i % 2 == 0 else "blanco"), a, a + Vector3(-0.18, 0.95, 0.1) * 0.9, 0.13)
	for i in 9:  # sacos
		o.caja(m("madera"), Vector3(0.75, 0.24, 0.38), Vector3(2.6 + (i % 4) * 0.72 - (0.36 if i > 3 else 0.0), 0.12 + floorf(i / 4.0) * 0.23, 1.0 + (i % 2) * 0.05), Vector3(0, (i % 3 - 1) * 0.12, 0))
	o.choque(Vector3(3.0, 0.7, 0.5), Vector3(3.6, 0.35, 1.0))
	o.viga(m("acero"), Vector3(4.6, -0.4, 3.2), Vector3(4.6, 2.4, 3.2), 0.09, true)
	o.caja(m("blanco"), Vector3(2.0, 1.1, 0.06), Vector3(4.6, 2.1, 3.27))
	rotulo(o, m("rojo"), "СТОЙ!", 0.4, Vector3(4.6, 2.32, 3.32), 0.0, 1.7)
	rotulo(o, m("negro"), "PAPERS, SNACKS, SHOES", 0.2, Vector3(4.6, 1.86, 3.32), 0.0, 1.8)


static func quiosco(o: Obra) -> void:
	o.caja(m("azul"), Vector3(3.4, 1.1, 2.4), Vector3(0, 0.55, 0))
	o.caja(m("azul"), Vector3(3.4, 1.5, 0.12), Vector3(0, 1.8, -1.14))
	for x in [-1.64, 1.64]:
		o.caja(m("azul"), Vector3(0.12, 1.5, 2.4), Vector3(x, 1.8, 0))
	o.caja(m("negro"), Vector3(3.1, 1.3, 0.05), Vector3(0, 1.8, 0.2))
	o.caja(m("madera"), Vector3(3.6, 0.08, 0.6), Vector3(0, 1.13, 1.35))
	o.caja(m("teja"), Vector3(3.9, 0.12, 2.9), Vector3(0, 2.6, 0), Vector3(0.06, 0, 0))
	for i in 8:
		o.caja(m("rojo" if i % 2 == 0 else "blanco"), Vector3(0.48, 0.05, 1.1), Vector3(-1.68 + i * 0.48, 2.4, 1.75), Vector3(0.35, 0, 0))
	o.choque(Vector3(3.5, 2.7, 2.5), Vector3(0, 1.35, 0))
	o.caja(m("rojo"), Vector3(3.2, 0.7, 0.1), Vector3(0, 3.05, 0.6))
	rotulo(o, m("blanco"), "КИОСК No 0", 0.42, Vector3(0, 3.05, 0.67), 0.0, 2.8)
	o.caja(m("blanco"), Vector3(1.2, 0.5, 0.03), Vector3(-0.8, 1.9, 0.26), Vector3(0, 0, 0.06))
	rotulo(o, m("rojo"), "SOLD OUT SINCE 1961", 0.14, Vector3(-0.8, 1.9, 0.29), 0.0, 1.05)
	for i in 4:
		o.caja(m("madera"), Vector3(0.6, 0.35, 0.45), Vector3(2.4 + (i % 2) * 0.1, 0.18 + (i / 2) * 0.36, -0.2 + (i % 2) * 0.6), Vector3(0, i * 0.2, 0))
	o.choque(Vector3(0.9, 0.7, 1.2), Vector3(2.45, 0.35, 0.1))


## Devuelve su techo aparte (como las casetas), para quitarlo cuando te metes debajo.
static func parada(o: Obra, raiz: Node3D, t: Transform3D) -> Dictionary:
	o.caja(m("hormigon"), Vector3(5.4, 0.7, 2.6), Vector3(0, -0.2, 0))
	o.caja(m("hormigon"), Vector3(5.0, 2.5, 0.22), Vector3(0, 1.35, -1.1), Vector3.ZERO, true)
	for s in [-1.0, 1.0]:
		o.caja(m("azul"), Vector3(0.22, 2.5, 1.7), Vector3(s * 2.4, 1.35, -0.3), Vector3.ZERO, true)
	o.caja(m("madera"), Vector3(3.8, 0.09, 0.5), Vector3(0, 0.62, -0.7), Vector3.ZERO, true)
	for s in [-1.4, 0.0, 1.4]:
		o.caja(m("hormigon_osc"), Vector3(0.2, 0.5, 0.4), Vector3(s, 0.36, -0.7))
	for i in 5:  # mosaico
		estrella(o, m(["rojo", "oro", "blanco", "oro", "rojo"][i]), 0.34, Vector3(-1.8 + i * 0.9, 1.75, -0.98), 0.03)
	o.viga(m("acero"), Vector3(3.6, -0.4, 1.2), Vector3(3.6, 2.7, 1.2), 0.09, true)
	o.caja(m("blanco"), Vector3(1.3, 0.9, 0.06), Vector3(3.6, 2.4, 1.27))
	rotulo(o, m("rojo"), "АВТОБУС", 0.24, Vector3(3.6, 2.58, 1.31), 0.0, 1.1)
	rotulo(o, m("negro"), "NEXT BUS: 1987", 0.16, Vector3(3.6, 2.2, 1.31), 0.0, 1.1)
	var techo := Node3D.new()
	techo.transform = t
	raiz.add_child(techo)
	var ot := Obra.new()
	ot.caja(m("hormigon"), Vector3(6.2, 0.26, 3.3), Vector3(0, 2.75, 0.15), Vector3(-0.09, 0, 0))
	ot.terminar(techo, 420.0)
	return {"t": t, "x": 3.1, "z": 1.8, "alto": 2.7, "techo": techo, "abierta": true}


static func mirador(o: Obra, nodo: Node3D, cual: int) -> void:
	barandilla(o, Vector3(-4.6, 0, -3.0), Vector3(0, 0, -5.0))
	barandilla(o, Vector3(0, 0, -5.0), Vector3(4.6, 0, -3.0))
	for x in [-2.6, 2.6]:
		o.caja(m("madera"), Vector3(1.9, 0.09, 0.45), Vector3(x, 0.5, -1.6), Vector3.ZERO, true)
		o.caja(m("madera"), Vector3(1.9, 0.4, 0.07), Vector3(x, 0.85, -1.38), Vector3(-0.15, 0, 0))
		for s in [-0.7, 0.7]:
			o.caja(m("hormigon_osc"), Vector3(0.16, 0.5, 0.4), Vector3(x + s, 0.22, -1.6))
	# Catalejo de monedas
	o.tubo(m("azul"), 0.12, 0.09, 1.2, Vector3(0, 0.6, -4.0), Vector3.ZERO, 8, true)
	o.tubo(m("azul"), 0.16, 0.2, 0.75, Vector3(0, 1.35, -4.1), Vector3(-PI * 0.5 - 0.12, 0, 0), 10)
	valla(o, nodo, cual, 1.7, 1.3, Vector3(4.4, 0, 0.6), -0.5, float(cual))


static func altar(o: Obra, nodo: Node3D, cual: int) -> void:
	o.caja(m("hormigon"), Vector3(4.4, 0.6, 2.6), Vector3(0, 0, 0), Vector3.ZERO, false)
	o.caja(m("rojo"), Vector3(1.3, 1.5, 1.1), Vector3(0, 1.0, 0), Vector3.ZERO, true)
	# Busto dorado con visera
	var c := Vector3(0, 1.75, 0)
	o.tubo(m("oro"), 0.52, 0.3, 0.5, c + Vector3(0, 0.25, 0), Vector3.ZERO, 12)
	o.tubo(m("oro"), 0.15, 0.15, 0.25, c + Vector3(0, 0.6, 0), Vector3.ZERO, 10)
	var e := SphereMesh.new()
	e.radius = 0.3
	e.height = 0.72
	e.radial_segments = 16
	e.rings = 8
	o.malla(m("oro"), e, Transform3D(Basis.IDENTITY, c + Vector3(0, 0.98, 0)))
	o.tubo(m("oro"), 0.36, 0.42, 0.2, c + Vector3(0, 1.27, 0), Vector3.ZERO, 14)
	o.caja(m("oro"), Vector3(0.5, 0.05, 0.28), c + Vector3(0, 1.17, 0.34), Vector3(0.25, 0, 0))
	o.caja(m("oro"), Vector3(0.36, 0.09, 0.1), c + Vector3(0, 0.88, 0.29))
	rotulo(o, m("oro"), "OUR LEADER", 0.2, Vector3(0, 1.3, 0.56), 0.0, 1.1)
	rotulo(o, m("oro"), "(SHORTER IN PERSON)", 0.12, Vector3(0, 1.02, 0.56), 0.0, 1.1)
	for s in [-1.0, 1.0]:
		bandera(o, Vector3(s * 1.9, 0.2, -0.6), 4.6)
		for i in 5:
			var p := Vector3(s * (0.95 + (i % 3) * 0.25), 0.3, 0.7 + (i / 3) * 0.25)
			o.viga(m("verde"), p, p + Vector3(0, 0.28, 0), 0.03)
			o.caja(m("flores"), Vector3(0.12, 0.1, 0.12), p + Vector3(0, 0.32, 0), Vector3(0.3, i, 0.2))
	var n := Node3D.new()
	n.position = Vector3(0, 2.0, -1.12)
	nodo.add_child(n)
	Afiches.crear(n, "afiches", cual, 2.6, 0.4, 0.3, 2.0)
	o.caja(m("hormigon"), Vector3(2.4, 3.2, 0.2), Vector3(0, 1.9, -1.24), Vector3.ZERO, true)
