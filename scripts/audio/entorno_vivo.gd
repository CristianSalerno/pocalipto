extends Node3D
## EL ENTORNO QUE HACE RUIDO (SO-10 y SO-11). Sonidos sueltos con motivo: dependen de dónde está Guido, la hora, el
## viento y la lluvia, y vienen de un punto del mundo. Nunca se repite uno de los últimos cuatro.
##   - Cada 10 a 30 s, algo del lugar: el viento en los árboles o en el pasto, un cartel que chirría, una persiana,
##     un papel que se arrastra, un pez que salta...
##   - Cada 90 a 240 s (de noche, más seguido), algo medio misterioso y MUY lejos: un metal que se queja, golpes,
##     disparos, un lamento, una campana. Solo si está todo tranquilo.
##   - Las manos de los infectados en la chapa y los vidrios de tu auto, desde donde está cada uno.
##   - El motor que se enfría (tic... tic) al bajarte, y el agua de las canaletas del barrio cuando llueve.
## Los sonidos los fabrica tools/mundo_vivo/sonido/entorno.py.

# sonido: [lugares, volumen dB, alcance m, cerca, lejos, alto, viento mínimo]
const COSAS := {
	"soplo_arboles": [["bosque", "pradera", "lago"], -9.0, 45.0, 10.0, 26.0, 5.0, 0.12],
	"soplo_pasto": [["pradera", "campo", "secarral", "lago"], -11.0, 35.0, 7.0, 20.0, 0.5, 0.12],
	"silbido": [["barrio", "secarral", "campo"], -15.0, 45.0, 14.0, 30.0, 4.0, 0.3],
	"cartel": [["barrio"], -13.0, 45.0, 14.0, 34.0, 3.0, 0.15],
	"persiana": [["barrio"], -12.0, 45.0, 14.0, 34.0, 1.8, 0.25],
	"papel": [["barrio"], -10.0, 22.0, 6.0, 15.0, 0.1, 0.12],
	"cano": [["barrio", "interior"], -14.0, 35.0, 10.0, 24.0, 1.0, 0.0],
	"pez": [["lago"], -9.0, 40.0, 10.0, 28.0, 0.1, 0.0],
	"gota_hoja": [["bosque"], -12.0, 14.0, 3.0, 8.0, 0.4, 0.0],
}
const MISTERIOS := ["metal_lejos", "golpe_lejos", "disparo_lejos", "lamento", "campana"]
const MANOS := ["mano_chapa", "mano_chapa", "mano_chapa", "rasguno", "mano_vidrio"]
const CANALETAS := 2

var _espera := 8.0
var _espera_misterio := 70.0
var _ultimos: Array[String] = []
var _mojado := 0.0  # sube con la lluvia y tarda en secarse: por eso gotean las hojas después
var _espera_manos := 0.0
var _coche: Node3D = null  # el último auto en que se subió
var _tics := 0
var _espera_tic := 0.0
var _canaletas: Array[AudioStreamPlayer3D] = []
var _espera_canaletas := 0.0


var _junta := 0.0

func _process(delta: float) -> void:
	if Ajustes.con_ahorro("guiones_justos"):  # 10 veces por segundo alcanza
		_junta += delta
		if _junta < 0.1:
			return
		delta = _junta
		_junta = 0.0
	var sv := SonidoVivo
	if sv.mundo == null or get_tree().paused:
		return
	var lluvia: float = sv.lluvia()
	_mojado = move_toward(_mojado, 1.0 if lluvia > 0.2 else 0.0, delta * (0.05 if lluvia > 0.2 else 0.004))
	_manos_en_el_auto(delta)
	_motor_que_se_enfria(delta)
	_mover_canaletas(delta, lluvia)
	if not sv.on("entorno"):
		return
	_espera -= delta
	if _espera <= 0.0:
		_espera = randf_range(10.0, 30.0)
		if sv.persecucion < 0.3:
			_algo_del_lugar(lluvia)
	_espera_misterio -= delta
	if _espera_misterio <= 0.0:
		var noche := 1.0 - smoothstep(0.2, 0.7, sv.luz())
		_espera_misterio = randf_range(90.0, 240.0) / (1.0 + noche * 0.6)
		if sv.calma > 0.7 and lluvia < 0.7:
			misterio()


# ---------------------------------------------------------------------------------------------- lo del lugar

func _viento() -> float:
	return MundoVivo.viento_fuerza if MundoVivo.on("viento") else 0.15


func _algo_del_lugar(lluvia: float) -> void:
	var sv := SonidoVivo
	var viento := _viento()
	var puede: Array[String] = []
	for que: String in COSAS:
		var d: Array = COSAS[que]
		if not sv.lugar_guido in d[0] or viento < d[6] or que in _ultimos:
			continue
		if que == "gota_hoja" and (_mojado < 0.3 or lluvia > 0.4):
			continue
		if que == "papel" and _mojado > 0.3:
			continue  # el papel mojado no vuela
		if que == "pez" and lluvia > 0.3:
			continue
		puede.append(que)
	if puede.is_empty():
		return
	var que: String = puede.pick_random()
	var d: Array = COSAS[que]
	var p := _punto_de_agua(d[3], d[4]) if que == "pez" else _punto(d[3], d[4], d[5])
	if p == Vector3.INF:
		return
	_recordar(que)
	sv.emitir("entorno/" + que, p, &"Suspenso", d[1] + clampf(viento, 0.0, 1.0) * 4.0, 1.0, d[2])


func _recordar(que: String) -> void:
	_ultimos.append(que)
	# En lugares con pocos sonidos se recuerdan menos: si no, quedaría siempre callado
	while _ultimos.size() > (4 if SonidoVivo.lugar_guido == "barrio" else 1):
		_ultimos.pop_front()


