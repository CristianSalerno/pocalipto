extends RefCounted
## Las formas de los escombros (ladrillos, terrones, tablas astilladas, chapas), hechas una vez al cargar.
## Todas usan los materiales de las casas, así que no hay ninguno nuevo.

const Malla = preload("res://scripts/3d/casas/malla_casa.gd")

## material de la pared -> trozos chicos (nombre, cuánto toca) y grandes
const DE := {
	"ladrillo": {"chicos": [["ladrillo", 0.45], ["medio", 0.35], ["yeso", 0.2]], "grandes": ["muro_a", "muro_b", "muro_c"], "polvo": Color(0.63, 0.575, 0.52)},
	"hormigon": {"chicos": [["terron", 0.6], ["cascajo", 0.4]], "grandes": ["losa_a", "losa_b", "losa_c"], "polvo": Color(0.66, 0.64, 0.6)},
	"madera": {"chicos": [["astilla", 0.6], ["tabla", 0.4]], "grandes": ["tablas_a", "tablas_b", "viga"], "polvo": Color(0.56, 0.49, 0.4)},
	"tronco": {"chicos": [["astilla", 0.7], ["tabla", 0.3]], "grandes": ["tronco_a", "tronco_b", "viga"], "polvo": Color(0.5, 0.43, 0.35)},
	"chapa": {"chicos": [["chapita", 0.7], ["astilla", 0.3]], "grandes": ["chapa_a", "chapa_b"], "polvo": Color(0.5, 0.46, 0.42)},
}

static var _hechas := {}  # nombre -> [malla, tamaño]


static func malla(nombre: String) -> ArrayMesh:
	return _dame(nombre)[0]


static func tam(nombre: String) -> Vector3:
	return _dame(nombre)[1]


static func _dame(nombre: String) -> Array:
	if not _hechas.has(nombre):
		var azar := RandomNumberGenerator.new()
		azar.seed = hash(nombre)
		var m := Malla.new()
		_hacer(m, nombre, azar)
		var x: ArrayMesh = m.hacer()
		_hechas[nombre] = [x, x.get_aabb().size]
	return _hechas[nombre]


static func _hacer(m: RefCounted, nombre: String, azar: RandomNumberGenerator) -> void:
	match nombre:
		"ladrillo":
			m.caja("ladrillo", Vector3.ZERO, Vector3(0.24, 0.07, 0.115), Color(0.95, 0.86, 0.8))
		"medio":
			_piedra(m, "ladrillo", Vector3(0.075, 0.04, 0.06), Color(0.9, 0.78, 0.7), 1, azar)
		"yeso":
			_piedra(m, "yeso", Vector3(0.085, 0.025, 0.07), Color(0.85, 0.82, 0.76), 1, azar)
		"terron":
			_piedra(m, "hormigon", Vector3(0.11, 0.075, 0.09), Color(0.95, 0.93, 0.88), 2, azar)
		"cascajo":
			_piedra(m, "hormigon", Vector3(0.05, 0.035, 0.045), Color(0.85, 0.83, 0.78), 1, azar)
		"astilla":
			_tabla(m, "madera", Vector3(0.035, 0.022, 0.34), Color(0.95, 0.82, 0.62), Transform3D.IDENTITY, azar)
		"tabla":
			_tabla(m, "madera", Vector3(0.12, 0.025, 0.62), Color(0.72, 0.6, 0.46), Transform3D.IDENTITY, azar)
		"chapita":
			_chapa(m, 0.26, 0.2, azar)
		"muro_a", "muro_b", "muro_c":
			_muro(m, 3 + azar.randi() % 2, 4 + azar.randi() % 3, azar)
		"losa_a", "losa_b", "losa_c":
			_piedra(m, "hormigon", Vector3(azar.randf_range(0.3, 0.5), 0.1, azar.randf_range(0.26, 0.4)), Color(0.95, 0.93, 0.88), 3, azar)
			for i in 4:  # hierros que asoman
				var g := Basis(Vector3.UP, azar.randf_range(-0.25, 0.25)) * Basis(Vector3.BACK, azar.randf_range(-0.3, 0.3))
				m.caja("oxido", Vector3(0.36, 0.0, -0.2 + i * 0.13), Vector3(azar.randf_range(0.35, 0.7), 0.014, 0.014), Color(0.7, 0.55, 0.45), false, g)
		"tablas_a", "tablas_b":
			for i in 4 + azar.randi() % 2:
				var t := Transform3D(Basis(Vector3.UP, azar.randf_range(-0.05, 0.05)), Vector3(-0.3 + i * 0.145, 0.0, azar.randf_range(-0.15, 0.15)))
				_tabla(m, "madera", Vector3(0.135, 0.028, azar.randf_range(0.7, 1.25)), Color(0.7, 0.58, 0.44) * azar.randf_range(0.8, 1.1), t, azar)
			_tabla(m, "madera", Vector3(0.07, 0.05, 0.72), Color(0.8, 0.68, 0.5), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, -0.04, 0.1)), azar)
		"viga":
			_tabla(m, "madera", Vector3(0.14, 0.14, 1.9), Color(0.6, 0.48, 0.36), Transform3D.IDENTITY, azar)
		"tronco_a", "tronco_b":
			_rollo(m, 0.12, azar.randf_range(0.9, 1.5), azar)
		"chapa_a", "chapa_b":
			_chapa(m, azar.randf_range(0.8, 1.2), azar.randf_range(0.6, 0.8), azar)


