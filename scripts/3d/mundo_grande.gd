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
##   - lago: agua (no se puede entrar)
## Además hay carreteras que salen del barrio (las del mapa) y siguen kilómetros, con coches
## abandonados y cabañas en ruinas por el camino.
## Los árboles del bosque también se pueden talar (E).

const CorteCamara = preload("res://scripts/3d/corte_camara.gd")
const Relieve = preload("res://scripts/3d/relieve.gd")
const Flora = preload("res://scripts/3d/flora.gd")
## Árboles y arbustos (lote 3): tipo -> variantes [modelo, alto en metros, cuántas veces sale (peso)].
## Cerca se dibuja el modelo; lejos (y para la sombra) el árbol simple hecho con formas de antes.
const ARBOLES := {
	"pino": [["pine_4", 8.5, 0.45], ["pine_1", 7.5, 0.3], ["pine_5", 7.8, 0.25]],
	"arbol": [["tree_4", 8.0, 0.35], ["tree_3", 8.5, 0.25], ["birch_tree_1", 6.5, 0.3], ["autumn_tree_1", 6.0, 0.1]],
	"sauce": [["willow_1", 6.5, 1.0]],
	"muerto": [["dead_tree_3", 7.0, 0.45], ["birch_tree_dead_1", 6.0, 0.3], ["dead_tree_6", 3.8, 0.25]],
	"arbusto": [["bush_6", 1.2, 0.55], ["bush_1", 1.4, 0.12], ["bush_with_berries_1", 1.1, 0.33]],
	"joven": [["pine_4", 2.6, 0.6], ["birch_tree_1", 2.4, 0.4]],
	"caido": [["wood_log_1", 0.6, 0.6], ["wood_log_with_moss_1", 0.55, 0.4]],
}
const CERCA_ARBOLES := 100.0
## Piedras (lote 4): tamaño -> variantes [modelo, alto en metros].
const PIEDRAS := {
	"chica": [["pebble_round_1", 0.14], ["pebble_round_3", 0.12], ["pebble_square_1", 0.16], ["pebble_square_5", 0.17], ["rocks_7", 0.1]],
	"mediana": [["rock_1", 0.6], ["rock_3", 0.55], ["rock_8", 0.8], ["rock_16", 1.0], ["rock_moss_1", 0.55]],
	"grande": [["rock_medium_1", 2.2], ["rock_medium_2", 1.9], ["rock_large_1", 2.6], ["rock_9", 3.3], ["rock_12", 3.0]],
	"escombro": [["debris_pile_1", 0.18], ["rocks_6", 0.22], ["rocks_5", 0.4]],
}
const HASTA_PIEDRAS := {"chica": 40.0, "mediana": 90.0, "grande": 170.0, "escombro": 60.0, "monton": 90.0}
var _cache_piedras := {}
var ambiente  # scripts/3d/ambiente.gd (lote 6)  # Vector2i -> {"tipo|variante": [Transform3D], "choques": [[pos, radio, alto]]}  # hasta aquí (centro de la parcela) se ven los modelos; más lejos, los simples
## Plantas bajas (lote 2): nombre -> [modelo, alto en metros, rigidez, hasta dónde se ven]
const PLANTAS := {
	"helecho": ["fern_1", 0.85, 1.2, 55.0],
	"flores_rosas": ["flower_group_1", 0.55, 0.8, 45.0],
	"flores_amarillas": ["flower_group_2", 0.6, 0.8, 45.0],
	"flor": ["flower_single_1", 0.5, 0.8, 35.0],
	"flor_alta": ["flower_single_2", 0.65, 0.8, 35.0],
	"trebol": ["clover_1", 0.28, 1.0, 30.0],
	"yuyo": ["plant_8", 0.6, 0.7, 45.0],
	"paja": ["grass_wispy_1", 0.6, 0.4, 45.0],
	"paja_alta": ["grass_wispy_2", 0.85, 0.4, 50.0],
	"junco": ["tall_grass_1", 1.4, 0.5, 60.0],
	"junco_fino": ["grass_7", 1.0, 0.5, 50.0],
	"hongo": ["mushroom_1", 0.16, 6.0, 25.0],
	"hongo_rojo": ["mushroom_3", 0.2, 6.0, 25.0],
	"matita": ["small_plant_1", 0.25, 2.0, 30.0],
	"violetas": ["plant_big_2", 0.16, 2.0, 30.0],
}
const SUELO_Y := -0.04  # altura del suelo del campo donde es llano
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
var _tramos_camino: Array[MeshInstance3D] = []
var _ruido_bioma := FastNoiseLite.new()
var _ruido_humedad := FastNoiseLite.new()
var _ruido_detalle := FastNoiseLite.new()
var _ruido_claros := FastNoiseLite.new()  # claros del bosque (lote 3)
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
var relieve: RefCounted  # lomas, taludes y de qué está hecho el suelo (scripts/3d/relieve.gd)
var _mat_carretera: ShaderMaterial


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
	_ruido_claros.seed = semilla + 31
	_ruido_claros.frequency = 0.018
	relieve = Relieve.new()
	relieve.configurar(self, semilla)
	MundoVivo.relieve = relieve
	MundoVivo.cambiada.connect(_al_cambiar_mejora)
	_materiales()
	_mallas_de_arboles()
	_buscar_carreteras(tam_barrio)
	_crear_bordes()
	# Pasto 3D en todo el campo (lote 2)
	var pasto := Node3D.new()
	pasto.set_script(load("res://scripts/3d/pasto_vivo.gd"))
	add_child(pasto)
	pasto.configurar(self)
	ambiente = load("res://scripts/3d/ambiente.gd").new(self)
	# Hojas que caen en el bosque (lote 3)
	var hojas := GPUParticles3D.new()
	hojas.set_script(load("res://scripts/3d/hojas_caen.gd"))
	add_child(hojas)
	hojas.configurar(self)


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
	_mat_carretera = ShaderMaterial.new()
	_mat_carretera.shader = load("res://shaders/carretera.gdshader")
	_mat_carretera.set_shader_parameter("color", load("res://assets/mundo/suelo/asfalto_color.jpg"))
	_mat_carretera.set_shader_parameter("relieve", load("res://assets/mundo/suelo/asfalto_relieve.jpg"))
	_mat_carretera.set_shader_parameter("ruido", Relieve.textura_ruido())
	_mat_carretera.set_shader_parameter("medio", ANCHO_CARRETERA / 2.0)
	_ver_suelo_del_barrio()


