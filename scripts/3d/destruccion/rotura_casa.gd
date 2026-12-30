extends RefCounted
## LO ROTO DE UN EDIFICIO: la lista de golpes que lleva y cómo se le aplican a lo que esté montado de él.
## Los golpes se quedan aunque la casa se desmonte: al volver a montarla se le hacen los mismos agujeros.
## Cada malla recuerda cuántos golpes lleva puestos (meta "hoyos"); solo se le hacen los que le faltan.

const Hoyo = preload("res://scripts/3d/destruccion/hoyo.gd")
const Cortador = preload("res://scripts/3d/destruccion/cortador.gd")
const Malla = preload("res://scripts/3d/casas/malla_casa.gd")
const DE_MURO := {"tabla": "madera", "tronco": "tronco", "panel": "hormigon", "chapa": "chapa", "chapa_techo": "chapa"}
const FACTOR := {"tronco": 0.8, "hormigon": 0.87, "ladrillo": 1.0, "madera": 1.12, "chapa": 1.1}
const EN_PIE := 99

var casa: Node3D
var obra: RefCounted
var golpes: Array = []
var hoyos: Array = []
var caido := EN_PIE  # primer piso que se vino abajo
var material := "ladrillo"
var _puntos := {}  # piso -> [[punto en el mundo a media pared], ...] cada 25 cm de pared de fuera


var _tapadas: Array = []
var barridos: Array = []  # muebles que se llevó un vehículo: [piso, centro en el edificio, radio]


func _init(e: Node3D) -> void:
	casa = e
	obra = e.obra
	material = DE_MURO.get(obra.piel["muro"], "ladrillo")


## Copia para el otro hilo: aquí pueden entrar golpes nuevos mientras corta los de antes.
func _foto() -> RefCounted:
	var f: RefCounted = get_script().new(casa)
	f.golpes = golpes.duplicate()
	f.hoyos = hoyos.duplicate()
	f.caido = caido
	f._inversa = _inversa
	return f


func agregar(g: Dictionary) -> void:
	var h: RefCounted = Hoyo.de(g)
	h.capa = golpes.size()
	golpes.append(g)
	hoyos.append(h)


# ---------------------------------------------------------------- qué agujeros hace una explosión

## Golpes que hace una explosión de radio "radio" en ese punto (nada de física: sale de los planos de la casa).
func calcular(punto: Vector3, radio: float, azar: RandomNumberGenerator) -> Array:
	var r := []
	var q: Vector3 = casa.a_local(punto)
	var fuerza: float = radio * FACTOR[material]
	for p in obra.pisos:
		if p > caido:
			break
		var base: float = p * 3.0
		var dy := maxf(0.0, maxf(base - q.y, q.y - base - 2.9))
		if dy > fuerza * 0.6:
			continue
		for w in obra.paredes[p]:
			var en_x: bool = w["dir"] == "x"
			var d := absf((q.z if en_x else q.x) - w["k"])
			var medio2 := fuerza * fuerza - d * d - dy * dy
			if medio2 < 0.12:
				continue
			var medio := sqrt(medio2)
			var u := q.x if en_x else q.z
			if u < w["a"] - medio * 0.6 or u > w["b"] + medio * 0.6:
				continue
			u = clampf(u, w["a"], w["b"])
			var y := clampf(q.y, base + minf(medio * 0.8, 1.05), base + 2.3)
			var c := Vector3(u, y, w["k"]) if en_x else Vector3(w["k"], y, u)
			var n := Vector3(0, 0, 1) if en_x else Vector3(1, 0, 0)
			var l := c + n * 0.6
			if w["fuera"]:
				if obra.letra(p, floori(l.x), floori(l.z)) != ".":
					n = -n
			elif (q - c).dot(n) < 0.0:
				n = -n
			var suelo: float = casa.global_position.y + base
			r.append({"tipo": "muro", "q": p, "p": casa.global_transform * c, "n": casa.global_basis * n, "r": medio,
				"s": azar.randi() & 0xffffff, "m": material, "y0": suelo, "y1": suelo + 2.9,
				"f": (0.12 if w["fuera"] else 0.08) + 0.16, "l": bool(w["fuera"])})
	# losas (el suelo del piso 0 es la tierra: no se abre)
	for p in range(1, obra.pisos + 1):
		if p > caido:
			break
		var d := absf(q.y - (p * 3.0 - 0.12))
		if p == obra.pisos and q.y > p * 3.0:  # tejado: a la altura que tenga donde pegó
			d = 0.0 if q.y < obra.alto_total + 1.0 else INF
		if d > fuerza * 0.5 or not _en_planta(q, p - 1):
			continue
		var tejado: bool = p == obra.pisos
		var c := Vector3(q.x, p * 3.0 - 0.12, q.z)
		var g := {"tipo": "losa", "q": p, "p": casa.global_transform * c, "n": Vector3.UP, "e": casa.global_basis * Vector3(0, 0, -1),
			"r": sqrt(maxf(0.2, fuerza * fuerza - d * d)) * 0.85, "s": azar.randi() & 0xffffff, "m": "madera" if material in ["madera", "tronco"] else "hormigon", "f": 0.35}
		if tejado:
			g["f"] = maxf(1.2, obra.alto_total - p * 3.0 + 0.6)
			g["m"] = "madera" if obra.alto_total > p * 3.0 + 1.0 else g["m"]
		r.append(g)
	return r


