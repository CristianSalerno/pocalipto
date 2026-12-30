extends Node
## MUNDO VIVO (rama experimento/mundo-vivo): interruptores de todo lo que hace que el mundo
## se vea y se oiga mejor, y el VIENTO que comparten el pasto, los árboles, las partículas y el sonido.
## Está siempre cargado (autoload "MundoVivo", ver project.godot). La lista completa de lo que
## se va a hacer está en MUNDO_VIVO.md.
##
## Cada mejora se enciende y se apaga desde el menú de desarrollo (F2), para comparar con lo de antes.
##   - "relieve": lomas, bajadas y taludes en el campo (antes era todo plano).
##   - "suelo":   el suelo mezcla pasto, tierra, barro, grava, arena y roca con texturas de verdad.
##   - "carreteras": carreteras que siguen el relieve, con cunetas, bordes rotos y baches.
##   - "viento":  el viento sopla (mueve lo que tenga hojas); apagado, todo queda quieto.
##   - "pasto":   pasto 3D en todo el campo, que se mece y se aplasta al pasar (scripts/3d/pasto_vivo.gd).
##   - "arboles": especies de verdad con variantes, muertos, caídos, tocones, jóvenes y claros (lote 3).
##   - "piedras": rocas en tres tamaños, afloramientos, grava, escombros y montones de tierra (lote 4).
##   - "orillas": orillas curvas en pendiente, barro mojado, nenúfares, basura flotando, charcos (lote 5).
##   - "ambiente": postes y cables, autos oxidados, escenas, cercas, carteles, basura, manchas y casas dañadas (lote 6, scripts/3d/ambiente.gd).
##   - "cielo":   cielo con degradé, sol, nubes y estrellas; menos bruma sepia de día (lote 7, scripts/3d/aire.gd).
##   - "aire":    rayos de sol, niebla baja de mañana, polvo flotando y humo a lo lejos (lote 7, aire.gd).
##   - "telas":   trapos, banderas rotas, ropa tendida y lonas que se mueven con el viento (lote 7, ambiente.gd).
##   - "imagen":  acabado de color (curva de color, contraste) y viñeta (lote 7, aire.gd).
##   - "hojas":   hojas que caen de los árboles en el bosque (scripts/3d/hojas_caen.gd).
##   - "plantas": yuyos, flores, helechos, juncos, hongos y cultivos repartidos por regla (scripts/3d/flora.gd).

signal cambiada(clave: String, valor: bool)

const NOMBRES := {
	"relieve": "Terrain: hills, slopes and banks",
	"suelo": "Ground: blended grass, dirt, mud, gravel, sand and rock",
	"carreteras": "Roads: follow the terrain, ditches, broken edges",
	"viento": "Wind (moves grass and trees)",
	"pasto": "3D grass everywhere (sways, flattens when walked on)",
	"plantas": "Plants: weeds, flowers, ferns, reeds, mushrooms, crops",
	"arboles": "Trees: real species, dead, fallen, stumps, saplings, clearings",
	"hojas": "Falling leaves in forests",
	"piedras": "Rocks: 3 sizes in groups, outcrops on slopes, gravel, rubble, dirt piles",
	"orillas": "Lake shores: curved sloping banks, wet mud, lily pads, floating trash, puddles",
	"ambiente": "Post-apocalyptic dressing: cables, rusty cars, camp, signs, trash, damaged houses",
	"cielo": "Sky: gradient, sun, moving clouds, stars; less sepia haze by day",
	"aire": "Air: sun rays, morning ground mist, floating dust, distant smoke",
	"telas": "Cloth in the wind: rags, torn flags, laundry, tarps",
	"imagen": "Final look: color grading and vignette",
}

var activas := {"relieve": true, "suelo": true, "carreteras": true, "viento": true, "pasto": true, "plantas": true, "arboles": true, "hojas": true, "piedras": true, "orillas": true, "ambiente": true, "cielo": true, "aire": true, "telas": true, "imagen": true}

## El relieve del campo (scripts/3d/relieve.gd). Lo pone mundo_grande.gd al empezar la partida.
var relieve: RefCounted = null