## Al encender o apagar una mejora del mundo (menú F2), el campo se vuelve a crear.
func _al_cambiar_mejora(clave: String, _valor: bool) -> void:
	if clave in ["relieve", "suelo", "carreteras", "plantas", "arboles", "piedras", "orillas", "ambiente", "telas"]:
		rehacer()


func rehacer() -> void:
	relieve.olvidar_todo()
	relieve.poner_camino()
	for c in parcelas.keys():
		parcelas[c].queue_free()
		_quitar_gente(c)
	parcelas.clear()
	for c in con_fisica.keys():
		con_fisica[c].queue_free()
	con_fisica.clear()
	_cache.clear()
	_cache_piedras.clear()
	if ambiente: ambiente.olvidar()
	_ultima = Vector2i(999999, 999999)
	for tramo in _tramos_camino:
		tramo.visible = not MundoVivo.on("suelo")
	_ver_suelo_del_barrio()


## Con el suelo nuevo, el plano de hierba del barrio sobra (el campo ya pasa por debajo).
func _ver_suelo_del_barrio() -> void:
	var plano: Node3D = mundo.get_node_or_null("Hierba")
	if plano:
		plano.visible = not MundoVivo.on("suelo")


## Altura del suelo en un punto (0 si el relieve está apagado).
func altura(x: float, z: float) -> float:
	return relieve.pisable(x, z)


func _en_el_suelo(p: Vector3) -> Vector3:
	return Vector3(p.x, relieve.pisable(p.x, p.z), p.z)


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


func _color_bioma(nombre: String, x: float, z: float) -> Color:
	var d := _ruido_detalle.get_noise_2d(x, z) * 0.08
	match nombre:
		"bosque": return Color(0.55 + d, 0.62 + d, 0.42 + d)
		"campo":
			var hilera := 0.06 if fmod(absf(x), 3.0) < 1.2 else 0.0  # surcos
			return Color(1.15 + d - hilera, 1.0 + d - hilera, 0.55 + d)
		"secarral": return Color(1.05 + d, 0.88 + d, 0.7 + d)
		"lago": return Color(0.9, 0.82, 0.62)  # orilla de arena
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
		# Borrar las lejanas
		for c in parcelas.keys():
			if absi(c.x - aqui.x) > RADIO + 1 or absi(c.y - aqui.y) > RADIO + 1:
				parcelas[c].queue_free()
				parcelas.erase(c)
				relieve.olvidar(c)
				_quitar_gente(c)
		for c in con_fisica.keys():
			if absi(c.x - aqui.x) > RADIO_FISICA or absi(c.y - aqui.y) > RADIO_FISICA:
				con_fisica[c].queue_free()
				con_fisica.erase(c)
		for dz in range(-RADIO_FISICA, RADIO_FISICA + 1):
			for dx in range(-RADIO_FISICA, RADIO_FISICA + 1):
				var c := aqui + Vector2i(dx, dz)
				if not con_fisica.has(c) and _dentro_del_mundo(c):
					con_fisica[c] = _crear_fisica(c)
	# Una o dos parcelas por fotograma, para que no dé tirones
	for i in 2:
		if _pendientes.is_empty():
			break
		var c: Vector2i = _pendientes.pop_front()
		if not parcelas.has(c):
			parcelas[c] = _crear_parcela(c)


func _dentro_del_mundo(c: Vector2i) -> bool:
	var medio := Vector2((c.x + 0.5) * TAM - centro.x, (c.y + 0.5) * TAM - centro.z)
	return absf(medio.x) < MEDIO_MUNDO + TAM and absf(medio.y) < MEDIO_MUNDO + TAM


## Crea todo ya (sin esperar a los fotogramas): para las pruebas y al empezar.
func crear_todo_ya() -> void:
	_process(0.0)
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
		_cache_piedras.clear()
		if ambiente: ambiente.olvidar()
	var rnd := _azar_de(c)
	var cosas := {"pino": [], "arbol": [], "muerto": [], "arbusto": [], "roca": [], "cabana": [], "coche": [], "sauce": [], "joven": [], "caido": [], "tocon": []}
	var nuevos: bool = MundoVivo.on("arboles")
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
			var b := bioma(px, pz)
			var tirada := rnd.randf()
			var giro := float(absi(hash(Vector2i(roundi(px * 10), roundi(pz * 10)))) % 6283) / 1000.0  # sale del sitio: no cambia el azar de lo demás
			var punto := Vector3(px, 0, pz)
			if arboles_talados.has("%d,%d" % [roundi(px * 10), roundi(pz * 10)]):
				if nuevos:
					cosas["tocon"].append([punto, giro])  # donde talaste queda el tocón
				continue
			# Claros del bosque: manchas sin árboles (con algún arbusto y algún tronco caído)
			var claro := nuevos and b == "bosque" and _ruido_claros.get_noise_2d(px, pz) > 0.3
			match b:
				"bosque":
					if claro:
						if tirada < 0.03:
							cosas["arbusto"].append(punto)
						elif tirada < 0.04:
							cosas["caido"].append([punto, giro])
					elif tirada < 0.42:
						cosas["pino" if rnd.randf() < 0.65 else "arbol"].append(punto)
					elif tirada < 0.5:
						cosas["arbusto"].append(punto)
					elif nuevos and tirada < 0.54:
						cosas["joven"].append(punto)
					elif nuevos and tirada < 0.555:
						cosas["caido"].append([punto, giro])
					elif nuevos and tirada < 0.565:
						cosas["tocon"].append([punto, giro])
					elif nuevos and tirada < 0.57:
						cosas["muerto"].append(punto)
				"pradera":
					if tirada < 0.025:
						# Cerca de los lagos, sauces
						cosas["sauce" if nuevos and _ruido_bioma.get_noise_2d(px, pz) < -0.32 else "arbol"].append(punto)
					elif tirada < 0.07:
						cosas["arbusto"].append(punto)
					elif tirada < 0.08:
						cosas["roca"].append(punto)
					elif nuevos and tirada < 0.083:
						cosas["tocon"].append([punto, giro])
					elif nuevos and tirada < 0.085:
						cosas["caido"].append([punto, giro])
				"secarral":
					if tirada < 0.02:
						cosas["muerto"].append(punto)
					elif tirada < 0.04:
						cosas["roca"].append(punto)
					elif nuevos and tirada < 0.048:
						cosas["tocon"].append([punto, giro])
					elif nuevos and tirada < 0.052:
						cosas["caido"].append([punto, giro])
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
	_cache[c] = cosas
	return cosas