func _en_planta(q: Vector3, p: int) -> bool:
	return obra.letra(p, floori(q.x), floori(q.z)) != "."


# ---------------------------------------------------------------- mallas

## [nodo, clase, piso]: todo lo que se puede cortar y está montado ahora.
func _mallas() -> Array:
	var l := []
	for p in casa.pisos.size():
		var n: Node3D = casa.pisos[p]
		if p < casa.juntas.size():
			l.append([casa.juntas[p], "muro", p])
		if p < casa.muros.size():
			for w in casa.muros[p]:
				l.append([w["nodo"], "pared", p, w])
		for nombre in ["Suelo", "Cielo"]:
			if n.has_node(nombre):
				l.append([n.get_node(nombre), "losa", p])
		if n.has_node("Extra"):
			l.append([n.get_node("Extra"), "extra", p])
	for nombre in ["Cielo", "Tejado"]:
		if casa.techo.has_node(nombre):
			l.append([casa.techo.get_node(nombre), "losa", casa.pisos.size()])
	if casa.porche != null:
		l.append([casa.porche, "extra", 0])
	l.append([casa.lejos, "lejos", 0])
	return l


func _le_toca(g: Dictionary, clase: String, piso: int) -> bool:
	match g["tipo"]:
		"muro", "valle":
			return clase == "extra" or (clase in ["muro", "pared"] and piso == g["q"])
		"losa":
			return clase == "extra" or (clase == "losa" and piso == g["q"])
		"caja":
			return true
	return false


## Lo que hay que cortar ahora (en el hilo principal: mira los nodos). Se lo lleva "trabajar" a otro hilo.
func preparar() -> Array:
	var tareas := []
	var foto := _foto()
	for x: Array in _mallas():
		var nodo: MeshInstance3D = x[0]
		if not is_instance_valid(nodo) or nodo.mesh == null:
			continue
		var desde: int = nodo.get_meta("hoyos", 0)
		if desde >= golpes.size():
			continue
		nodo.set_meta("hoyos", golpes.size())
		if x[1] == "lejos":
			tareas.append({"lejos": nodo, "t": nodo.global_transform, "malla": nodo.mesh, "desde": desde, "rotura": foto, "total": golpes.size()})
			continue
		if caido < x[2]:  # todo este piso se fue
			tareas.append({"nodo": nodo, "vacia": true})
			continue
		var t := nodo.global_transform
		var a := (t * nodo.mesh.get_aabb()).grow(0.02)
		var nuevos := []
		for i in range(desde, golpes.size()):
			if _le_toca(golpes[i], x[1], x[2]) and a.intersects(hoyos[i].aabb()):
				nuevos.append(i)
		if not nuevos.is_empty():
			tareas.append({"nodo": nodo, "t": t, "malla": nodo.mesh, "nuevos": nuevos, "clase": x[1], "muro": x[3] if x.size() > 3 else {}, "piso": x[2], "rotura": foto})
	return tareas


