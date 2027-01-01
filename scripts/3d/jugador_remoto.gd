extends CharacterBody3D
## OTRO JUGADOR en una partida online (scripts/red.gd): su personaje tal como lo creó,
## con su nombre encima. No piensa: se mueve hacia donde su dueño dice que está
## (15 veces por segundo) y anda, corre, se agacha o cae según lo que hace.
## En el ordenador del anfitrión, los infectados también le ven, le oyen y van a por él.

const PoseSentado := preload("res://scripts/3d/vehiculos/pose_sentado.gd")
const PoseBici := preload("res://scripts/3d/vehiculos/pose_bici.gd")
const Datos = preload("res://datos/personaje.gd")
const Guido = preload("res://scripts/3d/guido_caricatura.gd")
const LegendarioAjeno = preload("res://scripts/red/legendario_ajeno.gd")
const CelularEnMano = preload("res://scripts/celular/celular_en_mano.gd")

var peer := 0
var nombre := "Player"
var eleccion := {}
# Lo que manda su dueño
var modo := "parado"
var factor_luz := 0.0
var ruido := 0.0
var muerto := false
var vicioso := Vicioso.new()  # sentadilla, cigarrillo y botella
var _vicios := 0  # lo que llega por la red
var mira_celular := false  # está mirando el teléfono (lo ves sacarlo y mirarlo)
var celular_t := 0.0
var _celular_mano: Node3D
var _destino := Vector3.ZERO
var vehiculo: Node3D  # en el que viaja ahora mismo
var asiento := 0
var en_bici := false  # va montado en una bici (scripts/red/red_bicis.gd)
var pose_arma: String:  # cómo cierra la mano derecha según lo que lleva (lo lee personaje_detalle.gd)
	get:
		if armas == null or not armas.ocupada() or en_bici or (vehiculo != null and asiento > 0):
			return ""
		if armas.arma == "pala":
			return "pala_t"
		return "pistola" if armas.arma == "pistola" or Armas.es_fuego(armas.arma) else "pala"
var pose_izq: String:  # cigarrillo o botella
	get:
		if not vicioso.izquierda_libre or en_bici:
			return ""
		return ("vaso" if vicioso.cafe else "botella") if vicioso.saca > 0.15 else ("cigarro" if vicioso.fuma and not vicioso.en_labios else "")
var _en_vehiculo := ""
var _mirando := 0.0
var _rapidez := 0.0
var _agachado := 0.0
var _fase := 0.0
var _alto_cadera := 0.95  # altura de la cadera de pie (cada cuerpo tiene la suya)
var _postura: RefCounted = null  # espalda, cabeza y brazos al andar (scripts/3d/postura_natural.gd)
var _zancada: RefCounted = null  # piernas que pisan sin patinar (scripts/3d/zancada.gd)
var modelo: Node3D
var rig := {}
var linterna: OmniLight3D
var etiqueta: Label3D
var armas: RefCounted  # lo que lleva en la mano (scripts/red/armas_ajenas.gd)
var legendario: Node  # exoesqueleto, cohete o Laika-2 (se crea la primera vez que lleva algo)
var _alto := 0.0  # lo que su muñeco se separa del suelo (al saltar una valla)
var _tapado := false  # está en un piso, un ático o una azotea que la cámara de arriba no dibuja
var _celular_izq: Node3D
var celular_lado := "Der"  # con un arma en la derecha, el celular va en la izquierda


func _ready() -> void:
	add_to_group("jugadores_remotos")
	collision_layer = 0  # no choca con nada (su dueño ya se encarga)
	collision_mask = 0
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3
	capsula.height = 1.7
	forma.shape = capsula
	forma.position.y = 0.85
	add_child(forma)
	vestir(eleccion)
	etiqueta = Label3D.new()
	etiqueta.text = nombre
	etiqueta.position.y = 2.45
	etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiqueta.font_size = 42
	etiqueta.outline_size = 12
	etiqueta.pixel_size = 0.004
	etiqueta.modulate = Color(0.6, 0.9, 1.0)
	etiqueta.no_depth_test = true
	add_child(etiqueta)
	linterna = OmniLight3D.new()
	linterna.position = Vector3(0, 1.9, 0)
	linterna.omni_range = 7.0
	linterna.light_color = Color(1.0, 0.82, 0.55)
	linterna.light_energy = 2.5
	linterna.visible = false
	add_child(linterna)


## Su muñeco, con la ropa que lleva (se rehace si se cambia: scripts/red.gd _ropa).
func vestir(ropa: Dictionary) -> void:
	eleccion = ropa
	var donde := Transform3D.IDENTITY
	if modelo:
		donde = modelo.transform
		modelo.queue_free()
	modelo = Node3D.new()
	add_child(modelo)
	modelo.transform = donde
	modelo.visible = not _tapado
	rig = Personajes.jugador(modelo, eleccion, 2)
	_zancada = null  # las piernas de antes ya no existen: se miden otra vez
	_alto_cadera = rig.get("altura_cadera", 0.95)
	_celular_mano = CelularEnMano.crear(rig["mano_der"], 2) if rig.has("mano_der") else null
	if not rig.has("mano_izq") and rig.has("mano_der"):   # el espejo del enganche derecho (como en jugador_3d.gd)
		var espejo := Node3D.new()
		espejo.position = rig["mano_der"].position * Vector3(-1, 1, 1)
		espejo.rotation = rig["mano_der"].rotation
		rig["codo_izq"].add_child(espejo)
		rig["mano_izq"] = espejo
	_celular_izq = CelularEnMano.crear(rig["mano_izq"], 2, "Izq") if rig.has("mano_izq") else null
	armas = preload("res://scripts/red/armas_ajenas.gd").new(self)