func _crear_parcela(c: Vector2i) -> Node3D:
	var nodo := Node3D.new()
	nodo.name = "Parcela_%d_%d" % [c.x, c.y]
	add_child(nodo)
	var origen := Vector3(c.x * TAM, 0, c.y * TAM)
	_crear_suelo(nodo, origen)
	_crear_agua(nodo, origen, c)
	_crear_carreteras(nodo, origen)
	var cosas := _cosas_de(c)
	var rnd := _azar_de(c, 5)
	if MundoVivo.on("arboles"):
		_crear_arboles(nodo, c, cosas)
	if MundoVivo.on("piedras"):
		_crear_piedras(nodo, c)
	for tipo in ["pino", "arbol", "muerto", "arbusto", "roca"]:
		var lista: Array = cosas[tipo]
		if lista.is_empty() or (MundoVivo.on("arboles") and tipo != "roca") or (MundoVivo.on("piedras") and tipo == "roca"):
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _mallas[tipo]
		mm.instance_count = lista.size()
		for i in lista.size():
			var esc := rnd.randf_range(0.8, 1.3)
			var t := Transform3D(Basis(Vector3.UP, rnd.randf_range(0, TAU)).scaled(Vector3.ONE * esc), _en_el_suelo(lista[i]) - Vector3(0, 0.06, 0))
			mm.set_instance_transform(i, t)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if tipo != "arbusto" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = TAM * (RADIO + 0.5)
		nodo.add_child(mmi)
	for cabana in cosas["cabana"]:
		var donde := _en_el_suelo(cabana[0]) - Vector3(0, 0.15, 0)
		var h := absi(hash(Vector2i(roundi(cabana[0].x), roundi(cabana[0].z))))
		if MundoVivo.on("ambiente") and h % 2 == 0:
			ambiente.casa(nodo, donde, cabana[1], h)  # la mitad son casas de material dañadas
		else:
			_crear_cabana(nodo, donde, cabana[1])
	if MundoVivo.on("ambiente"):
		ambiente.crear(nodo, c)
	if MundoVivo.on("plantas") and relieve.datos.has(c):
		_crear_plantas(nodo, c)
	_poner_gente(c, origen)
	# Los coches abandonados se quedan aunque te alejes (por si te llevas uno)
	for coche in cosas["coche"]:
		var clave := "coche_%d_%d" % [roundi(coche[0].x), roundi(coche[0].z)]
		if not mundo.has_node(clave):
			var v: Node3D = mundo.crear_coche(coche[0], coche[1], Vector2i(roundi(coche[0].x), roundi(coche[0].z)), true)
			v.name = clave
	return nodo


## Árboles de una parcela con los modelos nuevos (lote 3). Cada árbol: una variante de su especie
## (siempre la misma en el mismo sitio), tamaño de 0,8 a 1,3 y giro al azar. Niveles de detalle:
##   - parcelas a menos de CERCA_ARBOLES: el modelo (sin sombra) + el árbol simple solo para la sombra
##   - más lejos: el árbol simple de antes (con sombra), que gasta muy poco
func _crear_arboles(nodo: Node3D, c: Vector2i, cosas: Dictionary) -> void:
	var rnd := _azar_de(c, 5)
	var lejos := TAM * (RADIO + 0.5)
	for tipo in ["pino", "arbol", "sauce", "muerto", "arbusto", "joven", "caido", "tocon"]:
		var lista: Array = cosas[tipo]
		if lista.is_empty():
			continue
		var por_variante := {}
		var simples := []
		for item in lista:
			var p: Vector3 = item[0] if item is Array else item
			var giro: float = item[1] if item is Array else rnd.randf_range(0, TAU)
			var esc := rnd.randf_range(0.8, 1.3)
			var t := Transform3D(Basis(Vector3.UP, giro).scaled(Vector3.ONE * esc), _en_el_suelo(p) - Vector3(0, 0.06, 0))
			if tipo in ["pino", "arbol", "muerto", "sauce"]:
				simples.append(t)
			if tipo == "tocon":
				t.origin.y -= 0.1
				por_variante["tocon"] = por_variante.get("tocon", []) + [t]
				continue
			if tipo == "caido":
				t.origin.y -= 0.1  # el modelo ya está tumbado: un poco hundido en el suelo
			var v := _variante(tipo, p)
			por_variante[v] = por_variante.get(v, []) + [t]
		for v in por_variante:
			var malla: Mesh
			if typeof(v) == TYPE_STRING:
				malla = _malla_tocon()
			else:
				var datos: Array = ARBOLES[tipo][v]
				var rigidez := 6.0 if tipo in ["pino", "arbol", "sauce", "muerto"] else (3.0 if tipo != "caido" else 50.0)
				malla = Flora.malla(datos[0], datos[1], rigidez, 0.35)
			var cerca := CERCA_ARBOLES if tipo in ["pino", "arbol", "sauce", "muerto", "arbusto"] else 70.0
			var mmi := Flora.copias(malla, por_variante[v], false, cerca)
			mmi.name = "Arbol_%s_%s" % [tipo, str(v)]
			mmi.visibility_range_end_margin = 10.0
			nodo.add_child(mmi)
		if simples.is_empty():
			continue
		# Árbol simple: lejos se ve; cerca solo hace la sombra (el modelo no la hace: es caro)
		var tipo_simple: String = "arbol" if tipo == "sauce" else tipo
		var sombra := Flora.copias(_mallas[tipo_simple], simples, true, CERCA_ARBOLES)
		sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		sombra.visibility_range_end_margin = 10.0
		nodo.add_child(sombra)
		var lejano := Flora.copias(_mallas[tipo_simple], simples, true, lejos)
		lejano.visibility_range_begin = CERCA_ARBOLES
		lejano.visibility_range_begin_margin = 10.0
		lejano.visibility_range_end_margin = 0.0
		lejano.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		nodo.add_child(lejano)