## Piedra irregular: un cubo partido en cuadritos, con cada punta movida.
static func _piedra(m: RefCounted, material: String, medio: Vector3, color: Color, partes: int, azar: RandomNumberGenerator) -> void:
	var mueve := {}
	var punto := func(q: Vector3) -> Vector3:
		if not mueve.has(q):
			var u := q.normalized() * 1.12
			var p := q.lerp(u, 0.45) * azar.randf_range(0.76, 1.14)
			mueve[q] = p * medio
		return mueve[q]
	for eje in 3:
		var a := (eje + 1) % 3
		var b := (eje + 2) % 3
		for s: float in [-1.0, 1.0]:
			for i in partes:
				for j in partes:
					var pts: Array[Vector3] = []
					for c in [[0, 0], [1, 0], [1, 1], [0, 1]]:
						var q := Vector3.ZERO
						q[eje] = s
						q[a] = snappedf(-1.0 + 2.0 * (i + c[0]) / partes, 0.001)
						q[b] = snappedf(-1.0 + 2.0 * (j + c[1]) / partes, 0.001)
						pts.append(punto.call(q))
					for t in [[pts[0], pts[1], pts[2]], [pts[0], pts[2], pts[3]]]:
						var n: Vector3 = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
						if n.dot((t[0] + t[1] + t[2])) < 0.0:
							n = -n
						m.plana(material, t, n, [color * azar.randf_range(0.82, 1.08)])


## Tabla con las dos puntas rotas en pico.
static func _tabla(m: RefCounted, material: String, t: Vector3, color: Color, en: Transform3D, azar: RandomNumberGenerator) -> void:
	color.a = 1.0
	var claro := Color(minf(color.r * 1.35, 1.0), minf(color.g * 1.3, 1.0), minf(color.b * 1.15, 1.0))
	m.caja(material, en.origin, t, color, false, en.basis)
	var picos := maxi(1, roundi(t.x / 0.035))
	for lado: float in [-1.0, 1.0]:
		for i in picos:
			var x0 := -t.x / 2.0 + t.x * i / picos
			var x1 := -t.x / 2.0 + t.x * (i + 1) / picos
			var z := lado * t.z / 2.0
			var punta := Vector3((x0 + x1) / 2.0 + azar.randf_range(-0.01, 0.01), azar.randf_range(-0.3, 0.3) * t.y, z + lado * azar.randf_range(0.03, 0.05 + t.x * 1.2))
			var h := t.y / 2.0
			for c in [[Vector3(x0, h, z), Vector3(x1, h, z), Vector3.UP], [Vector3(x0, -h, z), Vector3(x1, -h, z), Vector3.DOWN],
					[Vector3(x0, -h, z), Vector3(x0, h, z), Vector3.LEFT], [Vector3(x1, -h, z), Vector3(x1, h, z), Vector3.RIGHT]]:
				var n: Vector3 = (c[1] - c[0]).cross(punta - c[0]).normalized()
				if n.dot(c[2]) < 0.0:
					n = -n
				m.plana(material, [en * c[0], en * c[1], en * punta], en.basis * n, [claro])


