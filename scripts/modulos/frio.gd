extends Node3D
## INVIERNO (MS-06, interruptor "frio" en F2/F9). Junta:
##   - La NIEVE: scripts/3d/invierno/nevada.gd (zonas nevadas, nevadas, huellas, hielo).
##   - El FRÍO: cuánto calor te queda en el cuerpo (calor, 0..100) según la temperatura que notas.
##   - La ROPA de abrigo: scripts/3d/invierno/ropero.gd (ponerse y sacarse, lo que abriga cada prenda).
##   - El VAHO al respirar, tuyo y de los que tienes cerca.
## "Cooling is a bourgeois sensation": en una zona normal de día no molesta; de noche, mojado o en la nieve, sí.
##
## La cuenta: temperatura del sitio (grados) + lo que abriga la ropa → NOTA. Con NOTA de 5 o más te
## calientas; por debajo te enfrías, más rápido cuanto más falte.

const Modulos = preload("res://scripts/modulos/modulos.gd")
const Ropero = preload("res://scripts/3d/invierno/ropero.gd")

const DE_DIA := 11.0  # grados a mediodía, despejado, zona normal
const DE_NOCHE := 3.0
const ZONA_NIEVE := -14.0
const A_GUSTO := 5.0  # con esta nota o más no se pierde calor
const PIERDE := 0.021  # calor por segundo y por grado que falta
const GANA := 0.07  # calor por segundo y por grado que sobra
const LEVE := 62.0
const FUERTE := 38.0
const CONGELADO := 16.0
const DANO_POR_SEGUNDO := 0.13  # congelado del todo

var mundo: Node3D
var nevada: Nevada
var vaho: Vaho
var ropero: Node

var calor := 100.0  # el del cuerpo (se guarda)
var grados := 11.0  # la temperatura del sitio, para el HUD
var frio_mojado := 0.0  # grados que te quita ir mojado, ya contados en "nota"
var nota := 11.0  # grados + ropa
var fuego := 0.0  # 0..1, lo cerca que está el fuego
var tragos := 0.0  # 0..1, lo que calienta el vodka (lo pone el módulo vicios)
var _con := true
var _espera := 0.0
var _espera_vaho := 1.0
var _espera_dientes := 6.0
var _ajenos := {}  # id → segundos hasta su próximo vaho
var _aviso := 0  # último nivel avisado
var _temblor := Vector3.ZERO
var _viento_bucle: AudioStreamPlayer
var _fuegos: Array[Node3D] = []
var _espera_fuegos := 0.0


func empezar(nueva: bool) -> void:
	nevada = Nevada.new()
	nevada.name = "Nevada"
	add_child(nevada)
	nevada.preparar(mundo)
	vaho = Vaho.new()
	vaho.name = "Vaho"
	add_child(vaho)
	ropero = Ropero.new()
	ropero.name = "Ropero"
	ropero.mundo = mundo
	add_child(ropero)
	_viento_bucle = AudioStreamPlayer.new()
	_viento_bucle.stream = SonidoVivo.en_bucle(load("res://assets/audio/mundo/invierno/ventisca_bucle.ogg"))
	_viento_bucle.bus = &"Ambiente"
	_viento_bucle.volume_db = -60.0
	add_child(_viento_bucle)
	_registrar_estado()
	Fisica.cambiada.connect(func(clave, valor): if clave == "frio": _poner(valor))
	_poner(Fisica.on("frio"))
	if nueva:
		calor = 100.0
		if not Red.activa() or Red.es_anfitrion():
			_ropa_por_el_suelo.call_deferred()


func _poner(si: bool) -> void:
	_con = si
	nevada.poner(si)
	if not si:
		if mundo.clima.actual in ["nevada", "ventisca"]:
			mundo.clima.poner("nublado")
		mundo.jugador.efectos.erase("frio")
		_viento_bucle.stop()


func guardar() -> Dictionary:
	return {"calor": calor, "junta": nevada.junta if nevada else 0.0, "ropa": ropero.guardar() if ropero else {}}


func cargar(d: Dictionary) -> void:
	calor = clampf(float(d.get("calor", 100.0)), 5.0, 100.0)
	nevada.junta = clampf(float(d.get("junta", 0.0)), 0.0, 1.0)
	ropero.cargar(d.get("ropa", {}))
	_aviso = nivel()


# ---------------------------------------------------------------- la cuenta

## 0 = bien, 1 = fresco, 2 = frío, 3 = congelándose.
func nivel() -> int:
	if not _con or calor > LEVE:
		return 0
	return 1 if calor > FUERTE else (2 if calor > CONGELADO else 3)