## Qué variante de su especie es el árbol de este sitio (sale por los pesos de ARBOLES).
func _variante(tipo: String, p: Vector3) -> int:
	var lista: Array = ARBOLES[tipo]
	var r := float(absi(hash(Vector3i(roundi(p.x * 10), roundi(p.z * 10), semilla))) % 10000) / 10000.0
	for i in lista.size():
		r -= lista[i][2]
		if r <= 0.0:
			return i
	return lista.size() - 1


## Tocón: tronco cortado de 40 cm con la madera clara arriba (lo que queda al talar).
var _tocon: Mesh
func _malla_tocon() -> Mesh:
	if _tocon:
		return _tocon
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tronco := CylinderMesh.new()
	tronco.top_radius = 0.24
	tronco.bottom_radius = 0.32
	tronco.height = 0.45
	tronco.radial_segments = 9
	tronco.cap_top = false
	_pieza(st, tronco, Transform3D(Basis(), Vector3(0, 0.22, 0)), Color(0.3, 0.23, 0.17), 0.08)
	var corte := CylinderMesh.new()
	corte.top_radius = 0.23
	corte.bottom_radius = 0.23
	corte.height = 0.02
	corte.radial_segments = 9
	_pieza(st, corte, Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.44, 0)), Color(0.72, 0.58, 0.4))
	st.generate_normals()
	_tocon = st.commit()
	_tocon.surface_set_material(0, _material_color())
	return _tocon


