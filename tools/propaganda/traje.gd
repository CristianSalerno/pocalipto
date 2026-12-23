extends SceneTree
## Hace assets/propaganda/traje_recaudador.res: mangas largas, pechera, corbata y solapas calcadas
## sobre el cuerpo "gordo" con camisa, con sus huesos. Se corre una vez:
##   godot --headless --path . -s tools/propaganda/traje.gd

const TELA := Color("23252d")
const SOLAPA := Color("343743")
const PUNO := Color("cfc7b2")
const ROJO := Color("8e1d17")
const DORADO := Color("a8873f")

var tv: PackedVector3Array  # torso: vértices, triángulos y huesos
var ti: PackedInt32Array
var th: PackedInt32Array
var tp: PackedFloat32Array
var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var h := PackedInt32Array()
var p := PackedFloat32Array()
var idx := PackedInt32Array()


func _initialize() -> void:
	var Barato = load("res://scripts/3d/personajes/personaje_barato.gd")
	var r: Dictionary = load("res://scripts/3d/limosna/recaudador.gd").receta()
	var malla: ArrayMesh = Barato.malla_de(r)
	var art: Dictionary = Barato._cuerpo(r).art
	for s in malla.get_surface_count():
		var a := malla.surface_get_arrays(s)
		print("# ", malla.surface_get_name(s), " ", a[Mesh.ARRAY_VERTEX].size(), " huesos/vert ", a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size())
		if malla.surface_get_name(s) == "piel":
			_mangas(a, art)
			var alto := -9.0
			for q in a[Mesh.ARRAY_VERTEX]:
				alto = maxf(alto, q.y)
			var ancho := Vector2(9, -9)
			var fondo := Vector2(9, -9)
			for q in a[Mesh.ARRAY_VERTEX]:
				if q.y > alto - 0.09:
					ancho = Vector2(minf(ancho.x, q.x), maxf(ancho.y, q.x))
					fondo = Vector2(minf(fondo.x, q.z), maxf(fondo.y, q.z))
			print("# coronilla sobre la cabeza ", alto - art.Cabeza.y, " ancho ", ancho, " fondo ", fondo, " cabeza ", art.Cabeza)
		if malla.surface_get_name(s) == "tela":
			tv = a[Mesh.ARRAY_VERTEX]
			ti = a[Mesh.ARRAY_INDEX]
			th = a[Mesh.ARRAY_BONES]
			tp = a[Mesh.ARRAY_WEIGHTS]
			_saco(a)
	_pechera(art)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_BONES] = h
	a[Mesh.ARRAY_WEIGHTS] = p
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	print("# guardado ", ResourceSaver.save(m, "res://assets/propaganda/traje_recaudador.res"), " vértices ", v.size(), " triángulos ", idx.size() / 3)
	quit()


## La piel del brazo, engordada hasta la muñeca: queda una manga que dobla con el codo.
func _mangas(a: Array, art: Dictionary) -> void:
	var av: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var an: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ah: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var ap: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var ai: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var k := ah.size() / av.size()
	var codo: Vector3 = art.CodoDer
	var hombro: Vector3 = art.HombroDer
	var muneca := codo + (codo - hombro).normalized() * 0.29
	print("# hombro ", hombro, " codo ", codo, " muñeca ", muneca)
	var nuevo := {}
	var bajo := 9.0
	var cuantos := {}
	for q in av.size():
		var b := 0
		for j in k:
			if ap[q * k + j] > ap[q * k + b]:
				b = j
		b = ah[q * k + b]
		cuantos[b] = cuantos.get(b, 0) + 1
		if b in [4, 5, 6, 7]:
			bajo = minf(bajo, av[q].y)
	print("# vértices por hueso ", cuantos, " punta de los dedos ", bajo)
	for t in ai.size() / 3:
		var tri := [ai[t * 3], ai[t * 3 + 1], ai[t * 3 + 2]]
		var vale := true
		for q in tri:
			var mejor := 0
			for j in k:
				if ap[q * k + j] > ap[q * k + mejor]:
					mejor = j
			if not ah[q * k + mejor] in [4, 5, 6, 7] or av[q].y < muneca.y - 0.012:
				vale = false
		if not vale:
			continue
		var puno: bool = maxf(av[tri[0]].y, maxf(av[tri[1]].y, av[tri[2]].y)) < muneca.y + 0.045  # el puño de la camisa
		for q in tri:
			var clave := [q, puno]
			if not nuevo.has(clave):
				nuevo[clave] = v.size()
				v.append(av[q] + an[q] * (0.011 if puno else 0.016))
				n.append(an[q])
				c.append((PUNO if puno else TELA).srgb_to_linear())
				for j in 4:
					h.append(ah[q * k + j] if j < k else 0)
					p.append(ap[q * k + j] if j < k else 0.0)
			idx.append(nuevo[clave])


