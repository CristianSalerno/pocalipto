extends Node3D
## AMBIENTE POR ZONA (sonido vivo, lote 8): los fondos que suenan "alrededor" (no vienen de un punto) y el eco.
## Cada fondo es un bucle estéreo largo (assets/audio/mundo/ambiente/) y su volumen sale de dónde está Guido,
## la hora y el clima. Al pasar de una zona a otra se mezclan despacio (se mira el bioma en cinco puntos).
##   - viento: con la fuerza y las ráfagas del viento global (MundoVivo)
##   - campo / bosque: de día, según el bioma (llevan pájaros e insectos lejanos: se callan con peligro)
##   - noche: insectos y grillos lejanos de noche (también se callan con peligro)
##   - barrio: rumor de casas vacías, a cualquier hora
##   - lluvia / tormenta: según el clima
##   - interior: el aire quieto de una habitación; lo de fuera se oye apagado
##   - orilla: olitas, solo junto al lago
##   - lluvia_hojas / lluvia_calle / lluvia_chapa: la misma lluvia según dónde cae (selva, barrio, techo del auto)
## La naturaleza "respira" (SO-10): cada fondo suena un rato, a un nivel distinto cada vez, y descansa otro rato casi
## callado. Cada uno lleva su reloj, así nunca se repite la misma mezcla y hay silencios de verdad.
## Eco por lugar: dentro de casa, rebote corto; entre casas del barrio, rebote seco; en el bosque, cola larga y
## suave; en campo abierto, casi nada.

const FONDOS := ["viento", "campo", "bosque", "noche", "barrio", "lluvia", "tormenta", "interior",
		"orilla", "lluvia_hojas", "lluvia_calle", "lluvia_chapa", "lluvia_charcos", "lluvia_agua", "goteo"]
const DE_LLUVIA := ["lluvia_charcos", "lluvia_agua", "goteo"]  # y estos en mundo/lluvia/ (tools/sonidos_lluvia/generar.py)
const DE_ENTORNO := ["orilla", "lluvia_hojas", "lluvia_calle", "lluvia_chapa"]  # estos están en mundo/entorno/
# Los que respiran: [nivel mínimo, nivel máximo] cuando les toca sonar
const RESPIRAN := {"campo": [0.25, 0.55], "bosque": [0.25, 0.55], "noche": [0.3, 0.65], "barrio": [0.5, 1.0], "orilla": [0.6, 1.0]}
# Cuánto de cada fondo pide cada lugar
const POR_LUGAR := {
	"bosque": {"bosque": 1.0},
	"pradera": {"campo": 1.0},
	"campo": {"campo": 1.0},
	"secarral": {"campo": 0.6},
	"lago": {"campo": 0.35, "orilla": 0.8},
	"barrio": {"barrio": 1.0, "campo": 0.25},
}
# Eco: [tamaño, apagado, cantidad, retardo en ms]
const ECOS := {
	"interior": [0.25, 0.55, 0.22, 8.0],
	"barrio": [0.55, 0.35, 0.14, 55.0],
	"bosque": [0.8, 0.75, 0.16, 25.0],
	"pradera": [0.4, 0.8, 0.03, 20.0],
	"campo": [0.4, 0.8, 0.03, 20.0],
	"secarral": [0.45, 0.6, 0.05, 30.0],
	"lago": [0.6, 0.5, 0.08, 40.0],
}

var _fondos := {}  # nombre → AudioStreamPlayer
var _pesos := {}  # nombre → peso actual del lugar (suavizado)
var _dentro := 0.0  # 0 = fuera, 1 = bajo techo (suavizado)
var _eco := [0.4, 0.8, 0.03, 20.0]
var _aire := {}  # los que respiran: nombre → {nivel, meta, espera, suena}
var _en_auto := 0.0  # 1 = dentro de un auto cerrado (suavizado)
var _espera := 0.0
var _lugares_cerca := {}  # lo que se midió la última vez
var _dentro_ahora := false
var _lugar_aqui := "pradera"


