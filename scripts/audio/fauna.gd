extends Node3D
## FAUNA QUE SE OYE (sonido vivo, lote 8). Todo suena desde un punto del mundo (mono), así se oye de qué lado viene.
##   - Pájaros en "posaderos" alrededor: cantan a ratos; si te acercas (más lejos si corres, menos si vas
##     agachado) salen volando con un aleteo. Con infectados en alerta se callan, y a veces se espantan.
##   - Cuervos (de día, más en el secarral), lechuza (de noche), un perro muy lejos (al atardecer y de noche).
##   - Coros que no paran: grillos (noche), chicharras (mediodía de calor) y ranas (noche, cerca del agua o con
##     lluvia). Cada coro son varios bichos repartidos; si te acercas a uno se calla un rato.
##   - Mosquito y mosca que dan vueltas a tu cabeza, de un oído al otro (interruptor "mosquitos").
##   - Enjambre de moscas en los infectados muertos.
## Todo baja con "calma" (los bichos se callan cuando hay infectados en alerta cerca).

const COROS := {
	# tipo: [sonido, volumen en dB, alcance, altura, distancia mínima, máxima]
	"grillos": ["bichos/grillos", -9.0, 18.0, 0.1, 5.0, 20.0],
	"chicharras": ["bichos/chicharra", -12.0, 30.0, 5.0, 9.0, 28.0],
	"ranas": ["bichos/ranas", -8.0, 25.0, 0.1, 8.0, 26.0],
}

var _posaderos: Array = []  # {pos, hasta, proximo}
var _coros: Array = []  # {p, tipo, vol, base, callado, sobra, tapado, espera_pared}
var _zumbido: Dictionary = {}  # el mosquito o la mosca que da vueltas ahora
var _cuerpos := {}  # infectados vistos → ya tienen enjambre (true/false)
var _cuando := {"cuervo": 20.0, "lechuza": 25.0, "perro": 40.0, "zumbido": 25.0, "revisar": 0.0, "infectados": 0.0, "posaderos": 2.0}
var _ruido := FastNoiseLite.new()
var _t := 0.0


func _ready() -> void:
	_ruido.frequency = 0.6
	_ruido.seed = randi()


func _process(delta: float) -> void:
	var sv := SonidoVivo
	if sv.mundo == null or get_tree().paused:
		return
	_t += delta
	for k in _cuando:
		_cuando[k] -= delta
	if _cuando["revisar"] <= 0.0:
		_cuando["revisar"] = 1.0
		_revisar_coros()
		_revisar_cuerpos()
	_mover_coros(delta)
	if sv.on("fauna"):
		_pajaros()
		_sueltos()
	else:
		_posaderos.clear()
	_mover_zumbido(delta)


# ---------------------------------------------------------------------------------------------- ayudas

## Un punto al azar alrededor de Guido, entre `cerca` y `lejos` metros, a `alto` metros del suelo.
## Evita los interiores. Devuelve Vector3.INF si no encontró sitio.
func _punto(cerca: float, lejos: float, alto: float) -> Vector3:
	var yo: Vector3 = SonidoVivo.mundo.jugador.global_position
	for _i in 4:
		var a := randf() * TAU
		var d := randf_range(cerca, lejos)
		var p := yo + Vector3(cos(a) * d, 0, sin(a) * d)
		if SonidoVivo.bajo_techo(p):
			continue
		p.y = MundoVivo.altura(p) + alto
		return p
	return Vector3.INF


## A qué distancia se espantan los bichos según cómo te mueves (corriendo o en vehículo, desde más lejos).
func _distancia_susto() -> float:
	var m: Node = SonidoVivo.mundo
	if m.get("coche_actual") or m.get("bici_actual"):
		return 14.0
	match m.jugador.modo:
		"correr": return 9.0
		"agachado": return 2.5
		"parado": return 3.0
	return 5.5


# ---------------------------------------------------------------------------------------------- pájaros

