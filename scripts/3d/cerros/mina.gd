extends Node3D
## LA MINA No. 7: la cueva que recorre el cerro por dentro. La forma sale de cerro.gd (pasillos y salas);
## aquí se hacen el suelo, las paredes y el techo de roca, y lo que hay dentro. El techo solo se ve desde
## abajo: con la cámara de arriba se mira dentro como en una casa sin techo.

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const Obra = preload("res://scripts/3d/cerros/obra.gd")
const Piezas = preload("res://scripts/3d/cerros/piezas_cerro.gd")
const Cerro = preload("res://scripts/3d/cerros/cerro.gd")
const Hilos = preload("res://scripts/hilos.gd")

var cerro: RefCounted
var mundo: Node3D


# ---------------------------------------------------------------- la roca (en otro hilo)

## Punto de la cueva (s, l) y altura -> sitio en la raíz del cerro.
static func punto(c: RefCounted, p: Vector2, h: float) -> Vector3:
	return Vector3((p.x - c.boca) * c.cueva_lado, h, p.y)


static func calcular(c: RefCounted) -> Dictionary:
	var caja: Rect2 = c.cueva_caja
	var x0 := 1
	var z0 := floori(caja.position.y)
	var nx := ceili(caja.end.x) - x0
	var nz := ceili(caja.end.y) - z0
	var dist := PackedFloat32Array()
	for j in nz + 1:
		if Hilos.cerrando:
			return {}
		for i in nx + 1:
			dist.append(c.distancia_cueva(Vector2(x0 + i, z0 + j)))
	var ruido := FastNoiseLite.new()
	ruido.seed = c.semilla + 7
	ruido.frequency = 0.17
	var suelo := SurfaceTool.new()
	var techo := SurfaceTool.new()
	var pared := SurfaceTool.new()
	for s in [suelo, techo, pared]:
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var choque := PackedVector3Array()
	var gira: bool = c.cueva_lado < 0.0  # (reflejado: los triángulos cambian de sentido)
	for j in nz:
		if Hilos.cerrando:
			return {}
		for i in nx:
			var e := [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]
			var poli := []  # [punto, metros hasta la pared]
			var corte := []
			for k in 4:
				var a: Vector2i = e[k]
				var b: Vector2i = e[(k + 1) % 4]
				var da := dist[a.y * (nx + 1) + a.x]
				var db := dist[b.y * (nx + 1) + b.x]
				var pa := Vector2(x0 + a.x, z0 + a.y)
				if da < 0.0:
					poli.append([pa, -da])
				if (da < 0.0) != (db < 0.0):
					var q := pa.lerp(Vector2(x0 + b.x, z0 + b.y), da / (da - db))
					poli.append([q, 0.0])
					corte.append([q, da < 0.0])  # (true: aquí se sale de la cueva)
			if poli.size() < 3:
				continue
			for k in range(1, poli.size() - 1):
				var tri := [poli[0], poli[k], poli[k + 1]]
				if gira:
					tri = [poli[0], poli[k + 1], poli[k]]
				for v in tri:
					suelo.add_vertex(punto(c, v[0], c.piso_cueva(v[0])))
				for v in [tri[0], tri[2], tri[1]]:
					techo.add_vertex(_alto(c, ruido, v[0], v[1]))
			if corte.size() == 2:
				var a: Vector2 = corte[0][0]
				var b: Vector2 = corte[1][0]
				# El que entra primero: la pared mira siempre hacia dentro
				if corte[0][1] == gira:
					var x := a
					a = b
					b = x
				var pa := _columna(c, ruido, a)
				var pb := _columna(c, ruido, b)
				for k in pa.size() - 1:
					for v in [pa[k], pa[k + 1], pb[k + 1], pa[k], pb[k + 1], pb[k]]:
						pared.add_vertex(v)
				var a0 := punto(c, a, -1.0)
				var b0 := punto(c, b, -1.0)
				var arriba := Vector3(0, 5.5, 0)
				choque.append_array([a0, a0 + arriba, b0 + arriba, a0, b0 + arriba, b0])
	var d := {"choque": choque}
	for x in [["suelo", suelo], ["techo", techo], ["pared", pared]]:
		x[1].generate_normals()
		d[x[0]] = x[1].commit_to_arrays()
	return d


