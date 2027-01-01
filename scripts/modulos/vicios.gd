extends Node3D
## VICIOS (MS-08, interruptor "vicios" en F2/F9). Para adultos y en broma: todo ayuda un rato y se paga después.
##   4  FUMAR: enciende un Trud y cada pocos segundos da una calada solo. Calma el miedo y el pulso; la brasa y el
##      humo te delatan, y la salud baja un poco. Otra vez 4: lo tira.
##   5  VODKA PUEBLO: un trago. Quita frío y miedo; estropea la puntería y el rumbo. En exceso, vómito y desmayo.
##      Mantener 5 (o tener solo la vacía): tira la botella vacía, que revienta y distrae.
##   6  LA SENTADILLA DE BARRIO: recupera el aliento antes, sin ruido y con menos bulto. Los compañeros se suman.
## La postura es de scripts/3d/vicios/vicioso.gd; la primera persona, de scripts/3d/vicios/vicios_fp.gd.

const Modulos = preload("res://scripts/modulos/modulos.gd")
const Objetos = preload("res://datos/objetos.gd")
const FP = preload("res://scripts/3d/vicios/vicios_fp.gd")
const Botella = preload("res://scripts/3d/vicios/botella_volando.gd")

const DURA_CIGARRO := 62.0
const EMPIEZA_CON := 8  # cigarrillos en el bolsillo al empezar partida
const COOL_ENCENDER := 2
const COOL_CALADA := 1
const COOL_TERMINAR := 3  # fumárselo entero
const RANGOS_COOL := [[0, "Uncool"], [10, "Almost cool"], [30, "Cool"], [75, "Bus stop legend"], [150, "Smooth operative"], [300, "People's icon"]]
const T_TRAGO := 2.9
const T_CAFE := 6.0
const SORBOS := [1.25, 2.6, 3.95]  # cuándo empieza cada sorbo de café
## El desayuno (DE-01): lo que en datos/ lleva "categorias": ["desayuno"]. Todo junto a la mañana da un premio al día.
const DESAYUNO := "desayuno"
const MANANA := [300.0, 660.0]  # de 5:00 a 11:00
const DURA_DESAYUNO := 240.0
const FRASES_DESAYUNO := ["Tobacco, vodka, coffee: a balanced breakfast. The food pyramid was a hoax.",
	"Breakfast quota fulfilled before 11:00. Your liver receives a medal, posthumously.",
	"The three food groups, comrade: smoke, burn and regret."]
const TRAGOS := 5  # los que tiene una botella
const POR_TRAGO := 0.17
const SE_PASA := 0.0042  # borrachera que se va por segundo
const VOMITA := 1.0
const CAE := 1.25
const OYEN := 15.0
const VIDRIOS_MAX := 14
const CERCA := 3.6  # compañeros que se agachan contigo

var mundo: Node3D
var yo := Vicioso.new()

var ebrio := 0.0  # 0 sereno · 1 fatal (se guarda)
var tragos := 0  # los que quedan en la botella abierta (se guarda)
var cigarro := 0.0  # segundos que le quedan (se guarda)
var calma := 0.0  # 0..1, lo que tranquiliza el tabaco
var companeros := 0
var _fumados := 0
var _t_encender := -1.0
var _t_calada := -1.0
var _t_trago := -1.0
var _t_cafe := -1.0
var _datos_cafe := {}
var _vapor: VaporCafe
var _tomado := {}  # lo que ya desayunaste hoy: tipo → true (se guarda)
var _dia_tomado := -1
var _dia_premio := -1  # último día con el desayuno completo (se guarda)
var desayunado := 0.0  # segundos que quedan del premio (se guarda)
var _espera_calada := 0.0
var _espera_hipo := 20.0
var _espera_tos := -1.0
var _espera_eructo := -1.0
var _t_vomito := -1.0
var _t_caida := -1.0
var _avisado := {}
var _hechos := {}  # lo que ya sonó en esta animación
var _pulsada := -1.0
var _fp: Node3D
var _humo: Vaho
var _humazo: HumoCigarro  # el del cigarrillo; _humo es para tos, eructos y vómito
var coolness := 0  # la que da fumar (se guarda)
var _t_cool := 0.0  # segundos que sigue en pantalla después de ganar
var _velo: ColorRect
var _vidrios: Array[Node3D] = []
var _gente := {}  # superviviente → {"t": espera, "fuma": bool}
var _espera_gente := 0.0
var _hipo := 0.0  # sacudida de la cámara
var _reloj := 0.0
var _apagado := false
var _charco: MeshInstance3D


func empezar(_nueva: bool) -> void:
	yo.es_jugador = true
	yo.capa = mundo.jugador.CAPA_PERSONAJE
	mundo.jugador.vicioso = yo
	_humo = Vaho.new()
	_humo.name = "Humo"
	add_child(_humo)
	_humazo = HumoCigarro.new()
	_humazo.name = "HumoCigarro"
	add_child(_humazo)
	_vapor = VaporCafe.new()
	_vapor.solo = false
	_vapor.local_coords = true  # el de la mano sigue al vaso (si no, al subirlo quedan nubes en el pecho)
	add_child(_vapor)
	var capa := CanvasLayer.new()
	capa.layer = 40
	add_child(capa)
	_velo = ColorRect.new()
	_velo.color = Color(0, 0, 0, 0)
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_velo)
	_registrar_estados()
	Fisica.cambiada.connect(func(clave, valor):
		if clave == "vicios" and not valor:
			_apagar())
	_crear_fp.call_deferred()
	if _nueva and Fisica.on("vicios"):
		mundo.mochila.anadir("cigarrillos", EMPIEZA_CON)
	if _nueva and (not Red.activa() or Red.es_anfitrion()):
		_por_el_suelo.call_deferred()


func _crear_fp() -> void:
	if mundo.get("brazos_fp") == null:
		return
	_fp = FP.new()
	_fp.name = "ViciosFP"
	mundo.brazos_fp.add_child(_fp)
	_fp.montar(mundo.CAPA_BRAZOS_FP, Personajes.aspecto_fp(Ajustes.personaje))


## La llama el ropero al cambiar de ropa.
func vestir(aspecto: Dictionary) -> void:
	if _fp:
		_fp.vestir(aspecto)