## Viento: hacia dónde sopla (en el plano del suelo), con qué fuerza (0 = calma, 1 = vendaval)
## y cuánto aprieta la ráfaga de ahora (0 a 1). Los shaders lo leen como variables globales
## ("viento_direccion", "viento_fuerza", "viento_tiempo"), así todo se mueve a la vez.
var viento_direccion := Vector2(0.8, 0.6)
var viento_fuerza := 0.35
var viento_objetivo := 0.35  # a esto tiende la fuerza (lo cambia el clima)
var viento_rafaga := 0.0
var _viento_tiempo := 0.0
## Cuánto se corrieron las nubes desde que empezó la partida. Se suma pasito a pasito: si se multiplica
## el tiempo entero por la dirección de AHORA, al girar el viento todo el cielo barre de golpe.
var nubes_corridas := Vector2.ZERO
var _ruido := FastNoiseLite.new()
var _reloj := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ruido.frequency = 0.05
	if OS.get_environment("POCALIPTO_MUNDO_VIEJO") != "":
		poner_todas(false)
	# Variables globales de shader (se crean aquí para no tocar project.godot a mano)
	RenderingServer.global_shader_parameter_add("viento_direccion", RenderingServer.GLOBAL_VAR_TYPE_VEC2, viento_direccion)
	RenderingServer.global_shader_parameter_add("viento_fuerza", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, viento_fuerza)
	RenderingServer.global_shader_parameter_add("viento_tiempo", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)
	RenderingServer.global_shader_parameter_add("nubes_corridas", RenderingServer.GLOBAL_VAR_TYPE_VEC2, Vector2.ZERO)
	# Cuánta noche hay (0 = día, 1 = noche): la pone mundo_3d.gd; los ojos de los infectados brillan con ella
	RenderingServer.global_shader_parameter_add("noche", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)
	# Luz de borde y contraluz (shaders/borde.gdshaderinc): las pone scripts/3d/aire.gd. 0 = apagado
	RenderingServer.global_shader_parameter_add("borde_color", RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3.ZERO)
	RenderingServer.global_shader_parameter_add("borde_dir", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO)
	RenderingServer.global_shader_parameter_add("contraluz", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO)
	# Quién pasa entre las plantas (las 4 cosas más cercanas al jugador: él, vehículos, gente).
	# xyz = dónde, w = radio (0 = nada). Las pone scripts/3d/pasto_vivo.gd; las usa shaders/planta.gdshader.
	for i in 4:
		RenderingServer.global_shader_parameter_add("pisada_%d" % i, RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO)
	# La nieve (shaders/nieve.gdshaderinc): la mueve scripts/3d/invierno/nevada.gd
	load("res://scripts/3d/invierno/nevada.gd").registrar()
	# El mundo mojado (shaders/lluvia_mundo.gdshaderinc): lo mueve scripts/3d/lluvia_mundo.gd
	load("res://scripts/3d/lluvia_mundo.gd").registrar()


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_reloj += delta
	# La dirección gira muy despacio y la fuerza sube y baja sola (ráfagas de 5 a 15 segundos)
	var giro := _ruido.get_noise_1d(_reloj * 0.35) * 0.9
	viento_direccion = Vector2(0.8, 0.6).rotated(giro)
	viento_rafaga = clampf(_ruido.get_noise_1d(_reloj * 2.2 + 300.0) * 0.5 + 0.5, 0.0, 1.0)
	viento_fuerza = move_toward(viento_fuerza, viento_objetivo, delta * 0.05)
	var fuerza := viento_fuerza * (0.55 + viento_rafaga * 0.9) if on("viento") else 0.0
	# El "tiempo del viento" corre más rápido cuanto más sopla: así las olas del pasto se aceleran
	# con el viento sin dar saltos (que es lo que pasa si se multiplica TIME por la fuerza)
	var avance := delta * (0.5 + fuerza * 1.6)
	_viento_tiempo += avance
	nubes_corridas += viento_direccion * avance * 0.0016 + Vector2(delta * 0.0012, 0.0)
	RenderingServer.global_shader_parameter_set("nubes_corridas", nubes_corridas)
	RenderingServer.global_shader_parameter_set("viento_direccion", viento_direccion)
	RenderingServer.global_shader_parameter_set("viento_fuerza", fuerza)
	RenderingServer.global_shader_parameter_set("viento_tiempo", _viento_tiempo)


## ¿Está encendida esta mejora?
func on(clave: String) -> bool:
	return activas.get(clave, false)


func poner(clave: String, valor: bool) -> void:
	if activas.get(clave) == valor:
		return
	activas[clave] = valor
	cambiada.emit(clave, valor)


func alternar(clave: String) -> bool:
	poner(clave, not on(clave))
	return on(clave)


func todas_encendidas() -> bool:
	for c in activas:
		if not activas[c]:
			return false
	return true


func poner_todas(valor: bool) -> void:
	for c in activas.keys():
		poner(c, valor)


func alternar_todas() -> bool:
	var nuevo := not todas_encendidas()
	poner_todas(nuevo)
	return nuevo


var mar: RefCounted = null  # la costa (scripts/3d/mar/costa.gd): puentes, muelles y nadar; la apunta scripts/modulos/mar.gd
var casas: Node3D = null  # módulo de casas nuevas (scripts/modulos/casas.gd), se apunta solo
var techos: Node3D = null  # escaleras de fuera, áticos y azoteas (scripts/modulos/techos.gd), se apunta solo
var cerros: Node3D = null  # las cuevas de los cerros (scripts/modulos/cerros.gd), se apunta solo
var tarima: Node3D = null  # la parada del principio (scripts/3d/campana/parada_inicio.gd): su plataforma levanta los pies
var epicos: Node3D = null  # las torres de los objetos legendarios (scripts/modulos/legendarios.gd)