static func _alto(c: RefCounted, ruido: FastNoiseLite, p: Vector2, q: float) -> Vector3:
	var n := ruido.get_noise_2d(p.x, p.y)
	return punto(c, p, c.piso_cueva(p) + Cerro.techo_de(q) + n * 0.8 * smoothstep(0.0, 1.5, q))


## Una tira de la pared, de abajo arriba, con barriga. (Los dos vecinos calculan lo mismo: no quedan rendijas.)
static func _columna(c: RefCounted, ruido: FastNoiseLite, p: Vector2) -> Array:
	var g := Vector2(c.distancia_cueva(p + Vector2(0.2, 0)) - c.distancia_cueva(p - Vector2(0.2, 0)), c.distancia_cueva(p + Vector2(0, 0.2)) - c.distancia_cueva(p - Vector2(0, 0.2))).normalized()
	var piso: float = c.piso_cueva(p)
	var r := [punto(c, p, piso - 0.05)]
	for h in [0.5, 1.0]:
		var fuera := 0.22 + ruido.get_noise_3d(p.x * 1.6, h * 9.0, p.y * 1.6) * 0.5
		r.append(punto(c, p + g * maxf(fuera, 0.0), piso + h))
	r.append(punto(c, p, piso + 1.5))
	return r


# ---------------------------------------------------------------- montarla

func montar(p_mundo: Node3D, p_cerro: RefCounted, d: Dictionary) -> void:
	mundo = p_mundo
	cerro = p_cerro
	if not d.has("suelo"):
		return
	var roca := Atrezo.mat("hormigon", Color(0.47, 0.4, 0.33), 0.3, true)
	var tierra := Atrezo.mat("tierra", Color(0.62, 0.54, 0.46), 0.4, true)
	for k in ["suelo", "techo", "pared"]:
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d[k])
		var mi := MeshInstance3D.new()
		mi.name = k.capitalize()
		mi.mesh = m
		mi.material_override = tierra if k == "suelo" else roca
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if k != "suelo" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 260.0
		add_child(mi)
	var forma := ConcavePolygonShape3D.new()
	forma.backface_collision = true
	forma.set_faces(d["choque"])
	var cuerpo := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = forma
	cuerpo.add_child(f)
	add_child(cuerpo)
	# Lo negro de alrededor, para cuando se mira desde arriba con el cerro quitado
	var n := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2.ONE * (cerro.radio * 2.0 + 500.0)
	n.mesh = pl
	var negro := StandardMaterial3D.new()
	negro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	negro.albedo_color = Color(0.012, 0.011, 0.01)
	negro.disable_fog = true
	n.material_override = negro
	n.position.y = -1.6
	n.visible = false
	n.name = "Negro"
	add_child(n)
	Reparto.encargar(_boca)
	Reparto.encargar(_vias)
	Reparto.encargar(_salas)


func desde_arriba(si: bool) -> void:
	var n := get_node_or_null("Negro")
	if n:
		n.visible = si


func _p(c: Vector2, h := 0.0) -> Vector3:
	return punto(cerro, c, cerro.piso_cueva(c) + h)


## Giro para que +Z de una pieza mire hacia donde apunta d (en medidas de la cueva).
func _giro(d: Vector2) -> float:
	return atan2(d.x * cerro.cueva_lado, d.y)


func _marco(o: Obra, c: Vector2, d: Vector2) -> void:
	o.base = Transform3D(Basis(Vector3.UP, _giro(d)), _p(c))


func _luz(pos: Vector3, energia := 3.2, alcance := 12.0, color := Color(1.0, 0.72, 0.4)) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energia
	l.omni_range = alcance
	l.omni_attenuation = 1.2
	Atrezo.luz_cercana(l, 55.0)
	add_child(l)


static func bombilla() -> Material:
	var m := Atrezo.color(Color(1.0, 0.8, 0.5), 0.41)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.7, 0.35)
	m.emission_energy_multiplier = 3.0
	return m


