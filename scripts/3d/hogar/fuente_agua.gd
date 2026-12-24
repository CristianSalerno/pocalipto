extends Node3D
## UNA FUENTE DE AGUA, sea lo que sea: pileta, lavabo, ducha, bañera, cisterna del inodoro, bomba o piscina.
## Sabe cuánta agua tiene dentro (se ve subir y bajar), cómo es (limpia, dudosa, radiactiva) y si hay presión.
## Cuelga del mueble al que pertenece; lo que hay que recordar vive en agua_casa.gd (datos), no aquí, porque los
## muebles se borran al alejarte.

# litros: lo que cabe. caudal: litros por segundo con el grifo abierto. nivel: [altura, medio ancho, medio largo, z]
const TIPOS := {
	"mesada_pileta": {"nombre": "sink", "litros": 14.0, "caudal": 2.2, "x": -0.24, "nivel": [[0.683, 0.175, 0.165, 0.0], [0.805, 0.182, 0.172, 0.0]], "e": 9.0},
	"mesada_pileta_celeste": {"nombre": "sink", "litros": 14.0, "caudal": 2.2, "x": -0.29, "nivel": [[0.683, 0.175, 0.165, 0.0], [0.805, 0.182, 0.172, 0.0]], "e": 9.0},
	"lavabo_pie": {"nombre": "basin", "litros": 7.0, "caudal": 1.6, "nivel": [[0.735, 0.115, 0.085, 0.02], [0.8, 0.205, 0.138, 0.02], [0.822, 0.235, 0.165, 0.01]], "e": 3.2},
	"lavabo_pared": {"nombre": "basin", "litros": 5.0, "caudal": 1.6, "nivel": [[0.685, 0.095, 0.065, 0.0], [0.74, 0.168, 0.115, 0.0], [0.757, 0.198, 0.142, 0.0]], "e": 2.6},
	"banera_patas": {"nombre": "bathtub", "litros": 120.0, "caudal": 11.0, "nivel": [[0.195, 0.16, 0.5, 0.0], [0.22, 0.23, 0.6, 0.0], [0.4, 0.3, 0.7, 0.0], [0.52, 0.318, 0.735, 0.0]], "e": 2.8},
	"ducha": {"nombre": "shower", "litros": 0.0, "caudal": 3.0},
	"bomba_agua": {"nombre": "pump", "litros": 9.0, "caudal": 3.0, "nivel": [[0.07, 0.108, 0.108, 0.3], [0.25, 0.13, 0.13, 0.3]], "e": 2.0, "pozo": true},
	"inodoro_cadena": {"nombre": "cistern", "litros": 6.0, "caudal": 1.2, "cisterna": true},
	"inodoro_mochila": {"nombre": "cistern", "litros": 6.0, "caudal": 1.2, "cisterna": true},
	"piscina": {"nombre": "pool", "litros": 9000.0, "caudal": 0.0},
}

var agua: Node  # agua_casa.gd
var mueble: Node3D  # el mueble, o la piscina
var tipo := ""
var clave := ""
var casa := ""  # las cañerías de las que tira ("" = no tiene: la bomba y la piscina)
var t := {}
var _dibujo: MeshInstance3D
var _bucle: AudioStreamPlayer3D
var _chorro: CPUParticles3D
var _visto := -1.0
var _agita := 0.0


func dato() -> Dictionary:
	return agua.datos[clave]


func litros() -> float:
	return dato()["l"]


func parte() -> float:
	return clampf(litros() / t["litros"], 0.0, 1.0) if t["litros"] > 0.0 else 0.0


## La calidad de lo que saldría ahora mismo: lo que hay dentro, o lo que traen las cañerías.
func calidad() -> String:
	return dato()["q"] if t["litros"] > 0.0 and litros() >= 0.3 and not hay_presion() else de_la_red()


func de_la_red() -> String:
	return agua.casas[casa]["q"] if casa != "" else String(dato()["red"])


func hay_presion() -> bool:
	if tipo == "piscina":
		return false
	return t.has("pozo") or (casa != "" and agua.casas[casa]["l"] > 0.05)


