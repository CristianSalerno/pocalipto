class_name Brotes
extends RefCounted
## Lo que le sale del cuerpo a los infectados radiactivos. No es algo apoyado encima: se toma la piel de ese lugar,
## se la divide más fina y se la estira hacia afuera. Hay tres tipos (TIPOS), cada infectado tiene uno grande y uno chico.
## Las mallas se hacen una vez por cuerpo y se comparten, igual que los materiales.
##   Brotes.poner(rig, "tumor")     # rig de PersonajeBarato o PersonajeDetalle

const TIPOS := ["tumor", "herida", "hongos"]
## articulación, hacia cuál, fracción del camino (sin otra: metros hacia arriba), hacia dónde sale (+Z = espalda), radio, alto
const LUGARES := {
	"joroba": ["Pecho", "Cabeza", 0.42, Vector3(0.25, 0.35, 1.0), 0.165, 0.125],
	"craneo": ["Cabeza", "", 0.15, Vector3(0.55, 0.9, 0.25), 0.095, 0.070],
	"hombro": ["HombroDer", "CodoDer", 0.08, Vector3(0.75, 0.8, 0.25), 0.120, 0.085],
	"costado": ["Tronco", "Pecho", 0.45, Vector3(-0.85, 0.1, -0.65), 0.130, 0.095],
	"nuca": ["Cabeza", "", 0.0, Vector3(-0.35, 0.0, 1.0), 0.046, 0.026],
	"mejilla": ["Cabeza", "", 0.05, Vector3(-0.9, 0.0, -0.45), 0.040, 0.020],
	"antebrazo": ["CodoDer", "", -0.13, Vector3(0.9, 0.2, 0.4), 0.055, 0.026],
	"muslo": ["MusloIzq", "RodillaIzq", 0.45, Vector3(-0.8, 0.0, -0.6), 0.070, 0.050],
	"panza": ["Tronco", "Pecho", 0.25, Vector3(0.45, 0.0, -1.0), 0.070, 0.050],
}
## Las combinaciones posibles: el grande y el chico.
const PAREJAS := [
	["joroba", "antebrazo"], ["craneo", "panza"], ["costado", "nuca"], ["craneo", "muslo"],
	["joroba", "muslo"], ["craneo", "antebrazo"], ["hombro", "muslo"], ["craneo", "panza"],
]
const BRAZO_ENORME := Vector3(1.6, 1.15, 1.6)   # el derecho va agrandado: que el brote no se estire con él

static var _mallas := {}      # cuerpo|cara|tipo -> {lugar: malla}
static var _material: ShaderMaterial
static var _vapor: ShaderMaterial
static var _malla_vapor: ArrayMesh
static var _parar := false
static var _tareas := {}   # las que se están calculando en otro hilo: clave -> [tarea, {lugar: [arreglos, centro]}]


## pareja: cuál de PAREJAS; si no se dice, sale de la semilla del infectado (igual en todos los ordenadores).
static func poner(rig: Dictionary, tipo: String, capa := 1, pareja := -1) -> void:
	var p = rig["personaje"]
	_materiales()
	if pareja < 0:
		pareja = int(round(float(p.receta.get("zombi", {}).get("semilla", 0.0)) * 1000.0))
	var mallas := de_cuerpo(p.cuerpo, String(p.receta.get("cara", "")).get_slice("~", 0), tipo)
	for i in PAREJAS.size():   # que no lo tape la mochila ni el sombrero
		var grande: String = PAREJAS[pareja % PAREJAS.size()][0]
		if not ((grande == "joroba" and p.receta.get("espalda", "") != "") or (grande == "craneo" and p.receta.get("sombrero", "") != "")):
			break
		pareja += 1
	var piel := Color(p.receta.get("piel", PersonajeDetalle.PIEL_BASE)).srgb_to_linear()
	for lugar in PAREJAS[pareja % PAREJAS.size()]:
		var hueso: Node3D = rig[ArmazonPersonaje.CLAVES[LUGARES[lugar][0]]]
		var m := MeshInstance3D.new()
		m.mesh = mallas[lugar]
		m.material_override = _material
		m.set_instance_shader_parameter("piel", Vector3(piel.r, piel.g, piel.b))
		m.set_meta("lugar", lugar)
		m.layers = capa
		m.visibility_range_end = 60.0
		hueso.add_child(m)
		if tipo == "herida":
			var humo := MeshInstance3D.new()
			humo.mesh = _malla_vapor
			humo.material_override = _vapor
			humo.position = m.mesh.get_meta("centro")
			humo.scale = Vector3.ONE * (LUGARES[lugar][4] / 0.13)
			humo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			humo.custom_aabb = AABB(Vector3(-0.6, -0.6, -0.6), Vector3(1.2, 1.6, 1.2))
			humo.layers = capa
			humo.visibility_range_end = 35.0
			hueso.add_child(humo)