func _boca() -> void:
	var o := Obra.new()
	var h := Piezas.m("hormigon")
	o.base = Transform3D(Basis(Vector3.UP, _giro(Vector2(-1, 0))), punto(cerro, Vector2.ZERO, 0.0))
	for s in [-1.0, 1.0]:
		o.caja(h, Vector3(1.9, 9.7, 2.8), Vector3(s * 3.55, 3.7, -1.0), Vector3.ZERO, true)
		o.caja(h, Vector3(0.6, 6.4, 0.5), Vector3(s * 3.0, 2.4, 0.6))
		# Muros que sujetan la zanja
		o.caja(h, Vector3(0.5, 5.0, 7.0), Vector3(s * 4.9, 1.0, 3.6), Vector3(0, s * 0.12, 0), true)
		o.caja(Piezas.m("negro"), Vector3(0.3, 0.3, 0.4), Vector3(s * 3.0, 4.4, 0.95))
		o.caja(bombilla(), Vector3(0.2, 0.06, 0.26), Vector3(s * 3.0, 4.23, 1.0))
		o.viga(Piezas.m("madera"), Vector3(s * 2.45, 0.2, 0.1), Vector3(s * 2.45, 3.7, 0.1), 0.26)
	o.caja(h, Vector3(9.0, 4.7, 2.8), Vector3(0, 6.2, -1.0))
	o.caja(h, Vector3(9.6, 0.5, 3.4), Vector3(0, 8.7, -0.9))
	o.caja(Piezas.m("madera"), Vector3(5.2, 0.3, 0.3), Vector3(0, 3.72, 0.1))
	o.caja(h, Vector3(5.3, 0.5, 3.4), Vector3(0, 0.05, -0.9))
	o.caja(Piezas.m("rojo"), Vector3(5.6, 1.7, 0.12), Vector3(0, 5.6, 0.48))
	Piezas.rotulo(o, Piezas.m("blanco"), "ШАХТА No 7", 0.8, Vector3(0, 5.9, 0.56), 0.0, 5.0)
	Piezas.rotulo(o, Piezas.m("blanco"), "CLOSED. ALSO, IT NEVER EXISTED.", 0.3, Vector3(0, 5.1, 0.56), 0.0, 5.0)
	Piezas.estrella(o, Piezas.m("rojo"), 0.8, Vector3(0, 7.5, 0.45), 0.15)
	# Las tablas que la cerraban, arrancadas
	for i in 4:
		o.caja(Piezas.m("madera"), Vector3(0.28, 2.6, 0.06), Vector3(-1.9 - i * 0.3, 1.4, 0.85 + i * 0.12), Vector3(-0.22, 0.1 * i, 0.1 * (i - 1)))
	o.terminar(self, 330.0)
	_tapar_boca()
	_luz(punto(cerro, Vector2(-1.6, 0), 4.0), 1.4, 8.0)
	_luz(punto(cerro, Vector2(-3.4, 0), 6.6), 1.6, 7.0)  # (alumbra el letrero)
	Atrezo.barril(self, punto(cerro, Vector2(-3.0, -3.4), 0.1), cerro.semilla)
	Atrezo.cajas(self, punto(cerro, Vector2(-3.2, 3.4), 0.1), cerro.semilla)


## Encima del portal falta la fila de suelo que se quitó para poder entrar: una ladera que sube del techo del
## portal hasta el monte. Usa el mismo material que el suelo, así que la roca sigue sin que se note el corte.
func _tapar_boca() -> void:
	const FILAS := 6
	const COLUMNAS := 22
	const TECHO := 8.8
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_color(Color(0, 1, 0, 0))
	st.set_custom(0, Color(0, 0, 0, 0))
	var red := []
	for i in COLUMNAS + 1:
		var l := lerpf(-5.2, 5.2, float(i) / COLUMNAS)
		var w: Vector2 = cerro.de_cueva(Vector2(2.4, l))
		var monte: float = mundo.mundo_grande.relieve.pisable(w.x, w.y)
		var fila := []
		for j in FILAS + 1:
			var u := float(j) / FILAS
			var bulto := 0.22 * sin(l * 1.9 + u * 4.0) * sin(u * PI) + 0.12 * sin(l * 4.3 - u * 7.0) * sin(u * PI)
			var x := lerpf(-0.4, 2.4, u) + bulto
			fila.append(punto(cerro, Vector2(x, l), lerpf(TECHO, maxf(monte, TECHO - 0.3), pow(u, 0.8)) + bulto))
		red.append(fila)
	for i in COLUMNAS:
		for j in FILAS:
			_cara(st, red[i][j], red[i + 1][j], red[i][j + 1], Vector3.UP)
			_cara(st, red[i + 1][j], red[i + 1][j + 1], red[i][j + 1], Vector3.UP)
	# Los costados, para que no se vea hueca de lado
	for lado in [[red[0], Vector3(0, 0, -1)], [red[COLUMNAS], Vector3(0, 0, 1)]]:
		for j in FILAS:
			var a: Vector3 = lado[0][j]
			var b: Vector3 = lado[0][j + 1]
			var a0 := Vector3(a.x, TECHO - 1.2, a.z)
			var b0 := Vector3(b.x, TECHO - 1.2, b.z)
			_cara(st, a, b, a0, lado[1])
			_cara(st, b, b0, a0, lado[1])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mundo.mundo_grande.relieve.material
	mi.visibility_range_end = 330.0
	add_child(mi)