# ---------------------------------------------------------------- objetos por el mundo

func _por_el_suelo() -> void:
	var rnd: RandomNumberGenerator = Modulos.azar(mundo.semilla_mapa, "vicios")
	var puestas := 0
	for intento in 400:
		if puestas >= 9:
			break
		var x := rnd.randi_range(1, mundo.tamano_mapa.x - 2)
		var y := rnd.randi_range(1, mundo.tamano_mapa.y - 2)
		if mundo._letra(x, y) in ["_", "="] and not mundo.rejilla.is_point_solid(Vector2i(x, y)):
			_dejar(["cigarrillos", "botella_vacia", "vodka"][puestas % 3], Vector3(x + rnd.randf(), 0, y + rnd.randf()), rnd.randi_range(2, 7) if puestas % 3 == 0 else 1)
			puestas += 1
	var propaganda: Node = mundo.modulo("propaganda")
	if propaganda == null:
		return
	puestas = 0
	for s in propaganda._sitios:
		if s.tipo == "parada" and puestas < 14 and rnd.randf() < 0.6:
			var p: Vector3 = s.pos + Vector3(sin(s.giro), 0, cos(s.giro)) * 1.1 + Vector3(cos(s.giro), 0, -sin(s.giro)) * rnd.randf_range(-0.8, 0.8)
			var que: String = ["cigarrillos", "botella_vacia", "botella_vacia", "vodka"][rnd.randi() % 4]
			_dejar(que, p, rnd.randi_range(1, 5) if que == "cigarrillos" else 1)
			puestas += 1


func _dejar(tipo: String, p: Vector3, n: int) -> void:
	p.y = maxf(p.y, MundoVivo.altura(p))
	mundo._crear_objeto(tipo, p, n)


func _nombre(tipo: String) -> String:
	return Objetos.OBJETOS[tipo]["nombre"]


func usar_objeto(tipo: String, datos: Dictionary) -> bool:
	if not Fisica.on("vicios"):
		if tipo == "cafe":  # sin gesto, como la comida de siempre
			return mundo.modulo("tiendas").cuerpo.usar(tipo, datos)
		mundo.mostrar_mensaje("Vices are switched off (F2).", 2.0)
		return false
	match tipo:
		"cigarrillos":
			return _encender()
		"vodka":
			if not _puede() or _t_cafe >= 0.0 or tragos > 0:
				if tragos > 0:
					_beber()
				return false
			tragos = TRAGOS
			_empezar_trago()
			return true
		"cafe":
			return _tomar_cafe(datos)
		"botella_vacia":
			if not _puede():
				return false
			_lanzar()
			return true
	return false


func pistas() -> Array:
	if yo.cuclillas and companeros > 0 and cigarro <= 0.0 and mundo.mochila.cantidad(_nombre("cigarrillos")) > 0:
		return [{"accion": "fumar", "texto": "Smoke", "detalle": "the committee is in session", "aprender": "fumar"}]
	if _es_de_manana() and _dia_premio != mundo.reloj.dia and _dia_tomado == mundo.reloj.dia and not _tomado.is_empty() and _t_cafe < 0.0 and _t_trago < 0.0:
		var falta := []
		for tipo in _del_desayuno():
			if not _tomado.has(tipo):
				if mundo.mochila.cantidad(_nombre(tipo)) <= 0 and not (tipo == "vodka" and tragos > 0):
					return []
				falta.append({"cigarrillos": "a smoke", "vodka": "vodka", "cafe": "coffee"}.get(tipo, _nombre(tipo)))
		if not falta.is_empty():
			return [{"accion": "inventario", "texto": "Breakfast", "detalle": "still missing: " + " and ".join(falta), "aprender": "desayuno"}]
	return []


func guardar() -> Dictionary:
	return {"ebrio": ebrio, "tragos": tragos, "cigarro": cigarro, "fumados": _fumados, "coolness": coolness,
		"desayuno": {"tomado": _tomado.keys(), "dia": _dia_tomado, "premio": _dia_premio, "queda": desayunado}}


func cargar(d: Dictionary) -> void:
	ebrio = d.get("ebrio", 0.0)
	tragos = int(d.get("tragos", 0))
	cigarro = d.get("cigarro", 0.0)
	_fumados = int(d.get("fumados", 0))
	coolness = int(d.get("coolness", 0))
	_espera_calada = 3.0
	var m: Dictionary = d.get("desayuno", {})
	_tomado.clear()
	for tipo in m.get("tomado", []):
		_tomado[tipo] = true
	_dia_tomado = int(m.get("dia", -1))
	_dia_premio = int(m.get("premio", -1))
	desayunado = m.get("queda", 0.0)


# ---------------------------------------------------------------- acciones

func _puede() -> bool:
	return _t_caida < 0.0 and _t_vomito < 0.0 and not (mundo.coche_actual or mundo.bici_actual or mundo.jugador.vehiculo or mundo.supervivencia.esta_muerto
		or mundo.movil.abierto or mundo.construccion.activo or mundo.subir_bajar.ocupado or get_tree().paused)


func _encender() -> bool:
	if not _puede() or cigarro > 0.0 or _t_encender >= 0.0 or _t_trago >= 0.0 or _t_cafe >= 0.0:
		return false
	_t_encender = 0.0
	_hechos.clear()
	cigarro = DURA_CIGARRO
	yo.fuma = true
	yo.brasa = 0.0
	yo.quemado = 0.0
	return true


func _tirar_colilla() -> void:
	var j: Node3D = mundo.jugador
	SonidoVivo.emitir("vicios/colilla", j.global_position + Vector3(0, 0.2, 0), &"Pasos", -10.0, 1.0, 5.0)
	cigarro = 0.0
	_t_calada = -1.0
	_t_encender = -1.0
	yo.fuma = false
	yo.calada = 0.0
	yo.enciende = 0.0
	yo.llama = false
	yo.brasa = 0.0


func _beber() -> void:
	if not _puede() or _t_trago >= 0.0 or _t_encender >= 0.0 or _t_cafe >= 0.0:
		return
	if not yo.izquierda_libre:
		mundo.mostrar_mensaje("Both hands are busy. Priorities, comrade.", 2.0)
		return
	if tragos <= 0:
		if mundo.mochila.quitar(_nombre("vodka"), 1) <= 0:
			if mundo.mochila.quitar(_nombre("botella_vacia"), 1) > 0:
				_lanzar()
			else:
				mundo.mostrar_mensaje("No vodka. The five-year plan has failed.", 2.5)
			return
		tragos = TRAGOS
	_empezar_trago()