## Algo que pasa muy lejos y no se sabe qué es (lo usa también el menú para probar).
func misterio() -> void:
	var que: String = MISTERIOS.pick_random()
	if que == "campana" and randf() < 0.5 and not SonidoVivo.on("zombis_reales"):
		que = "metal_lejos"
	var p := _punto(75.0, 130.0, 3.0)
	if p != Vector3.INF:
		SonidoVivo.emitir("entorno/" + que, p, &"Suspenso", -5.0, 1.0, 170.0)


func _punto(cerca: float, lejos: float, alto: float) -> Vector3:
	var yo: Vector3 = SonidoVivo.mundo.jugador.global_position
	for _i in 4:
		var p := yo + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(cerca, lejos)
		if not SonidoVivo.bajo_techo(p):
			p.y = MundoVivo.altura(p) + alto
			return p
	return Vector3.INF


## Un punto del lago (para lo que solo puede sonar en el agua).
func _punto_de_agua(cerca: float, lejos: float) -> Vector3:
	var yo: Vector3 = SonidoVivo.mundo.jugador.global_position
	for _i in 8:
		var p := yo + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(cerca, lejos)
		if SonidoVivo.suelo(p) == "agua":
			return p
	return Vector3.INF


# ---------------------------------------------------------------------------------------------- el auto

func _manos_en_el_auto(delta: float) -> void:
	var sv := SonidoVivo
	_espera_manos -= delta
	if _espera_manos > 0.0:
		return
	_espera_manos = randf_range(0.6, 2.0)
	var coche: Node3D = sv.mundo.get("coche_actual")
	if coche == null or not sv.on("manos_auto"):
		return
	var tocan := []
	var encima: Dictionary = coche.trepados if "trepados" in coche else {}
	for z in get_tree().get_nodes_in_group("enemigos"):
		if z.get("muriendo"):
			continue
		var cerca := Vector2(z.global_position.x - coche.global_position.x, z.global_position.z - coche.global_position.z).length()
		if z in encima.values() or (cerca < 2.6 and z.get("estado") in sv.ESTADOS_ALERTA):
			tocan.append(z)
	if tocan.is_empty():
		return
	var quien: Node3D = tocan.pick_random()
	# Suena en la chapa, entre el infectado y el auto
	var punto := quien.global_position.lerp(coche.global_position, 0.35) + Vector3(0, 1.0, 0)
	var que: String = MANOS.pick_random()
	if que == "mano_vidrio" and _es_abierto(coche):
		que = "mano_chapa"
	sv.emitir("entorno/" + que, punto, &"Zombis", -9.0 if que == "rasguno" else -5.0, 1.0, 30.0)


func _es_abierto(coche: Node3D) -> bool:
	return "datos" in coche and coche.datos is Dictionary and coche.datos.get("abierto", false)


func _motor_que_se_enfria(delta: float) -> void:
	var sv := SonidoVivo
	var ahora: Node3D = sv.mundo.get("coche_actual")
	if ahora != null:
		_coche = ahora
		_tics = 14 if ahora.get("motor_encendido") else _tics
		_espera_tic = 2.5
		return
	if _tics <= 0 or not is_instance_valid(_coche):
		return
	_espera_tic -= delta
	if _espera_tic > 0.0:
		return
	_tics -= 1
	_espera_tic = randf_range(0.5, 1.6) * (1.0 + (14 - _tics) * 0.18)  # cada vez más espaciado
	if sv.on("entorno"):
		sv.emitir("entorno/tic_motor", _coche.global_position + Vector3(0, 0.6, 0), &"Suspenso", -13.0, 1.0, 10.0)


# ---------------------------------------------------------------------------------------------- canaletas

## Con lluvia, en el barrio, el agua baja por las paredes de las casas más cercanas.
func _mover_canaletas(delta: float, lluvia: float) -> void:
	var sv := SonidoVivo
	var toca: bool = sv.on("lluvia_lugar") and lluvia > 0.25 and sv.lugar_guido in ["barrio", "interior"]
	if _canaletas.is_empty():
		if not toca:
			return
		for _i in CANALETAS:
			var p: AudioStreamPlayer3D = sv.crear_emisor(self, &"Suspenso", 14.0)
			p.stream = sv.en_bucle(sv.uno("entorno/canaleta"))
			p.volume_db = -80.0
			_canaletas.append(p)
	_espera_canaletas -= delta
	var medir := _espera_canaletas <= 0.0
	if medir:
		_espera_canaletas = 1.0
	var yo: Vector3 = sv.mundo.jugador.global_position
	for p in _canaletas:
		if medir and toca and (not p.playing or p.global_position.distance_to(yo) > 22.0):
			var pared := _pared_cerca(yo)
			if pared != Vector3.INF:
				p.global_position = pared
				p.volume_db = -60.0
				p.play(randf() * 6.0)
		if p.playing:
			p.volume_db = move_toward(p.volume_db, -12.0 + 5.0 * lluvia if toca else -62.0, delta * 14.0)
			if p.volume_db < -61.0:
				p.stop()


## El borde de un techo a menos de 18 m: se camina en línea recta hasta que empieza a haber techo.
func _pared_cerca(yo: Vector3) -> Vector3:
	for _i in 6:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var antes: bool = SonidoVivo.bajo_techo(yo)
		for m in range(2, 18, 2):
			var p := yo + dir * m
			var techo: bool = SonidoVivo.bajo_techo(p)
			if techo != antes:
				p.y = MundoVivo.altura(p) + 0.4
				return p
	return Vector3.INF
