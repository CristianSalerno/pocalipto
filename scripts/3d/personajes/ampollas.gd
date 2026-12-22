class_name Ampollas
extends RefCounted
## Racimos de ampollas que brillan, reventando la piel de los infectados radiactivos.
## Cada infectado tiene solo dos: un racimo grande (joroba, cráneo, hombro o costado) y uno chico en otra parte.
## Por cada cuerpo se busca una sola vez dónde está la piel; las mallas y el material se comparten.
##   Ampollas.poner(rig, capa)     # rig de PersonajeBarato o PersonajeDetalle

## articulación, hacia cuál, fracción del camino (sin otra articulación: metros hacia arriba), hacia dónde sale (+Z = espalda),
## ancho del racimo, cuánto sobresale, cuántas bolitas, radio de la más grande
const LUGARES := {
	"joroba": ["Pecho", "Cabeza", 0.42, Vector3(0.25, 0.35, 1.0), 0.140, 0.120, 230, 0.030],
	"craneo": ["Cabeza", "", 0.15, Vector3(0.55, 0.9, 0.25), 0.075, 0.070, 160, 0.018],
	"hombro": ["HombroDer", "CodoDer", 0.08, Vector3(0.75, 0.8, 0.25), 0.095, 0.085, 180, 0.024],
	"costado": ["Tronco", "Pecho", 0.45, Vector3(-0.85, 0.1, -0.65), 0.105, 0.090, 190, 0.026],
	"nuca": ["Cabeza", "", 0.0, Vector3(-0.35, 0.0, 1.0), 0.027, 0.018, 22, 0.013],
	"mejilla": ["Cabeza", "", 0.05, Vector3(-0.9, 0.0, -0.45), 0.022, 0.014, 20, 0.011],
	"antebrazo": ["CodoDer", "", -0.13, Vector3(0.9, 0.2, 0.4), 0.028, 0.020, 22, 0.014],
	"muslo": ["MusloIzq", "RodillaIzq", 0.45, Vector3(-0.8, 0.0, -0.6), 0.034, 0.026, 22, 0.017],
	"panza": ["Tronco", "Pecho", 0.25, Vector3(0.45, 0.0, -1.0), 0.034, 0.026, 22, 0.017],
}
## Las combinaciones posibles: el racimo grande y el chico.
const PAREJAS := [
	["joroba", "antebrazo"], ["craneo", "panza"], ["costado", "nuca"], ["craneo", "muslo"],
	["joroba", "mejilla"], ["craneo", "antebrazo"], ["hombro", "muslo"], ["craneo", "panza"],
]
const BRAZO_ENORME := Vector3(1.6, 1.15, 1.6)   # el derecho va agrandado: las ampollas no tienen que estirarse con él

static var _mallas := {}      # cuerpo|cara -> {lugar: malla}
static var _material: ShaderMaterial


## pareja: cuál de PAREJAS; si no se dice, sale de la semilla del infectado (igual en todos los ordenadores).
static func poner(rig: Dictionary, capa := 1, pareja := -1) -> void:
	var p = rig["personaje"]
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://scripts/3d/personajes/ampollas.gdshader")
	if pareja < 0:
		pareja = int(round(float(p.receta.get("zombi", {}).get("semilla", 0.0)) * 1000.0))
	var mallas := de_cuerpo(p.cuerpo, String(p.receta.get("cara", "")))
	for i in PAREJAS.size():   # que no lo tape la mochila ni el sombrero
		var grande: String = PAREJAS[pareja % PAREJAS.size()][0]
		if not ((grande == "joroba" and p.receta.get("espalda", "") != "") or (grande == "craneo" and p.receta.get("sombrero", "") != "")):
			break
		pareja += 1
	for lugar in PAREJAS[pareja % PAREJAS.size()]:
		var m := MeshInstance3D.new()
		m.mesh = mallas[lugar]
		m.material_override = _material
		m.layers = capa
		m.visibility_range_end = 60.0
		rig[ArmazonPersonaje.CLAVES[LUGARES[lugar][0]]].add_child(m)


## Las del cuerpo son iguales con cualquier cara; las de la cabeza dependen de la cara.
static func de_cuerpo(c: CuerpoPersonaje, cara: String) -> Dictionary:
	return _lista(c, "").merged(_lista(c, cara))


static func _lista(c: CuerpoPersonaje, cara: String) -> Dictionary:
	var clave := c.nombre + "|" + cara
	if not _mallas.has(clave):
		var lista := {}
		var col: PackedColorArray = c.arreglos[Mesh.ARRAY_COLOR]
		var piel := PackedVector3Array()
		var sin_brazos := PackedVector3Array()   # los brazos cuelgan pegados a las piernas: que no se confundan
		if cara == "":
			piel = c.arreglos[Mesh.ARRAY_VERTEX]
			for i in piel.size():
				if col[i].r < 0.3:
					sin_brazos.append(piel[i])
		else:
			piel = c.cabeza.vertices(0, cara)
		for lugar in LUGARES:
			var l: Array = LUGARES[lugar]
			if (l[0] == "Cabeza") != (cara != ""):
				continue
			var desde: Vector3 = c.art[l[0]]
			if l[1] != "":
				desde = desde.lerp(c.art[l[1]], l[2])
			else:
				desde.y += l[2]
			var en_brazo: bool = l[0].ends_with("Der")
			lista[lugar] = _racimo(piel if cara != "" or en_brazo else sin_brazos, desde, l, c.art[l[0]], en_brazo, hash(clave + lugar))
		_mallas[clave] = lista
	return _mallas[clave]