func _tomar_cafe(datos: Dictionary) -> bool:
	if not _puede() or _t_cafe >= 0.0 or _t_trago >= 0.0 or _t_encender >= 0.0 or not mundo.modulo("tiendas").cuerpo._gesto.is_empty():
		return false
	if not yo.izquierda_libre:
		mundo.mostrar_mensaje("Both hands are busy. The coffee can wait. It has waited since 1974.", 2.5)
		return false
	_datos_cafe = datos
	_t_cafe = 0.0
	_t_calada = -1.0
	_soltar_gesto()
	yo.cafe = true
	yo.nivel = 1.0
	_hechos.clear()
	mundo.ventana_inventario.mostrar_nota("Drink: " + datos["nombre"])
	return true


func _empezar_trago() -> void:
	yo.cafe = false
	_t_trago = 0.0
	_t_calada = -1.0
	_soltar_gesto()
	_hechos.clear()


func _tirar_vacia() -> void:
	if not _puede() or _t_trago >= 0.0 or _t_cafe >= 0.0:
		return
	if mundo.mochila.quitar(_nombre("botella_vacia"), 1) > 0:
		_lanzar()
	else:
		mundo.mostrar_mensaje("No empty bottle. That can be arranged.", 2.0)


func _lanzar() -> void:
	var j: Node3D = mundo.jugador
	var frente := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	var b := Botella.new()
	b.rota.connect(_rompio)
	add_child(b)
	b.global_position = j.global_position + Vector3(0, 1.45, 0) + frente * 0.55
	var sube := 3.4 + (clampf(mundo.mirada_vertical, -0.6, 0.8) * 7.0 if mundo.primera_persona else 0.0)
	b.velocidad = frente.rotated(Vector3.UP, randf_range(-1, 1) * 0.35 * ebrio) * 8.5 + Vector3(0, sube, 0)
	SonidoVivo.emitir("invierno/ropa", b.global_position, &"Cuerpo", -8.0, 1.15, 8.0)


func _rompio(donde: Vector3) -> void:
	for v in get_children():
		if v.has_meta("vidrios") and not v in _vidrios:
			_vidrios.append(v)
	while _vidrios.size() > VIDRIOS_MAX:
		_vidrios.pop_front().queue_free()
	_que_oigan(donde, OYEN)


## Los infectados que lo oyen van a mirar (los que ya persiguen a alguien no se distraen).
func _que_oigan(donde: Vector3, radio: float) -> void:
	if Red.activa() and not Red.es_anfitrion():
		return
	mundo.energia_mundo.ruido(donde, radio)
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.remoto or e.muriendo or e.encargo != null or e.estado in ["trepado", "caido", "romper", "perseguir", "atacar", "esconderse", "escondido", "falso_muerto", "abrazo", "pierna", "ladron"]:
			continue
		if absf(e.global_position.y - donde.y) < 2.5 and e.global_position.distance_to(donde) < radio:
			e.estado = "investigar"
			e._visto_en = donde
			e._ir_a(donde, true)
			e.sospecha = maxf(e.sospecha, 35.0)


# ---------------------------------------------------------------- cada fotograma

func _process(delta: float) -> void:
	_reloj += delta
	if mundo.jugador == null or mundo.supervivencia == null:
		return
	if not Fisica.on("vicios"):
		if not _apagado:
			_apagar()
		return
	_apagado = false
	_teclas(delta)
	_manos()
	_seguir_cigarro(delta)
	_seguir_trago(delta)
	_seguir_cafe(delta)
	_seguir_desayuno(delta)
	_seguir_borrachera(delta)
	_seguir_cuclillas(delta)
	_efectos(delta)
	if _fp:
		_fp.mover(yo, delta)
		mundo.repartir_manos_fp()


func _teclas(delta: float) -> void:
	if get_tree().paused or mundo.movil.abierto or mundo.ventana_inventario.abierta:
		_pulsada = -1.0
		return
	if Input.is_action_just_pressed("fumar"):
		if cigarro > 0.0 and _t_encender < 0.0:
			_tirar_colilla()
		elif cigarro <= 0.0 and _puede() and _t_trago < 0.0 and _t_cafe < 0.0:
			if mundo.mochila.quitar(_nombre("cigarrillos"), 1) > 0:
				_encender()
			else:
				mundo.mostrar_mensaje("Out of cigarettes. Your lungs file a letter of thanks.", 2.5)
	if Input.is_action_just_pressed("vodka"):
		_pulsada = 0.0
	if _pulsada >= 0.0:
		_pulsada += delta
		if _pulsada > 0.38:
			_pulsada = -1.0
			_tirar_vacia()
		elif not Input.is_action_pressed("vodka"):
			_pulsada = -1.0
			_beber()
	if Input.is_action_just_pressed("cuclillas"):
		if yo.cuclillas:
			_levantarse()
		elif _puede() and mundo.jugador.puede_moverse and mundo.jugador.en_agua <= 0.0:
			yo.cuclillas = true
			_sonar("invierno/ropa", -9.0)
			SonidoVivo.emitir("vicios/rodillas", mundo.jugador.global_position + Vector3(0, 0.5, 0), &"Cuerpo", -12.0, 1.0, 5.0)
			if not _avisado.has("cuc"):
				_avisado["cuc"] = true
				mundo.mostrar_mensaje("Heels down, comrade. Heels down.", 2.5)


func _levantarse() -> void:
	yo.cuclillas = false
	_sonar("invierno/ropa", -11.0)
	SonidoVivo.emitir("vicios/rodillas", mundo.jugador.global_position + Vector3(0, 0.5, 0), &"Cuerpo", -15.0, 0.95, 5.0)


func _boca() -> Array:
	return mundo.modulo("frio").boca_de(mundo.jugador)


func _sonar(nombre: String, db: float, tono := 1.0, alcance := 9.0) -> void:
	SonidoVivo.emitir(nombre, _boca()[0], &"Cuerpo", db, tono, alcance)