## En otro hilo.
static func trabajar(tareas: Array) -> void:
	for t in tareas:
		if t.has("lejos"):
			t["rotura"]._lejos(t)
		elif not t.has("vacia"):
			t["rotura"]._cortar(t)


func _cortar(t: Dictionary) -> void:
	var datos: Array = Malla.copia(t["malla"])
	var tocada := false
	var de_malla: Transform3D = t["t"]
	for i: int in t["nuevos"]:
		var h: RefCounted = hoyos[i]
		var plano := Transform3D(h.marco, h.p)
		var pelar := Malla.new() if golpes[i]["tipo"] != "caja" else null
		var r: Variant = Cortador.cortar(datos, plano.affine_inverse() * de_malla, h, pelar)
		if r == null:
			continue
		tocada = true
		datos = r
		if pelar == null:
			continue
		datos.append_array(Cortador.listas(pelar))
		if t["clase"] == "extra" or (t["clase"] == "pared" and not _es_de(golpes[i], t["muro"])):
			continue
		if t["clase"] == "losa" and t["malla"] == obra.malla_techo:
			continue
		var m := Malla.new()
		Cortador.canto(m, h, _macizos(golpes[i], h, t), de_malla.affine_inverse() * plano)
		var canto := Cortador.listas(m)
		for k in i:  # lo que ya faltaba de antes no tiene canto
			if hoyos[k].aabb().intersects(h.aabb()) and _le_toca(golpes[k], t["clase"], t["piso"]):
				var c: Variant = Cortador.cortar(canto, Transform3D(hoyos[k].marco, hoyos[k].p).affine_inverse() * de_malla, hoyos[k])
				if c != null:
					canto = c
		datos.append_array(canto)
	if tocada:
		hacer_malla(t, datos)


## La malla nueva y la de su sombra.
static func hacer_malla(t: Dictionary, datos: Array) -> void:
	datos = Cortador.juntar(datos)
	var m := ArrayMesh.new()
	var normales := []
	var dobles := []
	for s: Array in datos:
		if s[0][Mesh.ARRAY_INDEX] != null and s[0][Mesh.ARRAY_INDEX].is_empty():
			continue
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s[0])
		m.surface_set_material(m.get_surface_count() - 1, s[1])
		var nombre: String = s[1].resource_name if s[1] != null else ""
		if nombre in ["vidrio", "vidrio_roto"] or s[0][Mesh.ARRAY_INDEX] == null:
			continue
		(dobles if nombre == "hierba" else normales).append([s[0][Mesh.ARRAY_VERTEX], s[0][Mesh.ARRAY_INDEX]])
	m.set_meta(&"copia", datos)
	var sombra := ArrayMesh.new()
	Malla._poner_sombra(sombra, Malla._unir([normales, dobles]))
	m.set_meta("sombra", sombra)
	t["nueva"] = m


## ¿Este golpe es de esta pared? (cada pared suelta lleva solo sus cantos)
func _es_de(g: Dictionary, w: Dictionary) -> bool:
	var l: Vector3 = casa_inversa() * (g["p"] as Vector3)
	var en_x: bool = w["dir"] == "x"
	var u := l.x if en_x else l.z
	return absf((l.z if en_x else l.x) - w["k"]) < 0.2 and u > w["a"] - 0.3 and u < w["b"] + 0.3 \
		and absf(((casa_inversa().basis * (g["n"] as Vector3)).z if en_x else (casa_inversa().basis * (g["n"] as Vector3)).x)) > 0.9