## La temperatura en un sitio al aire libre (sin techo ni fuego). Sirve también para el vaho de los demás.
func grados_fuera(p: Vector3) -> float:
	var c: Node = mundo.clima
	var g := lerpf(DE_NOCHE, DE_DIA, clampf(mundo.reloj.luz_del_dia(), 0.0, 1.0))
	g += ZONA_NIEVE * nevada.zona(p)
	g -= nevada.junta * 4.0 + float(c.valor("nieve")) * 6.0
	g -= float(c.valor("viento")) * 6.0 + float(c.valor("lluvia")) * 3.0
	return g + float(Decreto.numero("grados", 0.0))


func _medir() -> void:
	var j: Node3D = mundo.jugador
	var p := j.global_position
	var fuera := grados_fuera(p)
	var g := fuera
	var coche = mundo.coche_actual
	var en_cabina: bool = coche != null and coche.get("datos") is Dictionary and not coche.datos.get("abierto", false) and not coche.datos.get("agua", false)
	if j.suelo_y < -1.0:
		g = 9.0  # bajo tierra siempre hay lo mismo
	elif en_cabina:
		g = maxf(fuera + 6.0, 1.0)
		if coche.has_method("motor_andando") and coche.motor_andando():
			g = maxf(g, 19.0)  # la calefacción, lo único que anda bien en estos autos
	elif coche == null and mundo.a_cubierto():
		g = maxf(fuera * 0.5 + 6.0, fuera + 3.0)
	elif coche != null:
		g -= clampf((coche.vel.length() if "vel" in coche else 0.0) * 0.35, 0.0, 6.0)  # el viento en la cara
	_mirar_fuegos()
	fuego = 0.0
	for f in _fuegos:
		if is_instance_valid(f) and f.is_inside_tree():
			var fuerza := 1.0
			if f.has_method("calienta"):
				fuerza = float(f.calienta())
			var d := f.global_position.distance_to(p)
			fuego = maxf(fuego, fuerza * (1.0 - smoothstep(1.6, 5.5, d)))
	g += fuego * 32.0
	grados = lerpf(grados, g, 0.35)
	var mojado: float = mundo.supervivencia.mojado if mundo.supervivencia else 0.0
	frio_mojado = mojado * 12.0 * (1.0 - fuego * 0.7)
	if Fisica.on("mojado_pesa") and mundo.modulo("empapado"):  # ropa seca encima, viento...
		frio_mojado *= mundo.modulo("empapado").factor_frio()
	nota = g + ropero.abrigo() - frio_mojado
	if j.modo == "correr":
		nota += 4.0
	nota += tragos * 9.0


## Lo que calienta: hogueras y campamentos, autos ardiendo y todo lo que esté en el grupo "calor"
## (cocinas, estufas... con una función opcional calienta() -> 0..1).
func _mirar_fuegos() -> void:
	_espera_fuegos -= 0.25
	if _espera_fuegos > 0.0:
		return
	_espera_fuegos = 1.5
	_fuegos.clear()
	var p: Vector3 = mundo.jugador.global_position
	for n in get_tree().get_nodes_in_group("calor"):
		_si_cerca(n, p)
	for n in get_tree().get_nodes_in_group("construcciones"):
		if n.get("pieza") == "hoguera":
			_si_cerca(n, p)
	for n in get_tree().get_nodes_in_group("territorios"):
		var llamas = n.get("_llamas")
		if llamas is Node3D and llamas.emitting:
			_si_cerca(llamas, p)
	for n in get_tree().get_nodes_in_group("vehiculos"):
		if n.get("ardiendo"):
			_si_cerca(n, p)


func _si_cerca(n: Node, p: Vector3) -> void:
	if n is Node3D and (n as Node3D).global_position.distance_to(p) < 14.0:
		_fuegos.append(n)


# ---------------------------------------------------------------- cada fotograma

func _process(delta: float) -> void:
	if not _con or nevada == null or mundo.jugador == null or mundo.jugador.muerto:
		return
	_espera -= delta
	if _espera <= 0.0:
		_espera = 0.25
		_medir()
		_aplicar()
	var falta := A_GUSTO - nota
	var resiste: float = Personajes.rasgo("frio")
	if falta > 0.0:
		calor = maxf(0.0, calor - minf(falta, 34.0) * PIERDE * resiste * delta)
	else:
		calor = minf(100.0, calor + minf(-falta, 34.0) * GANA * delta + fuego * 1.2 * delta)
	if calor < CONGELADO * 0.5:
		mundo.supervivencia.sumar("salud", -DANO_POR_SEGUNDO * (1.0 - calor / (CONGELADO * 0.5)) * resiste * delta)
	_castanetear(delta)
	_junto += delta
	if _junto < 0.1 and Ajustes.con_ahorro("mirar_por_turnos"):
		return
	_respirar(_junto)
	_tapar_sonido(_junto)
	_junto = 0.0