## PIEDRAS de una parcela (lote 4). Todo sale de reglas (mismo mapa = mismas piedras):
##   - afloramientos: en taludes (pendiente > 0,1), grupos de 1-2 rocas grandes medio enterradas
##     con medianas y chicas alrededor
##   - secarral: grupos de rocas (a veces una grande); bosque: rocas con musgo; pradera: alguna
##     piedra suelta o un bloque grande solitario; orilla de lago: cantos rodados chicos
##   - grava: piedritas en el borde de las carreteras y en los senderos
##   - escombros y montones de tierra: alrededor de cabañas en ruinas, coches abandonados y del barrio
## Las grandes tienen sombra y choque; las chicas se ven solo de cerca (40 m).
func _piedras_de(c: Vector2i) -> Dictionary:
	if _cache_piedras.has(c):
		return _cache_piedras[c]
	var res := {"choques": []}
	var rnd := _azar_de(c, 404)
	var x0 := c.x * TAM
	var z0 := c.y * TAM
	var cosas := _cosas_de(c)
	var poner := func(tipo: String, v: int, p: Vector3, esc: float, hundir: float, inclinar: float) -> void:
		var alto: float = 0.6 if tipo == "monton" else PIEDRAS[tipo][v][1]
		var base := Basis(Vector3.UP, rnd.randf() * TAU)
		if inclinar > 0.0:
			var n: Vector3 = relieve.normal(p.x, p.z)
			base = Basis(Vector3.UP.cross(n).normalized(), Vector3.UP.angle_to(n) * 0.7) * base if n.y < 0.999 else base
			base = Basis(Vector3(rnd.randf() - 0.5, 0, rnd.randf() - 0.5).normalized(), rnd.randf() * inclinar) * base
		var suelo: float = relieve.pisable(p.x, p.z) + SUELO_Y
		var t := Transform3D(base.scaled(Vector3.ONE * esc), Vector3(p.x, suelo - alto * esc * hundir, p.z))
		var clave := "%s|%d" % [tipo, v]
		if not res.has(clave):
			res[clave] = []
		res[clave].append(t)
		if tipo == "grande" or (tipo == "mediana" and alto * esc > 0.75):
			res["choques"].append([Vector3(p.x, suelo - 0.2, p.z), alto * esc * (0.55 if tipo == "grande" else 0.45), alto * esc * (1.0 - hundir) + 0.2])
	var libre := func(px: float, pz: float) -> bool:
		return not (barrio.grow(3.0).has_point(Vector2(px, pz)) or _reservado(px, pz, 2.0) or en_carretera(px, pz, 0.8) or bioma(px, pz) == "lago")
	# Un grupo: rocas alrededor de un centro
	var grupo := func(p: Vector3, grandes: int, medianas: int, chicas: int, radio: float, musgo: bool) -> void:
		for k in grandes:
			var q := p + Vector3(rnd.randf_range(-1, 1), 0, rnd.randf_range(-1, 1)) * radio * 0.4
			poner.call("grande", rnd.randi() % 5, q, rnd.randf_range(0.7, 1.25), rnd.randf_range(0.25, 0.45), 0.25)
		for k in medianas:
			var q := p + Vector3(rnd.randf_range(-1, 1), 0, rnd.randf_range(-1, 1)) * radio
			if libre.call(q.x, q.z):
				poner.call("mediana", 4 if musgo and rnd.randf() < 0.7 else rnd.randi() % 4, q, rnd.randf_range(0.6, 1.4), 0.2, 0.4)
		for k in chicas:
			var q := p + Vector3(rnd.randf_range(-1, 1), 0, rnd.randf_range(-1, 1)) * radio * 1.3
			if libre.call(q.x, q.z):
				poner.call("chica", rnd.randi() % 5, q, rnd.randf_range(0.8, 2.2), 0.3, 0.5)
	for k in 170:
		var px := x0 + rnd.randf() * TAM
		var pz := z0 + rnd.randf() * TAM
		var tirada := rnd.randf()
		if not libre.call(px, pz):
			continue
		var m: PackedFloat32Array = relieve.mezcla(px, pz)
		var pend: float = 1.0 - relieve.normal(px, pz).y
		var p := Vector3(px, 0, pz)
		if pend > 0.1:  # afloramiento en el talud
			if tirada < 0.3:
				grupo.call(p, 1 + int(rnd.randf() < 0.4), rnd.randi_range(2, 4), rnd.randi_range(3, 6), 3.0, false)
		elif m[3] > 0.3:  # orilla: cantos rodados
			if tirada < 0.12:
				grupo.call(p, 0, int(rnd.randf() < 0.3), rnd.randi_range(3, 7), 1.6, false)
		elif m[4] > 0.5:  # secarral
			if tirada < 0.06:
				grupo.call(p, int(rnd.randf() < 0.3), rnd.randi_range(1, 3), rnd.randi_range(2, 5), 2.2, false)
			elif tirada < 0.07:
				poner.call("monton", 0, p, rnd.randf_range(0.8, 1.4), 0.0, 0.0)
		elif m[2] > 0.5:  # bosque: rocas con musgo
			if tirada < 0.05:
				grupo.call(p, int(rnd.randf() < 0.15), rnd.randi_range(1, 2), rnd.randi_range(1, 3), 1.8, true)
		elif m[5] < 0.3:  # pradera
			if tirada < 0.02:
				grupo.call(p, 0, 1, rnd.randi_range(1, 3), 1.2, false)
			elif tirada < 0.024:
				grupo.call(p, 1, 0, rnd.randi_range(0, 2), 1.5, false)  # bloque solitario
	# Las rocas de antes ahora son grupos chicos
	for q in cosas["roca"]:
		grupo.call(q, 0, rnd.randi_range(1, 2), rnd.randi_range(1, 3), 1.2, false)
	# Grava: piedritas sueltas en el borde de las carreteras y en los senderos
	for k in 260:
		var px := x0 + rnd.randf() * TAM
		var pz := z0 + rnd.randf() * TAM
		if not libre.call(px, pz):
			continue
		var m: PackedFloat32Array = relieve.mezcla(px, pz)
		if (m[5] > 0.35 and rnd.randf() < 0.6) or (m[1] > 0.85 and m[4] < 0.5 and rnd.randf() < 0.08):
			poner.call("chica", rnd.randi() % 5, Vector3(px, 0, pz), rnd.randf_range(0.6, 1.6), 0.35, 0.5)
	# Escombros y montones de tierra alrededor de cabañas en ruinas y coches abandonados
	var ruinas := []
	for cab in cosas["cabana"]:
		ruinas.append([cab[0], 6.5, rnd.randi_range(6, 10), true])
	for coche in cosas["coche"]:
		ruinas.append([coche[0], 3.5, rnd.randi_range(1, 3), false])
	for r in ruinas:
		for k in r[2]:
			var a := rnd.randf() * TAU
			var q: Vector3 = r[0] + Vector3(cos(a), 0, sin(a)) * rnd.randf_range(r[1] * 0.6, r[1])
			if libre.call(q.x, q.z) or not en_carretera(q.x, q.z, 0.0):
				poner.call("escombro", rnd.randi() % 3, q, rnd.randf_range(0.7, 1.4), 0.1, 0.1)
		if r[3] and rnd.randf() < 0.7:
			var a := rnd.randf() * TAU
			poner.call("monton", 0, r[0] + Vector3(cos(a), 0, sin(a)) * r[1] * 1.2, rnd.randf_range(0.8, 1.3), 0.0, 0.0)
	# Escombros en el borde del barrio (lo que quedó de lo que se cayó)
	var borde := barrio.grow(14.0)
	if borde.intersects(Rect2(x0, z0, TAM, TAM)):
		for k in 70:
			var px := x0 + rnd.randf() * TAM
			var pz := z0 + rnd.randf() * TAM
			if borde.has_point(Vector2(px, pz)) and libre.call(px, pz) and rnd.randf() < 0.3:
				poner.call("escombro" if rnd.randf() < 0.8 else "monton", rnd.randi() % 3, Vector3(px, 0, pz), rnd.randf_range(0.7, 1.3), 0.1, 0.1)
	_cache_piedras[c] = res
	return res


func _crear_piedras(nodo: Node3D, c: Vector2i) -> void:
	var datos := _piedras_de(c)
	for clave in datos:
		if clave == "choques":
			continue
		var partes: PackedStringArray = clave.split("|")
		var tipo: String = partes[0]
		var malla: Mesh
		if tipo == "monton":
			malla = _malla_monton()
		else:
			var d: Array = PIEDRAS[tipo][int(partes[1])]
			malla = _piedra_gris(Flora.malla(d[0], d[1], 999.0, 0.0), tipo != "escombro")
		var mmi := Flora.copias(malla, datos[clave], tipo == "grande", HASTA_PIEDRAS[tipo])
		mmi.name = "Piedra_" + clave.replace("|", "_")
		nodo.add_child(mmi)


