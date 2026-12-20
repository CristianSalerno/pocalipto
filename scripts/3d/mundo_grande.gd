extends Node3D
## MUNDO GRANDE (unos 10 × 10 km): el barrio está en el centro y alrededor hay campo abierto
## que se va creando a trozos ("parcelas" de 64 × 64 m) según te mueves, y se borra al alejarte.
## Siempre sale igual para el mismo número de mapa.
##
## Biomas (zonas):
##   - bosque: pinos y árboles muy juntos, suelo oscuro
##   - pradera: hierba, algún árbol suelto, arbustos y rocas
##   - campo de cultivo: hileras amarillas, sin árboles
##   - secarral: tierra seca, árboles muertos y rocas
##   - lago: agua. En la orilla es poco honda y se puede entrar (los infectados no); hacia el
##     centro baja hasta 3,5 m y ya no se pasa (ver scripts/3d/agua.gd).
## Además hay carreteras que salen del barrio (las del mapa) y siguen kilómetros, con coches
## abandonados y cabañas en ruinas por el camino.
## Los árboles del bosque también se pueden talar (E).

const CorteCamara = preload("res://scripts/3d/corte_camara.gd")
const Agua = preload("res://scripts/3d/agua.gd")
const TAM := 64.0  # metros de cada parcela
const RADIO := 4  # parcelas que se ven alrededor (4 → 9 × 9 parcelas, unos 600 m)
const RADIO_FISICA := 1  # parcelas con choques (árboles, agua, cabañas)
const MEDIO_MUNDO := 5000.0  # 5 km hacia cada lado desde el centro del barrio
const ANCHO_CARRETERA := 7.0

var mundo: Node  # el mundo del barrio (mundo_3d.gd)
var semilla := 1
var centro := Vector3.ZERO  # centro del barrio
var barrio := Rect2()  # zona del barrio (ahí no se crea campo)
var carreteras_x: Array[float] = []  # carreteras que van de oeste a este (su z)
var carreteras_z: Array[float] = []  # carreteras que van de norte a sur (su x)
var parcelas := {}  # Vector2i -> Node3D
var gente := {}  # Vector2i -> infectados y supervivientes que salieron en esa parcela
const INFECTADOS_CAMPO_MAX := 18  # como mucho, a la vez, por el campo
var con_fisica := {}  # Vector2i -> Node3D (los choques de esa parcela)
var arboles_talados := {}  # "x,z" -> true (para que no vuelvan a salir)
var reservas: Array[Rect2] = []  # zonas sin árboles (la fábrica...)
var bosques: Array[Rect2] = []  # zonas que siempre son bosque (el camino de la bici)
var camino: PackedVector2Array = []  # sendero de tierra (x, z) por el bosque
var _nodos_camino: Array[Node3D] = []  # lo que dibuja el sendero (viejo y nuevo)
var _ruido_bioma := FastNoiseLite.new()
var _ruido_humedad := FastNoiseLite.new()
var _ruido_detalle := FastNoiseLite.new()
var _ultima := Vector2i(999999, 999999)
var _pendientes: Array[Vector2i] = []
var _mallas := {}
var _arriba := false
var _materiales_arbol: Array[ShaderMaterial] = []  # árboles, arbustos y rocas (con el círculo transparente)
var _cache := {}  # lo que hay en cada parcela (para no calcularlo dos veces)
var _mat_suelo: StandardMaterial3D
var _mat_agua: StandardMaterial3D
var _mat_asfalto: Material
var _mat_raya: StandardMaterial3D
var _mat_madera: Material
var _mat_teja: Material


func configurar(p_mundo: Node, p_semilla: int, tam_barrio: Vector2i) -> void:
	mundo = p_mundo
	semilla = p_semilla
	barrio = Rect2(-2, -2, tam_barrio.x + 4, tam_barrio.y + 4)
	centro = Vector3(tam_barrio.x / 2.0, 0, tam_barrio.y / 2.0)
	_ruido_bioma.seed = semilla
	_ruido_bioma.frequency = 0.0022
	_ruido_bioma.fractal_octaves = 3
	_ruido_humedad.seed = semilla + 11
	_ruido_humedad.frequency = 0.0016
	_ruido_detalle.seed = semilla + 23
	_ruido_detalle.frequency = 0.05
	_materiales()
	_mallas_de_arboles()
	_buscar_carreteras(tam_barrio)
	_crear_bordes()
	# Al encender o apagar el agua nueva, se rehacen los choques de las parcelas cercanas
	Fisica.cambiada.connect(func(clave, _v):
		if clave == "agua":
			for c in con_fisica.keys():
				con_fisica[c].queue_free()
				con_fisica[c] = _crear_fisica(c))


func _materiales() -> void:
	var Atrezo = load("res://scripts/3d/atrezo.gd")
	_mat_suelo = Atrezo.mat("hierba", Color.WHITE, 0.22, true).duplicate()
	_mat_suelo.vertex_color_use_as_albedo = true  # cada bioma tiñe la hierba de su color
	_mat_suelo.vertex_color_is_srgb = true
	_mat_agua = StandardMaterial3D.new()
	_mat_agua.albedo_color = Color(0.16, 0.3, 0.34, 0.9)
	_mat_agua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_agua.metallic = 0.15
	_mat_agua.roughness = 0.04
	_mat_agua.metallic_specular = 0.9
	_mat_agua.rim_enabled = true
	_mat_agua.rim = 0.6
	_mat_agua.rim_tint = 0.8
	_mat_asfalto = Atrezo.mat("asfalto", Color.WHITE, 0.25, true) if ResourceLoader.exists("res://assets/texturas/asfalto.png") else Atrezo.color(Color(0.18, 0.18, 0.19), 0.9)
	_mat_raya = StandardMaterial3D.new()
	_mat_raya.albedo_color = Color(0.85, 0.75, 0.4)
	_mat_madera = Atrezo.color(Color(0.36, 0.27, 0.19), 0.95)
	_mat_teja = Atrezo.color(Color(0.25, 0.2, 0.18), 0.9)


## Las carreteras del barrio que llegan al borde siguen por el campo.
func _buscar_carreteras(tam: Vector2i) -> void:
	var mapa: Array = mundo.MAPA
	for y in mapa.size():
		var fila: String = mapa[y]
		if fila.length() > 0 and (fila[0] == "=" or fila[fila.length() - 1] == "="):
			if carreteras_x.is_empty() or absf(carreteras_x[-1] - (y + 0.5)) > 1.5:
				carreteras_x.append(y + 0.5)
	for x in tam.x:
		var arriba: String = mapa[0][x] if x < mapa[0].length() else " "
		var abajo: String = mapa[mapa.size() - 1][x] if x < mapa[mapa.size() - 1].length() else " "
		if arriba == "=" or abajo == "=":
			if carreteras_z.is_empty() or absf(carreteras_z[-1] - (x + 0.5)) > 1.5:
				carreteras_z.append(x + 0.5)
	# Si el barrio no tiene ninguna, una carretera de este a oeste por el sur
	if carreteras_x.is_empty():
		carreteras_x.append(tam.y + 8.5)
	# Y siempre una que va hacia el norte, por si acaso
	if carreteras_z.is_empty():
		carreteras_z.append(tam.x + 30.5)
	# Centro de cada carretera: las de varias filas se juntan en una
	for i in carreteras_x.size():
		carreteras_x[i] = _centro_carretera_fila(carreteras_x[i], mapa)


