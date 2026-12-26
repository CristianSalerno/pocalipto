extends Node3D
## RUIDITOS DE SUSPENSO (sonido vivo, lote 9): cosas que suenan sin que se vea qué fue, como en una película.
## Suenan de vez en cuando, cerca (8 a 22 m) y casi siempre a la espalda de Guido, y según el lugar:
##   bosque y campo: una ramita que se quiebra, hojas que se mueven, a veces madera que cruje
##   barrio: una lata, una botella, vidrio pisado, una puerta que chirría, chapa que cruje, madera
##   dentro de casa: madera que cruje, una puerta; si llueve, una gotera que no para (siempre en el mismo sitio)
##   muy de vez en cuando, en el barrio o en casa: una radio con estática
## De noche suenan el doble de seguido. Si te están persiguiendo de verdad, no suenan (ya hay bastante).
## Con "presencia" (SO-10), el ruidito lo hace un infectado de verdad que anda por ahí sin haberte visto (6 a 45 m) y
## suena donde está él. Si no hay nadie cerca, casi siempre silencio, o algo inofensivo y flojo.
## El director de tensión (lote 10) puede pedir uno con pedir().

const POR_LUGAR := {
	"bosque": ["ramita", "ramita", "hojas", "hojas", "madera"],
	"pradera": ["ramita", "hojas", "hojas"],
	"campo": ["ramita", "hojas", "hojas"],
	"lago": ["ramita", "hojas"],
	"secarral": ["ramita", "chapa", "hojas"],
	"barrio": ["lata", "botella", "vidrio", "puerta", "chapa", "madera", "hojas"],
	"interior": ["madera", "madera", "puerta", "chapa"],
}

var _espera := 20.0
var _gotera := Vector3.INF  # dónde gotea (dentro de casa con lluvia)
var _espera_gota := 0.0


func _process(delta: float) -> void:
	var sv := SonidoVivo
	if sv.mundo == null or get_tree().paused:
		return
	_espera -= delta
	if _espera <= 0.0:
		var noche := 1.0 - smoothstep(0.2, 0.7, sv.luz())
		_espera = randf_range(25.0, 70.0) / (1.0 + noche)
		if sv.on("presencia"):
			_espera = randf_range(12.0, 30.0)
		if sv.on("suspenso") and sv.persecucion < 0.3:
			if sv.on("presencia"):
				_con_presencia()
			else:
				pedir()
	_goteras(delta)


func _con_presencia() -> void:
	var sv := SonidoVivo
	var yo: Vector3 = sv.mundo.jugador.global_position
	if sv.on("zombis_reales"):
		_de_verdad()
		return
	var andan := []
	for z: Node3D in get_tree().get_nodes_in_group("enemigos"):
		var d := z.global_position.distance_to(yo)
		if d > 6.0 and d < 45.0 and not z.get("muriendo") and not z.get("estado") in sv.ESTADOS_ALERTA:
			andan.append(z)
	if andan.is_empty():
		if randf() < 0.35:
			var p := _a_la_espalda(10.0, 24.0)
			if p != Vector3.INF:
				sv.emitir("suspenso/" + ("madera" if sv.lugar_guido in ["interior", "barrio"] else "hojas"), p, &"Suspenso", -11.0, 1.0, 26.0)
		return
	var quien: Node3D = andan.pick_random()
	var lugar: String = sv.lugar(quien.global_position)  # el ruido es el de lo que pisa él, no el de donde estás tú
	var que: String = POR_LUGAR.get(lugar, POR_LUGAR["pradera"]).pick_random()
	sv.emitir("suspenso/" + que, quien.global_position + Vector3(0, 0.3, 0), &"Suspenso", -3.0, 1.0, 45.0)


## Solo lo que hace un infectado vivo que está cerca de verdad, desde donde está. Si no hay nadie, silencio.
func _de_verdad() -> void:
	var sv := SonidoVivo
	var andan: Array = sv.Reales.cercanos().filter(func(z): return not z.get("estado") in sv.ESTADOS_ALERTA)
	if andan.is_empty():
		return
	var quien: Node3D = andan.pick_random()
	var que: String = POR_LUGAR.get(sv.lugar(quien.global_position), POR_LUGAR["pradera"]).pick_random()
	sv.emitir("suspenso/" + que, quien.global_position + Vector3(0, 0.3, 0), &"Suspenso", -5.0, 1.0, 12.0)


## Suena un ruidito ya, a la espalda de Guido (lo usa también el director de tensión para los sustos falsos).
func pedir(volumen_db := 0.0) -> void:
	var sv := SonidoVivo
	if sv.on("zombis_reales"):
		_de_verdad()
		return
	var lugar: String = sv.lugar_guido
	var opciones: Array = POR_LUGAR.get(lugar, POR_LUGAR["pradera"])
	var que: String = opciones.pick_random()
	if lugar in ["barrio", "interior"] and randf() < 0.06:
		que = "radio"
	var p := _a_la_espalda(8.0, 22.0)
	if p == Vector3.INF:
		return
	sv.emitir("suspenso/" + que, p, &"Suspenso", volumen_db - 4.0, 1.0, 30.0)


## Un punto detrás de Guido (según la cámara), un poco a un lado o al otro.
func _a_la_espalda(cerca: float, lejos: float) -> Vector3:
	var sv := SonidoVivo
	var yo: Vector3 = sv.mundo.jugador.global_position
	var atras: Vector3 = sv.base_oidos() * Vector3(0, 0, 1)  # la cámara mira hacia -Z
	for _i in 4:
		var dir := atras.rotated(Vector3.UP, randf_range(-1.1, 1.1))
		var p := yo + dir * randf_range(cerca, lejos)
		p.y = MundoVivo.altura(p) + 0.3
		if sv.lugar_guido == "interior" or not sv.bajo_techo(p):
			return p
	return Vector3.INF


func _goteras(delta: float) -> void:
	var sv := SonidoVivo
	var dentro: bool = sv.lugar_guido == "interior"
	if not sv.on("suspenso") or not dentro or sv.lluvia() < 0.3:
		_gotera = Vector3.INF
		return
	var yo: Vector3 = sv.mundo.jugador.global_position
	if _gotera == Vector3.INF or _gotera.distance_to(yo) > 9.0:
		var a := randf() * TAU
		_gotera = yo + Vector3(cos(a), 0, sin(a)) * randf_range(2.0, 4.5)
		_gotera.y = yo.y + 0.1
	_espera_gota -= delta
	if _espera_gota <= 0.0:
		_espera_gota = randf_range(0.7, 1.8)
		sv.emitir("suspenso/gotera", _gotera, &"Suspenso", -10.0, 1.0, 10.0)