## Un montón de bolitas apretadas: más altas y gordas en el medio, chiquitas en el borde, siguiendo la forma de la piel.
static func _racimo(v: PackedVector3Array, desde: Vector3, l: Array, origen: Vector3, en_brazo: bool, semilla: int) -> ArrayMesh:
	var hacia: Vector3 = l[3].normalized()
	var ancho: float = l[4]
	var alto: float = l[5]
	var grande: float = l[7]
	var centro := desde
	var mejor := -1.0
	for p in v:
		var d := p - desde
		var t := d.dot(hacia)
		if t > mejor and t < 0.45 and (d - hacia * t).length_squared() < 0.0012:
			mejor = t
			centro = p
	# La piel de alrededor, vista de frente al racimo: x, y = lugar en el plano; z = qué tan afuera está
	var eje_x := hacia.cross(Vector3.UP if absf(hacia.y) < 0.9 else Vector3.RIGHT).normalized()
	var eje_y := hacia.cross(eje_x)
	var cerca := PackedVector3Array()
	for p in v:
		var d := p - centro
		if d.length_squared() < ancho * ancho * 2.2 and d.dot(hacia) > -ancho * 0.8:
			cerca.append(Vector3(d.dot(eje_x), d.dot(eje_y), d.dot(hacia)))
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	var puestas: Array[Vector4] = []
	# Las bolitas cubren una media naranja en espiral (la del girasol): parejas y pegadas, sin huecos
	var cuantas: int = l[6]
	var suelto := (ancho * ancho * 0.25) if ancho < 0.06 else 0.0006
	for n in cuantas:
		var baja := (n + 0.5) / cuantas   # 0 = la punta, 1 = el borde
		var angulo := n * 2.39996 + rng.randf_range(-0.25, 0.25)
		var borde := sqrt(1.0 - (1.0 - baja) * (1.0 - baja)) * rng.randf_range(0.93, 1.05)
		var x := cos(angulo) * borde * ancho * (0.88 + 0.12 * sin(angulo * 3.0 + semilla % 7))   # (que no sea un círculo perfecto)
		var y := sin(angulo) * borde * ancho
		var piel := 0.0
		var total := 0.0001
		for q in cerca:
			var peso := exp(-((q.x - x) * (q.x - x) + (q.y - y) * (q.y - y)) / suelto)
			piel += q.z * peso
			total += peso
		piel /= total
		# unas pocas gordas y muchas chicas; las del borde, más chicas
		var radio := grande * (rng.randf_range(0.85, 1.0) if rng.randf() < 0.22 else rng.randf_range(0.55, 0.78)) * lerpf(1.0, 0.8, baja)
		var p := centro + eje_x * x + eje_y * y + hacia * (piel + alto * (1.0 - baja) * rng.randf_range(0.9, 1.08))
		puestas.append(Vector4(p.x, p.y, p.z, radio))
	var bola := SphereMesh.new()
	bola.radius = 1.0
	bola.height = 2.0
	bola.radial_segments = 9
	bola.rings = 5
	var a := bola.get_mesh_arrays()
	var puntos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normales := PackedVector3Array()
	var colores := PackedColorArray()
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	# el relleno de carne de abajo, para que no se vea hueco entre las bolitas
	if alto > 0.05:
		for n in 60:   # y el relleno, también cubierto de bolitas: donde la piel hace escalón se llega a ver
			var fuera := 1.0 - 1.1 * (n + 0.5) / 60.0
			var ancho_ahi := sqrt(maxf(1.0 - fuera * fuera, 0.0))
			var d := (hacia * fuera + (eje_x * cos(n * 2.39996) + eje_y * sin(n * 2.39996)) * ancho_ahi) * alto * 0.72
			puestas.append(Vector4(centro.x + d.x, centro.y + d.y, centro.z + d.z, grande * rng.randf_range(0.6, 0.85)))
		puestas.push_front(Vector4(centro.x, centro.y, centro.z, alto * 0.72))
	for n in puestas.size():
		var q := puestas[n]
		var carne := 1.0 if n == 0 and alto > 0.05 else 0.0
		var escala := Vector3.ONE * q.w
		if en_brazo:
			escala = escala * 1.3 / BRAZO_ENORME
		var base := vertices.size()
		vertices.append_array(Transform3D(Basis.from_scale(escala), Vector3(q.x, q.y, q.z) - origen) * puntos)
		normales.append_array(a[Mesh.ARRAY_NORMAL])
		# rojo: cuánto brilla; verde: qué tan amarilla; azul: carne
		var color := Color(rng.randf() * rng.randf_range(0.5, 1.0), rng.randf(), carne)
		for i in puntos.size():
			colores.append(color)
		for i in a[Mesh.ARRAY_INDEX]:
			indices.append(base + i)
	var salida := []
	salida.resize(Mesh.ARRAY_MAX)
	salida[Mesh.ARRAY_VERTEX] = vertices
	salida[Mesh.ARRAY_NORMAL] = normales
	salida[Mesh.ARRAY_COLOR] = colores
	salida[Mesh.ARRAY_INDEX] = indices
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, salida)
	return malla
