extends Node3D
## TECHO de una casa: un tejado plano que cubre todas sus habitaciones y sus paredes.
##   - Desde arriba se ven los tejados de las casas; el de la casa en la que estás
##     (o el que te tapa) se esconde para que veas dentro.
##   - En primera persona se ve el techo de yeso desde dentro.
##   - La lluvia no atraviesa los tejados.

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const CorteCamara = preload("res://scripts/3d/corte_camara.gd")
const ALTO := 3.0  # a la altura de lo alto de las paredes (mundo_3d.ALTO_PARED)
const GROSOR := 0.14
const CAPA_TEJADO := 1 << 5  # capa 6: la cara de arriba; las lámparas de dentro no la alumbran (se colaba y salpicaba de naranja)
const CAPA_OCULTA := 1 << 19  # capa 20: la cámara no la dibuja (pero la lluvia sí choca)

var casillas := {}  # Vector2i -> true: casillas que cubre (habitaciones + paredes)
var interior := {}  # Vector2i -> true: solo las habitaciones (para saber si estás dentro)
var mat_arriba: Material
var mat_abajo: Material
var semilla := 0
var visto := true  # false = escondido desde arriba
var sombras := []  # [MeshInstance3D, sombra original, capa original]
## RENDIMIENTO: cajas "tapadoras" (oclusores) del tamaño del tejado. Godot no dibuja lo que queda
## completamente detrás de ellas (los muebles de dentro de las casas, vistos desde arriba).
var oclusores: Array[OccluderInstance3D] = []


func configurar(p_casillas: Dictionary, p_interior: Dictionary, p_mat_arriba: Material, p_mat_abajo: Material, p_semilla: int) -> void:
	casillas = p_casillas
	interior = p_interior
	mat_arriba = p_mat_arriba
	mat_abajo = p_mat_abajo
	semilla = p_semilla


func _ready() -> void:
	add_to_group("techos")
	set_process(false)
	var arriba := SurfaceTool.new()
	arriba.begin(Mesh.PRIMITIVE_TRIANGLES)
	var abajo := SurfaceTool.new()
	abajo.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y1 := ALTO + GROSOR
	var y0 := ALTO
	for c in casillas:
		var x0: float = c.x
		var z0: float = c.y
		var x1 := x0 + 1.0
		var z1 := z0 + 1.0
		# Cara de arriba (mira hacia arriba) y techo de abajo (mira hacia abajo)
		_quad(arriba, Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3.UP)
		_quad(abajo, Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3.DOWN)
		# Cantos donde se acaba el tejado
		if not casillas.has(c + Vector2i(0, -1)):
			_quad(arriba, Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3.FORWARD)
		if not casillas.has(c + Vector2i(0, 1)):
			_quad(arriba, Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Vector3.BACK)
		if not casillas.has(c + Vector2i(1, 0)):
			_quad(arriba, Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3.RIGHT)
		if not casillas.has(c + Vector2i(-1, 0)):
			_quad(arriba, Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3(x0, y0, z1), Vector3(x0, y0, z0), Vector3.LEFT)
	var mi_arriba := MeshInstance3D.new()
	arriba.generate_tangents()
	mi_arriba.mesh = arriba.commit()
	mi_arriba.material_override = mat_arriba
	mi_arriba.layers = CAPA_TEJADO
	add_child(mi_arriba)
	var mi_abajo := MeshInstance3D.new()
	abajo.generate_tangents()
	mi_abajo.mesh = abajo.commit()
	mi_abajo.material_override = mat_abajo
	mi_abajo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi_abajo)
	_detalles()
	for mi in find_children("*", "MeshInstance3D", true, false):
		sombras.append([mi, mi.cast_shadow, mi.layers])
	for r in rectangulos():
		var rect: Rect2i = r
		var caja := BoxOccluder3D.new()
		caja.size = Vector3(rect.size.x, GROSOR, rect.size.y)
		var oc := OccluderInstance3D.new()
		oc.occluder = caja
		oc.position = Vector3(rect.position.x + rect.size.x / 2.0, ALTO + GROSOR / 2.0, rect.position.y + rect.size.y / 2.0)
		add_child(oc)
		oclusores.append(oc)


## Esconde o enseña el tejado. Escondido no se dibuja ni hace sombra,
## pero la lluvia sigue parándose en él (así no llueve dentro de casa).
## `suave` = true se desvanece en un cuarto de segundo (fase 2 de la cámara);
## false lo esconde de golpe, como antes.
func poner_visto(si: bool, suave := false) -> void:
	if si == visto and is_equal_approx(_fundido, 0.0 if si else 1.0):
		return
	visto = si
	if suave:
		set_process(true)  # lo anima _process
	else:
		_aplicar(0.0 if si else 1.0)