func _ready() -> void:
	for nombre in FONDOS:
		var s := SonidoVivo.uno(("lluvia/" if nombre in DE_LLUVIA else "entorno/" if nombre in DE_ENTORNO else "ambiente/") + nombre)
		if s == null:
			continue
		var p := AudioStreamPlayer.new()
		p.stream = SonidoVivo.en_bucle(s)
		p.bus = &"Ambiente"
		p.volume_db = -80.0
		add_child(p)
		_fondos[nombre] = p
		_pesos[nombre] = 0.0
	for n in RESPIRAN:
		_aire[n] = {"nivel": 0.3, "meta": 0.3, "espera": randf_range(2.0, 20.0), "suena": false}


var _junta := 0.0

func _process(delta: float) -> void:
	if Ajustes.con_ahorro("guiones_justos"):  # 10 veces por segundo alcanza
		_junta += delta
		if _junta < 0.1:
			return
		delta = _junta
		_junta = 0.0
	var sv := SonidoVivo
	if sv.mundo == null:
		return
	_espera -= delta
	if _espera <= 0.0:
		_espera = 0.5
		_medir_lugar()
	var k := 1.0 - exp(-delta * 0.6)  # las zonas se mezclan en unos segundos
	_dentro = lerpf(_dentro, 1.0 if _dentro_ahora else 0.0, 1.0 - exp(-delta * 3.0))
	var luz: float = sv.luz()
	var lluvia: float = sv.lluvia()
	var tormenta := smoothstep(0.1, 0.8, float(sv.mundo.clima.valor("rayos"))) if sv.mundo.clima != null else 0.0
	var fuera := 1.0 - _dentro * 0.75
	var calma: float = sv.calma
	var objetivos := {}
	for nombre in FONDOS:
		objetivos[nombre] = 0.0
	for lugar in _lugares_cerca:
		var peso: float = _lugares_cerca[lugar]
		for fondo in POR_LUGAR.get(lugar, {}):
			objetivos[fondo] += POR_LUGAR[lugar][fondo] * peso
	# De día campo y bosque; de noche esos se apagan y suenan los insectos nocturnos
	var noche := 1.0 - smoothstep(0.15, 0.6, luz)
	var naturaleza: float = 1.0 - objetivos["barrio"] * 0.6
	objetivos["noche"] = noche * naturaleza * 0.9
	objetivos["orilla"] *= 1.0 - lluvia * 0.6
	objetivos["campo"] *= (1.0 - noche) * (1.0 - lluvia * 0.7)
	objetivos["bosque"] *= (1.0 - noche) * (1.0 - lluvia * 0.7)
	for n in ["campo", "bosque", "noche"]:
		objetivos[n] *= lerpf(0.15, 1.0, calma) * fuera  # con infectados en alerta, la naturaleza se calla
	var viento: float = MundoVivo.viento_fuerza * (0.5 + MundoVivo.viento_rafaga * 0.8) if MundoVivo.on("viento") else 0.15
	objetivos["viento"] = clampf(viento * 1.4, 0.0, 1.0) * fuera * (1.0 - lluvia * 0.3)
	objetivos["barrio"] *= fuera * 0.45  # rumor grave: muy de fondo (23/12)
	objetivos["lluvia"] = lluvia * (1.0 - tormenta) * lerpf(1.0, 0.6, _dentro)
	objetivos["tormenta"] = lluvia * tormenta * lerpf(1.0, 0.6, _dentro)
	objetivos["interior"] = _dentro * 0.45
	if sv.on("respira"):
		_respirar(delta)
		for n in RESPIRAN:
			objetivos[n] *= _aire[n].nivel
	_lluvia_segun_lugar(objetivos, delta)
	if not sv.on("ambiente"):
		for n in objetivos:
			objetivos[n] = 0.0
	for nombre in _fondos:
		_pesos[nombre] = lerpf(_pesos[nombre], objetivos[nombre], k)
		var p: AudioStreamPlayer = _fondos[nombre]
		p.volume_db = linear_to_db(maxf(_pesos[nombre], 0.0001)) - 4.0
		if _pesos[nombre] > 0.005 and not p.playing:
			p.play(randf() * 10.0)
		elif _pesos[nombre] <= 0.005 and p.playing:
			p.stop()
	sv.poner_tapado_ambiente(maxf(_dentro if sv.on("ambiente") else 0.0, _nieve()))
	_poner_eco(delta)