func _centro_carretera_fila(z: float, mapa: Array) -> float:
	var y := floori(z)
	var arriba := y
	var abajo := y
	while arriba > 0 and _letra(mapa, 0, arriba - 1) == "=":
		arriba -= 1
	while abajo < mapa.size() - 1 and _letra(mapa, 0, abajo + 1) == "=":
		abajo += 1
	return (arriba + abajo + 1) / 2.0


func _letra(mapa: Array, x: int, y: int) -> String:
	if y < 0 or y >= mapa.size():
		return " "
	var fila: String = mapa[y]
	return fila[x] if x < fila.length() else " "


## Paredes invisibles al final del mundo (a 5 km del barrio).
func _crear_bordes() -> void:
	for lado in 4:
		var limite := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		var horizontal := lado < 2
		caja.size = Vector3(MEDIO_MUNDO * 2.0 + 2.0, 6, 1) if horizontal else Vector3(1, 6, MEDIO_MUNDO * 2.0 + 2.0)
		forma.shape = caja
		limite.add_child(forma)
		var signo := -1.0 if lado % 2 == 0 else 1.0
		limite.position = centro + (Vector3(0, 3, signo * MEDIO_MUNDO) if horizontal else Vector3(signo * MEDIO_MUNDO, 3, 0))
		add_child(limite)


# ---------------------------------------------------------------- qué hay en cada sitio

## El bioma de un punto: "bosque", "pradera", "campo", "secarral" o "lago".
func bioma(x: float, z: float) -> String:
	for r in bosques:
		if r.has_point(Vector2(x, z)):
			return "bosque"
	var lejos := Vector2(x - centro.x, z - centro.z).length()
	var b := _ruido_bioma.get_noise_2d(x, z)
	var h := _ruido_humedad.get_noise_2d(x, z)
	if lejos < 70.0:
		b *= lejos / 70.0  # alrededor del barrio, campo abierto
	if b < -0.42 and lejos > 120.0:
		return "lago"
	if b > 0.18:
		return "bosque"
	if h < -0.25:
		return "secarral"
	if h > 0.22 and b < 0.05:
		return "campo"
	return "pradera"


# ---------------------------------------------------------------- lagos (profundidad)

const LAGO_HONDO := 3.5  # metros en el centro de un lago
const LAGO_ORILLA := 0.08  # cuánto ruido hace falta para llegar a lo más hondo (más = orilla más larga)
const LAGO_AGUA_Y := -0.1  # altura del agua de los lagos (algo por debajo del suelo seco)
const SUELO_Y := -0.04  # altura del suelo del campo


## Profundidad del fondo del lago (0 fuera del lago). Sube suave hacia la orilla.
func hondura_lago(x: float, z: float) -> float:
	if Vector2(x - centro.x, z - centro.z).length() <= 120.0:
		return 0.0
	var falta := -0.42 - _ruido_bioma.get_noise_2d(x, z)
	if falta <= 0.0:
		return 0.0
	return LAGO_HONDO * smoothstep(0.0, LAGO_ORILLA, falta)


## Para agua.gd: Vector2(profundidad del agua, altura del fondo). Sin agua: (0, 0).
func agua_en(x: float, z: float) -> Vector2:
	var fondo := SUELO_Y - hondura_lago(x, z)
	var hondo := LAGO_AGUA_Y - fondo
	if hondo <= 0.0:
		return Vector2.ZERO
	return Vector2(hondo, fondo)


func _color_bioma(nombre: String, x: float, z: float) -> Color:
	var d := _ruido_detalle.get_noise_2d(x, z) * 0.08
	match nombre:
		"bosque": return Color(0.55 + d, 0.62 + d, 0.42 + d)
		"campo":
			var hilera := 0.06 if fmod(absf(x), 3.0) < 1.2 else 0.0  # surcos
			return Color(1.15 + d - hilera, 1.0 + d - hilera, 0.55 + d)
		"secarral": return Color(1.05 + d, 0.88 + d, 0.7 + d)
		"lago":  # orilla de arena que se vuelve barro oscuro con algas al ir hondo
			var h := hondura_lago(x, z)
			return Color(0.9, 0.82, 0.62).lerp(Color(0.42, 0.44, 0.3), smoothstep(0.05, 1.2, h)).lerp(Color(0.2, 0.24, 0.17), smoothstep(1.2, 3.0, h))
	if _ruido_bioma.get_noise_2d(x, z) < -0.36 and Vector2(x - centro.x, z - centro.z).length() > 120.0:
		return Color(1.05 + d, 0.95 + d, 0.72 + d)  # cerca del lago: arena y barro
	return Color(1.0 + d, 1.0 + d, 0.92 + d)


func en_carretera(x: float, z: float, margen := 0.0) -> bool:
	for cz in carreteras_x:
		if absf(z - cz) < ANCHO_CARRETERA / 2.0 + margen:
			return true
	for cx in carreteras_z:
		if absf(x - cx) < ANCHO_CARRETERA / 2.0 + margen:
			return true
	return false


# ---------------------------------------------------------------- crear y borrar parcelas

func _process(_delta: float) -> void:
	if mundo == null or mundo.jugador == null:
		return
	var p: Vector3 = mundo.jugador.global_position
	var aqui := Vector2i(floori(p.x / TAM), floori(p.z / TAM))
	if aqui != _ultima:
		_ultima = aqui
		_pendientes.clear()
		# Las más cercanas primero
		var lista: Array[Vector2i] = []
		for dz in range(-RADIO, RADIO + 1):
			for dx in range(-RADIO, RADIO + 1):
				lista.append(aqui + Vector2i(dx, dz))
		lista.sort_custom(func(a, b): return (a - aqui).length_squared() < (b - aqui).length_squared())
		for c in lista:
			if not parcelas.has(c) and _dentro_del_mundo(c):
				_pendientes.append(c)
		var repartir: bool = Reparto.activo()
		# Borrar las lejanas
		for c in parcelas.keys():
			if absi(c.x - aqui.x) > RADIO + 1 or absi(c.y - aqui.y) > RADIO + 1:
				if repartir:
					Reparto.borrar(parcelas[c])
				else:
					parcelas[c].queue_free()
				parcelas.erase(c)
				_quitar_gente(c)
		for c in con_fisica.keys():
			if absi(c.x - aqui.x) > RADIO_FISICA or absi(c.y - aqui.y) > RADIO_FISICA:
				if repartir:
					Reparto.borrar(con_fisica[c])
				else:
					con_fisica[c].queue_free()
				con_fisica.erase(c)
		for dz in range(-RADIO_FISICA, RADIO_FISICA + 1):
			for dx in range(-RADIO_FISICA, RADIO_FISICA + 1):
				var c := aqui + Vector2i(dx, dz)
				if not con_fisica.has(c) and _dentro_del_mundo(c):
					if repartir:
						# Los choques son lo más urgente (que no atravieses un árbol), pero tampoco de golpe
						con_fisica[c] = null
						Reparto.encargar(_fisica_encargada.bind(c), Reparto.URGENTE + (dx * dx + dz * dz) * 0.01)
					else:
						con_fisica[c] = _crear_fisica(c)
		if repartir:
			for c in _pendientes:
				parcelas[c] = null  # apartada: ya está encargada
				if Ajustes.con_ahorro("campo_hilos"):
					_lanzar_calculo(c)  # R-03: se calcula en otro hilo y luego se engancha
				else:
					Reparto.encargar(_parcela_encargada.bind(c), Reparto.NORMAL + (c - aqui).length_squared() * 0.01)
			_pendientes.clear()
	_recoger_calculos()
	# Una o dos parcelas por fotograma, para que no dé tirones (sin el reparto)
	for i in 2:
		if _pendientes.is_empty():
			break
		var c: Vector2i = _pendientes.pop_front()
		if not parcelas.has(c):
			parcelas[c] = _crear_parcela(c)