var _junto := 0.0  # tiempo desde la última vez que se miró el vaho y el viento


func _aplicar() -> void:
	var n := nivel()
	var j: Node = mundo.jugador
	if n == 0:
		j.efectos.erase("frio")
	else:
		var k := clampf(1.0 - calor / LEVE, 0.0, 1.0)
		j.efectos["frio"] = {"vel": 1.0 - maxf(0.0, k - 0.35) * 0.2, "correr": 1.0 - k * 0.32, "pulso": 1.0 + k * 1.4, "manos": 1.0 + k * 0.7}
	if n > _aviso:
		var textos := ["", "Getting chilly. Move, find a roof or put something on.",
			"You're cold: stiff hands, shaky aim. Fire, a running car or warmer clothes.",
			"You're freezing. Warmth is no longer optional, comrade."]
		mundo.mostrar_mensaje(textos[n], 3.5)
	elif n == 0 and _aviso >= 2:
		mundo.mostrar_mensaje("You can feel your fingers again. All nine.", 2.5)
	if n > _aviso or n == 0 or calor > [0.0, LEVE, FUERTE, CONGELADO][_aviso] + 8.0:
		_aviso = n


## Cuánto tiembla el cuerpo ahora (0..1): lo leen el muñeco y la cámara.
func temblor() -> float:
	if not _con or calor > LEVE - 6.0:
		return 0.0
	return clampf((LEVE - 6.0 - calor) / 40.0, 0.0, 1.0) * (1.0 - fuego * 0.6)


func _respirar(delta: float) -> void:
	var camara := get_viewport().get_camera_3d()
	if camara == null:
		return
	var j: Node3D = mundo.jugador
	_espera_vaho -= delta
	if _espera_vaho <= 0.0:
		var corre: bool = j.modo == "correr"
		_espera_vaho = randf_range(1.0, 1.4) if corre else randf_range(2.8, 3.8)
		if grados < 5.0 and mundo.coche_actual == null:
			_soplo_de(j, 1.35 if corre else 1.0, j.velocity * 0.5)
			if corre or nivel() >= 2:
				SonidoVivo.emitir("invierno/aliento", j.global_position + Vector3(0, 1.6, 0), &"Cuerpo", -21.0 if not corre else -17.0, randf_range(0.94, 1.06), 7.0)
	# Los demás, solo si están cerca de la cámara
	for grupo in ["enemigos", "supervivientes", "jugadores_remotos"]:
		for e in get_tree().get_nodes_in_group(grupo):
			if not (e is Node3D) or not e.visible or e.global_position.distance_squared_to(camara.global_position) > 144.0:
				continue
			var id: int = e.get_instance_id()
			var queda: float = _ajenos.get(id, randf() * 3.0) - delta
			if queda <= 0.0:
				queda = randf_range(2.6, 4.4)
				if grados_fuera(e.global_position) < 5.0:
					_soplo_de(e, 0.9, Vector3.ZERO)
			_ajenos[id] = queda
	if _ajenos.size() > 80:
		_ajenos.clear()


## Bocanada desde la boca de alguien (con cabeza articulada si la tiene).
func _soplo_de(quien: Node3D, cuanto: float, lleva: Vector3) -> void:
	var b := boca_de(quien)
	vaho.soplar(b[0], b[1], cuanto, 1.7, Color(0.88, 0.92, 0.97), lleva)


## [posición de la boca, hacia dónde sopla]
func boca_de(quien: Node3D) -> Array:
	if quien == mundo.jugador and mundo.primera_persona:
		var c: Camera3D = mundo.camara
		return [c.global_position - c.global_basis.z * 0.2 - c.global_basis.y * 0.13, -c.global_basis.z]
	var cabeza = quien.get("cabeza")
	if cabeza is Node3D:
		var t: Transform3D = cabeza.global_transform.orthonormalized()
		return [t * Vector3(0, 0.04, -0.15), -t.basis.z]
	return [quien.global_position + Vector3(0, 1.58, 0) - quien.global_basis.z.normalized() * 0.16, -quien.global_basis.z.normalized()]


func _castanetear(delta: float) -> void:
	if nivel() < 2 or fuego > 0.4:
		return
	_espera_dientes -= delta
	if _espera_dientes <= 0.0:
		_espera_dientes = randf_range(7.0, 14.0) if nivel() == 2 else randf_range(3.5, 7.0)
		SonidoVivo.emitir("invierno/dientes", mundo.jugador.global_position + Vector3(0, 1.6, 0), &"Cuerpo", -13.0, randf_range(0.95, 1.05), 6.0)