## Un triángulo que mira hacia "fuera", vengan como vengan sus puntas.
static func _cara(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, fuera: Vector3) -> void:
	var gira := (c - a).cross(b - a).dot(fuera) < 0.0
	for v in ([a, c, b] if gira else [a, b, c]):
		st.add_vertex(v)


## Los raíles, de la boca a la sala grande, y los puntales de madera.
func _vias() -> void:
	var pts := [Vector2(-7, 0), cerro.pasillos[0][1]]
	for i in [1, 2, 5, 6, 7]:
		pts.append(cerro.pasillos[i][1])
	for v in 3:  # se redondean las esquinas
		var r := [pts[0]]
		for i in pts.size() - 1:
			r.append(pts[i].lerp(pts[i + 1], 0.25))
			r.append(pts[i].lerp(pts[i + 1], 0.75))
		r.append(pts[-1])
		pts = r
	var o := Obra.new()
	var hierro := Piezas.m("oxido")
	var madera := Piezas.m("madera")
	var lleva := 0.0
	var antes := []
	var puntal := 3.0
	var cruce: Vector2 = cerro.salas[0][0]
	var g1: Vector2 = cerro.pasillos[5][1]
	var vagoneta := cruce.lerp(g1, 0.72)
	var lampara := 0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var d := (b - a).normalized()
		var largo := a.distance_to(b)
		while lleva < largo:
			var c := a + d * lleva
			var n := Vector2(-d.y, d.x)
			var alza := 0.1 if c.x > -2.0 else 0.35 - PISO_FUERA
			o.base = Transform3D.IDENTITY
			var izq := _p(c + n * 0.5, alza)
			var der := _p(c - n * 0.5, alza)
			if not antes.is_empty():
				o.viga(hierro, antes[0], izq, 0.08)
				o.viga(hierro, antes[1], der, 0.08)
			antes = [izq, der]
			_marco(o, c, d)
			o.caja(madera, Vector3(1.5, 0.1, 0.22), Vector3(0, alza - 0.08, 0), Vector3(0, sin(c.x * 7.0) * 0.06, 0))
			puntal -= 0.8
			var q: float = -cerro.distancia_cueva(c)
			if puntal <= 0.0 and c.x > 5.0 and q < 3.4 and c.distance_to(vagoneta) > 4.5:  # (al lado de la vagoneta hay que pasar)
				puntal = 5.6
				var w := q - 0.45
				for s in [-1.0, 1.0]:
					o.viga(madera, Vector3(s * w, -0.2, 0), Vector3(s * (w - 0.12), 2.65, 0), 0.24, true)
					o.viga(madera, Vector3(s * (w - 0.1), 2.0, 0), Vector3(s * (w - 0.75), 2.62, 0), 0.14)
				o.caja(madera, Vector3(w * 2.0 + 0.5, 0.26, 0.28), Vector3(0, 2.76, 0), Vector3(0, 0, sin(c.x) * 0.03))
				lampara += 1
				if lampara % 2 == 1:
					o.viga(Piezas.m("negro"), Vector3(0.3, 2.65, 0), Vector3(0.3, 2.35, 0), 0.025)
					o.tubo(Piezas.m("verde"), 0.2, 0.05, 0.13, Vector3(0.3, 2.31, 0))  # (pantalla de lata)
					o.tubo(bombilla(), 0.05, 0.05, 0.1, Vector3(0.3, 2.22, 0), Vector3.ZERO, 8)
					_luz(o.base * Vector3(0.3, 2.0, 0))
			lleva += 0.8
		lleva -= largo
	# Dos vagonetas: una en la vía y otra volcada en el cruce
	_marco(o, vagoneta, g1 - cruce)
	_vagoneta(o, true)
	_marco(o, cruce + (cruce - g1).normalized() * 3.6, Vector2(1, 0.4))
	o.base = o.base * Transform3D(Basis(Vector3.BACK, 1.5), Vector3(0, 0.55, 0))
	_vagoneta(o, false)
	o.terminar(self, 200.0)