static func _materiales() -> void:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://scripts/3d/personajes/brotes.gdshader")
		_vapor = ShaderMaterial.new()
		_vapor.shader = preload("res://scripts/3d/personajes/brotes_vapor.gdshader")
		_malla_vapor = _hacer_vapor()


## Qué le toca a este infectado: casi siempre la herida con vapor. Sale de su semilla: es igual en todos los ordenadores.
static func tipo_de(rig: Dictionary) -> String:
	var n := int(round(float(rig["personaje"].receta.get("zombi", {}).get("semilla", 0.0)) * 7919.0)) % 10
	return "tumor" if n == 0 else ("hongos" if n == 1 else "herida")


## Empieza a calcularlos en otro hilo (al cargar la partida, para que no se hagan en mitad del juego).
static func pedir(c: CuerpoPersonaje, cara: String) -> void:
	for tipo in TIPOS:
		for k in ["", cara]:
			var clave := _clave(c, k, tipo)
			if not _mallas.has(clave) and not _tareas.has(clave):
				var datos := {}
				_tareas[clave] = [WorkerThreadPool.add_task(_calcular.bind(c, k, tipo, datos), false, "brotes"), datos]


## Sube a la tarjeta gráfica los que ya estén calculados, hasta "tope" ms. Devuelve true cuando no queda ninguno.
static func subidos(tope: int) -> bool:
	var t0 := Time.get_ticks_msec()
	for clave in _tareas.keys():
		if Time.get_ticks_msec() - t0 >= tope:
			return false
		if WorkerThreadPool.is_task_completed(_tareas[clave][0]):
			_terminar(clave)
	return _tareas.is_empty()


## Al salir de la partida: lo que quede a medias se deja (si no, el juego se cerraba con esos hilos trabajando y se caía).
static func soltar() -> void:
	_parar = true
	for clave in _tareas:
		WorkerThreadPool.wait_for_task_completion(_tareas[clave][0])
	_tareas.clear()
	_parar = false


static func _terminar(clave: String) -> void:
	WorkerThreadPool.wait_for_task_completion(_tareas[clave][0])
	_a_mallas(clave, _tareas[clave][1])
	_tareas.erase(clave)


static func _clave(c: CuerpoPersonaje, cara: String, tipo: String) -> String:
	return c.nombre + "|" + cara + "|" + tipo


## Las del cuerpo son iguales con cualquier cara; las de la cabeza dependen de la cara.
static func de_cuerpo(c: CuerpoPersonaje, cara: String, tipo: String) -> Dictionary:
	return _lista(c, "", tipo).merged(_lista(c, cara, tipo))


static func _lista(c: CuerpoPersonaje, cara: String, tipo: String) -> Dictionary:
	var clave := _clave(c, cara, tipo)
	if _tareas.has(clave):
		_terminar(clave)
	elif not _mallas.has(clave):
		var datos := {}
		_calcular(c, cara, tipo, datos)
		_a_mallas(clave, datos)
	return _mallas[clave]


static func _a_mallas(clave: String, datos: Dictionary) -> void:
	var lista := {}
	for lugar in datos:
		var malla := ArrayMesh.new()
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos[lugar][0])
		malla.set_meta("centro", datos[lugar][1])
		lista[lugar] = malla
	_mallas[clave] = lista