var _inversa: Variant = null

func casa_inversa() -> Transform3D:
	return _inversa


## Los trozos macizos de la casa que toca el golpe, en el plano del agujero.
func _macizos(g: Dictionary, h: RefCounted, _t: Dictionary) -> Array:
	var a: Transform3D = Transform3D(h.marco, h.p).affine_inverse() * (_inversa as Transform3D).affine_inverse()
	var l := []
	var cajas: Array = []
	if g["tipo"] == "losa":
		if g["q"] < obra.pisos:
			cajas = casa._losas(g["q"])
	else:
		cajas = obra.cajas[g["q"]].duplicate()
		for v in obra.ventanas:  # debajo del cristal (su choque lo pone la ventana)
			if v["piso"] == g["q"] and v["bajo"] < 1.2 and v["bajo"] > 0.05:
				cajas.append([v["pos"] + Vector3(0, v["bajo"] / 2.0, 0), Vector3(v["ancho"], v["bajo"], 0.24) if v["dir"] == "x" else Vector3(0.24, v["bajo"], v["ancho"])])
	for c: Array in cajas:
		var m := Cortador.a_escuadra(a * Transform3D(Basis.IDENTITY, c[0]), c[1])
		if m.is_empty() or m[1].x < h.caja.position.x or m[0].x > h.caja.end.x or m[1].y < h.caja.position.y or m[0].y > h.caja.end.y \
				or m[1].z < -h.fondo or m[0].z > h.fondo:
			continue
		l.append(m)
	return l


## De lejos la casa es una sola malla sencilla: el agujero es una mancha oscura con su borde de ladrillo.
func _lejos(t: Dictionary) -> void:
	var de_malla: Transform3D = t["t"]
	var m := Malla.new()
	var hay := false
	for i: int in t["total"]:
		var g: Dictionary = golpes[i]
		var h: RefCounted = hoyos[i]
		if g["tipo"] != "muro" or not g.get("l", false) or g["q"] > caido or caido == g["q"]:
			continue
		hay = true
		var vuelta := de_malla.affine_inverse() * Transform3D(h.marco, h.p)
		for c: Array in [[h.borde[0], Cortador.DEBAJO[h.pared][1], 0.15, Color(0.62, 0.58, 0.55)], [h.contorno, "liso", 0.17, Color(0.03, 0.028, 0.026)]]:
			var tri := Geometry2D.triangulate_polygon(c[0])
			if not tri.is_empty():
				Cortador._plano(m, c[1], c[0], tri, c[2], 1.0, vuelta, c[3])
	if hay:
		var d := {}
		hacer_malla(d, Cortador.listas(m))
		t["manchas"] = d["nueva"]
	if caido < EN_PIE:
		for i: int in range(t["desde"], t["total"]):
			if golpes[i]["tipo"] in ["caja", "valle"]:
				var datos: Array = Malla.copia(t["malla"])
				for k: int in range(i, t["total"]):
					var h: RefCounted = hoyos[k]
					if golpes[k]["tipo"] in ["caja", "valle"]:
						var r: Variant = Cortador.cortar(datos, Transform3D(h.marco, h.p).affine_inverse() * de_malla, h)
						if r != null:
							datos = r
				hacer_malla(t, datos)
				break


## De vuelta en el hilo principal: se cambian las mallas.
func poner(tareas: Array) -> void:
	_destapar()
	for t in tareas:
		var nodo: Variant = t.get("nodo", t.get("lejos"))
		if not is_instance_valid(nodo):
			continue
		if t.has("vacia"):
			nodo.mesh = null
			if nodo.has_node("Sombra"):
				nodo.get_node("Sombra").mesh = null
			continue
		if t.has("nueva"):
			nodo.mesh = t["nueva"]
			if nodo.has_node("Sombra"):
				nodo.get_node("Sombra").mesh = t["nueva"].get_meta("sombra")
		if t.has("lejos"):
			var x: MeshInstance3D = nodo.get_node_or_null("Manchas")
			if x == null and t.has("manchas"):
				x = MeshInstance3D.new()
				x.name = "Manchas"
				x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				nodo.add_child(x)
			if x != null:
				x.mesh = t.get("manchas")