var _fundido := 0.0  # 0 = se ve entero, 1 = escondido
const TIEMPO_FUNDIDO := 0.25


func _process(delta: float) -> void:
	var objetivo := 0.0 if visto else 1.0
	_aplicar(move_toward(_fundido, objetivo, delta / TIEMPO_FUNDIDO))
	if is_equal_approx(_fundido, objetivo):
		set_process(false)


func _aplicar(f: float) -> void:
	_fundido = f
	var escondido := f >= 1.0
	# Escondido del todo queda un fantasma casi invisible (corte_camara.gd, FANTASMA), sin sombra
	var fantasma := CorteCamara.cuanto_fantasma()
	var t := f * f * (3.0 - 2.0 * f) * (1.0 - fantasma)  # suave al principio y al final
	for s in sombras:
		var mi: MeshInstance3D = s[0]
		mi.layers = CAPA_OCULTA if escondido and fantasma <= 0.0 else s[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if escondido else s[1]
		mi.transparency = 0.0 if escondido and fantasma <= 0.0 else t
		CorteCamara.sin_nieve(mi, t > 0.0)
		CorteCamara.SombraJunta.revisar(mi)
	for oc in oclusores:
		oc.visible = not escondido  # tejado escondido: deja de tapar (se ve el interior)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	# Coordenadas de textura según la posición en el mundo (así no se notan las juntas)
	var uv := func(p: Vector3) -> Vector2:
		return Vector2(p.x + p.y, p.z + p.y) * 0.5
	for p in [a, b, c, a, c, d]:
		st.set_normal(normal)
		st.set_uv(uv.call(p))
		st.add_vertex(p)


## Cosas encima del tejado: chimeneas de ventilación, una máquina de aire y algún trasto.
func _detalles() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var lista := interior.keys()
	if lista.is_empty():
		return
	var metal := Atrezo.color(Color(0.5, 0.5, 0.52), 0.45, 0.6)
	var oxido := Atrezo.color(Color(0.45, 0.28, 0.18), 0.8, 0.2)
	var y := ALTO + GROSOR
	for i in clampi(lista.size() / 12, 1, 6):
		var c: Vector2i = lista[rnd.randi() % lista.size()]
		var pos := Vector3(c.x + rnd.randf_range(0.25, 0.75), y, c.y + rnd.randf_range(0.25, 0.75))
		match rnd.randi() % 3:
			0:  # tubo de ventilación con sombrerete
				Atrezo.cilindro(self, 0.07, 0.07, 0.4, pos + Vector3(0, 0.2, 0), metal)
				Atrezo.cilindro(self, 0.12, 0.12, 0.04, pos + Vector3(0, 0.42, 0), metal)
			1:  # máquina de aire acondicionado
				Atrezo.caja(self, Vector3(0.6, 0.4, 0.45), pos + Vector3(0, 0.2, 0), metal, Vector3(0, rnd.randf() * PI, 0))
				Atrezo.cilindro(self, 0.15, 0.15, 0.02, pos + Vector3(0, 0.41, 0), Atrezo.color(Color(0.15, 0.15, 0.15)))
			2:  # chapa oxidada suelta
				Atrezo.caja(self, Vector3(0.7, 0.02, 0.5), pos + Vector3(0, 0.02, 0), oxido, Vector3(rnd.randf_range(-0.05, 0.05), rnd.randf() * PI, 0))


## El tejado partido en pocos rectángulos (para que la lluvia choque con él).
func rectangulos() -> Array:
	var quedan := casillas.duplicate()
	var lista := []
	var orden := casillas.keys()
	orden.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	for c in orden:
		if not quedan.has(c):
			continue
		var ancho := 1
		while quedan.has(c + Vector2i(ancho, 0)):
			ancho += 1
		var alto := 1
		var sigue := true
		while sigue:
			for dx in ancho:
				if not quedan.has(c + Vector2i(dx, alto)):
					sigue = false
					break
			if sigue:
				alto += 1
		for dy in alto:
			for dx in ancho:
				quedan.erase(c + Vector2i(dx, dy))
		lista.append(Rect2i(c, Vector2i(ancho, alto)))
	return lista


## ¿Está esta casilla bajo este tejado (dentro de la casa)?
func cubre(c: Vector2i) -> bool:
	return casillas.has(c)
