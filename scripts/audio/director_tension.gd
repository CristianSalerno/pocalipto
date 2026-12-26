extends Node
## DIRECTOR DE TENSIÓN (sonido vivo, lote 10). Como en una película: mide cuánto PELIGRO hay y mezcla capas de
## sonido de tensión (assets/audio/mundo/tension/, hechas por síntesis):
##   fondo       base grave e inquietante: SOLO con peligro de verdad (23/12: antes sonaba siempre, y ese
##               ronquido grave parecía un infectado al lado aunque no hubiera ninguno)
##   inquietud   notas agudas que tiemblan: algo no va bien (peligro medio, o un susto falso)
##   pulso       golpe grave como un corazón grande (peligro alto: te buscan cerca)
##   persecución tambores y bajo (te están persiguiendo)
## Lo que hace que no canse:
##   - Silencios: cada 1–3 minutos de calma, el fondo se va del todo durante 10–25 s.
##   - Sustos falsos: cada 4–8 minutos de calma (más de noche) la inquietud sube con una "subida", a veces con
##     un ruidito a tu espalda... y no pasa nada.
##   - Alivio: al escapar de una persecución, un acorde suave, las capas se van y la naturaleza vuelve antes.
## Peligro (0 a 1) = infectados persiguiendo cerca, en alerta cerca, el más cercano, la noche y la salud baja.
## Prioridad ("prioridad"): con peligro bajan el ambiente, los bichos, los ruiditos y la música, para que se oiga
## lo importante (los infectados y tu cuerpo).

const CAPAS := ["fondo", "inquietud", "pulso", "persecucion"]
const VOLUMEN_CAPA := {"fondo": -6.0, "inquietud": -4.0, "pulso": -3.0, "persecucion": -2.0}

var peligro := 0.0  # suavizado
var fase := "calma"  # "calma", "silencio", "susto_falso", "peligro", "persecucion", "alivio"
var _capas := {}  # nombre → AudioStreamPlayer
var _vol := {}  # nombre → volumen actual (0..1)
var _suelto: AudioStreamPlayer
var _hasta_silencio := 90.0
var _hasta_susto := 120.0
var _tiempo_fase := 0.0
var _hubo_persecucion := false
var _calma_seguida := 0.0
var _duracion_fase := 0.0
var _de_prueba := false


func _ready() -> void:
	for nombre in CAPAS:
		var p := AudioStreamPlayer.new()
		p.bus = &"Tension"
		p.volume_db = -80.0
		var s := SonidoVivo.uno("tension/" + nombre)
		if s:
			p.stream = SonidoVivo.en_bucle(s)
		add_child(p)
		_capas[nombre] = p
		_vol[nombre] = 0.0
	_suelto = AudioStreamPlayer.new()
	_suelto.bus = &"Tension"
	add_child(_suelto)
	_hasta_silencio = randf_range(60.0, 180.0)
	_hasta_susto = randf_range(240.0, 480.0)


func _process(delta: float) -> void:
	var sv := SonidoVivo
	if sv.mundo == null or get_tree().paused:
		return
	var activo := sv.on("tension")
	var bruto := _medir()
	peligro = move_toward(peligro, bruto, delta * (0.6 if bruto > peligro else 0.08))
	sv.miedo = peligro if activo else -1.0
	_tiempo_fase += delta
	_decidir_fase(delta, activo)
	_mezclar(delta, activo)
	_prioridad()


## Peligro de ahora, sin suavizar.
func _medir() -> float:
	var sv := SonidoVivo
	var cerca: float = 1.0 - smoothstep(6.0, 30.0, sv.distancia_infectado)
	if sv.on("zombis_reales"):
		cerca = 1.0 - smoothstep(5.0, 15.0, sv.distancia_infectado)
	var noche: float = 1.0 - smoothstep(0.2, 0.7, sv.luz())
	var vida: Node = sv.mundo.get("supervivencia")
	var herido: float = 1.0 - smoothstep(20.0, 50.0, vida.salud) if vida else 0.0
	var p: float = maxf(sv.persecucion, sv.alerta_cerca * 0.65)
	p = maxf(p, cerca * 0.35)
	# La noche y las heridas suman miedo solo si hay algún infectado cerca: a solas, silencio
	return clampf(p + (noche * 0.1 + herido * 0.3) * cerca, 0.0, 1.0)


func _cambiar(nueva: String, duracion := 0.0) -> void:
	fase = nueva
	_tiempo_fase = 0.0
	_duracion_fase = duracion