## En el instante del derrumbe: lo que se cae deja de verse YA (cae su copia, en escombros.gd). Los muñones
## de pared del piso que queda se cortan en otro hilo: hasta que estén, esas paredes tampoco se ven.
func tapar() -> void:
	for x: Array in _mallas():
		var n: MeshInstance3D = x[0]
		if not is_instance_valid(n):
			continue
		if caido < x[2] and x[1] != "lejos":
			n.mesh = null
			n.set_meta("hoyos", golpes.size())
			if n.has_node("Sombra"):
				n.get_node("Sombra").mesh = null
		elif x[1] != "losa" and x[2] == caido or x[1] == "lejos":
			_tapa(n)


func _tapa(n: Node3D) -> void:
	for y in [n] + n.get_children():
		if y is VisualInstance3D and y.layers != 0:
			y.set_meta("capas", y.layers)
			y.layers = 0
			_tapadas.append(y)


func _destapar() -> void:
	for n in _tapadas:
		if is_instance_valid(n):
			n.layers = n.get_meta("capas", 1)
	_tapadas.clear()


# ---------------------------------------------------------------- choques, puertas, ventanas y rutas

## Lo que se cambia en el momento del golpe (o al montarse la casa): por dónde se pasa.
func abrir(de_golpe: bool) -> void:
	_inversa = casa.global_transform.affine_inverse()
	for p in casa.pisos.size():
		var cuerpo: Node = casa.pisos[p].get_node_or_null("Choques")
		if cuerpo == null:
			continue
		var desde: int = cuerpo.get_meta("hoyos", 0)
		if desde >= golpes.size():
			continue
		cuerpo.set_meta("hoyos", golpes.size())
		if p > caido:
			for f in cuerpo.get_children():
				f.free()
			_quitar_todo(p)
			continue
		var tocan := []
		for i in range(desde, golpes.size()):
			if golpes[i]["q"] == p:
				tocan.append(i)
				if golpes[i]["tipo"] == "caja":
					_quitar_todo(p)
		_cortar_choque(cuerpo, tocan)
		_huecos(p, tocan, de_golpe)
	abrir_rutas(casa.rutas)


func _cortar_choque(cuerpo: Node3D, cuales: Array) -> void:
	for i: int in cuales:
		var h: RefCounted = hoyos[i]
		var plano := Transform3D(h.marco, h.p)
		var inv := plano.affine_inverse()
		var a: AABB = h.aabb()
		var bloques: Array = h.bloques()
		for f in cuerpo.get_children():
			if not (f is CollisionShape3D and f.shape is BoxShape3D):
				continue
			var t: Transform3D = f.global_transform
			if not (t * AABB(-f.shape.size * 0.5, f.shape.size)).intersects(a):
				continue
			var c := Cortador.a_escuadra(inv * t, f.shape.size)
			if c.is_empty():
				continue
			var quedan := Cortador.restar([c], bloques)
			if quedan.size() == 1 and quedan[0][0].is_equal_approx(c[0]) and quedan[0][1].is_equal_approx(c[1]):
				continue
			f.free()
			for x: Array in quedan:
				var n := CollisionShape3D.new()
				var b := BoxShape3D.new()
				b.size = x[1] - x[0]
				n.shape = b
				cuerpo.add_child(n)
				n.global_transform = plano * Transform3D(Basis.IDENTITY, (x[0] + x[1]) * 0.5)


