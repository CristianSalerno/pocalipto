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
##
## Cómo se crea una parcela (R-03 + mundo vivo): _calcular_parcela() hace TODAS las cuentas
## (relieve, suelo, árboles, piedras, plantas, ambientación, orillas...) sin tocar nodos, así que
## puede ir en otro núcleo del procesador. Después _armar_parcela(), en el hilo principal, solo
## engancha las mallas ya calculadas. Sin hilos se llaman las dos seguidas.

const Hilos := preload("res://scripts/hilos.gd")
const CorteCamara = preload("res://scripts/3d/corte_camara.gd")
const Agua = preload("res://scripts/3d/agua.gd")
const Relieve = preload("res://scripts/3d/relieve.gd")
const Flora = preload("res://scripts/3d/flora.gd")
const Corteza = preload("res://scripts/3d/corteza.gd")
## Piezas de árbol hechas por código (interruptor "arboles_nuevos"): tipo -> cuántas variantes,
## hasta dónde se ven y si hacen sombra. Ver scripts/3d/corteza.gd.
const PIEZAS_NUEVAS := {"tronco_grande": [3, 80.0, true], "viejo": [3, 110.0, true], "rama": [4, 45.0, false]}
var _piezas_nuevas := {}  # tipo -> [ArrayMesh] (se hacen al cargar)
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
var _cache_piedras := {}  # Vector2i -> {"tipo|variante": [Transform3D], "choques": [[pos, radio, alto]]}
## RENDIMIENTO (21/12/2026): las cajas de choque del agua de cada parcela, calculadas en el hilo
## de la parcela (antes se calculaban al crear los choques, en el hilo principal: hasta 20 ms de
## golpe = tirón). Vector2i -> {"nueva": bool, "hondas": [Rect2], "mojadas": [Rect2]}
var _cache_agua := {}
var ambiente  # scripts/3d/ambiente.gd (lote 6)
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
	"paja_alta": ["grass_wispy_2", 0.7, 0.4, 50.0],
	"junco": ["tall_grass_1", 1.0, 0.5, 60.0],
	"junco_fino": ["grass_7", 0.8, 0.5, 50.0],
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
var cerros: Array = []  # los cerros (scripts/3d/cerros/cerro.gd): los apunta scripts/modulos/cerros.gd
var barrio := Rect2()  # zona del barrio (ahí no se crea campo)
var carreteras_x: Array[float] = []  # carreteras que van de oeste a este (su z)
var carreteras_z: Array[float] = []  # carreteras que van de norte a sur (su x)
var parcelas := {}  # Vector2i -> Node3D
var gente := {}  # Vector2i -> infectados y supervivientes que salieron en esa parcela
const INFECTADOS_CAMPO_MAX := 18  # como mucho, a la vez, por el campo
var con_fisica := {}  # Vector2i -> Node3D (los choques de esa parcela)
var arboles_talados := {}  # "x,z" -> true (para que no vuelvan a salir)
var cumbres: Array[Rect2] = []  # la punta de los cerros legendarios: sin árboles, pero sin aplanar el suelo
var reservas: Array[Rect2] = []:  # zonas sin árboles (la fábrica...)
	set(v):
		reservas = v
		_rejilla_de = -1