## Las piedras de los modelos vienen marrones o anaranjadas: las paso a gris piedra (una vez por malla).
const TEXTURA_PIEDRA := preload("res://assets/mundo/suelo/piedra_color.jpg")
func _piedra_gris(malla: Mesh, gris: bool) -> Mesh:
	if not gris or malla.has_meta("gris"):
		return malla
	malla.set_meta("gris", true)
	for i in malla.get_surface_count():
		var m := malla.surface_get_material(i) as ShaderMaterial
		if m == null:
			continue
		var col: Color = m.get_shader_parameter("color")
		var l := clampf(col.r * 0.3 + col.g * 0.59 + col.b * 0.11, 0.35, 0.6)
		if m.get_shader_parameter("con_textura"):
			l = 0.5  # la textura viene anaranjada: color liso de piedra
			m.set_shader_parameter("con_textura", false)
		var verde := col.g > col.r * 1.15  # el musgo se queda verde
		m.set_shader_parameter("color", col.lerp(Color(l * 0.98, l * 0.96, l * 0.9), 0.3 if verde else 0.85))
		m.set_shader_parameter("rugosidad", 0.95)
		if not verde:  # textura de piedra de verdad (Poly Haven rock_face_03, CC0), pegada desde los tres lados
			m.set_shader_parameter("piedra", TEXTURA_PIEDRA)
			m.set_shader_parameter("con_piedra", true)
	return malla


## ORILLAS (lote 5): nenúfares en el agua poco honda cerca del borde, basura flotando (bidones,
## bolsas, neumáticos) y, ya en tierra, charcos en el barro de la orilla.
const ORILLA := {
	"nenufar": ["lilypad_1", 0.12],
	"bidon": ["barrel_2", 0.66],
	"bolsa": ["trash_bag_1", 0.5],
	"neumatico": ["tires_1", 1.0],
}
func _crear_orilla(nodo: Node3D, c: Vector2i) -> void:
	var rnd := _azar_de(c, 505)
	var sitios := {}
	var charcos := []
	for k in 500:
		var px := c.x * TAM + rnd.randf() * TAM
		var pz := c.y * TAM + rnd.randf() * TAM
		var o: float = relieve.orilla(px, pz)
		if o > 0.06:
			continue
		var tirada := rnd.randf()
		var giro := Basis(Vector3.UP, rnd.randf() * TAU)
		var tipo := ""
		var y: float = relieve.AGUA_Y
		if o < -0.004 and o > -0.04:
			if _ruido_detalle.get_noise_2d(px * 0.5, pz * 0.5) > 0.05 and tirada < 0.5:
				tipo = "nenufar"  # en manchones
				y += 0.005
			elif tirada < 0.012:
				tipo = ["bidon", "bolsa", "neumatico"][rnd.randi() % 3]
				y -= 0.25  # medio hundido
				giro = giro * Basis(Vector3.RIGHT, rnd.randf_range(0.3, 1.2))
		elif o > 0.0 and o < 0.03 and tirada < 0.04:
			charcos.append(Transform3D(giro.scaled(Vector3(rnd.randf_range(0.7, 1.6), 1.0, rnd.randf_range(0.6, 1.2))), Vector3(px, relieve.pisable(px, pz) + SUELO_Y + 0.015, pz)))
		if tipo == "":
			continue
		var esc := rnd.randf_range(0.7, 1.4) if tipo == "nenufar" else 1.0
		if not sitios.has(tipo):
			sitios[tipo] = []
		sitios[tipo].append(Transform3D(giro.scaled(Vector3.ONE * esc), Vector3(px, y, pz)))
	for tipo in sitios:
		var d: Array = ORILLA[tipo]
		var mmi := Flora.copias(Flora.malla(d[0], d[1], 999.0, 0.0), sitios[tipo], false, 80.0)
		mmi.name = "Orilla_" + tipo
		nodo.add_child(mmi)
	if not charcos.is_empty():
		var mmi := Flora.copias(_malla_charco(), charcos, false, 60.0)
		mmi.name = "Orilla_charco"
		nodo.add_child(mmi)


## Charco: un disco irregular, oscuro y que refleja (como el agua).
var _charco: Mesh
func _malla_charco() -> Mesh:
	if _charco:
		return _charco
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados := 10
	for i in lados:
		var a := i * TAU / lados
		var b := (i + 1) * TAU / lados
		var ra := 0.8 + 0.25 * sin(a * 3.0)
		var rb := 0.8 + 0.25 * sin(b * 3.0)
		for v in [Vector3.ZERO, Vector3(cos(a) * ra, 0, sin(a) * ra), Vector3(cos(b) * rb, 0, sin(b) * rb)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	_charco = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.14, 0.12)
	mat.metallic = 0.3
	mat.roughness = 0.05
	mat.metallic_specular = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_charco.surface_set_material(0, mat)
	return _charco


## Montón de tierra: una loma chata de 2,4 m con terrones encima.
var _monton: Mesh
func _malla_monton() -> Mesh:
	if _monton:
		return _monton
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var loma := SphereMesh.new()
	loma.radius = 1.2
	loma.height = 1.2
	loma.radial_segments = 12
	loma.rings = 6
	loma.is_hemisphere = true
	_pieza(st, loma, Transform3D(Basis().scaled(Vector3(1.0, 0.32, 0.8)), Vector3(0, -0.05, 0)), Color(0.45, 0.36, 0.25), 0.25)
	for k in 5:
		var terron := SphereMesh.new()
		terron.radius = 0.18
		terron.height = 0.3
		terron.radial_segments = 6
		terron.rings = 3
		var a := k * 1.3
		_pieza(st, terron, Transform3D(Basis(), Vector3(cos(a) * 0.6, 0.22 - 0.03 * k, sin(a) * 0.45)), Color(0.38, 0.3, 0.2), 0.3)
	st.generate_normals()
	_monton = st.commit()
	_monton.surface_set_material(0, _material_color())
	return _monton