## Las parcelas y los choques encargados al Reparto: solo se crean si siguen haciendo falta
## (si vas muy rápido, puede que ya te hayas alejado).
func _parcela_encargada(c: Vector2i, datos := {}) -> void:
	if parcelas.has(c) and parcelas[c] == null:
		parcelas[c] = _crear_parcela(c, datos)


func _fisica_encargada(c: Vector2i) -> void:
	if con_fisica.has(c) and con_fisica[c] == null:
		con_fisica[c] = _crear_fisica(c)


## Materiales que pueden salir más tarde aunque al empezar no los use nadie (R-02: se preparan
## en la pantalla de carga, ver precalentar.gd).
func materiales_para_precalentar() -> Array:
	return [_mat_suelo, _mat_agua, _mat_asfalto, _mat_raya, _mat_madera, _mat_teja] + _materiales_arbol


func _dentro_del_mundo(c: Vector2i) -> bool:
	var medio := Vector2((c.x + 0.5) * TAM - centro.x, (c.y + 0.5) * TAM - centro.z)
	return absf(medio.x) < MEDIO_MUNDO + TAM and absf(medio.y) < MEDIO_MUNDO + TAM


## Crea todo ya (sin esperar a los fotogramas): para las pruebas y al empezar.
func crear_todo_ya() -> void:
	_process(0.0)
	_recoger_calculos(true)  # espera a todos los cálculos (cada uno se espera UNA sola vez)
	Reparto.terminar_todo()
	while not _pendientes.is_empty():
		var c: Vector2i = _pendientes.pop_front()
		if not parcelas.has(c):
			parcelas[c] = _crear_parcela(c)


func _azar_de(c: Vector2i, extra := 0) -> RandomNumberGenerator:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = hash(Vector3i(c.x, c.y, semilla + extra))
	return rnd


## Árboles, piedras, cabañas... de una parcela (siempre los mismos).
func _cosas_de(c: Vector2i) -> Dictionary:
	if _cache.has(c):
		return _cache[c]
	if _cache.size() > 400:
		_cache.clear()
	var cosas := _calcular_cosas(c, arboles_talados)
	_cache[c] = cosas
	return cosas


## Lo mismo, sin tocar la caché (se puede llamar desde un hilo aparte, ver R-03 más abajo).
func _calcular_cosas(c: Vector2i, talados: Dictionary) -> Dictionary:
	var rnd := _azar_de(c)
	var cosas := {"pino": [], "arbol": [], "muerto": [], "arbusto": [], "roca": [], "cabana": [], "coche": [], "bici": []}
	var origen := Vector2(c.x * TAM, c.y * TAM)
	var paso := 3.2
	var y := 0.0
	while y < TAM:
		var x := 0.0
		while x < TAM:
			var px := origen.x + x + rnd.randf_range(0.0, paso)
			var pz := origen.y + y + rnd.randf_range(0.0, paso)
			x += paso
			if barrio.grow(6.0).has_point(Vector2(px, pz)) or en_carretera(px, pz, 2.5) or _reservado(px, pz) or _en_camino(px, pz, 2.6):
				continue
			if talados.has("%d,%d" % [roundi(px * 10), roundi(pz * 10)]):
				continue
			var b := bioma(px, pz)
			var tirada := rnd.randf()
			var punto := Vector3(px, 0, pz)
			match b:
				"bosque":
					if tirada < 0.42:
						cosas["pino" if rnd.randf() < 0.65 else "arbol"].append(punto)
					elif tirada < 0.5:
						cosas["arbusto"].append(punto)
				"pradera":
					if tirada < 0.025:
						cosas["arbol"].append(punto)
					elif tirada < 0.07:
						cosas["arbusto"].append(punto)
					elif tirada < 0.08:
						cosas["roca"].append(punto)
				"secarral":
					if tirada < 0.02:
						cosas["muerto"].append(punto)
					elif tirada < 0.04:
						cosas["roca"].append(punto)
				"campo":
					pass
		y += paso
	# Una cabaña en ruinas de vez en cuando (no en bosque cerrado ni en el lago)
	var sitio := origen + Vector2(rnd.randf_range(12, TAM - 12), rnd.randf_range(12, TAM - 12))
	if rnd.randf() < 0.18 and bioma(sitio.x, sitio.y) in ["pradera", "secarral", "campo"] and not en_carretera(sitio.x, sitio.y, 6.0) and not barrio.grow(20).has_point(sitio) and not _reservado(sitio.x, sitio.y, 10.0):
		cosas["cabana"].append([Vector3(sitio.x, 0, sitio.y), rnd.randf_range(0, TAU)])
	# Coches abandonados en el arcén
	for cz in carreteras_x:
		if cz >= origen.y and cz < origen.y + TAM and rnd.randf() < 0.22:
			var cx := origen.x + rnd.randf_range(8, TAM - 8)
			if not barrio.grow(12).has_point(Vector2(cx, cz)) and not _reservado(cx, cz, 6.0):
				cosas["coche"].append([Vector3(cx, 0, cz + (ANCHO_CARRETERA / 2.0 - 1.2) * (1 if rnd.randf() < 0.5 else -1)), -PI / 2.0 + rnd.randf_range(-0.25, 0.25)])
	# Bicis abandonadas: tiradas en el arcén, o apoyadas contra la pared de atrás de una cabaña.
	# Cada una: [posición, giro, apoyada (ángulo), tirada (lado)]
	for cz in carreteras_x:
		if cz >= origen.y and cz < origen.y + TAM and rnd.randf() < 0.12:
			var bx := origen.x + rnd.randf_range(6, TAM - 6)
			var bz := cz + (ANCHO_CARRETERA / 2.0 + 0.9) * (1 if rnd.randf() < 0.5 else -1)
			if not barrio.grow(12).has_point(Vector2(bx, bz)) and not _reservado(bx, bz, 4.0) and bioma(bx, bz) != "lago":
				cosas["bici"].append([Vector3(bx, 0, bz), rnd.randf_range(0, TAU), 0.0, 1.0 if rnd.randf() < 0.5 else -1.0])
	for cabana in cosas["cabana"]:
		if rnd.randf() < 0.5:
			var giro_c: float = cabana[1]
			var base := Basis(Vector3.UP, giro_c)
			var pos: Vector3 = cabana[0] + base * Vector3(rnd.randf_range(-1.4, 1.4), 0, -2.0 - 0.075 - 0.3)
			var giro := giro_c + (PI / 2.0 if rnd.randf() < 0.5 else -PI / 2.0)
			var izquierda := Basis(Vector3.UP, giro) * Vector3(-1, 0, 0)
			var hacia := base * Vector3(0, 0, 1)  # hacia la pared
			cosas["bici"].append([pos, giro, 0.3 * signf(izquierda.dot(hacia)), 0.0])
	return cosas