const PISO_FUERA := 0.3


func _vagoneta(o: Obra, carbon: bool) -> void:
	var m := Piezas.m("oxido")
	for s in [-1.0, 1.0]:
		o.caja(m, Vector3(0.07, 0.8, 1.7), Vector3(s * 0.58, 0.85, 0), Vector3(0, 0, -s * 0.16))
		o.caja(m, Vector3(1.15, 0.8, 0.07), Vector3(0, 0.85, s * 0.84))
		for t in [-1.0, 1.0]:
			o.tubo(Piezas.m("negro"), 0.2, 0.2, 0.09, Vector3(s * 0.5, 0.3, t * 0.55), Vector3(0, 0, PI * 0.5), 12)
	o.caja(m, Vector3(0.95, 0.1, 1.7), Vector3(0, 0.45, 0))
	if carbon:
		for i in 14:
			var a := i * 2.4
			o.caja(Piezas.m("negro"), Vector3.ONE * (0.26 + (i % 4) * 0.05), Vector3(cos(a) * 0.32, 1.12 + (i % 3) * 0.08, sin(a) * 0.6), Vector3(i, i * 1.7, i * 0.6))
	o.choque(Vector3(1.3, 1.2, 1.8), Vector3(0, 0.7, 0))


func _salas() -> void:
	var o := Obra.new()
	for s in cerro.salas:
		var c: Vector2 = s[0]
		var r: float = s[1]
		match s[2]:
			"cruce":
				_marco(o, c + Vector2(r * 0.55, 0), Vector2(-1, 0))
				_poste_flechas(o)
				_luz(_p(c, 3.6), 4.0, 14.0)
			"almacen":
				_luz(_p(c, 3.0), 3.4, 12.0)
				var hacia: Vector2 = (cerro.pasillos[4][0] - c).normalized()
				var n := Vector2(-hacia.y, hacia.x)
				for i in 3:
					var q := c - hacia * (r - 1.5) + n * (i - 1) * 2.4
					Atrezo.estanteria(self, _p(q), _giro(hacia), cerro.semilla + i)
				Atrezo.cajas(self, _p(c + n * (r - 1.8)), cerro.semilla + 5)
				Atrezo.barril(self, _p(c - n * (r - 1.6)), cerro.semilla + 6)
				Atrezo.barril(self, _p(c - n * (r - 1.8) + hacia), cerro.semilla + 7)
				_marco(o, c - hacia * (r - 0.7), hacia)
				_cartel(o, "STRATEGIC BEET RESERVE", "ALL 3 OF THEM", 3.2, 2.7)
			"grande":
				_sala_grande(o, c, (cerro.pasillos[7][0] - c).normalized())
			"secreto":
				_luz(_p(c, 2.6), 1.5, 7.0, Color(1.0, 0.35, 0.25))
				var hacia: Vector2 = (cerro.pasillos[8][0] - c).normalized()
				Atrezo.sofa(self, _p(c - hacia * 1.8), _giro(hacia), cerro.semilla)
				Atrezo.alfombra(self, _p(c, 0.05), _giro(hacia))
				_marco(o, c - hacia * 3.0, hacia)
				_cartel(o, "MANAGEMENT ONLY", "ВСЕ РАВНЫ, НО ТУТ ДИВАН", 2.6, 2.4)
			"santuario":
				_santuario(o, c, (cerro.pasillos[-1][0] - c).normalized())
	o.terminar(self, 200.0)