## Plantas bajas de una parcela (lote 2). Cada una sale por una regla según lo que hay en ese
## punto del suelo (bioma, humedad, pendiente, si es orilla o borde de carretera) y siempre igual.
func _crear_plantas(nodo: Node3D, c: Vector2i) -> void:
	var d: Dictionary = relieve.datos[c]
	var m: PackedFloat32Array = d["mezcla"]
	var pend: PackedFloat32Array = d["pendiente"]
	var n: int = relieve.n_lado + 1
	var rnd := _azar_de(c, 77)
	var sitios := {}
	var x0 := c.x * TAM
	var z0 := c.y * TAM
	for k in 1300:
		var px := x0 + rnd.randf() * TAM
		var pz := z0 + rnd.randf() * TAM
		var i := clampi(roundi((px - x0) / Relieve.PASO), 0, n - 1)
		var j := clampi(roundi((pz - z0) / Relieve.PASO), 0, n - 1)
		var o := (j * n + i) * 7
		if pend[j * n + i] > 0.12 or barrio.grow(2.0).has_point(Vector2(px, pz)) or _reservado(px, pz, 1.0) or en_carretera(px, pz, 0.3):
			continue
		var tirada := rnd.randf()
		var hum := m[o + 6]
		var tipo := ""
		if m[o + 3] > 0.25:  # orilla de lago: juncos (no dentro del agua)
			if bioma(px, pz) != "lago" and tirada < 0.35:
				tipo = "junco" if rnd.randf() < 0.6 else "junco_fino"
		elif m[o + 2] > 0.5:  # bosque: helechos, hongos y plantitas de sombra
			if tirada < 0.3:
				tipo = "helecho"
			elif tirada < 0.34:
				tipo = "hongo" if rnd.randf() < 0.6 else "hongo_rojo"
			elif tirada < 0.39:
				tipo = "matita"
			elif tirada < 0.41:
				tipo = "violetas"
		elif m[o + 5] > 0.3:  # borde de carretera: yuyos y paja entre la grava
			if tirada < 0.12:
				tipo = "yuyo" if rnd.randf() < 0.5 else "paja"
		elif m[o + 4] > 0.5:  # secarral: matas de paja sueltas
			if tirada < 0.07:
				tipo = "paja" if rnd.randf() < 0.6 else "paja_alta"
			elif tirada < 0.085:
				tipo = "yuyo"
		elif m[o + 1] > 0.6:  # tierra pelada, cultivos y senderos: nada (el trigo lo pone el pasto)
			pass
		else:  # pradera: manchones de flores, tréboles, yuyos, y juncos donde es húmedo
			var manchon := _ruido_detalle.get_noise_2d(px * 0.35, pz * 0.35)
			if manchon > 0.15 and tirada < 0.4:
				tipo = ["flores_rosas", "flores_amarillas", "flor", "flor_alta", "trebol", "violetas"][rnd.randi() % 6]
			elif hum > 0.72 and tirada < 0.06:
				tipo = "junco_fino"
			elif tirada < 0.035:
				tipo = "yuyo"
			elif tirada < 0.06:
				tipo = "paja_alta" if m[o] > 0.4 else "trebol"
			elif tirada < 0.07:
				tipo = "flor"
		if tipo == "":
			continue
		var esc := rnd.randf_range(0.75, 1.3)
		var t := Transform3D(Basis(Vector3.UP, rnd.randf() * TAU).scaled(Vector3.ONE * esc), Vector3(px, relieve.pisable(px, pz) + SUELO_Y - 0.02, pz))
		if not sitios.has(tipo):
			sitios[tipo] = []
		sitios[tipo].append(t)
	for tipo in sitios:
		var datos: Array = PLANTAS[tipo]
		var mmi := Flora.copias(Flora.malla(datos[0], datos[1], datos[2]), sitios[tipo], false, datos[3])
		mmi.name = "Plantas_" + tipo
		nodo.add_child(mmi)


func _crear_suelo(nodo: Node3D, origen: Vector3) -> void:
	if MundoVivo.on("relieve") or MundoVivo.on("suelo"):
		var mezclado := MundoVivo.on("suelo")
		var suelo := MeshInstance3D.new()
		suelo.mesh = relieve.malla(Vector2i(roundi(origen.x / TAM), roundi(origen.z / TAM)), mezclado)
		suelo.material_override = relieve.material if mezclado else _mat_suelo
		suelo.position = origen
		suelo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.add_child(suelo)
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 16
	var paso := TAM / n
	for j in n:
		for i in n:
			var esquinas := [Vector2(i, j), Vector2(i + 1, j), Vector2(i, j + 1), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]
			for e in esquinas:
				var x: float = origen.x + e.x * paso
				var z: float = origen.z + e.y * paso
				st.set_color(_color_bioma(bioma(x, z), x, z))
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(x, z) * 0.22)
				st.add_vertex(Vector3(x, -0.04, z))
	st.index()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat_suelo
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.add_child(mi)


## Con "dibujo" y las orillas nuevas, el agua llega un poco más allá (queda escondida bajo el
## lomito de la orilla, y el borde que se ve es la curva donde el suelo corta el agua).
func _celdas_de_agua(origen: Vector3, dibujo := false) -> Array:
	var celdas := []
	var n := 16
	var paso := TAM / n
	var mas := dibujo and MundoVivo.on("orillas") and MundoVivo.on("relieve")
	for j in n:
		for i in n:
			var x := origen.x + (i + 0.5) * paso
			var z := origen.z + (j + 0.5) * paso
			if bioma(x, z) == "lago" or (mas and relieve.orilla(x, z) < 0.02):
				celdas.append(Rect2(origen.x + i * paso, origen.z + j * paso, paso, paso))
	return celdas


func _crear_agua(nodo: Node3D, origen: Vector3, _c: Vector2i) -> void:
	var celdas := _celdas_de_agua(origen, true)
	if celdas.is_empty():
		return
	if MundoVivo.on("orillas") and MundoVivo.on("relieve"):
		_crear_orilla(nodo, _c)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in celdas:
		var a := Vector3(r.position.x, 0.03, r.position.y)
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
		if MundoVivo.on("carreteras"):
			_tramo_nuevo(nodo, t, este_oeste)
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


