extends SceneTree
## PRUEBA de pisadas y de zombis fantasma, sin ventana y sin mover el ratón. Anota TODO reproductor que arranca.
##   godot --headless --audio-driver Dummy --path . -s res://tools/mundo_vivo/sonido/pasos_y_fantasmas.gd -- QUE [CARPETA]
##   QUE: suelos      dice qué suelo elige en cada sitio, y qué suena de verdad en cada paso andando
##        fantasmas   varios minutos sin infectados en campo, barrio, casa, noche y nieve; después uno a 40, 12 m...
##        mapa        dibuja con letras el suelo alrededor del jugador, y comprueba las alfombras de las casas
##        grabar      graba en CARPETA los tramos de la muestra (nieve vieja, nieve nueva y cada suelo)
## VIEJO=1 prueba lo mismo con los interruptores "pasos_nuevos" y "zombis_reales" apagados.

# Lo que se puede confundir con un infectado (medido: tono y forma de garganta, o pasos y ruidos de alguien)
const SOSPECHOSOS := ["zombi/", "infectado_", "lamento", "metal_lejos", "persiana", "jadeo", "alivio", "respiracion", "aliento",
		"pajaros/perro", "lechuza_3", "lechuza_4", "lechuza_5", "ciervo_voz", "vaca_voz", "jabali_voz", "cerdo_voz", "lobo_grunido",
		"oso_grunido", "oso_rugido", "suspenso/", "entorno/mano_", "entorno/rasguno", "entorno/susto", "tension/"]
const INOFENSIVOS := ["gotera"]

var Reales  # (se cargan ya arrancado el juego: antes no existen los autoload)
var Nevada
var mundo: Node
var sv: Node
var _antes := {}
var _arranques := []
var _limpio := true  # sin infectados
var _mirar := false
var _reproductores := []
var _cada := 0
var _malos := 0
var _rumbo := Vector3.RIGHT


func _initialize() -> void:
	var ajustes = root.get_node("Ajustes")
	ajustes.hora_inicio = 13
	ajustes.mapa_aleatorio = true
	OS.set_environment("POCALIPTO_SEMILLA", "4242")
	ajustes.intro = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	physics_frame.connect(_vigilar)
	_correr.call_deferred()


func _esperar(seg: float) -> void:
	for i in int(seg * 60.0):
		await physics_frame


func _correr() -> void:
	await _esperar(1.0)
	mundo = current_scene
	Reales = load("res://scripts/audio/zombis_reales.gd")
	Nevada = load("res://scripts/3d/invierno/nevada.gd")
	sv = root.get_node("SonidoVivo")
	if OS.get_environment("VIEJO") == "1":
		sv.activas["pasos_nuevos"] = false
		sv.activas["zombis_reales"] = false
	mundo.jugador.set_meta("salida", mundo.jugador.global_position)  # nace en el barrio
	await _esperar(3.0)
	mundo.supervivencia.set_process(false)  # que no se muera de frío ni de hambre en la prueba
	var a := OS.get_cmdline_user_args()
	match a[0]:
		"suelos": await _suelos()
		"mapa": await _mapa()
		"fantasmas": await _fantasmas()
		"grabar": await _grabar(a[1])
	quit()


## Anota cada reproductor que arranca (o vuelve a empezar), de cualquier clase y en cualquier rama.
func _vigilar() -> void:
	if sv == null or mundo == null or not is_instance_valid(mundo):
		return
	if _limpio:
		for z in get_nodes_in_group("enemigos"):
			z.queue_free()
	if not _mirar:
		return
	_cada -= 1
	if _cada <= 0:
		_cada = 30
		_reproductores = root.find_children("*", "AudioStreamPlayer3D", true, false) + root.find_children("*", "AudioStreamPlayer", true, false)
	for p in _reproductores:
		if not is_instance_valid(p):
			continue
		var pos: float = p.get_playback_position() if p.playing else -1.0
		var antes: Array = _antes.get(p, [-1.0, null])
		_antes[p] = [pos, p.stream]
		if pos < 0.0 or p.stream == null or (antes[0] >= 0.0 and antes[1] == p.stream and pos >= antes[0]):
			continue
		var n: String = p.stream.resource_path.trim_prefix("res://assets/audio/").trim_prefix("mundo/")
		if n == "":
			n = p.stream.resource_name if p.stream.resource_name != "" else "(generado)"
		_arranques.append({"n": n, "bus": p.bus, "db": p.volume_db, "p": p.global_position if p is Node3D else null, "quien": p,
				"d": p.global_position.distance_to(sv.cabeza()) if p is Node3D else 0.0, "zombi": _mas_cerca()})