func _pajaros() -> void:
	var sv := SonidoVivo
	var yo: Vector3 = sv.mundo.jugador.global_position
	var lugar: String = sv.lugar_guido
	var dia := smoothstep(0.35, 0.8, sv.luz())
	var cuantos := 0
	match lugar:
		"bosque": cuantos = 5
		"pradera", "campo", "lago": cuantos = 3
		"barrio", "secarral": cuantos = 1
		"interior": cuantos = 1
	if sv.on("respira"):  # menos pájaros a la vez (23/12: sonaba a selva)
		cuantos = {"bosque": 3, "pradera": 2, "campo": 2, "lago": 2}.get(lugar, cuantos)
	cuantos = int(round(cuantos * dia * (1.0 - sv.lluvia() * 0.6)))
	var susto := _distancia_susto()
	var mirar_infectados := false
	if _cuando["infectados"] <= 0.0:
		_cuando["infectados"] = 0.5
		mirar_infectados = sv.on("respira")
	for i in range(_posaderos.size() - 1, -1, -1):
		var p: Dictionary = _posaderos[i]
		var d := Vector2(p.pos.x - yo.x, p.pos.z - yo.z).length()
		# Se espanta: si te acercas, o si hay peligro cerca (a veces solo se calla)
		# ...o si un infectado pasa por debajo, aunque tú no lo hayas visto: es una pista de por dónde anda
		if d < susto or (sv.calma < 0.35 and randf() < 0.01) or (mirar_infectados and _infectado_cerca(p.pos, 8.0)):
			sv.emitir("pajaros/aleteo", p.pos, &"Bichos", -3.0, 1.0, 30.0)
			_posaderos.remove_at(i)
			continue
		if _t > p.hasta or d > 45.0:
			_posaderos.remove_at(i)
			continue
		if _t > p.proximo:
			p.proximo = _t + (randf_range(8.0, 25.0) if sv.on("respira") else randf_range(2.5, 9.0))
			if sv.calma > 0.6:
				sv.emitir("pajaros/canto", p.pos, &"Bichos", -9.0 + randf() * 3.0, p.tono, 35.0)
	if _cuando["posaderos"] <= 0.0 and _posaderos.size() < cuantos and sv.calma > 0.7:
		_cuando["posaderos"] = randf_range(3.0, 10.0)
		var pos := _punto(maxf(10.0, susto + 3.0), 32.0, randf_range(3.0, 7.0))
		if pos != Vector3.INF:
			_posaderos.append({"pos": pos, "hasta": _t + randf_range(30.0, 120.0), "proximo": _t + randf() * 3.0,
					"tono": randf_range(0.92, 1.1)})


func _infectado_cerca(p: Vector3, metros: float) -> bool:
	for z in get_tree().get_nodes_in_group("enemigos"):
		if not z.get("muriendo") and Vector2(z.global_position.x - p.x, z.global_position.z - p.z).length() < metros:
			return true
	return false


## Cuervos, lechuza y perro: sonidos sueltos de vez en cuando, lejos.
func _sueltos() -> void:
	var sv := SonidoVivo
	var luz: float = sv.luz()
	var lugar: String = sv.lugar_guido
	if _cuando["cuervo"] <= 0.0:
		_cuando["cuervo"] = randf_range(15.0, 40.0) if lugar == "secarral" else randf_range(30.0, 80.0)
		if luz > 0.4 and sv.calma > 0.3 and sv.lluvia() < 0.6:
			var p := _punto(30.0, 70.0, 8.0)
			if p != Vector3.INF:
				sv.emitir("pajaros/cuervo", p, &"Bichos", -4.0, 1.0, 90.0)
	if _cuando["lechuza"] <= 0.0:
		_cuando["lechuza"] = randf_range(35.0, 90.0)
		if luz < 0.25 and lugar != "barrio" and sv.calma > 0.5:
			var p := _punto(20.0, 45.0, 7.0)
			if p != Vector3.INF:
				sv.emitir("pajaros/lechuza", p, &"Bichos", -6.0, 1.0, 60.0)
	if _cuando["perro"] <= 0.0:
		_cuando["perro"] = randf_range(45.0, 130.0)
		if luz < 0.55 and sv.calma > 0.5:
			var p := _punto(110.0, 170.0, 1.0)
			if p != Vector3.INF:
				var voz: AudioStreamPlayer3D = sv.emitir("pajaros/perro", p, &"Bichos", 2.0, 1.0, 220.0)
				if voz:
					voz.attenuation_filter_cutoff_hz = 1800.0  # muy lejos: solo llega lo grave


# ---------------------------------------------------------------------------------------------- coros

## Cuántos bichos de cada coro hacen falta aquí y ahora.
func _coros_que_tocan() -> Dictionary:
	var sv := SonidoVivo
	var luz: float = sv.luz()
	var lluvia: float = sv.lluvia()
	var yo: Vector3 = sv.mundo.jugador.global_position
	var lugar: String = sv.lugar_guido
	var quiere := {"grillos": 0, "chicharras": 0, "ranas": 0}
	if not sv.on("fauna"):
		return quiere
	var en_barrio := lugar in ["barrio", "interior"]
	if luz < 0.35 and lluvia < 0.5:
		quiere["grillos"] = 2 if en_barrio or sv.on("respira") else 4
	var h: float = sv.hora()
	var nubes: float = sv.mundo.clima.valor("nubes") if sv.mundo.get("clima") else 0.0
	if luz > 0.85 and h > 11.0 and h < 18.5 and lluvia < 0.1 and nubes < 0.7 and lugar in ["bosque", "pradera", "secarral", "campo"]:
		quiere["chicharras"] = 3 if lugar == "bosque" else 2
	if luz < 0.4:
		var agua := false
		var mg: Node = sv.mundo.get("mundo_grande")
		if mg:
			for a in 6:
				var p := yo + Vector3(cos(a * TAU / 6.0), 0, sin(a * TAU / 6.0)) * 40.0
				if mg.bioma(p.x, p.z) == "lago":
					agua = true
		if agua or (lluvia > 0.3 and not en_barrio):
			quiere["ranas"] = 3 if agua else 2
	return quiere