func _crear_parcela(c: Vector2i, datos := {}) -> Node3D:
	var nodo := Node3D.new()
	nodo.name = "Parcela_%d_%d" % [c.x, c.y]
	add_child(nodo)
	var origen := Vector3(c.x * TAM, 0, c.y * TAM)
	if datos.is_empty():
		_crear_suelo(nodo, origen)
		_crear_agua(nodo, origen, c)
		_crear_carreteras(nodo, origen)
	else:
		# R-03: lo caro (ruido, colores del suelo, sitio de cada árbol) ya se calculó en un hilo aparte
		_poner_malla(nodo, datos["suelo"], _mat_suelo)
		if datos["agua"]:
			_poner_malla(nodo, datos["agua"], _mat_agua)
		for t in datos["asfalto"]:
			var mi := MeshInstance3D.new()
			var plano := PlaneMesh.new()
			plano.size = t.size
			mi.mesh = plano
			mi.material_override = _mat_asfalto
			mi.position = Vector3(t.get_center().x, 0.0, t.get_center().y)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			nodo.add_child(mi)
		if datos["rayas"]:
			_poner_malla(nodo, datos["rayas"], _mat_raya)
		_cache[c] = datos["cosas"]
	var cosas: Dictionary = datos["cosas"] if not datos.is_empty() else _cosas_de(c)
	var transformadas: Dictionary = datos.get("arboles", {})
	var rnd := _azar_de(c, 5)
	for tipo in ["pino", "arbol", "muerto", "arbusto", "roca"]:
		var lista: Array = cosas[tipo]
		if lista.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _mallas[tipo]
		mm.instance_count = lista.size()
		if transformadas.has(tipo):
			mm.buffer = transformadas[tipo]
		else:
			for i in lista.size():
				var esc := rnd.randf_range(0.8, 1.3)
				var t := Transform3D(Basis(Vector3.UP, rnd.randf_range(0, TAU)).scaled(Vector3.ONE * esc), lista[i])
				mm.set_instance_transform(i, t)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if tipo != "arbusto" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = TAM * (RADIO + 0.5)
		nodo.add_child(mmi)
	for cabana in cosas["cabana"]:
		_crear_cabana(nodo, cabana[0], cabana[1])
	_poner_gente(c, origen)
	# Los coches abandonados se quedan aunque te alejes (por si te llevas uno)
	for coche in cosas["coche"]:
		if Reparto.activo():
			Reparto.encargar(_coche_abandonado.bind(coche[0], coche[1]), Reparto.por_distancia(Reparto.NORMAL, coche[0], mundo.jugador))
		else:
			_coche_abandonado(coche[0], coche[1])
	# Las bicis abandonadas, igual: se quedan aunque te alejes
	for b in cosas.get("bici", []):
		if Reparto.activo():
			Reparto.encargar(_bici_abandonada.bind(b), Reparto.por_distancia(Reparto.NORMAL, b[0], mundo.jugador))
		else:
			_bici_abandonada(b)
	return nodo


## b = [posición, giro, apoyada (ángulo), tirada (lado)]
func _bici_abandonada(b: Array) -> void:
	var clave := "bici_%d_%d" % [roundi(b[0].x), roundi(b[0].z)]
	if mundo.has_node(clave) or not mundo.has_method("crear_bici"):
		return
	var bici: Node3D = mundo.crear_bici(b[0], b[1], clave)
	if b[3] != 0.0:
		bici.tirar_quieta(b[3])
	elif b[2] != 0.0:
		bici.apoyar(b[2])


func _coche_abandonado(pos: Vector3, giro: float) -> void:
	var clave := "coche_%d_%d" % [roundi(pos.x), roundi(pos.z)]
	if not mundo.has_node(clave):
		var v: Node3D = mundo.crear_coche(pos, giro, Vector2i(roundi(pos.x), roundi(pos.z)), true)
		v.name = clave


# ---------------------------------------------------------------- R-03: parcelas en hilos aparte
## Lo que cuesta de una parcela (miles de consultas al ruido para el color del suelo y el sitio
## de cada árbol) se calcula en otro núcleo del procesador (WorkerThreadPool). En el hilo
## principal solo se "enganchan" las mallas ya hechas, que es rapidísimo.
var _tareas := {}  # Vector2i -> id de la tarea en marcha
var _hechos := {}  # Vector2i -> datos calculados (los escribe el hilo, con el candado)
var _candado := Mutex.new()


func _lanzar_calculo(c: Vector2i) -> void:
	if _tareas.has(c):
		return
	var talados := arboles_talados.duplicate()  # copia: el hilo no debe leer algo que cambia
	_tareas[c] = WorkerThreadPool.add_task(_calcular_parcela.bind(c, talados), false, "parcela")


## (Se ejecuta en un hilo aparte: aquí no se puede tocar el árbol de nodos.)
func _calcular_parcela(c: Vector2i, talados: Dictionary) -> void:
	var origen := Vector3(c.x * TAM, 0, c.y * TAM)
	var datos := {"cosas": _calcular_cosas(c, talados)}
	# Suelo: rejilla de 17 × 17 puntos con el color del bioma (igual que _crear_suelo)
	var n := 16
	var paso := TAM / n
	var v := PackedVector3Array()
	var col := PackedColorArray()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	for j in n + 1:
		for i in n + 1:
			var x: float = origen.x + i * paso
			var z: float = origen.z + j * paso
			v.append(Vector3(x, -0.04, z))
			col.append(_color_bioma(bioma(x, z), x, z))
			nor.append(Vector3.UP)
			uv.append(Vector2(x, z) * 0.22)
	var idx := PackedInt32Array()
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			idx.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
	datos["suelo"] = _arrays(v, nor, uv, col, idx)
	# Agua
	var celdas := _celdas_de_agua(origen)
	datos["agua"] = null
	if not celdas.is_empty():
		var va := PackedVector3Array()
		for r in celdas:
			var a := Vector3(r.position.x, 0.03, r.position.y)
			var b := a + Vector3(r.size.x, 0, 0)
			var d := a + Vector3(0, 0, r.size.y)
			var e := a + Vector3(r.size.x, 0, r.size.y)
			va.append_array([a, b, d, b, e, d])
		var na := PackedVector3Array()
		na.resize(va.size())
		na.fill(Vector3.UP)
		datos["agua"] = _arrays(va, na)
	# Carreteras: los tramos de asfalto y TODAS las rayas en una sola malla (antes, una pieza por raya)
	var asfalto: Array = []
	var vr := PackedVector3Array()
	for cz in carreteras_x:
		if cz + ANCHO_CARRETERA < origen.z or cz - ANCHO_CARRETERA > origen.z + TAM:
			continue
		_trozos_carretera(Rect2(origen.x, cz - ANCHO_CARRETERA / 2.0, TAM, ANCHO_CARRETERA), true, asfalto, vr)
	for cx in carreteras_z:
		if cx + ANCHO_CARRETERA < origen.x or cx - ANCHO_CARRETERA > origen.x + TAM:
			continue
		_trozos_carretera(Rect2(cx - ANCHO_CARRETERA / 2.0, origen.z, ANCHO_CARRETERA, TAM), false, asfalto, vr)
	datos["asfalto"] = asfalto
	datos["rayas"] = null
	if not vr.is_empty():
		var nr := PackedVector3Array()
		nr.resize(vr.size())
		nr.fill(Vector3.UP)
		datos["rayas"] = _arrays(vr, nr)
	# Árboles: su giro y tamaño (mismo azar que _crear_parcela), listos para la MultiMesh
	var rnd := _azar_de(c, 5)
	var arboles := {}
	for tipo in ["pino", "arbol", "muerto", "arbusto", "roca"]:
		var lista: Array = datos["cosas"][tipo]
		if lista.is_empty():
			continue
		var buf := PackedFloat32Array()
		for p in lista:
			var esc := rnd.randf_range(0.8, 1.3)
			var b := Basis(Vector3.UP, rnd.randf_range(0, TAU)).scaled(Vector3.ONE * esc)
			buf.append_array([b.x.x, b.y.x, b.z.x, p.x, b.x.y, b.y.y, b.z.y, p.y, b.x.z, b.y.z, b.z.z, p.z])
		arboles[tipo] = buf
	datos["arboles"] = arboles
	_candado.lock()
	_hechos[c] = datos
	_candado.unlock()