## Trozo de pared: hiladas de ladrillos trabados, con el borde comido y algo de revoque.
static func _muro(m: RefCounted, filas: int, largo: int, azar: RandomNumberGenerator) -> void:
	for f in filas:
		var falta := azar.randi() % 2
		var corre := 0.125 if f % 2 == 1 else 0.0
		for i in range(azar.randi() % 2, largo - falta):
			for capa in 2:
				if azar.randf() < 0.1:
					continue
				m.caja("ladrillo", Vector3((i - largo / 2.0) * 0.25 + corre, (f - filas / 2.0) * 0.08, -0.06 + capa * 0.12),
					Vector3(0.238, 0.07, 0.114), Color(0.95, 0.86, 0.8) * azar.randf_range(0.85, 1.05), false,
					Basis(Vector3.UP, azar.randf_range(-0.03, 0.03)))
	m.caja("yeso", Vector3(-0.05, 0, 0), Vector3(largo * 0.25 - 0.32, filas * 0.08 - 0.05, 0.2), Color(0.62, 0.58, 0.53))


static func _rollo(m: RefCounted, r: float, largo: float, azar: RandomNumberGenerator) -> void:
	var n := 9
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var pa := Vector3(cos(a) * r, sin(a) * r, 0)
		var pb := Vector3(cos(b) * r, sin(b) * r, 0)
		var za := Vector3(0, 0, largo / 2.0 + sin(a * 2.0) * 0.08)
		var zb := Vector3(0, 0, largo / 2.0 + sin(b * 2.0) * 0.08)
		m.plana("tronco", [pa - za, pb - zb, pb + zb, pa + za], ((pa + pb) / 2.0).normalized(), [Color(0.72, 0.62, 0.5)])
		for s: float in [-1.0, 1.0]:
			var centro := Vector3(0, 0, s * (largo / 2.0 + azar.randf_range(-0.04, 0.1)))
			var norma := (pa + za * s - centro).cross(pb + zb * s - centro).normalized()
			m.plana("madera", [centro, pa + za * s, pb + zb * s], norma * signf(norma.z * s), [Color(1.0, 0.86, 0.64)])


## Chapa ondulada y retorcida (se ve por los dos lados).
static func _chapa(m: RefCounted, ancho: float, alto: float, azar: RandomNumberGenerator) -> void:
	var nx := 8
	var ny := 3
	var tuerce := azar.randf_range(0.5, 1.1)
	var dobla := azar.randf_range(-0.9, 0.9)
	var p := func(i: int, j: int) -> Vector3:
		var u := float(i) / nx - 0.5
		var v := float(j) / ny - 0.5
		return Vector3(u * ancho, 0.02 * (1 if i % 2 else -1) + u * v * tuerce * ancho * 0.7 + v * v * dobla * alto, v * alto + 0.03 * sin(i * 2.1))
	for i in nx:
		for j in ny:
			var q := [p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j + 1)]
			var n: Vector3 = (q[1] - q[0]).cross(q[2] - q[0]).normalized()
			if n.y < 0.0:
				n = -n
			var col := Color(0.8, 0.72, 0.66) * (1.0 if (i + j) % 3 else 0.8)
			m.plana("chapa_techo", q, n, [col])
			m.plana("chapa_techo", [q[0] - n * 0.004, q[1] - n * 0.004, q[2] - n * 0.004, q[3] - n * 0.004], -n, [col * 0.8])