func _mas_cerca() -> float:
	var d := INF
	for z in get_nodes_in_group("enemigos"):
		if Reales.vivo(z):
			d = minf(d, z.global_position.distance_to(sv.cabeza()))
	return d


func _sospechoso(n: String) -> bool:
	return SOSPECHOSOS.any(func(s): return s in n) and not INOFENSIVOS.any(func(s): return s in n)


func _resumen(titulo: String, sin_nadie: bool) -> void:
	var c := {}
	for e in _arranques:
		var k: String = e["n"]
		var v: Array = c.get_or_add(k, [0, INF, -INF, e["bus"], 0.0])
		v[0] += 1
		v[1] = minf(v[1], e["d"])
		v[2] = maxf(v[2], e["db"])
		v[4] = maxf(v[4], e["d"])
	print("== ", titulo, " · ", _arranques.size(), " arranques · infectado más cercano ", snappedf(_mas_cerca(), 0.1))
	var claves := c.keys()
	claves.sort()
	for k in claves:
		var malo := _sospechoso(k)
		if malo and sin_nadie:
			_malos += c[k][0]
		print("  %s %s ×%d bus=%s dist=%.0f–%.0f m hasta %.0f dB" % ["!!" if malo else "  ", k, c[k][0], c[k][3], c[k][1], c[k][4], c[k][2]])
	_arranques.clear()


func _ir(p: Vector3) -> void:
	mundo.jugador.global_position = p
	mundo.jugador.velocity = Vector3.ZERO


# ------------------------------------------------------------------------------------------- fantasmas

func _fantasmas() -> void:
	_mirar = true
	var casa := _una_casa()
	for t in [["campo", 13, "campo"], ["bosque de noche", 1, "bosque"], ["barrio", 13, "barrio"], ["barrio de noche", 2, "barrio"],
			["dentro de una casa", 15, "casa"], ["dentro de una casa de noche", 23, "casa"], ["nieve", 11, "nieve"], ["nieve de noche", 0, "nieve"]]:
		match t[2]:
			"barrio": _campo_abierto()  # (cae en la calle del barrio)
			"casa": _ir(casa)
			"nieve": _ir(_con_nieve())
			_: mundo.depuracion._ir_a_bioma(t[2])
		mundo.reloj.minutos = t[1] * 60.0
		await _esperar(2.0)
		_arranques.clear()
		Engine.time_scale = 4.0  # 45 s de reloj = 3 minutos de juego
		Input.action_press("mover_arriba")
		await _esperar(5.0)
		Input.action_release("mover_arriba")
		Input.action_press("mover_abajo")  # y vuelve: que no se salga del sitio
		Input.action_press("correr")
		await _esperar(3.0)
		Input.action_release("correr")
		Input.action_release("mover_abajo")
		await _esperar(37.0)
		Engine.time_scale = 1.0
		_resumen("SIN INFECTADOS: " + t[0] + " (lugar " + str(sv.lugar_guido) + ", salud %.0f)" % mundo.supervivencia.salud, true)
		mundo.supervivencia.salud = 100.0
	print("SOSPECHOSOS SIN INFECTADOS: ", _malos)
	# Uno de verdad
	_limpio = false
	mundo.depuracion._ir_a_bioma("campo")
	var yo: Vector3 = await _despejado(mundo.jugador.global_position)
	_ir(yo)
	mundo.reloj.minutos = 13 * 60.0
	await _esperar(1.0)
	for caso in [[40.0, "deambular"], [40.0, "perseguir"], [20.0, "deambular"], [12.0, "deambular"], [6.0, "deambular"], [20.0, "perseguir"], [8.0, "perseguir"]]:
		for z in get_nodes_in_group("enemigos"):
			z.queue_free()
		await _esperar(1.0)
		var p: Vector3 = yo + _rumbo * caso[0]
		p.y = MundoVivo_altura(p) + 0.05
		mundo._crear_enemigo_en(p) if mundo.has_method("_crear_enemigo_en") else _crear(p)
		await _esperar(0.3)
		var z: Node3D = null
		for q in get_nodes_in_group("enemigos"):
			if z == null or q.global_position.distance_to(p) < z.global_position.distance_to(p):
				z = q
		if z == null:
			print("no se pudo crear un infectado")
			return
		for q in get_nodes_in_group("enemigos"):
			if q != z:
				q.queue_free()
		z.set_physics_process(false)  # (si no, piensa solo y cambia de estado)
		_arranques.clear()
		for i in 60 * 24:  # quieto en su sitio, con ese estado
			if not is_instance_valid(z):
				break
			z.global_position = p
			z.estado = caso[1]
			_ir(yo)
			await physics_frame
		_resumen("UNO A %d m, %s (alcance %.0f m)" % [caso[0], caso[1], Reales.alcance(z)], false)
		if caso[0] == 12.0 and is_instance_valid(z):
			var fuera := 0
			for e in _arranques:
				fuera += int(e["p"] != null and e["bus"] == &"Zombis" and e["p"].distance_to(p) > 3.0)
			print("  desde otro sitio que no es el infectado: ", fuera)
	# Y uno que persigue de verdad, moviéndose: a qué distancia se lo empieza a oír, y que se calle al morir
	for z in get_nodes_in_group("enemigos"):
		z.queue_free()
	await _esperar(1.0)
	_crear(yo + _rumbo * 32.0)
	await _esperar(0.3)
	_arranques.clear()
	var suyo: Node3D = get_nodes_in_group("enemigos")[0]
	for i in 60 * 20:
		if not is_instance_valid(suyo) or suyo.global_position.distance_to(yo) < 3.0:
			break
		if suyo.estado != "perseguir":
			suyo.estado = "perseguir"
		_ir(yo)
		await physics_frame
	for e in _arranques:
		if "zombi/" in e["n"]:
			print("  viene: ", e["n"], " a ", snappedf(e["d"], 0.1), " m")
	print("  llegó a ", snappedf(suyo.global_position.distance_to(yo), 0.1), " m")
	suyo.queue_free()
	await _esperar(1.0)
	var sigue := 0
	for p in _reproductores:
		if is_instance_valid(p) and p.playing and p.stream and "zombi/" in p.stream.resource_path:
			sigue += 1
	print("  al desaparecer, siguen sonando: ", sigue)