func _arrays(v: PackedVector3Array, n: PackedVector3Array, uv = null, col = null, idx = null) -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	if uv != null:
		a[Mesh.ARRAY_TEX_UV] = uv
	if col != null:
		a[Mesh.ARRAY_COLOR] = col
	if idx != null:
		a[Mesh.ARRAY_INDEX] = idx
	return a


func _poner_malla(nodo: Node3D, arrays: Array, mat: Material) -> void:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.add_child(mi)


## Igual que _tramo, pero solo apunta los trozos de asfalto y las rayas (para el hilo).
func _trozos_carretera(r: Rect2, este_oeste: bool, asfalto: Array, rayas: PackedVector3Array) -> void:
	var dentro := barrio.intersection(r)
	var trozos := [r]
	if dentro.has_area():
		trozos = []
		if este_oeste:
			if dentro.position.x > r.position.x:
				trozos.append(Rect2(r.position.x, r.position.y, dentro.position.x - r.position.x, r.size.y))
			if dentro.end.x < r.end.x:
				trozos.append(Rect2(dentro.end.x, r.position.y, r.end.x - dentro.end.x, r.size.y))
		else:
			if dentro.position.y > r.position.y:
				trozos.append(Rect2(r.position.x, r.position.y, r.size.x, dentro.position.y - r.position.y))
			if dentro.end.y < r.end.y:
				trozos.append(Rect2(r.position.x, dentro.end.y, r.size.x, r.end.y - dentro.end.y))
	for t in trozos:
		if t.size.x <= 0.01 or t.size.y <= 0.01:
			continue
		asfalto.append(t)
		var largo: float = t.size.x if este_oeste else t.size.y
		var k := 0.0
		while k + 3.0 < largo:
			var centro_raya := Vector3(t.position.x + k + 1.5, 0.01, t.get_center().y) if este_oeste else Vector3(t.get_center().x, 0.01, t.position.y + k + 1.5)
			var medio := Vector3(1.5, 0, 0.075) if este_oeste else Vector3(0.075, 0, 1.5)
			var a := centro_raya + Vector3(-medio.x, 0, -medio.z)
			var b := centro_raya + Vector3(medio.x, 0, -medio.z)
			var d := centro_raya + Vector3(-medio.x, 0, medio.z)
			var e := centro_raya + Vector3(medio.x, 0, medio.z)
			rayas.append_array([a, b, d, b, e, d])
			k += 7.0


## Mira qué cálculos han terminado y encarga engancharlos (lo más cercano primero).
## Con esperar = true espera también a los que no han terminado.
## (Ojo: una tarea ya esperada deja de existir para Godot; preguntar por ella da "Invalid Task ID".)
func _recoger_calculos(esperar := false) -> void:
	if _tareas.is_empty():
		return
	for c in _tareas.keys():
		if not esperar and not WorkerThreadPool.is_task_completed(_tareas[c]):
			continue
		WorkerThreadPool.wait_for_task_completion(_tareas[c])
		_tareas.erase(c)
		_candado.lock()
		var datos: Dictionary = _hechos.get(c, {})
		_hechos.erase(c)
		_candado.unlock()
		if parcelas.has(c) and parcelas[c] == null:
			Reparto.encargar(_parcela_encargada.bind(c, datos), Reparto.NORMAL + (c - _ultima).length_squared() * 0.01)


func _exit_tree() -> void:
	# Que ningún hilo siga calculando cuando el mundo ya no existe
	for c in _tareas:
		WorkerThreadPool.wait_for_task_completion(_tareas[c])
	_tareas.clear()


func _crear_suelo(nodo: Node3D, origen: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var con_lago := _hay_lago(origen)
	var n := 32 if con_lago else 16  # con lago, más detalle para que se vea la orilla bajar
	var paso := TAM / n
	# Debajo de las fuentes del barrio no hay suelo (se vería tapando el fondo del estanque)
	var huecos: Array[Rect2] = []
	var agua: Node = mundo.get("agua") if mundo else null
	if agua:
		for f in agua.fuentes:
			huecos.append(Rect2(f.global_position.x - 4.6, f.global_position.z - 4.6, 9.2, 9.2))
	for j in n:
		for i in n:
			if not huecos.is_empty():
				var celda := Rect2(origen.x + i * paso, origen.z + j * paso, paso, paso)
				var tapa := false
				for h in huecos:
					if celda.intersects(h):
						tapa = true
				if tapa:
					continue
			var esquinas := [Vector2(i, j), Vector2(i + 1, j), Vector2(i, j + 1), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]
			for e in esquinas:
				var x: float = origen.x + e.x * paso
				var z: float = origen.z + e.y * paso
				st.set_color(_color_bioma(bioma(x, z), x, z))
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(x, z) * 0.22)
				st.add_vertex(Vector3(x, SUELO_Y - (hondura_lago(x, z) if con_lago else 0.0), z))
	st.index()
	if con_lago:
		st.generate_normals()  # la orilla en cuesta recibe la luz de lado
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat_suelo
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.add_child(mi)


## ¿Hay algo de lago en esta parcela? (mira una rejilla gruesa, con margen)
func _hay_lago(origen: Vector3) -> bool:
	for j in range(-1, 10):
		for i in range(-1, 10):
			if hondura_lago(origen.x + i * TAM / 8.0, origen.z + j * TAM / 8.0) > 0.0:
				return true
	return false


## Casillas de 2 × 2 m con agua: Rect2 de cada una. "hondas": solo las que no se pueden pisar.
func _celdas_de_agua(origen: Vector3, hondas := false) -> Array:
	var celdas := []
	if not _hay_lago(origen):
		return celdas
	var n := 32
	var paso := TAM / n
	for j in n:
		for i in n:
			var x0 := origen.x + i * paso
			var z0 := origen.z + j * paso
			if hondas:
				if agua_en(x0 + paso / 2.0, z0 + paso / 2.0).x > Agua.PROFUNDIDAD_MAX:
					celdas.append(Rect2(x0, z0, paso, paso))
				continue
			# El agua se dibuja una casilla más allá de la orilla (el suelo seco la tapa allí)
			var alguna := false
			for e in [Vector2(-paso, -paso), Vector2(paso * 2, -paso), Vector2(-paso, paso * 2), Vector2(paso * 2, paso * 2), Vector2(paso / 2.0, paso / 2.0), Vector2(-paso, paso / 2.0), Vector2(paso * 2, paso / 2.0), Vector2(paso / 2.0, -paso), Vector2(paso / 2.0, paso * 2)]:
				if hondura_lago(x0 + e.x, z0 + e.y) > 0.0:
					alguna = true
					break
			if alguna:
				celdas.append(Rect2(x0, z0, paso, paso))
	return celdas


## Junta las casillas seguidas de una misma fila en una sola caja (menos choques).
func _juntar_filas(celdas: Array) -> Array:
	var filas := {}
	for r in celdas:
		var clave := roundi(r.position.y * 10)
		if not filas.has(clave):
			filas[clave] = []
		filas[clave].append(r)
	var juntas := []
	for clave in filas:
		var lista: Array = filas[clave]
		lista.sort_custom(func(a, b): return a.position.x < b.position.x)
		var actual: Rect2 = lista[0]
		for k in range(1, lista.size()):
			var r: Rect2 = lista[k]
			if absf(r.position.x - actual.end.x) < 0.01:
				actual = actual.merge(r)
			else:
				juntas.append(actual)
				actual = r
		juntas.append(actual)
	return juntas