## Solo cuentas: puede ir en otro hilo.
static func _calcular(c: CuerpoPersonaje, cara: String, tipo: String, lista: Dictionary) -> void:
	var v: PackedVector3Array
	var idx: PackedInt32Array
	var brazo := PackedByteArray()
	if cara == "":
		v = c.arreglos[Mesh.ARRAY_VERTEX]
		idx = c.arreglos[Mesh.ARRAY_INDEX].duplicate()
		idx.append_array(c.indices_manos)
		var col: PackedColorArray = c.arreglos[Mesh.ARRAY_COLOR]
		brazo.resize(v.size())
		for i in v.size():
			brazo[i] = 1 if col[i].r >= 0.3 else 0
	else:
		v = c.cabeza.vertices(0, cara)
		idx = c.cabeza.partes[0]["arreglos"][Mesh.ARRAY_INDEX]
	for lugar in LUGARES:
		if _parar:
			return
		var l: Array = LUGARES[lugar]
		if (l[0] == "Cabeza") != (cara != ""):
			continue
		var desde: Vector3 = c.art[l[0]]
		if l[1] != "":
			desde = desde.lerp(c.art[l[1]], l[2])
		else:
			desde.y += l[2]
		var en_brazo: bool = l[0].ends_with("Der")
		lista[lugar] = _brote(v, idx, PackedByteArray() if en_brazo else brazo, desde, l, c.art[l[0]], en_brazo, tipo, hash(c.nombre + cara + lugar) % 1000)


## [arreglos de la malla, el centro del brote]
static func _brote(v: PackedVector3Array, idx: PackedInt32Array, brazo: PackedByteArray, desde: Vector3, l: Array,
		origen: Vector3, en_brazo: bool, tipo: String, semilla: int) -> Array:
	var hacia: Vector3 = l[3].normalized()
	var radio: float = l[4]
	var alto: float = l[5]
	var centro := desde
	var mejor := -1.0
	for i in v.size():   # el punto de la piel de donde sale
		if not brazo.is_empty() and brazo[i] == 1:
			continue
		var d := v[i] - desde
		var t := d.dot(hacia)
		if t > mejor and t < 0.45 and (d - hacia * t).length_squared() < 0.0012:
			mejor = t
			centro = v[i]
	# 1) El pedazo de piel de alrededor, con los puntos repetidos unidos (así no se abre al estirarlo)
	var puntos := PackedVector3Array()
	var tris := PackedInt32Array()
	var unidos := {}
	var lejos := radio * 1.45
	for t in range(0, idx.size(), 3):
		var a := v[idx[t]]
		if a.distance_squared_to(centro) > (lejos + 0.04) * (lejos + 0.04):
			continue
		var b := v[idx[t + 1]]
		var c := v[idx[t + 2]]
		if not brazo.is_empty() and brazo[idx[t]] == 1:
			continue
		if minf(a.distance_to(centro), minf(b.distance_to(centro), c.distance_to(centro))) > lejos:
			continue
		if (c - a).cross(b - a).normalized().dot(hacia) < -0.35:
			continue
		var tres: Array[int] = []
		for p: Vector3 in [a, b, c]:
			var k := Vector3i((p * 5000.0).round())
			if not unidos.has(k):
				unidos[k] = puntos.size()
				puntos.append(p)
			tres.append(unidos[k])
		if tres[0] != tres[1] and tres[1] != tres[2] and tres[0] != tres[2]:
			tris.append_array(tres)
	# 2) Más fino, para que tenga forma propia
	var meta := maxf(radio / 13.0, 0.0042)
	for vuelta in 4:
		var largo := 0.0
		for t in range(0, tris.size(), 3):
			largo += puntos[tris[t]].distance_to(puntos[tris[t + 1]])
		if tris.is_empty() or largo / (tris.size() / 3.0) < meta * 1.35:
			break
		var medios := {}
		var nuevos := PackedInt32Array()
		for t in range(0, tris.size(), 3):
			var m := [0, 0, 0]
			for e in 3:
				var i := tris[t + e]
				var j := tris[t + (e + 1) % 3]
				var k := Vector2i(mini(i, j), maxi(i, j))
				if not medios.has(k):
					medios[k] = puntos.size()
					puntos.append((puntos[i] + puntos[j]) * 0.5)
				m[e] = medios[k]
			nuevos.append_array([tris[t], m[0], m[2], m[0], tris[t + 1], m[1], m[2], m[1], tris[t + 2], m[0], m[1], m[2]])
		tris = nuevos
	# 3) Estirar
	var normales := _normales(puntos, tris)
	var grueso := FastNoiseLite.new()
	grueso.seed = semilla
	grueso.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	grueso.fractal_type = FastNoiseLite.FRACTAL_NONE
	grueso.frequency = 0.85 / radio
	var bultos := FastNoiseLite.new()
	bultos.seed = semilla + 1
	bultos.noise_type = FastNoiseLite.TYPE_CELLULAR
	bultos.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	bultos.fractal_type = FastNoiseLite.FRACTAL_NONE
	bultos.domain_warp_enabled = true
	bultos.domain_warp_amplitude = radio * 0.35
	bultos.domain_warp_frequency = 1.1 / radio
	bultos.frequency = 1.9 / radio
	var fino := FastNoiseLite.new()
	fino.seed = semilla + 2
	fino.frequency = 3.2 / radio
	var salida := PackedVector3Array()
	var colores := PackedColorArray()   # rojo: qué tan adentro del brote; verde: qué tan alto está; azul: qué es (ver el shader)
	for i in puntos.size():
		var p := puntos[i]
		var d := p - centro
		var r := d.length() / radio + grueso.get_noise_3dv(p) * 0.32
		var dentro := smoothstep(1.0, 0.12, r)
		var h := 0.0
		var hacia_ahi := normales[i].lerp(hacia, 0.45).normalized()
		var que := 0.0
		if tipo == "tumor":
			var bulto := clampf(1.0 - bultos.get_noise_3dv(p) - 1.0 + 0.55, 0.0, 1.0)
			h = pow(dentro, 0.75) * (0.42 + 0.75 * bulto + 0.35 * grueso.get_noise_3dv(p * 1.9)) + 0.10 * fino.get_noise_3dv(p) * dentro
			hacia_ahi = (hacia_ahi + Vector3.DOWN * 0.45 * dentro).normalized()   # pesa: cuelga un poco
		elif tipo == "herida":
			var labio := exp(-pow((r - 0.62) / 0.20, 2.0))
			var hoyo := smoothstep(0.55, 0.30, r)
			h = labio * (0.66 + 0.35 * grueso.get_noise_3dv(p * 2.3) + 0.22 * fino.get_noise_3dv(p)) + hoyo * (0.44 + 0.08 * fino.get_noise_3dv(p * 1.4))
			que = hoyo
		else:
			h = dentro * (0.36 + 0.22 * grueso.get_noise_3dv(p * 2.0) + 0.16 * fino.get_noise_3dv(p))
		salida.append(p + hacia_ahi * h * alto - normales[i] * 0.003 * (1.0 - dentro))
		colores.append(Color(dentro, clampf(h, 0.0, 1.0), que * 0.45))
	var finales := _normales(salida, tris)
	if tipo == "hongos":
		_hongos(salida, finales, colores, tris, centro, hacia, radio, alto, semilla)
	var escala := Vector3.ONE * 1.3 / BRAZO_ENORME if en_brazo else Vector3.ONE
	for i in salida.size():   # del brazo agrandado se encoge solo lo que sobresale, no el lugar de donde sale
		var base := puntos[i] if i < puntos.size() else centro
		salida[i] = base + (salida[i] - base) * escala - origen
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = salida
	a[Mesh.ARRAY_NORMAL] = finales
	a[Mesh.ARRAY_COLOR] = colores
	a[Mesh.ARRAY_INDEX] = tris
	return [a, centro + hacia * alto * 0.35 - origen]