func _cartel(o: Obra, arriba: String, abajo: String, ancho: float, alto: float) -> void:
	for s in [-1.0, 1.0]:
		o.viga(Piezas.m("madera"), Vector3(s * ancho * 0.42, -0.2, -0.08), Vector3(s * ancho * 0.42, alto + 0.4, -0.08), 0.12)
	o.caja(Piezas.m("rojo"), Vector3(ancho, 0.95, 0.07), Vector3(0, alto, 0))
	Piezas.rotulo(o, Piezas.m("blanco"), arriba, 0.3, Vector3(0, alto + 0.17, 0.05), 0.0, ancho * 0.9)
	Piezas.rotulo(o, Piezas.m("oro"), abajo, 0.19, Vector3(0, alto - 0.24, 0.05), 0.0, ancho * 0.9)


func _poste_flechas(o: Obra) -> void:
	o.viga(Piezas.m("madera"), Vector3(0, -0.2, 0), Vector3(0, 2.6, 0), 0.16, true)
	var t := ["COAL →", "← MORE COAL", "SUNLIGHT (OBSOLETE)"]
	for i in 3:
		o.caja(Piezas.m("blanco"), Vector3(1.7, 0.4, 0.07), Vector3([0.3, -0.3, 0.0][i], 2.4 - i * 0.5, 0.12), Vector3(0, 0, [0.05, -0.04, 0.02][i]))
		Piezas.rotulo(o, Piezas.m("negro"), t[i], 0.19, Vector3([0.3, -0.3, 0.0][i], 2.4 - i * 0.5, 0.17), 0.0, 1.5)


## La sala grande: el comité se seguía reuniendo aquí abajo.
func _sala_grande(o: Obra, c: Vector2, hacia: Vector2) -> void:
	_marco(o, c - hacia * 3.0, hacia)
	o.caja(Piezas.m("hormigon"), Vector3(9.0, 0.5, 4.6), Vector3(0, 0.0, -1.6))
	o.caja(Piezas.m("bandera"), Vector3(6.4, 0.78, 1.1), Vector3(0, 0.64, -0.8), Vector3.ZERO, true)
	o.caja(Piezas.m("madera"), Vector3(6.6, 0.06, 1.3), Vector3(0, 1.05, -0.8))
	for i in 5:
		var x := -2.5 + i * 1.25
		o.caja(Piezas.m("madera"), Vector3(0.5, 0.06, 0.5), Vector3(x, 0.72, -2.0))
		o.caja(Piezas.m("madera"), Vector3(0.5, 0.75, 0.06), Vector3(x, 1.1, -2.25), Vector3(0.1, 0, 0))
		for q in [-0.2, 0.2]:
			o.caja(Piezas.m("madera"), Vector3(0.06, 0.5, 0.5), Vector3(x + q, 0.47, -2.0))
		o.tubo(Piezas.m("vidrio"), 0.05, 0.05, 0.16, Vector3(x + 0.2, 1.15, -0.7), Vector3.ZERO, 8)
		o.caja(Piezas.m("blanco"), Vector3(0.22, 0.015, 0.3), Vector3(x - 0.1, 1.09, -0.75), Vector3(0, i * 0.4, 0))
	for s in [-1.0, 1.0]:
		o.viga(Piezas.m("madera"), Vector3(s * 3.9, 0, -3.4), Vector3(s * 3.9, 5.1, -3.4), 0.2, true)
		Piezas.bandera(o, Vector3(s * 4.3, 0.1, -0.4), 3.4)
	o.caja(Piezas.m("bandera"), Vector3(7.8, 1.5, 0.05), Vector3(0, 4.3, -3.35))
	Piezas.rotulo(o, Piezas.m("oro"), "THERE IS NO MINE No. 7", 0.55, Vector3(0, 4.52, -3.29), 0.0, 7.2)
	Piezas.rotulo(o, Piezas.m("blanco"), "ШАХТЫ НЕТ. РАБОТАЙ.", 0.3, Vector3(0, 3.88, -3.29), 0.0, 6.0)
	Piezas.estrella(o, Piezas.m("rojo"), 0.75, Vector3(0, 2.7, -3.35), 0.1)
	# Bancos para el público (obligatorio)
	for i in 6:
		var b := Vector3(-2.0 + (i % 2) * 4.0, 0.42, 2.6 + (i / 2) * 1.6)
		o.caja(Piezas.m("madera"), Vector3(2.6, 0.08, 0.4), b, Vector3(0, sin(i * 5.0) * 0.1, 0))
		for s in [-1.0, 1.0]:
			o.caja(Piezas.m("madera"), Vector3(0.08, 0.45, 0.36), b + Vector3(s * 1.1, -0.22, 0))
	var n := Vector2(-hacia.y, hacia.x)
	_luz(_p(c - hacia * 2.0, 4.6), 5.0, 16.0)
	_luz(_p(c + hacia * 5.0 + n * 4.0, 3.6), 3.4, 13.0)
	_luz(_p(c + hacia * 5.0 - n * 4.0, 3.6), 3.4, 13.0)
	Atrezo.cajas(self, _p(c + n * 8.6), cerro.semilla + 9)
	Atrezo.barril(self, _p(c + n * 8.4 + hacia * 2.0), cerro.semilla + 10)