func _crear_agua(nodo: Node3D, origen: Vector3, _c: Vector2i) -> void:
	var celdas := _celdas_de_agua(origen)
	if celdas.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in celdas:
		var a := Vector3(r.position.x, LAGO_AGUA_Y, r.position.y)
		var b := a + Vector3(r.size.x, 0, 0)
		var d := a + Vector3(0, 0, r.size.y)
		var e := a + Vector3(r.size.x, 0, r.size.y)
		for v in [a, b, d, b, e, d]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat_agua
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var agua: Node = mundo.get("agua") if mundo else null
	if agua:
		# El agua nueva (shaders/agua.gdshader): un lago turbio, verde y con olas pequeñas
		mi.material_override = agua.material
		mi.set_instance_shader_parameter("color_claro", Color(0.34, 0.45, 0.32))
		mi.set_instance_shader_parameter("color_hondo", Color(0.03, 0.075, 0.06))
		mi.set_instance_shader_parameter("absorcion", 1.5)
		mi.set_instance_shader_parameter("olas", 0.025)
		mi.set_instance_shader_parameter("espuma", 0.75)
		mi.set_instance_shader_parameter("ancho_espuma", 0.06)
	nodo.add_child(mi)


func _crear_carreteras(nodo: Node3D, origen: Vector3) -> void:
	for cz in carreteras_x:
		if cz + ANCHO_CARRETERA < origen.z or cz - ANCHO_CARRETERA > origen.z + TAM:
			continue
		var tramo := Rect2(origen.x, cz - ANCHO_CARRETERA / 2.0, TAM, ANCHO_CARRETERA)
		_tramo(nodo, tramo, true)
	for cx in carreteras_z:
		if cx + ANCHO_CARRETERA < origen.x or cx - ANCHO_CARRETERA > origen.x + TAM:
			continue
		var tramo := Rect2(cx - ANCHO_CARRETERA / 2.0, origen.z, ANCHO_CARRETERA, TAM)
		_tramo(nodo, tramo, false)