## Las puertas y ventanas que el agujero se llevó (o que se rompieron por estar al lado).
func _huecos(p: int, cuales: Array, de_golpe: bool) -> void:
	for k in 2:
		var datos: Array = obra.puertas if k == 0 else obra.ventanas
		var nodos: Array = casa.puertas if k == 0 else casa.ventanas
		for j in nodos.size():
			var c: Node3D = nodos[j]
			var d: Dictionary = datos[j]
			if d["piso"] != p or not is_instance_valid(c) or c.has_meta("arrancada"):
				continue
			var bajo: float = d.get("bajo", 0.0)
			var alto: float = d.get("alto", 2.05)
			var ancho: float = d.get("ancho", 0.95)
			var base: Vector3 = casa.global_transform * (d["pos"] as Vector3)
			if k == 1 and c.cuerpo_bajo != null and c.cuerpo_bajo.get_child_count() > 0:
				_cortar_choque(c.cuerpo_bajo, cuales)
			for i: int in cuales:
				var h: RefCounted = hoyos[i]
				if golpes[i]["tipo"] == "losa":
					continue
				var q: Vector3 = h.a_plano(base)
				var a_lo_largo := absf((casa.global_basis * (Vector3.RIGHT if d["dir"] == "x" else Vector3.BACK)).dot(h.marco.x)) > 0.9
				if absf(q.z) > 0.4 or not a_lo_largo:
					continue
				var r := Rect2(q.x - ancho / 2.0, q.y + bajo, ancho, alto - bajo)
				var x := r.intersection(h.caja)
				if x.size.x <= 0.0 or x.size.y <= 0.0:
					continue
				if x.get_area() > r.get_area() * 0.35 or h.dentro(Vector3(r.get_center().x, r.get_center().y, 0)):
					arrancar(c)
					break
				elif k == 1:
					if not c.rota:
						c.romper(de_golpe)
				elif not c.abierta:
					c.romper(de_golpe)


## Deja de verse, de chocar y de poder usarse, pero sigue ahí (otros guardan su nombre).
static func arrancar(c: Node3D) -> void:
	c.set_meta("arrancada", true)
	for g in ["puertas", "ventanas", "luces", "interactuables"]:
		if c.is_in_group(g):
			c.remove_from_group(g)
	for n in [c] + c.find_children("*", "Node3D", true, false):
		if n is VisualInstance3D:
			n.layers = 0
		if n is CollisionObject3D:
			n.collision_layer = 0
			n.collision_mask = 0
		if n is Light3D:
			n.light_energy = 0.0
	c.process_mode = Node.PROCESS_MODE_DISABLED


func _quitar_todo(p: int) -> void:
	for l: Array in [casa.puertas, casa.ventanas]:
		for j in l.size():
			if is_instance_valid(l[j]) and (obra.puertas if l == casa.puertas else obra.ventanas)[j]["piso"] == p and not l[j].has_meta("arrancada"):
				arrancar(l[j])
	for n in casa.pisos[p].get_children():
		if n is Node3D and not n.name in ["Choques", "Extra", "Suelo", "Paredes", "Cielo", "Escombros"] and not n.has_meta("piezas_pared") and not n.has_meta("arrancada"):
			arrancar(n)


## Por un agujero que llega al suelo también se anda (los infectados entran por ahí).
func abrir_rutas(rutas: RefCounted) -> void:
	if rutas == null:
		return
	for i in golpes.size():
		var g: Dictionary = golpes[i]
		if g["tipo"] in ["muro", "valle"] and g["q"] <= caido:
			_abrir_ruta(rutas, g, hoyos[i])