const REJILLA := 128.0          # m de cada casilla de la rejilla de zonas reservadas
const REJILLA_MARGEN := 50.0    # hasta esta distancia de una zona, la rejilla la devuelve
var _rejilla := {}              # Vector2i -> Array de Rect2 (las zonas que tocan esa casilla)
var _rejilla_de := -1           # con cuántas zonas se armó
var bosques: Array[Rect2] = []  # zonas que siempre son bosque (el camino de la bici)
var camino: PackedVector2Array = []  # sendero de tierra (x, z) por el bosque
var _tramos_camino: Array[MeshInstance3D] = []
var _camino_nuevo: MeshInstance3D  # el sendero con el estilo nuevo (scripts/3d/caminos_tierra.gd)
var _ruido_bioma := FastNoiseLite.new()
var _ruido_humedad := FastNoiseLite.new()
var _ruido_detalle := FastNoiseLite.new()
var _ruido_claros := FastNoiseLite.new()  # claros del bosque (lote 3)
var foco := Vector3.INF  # si se pone, el campo se crea ahí y no alrededor del jugador (el final de la planta visto desde lejos)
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
var costa: RefCounted  # el mar y el río (scripts/3d/mar/costa.gd); null con el interruptor "mar" apagado
var relieve: RefCounted  # lomas, taludes y de qué está hecho el suelo (scripts/3d/relieve.gd)
var _mat_carretera: ShaderMaterial
var red: RedCaminos = null  # montañas y caminos que siguen el terreno (red_caminos.gd); null = calles rectas de antes
var pueblos: Array = []  # los pueblos nuevos {r: lo reservado, puntos: [[entrada, hacia fuera]], nivel}
var semaforos: Array = []  # [punto, giro] (los apuntan los pueblos y los dibuja red_malla)
var red_malla: RedMalla = null  # y cómo se dibujan (red_malla.gd)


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
	Trazado.quietos = []
	relieve = Relieve.new()
	relieve.configurar(self, semilla)
	MundoVivo.relieve = relieve
	MundoVivo.cambiada.connect(_al_cambiar_mejora)
	Fisica.cambiada.connect(_al_cambiar_fisica)
	_materiales()
	_mallas_de_arboles()
	_buscar_carreteras(tam_barrio)
	_ver_suelo_del_barrio.call_deferred()  # (cuando ya están el mar, los puentes y los lugares)
	if Fisica.on("mar") and MundoVivo.on("relieve") and not mundo.en_patio():
		costa = load("res://scripts/3d/mar/costa.gd").new()
		costa.configurar(self, semilla)
		reservas.append_array(costa.reservas())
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
	# Al encender o apagar el agua nueva, se rehacen los choques de las parcelas cercanas
	Fisica.cambiada.connect(func(clave, _v):
		if clave == "agua":
			for c in con_fisica.keys():
				if con_fisica[c] != null:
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
	_mat_carretera = ShaderMaterial.new()
	_mat_carretera.shader = load("res://shaders/carretera.gdshader")
	# Por su borde suavizado, Godot la dibuja con lo transparente: después de los mantos (-10 y -9) y antes
	# que el resto. Sin esto tapaba, según el sitio, charcos, fuego y humo que tenía encima.
	_mat_carretera.render_priority = -8
	_mat_carretera.set_shader_parameter("color", load("res://assets/mundo/suelo/asfalto_color.jpg"))
	_mat_carretera.set_shader_parameter("relieve", load("res://assets/mundo/suelo/asfalto_relieve.jpg"))
	_mat_carretera.set_shader_parameter("ruido", Relieve.textura_ruido())
	_mat_carretera.set_shader_parameter("mojado", 0.0)
	_mat_carretera.set_shader_parameter("medio", ANCHO_CARRETERA / 2.0)


## Al encender o apagar una mejora del mundo (menú F2), el campo se vuelve a crear.
func _al_cambiar_mejora(clave: String, _valor: bool) -> void:
	if clave in ["relieve", "suelo", "carreteras", "plantas", "arboles", "piedras", "orillas", "ambiente", "telas"]:
		rehacer()


## Interruptor "arboles_nuevos": corteza en los modelos y piezas nuevas del campo.
func _al_cambiar_fisica(clave: String, valor: bool) -> void:
	if clave == "arboles_nuevos":
		Flora.poner_corteza(valor)
		_tocon = null
		rehacer()


## Con todos los lugares ya puestos, las lagunas se apartan de las carreteras y de los lugares que
## pisaban (interruptor "caminos_secos").
func secar_caminos() -> void:
	var seco := _apartar_lagunas()
	if mundo.calles_nuevas and MundoVivo.on("relieve"):
		var nueva := RedCaminos.new(self, mundo.semilla_mapa)
		red_malla = RedMalla.new(self, nueva)
		relieve.montes = nueva
		nueva.construir()
		red = nueva
		relieve.material.set_shader_parameter("sendas", 1.0)  # (los senderos se ven también en la roca)
	if red or seco:
		rehacer()
	if red and mundo.modulo("propaganda") and mundo.modulo("propaganda").has_method("seguir_red"):
		mundo.modulo("propaganda").seguir_red()


func _apartar_lagunas() -> bool:
	if costa == null or not Fisica.on("caminos_secos"):
		return false
	costa.caminos_eo = carreteras_x.duplicate()
	costa.caminos_ns = carreteras_z.duplicate()
	costa.margen_rio = 160.0
	var con_laguna: Array[Rect2] = []
	for r: Rect2 in reservas:
		if r.size.x > 10.0 and _toca_laguna(r.grow(6.0)):
			con_laguna.append(r)
	costa.secos.append_array(con_laguna)
	_cache.clear()
	_cache_piedras.clear()
	_cache_agua.clear()
	if ambiente: ambiente.olvidar()
	return true


## ¿Hay laguna (no mar ni río) en ese rectángulo?
func _toca_laguna(r: Rect2) -> bool:
	for i in 7:
		for j in 7:
			var p := r.position + r.size * Vector2(i, j) / 6.0
			if costa.bioma(p.x, p.y) == "" and bioma(p.x, p.y) == "lago":
				return true
	return false


func rehacer() -> void:
	_olvidar_calculos()
	relieve.olvidar_todo()
	relieve.poner_camino()
	for c in parcelas.keys():
		if parcelas[c] != null:
			parcelas[c].queue_free()
		_quitar_gente(c)
	parcelas.clear()
	for c in con_fisica.keys():
		if con_fisica[c] != null:
			con_fisica[c].queue_free()
	con_fisica.clear()
	_cache.clear()
	_cache_piedras.clear()
	_cache_agua.clear()
	if ambiente: ambiente.olvidar()
	_ultima = Vector2i(999999, 999999)
	_poner_camino_nuevo()  # (el relieve pudo cambiar)
	_ver_camino()
	_ver_suelo_del_barrio()


## Con el suelo nuevo, el pasto del barrio lleva el mismo material que el campo (scripts/3d/suelos/suelo_barrio.gd).
func _ver_suelo_del_barrio() -> void:
	SueloBarrio.vestir_cesped(mundo, relieve, MundoVivo.on("suelo"))
	SueloBarrio.empalmar(mundo, self)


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
		caja.size = Vector3(MEDIO_MUNDO * 2.0 + 2.0, 160, 1) if horizontal else Vector3(1, 160, MEDIO_MUNDO * 2.0 + 2.0)  # (más alta que cualquier loma)
		forma.shape = caja
		limite.add_child(forma)
		var signo := -1.0 if lado % 2 == 0 else 1.0
		limite.position = centro + (Vector3(0, 40, signo * MEDIO_MUNDO) if horizontal else Vector3(signo * MEDIO_MUNDO, 40, 0))
		if lado == 0 and costa:
			limite.position.z = costa.z_muro  # en el mar, mucho antes: justo detrás de las boyas
		add_child(limite)


# ---------------------------------------------------------------- qué hay en cada sitio

## El bioma de un punto: "bosque", "pradera", "campo", "secarral" o "lago".
func bioma(x: float, z: float) -> String:
	if costa:
		var de_costa: String = costa.bioma(x, z)
		if de_costa != "":
			return de_costa
	for r in bosques:
		if r.has_point(Vector2(x, z)):
			return "bosque"
	var lejos := Vector2(x - centro.x, z - centro.z).length()
	var b := _ruido_bioma.get_noise_2d(x, z)
	var h := _ruido_humedad.get_noise_2d(x, z)
	if lejos < 70.0:
		b *= lejos / 70.0  # alrededor del barrio, campo abierto
	if b < -0.42 and lejos > 120.0 and (costa == null or b + costa.secar(x, z) < -0.42):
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
const LAGO_AGUA_Y := -0.1  # altura del agua de los lagos sin el relieve (algo por debajo del suelo seco)


## Profundidad del fondo del lago (0 fuera del lago). Sube suave hacia la orilla.
## (Sin el relieve; con el relieve, la orilla la hace relieve.gd con la misma hondura.)
func hondura_lago(x: float, z: float) -> float:
	if costa:
		var h: float = costa.hondura(x, z)
		if h > 0.0:
			return h
	if Vector2(x - centro.x, z - centro.z).length() <= 120.0:
		return 0.0
	var falta := -0.42 - _ruido_bioma.get_noise_2d(x, z)
	if costa and falta > 0.0:
		falta -= costa.secar(x, z)
	if falta <= 0.0:
		return 0.0
	return LAGO_HONDO * smoothstep(0.0, LAGO_ORILLA, falta)


func _con_relieve() -> bool:
	return MundoVivo.on("relieve") and MundoVivo.on("orillas")


## Altura del agua de los lagos (con el relieve nuevo, la de relieve.gd).
func agua_y() -> float:
	return Relieve.AGUA_Y if _con_relieve() else LAGO_AGUA_Y


## Para agua.gd: Vector2(profundidad del agua, altura del fondo). Sin agua: (0, 0).
func agua_en(x: float, z: float) -> Vector2:
	if costa and costa.losa(x, z):
		return Vector2.ZERO
	var fondo: float
	if _con_relieve():
		if relieve.orilla(x, z) > 0.02:
			return Vector2.ZERO
		fondo = relieve.pisable(x, z) + SUELO_Y
	else:
		fondo = SUELO_Y - hondura_lago(x, z)
	var hondo := agua_y() - fondo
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


## MUNDO LLENO: dónde hay gente (0 o más) y dónde manda el desierto (menos de 0, como una cuarta parte del mapa).
## Son manchas grandes, de un kilómetro o más: lo usan las casas de campo, los lugares de la ruta y lo que hay tirado.
var _vida: FastNoiseLite

func preparar_vida() -> void:
	_vida = FastNoiseLite.new()
	_vida.seed = mundo.semilla_mapa + 4417
	_vida.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_vida.fractal_octaves = 2
	_vida.frequency = 1.0 / 2200.0


func vida_en(x: float, z: float) -> float:
	return _vida.get_noise_2d(x, z) + 0.2 if _vida else 1.0


func en_carretera(x: float, z: float, margen := 0.0) -> bool:
	if red:
		var ds := red.distancias(x, z)
		return minf(ds.x, ds.y) < margen or red.tunel(x, z, 12.0, 6.0) != -INF
	for cz in carreteras_x:
		if absf(z - cz) < ANCHO_CARRETERA / 2.0 + margen:
			return true
	for cx in carreteras_z:
		if absf(x - cx) < ANCHO_CARRETERA / 2.0 + margen:
			return costa == null or costa.con_carretera(z)
	return false


## Parcelas que se ven alrededor: en calidad muy baja, una menos (la niebla ya las tapa)
static func radio() -> int:
	return RADIO - 1 if Ajustes.con_flojo("flojo_vista") else RADIO


## Vuelve a mirar qué parcelas hacen falta (al cambiar la calidad en mitad de la partida)
func revisar_radio() -> void:
	_ultima = Vector2i(999999, 999999)


# ---------------------------------------------------------------- crear y borrar parcelas

func _process(_delta: float) -> void:
	if mundo == null or mundo.jugador == null:
		return
	var p: Vector3 = foco if foco.is_finite() else mundo.jugador.global_position
	if red:
		red_malla.seguir(mundo.jugador.global_position)
	var aqui := Vector2i(floori(p.x / TAM), floori(p.z / TAM))
	if aqui != _ultima:
		_ultima = aqui
		_pendientes.clear()
		# Las más cercanas primero
		var lista: Array[Vector2i] = []
		for dz in range(-radio(), radio() + 1):
			for dx in range(-radio(), radio() + 1):
				lista.append(aqui + Vector2i(dx, dz))
		lista.sort_custom(func(a, b): return (a - aqui).length_squared() < (b - aqui).length_squared())
		for c in lista:
			if not parcelas.has(c) and _dentro_del_mundo(c):
				_pendientes.append(c)
		var repartir: bool = Reparto.activo()
		# Borrar las lejanas
		for c in parcelas.keys():
			if absi(c.x - aqui.x) > radio() + 1 or absi(c.y - aqui.y) > radio() + 1:
				if parcelas[c] != null:
					if repartir:
						Reparto.borrar(parcelas[c])
					else:
						parcelas[c].queue_free()
				parcelas.erase(c)
				relieve.olvidar(c)
				_quitar_gente(c)
		for c in con_fisica.keys():
			if absi(c.x - aqui.x) > RADIO_FISICA or absi(c.y - aqui.y) > RADIO_FISICA:
				if con_fisica[c] != null:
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
						if Ajustes.con_ahorro("montaje_fino"):
							_esperan_fisica[c] = true  # (en cuanto el hilo tenga sus choques: _atender_fisica)
							continue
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
	if not _esperan_fisica.is_empty() or not _tareas_fisica.is_empty():
		_atender_fisica()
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
		parcelas[c] = _crear_parcela(c, datos, Ajustes.con_ahorro("creacion_fina") and Reparto.activo())


func _fisica_encargada(c: Vector2i) -> void:
	if con_fisica.has(c) and con_fisica[c] == null:
		con_fisica[c] = _crear_fisica(c)


## Materiales que pueden salir más tarde aunque al empezar no los use nadie (R-02: se preparan
## en la pantalla de carga, ver precalentar.gd).
func materiales_para_precalentar() -> Array:
	var lista: Array = [_mat_suelo, _mat_agua, _mat_asfalto, _mat_raya, _mat_madera, _mat_teja, _mat_carretera]
	if relieve and relieve.material:
		lista.append(relieve.material)
	if red_malla:
		lista.append_array(red_malla.materiales())
	return lista + _precargar_modelos() + _materiales_arbol


## Carga ya (en la pantalla de carga) todos los modelos que pueden salir en el campo, en vez de
## la primera vez que aparece cada uno (cargar un modelo eran 50-130 ms de congelamiento).
## Devuelve sus materiales, para precalentarlos también.
func _precargar_modelos() -> Array:
	var mallas: Array[Mesh] = []
	if MundoVivo.on("arboles"):
		for tipo in ARBOLES:
			var rigidez := 6.0 if tipo in ["pino", "arbol", "sauce", "muerto"] else (3.0 if tipo != "caido" else 50.0)
			for d in ARBOLES[tipo]:
				mallas.append(Flora.malla(d[0], d[1], rigidez, 0.35))
		mallas.append(_malla_tocon())
	if MundoVivo.on("piedras"):
		for tipo in PIEDRAS:
			for d in PIEDRAS[tipo]:
				mallas.append(_piedra_gris(Flora.malla(d[0], d[1], 999.0, 0.0), tipo != "escombro"))
		mallas.append(_malla_monton())
	if MundoVivo.on("plantas"):
		for nombre in PLANTAS:
			var d: Array = PLANTAS[nombre]
			mallas.append(Flora.malla(d[0], d[1], d[2]))
	if MundoVivo.on("orillas"):
		for nombre in ORILLA:
			var d: Array = ORILLA[nombre]
			mallas.append(Flora.malla(d[0], d[1], 999.0, 0.0))
		mallas.append(_malla_charco())
	if MundoVivo.on("ambiente") and ambiente:
		for nombre in ambiente.MODELOS:
			var m: Array = ambiente.MODELOS[nombre]
			mallas.append(ambiente._tenir(Flora.malla(m[0], m[1], 999.0, 0.0), m[2]))
		# Lo que se dibuja por código (una vez): si no, lo paga la primera parcela que lo use
		mallas.append(ambiente.malla_poste())
		ambiente.textura_mancha()
		ambiente._crear_telas([]).free()
		mallas.append(ambiente._malla_tela)
	# Las cajas de las cabañas y casas en ruinas (cada tamaño se hace una vez y cuesta)
	var suelta := Node3D.new()
	_crear_cabana(suelta, Vector3.ZERO, 0.0)
	if MundoVivo.on("ambiente") and ambiente:
		ambiente.pasos_casa(suelta, Vector3.ZERO, 0.0, 1)
	suelta.free()
	var mats := []
	for malla in mallas:
		for s in malla.get_surface_count():
			var mat := malla.surface_get_material(s)
			if mat and not mat in mats:
				mats.append(mat)
	return mats


func _dentro_del_mundo(c: Vector2i) -> bool:
	var medio := Vector2((c.x + 0.5) * TAM - centro.x, (c.y + 0.5) * TAM - centro.z)
	return absf(medio.x) < MEDIO_MUNDO + TAM and absf(medio.y) < MEDIO_MUNDO + TAM


## Crea todo ya (sin esperar a los fotogramas): para las pruebas y al empezar.
func crear_todo_ya() -> void:
	_process(0.0)
	while not _tareas.is_empty():
		_recoger_calculos(true)
	while not _esperan_fisica.is_empty():
		_atender_fisica(true)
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
	_vigilar_caches()
	var cosas := _calcular_cosas(c, arboles_talados)
	_cache[c] = cosas
	return cosas


## Que las cachés no crezcan sin fin.
func _vigilar_caches() -> void:
	if _cache.size() > 400:
		_cache.clear()
		_cache_piedras.clear()
		_cache_agua.clear()
		if ambiente: ambiente.olvidar()


## Lo mismo, sin tocar la caché (se puede llamar desde un hilo aparte).
func _calcular_cosas(c: Vector2i, talados: Dictionary) -> Dictionary:
	var rnd := _azar_de(c)
	var cosas := {"pino": [], "arbol": [], "muerto": [], "arbusto": [], "roca": [], "cabana": [], "coche": [], "sauce": [], "joven": [], "caido": [], "tocon": [], "bici": [], "tronco_grande": [], "viejo": [], "rama": []}
	var nuevos: bool = MundoVivo.on("arboles")
	var piezas: bool = nuevos and Fisica.on("arboles_nuevos")  # troncos caídos, viejos, ramas, bosquecitos
	var origen := Vector2(c.x * TAM, c.y * TAM)
	var paso := 3.2
	var y := 0.0
	while y < TAM:
		var x := 0.0
		while x < TAM:
			var px := origen.x + x + rnd.randf_range(0.0, paso)
			var pz := origen.y + y + rnd.randf_range(0.0, paso)
			x += paso
			if barrio.grow(6.0).has_point(Vector2(px, pz)) or en_carretera(px, pz, 2.5) or _tapado(px, pz, 1.5) or _en_camino(px, pz, 2.6):
				continue
			var b := bioma(px, pz)
			var tirada := rnd.randf()
			var giro := float(absi(hash(Vector2i(roundi(px * 10), roundi(pz * 10)))) % 6283) / 1000.0  # sale del sitio: no cambia el azar de lo demás
			var punto := Vector3(px, 0, pz)
			if talados.has("%d,%d" % [roundi(px * 10), roundi(pz * 10)]):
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
					elif piezas and tirada < 0.585:
						cosas["tronco_grande"].append([punto, giro])
					elif piezas and tirada < 0.605:
						cosas["rama"].append([punto, giro])
					elif piezas and tirada < 0.61:
						cosas["viejo"].append([punto, giro])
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
					elif piezas and tirada < 0.09:
						cosas["rama"].append([punto, giro])
					elif piezas and tirada < 0.093:
						cosas["viejo"].append([punto, giro])
					elif piezas and tirada < 0.096:
						cosas["tronco_grande"].append([punto, giro])
				"secarral":
					if tirada < 0.02:
						cosas["muerto"].append(punto)
					elif tirada < 0.04:
						cosas["roca"].append(punto)
					elif nuevos and tirada < 0.048:
						cosas["tocon"].append([punto, giro])
					elif nuevos and tirada < 0.052:
						cosas["caido"].append([punto, giro])
					elif piezas and tirada < 0.062:
						cosas["viejo"].append([punto, giro])
					elif piezas and tirada < 0.075:
						cosas["rama"].append([punto, giro])
					elif piezas and tirada < 0.081:
						cosas["tronco_grande"].append([punto, giro])
				"campo":
					pass
		y += paso
	# Una cabaña en ruinas de vez en cuando (no en bosque cerrado ni en el lago)
	var sitio := origen + Vector2(rnd.randf_range(12, TAM - 12), rnd.randf_range(12, TAM - 12))
	if rnd.randf() < 0.18 and bioma(sitio.x, sitio.y) in ["pradera", "secarral", "campo"] and not en_carretera(sitio.x, sitio.y, 6.0) and not barrio.grow(20).has_point(sitio) and not _reservado(sitio.x, sitio.y, 10.0):
		cosas["cabana"].append([Vector3(sitio.x, 0, sitio.y), rnd.randf_range(0, TAU)])
	# Vehículos en el arcén de TODAS las carreteras: en una de cada dos parcelas hay uno seguro
	# (como mucho ~130 m sin ver ninguno) y en las demás, a veces.
	for eo in [true, false]:
		for fijo in (carreteras_x if eo else carreteras_z):
			var desde: float = origen.y if eo else origen.x
			if fijo < desde or fijo >= desde + TAM:
				continue
			if rnd.randf() > (1.0 if posmod(c.x + c.y, 2) == 0 else 0.3):
				continue
			for intento in 5:
				var a := (origen.x if eo else origen.y) + rnd.randf_range(6, TAM - 6)
				var lado := 1.0 if rnd.randf() < 0.5 else -1.0
				var lat: float = fijo + (ANCHO_CARRETERA / 2.0 - 1.0) * lado
				var p := Vector2(a, lat) if eo else Vector2(lat, a)
				if barrio.grow(12).has_point(p) or _reservado(p.x, p.y, 6.0) or _cerca_de_cruce(a, eo) or (costa and costa.estorba(p.x, p.y)):
					continue
				# Mirando hacia donde iba (por la derecha), algo torcido
				var rumbo := (-PI / 2.0 if lado > 0.0 else PI / 2.0) if eo else (0.0 if lado > 0.0 else PI)
				var torcido := rnd.randf_range(-0.25, 0.25)
				if not MundoVivo.on("ambiente"):  # con la ambientación, cada uno tiene su historia (escenas_ruta.gd)
					cosas["coche"].append([Vector3(p.x, 0, p.y), rumbo + torcido])
				break
	# Bicis abandonadas: tiradas en el arcén, o apoyadas contra la pared de atrás de una cabaña.
	# Cada una: [posición, giro, apoyada (ángulo), tirada (lado)]
	for cz in carreteras_x:
		if cz >= origen.y and cz < origen.y + TAM and rnd.randf() < 0.12:
			var bx := origen.x + rnd.randf_range(6, TAM - 6)
			var bz := cz + (ANCHO_CARRETERA / 2.0 + 0.9) * (1 if rnd.randf() < 0.5 else -1)
			if not barrio.grow(12).has_point(Vector2(bx, bz)) and not _reservado(bx, bz, 4.0) and bioma(bx, bz) != "lago":
				var tirada_en := [Vector3(bx, 0, bz), rnd.randf_range(0, TAU), 0.0, 1.0 if rnd.randf() < 0.5 else -1.0]
				if not MundoVivo.on("ambiente"):  # sueltas en la nada ya no: las bicis están donde vive (o vivía) gente
					cosas["bici"].append(tirada_en)
	for cabana in cosas["cabana"]:
		if rnd.randf() < 0.5:
			var giro_c: float = cabana[1]
			var base := Basis(Vector3.UP, giro_c)
			var pos: Vector3 = cabana[0] + base * Vector3(rnd.randf_range(-1.4, 1.4), 0, -2.0 - 0.075 - 0.3)
			var giro := giro_c + (PI / 2.0 if rnd.randf() < 0.5 else -PI / 2.0)
			var izquierda := Basis(Vector3.UP, giro) * Vector3(-1, 0, 0)
			var hacia := base * Vector3(0, 0, 1)  # hacia la pared
			cosas["bici"].append([pos, giro, 0.3 * signf(izquierda.dot(hacia)), 0.0])
	if piezas:
		_bosquecitos(c, cosas, talados)
	return cosas


## BOSQUECITOS CERRADOS (interruptor "arboles_nuevos"): en algunas parcelas de bosque o pradera, una
## mancha redonda (de 4,5 a 7 m de radio, borde irregular) de árboles muy pegados: entre tronco y
## tronco queda de 0,8 a 1,2 m (se pasa de costado, apenas). Nunca encima de carreteras, del
## sendero, de cabañas ni de zonas reservadas. Usa su propio azar: no cambia nada de lo demás.
func _bosquecitos(c: Vector2i, cosas: Dictionary, talados: Dictionary) -> void:
	var rnd := _azar_de(c, 77)
	var origen := Vector2(c.x * TAM, c.y * TAM)
	for intento in 2:
		var centro_b := origen + Vector2(rnd.randf_range(10, TAM - 10), rnd.randf_range(10, TAM - 10))
		var b := bioma(centro_b.x, centro_b.y)
		var prob: float = {"bosque": 0.45, "pradera": 0.18}.get(b, 0.0) / (intento + 1)
		var radio := rnd.randf_range(4.5, 7.0)
		var paso := rnd.randf_range(1.45, 1.75)  # entre centros (el choque del tronco mide 0,6 m)
		var mezcla := rnd.randf()
		if rnd.randf() >= prob:
			continue
		if barrio.grow(18.0).has_point(centro_b) or en_carretera(centro_b.x, centro_b.y, radio + 5.0) or _tapado(centro_b.x, centro_b.y, radio + 4.0) or _en_camino(centro_b.x, centro_b.y, radio + 4.0):
			continue
		var cerca_cabana := false
		for cab in cosas["cabana"]:
			if Vector2(cab[0].x, cab[0].z).distance_to(centro_b) < radio + 8.0:
				cerca_cabana = true
		if cerca_cabana:
			continue
		# Fuera lo que hubiera dentro (si no, quedarían troncos encimados)
		for tipo in ["pino", "arbol", "muerto", "sauce", "joven", "arbusto", "caido", "tocon", "tronco_grande", "viejo", "rama", "roca"]:
			var quedan := []
			for item in cosas[tipo]:
				var p: Vector3 = item[0] if item is Array else item
				if Vector2(p.x, p.z).distance_to(centro_b) > radio + (4.5 if tipo == "tronco_grande" else 1.2):
					quedan.append(item)
			cosas[tipo] = quedan
		# Rejilla de triángulos (la forma más apretada de poner troncos a la misma distancia)
		var fila := 0
		var zz := -radio
		while zz <= radio:
			var xx := -radio + (paso * 0.5 if fila % 2 == 1 else 0.0)
			while xx <= radio:
				var rel := Vector2(xx, zz) + Vector2(rnd.randf_range(-0.06, 0.06), rnd.randf_range(-0.06, 0.06))
				xx += paso
				var ang := rel.angle()
				var borde := radio * (0.8 + 0.2 * sin(ang * 3.0 + mezcla * 6.0) + 0.1 * sin(ang * 5.0))
				if rel.length() > borde:
					continue
				var p := centro_b + rel
				if en_carretera(p.x, p.y, 2.5) or _en_camino(p.x, p.y, 2.6) or bioma(p.x, p.y) == "lago":
					continue
				var punto := Vector3(p.x, 0, p.y)
				var r := rnd.randf()
				if talados.has("%d,%d" % [roundi(p.x * 10), roundi(p.y * 10)]):
					cosas["tocon"].append([punto, r * TAU])  # donde talaste queda el tocón
				elif r < 0.06 and rel.length() < borde - 1.0:
					cosas["viejo"].append([punto, rnd.randf_range(0, TAU)])
				elif r < 0.12:
					cosas["muerto"].append(punto)
				else:
					cosas["pino" if r < 0.12 + mezcla * 0.88 else "arbol"].append(punto)
			zz += paso * 0.866
			fila += 1
		# Alguna rama caída entre los troncos
		for k in rnd.randi_range(1, 3):
			var a := rnd.randf_range(0, TAU)
			var p := centro_b + Vector2(cos(a), sin(a)) * rnd.randf_range(0.0, radio * 0.7)
			cosas["rama"].append([Vector3(p.x, 0, p.y), rnd.randf_range(0, TAU)])


func _crear_parcela(c: Vector2i, datos := {}, por_partes := false) -> Node3D:
	if datos.is_empty():
		datos = _calcular_parcela(c, arboles_talados, _huecos_fuentes())
	return _armar_parcela(c, datos, por_partes)


## Debajo de las fuentes del barrio no hay suelo (se vería tapando el fondo del estanque).
## (Se mira en el hilo principal: los nodos no se pueden leer desde otro hilo.)
func _huecos_fuentes() -> Array:
	var huecos := []
	var agua: Node = mundo.get("agua") if mundo else null
	if agua:
		for f in agua.fuentes:
			if is_instance_valid(f) and f.has_method("hueco"):  # piscinas (scripts/3d/hogar/piscina.gd)
				if f.hueco().has_area():
					huecos.append(f.hueco())
			elif is_instance_valid(f):
				huecos.append(Rect2(f.global_position.x - 4.6, f.global_position.z - 4.6, 9.2, 9.2))
	for c in cerros:  # la boca de cada cueva
		huecos.append(c.hueco())
	return huecos


# ---------------------------------------------------------------- R-03: parcelas en hilos aparte
## Todo lo que cuesta de una parcela (miles de consultas al ruido para el relieve, el suelo, los
## árboles, las piedras y las plantas) se calcula en otro núcleo del procesador (WorkerThreadPool).
## En el hilo principal solo se "enganchan" las mallas ya hechas.
var _tareas := {}  # Vector2i -> id de la tarea en marcha
var _hechos := {}  # Vector2i -> datos calculados (los escribe el hilo, con el candado)
var _candado := Mutex.new()
var _generacion := 0  # sube cuando cambia algo (talar, F2...): lo calculado antes ya no vale


func _lanzar_calculo(c: Vector2i) -> void:
	if _tareas.has(c):
		return
	var talados := arboles_talados.duplicate()  # copia: el hilo no debe leer algo que cambia
	_tareas[c] = WorkerThreadPool.add_task(_calcular_en_hilo.bind(c, talados, _huecos_fuentes(), _generacion), false, "parcela")


## (Se ejecuta en un hilo aparte: aquí no se puede tocar el árbol de nodos.)
func _calcular_en_hilo(c: Vector2i, talados: Dictionary, huecos: Array, generacion: int) -> void:
	if Hilos.cerrando:
		return
	var datos := _calcular_parcela(c, talados, huecos)
	datos["generacion"] = generacion
	_candado.lock()
	_hechos[c] = datos
	_candado.unlock()


## Mira qué cálculos han terminado y encarga engancharlos (lo más cercano primero).
## "esperar": espera a que terminen todos los que están en marcha.
## (Ojo: después de wait_for_task_completion el número de la tarea ya no vale.)
func _recoger_calculos(esperar := false) -> void:
	if _tareas.is_empty():
		return
	for c in _tareas.keys():
		if not esperar and not WorkerThreadPool.is_task_completed(_tareas[c]):
			continue
		Hilos.esperar(_tareas[c])
		_tareas.erase(c)
		_candado.lock()
		var datos: Dictionary = _hechos.get(c, {})
		_hechos.erase(c)
		_candado.unlock()
		if not (parcelas.has(c) and parcelas[c] == null):
			continue
		if datos.get("generacion", -1) != _generacion:
			_lanzar_calculo(c)  # se calculó antes de un cambio (un árbol talado...): otra vez
			continue
		if datos.has("fisica_agua"):
			_cache_agua[c] = datos["fisica_agua"]  # (los choques no esperan a que se enganche la parcela)
		Reparto.encargar(_parcela_encargada.bind(c, datos), Reparto.NORMAL + (c - _ultima).length_squared() * 0.01)


## Espera a los hilos y tira lo que hayan calculado (al rehacer todo el campo).
func _olvidar_calculos() -> void:
	for c in _tareas:
		Hilos.esperar(_tareas[c])
	_tareas.clear()
	for c in _tareas_fisica:
		Hilos.esperar(_tareas_fisica[c][0])
	_tareas_fisica.clear()
	_candado.lock()
	_hechos.clear()
	_candado.unlock()
	_generacion += 1


# LOS CHOQUES, SIN TIRONES (MS-14, 23/12/2026; F2, "montaje_fino"). Lo caro no era crear los cuerpos
# sino las cuentas (dónde hay piedras, a qué altura está cada tronco): 100-150 ms en el hilo principal
# cuando la parcela aún no estaba calculada. Ahora las hace siempre un hilo, y las formas se crean
# de a pocas por fotograma.
const FORMAS_POR_VEZ := 45
var _esperan_fisica := {}  # Vector2i -> true: parcelas cercanas a las que les falta el cuerpo de choques
var _tareas_fisica := {}  # Vector2i -> [tarea, resultado, generación]


## Encarga los cuerpos de choque que ya tienen sus cuentas hechas, y pide las que falten.
func _atender_fisica(esperar := false) -> void:
	for c in _tareas_fisica.keys():
		var t: Array = _tareas_fisica[c]
		if esperar or WorkerThreadPool.is_task_completed(t[0]):
			Hilos.esperar(t[0])
			_tareas_fisica.erase(c)
			if t[2] == _generacion:
				_cache_agua[c] = t[1]
	for c in _esperan_fisica.keys():
		if not con_fisica.has(c) or con_fisica[c] != null:
			_esperan_fisica.erase(c)
		elif _cache_agua.get(c, {}).has("choques"):
			_esperan_fisica.erase(c)
			Reparto.encargar(_fisica_a_trozos.bind(c), Reparto.URGENTE + (c - _ultima).length_squared() * 0.01)
		elif not _tareas.has(c) and not _tareas_fisica.has(c):
			var res := {}
			_tareas_fisica[c] = [WorkerThreadPool.add_task(_choques_en_hilo.bind(c, arboles_talados.duplicate(), res), true, "choques"), res, _generacion]


## (En un hilo aparte: solo las cuentas de los choques, si la parcela ya estaba hecha.)
func _choques_en_hilo(c: Vector2i, talados: Dictionary, res: Dictionary) -> void:
	var cosas := _calcular_cosas(c, talados)
	var piedras := _calcular_piedras(c, cosas) if MundoVivo.on("piedras") else {}
	var amb: Dictionary = ambiente.calcular(c) if MundoVivo.on("ambiente") and ambiente else {}
	res.merge(_calcular_fisica_agua(Vector3(c.x * TAM, 0, c.y * TAM)))
	res["choques"] = _calcular_choques(cosas, piedras, amb)
	if red:
		res["choques"].append_array(red_malla.choques(c))


## Crea el cuerpo de choques de una parcela en varios fotogramas. Entra al mundo entero, al final.
func _fisica_a_trozos(c: Vector2i, cuerpo: StaticBody3D = null, lista := [], desde := 0, generacion := -1) -> void:
	var hace_falta: bool = con_fisica.has(c) and con_fisica[c] == null
	if cuerpo == null:
		if not hace_falta:
			return
		if not _cache_agua.get(c, {}).has("choques"):
			_esperan_fisica[c] = true  # se vació la caché mientras esperaba
			return
		cuerpo = StaticBody3D.new()
		lista = _cache_agua[c]["choques"]
		generacion = _generacion
	elif not hace_falta or generacion != _generacion:
		cuerpo.free()  # te alejaste, o talaste un árbol mientras tanto
		if hace_falta:
			_esperan_fisica[c] = true
		return
	var hasta := mini(desde + FORMAS_POR_VEZ, lista.size())
	for i in range(desde, hasta):
		cuerpo.add_child(_forma_choque(lista[i]))
	if hasta < lista.size():
		Reparto.encargar(_fisica_a_trozos.bind(c, cuerpo, lista, hasta, generacion), Reparto.URGENTE + (c - _ultima).length_squared() * 0.01)
	else:
		_terminar_fisica(c, cuerpo)
		con_fisica[c] = cuerpo


func _exit_tree() -> void:
	# Que ningún hilo siga calculando cuando el mundo ya no existe
	Hilos.cerrando = true
	for c in _tareas:
		Hilos.esperar(_tareas[c])
	_tareas.clear()
	for c in _tareas_fisica:
		Hilos.esperar(_tareas_fisica[c][0])
	_tareas_fisica.clear()


## TODAS las cuentas de una parcela, sin tocar nodos ni cachés (vale para un hilo aparte).
## Devuelve las mallas como "arrays" y las copias de árboles y plantas como buffers de MultiMesh.
func _calcular_parcela(c: Vector2i, talados: Dictionary, huecos: Array) -> Dictionary:
	var origen := Vector3(c.x * TAM, 0, c.y * TAM)
	var cosas := _calcular_cosas(c, talados)
	var d := {"cosas": cosas}
	# Suelo
	if MundoVivo.on("relieve") or MundoVivo.on("suelo"):
		var mezclado := MundoVivo.on("suelo")
		d["suelo"] = relieve.calcular_malla(c, mezclado, huecos)
		d["suelo"]["material"] = "relieve" if mezclado else "suelo"
	else:
		d["suelo"] = {"arrays": _suelo_plano(origen, huecos), "formato": 0, "datos": null, "material": "plano"}
	# Agua y orillas
	d["agua"] = _calcular_agua(origen)
	if d["agua"] != null and _con_relieve():
		d["orilla"] = _calcular_orilla(c)
	# Carreteras
	_calcular_carreteras(origen, d)
	# Árboles, piedras, ambientación y plantas
	if MundoVivo.on("arboles"):
		d["arboles"] = _calcular_arboles(c, cosas)
	d["simples"] = _calcular_simples(c, cosas)
	if MundoVivo.on("piedras"):
		d["piedras"] = _calcular_piedras(c, cosas)
	d["fisica_agua"] = _calcular_fisica_agua(origen)
	if MundoVivo.on("ambiente") and ambiente:
		d["ambiente"] = ambiente.calcular(c)
	d["fisica_agua"]["choques"] = _calcular_choques(cosas, d.get("piedras", {}), d.get("ambiente", {}))
	if red:
		d["fisica_agua"]["choques"].append_array(red_malla.choques(c))
	var del_suelo = d["suelo"]["datos"]
	if MundoVivo.on("plantas") and del_suelo != null:
		d["plantas"] = _calcular_plantas(c, del_suelo)
	if _parcela_del_helicoptero(c):
		d["helicoptero"] = _claro_del_helicoptero(c, cosas)  # (en el hilo: buscar el claro es lento)
	return d


const TROZO_US := 1500  # lo que trabaja de seguido cada encargo de una parcela (creacion_fina)

## Hace los pasos uno tras otro hasta gastar TROZO_US y encarga el resto para otro momento.
func _por_trozos(nodo, c: Vector2i, pasos: Array, i := 0) -> void:
	if not is_instance_valid(nodo) or parcelas.get(c) != nodo:
		return  # la parcela ya se borró (te alejaste) o se rehízo
	var t0 := Time.get_ticks_usec()
	while i < pasos.size():
		(pasos[i] as Callable).call()
		i += 1
		if Time.get_ticks_usec() - t0 > TROZO_US:
			break
	if i < pasos.size():
		_encargar_trozos(nodo, c, pasos, i)


func _encargar_trozos(nodo: Node3D, c: Vector2i, pasos: Array, i := 0) -> void:
	if i < pasos.size():
		Reparto.encargar(_por_trozos.bind(nodo, c, pasos, i), Reparto.NORMAL + (c - _ultima).length_squared() * 0.01)


## Engancha en el árbol de nodos lo que _calcular_parcela() dejó listo (hilo principal).
## por_partes: el suelo ya; el agua, las carreteras y la gente, en otros fotogramas (parcelas nuevas, lejos).
func _armar_parcela(c: Vector2i, d: Dictionary, por_partes := false) -> Node3D:
	var nodo := Node3D.new()
	nodo.name = "Parcela_%d_%d" % [c.x, c.y]
	add_child(nodo)
	var origen := Vector3(c.x * TAM, 0, c.y * TAM)
	var cosas: Dictionary = d["cosas"]
	_vigilar_caches()
	_cache[c] = cosas
	# Suelo
	var s: Dictionary = d["suelo"]
	var malla_suelo := ArrayMesh.new()
	malla_suelo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s["arrays"], [], {}, s["formato"])
	var suelo := MeshInstance3D.new()
	suelo.mesh = malla_suelo
	suelo.material_override = relieve.material if s["material"] == "relieve" else _mat_suelo
	if red and suelo.mesh and suelo.mesh.get_aabb().end.y > 6.0:
		# Dentro de un túnel el shader agacha la ladera (ver "excavar" en suelo.gdshader): si la caja no lo sabe,
		# Godot cree que el monte está fuera de la vista y deja un agujero
		var caja: AABB = suelo.mesh.get_aabb()
		suelo.custom_aabb = caja.merge(AABB(Vector3(caja.position.x, minf(caja.position.y, 0.0), caja.position.z), Vector3.ONE))
	if s["material"] != "plano":
		suelo.position = origen  # (la malla del relieve va en metros desde la esquina de la parcela)
	suelo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.add_child(suelo)
	if s["datos"] != null:
		relieve.datos[c] = s["datos"]  # para el pasto 3D y las plantas
	var pasos: Array[Callable] = []
	# Agua
	if d["agua"] != null:
		pasos.append(_poner_agua.bind(nodo, d["agua"]))
	for tipo in d.get("orilla", {}):
		pasos.append(_poner_orilla.bind(nodo, {tipo: d["orilla"][tipo]}))
	# Carreteras
	for t in d.get("asfalto", []):
		pasos.append(_poner_asfalto.bind(nodo, t))
	if d.get("rayas") != null:
		pasos.append(_poner_malla.bind(nodo, d["rayas"], _mat_raya))
	for arrays in d.get("tramos", []):
		pasos.append(_poner_malla.bind(nodo, arrays, _mat_carretera))
	if d.has("vias"):
		pasos.append_array(red_malla.pasos(nodo, d["vias"]))
	if por_partes:
		_encargar_trozos(nodo, c, pasos)
	else:
		for paso in pasos:
			paso.call()
	# Lo que ya está calculado queda a mano para los choques (que pueden salir antes)
	if d.has("piedras"):
		_cache_piedras[c] = d["piedras"]
	if d.has("fisica_agua"):
		_cache_agua[c] = d["fisica_agua"]
	if d.has("ambiente"):
		ambiente.guardar(c, d["ambiente"])
	# El resto (árboles, piedras, cabañas, ambientación, plantas: decenas de nodos) se engancha
	# en varios trozos, cada uno en su fotograma: de golpe era un tirón de 30-130 ms.
	for etapa in 4:
		if Reparto.activo():
			Reparto.encargar(_etapa_parcela.bind(nodo, c, d, etapa), Reparto.NORMAL + (c - _ultima).length_squared() * 0.01)
		else:
			_etapa_parcela(nodo, c, d, etapa, false)
	if por_partes:
		_encargar_trozos(nodo, c, [_poner_gente.bind(c, origen)])
	else:
		_poner_gente(c, origen)
	# Los coches abandonados se quedan aunque te alejes (por si te llevas uno)
	var coches: Array = cosas["coche"].duplicate()
	if d.has("ambiente"):  # los de las escenas de carretera (ambiente.gd)
		if mundo.modulo("pueblos"):
			if por_partes:
				_encargar_trozos(nodo, c, [mundo.modulo("pueblos").escenas.bind(d["ambiente"]["escenas"])])
			else:
				mundo.modulo("pueblos").escenas(d["ambiente"]["escenas"])
		for otro in d["ambiente"]["autos"]:
			if coches.all(func(x): return x[0].distance_to(otro[0]) > (3.6 if otro[2] else 9.0)):
				coches.append(otro)
	if mundo.modulo("campana"):  # en mitad de la nada no hay coches a mano
		coches = coches.filter(mundo.modulo("campana").coche_permitido)
	for coche in coches:
		if Reparto.activo():
			Reparto.encargar(_coche_abandonado.bind(coche[0], coche[1], coche[3] if coche.size() > 3 else {}), Reparto.por_distancia(Reparto.NORMAL, coche[0], mundo.jugador))
		else:
			_coche_abandonado(coche[0], coche[1], coche[3] if coche.size() > 3 else {})
	if Reparto.activo():
		Reparto.encargar(_barco_en_la_orilla.bind(c), Reparto.NORMAL + 1.0)
		Reparto.encargar(_trailer_en_la_orilla.bind(c), Reparto.NORMAL + 1.5)
	else:
		_barco_en_la_orilla(c)
		_trailer_en_la_orilla(c)
	if d.get("helicoptero", Vector3.INF) != Vector3.INF:
		if Reparto.activo():
			Reparto.encargar(_helicoptero_perdido.bind(c, d["helicoptero"]), Reparto.NORMAL + 1.0)
		else:
			_helicoptero_perdido(c, d["helicoptero"])
	# Las bicis abandonadas, igual: se quedan aunque te alejes
	for b in cosas.get("bici", []) + (d["ambiente"].get("bicis", []) if d.has("ambiente") else []):
		if Reparto.activo():
			Reparto.encargar(_bici_abandonada.bind(b), Reparto.por_distancia(Reparto.NORMAL, b[0], mundo.jugador))
		else:
			_bici_abandonada(b)
	if mundo.modulo("botin"):  # valijas del éxodo, cajones, campamentos...
		if por_partes:
			_encargar_trozos(nodo, c, [mundo.modulo("botin").poner_en_parcela.bind(nodo, c, d)])
		else:
			mundo.modulo("botin").poner_en_parcela(nodo, c, d)
	return nodo