func _una_vez(clave: String, cuando: float, t: float) -> bool:
	if t < cuando or _hechos.has(clave):
		return false
	_hechos[clave] = true
	return true


## ¿La mano izquierda de primera persona lleva ahora el cigarrillo, la botella o el vaso?
func izquierda_ocupada() -> bool:
	return _fp != null and _fp.is_visible_in_tree() and _fp.izq.visible


func bebiendo() -> bool:
	return yo.saca > 0.0 and yo.izquierda_libre


## Quién tiene cada mano. Solo hay dos: lo que pide las dos manda el cigarrillo a los labios y no deja beber.
func _manos() -> void:
	var j: Node3D = mundo.jugador
	var alumbra_izq: bool = j.lleva_pistola and j.alumbra_celular
	var arsenal = mundo.arsenal
	var con_arma: bool = arsenal != null and arsenal.en_mano != ""
	var de_dos: bool = arsenal != null and arsenal.dos_manos()
	var carga: bool = mundo.modulo("cargar") != null and mundo.modulo("cargar").llevo() != null
	# en primera persona el celular va siempre en la izquierda
	var lee: bool = mundo.primera_persona and mundo.movil.abierto
	var luz_fp: bool = mundo.primera_persona and (j.alumbra_celular or mundo._sacar_movil > 0.0)
	yo.derecha_libre = not (con_arma or carga or mundo.bici_actual != null or j.vehiculo != null or j.modo == "trepar" or j.lleva_pistola or j.lleva_pala or j.celular_t > 0.0 or j.tiempo_golpe > 0.0 or mundo.construccion.activo)
	yo.izquierda_libre = not (de_dos or carga or lee or mundo.bici_actual != null or j.modo == "trepar" or j.lleva_pala or alumbra_izq or mundo.construccion.activo or j.vehiculo != null
		or (j.lleva_pistola and not mundo.disparos.libre_la_izquierda()))
	yo.en_labios = j.modo in ["correr", "rodar"] or not yo.izquierda_libre or luz_fp \
		or (j.lleva_pistola and mundo.disparos.arma.recargando > 0.0)  # recargar pide las dos manos
	# La mano: la mira personaje_detalle.gd
	j.pose_izq = ""
	if yo.izquierda_libre:
		if yo.saca > 0.15:
			j.pose_izq = "vaso" if yo.cafe else "botella"
		elif yo.fuma and not yo.en_labios:
			j.pose_izq = "cigarro"


func _seguir_cigarro(delta: float) -> void:
	calma = move_toward(calma, 1.0 if cigarro > 0.0 and _t_encender < 0.0 else 0.0, delta * (0.25 if cigarro > 0.0 else 0.05))
	yo.fuma = cigarro > 0.0
	_humazo.punta = null
	_humazo.brillo = _humo.brillo()
	_t_cool = maxf(_t_cool - delta, 0.0)
	var quieto: bool = yo.fuma and Vector2(mundo.jugador.velocity.x, mundo.jugador.velocity.z).length() < 0.4 and _t_trago < 0.0 and _t_cafe < 0.0
	yo.porte = move_toward(yo.porte, 1.0 if quieto else 0.0, delta * 1.6)
	if cigarro <= 0.0:
		return
	if mundo.jugador.en_agua > 0.9 or mundo.supervivencia.esta_muerto:
		_tirar_colilla()
		return
	if _t_encender >= 0.0:
		_t_encender += delta
		var t := _t_encender
		Vicioso.gesto_encender(yo, t)
		if _una_vez("chispa", 0.85, t):
			_sonar("vicios/chispa", -8.0)
		if _una_vez("mechero", 0.98, t):
			_sonar("vicios/encendedor", -5.0)
		if _una_vez("tira", 1.2, t):
			_sonar("vicios/calada", -8.0)
		if _una_vez("suelta", 2.15, t):
			_soltar_humo(0.9)
		if t > 1.75:
			_echar_hilo()
		if t >= Vicioso.T_ENCENDER:
			_t_encender = -1.0
			_soltar_gesto()
			_sumar_coolness(COOL_ENCENDER)
			_desayunar("cigarrillos")
			_espera_calada = 4.0
			if not _avisado.has("cig"):
				_avisado["cig"] = true
				mundo.mostrar_mensaje("Smokebreak: rich in break, low in tobacco. The ember can be seen from afar.", 4.0)
		return
	cigarro -= delta
	if cigarro <= 0.0:
		_fumados += 1
		_sumar_coolness(COOL_TERMINAR)
		_tirar_colilla()
		return
	yo.quemado = 1.0 - cigarro / DURA_CIGARRO
	if _t_calada < 0.0:
		yo.brasa = move_toward(yo.brasa, 0.34 + sin(_reloj * 3.0) * 0.05, delta * 0.9)
		_espera_calada -= delta
		if _espera_calada <= 0.0 and _t_trago < 0.0 and _t_cafe < 0.0 and _t_vomito < 0.0:
			_t_calada = 0.0
			_hechos.clear()
	else:
		_t_calada += delta
		var t := _t_calada
		Vicioso.gesto_calada(yo, t)
		if _una_vez("tira", 0.62, t):
			_sonar("vicios/calada", -9.0)
		if _una_vez("suelta", 1.62, t):
			_soltar_humo(1.0)
		if t >= Vicioso.T_CALADA:
			_t_calada = -1.0
			_soltar_gesto()
			_espera_calada = randf_range(4.2, 6.5)
			_sumar_coolness(COOL_CALADA)
			if mundo.supervivencia.salud > 6.0:
				mundo.supervivencia.sumar("salud", -0.22)
			if randf() < 0.1 + minf(_fumados, 10) * 0.03:
				_espera_tos = 0.7
	_echar_hilo()


## La mano vuelve a su sitio y la cabeza también.
func _soltar_gesto() -> void:
	yo.calada = 0.0
	yo.enciende = 0.0
	yo.exhala = 0.0
	yo.llama = false


## El hilo que sube de la brasa, donde se vea.
func _echar_hilo() -> void:
	var punta := _punta()
	if punta != Vector3.ZERO and mundo.jugador.modo != "correr" and mundo.jugador.vehiculo == null:
		_humazo.punta = punta
		_humazo.fuerza = yo.brasa


