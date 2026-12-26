extends Node3D
## TECHO AUTOMÁTICO de lo que construyes (P3-55).
## Cuando cierras un recinto con paredes (muros de tablas, muros de chapa, puertas, hormigón...),
## aparece solo un techo encima. Es de tablones si la mayoría de las paredes son de madera,
## y de chapa ondulada si son de chapa. Si quitas o rompen una pared, el techo desaparece.
## Como los tejados de las casas: desde arriba se esconde cuando entras, y te protege
## de la lluvia ácida (cuentas como "a cubierto").
##
## Cómo sabe si está cerrado: cada pared es una línea que va por el centro de su casilla
## (recta, o en L en las esquinas). Se divide el suelo en cuadraditos de medio metro y se
## "rellena" desde dentro: si el relleno no se escapa (y no es muy grande), está cerrado.
## No se guarda en la partida: al cargar, se vuelve a calcular con las paredes.

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const CorteCamara = preload("res://scripts/3d/corte_camara.gd")
const DatosConstrucciones = preload("res://datos/construcciones.gd")
const ALTO := 2.6  # a la altura de lo alto de los muros
const GROSOR := 0.08
const MAX_CUADRADITOS := 1600  # 20 × 20 casillas como mucho (más grande no se techa)
const CAPA_OCULTA := 1 << 19

var tipo := "madera"  # "madera" o "chapa"
var subs := {}  # Vector2i (cuadraditos de medio metro) -> true
var casillas := {}  # casillas cubiertas del todo
var clave := ""
var visto := true
var sombras := []


func es_obra() -> bool:
	return true


func cubre(c: Vector2i) -> bool:
	return casillas.has(c)


func poner_visto(si: bool) -> void:
	if si == visto:
		return
	visto = si
	for s in sombras:
		var mi: MeshInstance3D = s[0]
		# Escondido queda un fantasma casi invisible (corte_camara.gd, FANTASMA), sin sombra
		var fantasma := CorteCamara.cuanto_fantasma()
		mi.layers = 1 if si or fantasma > 0.0 else CAPA_OCULTA
		mi.transparency = 0.0 if si else 1.0 - fantasma
		CorteCamara.sin_nieve(mi, not si)
		mi.cast_shadow = s[1] if si else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		CorteCamara.SombraJunta.revisar(mi)


func configurar(p_subs: Dictionary, p_tipo: String) -> void:
	subs = p_subs
	tipo = p_tipo
	var lista := subs.keys()
	lista.sort()
	clave = str(lista)
	for s in subs:
		var c := Vector2i(floori(s.x / 2.0), floori(s.y / 2.0))
		var base := c * 2
		if subs.has(base) and subs.has(base + Vector2i(1, 0)) and subs.has(base + Vector2i(0, 1)) and subs.has(base + Vector2i(1, 1)):
			casillas[c] = true


func _ready() -> void:
	add_to_group("techos")
	add_to_group("techos_obra")
	var mat: StandardMaterial3D
	if tipo == "chapa":
		mat = Atrezo.mat("chapa_oxidada", Color.WHITE, 0.9).duplicate()
	else:
		mat = Atrezo.mat("madera_suelo", Color(0.85, 0.72, 0.58), 1.0).duplicate()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y1 := ALTO + GROSOR
	var y0 := ALTO
	for s in subs:
		var x0: float = s.x * 0.5
		var z0: float = s.y * 0.5
		var x1 := x0 + 0.5
		var z1 := z0 + 0.5
		_quad(st, Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3.UP)
		_quad(st, Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3.DOWN)
		if not subs.has(s + Vector2i(0, -1)):
			_quad(st, Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3.FORWARD)
		if not subs.has(s + Vector2i(0, 1)):
			_quad(st, Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Vector3.BACK)
		if not subs.has(s + Vector2i(1, 0)):
			_quad(st, Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3.RIGHT)
		if not subs.has(s + Vector2i(-1, 0)):
			_quad(st, Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3(x0, y0, z1), Vector3(x0, y0, z0), Vector3.LEFT)
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)
	_vigas(mat)
	for m in find_children("*", "MeshInstance3D", true, false):
		sombras.append([m, m.cast_shadow])