## Un trozo de carretera (sin pisar el barrio, que ya tiene la suya) con la raya del medio.
func _tramo(nodo: Node3D, r: Rect2, este_oeste: bool) -> void:
	var dentro := barrio.intersection(r)
	var trozos := [r]
	if dentro.has_area():
		trozos = []
		if este_oeste:
			if dentro.position.x > r.position.x:
				trozos.append(Rect2(r.position.x, r.position.y, dentro.position.x - r.position.x, r.size.y))
			if dentro.end.x < r.end.x:
				trozos.append(Rect2(dentro.end.x, r.position.y, r.end.x - dentro.end.x, r.size.y))
		else:
			if dentro.position.y > r.position.y:
				trozos.append(Rect2(r.position.x, r.position.y, r.size.x, dentro.position.y - r.position.y))
			if dentro.end.y < r.end.y:
				trozos.append(Rect2(r.position.x, dentro.end.y, r.size.x, r.end.y - dentro.end.y))
	for t in trozos:
		if t.size.x <= 0.01 or t.size.y <= 0.01:
			continue
		var mi := MeshInstance3D.new()
		var plano := PlaneMesh.new()
		plano.size = t.size
		mi.mesh = plano
		mi.material_override = _mat_asfalto
		mi.position = Vector3(t.get_center().x, 0.0, t.get_center().y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.add_child(mi)
		# Raya discontinua
		var largo: float = t.size.x if este_oeste else t.size.y
		var k := 0.0
		while k + 3.0 < largo:
			var raya := MeshInstance3D.new()
			var pr := PlaneMesh.new()
			pr.size = Vector2(3.0, 0.15) if este_oeste else Vector2(0.15, 3.0)
			raya.mesh = pr
			raya.material_override = _mat_raya
			raya.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			raya.position = Vector3(t.position.x + k + 1.5, 0.01, t.get_center().y) if este_oeste else Vector3(t.get_center().x, 0.01, t.position.y + k + 1.5)
			nodo.add_child(raya)
			k += 7.0


## Cabaña en ruinas: cuatro paredes de tablas (una a medias) y un tejado hundido.
func _crear_cabana(nodo: Node3D, pos: Vector3, giro: float) -> void:
	var Atrezo = load("res://scripts/3d/atrezo.gd")
	var r := Node3D.new()
	r.position = pos
	r.rotation.y = giro
	nodo.add_child(r)
	Atrezo.caja(r, Vector3(5, 2.4, 0.15), Vector3(0, 1.2, -2), _mat_madera)
	Atrezo.caja(r, Vector3(0.15, 2.4, 4), Vector3(-2.5, 1.2, 0), _mat_madera)
	Atrezo.caja(r, Vector3(0.15, 1.3, 4), Vector3(2.5, 0.65, 0), _mat_madera)
	Atrezo.caja(r, Vector3(2.2, 2.4, 0.15), Vector3(-1.4, 1.2, 2), _mat_madera)
	Atrezo.caja(r, Vector3(5.4, 0.1, 2.6), Vector3(-0.3, 2.45, -0.7), _mat_teja, Vector3(0.25, 0, 0.12))


# ---------------------------------------------------------------- choques (solo cerca)

var _tronco: CylinderShape3D = null


func _crear_fisica(c: Vector2i) -> Node3D:
	var cuerpo := StaticBody3D.new()
	add_child(cuerpo)
	var cosas := _cosas_de(c)
	if _tronco == null:
		_tronco = CylinderShape3D.new()  # una forma para todos los troncos (antes, una por árbol)
		_tronco.radius = 0.3
		_tronco.height = 3.0
	for tipo in ["pino", "arbol", "muerto"]:
		for p in cosas[tipo]:
			var forma := CollisionShape3D.new()
			forma.shape = _tronco
			forma.position = p + Vector3(0, 1.5, 0)
			cuerpo.add_child(forma)
	for cabana in cosas["cabana"]:
		var base := Transform3D(Basis(Vector3.UP, cabana[1]), cabana[0])
		for pared in [[Vector3(5, 2.4, 0.2), Vector3(0, 1.2, -2)], [Vector3(0.2, 2.4, 4), Vector3(-2.5, 1.2, 0)], [Vector3(0.2, 1.3, 4), Vector3(2.5, 0.65, 0)], [Vector3(2.2, 2.4, 0.2), Vector3(-1.4, 1.2, 2)]]:
			var forma := CollisionShape3D.new()
			var caja := BoxShape3D.new()
			caja.size = pared[0]
			forma.shape = caja
			forma.transform = base * Transform3D(Basis(), pared[1])
			cuerpo.add_child(forma)
	# El agua. Con el agua nueva: lo hondo no lo pasa nadie, y la orilla solo frena a los
	# infectados (y a los vehículos). Con la de antes, todo el lago es un muro.
	var origen := Vector3(c.x * TAM, 0, c.y * TAM)
	var nueva := Fisica.on("agua")
	var orilla := StaticBody3D.new()
	orilla.collision_layer = Agua.CAPA_ORILLA
	cuerpo.add_child(orilla)
	for r in _juntar_filas(_celdas_de_agua(origen, nueva)):
		cuerpo.add_child(_caja_agua(r))
	if nueva:
		for r in _juntar_filas(_mojadas(origen)):
			orilla.add_child(_caja_agua(r))
	return cuerpo


func _caja_agua(r: Rect2) -> CollisionShape3D:
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(r.size.x, 2, r.size.y)
	forma.shape = caja
	forma.position = Vector3(r.get_center().x, 1, r.get_center().y)
	return forma


## Casillas con algo de agua donde se pisa (para que los infectados no entren).
func _mojadas(origen: Vector3) -> Array:
	var celdas := []
	if not _hay_lago(origen):
		return celdas
	var n := 32
	var paso := TAM / n
	for j in n:
		for i in n:
			var x := origen.x + (i + 0.5) * paso
			var z := origen.z + (j + 0.5) * paso
			var hondo := agua_en(x, z).x
			# (también la casilla justo antes del agua, para que no metan los pies)
			if hondo > 0.0 or agua_en(x + paso * 0.5, z).x > 0.0 or agua_en(x - paso * 0.5, z).x > 0.0 \
					or agua_en(x, z + paso * 0.5).x > 0.0 or agua_en(x, z - paso * 0.5).x > 0.0:
				celdas.append(Rect2(origen.x + i * paso, origen.z + j * paso, paso, paso))
	return celdas


## El árbol del campo más cercano a un punto (para talarlo), o Vector3.INF.
func arbol_cerca(p: Vector3, distancia: float) -> Vector3:
	var c := Vector2i(floori(p.x / TAM), floori(p.z / TAM))
	var mejor := Vector3.INF
	var d_mejor := distancia
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var cosas := _cosas_de(c + Vector2i(dx, dz))
			for tipo in ["pino", "arbol", "muerto"]:
				for q in cosas[tipo]:
					var d := Vector2(q.x - p.x, q.z - p.z).length()
					if d < d_mejor:
						d_mejor = d
						mejor = q
	return mejor


## Talar un árbol del campo: desaparece (y no vuelve a salir) y se rehacen sus parcelas.
func talar(q: Vector3) -> void:
	arboles_talados["%d,%d" % [roundi(q.x * 10), roundi(q.z * 10)]] = true
	var c := Vector2i(floori(q.x / TAM), floori(q.z / TAM))
	_cache.erase(c)
	if parcelas.has(c) and parcelas[c] != null:  # (null = encargada al Reparto: ya saldrá sin el árbol)
		parcelas[c].queue_free()
		parcelas[c] = _crear_parcela(c)
	if con_fisica.has(c) and con_fisica[c] != null:
		con_fisica[c].queue_free()
		con_fisica[c] = _crear_fisica(c)


# ---------------------------------------------------------------- mallas de los árboles

func _mallas_de_arboles() -> void:
	_mallas["pino"] = _malla_pino()
	_mallas["arbol"] = _malla_arbol()
	_mallas["muerto"] = _malla_muerto()
	_mallas["arbusto"] = _malla_arbusto()
	_mallas["roca"] = _malla_roca()


func _pieza(st: SurfaceTool, malla: Mesh, t: Transform3D, color: Color, abollado := 0.0) -> void:
	var arrays := malla.surface_get_arrays(0)
	if abollado > 0.0:
		# Bultos: cada vértice se mueve un poco según su sitio (así la copa no es una bola lisa)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in vertices.size():
			var v := vertices[i]
			var r := _ruido_detalle.get_noise_3d(v.x * 40.0 + t.origin.x * 7.0, v.y * 40.0, v.z * 40.0 + t.origin.z * 7.0)
			vertices[i] = v * (1.0 + r * abollado)
		arrays[Mesh.ARRAY_VERTEX] = vertices
	var colores := PackedColorArray()
	colores.resize(arrays[Mesh.ARRAY_VERTEX].size())
	colores.fill(color)
	arrays[Mesh.ARRAY_COLOR] = colores
	var temporal := ArrayMesh.new()
	temporal.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	st.append_from(temporal, 0, t)


## Desde arriba, las copas de los árboles muy cerca de la cámara se vuelven
## transparentes (si no, en el bosque no te verías). En primera persona, no.
func vista_de_arriba(si: bool) -> void:
	if si == _arriba:
		return
	_arriba = si
	for m in _materiales_arbol:
		m.set_shader_parameter("desvanecer_cerca", si)


## Círculo transparente (ver corte_camara.gd): lo que quede entre la cámara y el
## jugador se deshace en puntitos alrededor de él. radio = 0 lo apaga.
func poner_corte(pos_camara: Vector3, pos_jugador: Vector3, radio: float) -> void:
	for m in _materiales_arbol:
		m.set_shader_parameter("pos_camara", pos_camara)
		m.set_shader_parameter("pos_jugador", pos_jugador)
		m.set_shader_parameter("radio", radio)
		m.set_shader_parameter("fantasma", CorteCamara.cuanto_fantasma())


## Material de color por vértice (los colores están escritos "a ojo", en sRGB).
func _material_color(rugosidad := 0.9) -> ShaderMaterial:
	var m := CorteCamara.material_arbol(rugosidad)
	m.set_shader_parameter("desvanecer_cerca", _arriba)
	_materiales_arbol.append(m)
	return m


func _malla_pino() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tronco := CylinderMesh.new()
	tronco.top_radius = 0.1
	tronco.bottom_radius = 0.2
	tronco.height = 2.0
	tronco.radial_segments = 8
	_pieza(st, tronco, Transform3D(Basis(), Vector3(0, 1.0, 0)), Color(0.28, 0.2, 0.14))
	for k in 4:
		var cono := CylinderMesh.new()
		cono.top_radius = 0.0
		cono.bottom_radius = 1.7 - k * 0.33
		cono.height = 2.2 - k * 0.2
		cono.radial_segments = 12
		cono.rings = 2
		var verde := Color(0.06, 0.13, 0.07).lerp(Color(0.1, 0.18, 0.09), k / 3.0)
		_pieza(st, cono, Transform3D(Basis(Vector3.UP, k * 0.7), Vector3(0, 2.1 + k * 1.15, 0)), verde, 0.25)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, _material_color())
	return m


func _malla_arbol() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tronco := CylinderMesh.new()
	tronco.top_radius = 0.14
	tronco.bottom_radius = 0.24
	tronco.height = 3.0
	tronco.radial_segments = 8
	_pieza(st, tronco, Transform3D(Basis(), Vector3(0, 1.5, 0)), Color(0.3, 0.22, 0.16))
	var copas := [[Vector3(0, 3.9, 0), 1.6], [Vector3(0.9, 3.4, 0.3), 1.1], [Vector3(-0.8, 3.5, -0.4), 1.15], [Vector3(0.2, 4.6, -0.6), 1.0]]
	for i in copas.size():
		var esfera := SphereMesh.new()
		esfera.radius = copas[i][1]
		esfera.height = copas[i][1] * 1.7
		esfera.radial_segments = 14
		esfera.rings = 9
		var verde := Color(0.12, 0.2, 0.08).lerp(Color(0.2, 0.24, 0.09), i / 4.0)
		_pieza(st, esfera, Transform3D(Basis(), copas[i][0]), verde, 0.45)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, _material_color())
	return m


func _malla_muerto() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corteza := Color(0.3, 0.24, 0.19)
	var tronco := CylinderMesh.new()
	tronco.top_radius = 0.1
	tronco.bottom_radius = 0.22
	tronco.height = 2.6
	tronco.radial_segments = 7
	_pieza(st, tronco, Transform3D(Basis(), Vector3(0, 1.3, 0)), corteza)
	for k in 4:
		var rama := CylinderMesh.new()
		rama.top_radius = 0.02
		rama.bottom_radius = 0.07
		rama.height = 1.3
		rama.radial_segments = 5
		var b := Basis(Vector3.UP, k * TAU / 4.0 + 0.3) * Basis(Vector3.RIGHT, 0.7)
		_pieza(st, rama, Transform3D(b, Vector3(0, 1.8 + k * 0.2, 0) + b * Vector3(0, 0.6, 0)), corteza)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, _material_color())
	return m