## Al fondo de los cerros más grandes: la Patata Eterna.
func _santuario(o: Obra, c: Vector2, hacia: Vector2) -> void:
	_marco(o, c - hacia * 1.6, hacia)
	for i in 3:
		o.tubo(Piezas.m("hormigon"), 2.4 - i * 0.6, 2.4 - i * 0.6, 0.35, Vector3(0, 0.1 + i * 0.35, 0), Vector3.ZERO, 20, i == 2)
	var e := SphereMesh.new()
	e.radius = 0.5
	e.height = 1.0
	o.malla(Piezas.m("oro"), e, Transform3D(Basis.from_euler(Vector3(0.2, 0.4, 0.5)) * Basis.from_scale(Vector3(1.5, 0.95, 1.0)), Vector3(0, 1.5, 0)))
	for x in [[0.55, 0.25, 0.2], [-0.4, 0.3, 0.15], [0.1, 0.35, 0.3]]:
		o.malla(Piezas.m("oro"), e, Transform3D(Basis.from_scale(Vector3.ONE * 0.42), Vector3(x[0], 1.5 + x[1], x[2])))
	for i in 12:
		var a := i * TAU / 12.0
		var p := Vector3(cos(a) * 2.05, 0.28, sin(a) * 2.05)
		o.tubo(Piezas.m("blanco"), 0.05, 0.05, 0.2 + (i % 3) * 0.06, p + Vector3(0, 0.1, 0), Vector3.ZERO, 6)
		o.caja(bombilla(), Vector3(0.03, 0.07, 0.03), p + Vector3(0, 0.27 + (i % 3) * 0.03, 0))
	o.base = o.base * Transform3D(Basis.IDENTITY, Vector3(0, 0, -3.0))
	_cartel(o, "THE ETERNAL POTATO", "ВЕЧНАЯ КАРТОШКА · DO NOT PEEL", 3.6, 2.9)
	_luz(_p(c, 2.6), 2.4, 10.0, Color(1.0, 0.78, 0.35))


# ---------------------------------------------------------------- qué se encuentra

static func poner_objetos(m: Node3D, c: RefCounted) -> void:
	var por_sala := {
		"cruce": [["l", 2], ["b", 2]],
		"almacen": [["c", 12], ["h", 6], ["n", 1], ["e", 2], ["g", 3]],
		"grande": [["a", 2], ["f", 1], ["v", 2]],
		"secreto": [["k", 1], ["f", 2], ["y", 1], ["l", 3]],
		"santuario": [["g", 8], ["z", 1], ["r", 1]],
	}
	for s in c.salas:
		var l: Array = por_sala[s[2]]
		for i in l.size():
			var a := i * TAU / l.size() + 0.6
			var q: Vector2 = s[0] + Vector2(cos(a), sin(a)) * minf(s[1] - 1.4, 6.5) * 0.62
			var w: Vector2 = c.de_cueva(q)
			m._crear_objeto(l[i][0], Vector3(w.x, c.piso_cueva(q) + 0.05, w.y), l[i][1])