## Vigas por debajo (cada metro), para que desde dentro se vea un techo de verdad.
func _vigas(_mat: Material) -> void:
	var madera := Atrezo.mat("madera_mueble", Color(0.55, 0.4, 0.28), 1.5)
	var hierro := Atrezo.color(Color(0.3, 0.3, 0.32), 0.5, 0.6)
	var viga: Material = hierro if tipo == "chapa" else madera
	var filas := {}  # z de cada fila de casillas -> [x mínima, x máxima]
	for c in casillas:
		var f: Array = filas.get(c.y, [c.x, c.x])
		filas[c.y] = [mini(f[0], c.x), maxi(f[1], c.x)]
	for z in filas:
		var f: Array = filas[z]
		var largo: float = f[1] - f[0] + 1.0
		Atrezo.caja(self, Vector3(largo, 0.1, 0.08), Vector3(f[0] + largo / 2.0, ALTO - 0.05, z + 0.5), viga)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	var giro := tipo == "chapa"  # las ondas de la chapa van en el otro sentido
	for p in [a, b, c, a, c, d]:
		st.set_normal(normal)
		st.set_uv(Vector2(p.z + p.y, p.x + p.y) * 0.6 if giro else Vector2(p.x + p.y, p.z + p.y) * 0.6)
		st.add_vertex(p)


# ---------------------------------------------------------------- buscar recintos cerrados

## ¿Esta pieza cuenta como pared para cerrar un recinto? (las vallas no: son bajas)
static func es_barrera(p: Node3D) -> bool:
	var d: Dictionary = DatosConstrucciones.PIEZAS[p.pieza]
	if d.get("saltable", false) or d.get("sin_choque", false):
		return false
	return d.get("esquina", false) or d.get("macizo", false) or p.pieza in ["puerta", "puerta_blindada"]


## Hacia dónde salen las líneas de pared desde el centro de esa casilla ([] si no hay pared).
static func _brazos(mundo: Node, c: Vector2i, cache: Dictionary) -> Array:
	if cache.has(c):
		return cache[c]
	var todos := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	var lista := []
	var p: Node3D = mundo.construccion_en(c, 0.0)
	if p and es_barrera(p):
		for d in todos:
			if p.llega_a(d):
				lista.append(d)
	elif mundo.rejilla.is_in_boundsv(c) and mundo._letra(c.x, c.y) in "#OD":
		lista = todos  # pared, ventana o puerta de una casa: maciza
	cache[c] = lista
	return lista


## ¿Hay pared entre el cuadradito "s" y el de al lado (s + e)?
static func _cortado(mundo: Node, s: Vector2i, e: Vector2i, cache: Dictionary) -> bool:
	# El borde que se cruza va de "a" a "b" (en medios metros)
	var a: Vector2i
	var vertical := e.y == 0
	if e == Vector2i(1, 0):
		a = s + Vector2i(1, 0)
	elif e == Vector2i(-1, 0):
		a = s
	elif e == Vector2i(0, 1):
		a = s + Vector2i(0, 1)
	else:
		a = s
	var b := a + (Vector2i(0, 1) if vertical else Vector2i(1, 0))
	# Las paredes van por los centros de las casillas (coordenadas impares)
	var centro: Vector2i
	var otro: Vector2i
	if posmod(a.x, 2) == 1 and posmod(a.y, 2) == 1:
		centro = a
		otro = b
	elif posmod(b.x, 2) == 1 and posmod(b.y, 2) == 1:
		centro = b
		otro = a
	else:
		return false  # es un borde entre casillas: ahí nunca hay pared
	var c := Vector2i(floori((centro.x - 1) / 2.0), floori((centro.y - 1) / 2.0))
	return (otro - centro) in _brazos(mundo, c, cache)