func _poner_asfalto(nodo: Node3D, t: Rect2) -> void:
	var mi := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = t.size
	mi.mesh = plano
	mi.material_override = _mat_asfalto
	mi.position = Vector3(t.get_center().x, 0.0, t.get_center().y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.add_child(mi)


func _etapa_parcela(nodo: Node3D, c: Vector2i, d: Dictionary, etapa: int, mirar := true) -> void:
	if mirar and (not is_instance_valid(nodo) or parcelas.get(c) != nodo):
		return  # la parcela ya se borró (te alejaste) o se rehízo
	var cosas: Dictionary = d["cosas"]
	if mirar and Ajustes.con_ahorro("creacion_fina"):
		_por_trozos(nodo, c, _trozos_etapa(nodo, c, d, etapa))
		return
	match etapa:
		0:  # árboles
			if d.has("arboles"):
				_poner_arboles(nodo, d["arboles"])
			for tipo in d["simples"]:
				_poner_simple(nodo, tipo, d["simples"][tipo])
		1:  # piedras y cabañas
			if d.has("piedras"):
				_crear_piedras(nodo, c)
			for cabana in cosas["cabana"]:
				var donde := _en_el_suelo(cabana[0]) - Vector3(0, 0.15, 0)
				var h := absi(hash(Vector2i(roundi(cabana[0].x), roundi(cabana[0].z))))
				if MundoVivo.on("ambiente") and h % 2 == 0:
					ambiente.casa(nodo, donde, cabana[1], h)  # la mitad son casas de material dañadas
				else:
					_crear_cabana(nodo, donde, cabana[1])
		2:  # ambientación postapocalíptica
			if d.has("ambiente"):
				ambiente.crear(nodo, c)
		3:  # plantas bajas
			if d.has("plantas"):
				for tipo in d["plantas"]:
					_poner_planta(nodo, tipo, d["plantas"][tipo])


## Lo mismo que cada etapa de arriba, en trozos cortos (creacion_fina): se hacen de a poco con _por_trozos().
func _trozos_etapa(nodo: Node3D, c: Vector2i, d: Dictionary, etapa: int) -> Array[Callable]:
	var pasos: Array[Callable] = []
	match etapa:
		0:
			if d.has("arboles"):
				for clase in ["modelos", "simples", "propios"]:
					for m in d["arboles"].get(clase, []):
						var uno := {"modelos": [], "simples": []}
						uno[clase] = [m]
						pasos.append(_poner_arboles.bind(nodo, uno))
			for tipo in d["simples"]:
				pasos.append(_poner_simple.bind(nodo, tipo, d["simples"][tipo]))
		1:
			if d.has("piedras"):
				var piedras := _piedras_de(c)
				for clave in piedras:
					if clave != "choques":
						pasos.append(_poner_piedra.bind(nodo, clave, piedras[clave]))
			for cabana in d["cosas"]["cabana"]:
				var donde := _en_el_suelo(cabana[0]) - Vector3(0, 0.15, 0)
				var h := absi(hash(Vector2i(roundi(cabana[0].x), roundi(cabana[0].z))))
				if MundoVivo.on("ambiente") and h % 2 == 0:
					pasos.append(func(): _encargar_trozos(nodo, c, ambiente.pasos_casa(nodo, donde, cabana[1], h)))
				else:
					pasos.append(_crear_cabana.bind(nodo, donde, cabana[1]))
		2:
			if d.has("ambiente"):
				pasos = ambiente.pasos_crear(nodo, c)
		3:
			for tipo in d.get("plantas", {}):
				pasos.append(_poner_planta.bind(nodo, tipo, d["plantas"][tipo]))
	return pasos


func _poner_simple(nodo: Node3D, tipo: String, buf: PackedFloat32Array) -> void:
	var mmi := _copias(_mallas[tipo], buf, tipo != "arbusto", TAM * (radio() + 0.5))
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	nodo.add_child(mmi)


func _poner_planta(nodo: Node3D, tipo: String, buf: PackedFloat32Array) -> void:
	var datos: Array = PLANTAS[tipo]
	var mmi := _copias(Flora.malla(datos[0], datos[1], datos[2]), buf, false, datos[3])
	mmi.name = "Plantas_" + tipo
	nodo.add_child(mmi)


## b = [posición, giro, apoyada (ángulo), tirada (lado)]
func _bici_abandonada(b: Array) -> void:
	var clave := "bici_%d_%d" % [roundi(b[0].x), roundi(b[0].z)]
	if mundo.has_node(clave) or not mundo.has_method("crear_bici"):
		return
	var bici: Node3D = mundo.crear_bici(_en_el_suelo(b[0]), b[1], clave)  # (a la altura del relieve)
	if b[3] != 0.0:
		bici.tirar_quieta(b[3])
	elif b[2] != 0.0:
		bici.apoyar(b[2])
	if absi(hash(clave)) % 7 == 0:
		bici.sacar_cadena(true)


func _cerca_de_cruce(a: float, eo: bool) -> bool:
	for otra in (carreteras_z if eo else carreteras_x):
		if absf(a - otra) < ANCHO_CARRETERA * 0.5 + 4.0:
			return true
	return false


func _coche_abandonado(pos: Vector3, giro: float, extra := {}) -> void:
	var clave := "coche_%d_%d" % [roundi(pos.x), roundi(pos.z)]
	if not mundo.has_node(clave):
		var v: Node3D = mundo.crear_coche(_en_el_suelo(pos), giro, Vector2i(roundi(pos.x), roundi(pos.z)), true, clave, extra.get("modelo", ""), extra.get("estado", {}))
		for p in extra.get("abrir", []):
			if v.dibujo.tiene(p):
				v.dibujo.abrir(p, 1.0)
		if v.modelo == "tractor":
			_acoplado_detras(v, clave + "_acoplado")


func _tractor_de_la_granja(granja: Node3D) -> void:
	if not is_instance_valid(granja) or mundo.has_node("tractor_granja"):
		return
	var pos := _en_el_suelo(granja.to_global(Vector3(2.0, 0, 11.0)))
	var v: Node3D = mundo.crear_coche(pos, PI * 0.5, Vector2i(roundi(pos.x), roundi(pos.z)), true, "tractor_granja", "tractor")
	_acoplado_detras(v, "tractor_granja_acoplado")


## El tractor viene con su acoplado al lado del enganche (la G lo engancha).
func _acoplado_detras(tractor: Node3D, clave: String) -> void:
	if mundo.has_node(clave):
		return
	var pos: Vector3 = tractor.global_transform * Vector3(0.2, 0, tractor.medio_largo + 3.0)
	pos.y = tractor.global_position.y
	mundo.crear_coche(pos, tractor.rotation.y, Vector2i(roundi(pos.x), roundi(pos.z)), true, clave, "acoplado")


## Una de cada tres parcelas con lago tiene un bote en la orilla (siempre el mismo, sin azar suelto:
## en la partida en línea lo crean igual las dos computadoras).
func _barco_en_la_orilla(c: Vector2i) -> void:
	var h := absi(hash(Vector2i(c.x * 7 + 3, c.y * 13 + 5)))
	var clave := "barco_%d_%d" % [c.x, c.y]
	if h % 3 != 0 or mundo.has_node(clave) or (costa and costa.hondura(c.x * TAM + 32.0, c.y * TAM + 32.0) > 0.0):
		return
	for i in 49:
		var n := (i * 18 + h / 3) % 49  # recorre la parcela salteado
		var x := c.x * TAM + 5.0 + (n % 7) * 9.0
		var z := c.y * TAM + 5.0 + (n / 7) * 9.0
		var hondo := agua_en(x, z).x
		if hondo < 0.45 or hondo > 1.6:
			continue
		# La proa hacia lo hondo
		var hacia := Vector2(agua_en(x + 3.0, z).x - agua_en(x - 3.0, z).x, agua_en(x, z + 3.0).x - agua_en(x, z - 3.0).x)
		var giro := atan2(-hacia.x, -hacia.y) if hacia.length() > 0.02 else 0.0
		var modelo: String = ["bote", "cisne", "bote", "lancha", "cisne"][(h / 7) % 5]
		mundo.crear_coche(Vector3(x, agua_y(), z), giro, Vector2i(roundi(x), roundi(z)), true, clave, modelo)
		return


## Dónde estacionar un tráiler de lancha para tirarla en (x, z), que tiene que ser agua: en seco, con la
## cola hacia el lago. Devuelve [posición, giro], o vacío si ahí no entra.
func sitio_de_trailer(x: float, z: float) -> Array:
	var hacia := Vector2(agua_en(x + 3.0, z).x - agua_en(x - 3.0, z).x, agua_en(x, z + 3.0).x - agua_en(x, z - 3.0).x)
	if hacia.length() < 0.02:
		return []
	var tierra := -hacia.normalized()
	var p := Vector2(x, z)
	var pasos := 0
	while agua_en(p.x, p.y).x > 0.0:
		p += tierra * 0.5
		pasos += 1
		if pasos > 24:
			return []
	p += tierra * 4.2  # la mitad del tráiler y un poco de playa
	var de_lado := tierra.orthogonal() * 1.4
	for largo: float in [-3.0, 0.0, 3.5, 7.0]:  # todo el largo en seco, y lugar para arrimar un auto
		for lado: float in [-1.0, 1.0]:
			var q := p + tierra * largo + de_lado * lado
			if agua_en(q.x, q.y).x > 0.0 or en_carretera(q.x, q.y, 1.0):
				return []
	for largo: float in [-2.0, -1.0, 0.0, 1.0, 2.0]:  # en una orilla empinada el freno no aguanta y se va solo al agua
		var a := p + tierra * (largo - 0.5)
		var b := p + tierra * (largo + 0.5)
		if absf(altura(b.x, b.y) - altura(a.x, a.y)) > 0.12:
			return []
	return [Vector3(p.x, altura(p.x, p.y), p.y), atan2(-tierra.x, -tierra.y)]


## Que no haya otro barco justo detrás, por donde se tira la lancha al agua. sitio: lo que da sitio_de_trailer.
func bajada_libre(sitio: Array, barcos: Array) -> bool:
	var atras := Vector3(0, 0, 1).rotated(Vector3.UP, sitio[1])
	for b: Vector3 in barcos:
		var d := b - (sitio[0] as Vector3)
		d.y = 0.0
		var largo := d.dot(atras)
		if largo > -8.0 and largo < 22.0 and (d - atras * largo).length() < 5.5:
			return false
	return true


## Otra de cada tres parcelas con lago tiene el tráiler en la orilla, casi siempre con la lancha arriba.
func _trailer_en_la_orilla(c: Vector2i) -> void:
	var h := absi(hash(Vector2i(c.x * 7 + 3, c.y * 13 + 5)))
	var clave := "trailer_%d_%d" % [c.x, c.y]
	if h % 3 != 1 or not Fisica.on("vr_remolque") or mundo.has_node(clave) or (costa and costa.hondura(c.x * TAM + 32.0, c.y * TAM + 32.0) > 0.0):
		return
	for i in 49:
		var n := (i * 18 + h / 3) % 49
		var x := c.x * TAM + 5.0 + (n % 7) * 9.0
		var z := c.y * TAM + 5.0 + (n / 7) * 9.0
		var hondo := agua_en(x, z).x
		if hondo < 0.45 or hondo > 1.6:
			continue
		var s := sitio_de_trailer(x, z)
		if s.is_empty() or not bajada_libre(s, get_tree().get_nodes_in_group("vehiculos").map(func(v: Node3D) -> Vector3: return v.global_position)):
			continue
		trailer_con_lancha(s[0], s[1], clave, (h / 7) % 5 != 0)
		return


## Un tráiler, con su lancha arriba si se pide.
func trailer_con_lancha(pos: Vector3, giro: float, clave: String, con_lancha := true, estado := {}) -> Node3D:
	if estado.is_empty():  # nunca al azar: si uno de los dos nace quemado, la lancha no se queda arriba
		var azar := RandomNumberGenerator.new()
		azar.seed = hash(clave)
		estado = {"estado": "sano", "salud": azar.randf_range(0.6, 1.0), "faltan": [], "energia": azar.randf_range(0.15, 0.6),
			"roto": azar.randf_range(0.0, 0.3)}
	var t: Node3D = mundo.crear_coche(pos, giro, Vector2i(roundi(pos.x), roundi(pos.z)), true, clave, "trailer", estado)
	if not con_lancha or mundo.has_node(clave + "_lancha"):
		return t
	var b: Node3D = mundo.crear_coche(pos, giro, Vector2i(roundi(pos.x) + 1, roundi(pos.z)), true, clave + "_lancha", "lancha", estado)
	if not Red.vehiculos.has(clave) and not Red.vehiculos.has(clave + "_lancha"):  # nadie los tocó todavía
		t.extra["carga"] = String(b.name)
		b.extra["sobre"] = String(t.name)
		t.despertar()
		b.despertar()
	return t


const REGION_HELICOPTERO := 12  # parcelas de lado: como mucho uno cada 768 × 768 m


## El helicóptero es rarísimo: cada región tiene una sola parcela sorteada, y 4 de cada 10 regiones, ninguna.
func _parcela_del_helicoptero(c: Vector2i) -> bool:
	var region := Vector2i(floori(c.x / float(REGION_HELICOPTERO)), floori(c.y / float(REGION_HELICOPTERO)))
	var h := absi(hash([region.x, region.y, semilla, "helicoptero"]))
	if h % 10 >= 6:
		return false
	return c == region * REGION_HELICOPTERO + Vector2i((h / 10) % REGION_HELICOPTERO, (h / 1000) % REGION_HELICOPTERO)


## Lo deja en un claro llano y seco, lejos de árboles, casas y carreteras (necesita sitio para las palas).
## Siempre el mismo y en el mismo lugar: en línea lo crean igual todas las computadoras.
func _helicoptero_perdido(c: Vector2i, sitio: Vector3) -> void:
	var clave := "helicoptero_%d_%d" % [c.x, c.y]
	if mundo.has_node(clave):
		return
	var h := absi(hash([c.x, c.y, semilla, "claro"]))
	# Nunca listo para volar: poca nafta y una o dos piezas de menos
	var piezas := ["bateria", "motor", "radiador"]
	var faltan := [piezas[h % 3]]
	if (h / 3) % 2 == 0:
		faltan.append(piezas[(h + 1) % 3])
	var estado := {"estado": "golpeado", "salud": 0.55, "faltan": faltan, "energia": 0.05 + (h / 7) % 10 * 0.01, "roto": 0.3}
	mundo.crear_coche(sitio, (h % 628) / 100.0, Vector2i(roundi(sitio.x), roundi(sitio.z)), true, clave, "helicoptero", estado)


## El sitio más despejado de la parcela donde caben las palas, o INF si no hay ninguno.
func _claro_del_helicoptero(c: Vector2i, cosas: Dictionary) -> Vector3:
	var estorbos: Array[Vector2] = []
	for tipo in cosas:
		if not cosas[tipo] is Array:
			continue
		for item in cosas[tipo]:
			var p: Variant = item[0] if item is Array and not item.is_empty() else item
			if p is Vector3:
				estorbos.append(Vector2(p.x, p.z))
	var mejor := Vector3.INF
	var mejor_libre := 5.0
	for i in 100:
		var x := c.x * TAM + 5.0 + (i % 10) * 6.0
		var z := c.y * TAM + 5.0 + (i / 10) * 6.0
		if barrio.grow(20.0).has_point(Vector2(x, z)) or en_carretera(x, z, 7.0) or _reservado(x, z, 7.0) or _en_camino(x, z, 6.0):
			continue
		if costa and costa.hondura(x, z) > 0.0:
			continue
		var libre := 14.0
		for e in estorbos:
			libre = minf(libre, e.distance_to(Vector2(x, z)))
		if libre <= mejor_libre:
			continue
		var y: float = relieve.pisable(x, z)
		var sirve := true
		for d in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 4), Vector2(0, -4)]:
			if absf(relieve.pisable(x + d.x, z + d.y) - y) > 0.45 or agua_en(x + d.x, z + d.y).x > 0.0:
				sirve = false
		if sirve:
			mejor = Vector3(x, y, z)
			mejor_libre = libre
	return mejor