## Altura del suelo en un punto del mundo (0 si no hay relieve). La usan el jugador, los
## infectados, los supervivientes y los vehículos para ir pegados al suelo.
func altura(p: Vector3) -> float:
	if p.y < -6.0 and casas != null:  # metro y túneles (lo de arriba no cuenta)
		var abajo: float = casas.altura(p)
		if abajo > -INF:
			return abajo
	if techos != null:  # lo de arriba manda: si ahí no hay nada que pisar, sigue lo de siempre
		var arriba: float = techos.altura(p)
		if arriba > -INF:
			return arriba
	if is_instance_valid(epicos):
		var e: float = epicos.altura(p)
		if e > -INF:
			return e
	if casas != null:  # casas nuevas: p.y dice en qué piso estás
		var h: float = casas.altura(p)
		if h > -INF:
			return h
	if cerros != null:  # dentro de una cueva: el piso de la cueva, no la ladera de encima
		var c: float = cerros.pisa(p)
		if c > -INF:
			return c
	var monte := _sobre_un_tunel(p)
	if monte > -INF:
		return monte
	var extra: float = tarima.alto_en(p) if is_instance_valid(tarima) else 0.0
	if mar != null and relieve != null:
		var t: float = mar.pisa(p)
		return t if t > -INF else extra + maxf(relieve.pisable(p.x, p.z), -1.41)  # (en lo hondo se flota)
	return extra + (relieve.pisable(p.x, p.z) if relieve != null else 0.0)


## Con las calles nuevas: si vas por la montaña y debajo hay un túnel, el suelo es la montaña (-INF: no).
func _sobre_un_tunel(p: Vector3) -> float:
	if relieve == null or relieve.montes == null:
		return -INF
	var piso: float = relieve.montes.tunel(p.x, p.z)
	return relieve.natural(p.x, p.z) if piso > -INF and p.y > piso + 5.5 else -INF


const CUESTA_TOPE := 1.15  # metros que sube por metro que avanza: más que eso no hay quien trepe
const CUESTA_TOPE_RUEDAS := 0.8


## Con las calles nuevas: adónde llega quien iba de "antes" a "ahora" si la ladera es muy empinada:
## no la sube, resbala de costado. Bajar siempre se puede, y por un camino o sendero también se sube.
func sin_trepar(antes: Vector3, ahora: Vector3, tope: float) -> Vector3:
	if relieve == null or relieve.montes == null or not on("relieve"):
		return ahora
	var paso := Vector3(ahora.x - antes.x, 0.0, ahora.z - antes.z)
	if paso.length_squared() < 0.000001:
		return ahora
	var n := normal(antes + paso.normalized() * 0.6)
	var llano := Vector3(n.x, 0.0, n.z)  # hacia abajo
	if llano.length() < tope * n.y:
		return ahora
	var abajo := llano.normalized()
	var sube := -paso.dot(abajo)
	if sube <= 0.0 or relieve.montes.cerca(antes.x, antes.z).x < 1.0:
		return ahora
	var fin := antes + paso + abajo * sube
	return Vector3(fin.x, ahora.y, fin.z)


## Hacia dónde mira el suelo en un punto (Vector3.UP si es llano). Para inclinar vehículos.
func normal(p: Vector3) -> Vector3:
	if mar != null and mar.pisa(p) > -INF:
		return Vector3.UP
	if cerros != null and cerros.pisa(p) > -INF:
		return Vector3.UP
	if _sobre_un_tunel(p) > -INF:
		return Vector3(relieve.natural(p.x - 1.2, p.z) - relieve.natural(p.x + 1.2, p.z), 2.4, relieve.natural(p.x, p.z - 1.2) - relieve.natural(p.x, p.z + 1.2)).normalized()
	return relieve.normal(p.x, p.z) if relieve != null else Vector3.UP


## Inclina un vehículo según la pendiente que pisa (morro arriba al subir, de lado en una ladera).
## Se llama cada paso de física, después de ponerlo a la altura del suelo.
func inclinar(cuerpo: Node3D, delta: float) -> void:
	var cabeceo := 0.0
	var balanceo := 0.0
	if relieve != null and on("relieve"):
		var n := normal(cuerpo.global_position)
		var giro := cuerpo.rotation.y
		var adelante := Vector3(-sin(giro), 0.0, -cos(giro))
		var derecha := Vector3(cos(giro), 0.0, -sin(giro))
		cabeceo = atan2(-n.dot(adelante), n.y)
		balanceo = atan2(-n.dot(derecha), n.y)
	elif cuerpo.rotation.x == 0.0 and cuerpo.rotation.z == 0.0:
		return
	var k := 1.0 - exp(-9.0 * delta)
	cuerpo.rotation.x = lerp_angle(cuerpo.rotation.x, cabeceo, k)
	cuerpo.rotation.z = lerp_angle(cuerpo.rotation.z, balanceo, k)