## Fumar da coolness (CI-01). De momento solo se ve en pantalla: no cambia nada del juego.
func _sumar_coolness(cuanto: int) -> void:
	var antes := rango_cool()
	coolness += cuanto
	_t_cool = 7.0
	if rango_cool() > antes:
		mundo.mostrar_mensaje("Coolness rank: %s. The Party pretends not to look." % RANGOS_COOL[rango_cool()][1], 3.5)


func rango_cool() -> int:
	var r := 0
	for i in RANGOS_COOL.size():
		if coolness >= RANGOS_COOL[i][0]:
			r = i
	return r


## Lo que falta para el siguiente rango (0..1).
func _aro_cool() -> float:
	var r := rango_cool()
	if r + 1 >= RANGOS_COOL.size():
		return 1.0
	return clampf(inverse_lerp(float(RANGOS_COOL[r][0]), float(RANGOS_COOL[r + 1][0]), float(coolness)), 0.0, 1.0)


func _punta() -> Vector3:
	if mundo.primera_persona and _fp:
		var c: Node3D = _fp.colgado if _fp.colgado.visible else _fp.cigarro
		return c.global_transform * Vicioso.punta_en(c)
	return yo.brasa_global()


func _soltar_humo(cuanto: float) -> void:
	_sonar("vicios/soltar", -11.0)
	_humazo.echar(_boca, cuanto, mundo.jugador.velocity * 0.4)


func _seguir_trago(delta: float) -> void:
	if _t_trago < 0.0:
		return
	_t_trago += delta
	var t := _t_trago
	yo.saca = smoothstep(0.0, 0.4, t) * (1.0 - smoothstep(2.45, T_TRAGO, t))
	yo.trago = smoothstep(0.45, 0.95, t) * (1.0 - smoothstep(1.9, 2.35, t))
	yo.empina = smoothstep(0.8, 1.2, t) * (1.0 - smoothstep(1.75, 2.1, t))
	yo.nivel = lerpf(float(tragos), tragos - 1.0, smoothstep(1.0, 1.8, t)) / TRAGOS
	if tragos == TRAGOS and _una_vez("corcho", 0.25, t):
		_sonar("vicios/corcho", -7.0)
	if _una_vez("traga", 1.0, t):
		_sonar("vicios/trago", -5.0)
	if _una_vez("ahh", 2.1, t):
		_sonar("vicios/ahh", -6.0)
		_tragado()
	if t >= T_TRAGO:
		_t_trago = -1.0
		yo.saca = 0.0
		yo.trago = 0.0
		yo.empina = 0.0
		tragos -= 1
		if tragos <= 0:
			tragos = 0
			if mundo.mochila.anadir("botella_vacia", 1) > 0:
				mundo.mostrar_mensaje("Bottle empty. Hold the same key to throw it: they come to the noise.", 4.0)


## El café: tres sorbos, cada uno más inclinado que el anterior. Primero se sopla, que quema.
func _seguir_cafe(delta: float) -> void:
	_vapor.emitting = false
	if _t_cafe < 0.0:
		return
	_t_cafe += delta
	var t := _t_cafe
	yo.saca = smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(T_CAFE - 0.55, T_CAFE, t))
	yo.trago = 0.0
	yo.empina = 0.0
	yo.nivel = 1.0
	for i in SORBOS.size():
		var s: float = t - SORBOS[i]
		yo.trago += smoothstep(0.0, 0.4, s) * (1.0 - smoothstep(0.85, 1.25, s))
		yo.empina += [0.4, 0.68, 1.0][i] * smoothstep(0.25, 0.55, s) * (1.0 - smoothstep(0.75, 1.05, s))
		yo.nivel -= [0.27, 0.3, 0.38][i] * smoothstep(0.45, 0.85, s)
		if _una_vez("sorbo%d" % i, SORBOS[i] + 0.42, t):
			_sonar("vicios/trago", -11.0, 1.3 - 0.08 * i, 5.0)
	if _una_vez("cuchara", 0.3, t):
		_sonar("vicios/botella", -17.0, 1.7, 5.0)
	if _una_vez("sopla", 0.7, t):
		_sonar("vicios/soltar", -15.0, 1.3, 5.0)
		_humo.soplar(_boca()[0], _boca()[1], 0.35, 0.7, Color(0.86, 0.85, 0.82))
	if _una_vez("ahh", 5.15, t):
		_sonar("vicios/ahh", -10.0, 1.06)
		mundo.modulo("tiendas").cuerpo._tragar(_datos_cafe, _datos_cafe.get("tienda", {}), 1.0)
		_desayunar("cafe")
	if yo.izquierda_libre and yo.saca > 0.4 and yo.nivel > 0.25:
		var v: Node3D = _fp.vaso if mundo.primera_persona and _fp else yo.vaso
		if is_instance_valid(v) and v.is_visible_in_tree():
			_vapor.global_position = v.global_transform * Vector3(0, 0.095, 0)
			_vapor.color = Color(VaporCafe.brillo, VaporCafe.brillo, VaporCafe.brillo)
			_vapor.emitting = true
	if t >= T_CAFE:
		_t_cafe = -1.0
		for clave in ["saca", "trago", "empina"]:
			yo.set(clave, 0.0)
		yo.cafe = false


# ---------------------------------------------------------------- el desayuno

## Lo que hace falta: sale de las fichas de datos/, no de una lista.
static func _del_desayuno() -> Array:
	return Objetos.de_categoria(DESAYUNO)


func _es_de_manana() -> bool:
	return mundo.reloj.minutos >= MANANA[0] and mundo.reloj.minutos < MANANA[1]


func _desayunar(tipo: String) -> void:
	var hoy: int = mundo.reloj.dia
	if not _es_de_manana() or _dia_premio == hoy:
		return
	if _dia_tomado != hoy:
		_tomado.clear()
		_dia_tomado = hoy
	_tomado[tipo] = true
	for otro in _del_desayuno():
		if not _tomado.has(otro):
			return
	_dia_premio = hoy
	desayunado = DURA_DESAYUNO
	mundo.supervivencia.sumar("hambre", 10.0)
	# Un poco después: que no pise el chiste del café ni el aviso del vodka
	get_tree().create_timer(3.4).timeout.connect(func():
		mundo.mostrar_mensaje(FRASES_DESAYUNO[hoy % FRASES_DESAYUNO.size()], 4.5))