func _malla_arbusto() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [Vector3(0, 0.35, 0), Vector3(0.35, 0.3, 0.15), Vector3(-0.3, 0.28, -0.1)]:
		var esfera := SphereMesh.new()
		esfera.radius = 0.45
		esfera.height = 0.7
		esfera.radial_segments = 8
		esfera.rings = 5
		_pieza(st, esfera, Transform3D(Basis(), p), Color(0.16, 0.22, 0.09), 0.5)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, _material_color())
	return m


func _malla_roca() -> Mesh:
	var esfera := SphereMesh.new()
	esfera.radius = 0.6
	esfera.height = 0.8
	esfera.radial_segments = 7
	esfera.rings = 4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_pieza(st, esfera, Transform3D(Basis().scaled(Vector3(1.2, 0.8, 1.0)), Vector3(0, 0.2, 0)), Color(0.45, 0.44, 0.42))
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, _material_color(0.95))
	return m



# ---------------------------------------------------------------- zonas especiales y sendero

func reservar(zona: Rect2) -> void:
	reservas.append(zona)
	_cache.clear()


func _reservado(x: float, z: float, margen := 0.0) -> bool:
	for r in reservas:
		if r.grow(margen).has_point(Vector2(x, z)):
			return true
	return false


func _en_camino(x: float, z: float, ancho: float) -> bool:
	if camino.size() < 2:
		return false
	var p := Vector2(x, z)
	for i in camino.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, camino[i], camino[i + 1]).distance_to(p) < ancho:
			return true
	return false


## Sendero de tierra por el bosque (lo usa la intro de la bici). Alrededor, siempre bosque.
func poner_camino(puntos: PackedVector2Array) -> void:
	camino = puntos
	for viejo in _nodos_camino:  # (por si se vuelve a poner, al cargar partida)
		if is_instance_valid(viejo):
			viejo.queue_free()
	_nodos_camino.clear()
	var Ajustes_ = get_node("/root/Ajustes")
	# Estilo nuevo: una sola capa sin solapes, con rodadas y el borde fundido con el pasto
	var Caminos = load("res://scripts/3d/caminos_tierra.gd")
	var nuevo: MeshInstance3D = Caminos.crear(self, Caminos.tramos_de_linea(puntos), -0.01, Caminos.SENDERO)
	if nuevo:
		nuevo.visible = Ajustes_.caminos_nuevos
		_nodos_camino.append(nuevo)
	# Estilo viejo: un rectángulo por tramo (F2 → "Dirt paths" para comparar)
	var Atrezo = load("res://scripts/3d/atrezo.gd")
	var tierra: Material = Atrezo.mat("tierra", Color(0.85, 0.78, 0.66), 0.3, true)
	var minimo := Vector2(INF, INF)
	var maximo := -minimo
	for i in puntos.size():
		minimo = minimo.min(puntos[i])
		maximo = maximo.max(puntos[i])
		if i == 0:
			continue
		var a := puntos[i - 1]
		var b := puntos[i]
		var tramo := MeshInstance3D.new()
		var plano := PlaneMesh.new()
		plano.size = Vector2(3.2, a.distance_to(b) + 3.2)
		tramo.mesh = plano
		tramo.material_override = tierra
		tramo.position = Vector3((a.x + b.x) / 2.0, -0.01 + i * 0.0005, (a.y + b.y) / 2.0)
		tramo.rotation.y = atan2(b.x - a.x, b.y - a.y)
		tramo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tramo.add_to_group("camino_viejo")
		tramo.visible = not Ajustes_.caminos_nuevos
		add_child(tramo)
		_nodos_camino.append(tramo)
	bosques.append(Rect2(minimo, maximo - minimo).grow(45.0))
	_cache.clear()
	for c in parcelas.keys():
		if parcelas[c] != null:
			parcelas[c].queue_free()
	parcelas.clear()
	_ultima = Vector2i(999999, 999999)



# ---------------------------------------------------------------- gente por el campo

## Infectados (y alguna persona viva) por el campo. Salen al crear la parcela, lejos de ti,
## y se van cuando la parcela se borra (si no te están persiguiendo). No se guardan.
func _poner_gente(c: Vector2i, origen: Vector3) -> void:
	var medio := origen + Vector3(TAM / 2.0, 0, TAM / 2.0)
	if barrio.grow(60).has_point(Vector2(medio.x, medio.z)) or mundo.jugador == null:
		return
	if mundo.get("intro_activa"):
		return  # mientras vas en bici por el sendero, el bosque está tranquilo
	var rnd := RandomNumberGenerator.new()
	rnd.randomize()
	var lista := []
	var b := bioma(medio.x, medio.z)
	var probabilidad: float = {"bosque": 0.45, "pradera": 0.3, "campo": 0.25, "secarral": 0.35, "lago": 0.0}[b]
	if mundo.reloj.fase() == "Noche":
		probabilidad *= 1.6
	var en_campo := 0
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.has_meta("del_campo"):
			en_campo += 1
	var cuantos := 0
	if rnd.randf() < probabilidad:
		cuantos = rnd.randi_range(1, 3)
	for i in cuantos:
		if en_campo >= INFECTADOS_CAMPO_MAX:
			break
		var p := origen + Vector3(rnd.randf_range(4, TAM - 4), 0, rnd.randf_range(4, TAM - 4))
		if bioma(p.x, p.z) == "lago" or _reservado(p.x, p.z) or p.distance_to(mundo.jugador.global_position) < 35.0:
			continue
		# Con lluvia ácida, algunos salen ya mutados (monstruos radiactivos)
		var mutado: bool = mundo.clima.valor("acido") > 0.5 and rnd.randf() < 0.35
		if Reparto.activo():
			# Cada infectado en su fotograma (crear uno cuesta lo suyo); se apunta en gente[c] al salir
			Reparto.encargar(_infectado_encargado.bind(c, p, mutado), Reparto.por_distancia(Reparto.NORMAL, p, mundo.jugador))
		else:
			var e: Node3D = mundo.crear_enemigo(p, mutado)
			e.set_meta("del_campo", true)
			lista.append(e)
		en_campo += 1
	# Alguna persona viva (pocas)
	if rnd.randf() < 0.035 and b != "lago":
		var p := origen + Vector3(rnd.randf_range(8, TAM - 8), 0, rnd.randf_range(8, TAM - 8))
		if p.distance_to(mundo.jugador.global_position) > 30.0 and not _reservado(p.x, p.z):
			var s: Node3D = mundo.crear_superviviente_campo(p, rnd)
			if s:
				lista.append(s)
	if not lista.is_empty():
		if gente.has(c):
			gente[c].append_array(lista)
		else:
			gente[c] = lista


func _infectado_encargado(c: Vector2i, p: Vector3, mutado: bool) -> void:
	if not parcelas.has(c):
		return  # la parcela ya no está (te has alejado antes de que saliera)
	var e: Node3D = mundo.crear_enemigo(p, mutado)
	e.set_meta("del_campo", true)
	if not gente.has(c):
		gente[c] = []
	gente[c].append(e)


func _quitar_gente(c: Vector2i) -> void:
	if not gente.has(c):
		return
	for n in gente[c]:
		if not is_instance_valid(n):
			continue
		var persigue: bool = n.get("estado") in ["perseguir", "atacar", "romper"]
		if not persigue and n.global_position.distance_to(mundo.jugador.global_position) > 120.0:
			n.remove_from_group("enemigos")
			n.queue_free()
	gente.erase(c)