func _abrir_ruta(rutas: RefCounted, g: Dictionary, h: RefCounted) -> void:
	var inv := casa.global_transform.affine_inverse()
	var l: Vector3 = inv * h.p
	var en_x := absf((inv.basis * h.marco.z).z) > 0.9
	var base: float = g["q"] * 3.0
	var k := roundi(l.z if en_x else l.x)
	var cu := floori(l.x if en_x else l.z)
	var hecho := false
	for paso in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6, 7, -7, 8, -8]:
		var u: float = cu + paso + 0.5
		var c := Vector3(u, base + 0.4, k) if en_x else Vector3(k, base + 0.4, u)
		var ok := true
		for y in [0.3, 1.3]:
			var q: Vector3 = h.a_plano(casa.global_transform * (Vector3(c.x, base + y, c.z)))
			q.z = 0.0
			if not (h.dentro(q + Vector3(0.28, 0, 0)) and h.dentro(q - Vector3(0.28, 0, 0))):
				ok = false
		if not ok:
			if paso != 0 or not _cabe(h, casa.global_transform * Vector3(l.x, base, l.z)):
				continue
		var a := Vector2i(cu + paso, k - 1) if en_x else Vector2i(k - 1, cu + paso)
		var b := Vector2i(cu + paso, k) if en_x else Vector2i(k, cu + paso)
		var x: int = rutas.sitio(a, g["q"])
		var z: int = rutas.sitio(b, g["q"])
		if x >= 0 and z >= 0:
			rutas.red.connect_points(x, z)
			hecho = true
	if hecho:
		rutas.sucia = true


func _cabe(h: RefCounted, pie: Vector3) -> bool:
	for y in [0.3, 1.3]:
		var q: Vector3 = h.a_plano(pie + Vector3(0, y, 0))
		q.z = 0.0
		if not (h.dentro(q + Vector3(0.36, 0, 0)) and h.dentro(q - Vector3(0.36, 0, 0))):
			return false
	return true


# ---------------------------------------------------------------- derrumbe

## El piso p no aguantó: él y todo lo de arriba se vienen abajo. Quedan muñones de pared y un montón de escombros.
func derrumbar(p: int, semilla: int) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	caido = p
	var base: float = p * 3.0
	var tope: float = obra.alto_total + 3.0
	var suelo: float = casa.global_position.y + base
	var medio := Vector3(obra.ancho / 2.0, (base + 1.9 + tope) / 2.0, obra.fondo / 2.0)
	agregar({"tipo": "caja", "q": p, "p": casa.global_transform * medio, "n": Vector3.UP, "e": casa.global_basis * Vector3(0, 0, -1),
		"r": 1.0, "s": azar.randi() & 0xffffff, "m": material, "f": (tope - base - 1.9) / 2.0,
		"caja": [obra.ancho / 2.0 + 2.0, obra.fondo / 2.0 + 2.0]})
	for w in obra.paredes[p]:
		var largo: float = w["b"] - w["a"]
		var trozos := maxi(1, roundi(largo / azar.randf_range(3.5, 5.5)))
		var en_x: bool = w["dir"] == "x"
		for k in trozos:
			var u: float = w["a"] + largo * (k + 0.5) / trozos
			var abajo: float = azar.randf_range(0.12, 0.75) if w["fuera"] else azar.randf_range(0.05, 0.4)
			agregar({"tipo": "valle", "q": p, "p": casa.global_transform * (Vector3(u, base + 1.0, w["k"]) if en_x else Vector3(w["k"], base + 1.0, u)),
				"n": casa.global_basis * (Vector3(0, 0, 1) if en_x else Vector3(1, 0, 0)), "r": 1.0, "s": azar.randi() & 0xffffff, "m": material,
				"f": (0.12 if w["fuera"] else 0.08) + 0.16, "l": bool(w["fuera"]), "valle": [largo / trozos / 2.0 + 0.03, suelo + abajo, suelo + 1.95]})