## Un punto con 40 m libres hacia un lado (sin paredes ni lomas); deja el rumbo en _rumbo.
func _despejado(centro: Vector3) -> Vector3:
	for r in range(0, 200, 20):
		for a in 12:
			var yo := centro + Vector3(cos(a * TAU / 12), 0, sin(a * TAU / 12)) * r
			yo.y = MundoVivo_altura(yo) + 0.1
			_ir(yo)
			await _esperar(0.2)
			for b in 12:
				var d := Vector3(cos(b * TAU / 12), 0, sin(b * TAU / 12))
				var libre := true
				for m in [6, 8, 12, 20, 26]:
					var q: Vector3 = yo + d * m
					q.y = MundoVivo_altura(q)
					libre = libre and not Reales.tapado(q)
				if libre:
					_rumbo = d
					return yo
	print("no hay campo despejado")
	return centro


func _crear(p: Vector3) -> void:
	mundo._infectado_de_horda(p)


func _una_casa() -> Vector3:
	var casas: Node = mundo.modulo("casas")
	for e in casas.edificios:
		for s in e.obra.superficies:
			if s["piso"] == 0 and s["h0"] == s["h1"] and e.obra.letra(0, s["c"].x, s["c"].y) != ".":
				return e.to_global(Vector3(s["c"].x + 0.5, s["h0"] + 0.1, s["c"].y + 0.5))
	return Vector3.ZERO


func _con_nieve() -> Vector3:
	for r in range(20, 900, 15):
		for a in 24:
			var p := Vector3(cos(a * TAU / 24), 0, sin(a * TAU / 24)) * r
			if Nevada.en(p) > 0.8 and not mundo.mundo_grande.en_carretera(p.x, p.z, 4.0) and sv.suelo(p) == "nieve":
				p.y = MundoVivo_altura(p) + 0.1
				return p
	print("no hay nieve en este mapa")
	return Vector3.ZERO


func MundoVivo_altura(p: Vector3) -> float:
	return root.get_node("MundoVivo").altura(p)


func _campo_abierto() -> Vector3:
	mundo.depuracion._ir_a_bioma("pradera")
	return mundo.jugador.global_position


# ------------------------------------------------------------------------------------------- suelos