static func _normales(p: PackedVector3Array, tris: PackedInt32Array) -> PackedVector3Array:
	var n := PackedVector3Array()
	n.resize(p.size())
	for t in range(0, tris.size(), 3):
		var c := (p[tris[t + 2]] - p[tris[t]]).cross(p[tris[t + 1]] - p[tris[t]])
		for e in 3:
			n[tris[t + e]] += c
	for i in n.size():
		n[i] = n[i].normalized()
	return n


## Orejas de hongo como las de los troncos: láminas onduladas, encimadas, más chicas hacia el borde; y unos tallos finos.
static func _hongos(v: PackedVector3Array, n: PackedVector3Array, col: PackedColorArray, tris: PackedInt32Array,
		centro: Vector3, hacia: Vector3, radio: float, alto: float, semilla: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	var piel := v.duplicate()
	var normal := n.duplicate()
	var dentro := PackedInt32Array()
	for i in piel.size():
		if col[i].r > 0.18 and normal[i].dot(hacia) > -0.1:
			dentro.append(i)
	if dentro.is_empty():
		return
	var chico := radio < 0.08
	for k in (14 if chico else 52):
		var i := dentro[rng.randi() % dentro.size()]
		var fuerza := col[i].r
		var fuera := (normal[i] + hacia * 0.5 + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.1, 0.35), rng.randf_range(-0.3, 0.3))).normalized()
		if k % 4 != 3 and absf(hacia.y) < 0.7:   # como repisas: salen acostados
			fuera = Vector3(fuera.x, fuera.y * 0.25 - 0.1, fuera.z).normalized()
		var lado := fuera.cross(Vector3.UP)
		if lado.length() < 0.2:
			lado = fuera.cross(Vector3.RIGHT)
		lado = lado.normalized().rotated(fuera, rng.randf_range(-0.35, 0.35))
		var arriba := lado.cross(fuera).normalized()
		if arriba.y < 0.0:
			arriba = -arriba
			lado = -lado
		var largo := alto * lerpf(0.28, 0.62, fuerza) * rng.randf_range(0.65, 1.3)
		var fase := rng.randf() * TAU
		var tono := rng.randf()
		var base := v.size()
		var raiz := piel[i] - fuera * alto * 0.08
		if k % 4 == 3:   # tallo fino y torcido, con la punta hinchada
			var tuerce := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.0, 1.0), rng.randf_range(-1, 1)) * 0.5
			for a in 14:
				var f := a / 13.0
				var eje := raiz + (fuera * f + tuerce * f * f) * largo * 1.7
				var gordo := alto * (0.060 - 0.036 * f + 0.040 * sin(PI * clampf((f - 0.68) / 0.32, 0.0, 1.0))) * (1.0 if a < 13 else 0.1)
				for b in 10:
					var g := TAU * b / 9.0
					var dir := lado * cos(g) + arriba * sin(g)
					v.append(eje + dir * gordo * (1.0 + 0.2 * sin(g * 2.0 + f * 9.0 + fase)))
					n.append((dir + fuera * smoothstep(0.82, 1.0, f) * 1.6).normalized())
					col.append(Color(f, tono, 0.95))
			for a in 13:
				for b in 9:
					var q := base + a * 10 + b
					tris.append_array([q, q + 1, q + 10, q + 1, q + 11, q + 10])
			continue
		var aros := 5
		var gajos := 12
		for cara in 2:   # arriba y abajo (abajo tiene las laminitas)
			for a in aros:
				var f := a / float(aros - 1)
				for b in gajos + 1:
					var g := lerpf(-1.75, 1.75, b / float(gajos))
					var onda := 1.0 + 0.13 * sin(g * 3.0 + fase) + 0.08 * sin(g * 7.0 + fase * 2.0)
					var plano := (fuera * cos(g) + lado * sin(g) * 0.95) * largo * onda * f
					var sube := largo * (0.16 * f * f + 0.10 * f * f * sin(g * 4.0 + fase))
					var espesor := largo * 0.30 * (1.0 - f * f * 0.8)
					v.append(raiz + plano + arriba * (sube + (espesor * 0.35 if cara == 0 else -espesor)))
					n.append((arriba * (1.0 if cara == 0 else -1.0) + (fuera * cos(g) + lado * sin(g)) * (0.8 * f * f if cara == 0 else 0.15)
						- (fuera * cos(g) + lado * sin(g)) * 0.25 * f).normalized())
					col.append(Color(f, tono, 0.7 if cara == 0 else 0.82, b / float(gajos)))
			var b0 := base + cara * aros * (gajos + 1)
			for a in aros - 1:
				for b in gajos:
					var q := b0 + a * (gajos + 1) + b
					var s := q + gajos + 1
					if cara == 0:
						tris.append_array([q, q + 1, s, q + 1, s + 1, s])
					else:
						tris.append_array([q, s, q + 1, q + 1, s, s + 1])


## Nueve bocanadas en una sola malla; se mueven en el sombreador (no hay partículas por zombi).
static func _hacer_vapor() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var tris := PackedInt32Array()
	for k in 9:
		var b := v.size()
		for e in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(Vector3.ZERO)
			uv.append(e)
			col.append(Color(k / 9.0, fmod(k * 0.618, 1.0), fmod(k * 0.381 + 0.2, 1.0)))
		tris.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = col
	a[Mesh.ARRAY_INDEX] = tris
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