## Rellena desde el cuadradito "inicio". Devuelve los cuadraditos si está cerrado, o {} si se escapa.
static func _rellenar(mundo: Node, inicio: Vector2i, cache: Dictionary, vistos: Dictionary) -> Dictionary:
	var region := {inicio: true}
	var pendientes := [inicio]
	var escapa := false
	while not pendientes.is_empty():
		var s: Vector2i = pendientes.pop_back()
		vistos[s] = true
		for e in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var v: Vector2i = s + e
			if region.has(v) or _cortado(mundo, s, e, cache):
				continue
			region[v] = true
			if region.size() > MAX_CUADRADITOS:
				escapa = true
				break
			pendientes.append(v)
		if escapa:
			break
	if escapa:
		for s in region:
			vistos[s] = true
		return {}
	return region


## Mira si los cambios en esas casillas han cerrado (o abierto) algún recinto, y pone o quita techos.
static func revisar(mundo: Node, cambiadas: Array) -> void:
	var cache := {}
	var semillas := []
	var quitar := []
	for t in mundo.get_tree().get_nodes_in_group("techos_obra"):
		for c in cambiadas:
			var cerca := false
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var v: Vector2i = c + Vector2i(dx, dy)
					var base := v * 2
					if t.subs.has(base) or t.subs.has(base + Vector2i(1, 1)) or t.subs.has(base + Vector2i(1, 0)) or t.subs.has(base + Vector2i(0, 1)):
						cerca = true
			if cerca and not t in quitar:
				quitar.append(t)
	for t in quitar:
		semillas.append(t.subs.keys()[0])
	for c in cambiadas:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var base: Vector2i = (c + Vector2i(dx, dy)) * 2
				for k in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
					semillas.append(base + k)
	var nuevas := []
	var vistos := {}
	for s in semillas:
		if vistos.has(s):
			continue
		var region := _rellenar(mundo, s, cache, vistos)
		if region.size() < 4:
			continue
		if _dentro_de_casa(mundo, region):
			continue
		nuevas.append(region)
	# Quitar los que ya no valen y poner los nuevos (si es el mismo, se deja como está)
	var claves_nuevas := {}
	for r in nuevas:
		var l: Array = r.keys()
		l.sort()
		claves_nuevas[str(l)] = r
	for t in quitar:
		if claves_nuevas.has(t.clave):
			claves_nuevas.erase(t.clave)
		else:
			t.remove_from_group("techos")
			t.remove_from_group("techos_obra")
			t.queue_free()
	for k in claves_nuevas:
		var r: Dictionary = claves_nuevas[k]
		var techo := Node3D.new()
		techo.set_script(load("res://scripts/3d/techo_obra.gd"))
		techo.configurar(r, _material(mundo, r))
		mundo.add_child(techo)
		if mundo.has_method("techo_nuevo"):
			mundo.techo_nuevo(techo)


## Si el recinto está dentro de una casa del barrio (que ya tiene su tejado), no se techa otra vez.
static func _dentro_de_casa(mundo: Node, region: Dictionary) -> bool:
	for s in region:
		var c := Vector2i(floori(s.x / 2.0), floori(s.y / 2.0))
		if mundo.rejilla.is_in_boundsv(c) and mundo._letra(c.x, c.y) in mundo.INTERIOR and mundo._letra(c.x, c.y) != "D":
			return true
	return false


## Madera o chapa: según de qué son la mayoría de paredes que lo rodean.
static func _material(mundo: Node, region: Dictionary) -> String:
	var chapa := 0
	var madera := 0
	var vistas := {}
	for s in region:
		var c := Vector2i(floori(s.x / 2.0), floori(s.y / 2.0))
		if vistas.has(c):
			continue
		vistas[c] = true
		var p: Node3D = mundo.construccion_en(c, 0.0)
		if p == null or not es_barrera(p):
			continue
		if p.pieza in ["chapa", "hormigon", "puerta_blindada"]:
			chapa += 1
		else:
			madera += 1
	return "chapa" if chapa > madera else "madera"