func _decidir_fase(delta: float, activo: bool) -> void:
	var sv := SonidoVivo
	if sv.persecucion > 0.45:
		_hubo_persecucion = true
		if fase != "persecucion":
			_cambiar("persecucion")
		return
	if peligro > 0.35:
		if fase != "peligro" and fase != "persecucion":
			_cambiar("peligro")
		if fase == "persecucion":
			_cambiar("peligro")
		return
	# Sin peligro: ¿veníamos de una persecución? → alivio
	if _hubo_persecucion and peligro < 0.2:
		_hubo_persecucion = false
		_cambiar("alivio", 25.0)
		if activo:
			_soltar("tension/alivio", -6.0)
		sv.calma = maxf(sv.calma, 0.5)  # la naturaleza vuelve antes
		return
	if fase in ["peligro", "persecucion"]:
		_cambiar("calma")
	if fase in ["alivio", "silencio", "susto_falso"] and _tiempo_fase > _duracion_fase:
		_cambiar("calma")
	if fase != "calma":
		return
	_hasta_silencio -= delta
	_hasta_susto -= delta * (2.0 if sv.luz() < 0.3 else 1.0)
	if _hasta_silencio <= 0.0:
		_hasta_silencio = randf_range(60.0, 180.0)
		_cambiar("silencio", randf_range(10.0, 25.0))
	elif _hasta_susto <= 0.0:
		_hasta_susto = randf_range(240.0, 480.0)
		if sv.on("zombis_reales") and not _de_prueba and sv.Reales.cercanos().is_empty():
			return  # sin nadie cerca, ni un susto falso
		_de_prueba = false
		_cambiar("susto_falso", 11.0)
		if activo:
			_soltar("tension/subida", -8.0)
			get_tree().create_timer(4.6).timeout.connect(func():
				if SonidoVivo.on("suspenso") and randf() < 0.6 and SonidoVivo.parte("Suspenso"):
					SonidoVivo.parte("Suspenso").pedir(2.0))


## Para probar (menú F2): un susto falso ya mismo.
func probar_susto() -> void:
	_de_prueba = true
	_hasta_susto = 0.0
	if fase != "calma":
		_cambiar("calma")


func _mezclar(delta: float, activo: bool) -> void:
	var sv := SonidoVivo
	var noche: float = 1.0 - smoothstep(0.2, 0.7, sv.luz())
	var meta := {"fondo": smoothstep(0.08, 0.4, peligro) * (0.4 + noche * 0.15), "inquietud": smoothstep(0.15, 0.5, peligro) * 0.8,
			"pulso": smoothstep(0.35, 0.75, peligro), "persecucion": smoothstep(0.45, 0.85, sv.persecucion)}
	match fase:
		"silencio":
			meta["fondo"] = 0.0
		"susto_falso":  # sube en 5 s y se va en 6
			var t := _tiempo_fase
			meta["inquietud"] = maxf(meta["inquietud"], smoothstep(0.0, 5.0, t) * (1.0 - smoothstep(5.0, 11.0, t)))
		"alivio":
			meta["fondo"] = 0.0
		"persecucion":
			meta["fondo"] = 0.2
	for nombre in CAPAS:
		var objetivo: float = meta[nombre] if activo else 0.0
		# Subir rápido (el peligro llega de golpe) y bajar despacio (el miedo tarda en irse)
		var rapidez := 1.2 if objetivo > _vol[nombre] else 0.25
		if fase == "silencio" and nombre == "fondo":
			rapidez = 0.5
		_vol[nombre] = move_toward(_vol[nombre], objetivo, delta * rapidez)
		var p: AudioStreamPlayer = _capas[nombre]
		p.volume_db = VOLUMEN_CAPA[nombre] + linear_to_db(maxf(_vol[nombre], 0.0001))
		if _vol[nombre] > 0.005 and not p.playing:
			p.play()
		elif _vol[nombre] <= 0.005 and p.playing:
			p.stop()


## Con peligro, baja lo que distrae: ambiente, bichos, ruiditos y música (la de siempre vuelve al pasar).
func _prioridad() -> void:
	var sv := SonidoVivo
	var p := peligro if sv.on("prioridad") else 0.0
	var caza: float = sv.persecucion if sv.on("prioridad") else 0.0
	sv.volumen_bus("Ambiente", 1.0 - 0.55 * p)
	sv.volumen_bus("Bichos", 1.0 - 0.5 * p)
	sv.volumen_bus("Suspenso", 1.0 - 0.8 * caza)
	sv.volumen_bus("Musica", 1.0 - 0.75 * p)


func _soltar(nombre: String, volumen_db: float) -> void:
	var s := SonidoVivo.uno(nombre)
	if s == null:
		return
	_suelto.stream = s
	_suelto.volume_db = volumen_db
	_suelto.play()