func _seguir_desayuno(delta: float) -> void:
	VaporCafe.brillo = _humo.brillo()
	if desayunado <= 0.0:
		return
	desayunado -= delta
	if desayunado > 0.0:
		mundo.jugador.efectos["desayuno"] = {"miedo": 0.85, "correr": 1.05}
	else:
		desayunado = 0.0
		mundo.jugador.efectos.erase("desayuno")


func _tragado() -> void:
	_desayunar("vodka")
	ebrio = minf(ebrio + POR_TRAGO, 1.6)
	mundo.supervivencia.sumar("sed", -1.5)
	if randf() < 0.4:
		_espera_eructo = randf_range(1.2, 2.5)
	if not _avisado.has("radio"):
		_avisado["radio"] = true
		mundo.mostrar_mensaje("Radio Pueblo: \"Vodka removes radiation.\" Your radiation: %d. Still." % roundi(mundo.supervivencia.radiacion), 5.0)
	elif ebrio > 0.8 and not _avisado.has("mucho"):
		_avisado["mucho"] = true
		mundo.mostrar_mensaje("That is enough, says nobody on the radio.", 3.0)


func _seguir_borrachera(delta: float) -> void:
	ebrio = maxf(0.0, ebrio - SE_PASA * delta)
	if ebrio < 0.3:
		_avisado.erase("mucho")
		_avisado.erase("vomito")
	yo.ebrio = ebrio
	mundo.modulo("frio").tragos = clampf(ebrio * 1.5, 0.0, 1.0)
	_hipo = move_toward(_hipo, 0.0, delta * 5.0)
	if _espera_tos > 0.0:
		_espera_tos -= delta
		if _espera_tos <= 0.0:
			_sonar("vicios/tos", -3.0, randf_range(0.95, 1.05), 14.0)
			_humo.soplar(_boca()[0], _boca()[1], 0.8, 1.4, Vicioso.HUMO)
			_hipo = 0.6
			_que_oigan(mundo.jugador.global_position, 7.0)
	if _espera_eructo > 0.0:
		_espera_eructo -= delta
		if _espera_eructo <= 0.0:
			_sonar("vicios/eructo", -5.0)
			_humo.soplar(_boca()[0], _boca()[1], 0.5, 0.9, Color(0.8, 0.83, 0.74))
	if ebrio > 0.3 and _t_caida < 0.0:
		_espera_hipo -= delta
		if _espera_hipo <= 0.0:
			_espera_hipo = randf_range(9.0, 22.0)
			_hipo = 1.0
			_sonar("vicios/hipo", -7.0, randf_range(0.94, 1.08))
	var tranquilo := _t_trago < 0.0 and _t_cafe < 0.0 and _t_encender < 0.0 and mundo.jugador.vehiculo == null
	if _t_caida < 0.0 and _t_vomito < 0.0 and tranquilo and not mundo.supervivencia.esta_muerto:
		# El primer aviso es vomitar. Si aun así sigues con la misma borrachera, la segunda vez te desplomas
		# (antes, vomitar bajaba siempre la cuenta y nunca se llegaba a CAE).
		if ebrio > CAE or (ebrio > VOMITA and _avisado.has("vomito")):
			_t_caida = 0.0
			_t_vomito = -1.0
			yo.cuclillas = false
			mundo.jugador.puede_moverse = false
		elif ebrio > VOMITA:
			_t_vomito = 0.0
			_avisado["vomito"] = true
			_hechos.clear()
			_t_calada = -1.0
			_soltar_gesto()
	if _t_vomito >= 0.0:
		_t_vomito += delta
		yo.arcada = smoothstep(0.0, 0.4, _t_vomito) * (1.0 - smoothstep(2.3, 3.0, _t_vomito))
		if _una_vez("vomito", 0.55, _t_vomito):
			_sonar("vicios/vomito", -3.0, 1.0, 14.0)
			_que_oigan(mundo.jugador.global_position, 8.0)
		if _una_vez("charco", 1.2, _t_vomito):
			_poner_charco()
		if _t_vomito > 0.7 and _t_vomito < 1.8 and int(_t_vomito * 9.0) != int((_t_vomito - delta) * 9.0):
			var b := _boca()
			_humo.soplar(b[0], (b[1] + Vector3.DOWN * 1.6).normalized(), 1.3, 0.7, Color(0.62, 0.6, 0.34, 1.9), Vector3.DOWN * 1.2)
		if _t_vomito > 3.0:
			_t_vomito = -1.0
			yo.arcada = 0.0
			ebrio = minf(ebrio, 1.0) * 0.72
			mundo.supervivencia.sumar("hambre", -8.0)
			mundo.supervivencia.sumar("sed", -8.0)
			mundo.mostrar_mensaje("Returned to the people what belongs to the people.", 3.0)
	if _t_caida >= 0.0:
		_t_caida += delta
		yo.caido = smoothstep(0.0, 0.9, _t_caida) * (1.0 - smoothstep(5.2, 6.4, _t_caida))
		_velo.color.a = smoothstep(0.7, 1.8, _t_caida) * (1.0 - smoothstep(4.6, 6.2, _t_caida))
		if _t_caida > 6.4 or mundo.supervivencia.esta_muerto:
			_t_caida = -1.0
			yo.caido = 0.0
			_velo.color.a = 0.0
			ebrio = 0.8
			if not mundo.supervivencia.esta_muerto:
				mundo.jugador.puede_moverse = true
				mundo.supervivencia.sumar("salud", -4.0)
				mundo.mostrar_mensaje("You blacked out. History will not record the last few seconds.", 3.5)