func _revisar_coros() -> void:
	var sv := SonidoVivo
	var quiere := _coros_que_tocan()
	var yo: Vector3 = sv.mundo.jugador.global_position
	var hay := {"grillos": 0, "chicharras": 0, "ranas": 0}
	for c in _coros:
		var lejos: bool = c.p.global_position.distance_to(yo) > COROS[c.tipo][5] + 14.0
		if lejos or hay[c.tipo] >= quiere[c.tipo]:
			c.sobra = true  # se apaga despacio y se borra
		elif not c.sobra:
			hay[c.tipo] += 1
	for tipo in quiere:
		if hay[tipo] < quiere[tipo]:
			_nuevo_coro(tipo)  # de a uno por segundo: van apareciendo


func _nuevo_coro(tipo: String) -> void:
	var sv := SonidoVivo
	var datos: Array = COROS[tipo]
	var pos := _punto(datos[4], datos[5], datos[3])
	var s := sv.uno(datos[0])
	if pos == Vector3.INF or s == null:
		return
	var p: AudioStreamPlayer3D = sv.crear_emisor(self, &"Bichos", datos[2])
	p.global_position = pos
	p.stream = sv.en_bucle(s)
	p.pitch_scale = randf_range(0.9, 1.1)
	p.volume_db = -80.0
	p.play(randf() * 4.0)
	_coros.append({"p": p, "tipo": tipo, "vol": 0.0, "base": datos[1] + randf_range(-3.0, 2.0), "callado": 0.0,
			"sobra": false, "canta": randf_range(15.0, 40.0), "tapado": false, "espera_pared": randf()})


func _mover_coros(delta: float) -> void:
	var sv := SonidoVivo
	var yo: Vector3 = sv.mundo.jugador.global_position
	var susto := _distancia_susto() * 0.7
	for i in range(_coros.size() - 1, -1, -1):
		var c: Dictionary = _coros[i]
		var p: AudioStreamPlayer3D = c.p
		var d := Vector2(p.global_position.x - yo.x, p.global_position.z - yo.z).length()
		if d < susto:
			c.callado = randf_range(6.0, 12.0)  # te acercaste: se calla un rato
		c.callado = maxf(0.0, c.callado - delta)
		if c.callado <= 0.0 and sv.on("respira"):  # canta un rato y descansa otro, cada uno a su ritmo
			c.canta -= delta
			if c.canta <= 0.0:
				c.canta = randf_range(15.0, 40.0)
				c.callado = randf_range(20.0, 60.0)
		var objetivo: float = 0.0 if (c.sobra or c.callado > 0.0) else sv.calma
		# Callarse de golpe (como los grillos de verdad) y volver poco a poco
		c.vol = move_toward(c.vol, objetivo, delta * (2.5 if objetivo < c.vol else 0.25))
		c.espera_pared -= delta
		if c.espera_pared <= 0.0:
			c.espera_pared = 0.5
			c.tapado = sv.pared_en_medio(p)
		p.volume_db = c.base + linear_to_db(maxf(c.vol, 0.0001)) - (sv.TAPADO_DB if c.tapado else 0.0)
		if c.sobra and c.vol <= 0.001:
			p.queue_free()
			_coros.remove_at(i)


# ---------------------------------------------------------------------------------------------- moscas en los muertos

func _revisar_cuerpos() -> void:
	var sv := SonidoVivo
	for z in get_tree().get_nodes_in_group("enemigos"):
		if not _cuerpos.has(z):
			_cuerpos[z] = false
	for z in _cuerpos.keys():
		if not is_instance_valid(z):
			_cuerpos.erase(z)
			continue
		if _cuerpos[z] or not z.get("muriendo") or not sv.on("fauna"):
			continue
		_cuerpos[z] = true
		var s := sv.uno("bichos/enjambre")
		if s == null:
			continue
		var p: AudioStreamPlayer3D = sv.crear_emisor(z, &"Bichos", 8.0)
		p.position = Vector3(0, 0.4, 0)
		p.stream = sv.en_bucle(s)
		p.volume_db = -80.0
		p.play(randf() * 4.0)
		# Las moscas tardan unos segundos en llegar
		var t := p.create_tween()
		t.tween_interval(randf_range(2.0, 5.0))
		t.tween_property(p, "volume_db", -10.0, 4.0)