## Un trozo de carretera que sigue el relieve: una tira de 2 m de largo por tramo, con cinco
## vértices a lo ancho. Las rayas, los baches y el borde roto los dibuja shaders/carretera.gdshader.
func _tramo_nuevo(nodo: Node3D, r: Rect2, este_oeste: bool) -> void:
	var largo: float = r.size.x if este_oeste else r.size.y
	var medio := ANCHO_CARRETERA / 2.0
	var eje: float = r.get_center().y if este_oeste else r.get_center().x
	var desde: float = r.position.x if este_oeste else r.position.y
	var pasos := maxi(1, ceili(largo / Relieve.PASO))
	var a_lo_ancho: Array[float] = [-medio, -medio * 0.5, 0.0, medio * 0.5, medio]
	var vertices := PackedVector3Array()
	var normales := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for k in pasos + 1:
		var l := minf(k * Relieve.PASO, largo)
		for a in a_lo_ancho:
			var x: float = desde + l if este_oeste else eje + a
			var z: float = eje + a if este_oeste else desde + l
			vertices.append(Vector3(x, relieve.pisable(x, z) + SUELO_Y + 0.045, z))
			normales.append(relieve.normal(x, z, 1.0))
			uvs.append(Vector2(a, desde + l))
	var ancho := a_lo_ancho.size()
	for k in pasos:
		for j in ancho - 1:
			var v := k * ancho + j
			# El orden de los vértices cambia según hacia dónde va la tira, para que mire hacia arriba
			if este_oeste:
				indices.append_array([v, v + ancho, v + 1, v + 1, v + ancho, v + ancho + 1])
			else:
				indices.append_array([v, v + 1, v + ancho, v + 1, v + ancho + 1, v + ancho])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normales
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = _mat_carretera
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.add_child(mi)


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

func _crear_fisica(c: Vector2i) -> Node3D:
	var cuerpo := StaticBody3D.new()
	add_child(cuerpo)
	var cosas := _cosas_de(c)
	for tipo in ["pino", "arbol", "muerto", "sauce"]:
		for p in cosas[tipo]:
			var forma := CollisionShape3D.new()
			var cil := CylinderShape3D.new()
			cil.radius = 0.3
			cil.height = 3.0
			forma.shape = cil
			forma.position = _en_el_suelo(p) + Vector3(0, 1.5, 0)
			cuerpo.add_child(forma)
	# Troncos caídos: se pueden saltar pero no atravesar
	for caido in cosas["caido"]:
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(1.2, 0.5, 1.2)  # solo el medio (la punta del tronco se puede pisar)
		forma.shape = caja
		forma.transform = Transform3D(Basis(Vector3.UP, caido[1]), _en_el_suelo(caido[0]) + Vector3(0, 0.25, 0))
		cuerpo.add_child(forma)
	for cabana in cosas["cabana"]:
		var base := Transform3D(Basis(Vector3.UP, cabana[1]), _en_el_suelo(cabana[0]) - Vector3(0, 0.15, 0))
		for pared in [[Vector3(5, 2.4, 0.2), Vector3(0, 1.2, -2)], [Vector3(0.2, 2.4, 4), Vector3(-2.5, 1.2, 0)], [Vector3(0.2, 1.3, 4), Vector3(2.5, 0.65, 0)], [Vector3(2.2, 2.4, 0.2), Vector3(-1.4, 1.2, 2)]]:
			var forma := CollisionShape3D.new()
			var caja := BoxShape3D.new()
			caja.size = pared[0]
			forma.shape = caja
			forma.transform = base * Transform3D(Basis(), pared[1])
			cuerpo.add_child(forma)
	# Piedras grandes (lote 4): no se atraviesan
	if MundoVivo.on("piedras"):
		for ch in _piedras_de(c)["choques"]:
			var forma := CollisionShape3D.new()
			var cil := CylinderShape3D.new()
			cil.radius = ch[1]
			cil.height = ch[2]
			forma.shape = cil
			forma.position = ch[0] + Vector3(0, ch[2] * 0.5, 0)
			cuerpo.add_child(forma)
	if MundoVivo.on("ambiente"):
		ambiente.choques(cuerpo, c)
	# El agua: no se puede entrar
	for r in _celdas_de_agua(Vector3(c.x * TAM, 0, c.y * TAM)):
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(r.size.x, 2, r.size.y)
		forma.shape = caja
		forma.position = Vector3(r.get_center().x, 1, r.get_center().y)
		cuerpo.add_child(forma)
	return cuerpo


## El árbol del campo más cercano a un punto (para talarlo), o Vector3.INF.
func arbol_cerca(p: Vector3, distancia: float) -> Vector3:
	var c := Vector2i(floori(p.x / TAM), floori(p.z / TAM))
	var mejor := Vector3.INF
	var d_mejor := distancia
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var cosas := _cosas_de(c + Vector2i(dx, dz))
			for tipo in ["pino", "arbol", "muerto", "sauce"]:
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
	_cache_piedras.erase(c)
	if ambiente: ambiente.olvidar(c)
	if parcelas.has(c):
		parcelas[c].queue_free()
		parcelas[c] = _crear_parcela(c)
	if con_fisica.has(c):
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
	for m in _materiales_arbol + Flora.materiales:
		m.set_shader_parameter("desvanecer_cerca", si)


## Círculo transparente (ver corte_camara.gd): lo que quede entre la cámara y el
## jugador se deshace en puntitos alrededor de él. radio = 0 lo apaga.
func poner_corte(pos_camara: Vector3, pos_jugador: Vector3, radio: float) -> void:
	for m in _materiales_arbol + Flora.materiales:
		m.set_shader_parameter("pos_camara", pos_camara)
		m.set_shader_parameter("pos_jugador", pos_jugador)
		m.set_shader_parameter("radio", radio)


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
	_cache_piedras.clear()
	if ambiente: ambiente.olvidar()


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
		tramo.visible = not MundoVivo.on("suelo")  # con el suelo nuevo, el sendero va pintado en el suelo
		add_child(tramo)
		_tramos_camino.append(tramo)
	bosques.append(Rect2(minimo, maximo - minimo).grow(45.0))
	_cache.clear()
	_cache_piedras.clear()
	if ambiente: ambiente.olvidar()
	relieve.olvidar_todo()
	relieve.poner_camino()
	for c in parcelas.keys():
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
		gente[c] = lista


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