func _seguir_cuclillas(delta: float) -> void:
	var j: Node3D = mundo.jugador
	if yo.cuclillas:
		var anda: bool = Input.get_vector("mover_izquierda", "mover_derecha", "mover_arriba", "mover_abajo").length() > 0.3
		if (anda and j.puede_moverse) or j.vehiculo != null or mundo.supervivencia.esta_muerto or j.en_agua > 0.0 \
				or Input.is_action_just_pressed("rodar") or j.tiempo_golpe > 0.0 or mundo.construccion.activo:
			_levantarse()
	_espera_gente -= delta
	if _espera_gente <= 0.0:
		_espera_gente = 0.4
		_mirar_gente()
	for s in _gente.keys():
		if not is_instance_valid(s):
			_gente.erase(s)
			continue
		var g: Dictionary = _gente[s]
		g.t -= delta
		if g.t > 0.0:
			continue
		if s.vicioso == null:
			s.vicioso = Vicioso.new()
		var quiere: bool = g.dentro
		if s.vicioso.cuclillas != quiere:
			s.vicioso.cuclillas = quiere
			SonidoVivo.emitir("vicios/rodillas", s.global_position + Vector3(0, 0.5, 0), &"Cuerpo", -13.0, randf_range(0.85, 1.1), 6.0)
		_fumar_acompanado(s, g, delta)
		if not quiere and s.vicioso.k_cuclillas <= 0.0:
			_gente.erase(s)
	if yo.cuclillas and yo.k_cuclillas > 0.7:
		var extra := 1.0 + mini(companeros, 3) * 0.8
		mundo.supervivencia.recuperar_energia(delta * extra)


## Los amigos que están quietos cerca se agachan contigo (cada uno a su tiempo) y se levantan cuando te levantas.
func _mirar_gente() -> void:
	var j: Node3D = mundo.jugador
	companeros = 0
	for s in get_tree().get_nodes_in_group("supervivientes"):
		var vale: bool = yo.cuclillas and not s.muerto and not s.enfadado and (s.aliado or s.confianza >= 0) \
			and s.estado in ["seguir", "vigilar", "hablando", "mirar", "esperar", "rebuscar", "pasear"] \
			and s.velocity.length() < 0.4 and s.global_position.distance_to(j.global_position) < CERCA
		if vale:
			companeros += 1
		if vale and not (_gente.has(s) and _gente[s].dentro):
			_gente[s] = {"t": randf_range(0.4, 1.6), "dentro": true, "calada": randf_range(1.0, 4.0)}
		elif not vale and _gente.has(s) and _gente[s].dentro:
			_gente[s].dentro = false
			_gente[s].t = randf_range(0.1, 0.7) if s.velocity.length() < 0.4 else 0.0
	for r in get_tree().get_nodes_in_group("jugadores_remotos"):
		if r.vicioso != null and r.vicioso.cuclillas and r.global_position.distance_to(j.global_position) < CERCA:
			companeros += 1


## Si tú fumas en la sentadilla, ellos también.
func _fumar_acompanado(s: Node3D, g: Dictionary, delta: float) -> void:
	var v: Vicioso = s.vicioso
	v.fuma = g.dentro and v.k_cuclillas > 0.9 and (cigarro > 0.0 or v.fuma)
	var b = s.rig.get("personaje")
	var brazo = b.get("brazo_izq") if b is Node else null
	if brazo and brazo.has_method("tiene_pose") and brazo.tiene_pose("cigarro"):
		brazo.poner_pose("cigarro" if v.fuma else "relajada")
	if not v.fuma:
		v.calada = 0.0
		v.exhala = 0.0
		return
	g.calada -= delta
	var t: float = -g.calada
	Vicioso.gesto_calada(v, maxf(t, 0.0))
	if t > 1.62 and not g.get("echo", false):
		g["echo"] = true
		var frio: Node = mundo.modulo("frio")
		var quien: WeakRef = weakref(s)  # por si se va del mundo mientras sale el humo
		_humazo.echar(func(): return frio.boca_de(quien.get_ref()) if quien.get_ref() else [], 1.0)
	if t > Vicioso.T_CALADA:
		g.calada = randf_range(4.0, 8.0)
		g["echo"] = false


func _efectos(_delta: float) -> void:
	var j: Node3D = mundo.jugador
	yo.tirita = mundo.modulo("frio").temblor()
	var agachado := yo.k_cuclillas > 0.5
	if calma <= 0.0 and ebrio < 0.02 and not agachado:
		j.efectos.erase("vicios")
		return
	var humo := cigarro > 0.0
	j.efectos["vicios"] = {
		"miedo": (1.0 - 0.6 * calma) * (1.0 - 0.5 * minf(ebrio * 1.4, 1.0)) * (0.75 if agachado else 1.0),
		"pulso": (1.0 - 0.22 * calma) + ebrio * 1.9,
		"vel": 1.0 - 0.16 * smoothstep(0.3, 1.2, ebrio),
		"correr": 1.0 - 0.18 * smoothstep(0.4, 1.2, ebrio) - (0.04 if humo else 0.0),
		"visible": (0.75 if agachado else 1.0) * (1.18 if humo else 1.0),
		"ruido": (0.0 if agachado else 1.0) * (1.0 + 0.5 * ebrio),
	}


## Cuánto te delata la brasa (0..1): lo lee sigilo.gd.
func delata() -> float:
	return 0.0 if cigarro <= 0.0 else (0.75 if yo.llama else 0.3 + 0.25 * yo.brasa)


# ---------------------------------------------------------------- cámara

## Lo que bajan los ojos en primera persona, además de lo de agacharse.
func baja_ojos() -> float:
	return 0.32 * smoothstep(0.0, 1.0, yo.k_cuclillas) + 0.12 * yo.arcada


## Balanceo de la borrachera, hipo, trago, vómito y tiritona, encima de la cámara ya colocada.
func mover_camara(camara: Camera3D, primera: bool) -> void:
	if not Fisica.on("vicios") and not Fisica.on("frio"):
		return
	var b := smoothstep(0.15, 1.2, ebrio) if Fisica.on("vicios") else 0.0
	var f := yo.tirita
	if b <= 0.0 and f <= 0.0 and _hipo <= 0.0 and yo.empina <= 0.0 and yo.arcada <= 0.0 and yo.caido <= 0.0:
		return
	var fuerza := 1.0 if primera else 0.4
	var g := Vector3(sin(_reloj * 0.71) * 0.03, sin(_reloj * 0.53 + 1.0) * 0.045, sin(_reloj * 0.62 + 2.0) * 0.085) * b * fuerza
	g += Vector3(sin(_reloj * 61.0), sin(_reloj * 53.0 + 1.0), 0) * 0.0016 * f * f * fuerza
	g.x += sin(_hipo * PI) * 0.035 * fuerza
	if primera:
		g.x += (0.1 if yo.cafe else 0.3) * yo.empina - 0.75 * yo.arcada - 0.5 * yo.caido
		g.z += 0.5 * yo.caido
		camara.position.y -= 0.35 * yo.caido
	camara.rotate_object_local(Vector3.UP, g.y)
	camara.rotate_object_local(Vector3.RIGHT, g.x)
	camara.rotate_object_local(Vector3.BACK, g.z)