func hay_agua() -> bool:
	return hay_presion() or litros() >= 0.3


func abierta() -> bool:
	return dato().get("abierta", false)


func vaciandose() -> bool:
	return dato().get("tapon", false)


## Punto (mundo) donde se meten las manos.
func boca() -> Vector3:
	if tipo == "piscina":
		return mueble.boca()
	if t.has("cisterna"):
		return mueble.to_global(Vector3(0, 0.95, 0.05))
	var c: Vector3 = mueble.CHORRO.get(tipo, Vector3(0, 0.9, 0))
	if tipo == "ducha":
		return mueble.to_global(Vector3(0, 1.25, 0.3))
	return mueble.to_global(Vector3(c.x, minf(c.y - 0.08, 0.92), c.z + 0.02))


func _ready() -> void:
	set_process(false)
	mirar()


## Cambió algo (o acaba de aparecer): se pone todo como dice el dato.
func mirar() -> void:
	if tipo == "piscina":
		mueble.nivel_cambiado()
		return
	_grifo(abierta())
	set_process(true)


func _grifo(si: bool) -> void:
	if si:
		if _bucle == null:
			_bucle = SonidoVivo.crear_emisor(self, &"Suspenso", 14.0)
			_bucle.stream = SonidoVivo.en_bucle(load("res://assets/audio/mundo/hogar/llenar.ogg"))
			_bucle.volume_db = -5.0
		if not _bucle.playing:
			_bucle.play()
		if _chorro == null and not t.has("cisterna"):
			_chorro = mueble.chorro()
	else:
		if _bucle:
			_bucle.stop()
		if _chorro:
			var c := _chorro
			_chorro = null
			c.emitting = false
			get_tree().create_timer(1.0).timeout.connect(func(): if is_instance_valid(c): c.queue_free())


func _process(delta: float) -> void:
	var f := parte()
	_visto = f if _visto < 0.0 else lerpf(_visto, f, 1.0 - exp(-7.0 * delta))
	var meta := 1.0 if abierta() else (0.35 if vaciandose() else 0.0)
	_agita = lerpf(_agita, meta, 1.0 - exp(-3.0 * delta))
	if t.has("nivel"):
		_dibujar()
	if meta == 0.0 and _agita < 0.01 and absf(_visto - f) < 0.002:
		_visto = f
		set_process(false)


## Un golpe de manos o de balde: se revuelve un momento.
func agitar(cuanto := 1.0) -> void:
	_agita = maxf(_agita, cuanto)
	set_process(true)


func _dibujar() -> void:
	if _visto * t["litros"] < 0.12:
		if _dibujo:
			_dibujo.visible = false
		return
	if _dibujo == null:
		_dibujo = MeshInstance3D.new()
		_dibujo.mesh = agua.disco(t["e"])
		_dibujo.visibility_range_end = 24.0
		_dibujo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_dibujo)
	_dibujo.visible = true
	var n: Array = t["nivel"]
	var y := lerpf(n[0][0], n[-1][0], pow(_visto, 0.8))
	var a: Array = n[0]
	var b: Array = n[-1]
	for i in n.size() - 1:
		if y >= n[i][0]:
			a = n[i]
			b = n[i + 1]
	var k := clampf((y - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	_dibujo.position = Vector3(t.get("x", 0.0), y, lerpf(a[3], b[3], k))
	_dibujo.scale = Vector3(lerpf(a[1], b[1], k), 1.0, lerpf(a[2], b[2], k))
	_dibujo.material_override = agua.material(dato()["q"])
	_dibujo.set_instance_shader_parameter("agita", _agita)
	_dibujo.set_instance_shader_parameter("remolino", 1.0 if vaciandose() else 0.0)
	var c: Vector3 = mueble.CHORRO.get(tipo, Vector3.ZERO)
	_dibujo.set_instance_shader_parameter("chorro", Vector2(c.x - _dibujo.position.x, c.z - _dibujo.position.z))