# ---------------------------------------------------------------------------------------------- mosquito y mosca

func _mover_zumbido(delta: float) -> void:
	var sv := SonidoVivo
	if _zumbido.is_empty():
		if _cuando["zumbido"] > 0.0 or not sv.on("mosquitos"):
			return
		_cuando["zumbido"] = randf_range(45.0, 130.0)
		_empezar_zumbido()
		return
	var z := _zumbido
	var p: AudioStreamPlayer3D = z.p
	z.t += delta
	var fin: float = z.dura
	if not sv.on("mosquitos"):
		z.t = maxf(z.t, fin - 1.0)
	# Llega de lejos, da vueltas cerca de la cabeza y se va
	var acercarse := smoothstep(0.0, 1.8, z.t)
	var irse := smoothstep(fin - 2.0, fin, z.t)
	var n := _ruido.get_noise_1d(z.t * 0.8 + z.semilla)
	var radio: float = lerpf(6.0, z.radio * (1.0 + 0.5 * n), acercarse) + irse * 7.0
	# La velocidad del giro cambia sola (a veces se da la vuelta): así pasa de un oído al otro sin ritmo fijo
	z.angulo += delta * z.velocidad * (1.0 + 0.9 * _ruido.get_noise_1d(z.t * 0.5 + z.semilla + 50.0))
	var alto := 0.15 * sin(z.t * 1.7) + 0.1 * n
	var local := Vector3(cos(z.angulo) * radio, alto, sin(z.angulo) * radio)
	p.global_position = sv.cabeza() + sv.base_oidos() * local
	p.pitch_scale = z.tono * (1.0 + 0.035 * sin(z.t * 7.0) + 0.03 * n)
	var vol: float = z.base
	if z.es_mosca:  # la mosca a veces se posa (silencio) y vuelve a arrancar
		z.posada -= delta
		if z.posada <= 0.0 and randf() < delta * 0.15:
			z.posada = randf_range(0.8, 2.0)
		if z.posada > 0.0:
			vol = -60.0
	p.volume_db = lerpf(p.volume_db, vol, 1.0 - exp(-delta * 12.0))
	if z.t >= fin:
		p.queue_free()
		_zumbido = {}


func _empezar_zumbido() -> void:
	var sv := SonidoVivo
	var yo: Vector3 = sv.mundo.jugador.global_position
	var luz: float = sv.luz()
	var lugar: String = sv.lugar_guido
	var es_mosca := luz > 0.5
	if luz > 0.5 and luz < 0.9 and lugar in ["lago", "bosque"] and randf() < 0.5:
		es_mosca = false  # cerca del agua y en sombra también hay mosquitos de día
	if sv.lluvia() > 0.5:
		return
	_crear_zumbido(es_mosca, randf_range(6.0, 13.0))


## Para probar (menú F2): un mosquito (o una mosca) ya mismo, a cualquier hora.
func probar_zumbido(mosca := false) -> void:
	if not _zumbido.is_empty():
		_zumbido.p.queue_free()
		_zumbido = {}
	_crear_zumbido(mosca, 11.0)


func _crear_zumbido(es_mosca: bool, dura: float) -> void:
	var sv := SonidoVivo
	var s := sv.uno("bichos/mosca" if es_mosca else "bichos/mosquito")
	if s == null:
		return
	var p: AudioStreamPlayer3D = sv.crear_emisor(self, &"Bichos", 3.0)
	p.unit_size = 0.45
	p.max_distance = 15.0
	p.panning_strength = 2.0  # al máximo: que se note de qué oído está
	p.stream = sv.en_bucle(s)
	p.volume_db = -60.0
	p.global_position = sv.cabeza() + Vector3(6, 0, 0)
	p.play(randf())
	_zumbido = {"p": p, "t": 0.0, "dura": dura, "radio": randf_range(0.6, 1.3) if es_mosca else randf_range(0.35, 0.8),
			"angulo": randf() * TAU, "velocidad": randf_range(2.2, 3.6) * (1 if randf() < 0.5 else -1) * (0.6 if es_mosca else 1.0),
			"semilla": randf() * 100.0, "tono": randf_range(0.92, 1.1), "es_mosca": es_mosca, "posada": 0.0,
			"base": -6.0 if es_mosca else -9.0}