## La nieve apaga el sonido (módulo "frio").
func _nieve() -> float:
	var m := get_tree().current_scene
	var frio: Node = m.modulo("frio") if m and m.has_method("modulo") else null
	return frio.apagado() if frio else 0.0


## Cada fondo natural suena 25 a 70 s y descansa 30 a 90 s, con entradas y salidas de unos 8 s.
func _respirar(delta: float) -> void:
	for n in _aire:
		var a: Dictionary = _aire[n]
		a.espera -= delta
		if a.espera <= 0.0:
			a.suena = not a.suena
			a.espera = randf_range(25.0, 70.0) if a.suena else randf_range(30.0, 90.0)
			a.meta = randf_range(RESPIRAN[n][0], RESPIRAN[n][1]) if a.suena else randf_range(0.03, 0.1)
		a.nivel = move_toward(a.nivel, a.meta, delta * 0.07)


## Reparte la lluvia entre hojas (bosque), calle (barrio) y campo abierto. En un auto cerrado se oye la chapa y
## casi nada de lo de fuera.
func _lluvia_segun_lugar(objetivos: Dictionary, delta: float) -> void:
	var sv := SonidoVivo
	var coche: Node3D = sv.mundo.get("coche_actual")
	var cerrado: bool = coche != null and not ("datos" in coche and coche.datos is Dictionary and coche.datos.get("abierto", false))
	_en_auto = move_toward(_en_auto, 1.0 if cerrado else 0.0, delta * 1.5)
	if not sv.on("lluvia_lugar"):
		return
	var hojas: float = _lugares_cerca.get("bosque", 0.0)
	var calle: float = _lugares_cerca.get("barrio", 0.0)
	var agua: float = objetivos["lluvia"]
	objetivos["lluvia_hojas"] = agua * hojas
	objetivos["lluvia_calle"] = agua * calle * 0.8
	objetivos["lluvia"] = agua * clampf(1.0 - hojas - calle, 0.0, 1.0)
	var lm: Node = sv.mundo.get_node_or_null("LluviaMundo")  # charcos, lluvia sobre el agua y goteo ("lluvia_mundo")
	if lm:
		var nuevos: Dictionary = lm.fondos(hojas, sv.lluvia())
		for n in nuevos:
			objetivos[n] = nuevos[n] * (1.0 - _dentro * 0.7)
	for n in objetivos:
		objetivos[n] *= 1.0 - _en_auto * 0.65
	objetivos["lluvia_chapa"] = sv.lluvia() * _en_auto


## Qué lugares hay alrededor de Guido (aquí y a 25 m en cuatro direcciones), con su peso.
func _medir_lugar() -> void:
	var sv := SonidoVivo
	var yo: Vector3 = sv.mundo.jugador.global_position
	_dentro_ahora = sv.bajo_techo(yo)
	_lugar_aqui = sv.lugar(yo)
	var cuenta := {}
	var puntos := [Vector3.ZERO, Vector3(25, 0, 0), Vector3(-25, 0, 0), Vector3(0, 0, 25), Vector3(0, 0, -25)]
	for i in puntos.size():
		var lugar: String = sv.lugar(yo + puntos[i]) if i > 0 else _lugar_aqui
		if lugar == "interior":
			lugar = "barrio"
		cuenta[lugar] = cuenta.get(lugar, 0.0) + (2.0 if i == 0 else 1.0) / 6.0
	_lugares_cerca = cuenta


func _poner_eco(delta: float) -> void:
	var sv := SonidoVivo
	var meta: Array = ECOS.get(_lugar_aqui, ECOS["pradera"]) if sv.on("eco") else [0.3, 0.6, 0.0, 10.0]
	var k := 1.0 - exp(-delta * 1.5)
	for i in 4:
		_eco[i] = lerpf(_eco[i], meta[i], k)
	sv.poner_eco(_eco[0], _eco[1], _eco[2], _eco[3])