## Lo dice scripts/modulos/casas.gd: no se le ve a través del techo. en_otra_casa: bajo un techo que no es el tuyo.
## El nombre no desaparece (sirve para encontrarse), pero queda tenue.
func tapar(si: bool, en_otra_casa: bool) -> void:
	_tapado = si
	modelo.visible = not si
	etiqueta.modulate.a = 0.35 if si or en_otra_casa else 1.0
	etiqueta.outline_modulate.a = etiqueta.modulate.a


func colocar_ya() -> void:
	_destino = global_position


## Datos que llegan por la red: [posición, mirando, modo, rapidez, luz, ruido, muerto, linterna, alto, celular,
## vehículo, asiento, vicios, arma, apuntando, por dónde va la recarga (0 = no recarga),
## qué recarga con estilo (0 = la normal; ver datos/armas_estilo.gd),
## lo legendario que lleva puesto y su Laika-2 (scripts/red/legendario_ajeno.gd)]
func recibir(d: Array) -> void:
	_en_vehiculo = d[10] if d.size() > 11 else ""
	asiento = d[11] if d.size() > 11 else 0
	_destino = d[0]
	_mirando = d[1]
	modo = d[2]
	_rapidez = d[3]
	factor_luz = d[4]
	ruido = d[5]
	var estaba := muerto
	muerto = d[6]
	linterna.visible = d[7]
	_alto = clampf(float(d[8]), 0.0, 3.0) if d.size() > 8 else 0.0
	mira_celular = d.size() > 9 and bool(d[9])
	_vicios = int(d[12]) if d.size() > 12 else 0
	armas.poner(d[13] if d.size() > 13 and d[13] is String else "")
	armas.apuntando = d.size() > 14 and d[14] is bool and d[14]
	armas.recarga = clampf(d[15], 0.0, 1.0) if d.size() > 15 and d[15] is float and is_finite(d[15]) else 0.0
	armas.estilo = d[16] if d.size() > 16 and d[16] is int else 0   # si el número no existe, sale la normal
	var leg: Array = LegendarioAjeno.leer(d[17], d[18]) if d.size() > 18 else [0, []]
	if legendario == null and (leg[0] > 0 or not leg[1].is_empty()):
		legendario = LegendarioAjeno.new()
		add_child(legendario)
	if legendario != null:
		legendario.poner(leg)
	if muerto and not estaba:
		if vehiculo or en_bici or _alto > 0.1 or not GestosAccion.morir(self, modelo, rig, false):
			var t := create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			t.tween_property(modelo, "rotation:x", PI / 2.0, 0.8)
			t.parallel().tween_property(modelo, "position:y", 0.25, 0.8)
		etiqueta.text = nombre + " (down)"
	elif estaba and not muerto:
		modelo.rotation.x = 0.0
		modelo.position.y = 0.0
		etiqueta.text = nombre


## Lo usan los infectados (como con el jugador de verdad).
func nivel_ruido() -> float:
	return ruido


## Sentado en un vehículo: va pegado a su asiento y con las manos donde toca.
func _viajar(delta: float) -> bool:
	var montada: Node3D = Red.extra.bicis.de(peer) if not muerto else null
	if montada:
		en_bici = true
		global_position = montada.global_position
		_destino = global_position
		PoseBici.montar(modelo, rig, montada, delta)
		return true
	if en_bici:
		en_bici = false
		PoseBici.soltar(modelo, rig, _mirando)
	var coche: Node3D = Red.mundo.vehiculo_llamado(_en_vehiculo) if _en_vehiculo != "" and Red.mundo else null
	if coche == null or asiento <= 0 or muerto:
		if vehiculo:
			vehiculo = null
			PoseSentado.soltar(modelo, rig)
			modelo.position = Vector3.ZERO
			modelo.rotation = Vector3(0, _mirando, 0)
		return false
	vehiculo = coche
	global_position = coche.to_global(coche.sitio(asiento).origin)
	_destino = global_position
	PoseSentado.sentar(modelo, rig, coche, coche.transform_camara(), asiento, delta, wrapf(_mirando - coche.rotation.y, -PI, PI))
	return true