# ---------------------------------------------------------------- estado en pantalla, online y apagado

func _registrar_estados() -> void:
	if mundo.hud.get("estados") == null:
		return
	mundo.hud.estados.registrar({"id": "tabaco", "nombre": "Smoking", "color": Color("#c98f2b"), "icono": "cigarro",
		"efecto": func(): return "steady hands · calmer · the ember gives you away" if cigarro > 0.0 else "still calm",
		"gravedad": func(): return 0,
		"aro": func(): return clampf(cigarro / DURA_CIGARRO, 0.0, 1.0),
		"intensidad": func(): return 1.0 if cigarro > 0.0 else calma * 0.6})
	mundo.hud.estados.registrar({"id": "coolness", "nombre": "Coolness", "color": Color("#d9b24a"), "icono": "gafas",
		"nombre_dinamico": func(): return RANGOS_COOL[rango_cool()][1],
		"efecto": func(): return "coolness %d" % coolness,
		"gravedad": func(): return 0,
		"aro": _aro_cool,
		"intensidad": func(): return 1.0 if coolness > 0 and (cigarro > 0.0 or _t_cool > 0.0) else 0.0})
	mundo.hud.estados.registrar({"id": "borrachera", "nombre": "Tipsy", "color": Color("#8fb0b5"), "icono": "botella",
		"nombre_dinamico": func(): return "Tipsy" if ebrio < 0.45 else ("Drunk" if ebrio < 0.85 else "Heroically drunk"),
		"efecto": func(): return "warm and brave" if ebrio < 0.45 else ("warm · poor aim · crooked walk" if ebrio < 0.85 else "one more and it comes back up"),
		"gravedad": func(): return 0 if ebrio < 0.45 else (1 if ebrio < 0.85 else 2),
		"aro": func(): return clampf(ebrio, 0.0, 1.0),
		"intensidad": func(): return clampf(ebrio * 1.4, 0.2, 1.0) if ebrio > 0.08 else 0.0})
	mundo.hud.estados.registrar({"id": "desayuno", "nombre": "Breakfast of champions", "color": Color("#a5642a"), "icono": "vaso",
		"efecto": func(): return "braver · runs a bit faster · smells like a bus station",
		"gravedad": func(): return 0,
		"aro": func(): return clampf(desayunado / DURA_DESAYUNO, 0.0, 1.0),
		"intensidad": func(): return 1.0 if desayunado > 0.0 else 0.0})


## Para red.gd: lo que hace falta para que los demás te vean (un número).
func para_red() -> int:
	return int(yo.cuclillas or yo.caido > 0.3) | (int(yo.fuma) << 1) | (int(yo.saca > 0.3) << 2) | (int(yo.calada > 0.3) << 3) | (int(yo.trago > 0.3) << 4) | (int(ebrio > 0.5) << 5) | (int(yo.tirita > 0.4) << 6) | (int(yo.cafe) << 7)


## Los vicios de otro jugador, a partir de ese número (lo llama jugador_remoto.gd cada fotograma).
static func de_red(v: Vicioso, n: int, delta: float) -> void:
	v.cuclillas = n & 1
	v.fuma = n & 2
	v.brasa = (1.0 if n & 8 else 0.35) if n & 2 else 0.0
	if n & 4:  # al guardarlo no cambia de cosa a mitad de camino
		v.cafe = n & 128
		v.nivel = 0.7 if v.cafe else 1.0
	v.saca = move_toward(v.saca, 1.0 if n & 4 else 0.0, delta * 3.0)
	v.calada = move_toward(v.calada, 1.0 if n & 8 else 0.0, delta * 2.5)
	v.trago = move_toward(v.trago, 1.0 if n & 16 else 0.0, delta * 2.5)
	v.empina = v.trago
	v.ebrio = 0.8 if n & 32 else 0.0
	v.tirita = 0.6 if n & 64 else 0.0


func _apagar() -> void:
	_apagado = true
	if _t_caida >= 0.0 and not mundo.supervivencia.esta_muerto:
		mundo.jugador.puede_moverse = true
	cigarro = 0.0
	ebrio = 0.0
	calma = 0.0
	_t_encender = -1.0
	_t_calada = -1.0
	_t_trago = -1.0
	_t_cafe = -1.0
	_vapor.emitting = false
	yo.cafe = false
	desayunado = 0.0
	mundo.jugador.efectos.erase("desayuno")
	_t_vomito = -1.0
	_t_caida = -1.0
	_velo.color.a = 0.0
	_humazo.punta = null
	yo.porte = 0.0
	yo.exhala = 0.0
	for clave in ["calada", "trago", "saca", "empina", "enciende", "arcada", "caido", "brasa", "ebrio"]:
		yo.set(clave, 0.0)
	yo.fuma = false
	yo.llama = false
	yo.cuclillas = false
	mundo.jugador.pose_izq = ""
	mundo.jugador.efectos.erase("vicios")
	mundo.modulo("frio").tragos = 0.0
	for s in _gente:
		if is_instance_valid(s) and s.vicioso:
			s.vicioso.cuclillas = false
			s.vicioso.fuma = false
	_gente.clear()
	if _fp:
		_fp.visible = false


## El charco: uno solo, que se va reutilizando.
func _poner_charco() -> void:
	if _charco == null:
		_charco = MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(0.75, 0.6)
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.22
		m.albedo_texture = Vaho._mancha()
		m.albedo_color = Color(0.44, 0.42, 0.2)
		m.roughness = 0.25
		q.material = m
		_charco.mesh = q
		_charco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_charco)
	var j: Node3D = mundo.jugador
	_charco.global_position = j.global_position + Vector3(-sin(j.mirando), 0, -cos(j.mirando)) * 0.62 + Vector3(0, 0.025, 0)
	_charco.rotation.y = randf() * TAU
	_charco.scale = Vector3.ONE * 0.2
	create_tween().tween_property(_charco, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