## Lo que falta en un cuarto (para habitacion.gd): [[centro en la casa, radio]]; radio -1 = no queda nada.
func rotos_en(hab: Dictionary) -> Array:
	var p: int = hab.get("piso", 0)
	if p >= caido:
		return [[Vector3.ZERO, -1.0]]
	var l := []
	var r := (hab["rect"] as Rect2)
	var inv := casa.global_transform.affine_inverse()
	for g: Dictionary in golpes:
		if not (g["tipo"] == "muro" and g["q"] == p) and not (g["tipo"] == "losa" and (g["q"] == p or g["q"] == p + 1)):
			continue
		var c: Vector3 = inv * (g["p"] as Vector3)
		if r.grow(g["r"]).has_point(Vector2(c.x, c.z)):
			l.append([Vector3(c.x, p * 3.0 + (0.6 if g["tipo"] == "muro" else 0.0), c.z), g["r"] * (1.15 if g["tipo"] == "muro" else 0.9)])
	for x: Array in barridos:
		if int(x[0]) == p and r.grow(x[2]).has_point(Vector2(x[1].x, x[1].z)):
			l.append([x[1], x[2]])
	return l


# ---------------------------------------------------------------- cuánto queda en pie

## Pared de fuera perdida en un piso: [metros perdidos, metros que había].
func perdida(p: int) -> Array:
	if not _puntos.has(p):
		var l := []
		for w in obra.paredes[p]:
			if w["fuera"]:
				var u: float = w["a"] + 0.125
				while u < w["b"]:
					l.append(casa.global_transform * (Vector3(u, p * 3.0 + 1.2, w["k"]) if w["dir"] == "x" else Vector3(w["k"], p * 3.0 + 1.2, u)))
					u += 0.25
		_puntos[p] = l
	var rotos := 0
	for q: Vector3 in _puntos[p]:
		for i in golpes.size():
			if golpes[i]["q"] == p and golpes[i]["tipo"] == "muro" and hoyos[i].dentro(hoyos[i].a_plano(q)):
				rotos += 1
				break
	return [rotos * 0.25, _puntos[p].size() * 0.25]


## ¿Hay un agujero en el suelo de ese piso, en ese punto del mundo?
func sin_suelo(punto: Vector3, p: int) -> bool:
	for i in golpes.size():
		if golpes[i]["tipo"] == "losa" and golpes[i]["q"] == p:
			var q: Vector3 = hoyos[i].a_plano(punto)
			q.z = 0.0
			if hoyos[i].dentro(q, -0.12):
				return true
	return false


func sin_techo(punto: Vector3) -> bool:
	return caido < EN_PIE or sin_suelo(punto, obra.pisos)


## Altura del suelo en ese punto, contando los agujeros de los pisos y los escombros (l = el punto en la casa).
func altura(punto: Vector3, l: Vector3) -> float:
	var y := l.y
	for vuelta in obra.pisos + 1:
		var i: int = obra.superficie(l.x, l.z, y)
		if i < 0:
			return 0.0
		var s: Dictionary = obra.superficies[i]
		var p: int = s["piso"]
		var h: float = obra.altura_en(s, l.x, l.z)
		if p > caido:
			y = caido * 3.0 + 0.1
		elif p >= 1 and not s["rampa"] and sin_suelo(punto, p):
			y = p * 3.0 - 1.4
		else:
			if p == caido:
				if s["rampa"]:  # (la escalera también se desarmó)
					h = minf(h, p * 3.0 + 0.35)
				h += monton(l)
			return casa.global_position.y + h
	return casa.global_position.y


## Lo que levantan los escombros del piso que se vino abajo (l = punto en la casa).
func monton(l: Vector3) -> float:
	if caido != 0:
		return 0.0
	var borde := minf(minf(l.x, obra.ancho - l.x), minf(l.z, obra.fondo - l.z))
	var sube := smoothstep(0.0, 2.6, borde)
	return sube * minf(1.0 + 0.3 * (obra.pisos - 1), 1.9) * (0.45 + 0.28 * sin(l.x * 0.9 + casa.indice) * cos(l.z * 0.8) + 0.12 * sin(l.x * 2.3) * sin(l.z * 2.1 + 1.0))