func _physics_process(delta: float) -> void:
	if _viajar(delta):
		if _postura:
			_postura.soltar(rig)
		GestosAccion.cortar(rig)
		return
	# Se acerca suavemente a donde está de verdad (si está muy lejos, salta)
	if global_position.distance_to(_destino) > 6.0:
		global_position = _destino
	else:
		global_position = global_position.lerp(_destino, 1.0 - exp(-14.0 * delta))
	modelo.rotation.y = lerp_angle(modelo.rotation.y, _mirando, 1.0 - exp(-14.0 * delta))
	if muerto:
		return
	modelo.position.y = lerpf(modelo.position.y, _alto, 1.0 - exp(-18.0 * delta))
	GestosAccion.antes(rig)
	_animar(delta)
	GestosAccion.remoto(self, rig, delta)
	var alumbra: bool = linterna.visible and not mira_celular   # su luz es la del celular: lo lleva alumbrando
	var lado := "Izq" if armas.ocupada() and alumbra else "Der"
	if lado != celular_lado and celular_t <= 0.0:
		celular_lado = lado
	celular_t = CelularEnMano.avanzar(celular_t, (mira_celular or alumbra) and lado == celular_lado, delta)
	var guardado := celular_t <= CelularEnMano.BOLSILLO
	armas.posar(delta, guardado or celular_lado == "Izq", guardado)
	CelularEnMano.posar(rig, celular_t, _celular_izq if celular_lado == "Izq" else _celular_mano, 1.0 if alumbra else 0.0,
			0.0, 0.0, celular_lado)
	# (mismas reglas que las propias: dos manos y nada más)
	var montado := en_bici or vehiculo != null
	vicioso.derecha_libre = celular_t <= 0.0 and not armas.ocupada() and not montado and modo != "trepar"
	vicioso.izquierda_libre = not (montado or modo == "trepar" or preload("res://datos/armas.gd").dos_manos(armas.arma) \
			or (celular_t > 0.0 and celular_lado == "Izq"))
	vicioso.en_labios = modo in ["correr", "rodar"] or not vicioso.izquierda_libre
	preload("res://scripts/modulos/vicios.gd").de_red(vicioso, _vicios, delta)
	vicioso.posar(rig, delta)


## Andar, correr y agacharse (igual que los supervivientes).
func _animar(delta: float) -> void:
	if modo == "trepar":  # agarrado a una escalera: brazos y piernas se alternan con la altura
		_trepar()
		return
	var corre := _rapidez > 5.0 or modo == "correr"
	_fase += delta * _rapidez * (1.9 if corre else 2.6)
	var paso := clampf(_rapidez / 3.0, 0.0, 1.0) * (1.3 if corre else 1.0)
	var vaiven := sin(_fase) * 0.55 * paso
	_agachado = move_toward(_agachado, 1.0 if modo == "agachado" else 0.0, delta * 4.0)
	if Fisica.on("pasos"):
		# Piernas que pisan de verdad (como Guido, ver scripts/3d/zancada.gd)
		if _zancada == null:
			_zancada = load("res://scripts/3d/zancada.gd").new()
			_zancada.medir(rig)
			_postura = load("res://scripts/3d/postura_natural.gd").new()
			_postura.estilo(nombre)
		var forma: String = modo if modo in ["andar", "correr", "agachado"] else "parado"
		var normal := 5.0 if forma == "correr" else (1.0 if forma == "agachado" else 2.5)
		vaiven = _zancada.animar(delta, _rapidez * delta, _rapidez, _rapidez / normal, forma, modelo) * 0.55 * minf(paso, 1.0)
	else:
		rig["muslo_izq"].rotation.x = vaiven + _agachado * 1.1
		rig["muslo_der"].rotation.x = -vaiven + _agachado * 1.1
		rig["rodilla_izq"].rotation.x = -maxf(0.0, -sin(_fase)) * 0.8 * paso - _agachado * 1.7
		rig["rodilla_der"].rotation.x = -maxf(0.0, sin(_fase)) * 0.8 * paso - _agachado * 1.7
		rig["cadera"].position.y = _alto_cadera * (1.0 - _agachado * 0.337) + absf(cos(_fase)) * 0.03 * paso
	if _postura and Fisica.on("pasos") and Fisica.on("andar_natural"):
		_postura.calcular(_zancada, delta, _zancada.amplitud * minf(paso * 1.2, 1.0), corre, 0.0, _agachado)
		_postura.poner(rig)
		return
	if _postura:
		_postura.quitar(rig)
	rig["tronco"].rotation.x = (-0.18 if corre else 0.0) - _agachado * 0.35
	rig["hombro_izq"].rotation.x = -vaiven * 0.8
	rig["hombro_der"].rotation.x = vaiven * 0.8
	rig["codo_izq"].rotation.x = 0.25 + (0.6 if corre else 0.15) * paso
	rig["codo_der"].rotation.x = 0.25 + (0.6 if corre else 0.15) * paso


func _trepar() -> void:
	var s := sin(global_position.y / 0.6 * PI)
	rig["tronco"].rotation.x = -0.1
	for l in [["izq", s], ["der", -s]]:
		rig["hombro_" + l[0]].rotation.x = 2.35 + l[1] * 0.4
		rig["codo_" + l[0]].rotation.x = 0.65 - l[1] * 0.35
		rig["muslo_" + l[0]].rotation.x = 0.85 - l[1] * 0.45
		rig["rodilla_" + l[0]].rotation.x = -1.15 + l[1] * 0.5