func _suelos() -> void:
	var pis: Node = sv.parte("Pisadas")
	# Casa por casa y cuarto por cuarto
	var casas: Node = mundo.modulo("casas")
	var cuenta := {}
	var con_nieve := 0
	for e in casas.edificios:
		for s in e.obra.superficies:
			var rampa: bool = s["h0"] != s["h1"]
			var letra: String = e.obra.letra(s["piso"], s["c"].x, s["c"].y)
			var tipo: String = "escalera" if rampa else ("fuera" if letra == "." else e.obra.tipo_de(s["piso"], letra))
			var p: Vector3 = e.to_global(Vector3(s["c"].x + 0.5, (s["h0"] + s["h1"]) * 0.5 + 0.05, s["c"].y + 0.5))
			var suelo: String = pis.suelo_fino(p)
			var k := "%s → %s" % [tipo, suelo]
			cuenta[k] = cuenta.get(k, 0) + 1
			con_nieve += int(suelo.begins_with("nieve") and tipo not in ["fuera", "escalera"])
	print("== CASAS (", casas.edificios.size(), " edificios): cuarto → suelo · casillas")
	var ks := cuenta.keys()
	ks.sort()
	for k in ks:
		print("  ", k, " ×", cuenta[k])
	print("  casillas de cuarto con nieve: ", con_nieve)
	# Afuera: una cuadrícula por todo el mapa, con el nombre viejo al lado
	cuenta.clear()
	for x in range(-600, 600, 7):
		for z in range(-600, 600, 7):
			var p := Vector3(x + 0.5, 0, z + 0.5)
			if casas.en(p) != null:
				continue
			p.y = MundoVivo_altura(p)
			var k := "%s → %s" % [sv.suelo(p), pis.suelo_fino(p)]
			cuenta[k] = cuenta.get(k, 0) + 1
	print("== AFUERA: suelo viejo → nuevo")
	ks = cuenta.keys()
	ks.sort()
	for k in ks:
		print("  ", k, " ×", cuenta[k])
	# Techos y mantos
	print("== mantos tendidos: ", pis.Manto.tendidos.size())
	var bunker = mundo.get("bunker")
	if bunker:
		print("== bajo tierra: ", pis.suelo_fino(Vector3(mundo.jugador.global_position.x, -4, mundo.jugador.global_position.z)))
	# Qué suena de verdad en cada paso, andando con las teclas
	_mirar = true
	for t in [["nieve", _con_nieve()], ["casa", _una_casa()], ["pradera", _campo_abierto()]]:
		for modo in ["andar", "correr", "agacharse"]:
			_ir(t[1])
			await _esperar(1.0)
			_arranques.clear()
			if modo != "andar":
				Input.action_press(modo)
			for rumbo in ["mover_arriba", "mover_derecha", "mover_abajo", "mover_izquierda"]:  # que no se quede contra una pared
				Input.action_press(rumbo)
				await _esperar(1.25)
				Input.action_release(rumbo)
			if modo != "andar":
				Input.action_release(modo)
			_arranques = _arranques.filter(func(e): return e["d"] < 3.0 and not e["bus"] in [&"Ambiente", &"Bichos"])
			_resumen("%s, %s 5 s (nieve %.2f, modo %s)" % [t[0], modo, Nevada.en(mundo.jugador.global_position), mundo.jugador.modo], false)


func _mapa() -> void:
	var pis: Node = sv.parte("Pisadas")
	var yo := _campo_abierto()
	await _esperar(3.0)
	print("== alrededor de ", yo, " (una letra por metro)")
	for z in range(-15, 16):
		var linea := ""
		for x in range(-30, 31):
			var p := yo + Vector3(x, 0, z)
			linea += "@" if x == 0 and z == 0 else pis.suelo_fino(p).left(1)
		print("  ", linea)
	var bien := 0
	var mal := {}
	for h in mundo.modulo("muebles").habitaciones.duplicate():
		if bien + mal.size() > 60 or not is_instance_valid(h) or h.hab.get("tipo", "") not in ["sala", "dormitorio", "comedor", "pasillo"]:
			continue
		h.ya()
		for q in h.trabajo.puestos:
			if q["id"].begins_with("alfombra_") and not q["id"].begins_with("alfombra_pared"):
				var p: Vector3 = h.global_transform * q["t"].origin
				var s: String = pis.suelo_fino(p + Vector3(0, 0.03, 0))
				if s == "alfombra":
					bien += 1
				else:
					mal["%s en %s: %s" % [q["id"], h.hab["tipo"], s]] = p
	var techados := {}  # lo que tiene techo fuera de los barrios, metro a metro
	for l in get_nodes_in_group("lugares"):
		if not l.has_method("a_cubierto"):
			continue
		for x in range(-60, 61):
			for z in range(-60, 61):
				var p: Vector3 = l.to_global(Vector3(x + 0.5, 0.06, z + 0.5))
				if l.a_cubierto(p):
					var k := "%s → %s" % [l.get("tipo"), pis.suelo_fino(p)]
					techados[k] = techados.get(k, 0) + 1
	print("== lugares con techo: ", techados)
	print("== alfombras bien: ", bien, " · mal: ", mal)