## La nieve se traga el sonido: el ambiente suena más apagado. Lo lee scripts/audio/ambiente_vivo.gd.
func apagado() -> float:
	if not _con or nevada == null or mundo.jugador == null:
		return 0.0
	var p: Vector3 = mundo.jugador.global_position
	return 0.34 * maxf(nevada.junta, nevada.zona(p)) if mundo.jugador.suelo_y > -1.0 else 0.0


func _tapar_sonido(delta: float) -> void:
	var cuanto := clampf(float(mundo.clima.valor("nieve")) * float(mundo.clima.valor("viento")) * 1.3, 0.0, 1.0)
	if mundo.jugador.suelo_y < -1.0:
		cuanto *= 0.1
	elif mundo.a_cubierto():
		cuanto *= 0.45
	var antes := db_to_linear(_viento_bucle.volume_db)
	var ahora := lerpf(antes, cuanto * 0.6, 1.0 - exp(-0.8 * delta))
	_viento_bucle.volume_db = linear_to_db(maxf(ahora, 0.0001))
	if ahora > 0.003 and not _viento_bucle.playing:
		_viento_bucle.play(randf() * 4.0)
	elif ahora <= 0.003 and _viento_bucle.playing:
		_viento_bucle.stop()


# ---------------------------------------------------------------- HUD

func _registrar_estado() -> void:
	if mundo.hud.get("estados") == null:
		return
	mundo.hud.estados.registrar({"id": "frio", "nombre": "Cold", "color": Color(0.561, 0.69, 0.71), "icono": "copo",
		"nombre_dinamico": func(): return "%s · %d°" % [["Warm enough", "Chilly", "Cold", "Freezing"][nivel()] if fuego < 0.3 or nivel() == 3 else "Warming up", roundi(grados)],
		"efecto": func(): return _texto_estado() + (" · %d° from wet clothes" % -roundi(frio_mojado) if frio_mojado >= 2.0 and Fisica.on("mojado_pesa") else ""),
		"aviso": func(): return "%s %s" % [_texto_estado(), frio_mojado >= 2.0],
		"gravedad": func(): return clampi(nivel(), 1, 4) + (1 if calor < CONGELADO * 0.5 else 0),
		"aro": func(): return calor / 100.0,
		"intensidad": func(): return clampf(1.0 - calor / 100.0, 0.05, 1.0) if _con and calor < LEVE + 8.0 else 0.0})


func _texto_estado() -> String:
	if fuego > 0.3 and nota > A_GUSTO:
		return "stay by the fire a little longer"
	match nivel():
		3: return "losing health · get warm now"
		2: return "shaky aim · slower · find fire or clothes"
	return "you'd be better off with a coat"


func usar_objeto(tipo: String, datos: Dictionary) -> bool:
	return ropero.usar(tipo, datos)


## Partida nueva: algo de ropa de abrigo tirada por la zona y olvidada en las paradas de autobús.
func _ropa_por_el_suelo() -> void:
	var rnd: RandomNumberGenerator = Modulos.azar(mundo.semilla_mapa, "ropa_abrigo")
	var cosas := ["bufanda", "gorro_lana", "mitones", "ushanka", "guantes", "telogreika", "valenki", "pasamontanas"]
	var puestas := 0
	for intento in 400:
		if puestas >= 7:
			break
		var x := rnd.randi_range(1, mundo.tamano_mapa.x - 2)
		var y := rnd.randi_range(1, mundo.tamano_mapa.y - 2)
		if mundo._letra(x, y) in ["_", "="] and not mundo.rejilla.is_point_solid(Vector2i(x, y)):
			_dejar_prenda(cosas[puestas], Vector3(x + 0.5, 0, y + 0.5))
			puestas += 1
	var propaganda: Node = mundo.modulo("propaganda")
	if propaganda == null:
		return
	puestas = 0
	for s in propaganda._sitios:
		if s.tipo == "parada" and puestas < 12 and rnd.randf() < 0.45:
			var lado := Vector3(cos(s.giro), 0, -sin(s.giro)) * rnd.randf_range(-1.0, 1.0)
			_dejar_prenda(cosas[rnd.randi() % cosas.size()], s.pos + Vector3(sin(s.giro), 0, cos(s.giro)) * 0.7 + lado)
			puestas += 1


func _dejar_prenda(tipo: String, p: Vector3) -> void:
	p.y = maxf(p.y, MundoVivo.altura(p))
	mundo._crear_objeto(tipo, p, 1)