## El saco: la camisa entera, un pelo más grande y de un solo paño (con mugre y alguna mancha).
func _saco(a: Array) -> void:
	var an: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var k := th.size() / tv.size()
	var ruido := FastNoiseLite.new()
	ruido.frequency = 5.0
	var nuevo := {}
	var lugares := {}
	for t in ti.size() / 3:
		var lugar := int(roundf(uv2[ti[t * 3]].x))
		lugares[lugar] = lugares.get(lugar, 0) + 1
		if lugar != 0:
			continue
		for j3 in 3:
			var q := ti[t * 3 + j3]
			if not nuevo.has(q):
				nuevo[q] = v.size()
				v.append(tv[q] + an[q] * 0.005)
				n.append(an[q])
				var r := ruido.get_noise_3dv(tv[q])
				var col := TELA.lerp(Color("4a4236"), clampf(r * 1.2, 0.0, 0.5))
				if r < -0.38:
					col = Color("4a1210")
				c.append(col.srgb_to_linear())
				for j in 4:
					h.append(th[q * k + j] if j < k else 0)
					p.append(tp[q * k + j] if j < k else 0.0)
			idx.append(nuevo[q])
	print("# triángulos por lugar ", lugares)


## Lo más adelantado (hacia -Z) de la ropa en ese punto, y los pesos del vértice más cercano.
func _frente(x: float, y: float) -> Array:
	var z := 9.0
	var cual := -1
	for t in ti.size() / 3:
		var a := tv[ti[t * 3]]
		var b := tv[ti[t * 3 + 1]]
		var d := tv[ti[t * 3 + 2]]
		if minf(a.x, minf(b.x, d.x)) > x or maxf(a.x, maxf(b.x, d.x)) < x or minf(a.y, minf(b.y, d.y)) > y or maxf(a.y, maxf(b.y, d.y)) < y:
			continue
		var det := (b.y - d.y) * (a.x - d.x) + (d.x - b.x) * (a.y - d.y)
		if absf(det) < 1e-9:
			continue
		var u := ((b.y - d.y) * (x - d.x) + (d.x - b.x) * (y - d.y)) / det
		var w := ((d.y - a.y) * (x - d.x) + (a.x - d.x) * (y - d.y)) / det
		if u < -0.001 or w < -0.001 or u + w > 1.001:
			continue
		var zz := a.z * u + b.z * w + d.z * (1.0 - u - w)
		if zz < z:
			z = zz
			cual = ti[t * 3]
	return [z, cual]


## Una tira pegada al pecho: filas [y, x izquierda, x derecha].
func _tira(filas: Array, sale: float, color: Color, columnas := 5) -> void:
	var base := v.size()
	var k := th.size() / tv.size()
	var antes := -0.2
	for f in filas:
		for i in columnas:
			var x := lerpf(f[1], f[2], i / float(columnas - 1))
			var q := _frente(x, f[0])
			var z: float = q[0]
			if q[1] < 0:
				z = antes
			antes = z
			v.append(Vector3(x, f[0], z - sale))
			n.append(Vector3(x * 2.0, 0.15, -1.0).normalized())
			c.append(color.srgb_to_linear())
			for j in 4:
				h.append(th[q[1] * k + j] if q[1] >= 0 and j < k else (2 if j == 0 else 0))
				p.append(tp[q[1] * k + j] if q[1] >= 0 and j < k else (1.0 if j == 0 and q[1] < 0 else 0.0))
	for f in filas.size() - 1:
		for i in columnas - 1:
			var a := base + f * columnas + i
			idx.append_array([a, a + 1, a + columnas, a + 1, a + columnas + 1, a + columnas])


func _pechera(art: Dictionary) -> void:
	var cuello: float = art.Cabeza.y - 0.045
	while _frente(0.0, cuello)[1] < 0 and cuello > 1.0:
		cuello -= 0.005
	var fin := cuello - 0.36  # donde se cruza el saco
	print("# cuello ", cuello, " fin ", fin, " frente ", _frente(0.0, fin)[0])
	var pechera := []
	var corbata := []
	var izq := []
	var der := []
	for i in 19:
		var f := i / 18.0
		var y := lerpf(cuello, fin, f)
		var medio := lerpf(0.075, 0.006, f)
		pechera.append([y, -medio, medio])
		var c2 := lerpf(0.017, 0.03, f) if f > 0.1 else 0.024  # nudo y caída
		corbata.append([y, -minf(c2, medio + 0.01), minf(c2, medio + 0.01)])
		# solapa: ancha arriba con su muesca, se afina hacia el botón
		var s := 0.05 + 0.03 * sin(minf(f * 1.3, 1.0) * PI * 0.9)
		if f > 0.2 and f < 0.27:
			s -= 0.028
		s *= 1.0 - pow(f, 4.0) * 0.8
		izq.append([y, -medio - s, -medio + 0.006])
		der.append([y, medio - 0.006, medio + s])
	_tira(pechera, 0.011, PUNO, 7)
	_tira(corbata, 0.018, ROJO, 5)
	_tira(izq, 0.017, SOLAPA, 5)
	_tira(der, 0.017, SOLAPA, 5)
	for y in [fin - 0.02, fin - 0.10]:  # botones dorados
		_tira([[y + 0.013, -0.006, 0.006], [y + 0.006, -0.013, 0.013], [y - 0.006, -0.013, 0.013], [y - 0.013, -0.006, 0.006]], 0.018, DORADO, 3)
	_tira([[cuello - 0.17, -0.165, -0.115], [cuello - 0.2, -0.165, -0.115]], 0.013, PUNO, 4)  # pañuelo