# ---------------------------------------------------------------- ayudas para mallas y copias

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


func _poner_malla(nodo: Node3D, arrays: Array, mat: Material) -> MeshInstance3D:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.add_child(mi)
	return mi


## Una lista de Transform3D como buffer de MultiMesh (se arma en el hilo; engancharlo es inmediato).
static func _buffer(lista: Array) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(lista.size() * 12)
	var k := 0
	for t: Transform3D in lista:
		var b := t.basis
		buf[k] = b.x.x; buf[k + 1] = b.y.x; buf[k + 2] = b.z.x; buf[k + 3] = t.origin.x
		buf[k + 4] = b.x.y; buf[k + 5] = b.y.y; buf[k + 6] = b.z.y; buf[k + 7] = t.origin.y
		buf[k + 8] = b.x.z; buf[k + 9] = b.y.z; buf[k + 10] = b.z.z; buf[k + 11] = t.origin.z
		k += 12
	return buf


## Como Flora.copias, pero con las copias ya en un buffer.
func _copias(malla: Mesh, buf: PackedFloat32Array, sombra := false, hasta := 60.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malla
	mm.instance_count = buf.size() / 12
	mm.buffer = buf
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = hasta
	mmi.visibility_range_end_margin = 6.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	return mmi


# ---------------------------------------------------------------- árboles

## Los árboles de antes (formas simples), para los tipos que no tienen modelo nuevo encendido.
func _calcular_simples(c: Vector2i, cosas: Dictionary) -> Dictionary:
	var rnd := _azar_de(c, 5)
	var res := {}
	for tipo in ["pino", "arbol", "muerto", "arbusto", "roca"]:
		var lista: Array = cosas[tipo]
		if lista.is_empty() or (MundoVivo.on("arboles") and tipo != "roca") or (MundoVivo.on("piedras") and tipo == "roca"):
			continue
		var sitios := []
		for p in lista:
			var esc := rnd.randf_range(0.8, 1.3)
			sitios.append(Transform3D(Basis(Vector3.UP, rnd.randf_range(0, TAU)).scaled(Vector3.ONE * esc), _en_el_suelo(p) - Vector3(0, 0.06, 0)))
		res[tipo] = _buffer(sitios)
	return res


## Árboles de una parcela con los modelos nuevos (lote 3). Cada árbol: una variante de su especie
## (siempre la misma en el mismo sitio), tamaño de 0,8 a 1,3 y giro al azar. Niveles de detalle:
##   - parcelas a menos de CERCA_ARBOLES: el modelo (sin sombra) + el árbol simple solo para la sombra
##   - más lejos: el árbol simple de antes (con sombra), que gasta muy poco
## Devuelve [[tipo, variante, buffer] ...] y los árboles simples de cada tipo.
func _calcular_arboles(c: Vector2i, cosas: Dictionary) -> Dictionary:
	var rnd := _azar_de(c, 5)
	var res := {"modelos": [], "simples": []}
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
			res["modelos"].append([tipo, v, _buffer(por_variante[v])])
		if not simples.is_empty():
			res["simples"].append([tipo, _buffer(simples)])
	# Piezas hechas por código (troncos caídos grandes, árboles viejos, ramas grandes)
	res["propios"] = []
	for tipo in PIEZAS_NUEVAS:
		var por_variante := {}
		for item in cosas.get(tipo, []):
			var v := _variante_pieza(tipo, item[0])
			por_variante[v] = por_variante.get(v, []) + [_sitio_pieza(tipo, item, v)]
		for v in por_variante:
			res["propios"].append([tipo, v, _buffer(por_variante[v])])
	return res


## Para la vitrina (tools/mundo_vivo/vitrina.gd -- piezas): las piezas nuevas hechas por código.
func elementos_vitrina(lote: String) -> Array:
	var lista := []
	if lote == "piezas":
		for tipo in _piezas_nuevas:
			for v in _piezas_nuevas[tipo].size():
				lista.append(["%s %d" % [tipo, v], _piezas_nuevas[tipo][v]])
		lista.append(["seco del barrio", Corteza.arbol_seco(7)])
		lista.append(["tocon", Corteza.tocon()])
	return lista


## Qué variante de la pieza nueva sale en este sitio (siempre la misma).
func _variante_pieza(tipo: String, p: Vector3) -> int:
	return absi(hash(Vector3i(roundi(p.x * 10), roundi(p.z * 10), semilla + 5))) % int(PIEZAS_NUEVAS[tipo][0])


## Dónde va exactamente una pieza nueva. Los troncos caídos siguen la pendiente del suelo
## (se mira la altura en las dos puntas); sus choques usan lo mismo.
func _sitio_pieza(tipo: String, item: Array, v: int) -> Transform3D:
	var p: Vector3 = item[0]
	var giro: float = item[1]
	var base := Basis(Vector3.UP, giro)
	if tipo == "tronco_grande":
		var largo: float = _medidas_tronco[v][0]
		var eje := base * Vector3(largo / 2.0, 0, 0)
		var y1: float = relieve.pisable(p.x - eje.x, p.z - eje.z)
		var y2: float = relieve.pisable(p.x + eje.x, p.z + eje.z)
		var inclina := atan2(y2 - y1, largo)
		return Transform3D(base * Basis(Vector3.BACK, inclina), Vector3(p.x, (y1 + y2) / 2.0 - 0.08, p.z))
	var esc := 0.85 + float(absi(hash(Vector2i(roundi(p.x * 10), roundi(p.z * 10)))) % 300) / 1000.0
	if tipo == "rama":
		return Transform3D(base.scaled(Vector3.ONE * esc), _en_el_suelo(p) - Vector3(0, 0.03, 0))
	return Transform3D(base.scaled(Vector3.ONE * esc), _en_el_suelo(p) - Vector3(0, 0.05, 0))


func _poner_arboles(nodo: Node3D, datos: Dictionary) -> void:
	var lejos := TAM * (radio() + 0.5)
	for m in datos["modelos"]:
		var tipo: String = m[0]
		var v = m[1]
		var malla: Mesh
		if typeof(v) == TYPE_STRING:
			malla = _malla_tocon()
		else:
			var d: Array = ARBOLES[tipo][v]
			var rigidez := 6.0 if tipo in ["pino", "arbol", "sauce", "muerto"] else (3.0 if tipo != "caido" else 50.0)
			malla = Flora.malla(d[0], d[1], rigidez, 0.35)
		var cerca := CERCA_ARBOLES if tipo in ["pino", "arbol", "sauce", "muerto", "arbusto"] else 70.0
		var mmi := _copias(malla, m[2], false, cerca)
		mmi.name = "Arbol_%s_%s" % [tipo, str(v)]
		mmi.visibility_range_end_margin = 10.0
		nodo.add_child(mmi)
	for s in datos["simples"]:
		# Árbol simple: lejos se ve; cerca solo hace la sombra (el modelo no la hace: es caro)
		var tipo_simple: String = "arbol" if s[0] == "sauce" else s[0]
		var sombra := _copias(_mallas[tipo_simple], s[1], true, CERCA_ARBOLES)
		sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		sombra.visibility_range_end_margin = 10.0
		nodo.add_child(sombra)
		var lejano := _copias(_mallas[tipo_simple], s[1], true, lejos)
		lejano.visibility_range_begin = CERCA_ARBOLES
		lejano.visibility_range_begin_margin = 10.0
		lejano.visibility_range_end_margin = 0.0
		lejano.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		nodo.add_child(lejano)
	for m in datos.get("propios", []):
		var datos_tipo: Array = PIEZAS_NUEVAS[m[0]]
		if not _piezas_nuevas.has(m[0]):
			continue
		var mmi := _copias(_piezas_nuevas[m[0]][m[1]], m[2], datos_tipo[2], datos_tipo[1])
		mmi.name = "Pieza_%s_%d" % [m[0], m[1]]
		mmi.visibility_range_end_margin = 10.0
		nodo.add_child(mmi)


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
	if Fisica.on("arboles_nuevos"):
		_tocon = Corteza.tocon()  # con corteza y 12 lados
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
	_vigilar_caches()
	var res := _calcular_piedras(c, _cosas_de(c))
	_cache_piedras[c] = res
	return res


## Lo mismo, sin tocar la caché (vale para un hilo aparte).
func _calcular_piedras(c: Vector2i, cosas: Dictionary) -> Dictionary:
	var res := {"choques": []}
	var rnd := _azar_de(c, 404)
	var x0 := c.x * TAM
	var z0 := c.y * TAM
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
		return not (barrio.grow(3.0).has_point(Vector2(px, pz)) or _tapado(px, pz, 2.0) or en_carretera(px, pz, 0.8) or bioma(px, pz) == "lago")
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
	return res


func _crear_piedras(nodo: Node3D, c: Vector2i) -> void:
	var datos := _piedras_de(c)
	for clave in datos:
		if clave != "choques":
			_poner_piedra(nodo, clave, datos[clave])


func _poner_piedra(nodo: Node3D, clave: String, sitios: Array) -> void:
	var partes: PackedStringArray = clave.split("|")
	var tipo: String = partes[0]
	var malla: Mesh
	if tipo == "monton":
		malla = _malla_monton()
	else:
		var d: Array = PIEDRAS[tipo][int(partes[1])]
		malla = _piedra_gris(Flora.malla(d[0], d[1], 999.0, 0.0), tipo != "escombro")
	var mmi := Flora.copias(malla, sitios, tipo == "grande", HASTA_PIEDRAS[tipo])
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

## Orillas: dónde va cada cosa (vale para un hilo aparte). Devuelve {tipo: buffer, "charco": buffer}.
func _calcular_orilla(c: Vector2i) -> Dictionary:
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
		var y: float = Relieve.AGUA_Y
		if o < -0.004 and o > -0.04 and (costa == null or costa.mar(px, pz) < -20.0):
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
	var res := {}
	for tipo in sitios:
		res[tipo] = _buffer(sitios[tipo])
	if not charcos.is_empty():
		res["charco"] = _buffer(charcos)
	return res


func _poner_orilla(nodo: Node3D, datos: Dictionary) -> void:
	for tipo in datos:
		var mmi: MultiMeshInstance3D
		if tipo == "charco":
			mmi = _copias(_malla_charco(), datos[tipo], false, 60.0)
		else:
			var d: Array = ORILLA[tipo]
			mmi = _copias(Flora.malla(d[0], d[1], 999.0, 0.0), datos[tipo], false, 80.0)
		mmi.name = "Orilla_" + tipo
		nodo.add_child(mmi)


## Plantas bajas de una parcela (lote 2). Cada una sale por una regla según lo que hay en ese
## punto del suelo (bioma, humedad, pendiente, si es orilla o borde de carretera) y siempre igual.
## "del_suelo": los datos que dejó relieve.calcular_malla(). Vale para un hilo aparte.
func _calcular_plantas(c: Vector2i, del_suelo: Dictionary) -> Dictionary:
	var m: PackedFloat32Array = del_suelo["mezcla"]
	var pend: PackedFloat32Array = del_suelo["pendiente"]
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
		if pend[j * n + i] > 0.12 or barrio.grow(2.0).has_point(Vector2(px, pz)) or _tapado(px, pz, 1.0) or en_carretera(px, pz, 0.3):
			continue
		var tirada := rnd.randf()
		var hum := m[o + 6]
		var tipo := ""
		if m[o + 3] > 0.25:  # orilla de lago: juncos (no dentro del agua)
			if bioma(px, pz) != "lago" and tirada < 0.35 and (costa == null or costa.mar(px, pz) < -45.0):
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
	var res := {}
	for tipo in sitios:
		res[tipo] = _buffer(sitios[tipo])
	return res


# ---------------------------------------------------------------- suelo, agua y carreteras

## El suelo de antes (sin el relieve nuevo): llano y teñido por bioma; en los lagos baja hasta el
## fondo. Devuelve los "arrays" de la malla, en metros del mundo. Vale para un hilo aparte.
func _suelo_plano(origen: Vector3, huecos: Array) -> Array:
	var con_lago := _hay_lago(origen)
	var n := 32 if con_lago else 16  # con lago, más detalle para que se vea la orilla bajar
	for h in huecos:
		if h.intersects(Rect2(origen.x, origen.z, TAM, TAM)):
			n = 32  # (casillas de 2 m, para que el agujero quede justo)
	var paso := TAM / n
	var v := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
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
			for e in [Vector2(i, j), Vector2(i + 1, j), Vector2(i, j + 1), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				var x: float = origen.x + e.x * paso
				var z: float = origen.z + e.y * paso
				col.append(_color_bioma(bioma(x, z), x, z))
				uv.append(Vector2(x, z) * 0.22)
				if con_lago:
					# La orilla en cuesta recibe la luz de lado
					var y := SUELO_Y - hondura_lago(x, z)
					v.append(Vector3(x, y, z))
					nor.append(Vector3(hondura_lago(x + 0.5, z) - hondura_lago(x - 0.5, z), 1.0, hondura_lago(x, z + 0.5) - hondura_lago(x, z - 0.5)).normalized())
				else:
					v.append(Vector3(x, SUELO_Y, z))
					nor.append(Vector3.UP)
	return _arrays(v, nor, uv, col)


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
	if costa and costa.mar_abierto(origen, TAM):  # todo es mar: casillas grandes, sin mirar una por una
		if hondas:
			return [Rect2(origen.x, origen.z, TAM, TAM)]
		for j in 16:
			for i in 16:
				celdas.append(Rect2(origen.x + i * 4.0, origen.z + j * 4.0, 4.0, 4.0))
		return celdas
	if not _hay_lago(origen):
		return celdas
	var n := 32
	var paso := TAM / n
	for j in n:
		for i in n:
			var x0 := origen.x + i * paso
			var z0 := origen.z + j * paso
			if costa and hondas and costa.sobre_madera(x0 + paso / 2.0, z0 + paso / 2.0):
				continue  # (debajo de un muelle: la caja llegaría más arriba que las tablas)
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


## La superficie del agua de una parcela ("arrays"), o null si no hay lago. Vale para un hilo.
func _calcular_agua(origen: Vector3):
	var celdas := _celdas_de_agua(origen)
	if celdas.is_empty():
		return null
	var y := agua_y()
	var va := PackedVector3Array()
	var uv := PackedVector2Array()  # (solo con costa: ver shaders/agua.gdshader)
	var col := PackedColorArray()
	var sabidos := {}
	for r in celdas:
		var a := Vector3(r.position.x, y, r.position.y)
		var b := a + Vector3(r.size.x, 0, 0)
		var d := a + Vector3(0, 0, r.size.y)
		var e := a + Vector3(r.size.x, 0, r.size.y)
		va.append_array([a, b, d, b, e, d])
		if costa:
			for v in [a, b, d, b, e, d]:
				var s = sabidos.get(v)
				if s == null:
					s = costa.para_agua(v.x, v.z)
					sabidos[v] = s
				uv.append(Vector2(s.x, s.y))
				col.append(Color(s.z, clampf(-costa.agua(v.x, v.z) / 4.0, 0.0, 1.0), 0))
	var na := PackedVector3Array()
	na.resize(va.size())
	na.fill(Vector3.UP)
	return _arrays(va, na, uv if costa else null, col if costa else null)


func _poner_agua(nodo: Node3D, arrays: Array) -> void:
	var mi := _poner_malla(nodo, arrays, _mat_agua)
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


## Las carreteras de una parcela. Con "carreteras" (mundo vivo): tiras que siguen el relieve
## ("tramos"); si no, los planos de asfalto de antes ("asfalto") y TODAS las rayas en una malla.
func _calcular_carreteras(origen: Vector3, d: Dictionary) -> void:
	if red:
		d["vias"] = red_malla.calcular(Vector2i(roundi(origen.x / TAM), roundi(origen.z / TAM)))
		return
	var trozos := []  # [Rect2, va de este a oeste]
	for cz in carreteras_x:
		if cz + ANCHO_CARRETERA < origen.z or cz - ANCHO_CARRETERA > origen.z + TAM:
			continue
		for t in _trozos_carretera(Rect2(origen.x, cz - ANCHO_CARRETERA / 2.0, TAM, ANCHO_CARRETERA), true):
			trozos.append([t, true])
	for cx in carreteras_z:
		if cx + ANCHO_CARRETERA < origen.x or cx - ANCHO_CARRETERA > origen.x + TAM:
			continue
		for t in _trozos_carretera(Rect2(cx - ANCHO_CARRETERA / 2.0, origen.z, ANCHO_CARRETERA, TAM), false):
			trozos.append([t, false])
	if MundoVivo.on("carreteras"):
		var tramos := []
		for tr in trozos:
			tramos.append(_tramo_nuevo(tr[0], tr[1]))
		d["tramos"] = tramos
		return
	var asfalto := []
	var vr := PackedVector3Array()
	for tr in trozos:
		var t: Rect2 = tr[0]
		var este_oeste: bool = tr[1]
		asfalto.append(t)
		# Raya discontinua
		var largo: float = t.size.x if este_oeste else t.size.y
		var k := 0.0
		while k + 3.0 < largo:
			var centro_raya := Vector3(t.position.x + k + 1.5, 0.01, t.get_center().y) if este_oeste else Vector3(t.get_center().x, 0.01, t.position.y + k + 1.5)
			var medio := Vector3(1.5, 0, 0.075) if este_oeste else Vector3(0.075, 0, 1.5)
			var a := centro_raya + Vector3(-medio.x, 0, -medio.z)
			var b := centro_raya + Vector3(medio.x, 0, -medio.z)
			var e := centro_raya + Vector3(-medio.x, 0, medio.z)
			var f := centro_raya + Vector3(medio.x, 0, medio.z)
			vr.append_array([a, b, e, b, f, e])
			k += 7.0
	d["asfalto"] = asfalto
	d["rayas"] = null
	if not vr.is_empty():
		var nr := PackedVector3Array()
		nr.resize(vr.size())
		nr.fill(Vector3.UP)
		d["rayas"] = _arrays(vr, nr)


## Un trozo de carretera sin pisar el barrio (que ya tiene la suya): los rectángulos que quedan.
func _trozos_carretera(r: Rect2, este_oeste: bool) -> Array:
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
	var buenos := []
	for t in trozos:
		if t.size.x > 0.01 and t.size.y > 0.01:
			buenos.append(t)
	return costa.cortar(buenos, este_oeste) if costa else buenos


## Un trozo de carretera que sigue el relieve: una tira de 2 m de largo por tramo, con cinco
## vértices a lo ancho. Las rayas, los baches y el borde roto los dibuja shaders/carretera.gdshader.
## Devuelve los "arrays" de la malla (vale para un hilo aparte).
func _tramo_nuevo(r: Rect2, este_oeste: bool) -> Array:
	var largo: float = r.size.x if este_oeste else r.size.y
	var medio := ANCHO_CARRETERA / 2.0
	var eje: float = r.get_center().y if este_oeste else r.get_center().x
	var desde: float = r.position.x if este_oeste else r.position.y
	var pasos := maxi(1, ceili(largo / Relieve.PASO))
	var a_lo_ancho: Array[float] = [-Trazado.MEDIO_MALLA, -medio * 0.95, -medio * 0.5, 0.0, medio * 0.5, medio * 0.95, Trazado.MEDIO_MALLA]
	var vertices := PackedVector3Array()
	var normales := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uvs2 := PackedVector2Array()  # metros hasta donde se corta la carretera, y hasta el cruce
	var indices := PackedInt32Array()
	var corta_antes := absf(desde - roundf(desde / TAM) * TAM) > 0.05
	var corta_despues := absf(desde + largo - roundf((desde + largo) / TAM) * TAM) > 0.05
	for k in pasos + 1:
		var l := minf(k * Relieve.PASO, largo)
		var corrido := Trazado.desvio(self, este_oeste, eje, desde + l)
		var punta := minf(l if corta_antes else 99.0, largo - l if corta_despues else 99.0)
		var cruce := Trazado.hasta_cruce(self, este_oeste, desde + l)
		for a in a_lo_ancho:
			var x: float = desde + l if este_oeste else eje + a
			var z: float = eje + a if este_oeste else desde + l
			vertices.append(Vector3(x, relieve.pisable(x, z) + SUELO_Y + 0.045, z))
			normales.append(relieve.normal(x, z, 1.0))
			uvs.append(Vector2(a - corrido, desde + l))
			uvs2.append(Vector2(punta, cruce))
	var ancho := a_lo_ancho.size()
	for k in pasos:
		for j in ancho - 1:
			var v := k * ancho + j
			# El orden de los vértices cambia según hacia dónde va la tira, para que mire hacia arriba
			if este_oeste:
				indices.append_array([v, v + ancho, v + 1, v + 1, v + ancho, v + ancho + 1])
			else:
				indices.append_array([v, v + 1, v + ancho, v + 1, v + ancho + 1, v + ancho])
	var arrays := _arrays(vertices, normales, uvs, null, indices)
	arrays[Mesh.ARRAY_TEX_UV2] = uvs2
	return arrays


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

var _tronco := _cilindro(0.3, 3.0)  # una forma para todos los troncos
var _tronco_viejo := _cilindro(0.55, 4.0)
var _medidas_tronco := []  # [largo, radio] de cada variante del tronco caído grande


## Los choques de una parcela: [forma o medidas de la caja o [radio, alto] del cilindro, sitio].
## (Son cuentas: vale para un hilo aparte.)
func _calcular_choques(cosas: Dictionary, piedras: Dictionary, amb: Dictionary) -> Array:
	var lista := []
	for tipo in ["pino", "arbol", "muerto", "sauce"]:
		for p in cosas[tipo]:
			lista.append([_tronco, Transform3D(Basis(), _en_el_suelo(p) + Vector3(0, 1.5, 0))])
	# Piezas nuevas (interruptor "arboles_nuevos"): troncos caídos grandes (no se atraviesan; los
	# más finos se pueden saltar) y árboles viejos. Las ramas del suelo no chocan.
	for item in cosas.get("tronco_grande", []):
		var v := _variante_pieza("tronco_grande", item[0])
		var largo: float = _medidas_tronco[v][0]
		var radio: float = _medidas_tronco[v][1]
		var t := _sitio_pieza("tronco_grande", item, v)
		lista.append([Vector3(largo * 0.92, radio * 1.6, radio * 1.6), Transform3D(t.basis, t.origin + Vector3(0, radio * 0.8, 0))])
	for item in cosas.get("viejo", []):
		lista.append([_tronco_viejo, Transform3D(Basis(), _en_el_suelo(item[0]) + Vector3(0, 2.0, 0))])
	# Troncos caídos: se pueden saltar pero no atravesar. Solo el medio (la punta se puede pisar)
	for caido in cosas["caido"]:
		lista.append([Vector3(1.2, 0.5, 1.2), Transform3D(Basis(Vector3.UP, caido[1]), _en_el_suelo(caido[0]) + Vector3(0, 0.25, 0))])
	for cabana in cosas["cabana"]:
		var base := Transform3D(Basis(Vector3.UP, cabana[1]), _en_el_suelo(cabana[0]) - Vector3(0, 0.15, 0))
		for pared in [[Vector3(5, 2.4, 0.2), Vector3(0, 1.2, -2)], [Vector3(0.2, 2.4, 4), Vector3(-2.5, 1.2, 0)], [Vector3(0.2, 1.3, 4), Vector3(2.5, 0.65, 0)], [Vector3(2.2, 2.4, 0.2), Vector3(-1.4, 1.2, 2)]]:
			lista.append([pared[0], base * Transform3D(Basis(), pared[1])])
	# Piedras grandes (lote 4): no se atraviesan
	for ch in piedras.get("choques", []):
		lista.append([[ch[1], ch[2]], Transform3D(Basis(), ch[0] + Vector3(0, ch[2] * 0.5, 0))])
	for ch in amb.get("choques", []):
		lista.append([ch[1], Transform3D(ch[0].basis.orthonormalized(), ch[0].origin)])
	return lista


func _forma_choque(d: Array) -> CollisionShape3D:
	var forma := CollisionShape3D.new()
	if d[0] is Vector3:
		var caja := BoxShape3D.new()
		caja.size = d[0]
		forma.shape = caja
	elif d[0] is Array:
		var cil := CylinderShape3D.new()
		cil.radius = d[0][0]
		cil.height = d[0][1]
		forma.shape = cil
	else:
		forma.shape = d[0]
	forma.transform = d[1]
	return forma


static func _cilindro(radio: float, alto: float) -> CylinderShape3D:
	var f := CylinderShape3D.new()
	f.radius = radio
	f.height = alto
	return f


func _crear_fisica(c: Vector2i) -> Node3D:
	var cuerpo := StaticBody3D.new()
	# RENDIMIENTO (21/12/2026): el cuerpo se arma entero FUERA del árbol de escena y se engancha al
	# final. Antes se enganchaba primero y cada forma que se le añadía (cientos en un bosque) hacía
	# que la física rehiciera el cuerpo: 20-30 ms de golpe = tirón al cruzar de parcela.
	var cosas := _cosas_de(c)
	var piedras := _piedras_de(c) if MundoVivo.on("piedras") else {}
	var amb: Dictionary = ambiente.datos(c) if MundoVivo.on("ambiente") else {}
	for d in _calcular_choques(cosas, piedras, amb) + (red_malla.choques(c) if red else []):
		cuerpo.add_child(_forma_choque(d))
	_terminar_fisica(c, cuerpo)
	return cuerpo


## Lo último de los choques de una parcela: el agua, y engancharlo al mundo.
func _terminar_fisica(c: Vector2i, cuerpo: StaticBody3D) -> void:
	# El agua. Con el agua nueva: lo hondo no lo pasa nadie, y la orilla solo frena a los
	# infectados (y a los vehículos). Con la de antes, todo el lago es un muro.
	var origen := Vector3(c.x * TAM, 0, c.y * TAM)
	var nueva := Fisica.on("agua")
	var orilla := StaticBody3D.new()
	orilla.collision_layer = Agua.CAPA_ORILLA
	cuerpo.add_child(orilla)
	var agua: Dictionary = _cache_agua.get(c, {})
	if agua.get("nueva") != nueva:
		agua = _calcular_fisica_agua(origen)  # (no estaba calculado en el hilo de la parcela)
	# Lo hondo va en un cuerpo aparte: los barcos lo ignoran (fisica_vehiculo.gd, _agua_debajo)
	var hondo := StaticBody3D.new()
	hondo.collision_layer = cuerpo.collision_layer
	hondo.collision_mask = cuerpo.collision_mask
	hondo.add_to_group("agua_honda")
	if costa:
		get_parent().jugador.add_collision_exception_with(hondo)  # sabe nadar (scripts/3d/mar/nado.gd)
	cuerpo.add_child(hondo)
	for r in agua["hondas"]:
		hondo.add_child(_caja_agua(r))
	for r in agua["mojadas"]:
		orilla.add_child(_caja_agua(r))
	add_child(cuerpo)


## Las cajas de choque del agua de una parcela (vale para un hilo aparte: no toca nodos).
func _calcular_fisica_agua(origen: Vector3) -> Dictionary:
	var nueva := Fisica.on("agua")
	return {
		"nueva": nueva,
		"hondas": _juntar_filas(_celdas_de_agua(origen, nueva)),
		"mojadas": _juntar_filas(_mojadas(origen)) if nueva else [],
	}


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
	if costa and costa.mar_abierto(origen, TAM):
		return [Rect2(origen.x, origen.z, TAM, TAM)]
	if not _hay_lago(origen):
		return celdas
	var n := 32
	var paso := TAM / n
	for j in n:
		for i in n:
			var x := origen.x + (i + 0.5) * paso
			var z := origen.z + (j + 0.5) * paso
			var hondo := agua_en(x, z).x
			if costa and costa.sobre_madera(x, z):
				continue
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
	_cache_agua.erase(c)
	if ambiente: ambiente.olvidar(c)
	_generacion += 1  # si la parcela se está calculando en un hilo, saldría con el árbol: otra vez
	if parcelas.has(c) and parcelas[c] != null:
		parcelas[c].queue_free()
		parcelas[c] = _crear_parcela(c)
	if con_fisica.has(c) and con_fisica[c] != null:
		con_fisica[c].queue_free()
		con_fisica[c] = _crear_fisica(c)


# ---------------------------------------------------------------- mallas de los árboles

func _mallas_de_arboles() -> void:
	# Piezas nuevas hechas por código (siempre se hacen: así el interruptor se puede tocar en partida)
	for tipo in PIEZAS_NUEVAS:
		var lista := []
		for v in int(PIEZAS_NUEVAS[tipo][0]):
			var semilla_pieza := 101 + v * 37
			match tipo:
				"tronco_grande":
					var m := Corteza.tronco_caido(semilla_pieza)
					_medidas_tronco.append([m.get_meta("largo"), m.get_meta("radio")])
					lista.append(m)
				"viejo":
					lista.append(Corteza.arbol_viejo(semilla_pieza))
				"rama":
					lista.append(Corteza.rama_suelo(semilla_pieza))
		_piezas_nuevas[tipo] = lista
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


var _corte_antes := []  # [radio, fantasma, cuántos materiales] de la última vez

## Círculo transparente (ver corte_camara.gd): lo que quede entre la cámara y el
## jugador se deshace en puntitos alrededor de él. radio = 0 lo apaga.
func poner_corte(pos_camara: Vector3, pos_jugador: Vector3, radio: float) -> void:
	var fantasma := CorteCamara.cuanto_fantasma()
	var cuantos := _materiales_arbol.size() + Flora.materiales.size()
	var igual: bool = _corte_antes == [radio, fantasma, cuantos] and Ajustes.con_ahorro("guiones_justos")
	if igual and radio <= 0.0 and not _arriba:
		return  # en primera persona nada se recorta: da igual dónde estén la cámara y Guido
	_corte_antes = [radio, fantasma, cuantos]
	for m in _materiales_arbol + Flora.materiales:
		m.set_shader_parameter("pos_camara", pos_camara)
		m.set_shader_parameter("pos_jugador", pos_jugador)
		if not igual:
			m.set_shader_parameter("radio", radio)
			m.set_shader_parameter("fantasma", fantasma)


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
	if costa and minf(zona.size.x, zona.size.y) > 10.0:
		costa.llanos.append(zona)
	olvidar_suelo()


## Cambió algo del terreno o de las zonas despejadas: lo ya calculado no sirve.
func olvidar_suelo() -> void:
	_generacion += 1
	_cache.clear()
	_cache_piedras.clear()
	_cache_agua.clear()
	if ambiente: ambiente.olvidar()


## Las zonas reservadas a menos de 50 m de ese punto (y alguna más), sin recorrer las de todo el mundo.
## La llaman también los hilos: la rejilla se arma aparte y se cambia entera.
func reservas_cerca(x: float, z: float) -> Array:
	if _rejilla_de != reservas.size():
		var nueva := {}
		var cuantas := reservas.size()
		for r in reservas:
			var g := r.grow(REJILLA_MARGEN)
			for cx in range(floori(g.position.x / REJILLA), floori(g.end.x / REJILLA) + 1):
				for cz in range(floori(g.position.y / REJILLA), floori(g.end.y / REJILLA) + 1):
					var k := Vector2i(cx, cz)
					if not nueva.has(k):
						nueva[k] = []
					nueva[k].append(r)
		_rejilla = nueva
		_rejilla_de = cuantas
	return _rejilla.get(Vector2i(floori(x / REJILLA), floori(z / REJILLA)), [])


func _reservado(x: float, z: float, margen := 0.0) -> bool:
	for r: Rect2 in (reservas_cerca(x, z) if margen <= REJILLA_MARGEN else reservas):
		if r.grow(margen).has_point(Vector2(x, z)):
			return true
	for r in cumbres:
		if r.grow(margen).has_point(Vector2(x, z)):
			return true
	return false


## Lo mismo, para árboles, piedras y plantas: en los cerros (que están reservados enteros) solo está
## tapado el camino, los llanos con construcciones y la cima; en las laderas sí crece monte.
func _tapado(x: float, z: float, margen := 0.0) -> bool:
	for c in cerros:
		if c.zona.has_point(Vector2(x, z)):
			return c.ocupado(x, z, margen)
	return _reservado(x, z, margen)


func _en_camino(x: float, z: float, ancho: float) -> bool:
	if red and red.distancias(x, z).z < ancho - 0.6:
		return true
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
	for viejo in _tramos_camino:  # (por si se vuelve a poner, al cargar partida)
		if is_instance_valid(viejo):
			viejo.queue_free()
	_tramos_camino.clear()
	# Estilo viejo: un rectángulo por tramo (F2 → "Dirt paths" para comparar). El estilo nuevo
	# se pone al final (_poner_camino_nuevo), cuando ya se sabe la altura del suelo.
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
		add_child(tramo)
		_tramos_camino.append(tramo)
	bosques.append(Rect2(minimo, maximo - minimo).grow(45.0))
	_cache.clear()
	_cache_piedras.clear()
	_cache_agua.clear()
	if ambiente: ambiente.olvidar()
	_olvidar_calculos()
	relieve.olvidar_todo()
	relieve.poner_camino()
	for c in parcelas.keys():
		if parcelas[c] != null:
			parcelas[c].queue_free()
	parcelas.clear()
	_ultima = Vector2i(999999, 999999)
	_poner_camino_nuevo()
	_ver_camino()


## Sendero con el estilo nuevo (scripts/3d/caminos_tierra.gd): una capa sin solapes que se funde
## con el pasto. Con relieve, es una malla que sigue las lomas del suelo.
func _poner_camino_nuevo() -> void:
	if _camino_nuevo and is_instance_valid(_camino_nuevo):
		_camino_nuevo.queue_free()
	_camino_nuevo = null
	if camino.size() < 2:
		return
	var Caminos = load("res://scripts/3d/caminos_tierra.gd")
	var tramos: Array = Caminos.tramos_de_linea(camino)
	if MundoVivo.on("relieve"):
		_camino_nuevo = Caminos.crear(self, tramos, 0.04, Caminos.SENDERO, relieve.pisable)
	else:
		_camino_nuevo = Caminos.crear(self, tramos, -0.01, Caminos.SENDERO)
	if _camino_nuevo and MundoVivo.on("suelo"):
		# La misma tierra que el suelo del mundo vivo (si no, en el bosque casi no se distingue)
		var m: ShaderMaterial = _camino_nuevo.material_override
		m.set_shader_parameter("con_capas", true)
		m.set_shader_parameter("capas_color", relieve.material.get_shader_parameter("capas_color"))
		m.set_shader_parameter("capas_relieve", relieve.material.get_shader_parameter("capas_relieve"))
		m.set_shader_parameter("escala_capa", relieve.material.get_shader_parameter("escalas")[2])
		m.set_shader_parameter("tinte", Color.WHITE)


## Qué se ve del sendero: el estilo nuevo, o el viejo (losas; con el suelo del mundo vivo, el
## sendero lo pinta el propio suelo y las losas sobran).
func _ver_camino() -> void:
	var nuevo: bool = Ajustes.caminos_nuevos
	if _camino_nuevo:
		_camino_nuevo.visible = nuevo
	for tramo in _tramos_camino:
		tramo.visible = not nuevo and not MundoVivo.on("suelo")


## Cambio de estilo de los caminos desde el menú F2. Con el suelo del mundo vivo hay que rehacer
## el suelo (con el estilo nuevo no pinta su propia franja de tierra debajo).
func cambiar_estilo_camino() -> void:
	if MundoVivo.on("suelo"):
		rehacer()
	_ver_camino()



# ---------------------------------------------------------------- gente por el campo

## Infectados (y alguna persona viva) por el campo. Salen al crear la parcela, lejos de ti,
## y se van cuando la parcela se borra (si no te están persiguiendo). No se guardan.
func _poner_gente(c: Vector2i, origen: Vector3) -> void:
	if not is_inside_tree():
		return  # se está cambiando de escena (cargar partida, volver al menú)
	var medio := origen + Vector3(TAM / 2.0, 0, TAM / 2.0)
	if barrio.grow(60).has_point(Vector2(medio.x, medio.z)) or mundo.jugador == null:
		return
	if mundo.en_patio():
		return  # el patio de pruebas de los vehículos: sin infectados
	if mundo.get("intro_activa"):
		return  # mientras vas en bici por el sendero, el bosque está tranquilo
	var rnd := RandomNumberGenerator.new()
	rnd.randomize()
	var lista := []
	var b := bioma(medio.x, medio.z)
	var probabilidad: float = {"bosque": 0.45, "pradera": 0.3, "campo": 0.25, "secarral": 0.35, "lago": 0.0}[b]
	if mundo.reloj.fase() == "Noche":
		probabilidad *= 1.6
	if mundo.modulo("campana"):
		probabilidad *= mundo.modulo("campana").densidad(medio)  # más cerca de la planta y con los días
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
		if not persigue and n.global_position.distance_to(Red.jugador_cercano(n.global_position).global_position) > 120.0:
			n.remove_from_group("enemigos")
			n.queue_free()
	gente.erase(c)