# ------------------------------------------------------------------------------------------- grabar

func _grabar(carpeta: String) -> void:
	var pis: Node = sv.parte("Pisadas")
	var g := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, g)
	var solos := {}  # los pasos sin el ambiente, para medirlos (canal de pasos viejo y nuevo)
	for b in [&"Pasos", &"Pisadas"]:
		solos[b] = AudioEffectRecord.new()
		AudioServer.add_bus_effect(AudioServer.get_bus_index(b), solos[b])
		var i := AudioServer.get_bus_index(b)
		var db := 0.0
		while i > 0:
			db += AudioServer.get_bus_volume_db(i)
			i = AudioServer.get_bus_index(AudioServer.get_bus_send(i))
		print("canal ", b, " baja ", snappedf(db, 0.1), " dB hasta la salida; salida ", AudioServer.get_bus_volume_db(0))
	var nieve := _con_nieve()
	var casa := _una_casa()
	# nombre, sitio, suelo ("" = el que pise), viejo, volumen
	var tramos := [["01_nieve_vieja", nieve, "", true, 0.2, 6], ["02_nieve_nueva", nieve, "", false, 0.2, 6],
			["03_nieve_nueva_corriendo", nieve, "", false, 0.34, 3], ["04_nieve_nueva_agachado", nieve, "", false, 0.06, 3], ["05_nieve_pisada", nieve, "nieve_pisada", false, 0.2, 3]]
	var n := 6
	for s in ["pasto", "tierra", "barro", "grava", "arena", "asfalto", "vereda", "agua", "teja", "chapa"]:
		tramos.append(["%02d_%s" % [n, s], null, s, false, 0.2, 3])
		n += 1
	for s in ["madera", "madera_hueca", "baldosa", "linoleo", "cemento", "alfombra", "metal"]:
		tramos.append(["%02d_%s" % [n, s], casa, s, false, 0.2, 3])
		n += 1
	tramos.append(["90_ambiente_nieve", nieve, "nada", false, 0.0, 5])
	tramos.append(["91_ambiente_campo", null, "nada", false, 0.0, 5])
	tramos.append(["92_ambiente_casa", casa, "nada", false, 0.0, 5])
	var campo := _campo_abierto()
	var antes := Vector3.INF
	for t in tramos:
		var p: Vector3 = campo if t[1] == null else t[1]
		_ir(p)
		await _esperar(4.0 if p != antes else 0.5)
		antes = p
		sv.activas["pasos_nuevos"] = not t[3]
		g.set_recording_active(true)
		var solo: AudioEffectRecord = solos[&"Pasos" if t[3] else &"Pisadas"]
		solo.set_recording_active(true)
		var cadencia := 0.52 if t[4] <= 0.2 else 0.34
		if t[4] < 0.1:
			cadencia = 0.8
		var t0 := 0.0
		while t0 < t[5]:
			var donde: Vector3 = mundo.jugador.global_position
			if t[2] == "nada":
				pass
			elif t[2] == "":
				sv.paso(donde, t[4], 1.0 if t[4] < 0.3 else 1.08)
			else:
				pis.sonar(t[2], donde, pis.VOLUMEN)
			await _esperar(cadencia)
			t0 += cadencia
		g.set_recording_active(false)
		solo.set_recording_active(false)
		if solo.get_recording():
			solo.get_recording().save_to_wav(carpeta.path_join("solo_" + t[0] + ".wav"))
		var w := g.get_recording()
		if w:
			w.save_to_wav(carpeta.path_join(t[0] + ".wav"))
			print("grabado ", t[0], " ", snappedf(w.get_length(), 0.01), " s")
