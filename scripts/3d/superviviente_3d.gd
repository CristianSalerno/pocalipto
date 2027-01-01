extends CharacterBody3D
## SUPERVIVIENTE: una persona viva (no infectada) que anda por el mapa buscando comida.
##
## Qué hace (estados):
##   - "pasear": va andando a un sitio al azar de fuera, no muy lejos de donde empezó.
##   - "rebuscar": al llegar se queda un rato buscando comida (agachándose a mirar).
##   - "huir": si ve un infectado cerca, sale corriendo en dirección contraria.
##   - "mirar": si te acercas, se para y te mira (con E puedes hablarle).
##   - "esconderse": de noche busca un sitio y se queda quieto, sin hacer ruido.
##   - "hablando": estás hablando con él (E); se queda quieto mirándote (PS-02).
## Si se fía de ti, puede venirse contigo (PS-03, "¿Quieres venir conmigo?"). Entonces es un ALIADO:
##   - "seguir"/"acercarse": va detrás de ti. Si se queda muy atrás o atascado, aparece a tu lado.
##   - "pelear": ataca a los infectados que se te acercan (o que se acercan al sitio que vigila).
##   - "vigilar": se queda en un sitio (tu base) y lo defiende. Si tú estás lejos, te avisa.
##   - "esperar": vas en coche, en bici o en el búnker; te espera donde está.
##   Los infectados que tiene pegados le hacen daño; si está muy herido se aparta, y puede morir.
## LA BASE (PS-05): un aliado que vigila tu base la usa como su casa:
##   - Almacén: cada mañana coge 1 lata y 1 agua de la caja de almacén (si no hay, pasa hambre y se
##     fía menos de ti) y deja lo que ha encontrado por ahí (madera, clavos, trapos...).
##   - Camas: de noche se acuesta en una cama de campaña libre de la base y se cura. Si vienen
##     infectados, se levanta a pelear. Sin cama, pasa la noche de guardia.
##   - Defensas: al anochecer cierra las puertas de la base y enciende las lámparas de obra; de día
##     arregla lo que esté roto y pone trampas de pinchos alrededor.
## La conversación está en scripts/3d/conversacion.gd y sus textos en datos/supervivientes.gd.
## Si no es tu aliado, no ataca a nadie y los infectados no van a por él.
## Tiene el mismo estilo de caricatura que el protagonista (scripts/3d/guido_caricatura.gd), con su
## propia ropa, pelo y cara: si es mujer, es mujer, y si es hombre, es hombre ("aspecto" en
## datos/supervivientes.gd). Se anima por código (andar, correr, agacharse, golpear).
## Algunos viven en su propio REFUGIO (scripts/3d/refugio_3d.gd): lo van construyendo ellos
## mismos y guardan sus provisiones en un baúl... que se les puede robar.

const AVERIAS := preload("res://scripts/3d/vehiculos/averias_vehiculo.gd")
const VELOCIDAD_PASEO := 1.3
const VELOCIDAD_HUIDA := 4.2
const DISTANCIA_PELIGRO := 7.0  # si un infectado está más cerca, huye
const DISTANCIA_MIRAR := 3.0  # si te acercas más, se para a mirarte
const RADIO_PASEO := 14  # casillas alrededor de donde apareció
const MODELO := "res://assets/personaje/personaje.glb"
## ALIADOS (PS-03). Cambia estos números para hacerlos más fuertes o más débiles.
const CONFIANZA_ALIARSE := 40  # cuánto tiene que fiarse de ti para venir contigo (40 = "Amistoso")
const MAX_ALIADOS := 2  # cuántas personas pueden ir contigo a la vez
const VELOCIDAD_ANDAR_ALIADO := 3.8
const VELOCIDAD_CORRER_ALIADO := 6.6
const DISTANCIA_SEGUIR := 2.6  # se queda a esta distancia de ti
const DISTANCIA_TELETRANSPORTE := 40.0  # si se queda más lejos, aparece a tu lado
const RADIO_AYUDA := 10.0  # ataca a los infectados que estén a esta distancia de ti
const RADIO_VIGILAR := 14.0  # ...o a esta distancia del sitio que vigila
const DANO_ALIADO := 20.0  # un infectado tiene 100 de salud: 5 golpes
const ESPERA_GOLPE_ALIADO := 0.9  # segundos entre golpes
const ALCANCE_GOLPE := 1.6
const ALTO_TUMBADO := 0.17  # m: la espalda sobre el suelo
const SALUD_HERIDO := 12.0
const SE_DESANGRA := 180.0  # s que aguanta un herido si nadie lo lleva a un sitio tranquilo
const SE_LEVANTA := 30.0  # con esta salud ya se pone de pie
const DANO_MORDISCO := 7.0  # lo que le quita cada golpe de un infectado pegado a él
const SALUD_HUIR := 25.0  # con menos salud, se aparta de los infectados
const RECUPERA_POR_SEGUNDO := 1.5  # se cura solo si no hay infectados cerca
## BASE (PS-05)
const RADIO_BASE := 20.0  # el almacén, las camas, las puertas y las lámparas que cuentan como "su base"
const APORTES := [["m", 1, 3], ["c", 2, 5], ["t", 1, 2], ["h", 1, 2], ["m", 1, 2], ["l", 1, 1], ["a", 1, 1]]  # [letra, mínimo, máximo]

var mundo: Node
var jugador: Node3D
var nombre := "Survivor"
var ropa := Color(0.5, 0.3, 0.3)
var pantalon := Color(0.3, 0.3, 0.35)
var sin_gafas := true
var frases: Array = []
# Conversación (PS-02): los datos se leen de datos/supervivientes.gd según el nombre
var caracter := "amable"  # "amable", "desconfiado" u "hostil"
var presentacion := "..."
var pide := "a"  # letra del objeto que necesita (ver datos/objetos.gd)
var pide_frase := "I could use some water."
var gracias := "Thanks."
var regalo := {}  # lo que te da si le ayudas: {"tipo": letra, "cuantos": n}
var confianza := 0  # de -100 a 100: cuánto se fía de ti
var ayudado := false
var enfadado := false  # le has amenazado: ya no quiere hablar contigo
var conversacion  # scripts/3d/conversacion.gd
# Aliado (PS-03)
var aliado := false
var _empuja_lider: Node3D = null  # lo que empuja su líder, si es de otra copia
var _mira_empuje := 0  # cuándo se vuelve a mirar (ms)
var _t_empuja := 0.0  # > 0: está empujando un vehículo contigo
var _empuje_k := 0.0
var orden := "seguir"  # "seguir" o "vigilar"
var punto_guardia := Vector3.ZERO
var salud := 100.0
var muerto := false
var vicioso: Vicioso = null  # la sentadilla contigo (scripts/modulos/vicios.gd)
var enemigo_objetivo: Node3D = null
var espera_golpe := 0.0
var espera_mordisco := 0.0
var espera_aviso := 0.0
var atascado := 0.0

var estado := "pasear"
var origen := Vector3.ZERO
var objetivo := Vector3.ZERO
var ruta := PackedVector3Array()
var pausa := 0.0
var mirando := 0.0
var espera_ruta := 0.0
var frase_siguiente := 0
var modelo: Node3D
var animacion: AnimationPlayer
var aspecto := {}  # sexo, peinado, barba, gafas, colores... (datos/supervivientes.gd)
var receta := {}  # cómo es con los personajes nuevos (datos/supervivientes.gd)
var sexo := "hombre"
var rig := {}  # las articulaciones del muñeco (cadera, muslos, rodillas, hombros, codos...)
var refugio: Node3D = null  # su refugio, si tiene (scripts/3d/refugio_3d.gd)
var _fase := 0.0
var _alto_cadera := 0.95  # altura de la cadera de pie (cada cuerpo tiene la suya)
var _postura: RefCounted = null  # espalda, cabeza y brazos al andar (scripts/3d/postura_natural.gd)
var _zancada: RefCounted = null  # piernas que pisan sin patinar (scripts/3d/zancada.gd, interruptor "pasos" en F9)
var _pos_pasos := Vector3.INF
var radio_paseo := RADIO_PASEO  # los que tienen refugio no se alejan mucho de él
var trabajo := {}  # obra que está haciendo: {"pos", "segundos", "al_acabar", "hecho"} (ver encargar_obra)
var _espera_martillo := 0.0
var _tiros := 0  # las veces que le has dado
var _golpe_desde := Vector3.INF
var furia := 0.0  # segundos que le quedan persiguiéndote (te ha pillado robando)
var _espera_obras := 10.0  # aliado vigilando: cada cuánto mira si hay algo que arreglar o construir
var obras_hoy := 0
var _dia_obras := -1
var _golpe := 0.0
# Más vivos (P3-56): te miran, saludan, gesticulan al hablar, se alegran, se asustan...
var _saludo := 0.0  # segundos que le quedan saludando con la mano
var _alegria := 0.0  # segundos que le quedan dando saltitos de alegría
var _susto := 0.0  # segundos que le quedan con las manos en alto
var _lejos_antes := true  # estabas lejos (para saludarte cuando llegas)
var _giro_cabeza := 0.0
var burbuja: Label3D  # bocadillo con lo que dice, encima de la cabeza
var _tiempo_burbuja := 0.0
var cama: Node3D = null  # la cama de la base donde duerme (PS-05)
var _dia_base := -1  # último día en que comió del almacén y dejó cosas
var _espera_noche := 3.0  # cada cuánto mira si hay puertas que cerrar o lámparas que encender
var _avisado_sin_almacen := false
var _ya_esta_noche := []  # puertas y lámparas que ya ha cerrado o encendido esta noche (solo una vez)
var _agachado := 0.0
var etiqueta: Label3D
# En compañía (scripts/red/red_gente.gd)
var remoto := false  # es el muñeco de alguien que mueve el anfitrión
var lider := 1  # a quién sigue si es un aliado (el número del jugador; 1 = el anfitrión)
var ocupado_con := 0  # (anfitrión) quién está hablando con él
var hablo_yo := false  # (invitado) soy yo quien habla con él
var _red_pos := Vector3.INF
var _red_mirando := 0.0
var _red_estado := ""
var _confianza_contada := 0  # (invitado) lo último que sabe el anfitrión, para mandarle solo la diferencia
var _salud_contada := 0.0
var _espera_jugador := 0.0
var cargado_por: Node3D = null  # quien lo lleva al hombro (scripts/modulos/cargar.gd)
var herido := false  # en el suelo, sin poder andar
var _sangra := 0.0
var _mira_peligro := 0.0
var _en_peligro := false
var _agradecido := false


func _ready() -> void:
	add_to_group("supervivientes")
	add_to_group("interactuables")
	collision_layer = 0  # no estorba a nadie (ni tapa la vista a los infectados)
	collision_mask = 1 | 16 | 64  # (64: la orilla del agua, no se meten)
	origen = global_position
	objetivo = origen
	_leer_datos()
	mirando = randf() * TAU
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3
	capsula.height = 1.7
	forma.shape = capsula
	forma.position.y = 0.85
	add_child(forma)
	_crear_modelo()
	etiqueta = Label3D.new()
	etiqueta.text = nombre
	etiqueta.position.y = 2.15
	etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiqueta.font_size = 40
	etiqueta.outline_size = 10
	etiqueta.pixel_size = 0.004
	etiqueta.modulate = Color(0.85, 1.0, 0.8)
	etiqueta.no_depth_test = true
	etiqueta.visible = false
	add_child(etiqueta)
	burbuja = Label3D.new()
	burbuja.position.y = 2.55
	burbuja.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	burbuja.font_size = 34
	burbuja.outline_size = 12
	burbuja.pixel_size = 0.004
	burbuja.width = 520
	burbuja.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	burbuja.modulate = Color(1, 1, 0.92)
	burbuja.no_depth_test = true
	burbuja.visible = false
	add_child(burbuja)


func _crear_modelo() -> void:
	modelo = Node3D.new()
	add_child(modelo)
	if Personajes.nuevos() and not receta.is_empty():
		rig = Personajes.superviviente(modelo, receta, 2)
	else:
		rig = load("res://scripts/3d/guido_caricatura.gd").new().construir(modelo, 2, aspecto_completo())
	_alto_cadera = rig.get("altura_cadera", 0.95)
	_zancada = null  # (se vuelve a medir la pierna)
	if not rig.has("personaje") and Ajustes.con_ahorro("personajes"):
		load("res://scripts/3d/fundir_personaje.gd").fundir(modelo, rig.values())  # R-04: piezas fundidas


## Cómo es (para hacer su muñeco aquí y su retrato en la ventana de conversación).
func aspecto_completo() -> Dictionary:
	var asp := aspecto.duplicate()
	asp["sexo"] = sexo
	if not asp.has("camiseta"):
		asp["camiseta"] = ropa
	if not asp.has("pantalon"):
		asp["pantalon"] = pantalon
	if not asp.has("gafas"):
		asp["gafas"] = not sin_gafas
	return asp


## Busca sus textos de conversación en datos/supervivientes.gd (por su nombre).
func _leer_datos() -> void:
	var datos = load("res://datos/supervivientes.gd")
	for p in datos.todos():
		if p["nombre"] != nombre:
			continue
		caracter = p.get("caracter", caracter)
		presentacion = p.get("presentacion", presentacion)
		pide = p.get("pide", pide)
		pide_frase = p.get("pide_frase", pide_frase)
		gracias = p.get("gracias", gracias)
		regalo = p.get("regalo", regalo)
		sexo = p.get("sexo", sexo)
		aspecto = p.get("aspecto", aspecto)
		receta = p.get("receta", receta)
	confianza = load("res://scripts/3d/conversacion.gd").CONFIANZA_INICIAL.get(caracter, 0)
	conversacion = load("res://scripts/3d/conversacion.gd").new(self, mundo)


func texto_accion() -> String:
	if herido:
		return "bandage " + nombre
	return "talk to " + nombre + (" (with you)" if aliado else "")


## Hablar (E): abre la ventana de conversación con opciones (PS-02).
func usar(principal) -> void:
	if herido:
		_vendar()
		return
	if ocupado_con > 1:
		mundo.mostrar_mensaje("%s is busy talking to a comrade." % nombre, 2.0)
		return
	if enfadado:
		var frase := "Stay away from me." if caracter != "hostil" else "I've got nothing to say to you."
		decir(frase, 2.5)
		if caracter != "hostil":
			huir_de_ti()
		return
	if estado == "huir":
		return
	if remoto:
		Red.extra.gente.pedir_charla(self)  # el anfitrión da el turno: abrir_charla_de_red
		return
	ocupado_con = 1
	if Red.activa():
		jugador = mundo.jugador
	if estado == "dormir":
		_levantarse()
		decir("Huh? What's going on? ...Oh, it's you.", 2.0)
	estado = "hablando"
	ruta.clear()
	var ventana: CanvasLayer = load("res://scripts/ventana_dialogo.gd").new()
	principal.add_child(ventana)
	ventana.abrir(principal, self)


## Dice una frase suelta (sale abajo, como los mensajes del juego).
func decir(frase: String, segundos := 3.0) -> void:
	if Red.activa():
		Red.extra.gente.dice(self, frase, segundos)
	decir_aqui(frase, segundos)


func decir_aqui(frase: String, segundos: float) -> void:
	var oigo := true  # en compañía, solo si está cerca o si va conmigo
	if Red.activa() and mundo and mundo.jugador:
		oigo = (aliado and lider == Red.mi_id()) or global_position.distance_to(mundo.jugador.global_position) < 18.0
	if mundo and oigo:
		mundo.mostrar_mensaje(nombre.to_upper() + ": «" + frase + "»", segundos)
	if burbuja:
		burbuja.text = frase
		burbuja.visible = true
		_tiempo_burbuja = segundos


## Le has dado algo o se viene contigo: unos saltitos de alegría.
func alegrarse() -> void:
	_contar("alegria")
	_alegria = 1.2


## Le has amenazado: levanta las manos.
func asustarse() -> void:
	_contar("susto")
	_susto = 1.5


## Cuando llegas cerca, te saluda (según lo que se fíe de ti).
func _saludar_si_llegas(cerca_jugador: float) -> void:
	if cerca_jugador > 9.0:
		_lejos_antes = true
		return
	if not _lejos_antes or cerca_jugador > 6.0 or estado in ["huir", "hablando"]:
		return
	_lejos_antes = false
	if enfadado:
		decir(["Stay away from me.", "Don't come any closer."][randi() % 2], 2.0)
		return
	if confianza >= 40:
		decir(["Hey! Over here!", "Good to see you!", "Hi there, friend!"][randi() % 3], 2.0)
		_saludo = 1.6
		Red.extra.gente.gesto(self, "saludo")
	elif confianza >= 0:
		decir(["Hello...", "Oh. Hi.", "Who's there?"][randi() % 3], 2.0)
		_saludo = 1.0
	else:
		decir(["What do you want?", "Keep your distance."][randi() % 2], 2.0)


## Se acaba la conversación: vuelve a lo suyo (se queda un momento mirándote).
func terminar_charla() -> void:
	if remoto and hablo_yo:
		charla_cambio()
		hablo_yo = false
		Red.extra.gente.fin_charla(self)
	ocupado_con = 0
	if estado == "hablando":
		estado = "mirar"
		pausa = 1.5


## Sale corriendo lejos de ti (si le has amenazado).
func huir_de_ti() -> void:
	estado = "huir"
	if remoto:
		_contar("huir")
		return
	var lejos := global_position + (global_position - jugador.global_position).normalized() * 12.0
	_ir_a(_sitio_libre_cerca(lejos, 3))
	espera_ruta = 4.0


func _physics_process(delta: float) -> void:
	if mundo == null or muerto:
		return
	if cargado_por != null:
		if herido and not remoto:
			_desangrarse(delta)
		return
	if herido and not remoto:
		_estar_herido(delta)
		return
	if remoto:
		_seguir_red(delta)
		return
	if Red.activa():
		_elegir_jugador(delta)
	if aliado:
		_pensar_aliado(delta)
		return
	if _junta_pasos():
		return
	delta *= _pasos_juntos
	espera_ruta -= delta
	var cerca_jugador := global_position.distance_to(jugador.global_position)
	etiqueta.visible = global_position.distance_to(mundo.jugador.global_position) < 7.0
	_saludar_si_llegas(cerca_jugador)
	var infectado := _peligro_ahora(delta)

	if furia > 0.0 and not infectado:
		_perseguir_ladron(delta)
		return
	if not trabajo.is_empty() and not infectado and estado not in ["hablando", "mirar", "huir"] and mundo.reloj.fase() != "Noche":
		_moverse(_seguir_obra(delta), delta)
		_animar_justo(0.0)
		return
	if infectado:
		if estado != "huir" or espera_ruta <= 0.0:
			estado = "huir"
			var lejos := global_position + (global_position - infectado.global_position).normalized() * 9.0
			_ir_a(_sitio_libre_cerca(lejos, 3))
	elif estado == "hablando":
		pass  # quieto mientras habláis (la ventana se cierra sola si te alejas)
	elif estado == "huir" and espera_ruta <= 0.0:
		estado = "rebuscar"
		pausa = 2.0
	elif cerca_jugador < DISTANCIA_MIRAR and not jugador.get("vehiculo"):
		if estado != "mirar":
			estado = "mirar"
			pausa = 2.5
	elif mundo.reloj.fase() == "Noche" and estado != "esconderse":
		estado = "esconderse"
		_ir_a(_sitio_libre_cerca(origen, 2))

	var velocidad := 0.0
	match estado:
		"pasear":
			velocidad = VELOCIDAD_PASEO
			if ruta.is_empty():
				estado = "rebuscar"
				pausa = randf_range(3.0, 7.0)
		"rebuscar":
			pausa -= delta
			if pausa <= 0.0:
				estado = "pasear"
				_ir_a(_sitio_libre_cerca(origen, radio_paseo))
		"huir":
			velocidad = VELOCIDAD_HUIDA
		"mirar":
			pausa -= delta
			var hacia := jugador.global_position - global_position
			_mirar_hacia(hacia, delta, 5.0)
			if pausa <= 0.0 and cerca_jugador >= DISTANCIA_MIRAR:
				estado = "rebuscar"
				pausa = 1.0
		"hablando":
			_mirar_hacia(jugador.global_position - global_position, delta, 5.0)
		"esconderse":
			velocidad = VELOCIDAD_PASEO if not ruta.is_empty() else 0.0
			if mundo.reloj.fase() != "Noche":
				estado = "rebuscar"
				pausa = 1.0
	_moverse(velocidad, delta)
	_animar_justo(velocidad)


# ---------------------------------------------------------------- obras (construir y arreglar)

## Le manda hacer una obra: va al sitio, da martillazos unos segundos y al acabar llama a "al_acabar".
func encargar_obra(pos: Vector3, segundos: float, al_acabar: Callable) -> void:
	trabajo = {"pos": pos, "segundos": segundos, "al_acabar": al_acabar, "hecho": 0.0}
	_ir_a(pos)


func _seguir_obra(delta: float) -> float:
	var pos: Vector3 = trabajo["pos"]
	if _plano(global_position).distance_to(_plano(pos)) > 1.4:
		estado = "a_la_obra"
		if ruta.is_empty() or espera_ruta <= 0.0:
			_ir_a(pos)
			espera_ruta = 2.0
		return VELOCIDAD_PASEO * 1.6
	ruta.clear()
	estado = "construyendo"
	_mirar_hacia(pos - global_position, delta, 6.0)
	trabajo["hecho"] += delta
	_espera_martillo -= delta
	if _espera_martillo <= 0.0:
		_espera_martillo = 0.6
		_animar_golpe()
		load("res://scripts/3d/construccion_3d.gd").astillas(mundo, pos + Vector3(0, 0.6, 0))
	if trabajo["hecho"] >= trabajo["segundos"]:
		var acabar: Callable = trabajo["al_acabar"]
		trabajo = {}
		estado = "rebuscar" if not aliado else "vigilar"
		pausa = 2.0
		if acabar.is_valid():
			acabar.call()
	return 0.0


## Aliado que vigila tu base: arregla lo que esté roto y pone trampas de pinchos alrededor
## (unas pocas al día, con lo que va encontrando: no gasta tus materiales).
func _buscar_obras_de_aliado() -> void:
	if not trabajo.is_empty():
		return
	if _dia_obras != mundo.reloj.dia:
		_dia_obras = mundo.reloj.dia
		obras_hoy = 0
	# 1) Lo que esté dañado cerca
	for p in get_tree().get_nodes_in_group("construcciones"):
		if p.is_queued_for_deletion() or p.has_meta("refugio") or not p.danada():
			continue
		if _plano(p.global_position).distance_to(_plano(punto_guardia)) < 16.0 and absf(p.global_position.y - global_position.y) < 3.0:
			var pieza: Node3D = p
			encargar_obra(p.global_position + Vector3(0.0, 0, 0.9), 4.0, func():
				if is_instance_valid(pieza):
					pieza.reparar()
					decir("Fixed: " + String(load("res://datos/construcciones.gd").PIEZAS[pieza.pieza]["nombre"]) + ".", 2.0))
			return
	# 2) Pinchos alrededor (como mucho 4 al día)
	if obras_hoy >= 4 or global_position.y < -1.0:
		return
	for intento in 12:
		var a := randf() * TAU
		var c := Vector2i(floori(punto_guardia.x + cos(a) * 6.0), floori(punto_guardia.z + sin(a) * 6.0))
		var libre: bool = mundo.construccion_en(c) == null and mundo.puerta_en(c) == null and mundo.ventana_en(c) == null
		if mundo.rejilla.is_in_boundsv(c):
			libre = libre and mundo.casilla_de_fuera_libre(c)
		elif mundo.mundo_grande and mundo.mundo_grande.bioma(c.x + 0.5, c.y + 0.5) == "lago":
			libre = false
		if libre:
			obras_hoy += 1
			var casilla := c
			encargar_obra(Vector3(c.x + 0.5, 0, c.y + 1.4), 5.0, func():
				if mundo.construccion_en(casilla) == null:
					mundo.crear_construccion("pinchos", casilla, true)
					decir("I've set some spikes around here. Let them come.", 2.5))
			return


# ---------------------------------------------------------------- ladrones

## Te ha pillado robándole: se enfada y va a por ti un rato.
func pillado_robando(ladron: Node3D) -> void:
	jugador = ladron
	_levantarse()
	enfadado = true
	confianza = maxi(-100, confianza - 60)
	furia = 20.0
	trabajo = {}
	if aliado:
		dejar_de_ser_aliado()  # se acabó ir juntos
	decir(["THIEF! That's mine!", "Put that down right now!", "I'm going to smash your face in!"][randi() % 3], 3.0)


## Le has disparado (o le ha dado una bala tuya). Un aliado perdona la primera; a la segunda se va, y según cómo sea
## te planta cara o huye. Los que lo ven dejan de fiarse de ti. Decide el anfitrión.
func recibir_golpe(dano: float, desde: Vector3, quien: Node3D = null) -> void:
	if muerto:
		return
	_golpe_desde = desde
	_parpadeo_rojo()
	if remoto:
		Red.extra.gente.disparo(self, dano, desde)
		return
	salud -= dano
	jugador = quien if quien else mundo.jugador
	if salud <= 0.0 and _caer_herido():
		confianza = maxi(-100, confianza - 30)
		enfadado = enfadado or not aliado
		return
	if salud <= 0.0:
		for s in get_tree().get_nodes_in_group("supervivientes"):
			if s != self and not s.muerto and s.global_position.distance_to(global_position) < 25.0:
				s.confianza = maxi(-100, s.confianza - 35)
				s.decir("%s! You killed %s!" % [["Murderer", "Butcher", "Monster"][randi() % 3], nombre], 3.0)
				if s.aliado and s.confianza < 20:
					s.dejar_de_ser_aliado()
		_morir()
		return
	if herido or cargado_por != null:
		return
	_levantarse()
	trabajo = {}
	_tiros += 1
	confianza = maxi(-100, confianza - 30)
	if aliado and _tiros < 2:
		decir(["Hey! I'm on YOUR side!", "Ow! Watch where you're aiming, comrade!", "That was me! Friendly fire isn't friendly!"][randi() % 3], 3.0)
		return
	enfadado = true
	if aliado:
		dejar_de_ser_aliado()
	if caracter != "amable" and salud > SALUD_HUIR:
		furia = 20.0
		decir(["You'll pay for that!", "So that's how it is? Come here!", "Traitor!"][randi() % 3], 3.0)
	else:
		huir_de_ti()
		decir(["Don't shoot! Please!", "You're insane! Stay away!", "Help! They're shooting at me!"][randi() % 3], 3.0)


func _perseguir_ladron(delta: float) -> void:
	furia -= delta
	espera_golpe -= delta
	var d := _plano(global_position).distance_to(_plano(jugador.global_position))
	var velocidad := 0.0
	if d > 30.0 or absf(jugador.global_position.y - global_position.y) > 3.6 or _jugador_muerto():
		furia = 0.0
	elif d > 1.4 and not (atascado > 0.8 and d < 2.6):  # (si una pared no le deja llegar, te pega por encima)
		if espera_ruta <= 0.0 or ruta.is_empty():
			_ir_a(jugador.global_position)
			espera_ruta = 0.4
		velocidad = VELOCIDAD_HUIDA
	else:
		ruta.clear()
		_mirar_hacia(jugador.global_position - global_position, delta, 10.0)
		if espera_golpe <= 0.0:
			espera_golpe = 1.1
			_animar_golpe()
			if jugador == mundo.jugador:
				mundo.jugador_herido(8.0, global_position, "golpe")
			else:
				Red.herir(jugador.peer, 8.0, global_position, 0.0, "golpe")
	if furia <= 0.0:
		estado = "rebuscar"
		pausa = 2.0
		decir("...And don't let me see you around here again.", 2.5)
	atascado = atascado + delta if velocidad > 0.0 and Vector2(velocity.x, velocity.z).length() < 0.4 else 0.0
	_moverse(velocidad, delta)
	_animar_justo(velocidad)


var _peligro: Node3D = null
var _espera_peligro := 0.0

## (29/12, "guiones_justos") Lo mismo que _infectado_cerca(), pero mirando a todos 7 veces por segundo y no 60.
func _peligro_ahora(delta: float) -> Node3D:
	_espera_peligro -= delta
	if _espera_peligro > 0.0 and Ajustes.con_ahorro("guiones_justos"):
		if _peligro == null:
			return null
		if is_instance_valid(_peligro) and _es_peligro(_peligro):
			return _peligro
	_espera_peligro = randf_range(0.12, 0.17)  # (al azar: que no miren todos en el mismo paso)
	_peligro = _infectado_cerca()
	return _peligro


func _infectado_cerca() -> Node3D:
	var mejor: Node3D = null
	var dist := DISTANCIA_PELIGRO
	for e in get_tree().get_nodes_in_group("enemigos"):
		if not _es_peligro(e):
			continue
		var d := global_position.distance_to(e.global_position)
		if d < dist:
			dist = d
			mejor = e
	return mejor


## Los guardias de un grupo rival que solo vigilan su campamento no son un peligro (PS-04).
func _es_peligro(e: Node) -> bool:
	if e.get("cargado_por") != null:
		return false  # alguien lo lleva al hombro: que no se lo mate encima
	return not e.has_method("es_amenaza") or e.es_amenaza()


func _ir_a(destino: Vector3) -> void:
	objetivo = destino
	ruta = mundo.ruta(global_position, destino, false)
	if ruta.is_empty() and (aliado or not _en_el_barrio(global_position)):
		ruta = PackedVector3Array([destino])  # en el campo: en línea recta
	espera_ruta = 1.0


## Un sitio de fuera por donde se puede andar, a "radio" casillas como mucho de "centro".
func _sitio_libre_cerca(centro: Vector3, radio: int) -> Vector3:
	if not _en_el_barrio(centro):
		# En el campo: cualquier sitio que no sea agua
		for intento in 10:
			var p := centro + Vector3(randf_range(-radio, radio), 0, randf_range(-radio, radio))
			if mundo.mundo_grande == null or mundo.mundo_grande.bioma(p.x, p.z) != "lago":
				return p
		return global_position
	for intento in 20:
		var x := floori(centro.x) + randi_range(-radio, radio)
		var y := floori(centro.z) + randi_range(-radio, radio)
		if mundo.casilla_de_fuera_libre(Vector2i(x, y)):
			return Vector3(x + 0.5, 0, y + 0.5)
	return global_position


func _moverse(velocidad: float, delta: float) -> void:
	while not ruta.is_empty() and Vector2(global_position.x, global_position.z).distance_to(Vector2(ruta[0].x, ruta[0].z)) < 0.35:
		ruta.remove_at(0)
	var direccion := Vector3.ZERO
	if velocidad > 0.0 and not ruta.is_empty():
		var hacia := ruta[0] - global_position
		hacia.y = 0
		if hacia.length() > 0.05:
			direccion = hacia.normalized()
	var deseada := direccion * velocidad
	velocity = velocity.move_toward(Vector3(deseada.x, 0, deseada.z), 10.0 * delta)
	if velocity == Vector3.ZERO and global_position == _quieto_en and Ajustes.con_ahorro("suelo_recordado"):
		_quieto_hace += delta  # parado en el mismo sitio: choques y piso, 5 veces por segundo
		if _quieto_hace < 0.2:
			return
	_quieto_hace = 0.0
	var pasos := _pasos_de_ahora()
	velocity *= pasos  # (move_and_slide avanza siempre un paso de los normales)
	move_and_slide()
	velocity /= pasos
	global_position.y = MundoVivo.altura(global_position)
	_quieto_en = global_position
	if direccion != Vector3.ZERO:
		_mirar_hacia(direccion, delta, 7.0)


func _mirar_hacia(direccion: Vector3, delta: float, rapidez: float) -> void:
	if Vector2(direccion.x, direccion.z).length() < 0.01:
		return
	mirando = lerp_angle(mirando, atan2(-direccion.x, -direccion.z), 1.0 - exp(-rapidez * delta))
	modelo.rotation.y = mirando


var _quieto_en := Vector3.INF
var _quieto_hace := 0.0
var _pasos_juntos := 1.0  # cuántos pasos de física vale este
var _pasos_debe := 0
var _cuadro_movido := -1
var _juntado_en := -1

## (31/12, "paso_por_cuadro") Lo mismo que los infectados: a más de 12 m, un solo paso largo por fotograma dibujado.
func _junta_pasos() -> bool:
	_pasos_juntos = 1.0
	if Red.activa() or not Ajustes.con_ahorro("paso_por_cuadro") or global_position.distance_squared_to(jugador.global_position) < 144.0:
		_pasos_debe = 0
		return false
	var cuadro := Engine.get_process_frames()
	if cuadro == _cuadro_movido:
		_pasos_debe = mini(_pasos_debe + 1, 2)
		return true
	_cuadro_movido = cuadro
	_pasos_juntos = 1.0 + _pasos_debe
	_pasos_debe = 0
	_juntado_en = Engine.get_physics_frames()
	return false


## Los que vale el paso de ahora mismo (1 si este paso no pidió juntarlos: compañeros, encargos...).
func _pasos_de_ahora() -> float:
	return _pasos_juntos if _juntado_en == Engine.get_physics_frames() else 1.0


var _delta_animar := 1.0 / 60.0  # el tiempo que tiene que avanzar _animar
var _sin_animar := 0.0

## (29/12, "guiones_justos") Mueve el muñeco como mucho una vez por fotograma dibujado (con el juego lento
## hay varios pasos de física en cada uno) y menos veces cuanto más lejos. El tiempo saltado se junta.
var cuadro_saltado := -1  # fotograma en el que no se movió (personaje_barato.gd no copia la postura)
var _cuadro_animado := -1

func _salta_animacion(junto: float) -> bool:
	var cuadro := Engine.get_process_frames()
	if _cuadro_animado == cuadro:
		return true
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var d := cam.global_position.distance_to(global_position)
		var cada := 0.0
		if Ajustes.muy_baja:
			cada = 0.12 if d > 45.0 else (0.08 if d > 28.0 else (0.045 if d > 16.0 else 0.0))
		else:
			cada = 0.05 if d > 55.0 else (0.03 if d > 32.0 else 0.0)
		if junto < cada:
			cuadro_saltado = cuadro
			return true
	_cuadro_animado = cuadro
	cuadro_saltado = -1
	return false


func _animar_justo(velocidad: float) -> void:
	_sin_animar += get_physics_process_delta_time() * _pasos_de_ahora()
	if Ajustes.con_ahorro("guiones_justos") and _salta_animacion(_sin_animar):
		return
	_delta_animar = _sin_animar
	_sin_animar = 0.0
	_animar(velocidad)


## Andar, correr, agacharse (rebuscando o escondido) y golpear, moviendo las articulaciones.
func _animar(_velocidad: float) -> void:
	if rig.is_empty():
		return
	GestosAccion.antes(rig)
	var delta := _delta_animar
	var real := Vector2(velocity.x, velocity.z).length()
	var corre := real > 2.5
	_fase += delta * (real * (2.6 if corre else 3.4) + 0.0)
	var paso := clampf(real / 1.4, 0.0, 1.0) * (1.3 if corre else 1.0)
	var vaiven := sin(_fase) * 0.55 * paso
	var quiere_agacharse := 1.0 if estado in ["rebuscar", "esconderse", "construyendo"] else 0.0
	_agachado = move_toward(_agachado, quiere_agacharse, delta * 3.0)
	if Fisica.on("pasos"):
		# Piernas que pisan de verdad (como Guido): el ciclo avanza con lo recorrido
		if _zancada == null:
			_zancada = load("res://scripts/3d/zancada.gd").new()
			_zancada.medir(rig)
			_postura = load("res://scripts/3d/postura_natural.gd").new()
			_postura.estilo(nombre)
		# Lo que se ha movido de verdad (no lo que quería moverse)
		var delante := -modelo.global_basis.z
		delante.y = 0.0
		var movido := global_position - _pos_pasos if _pos_pasos != Vector3.INF else Vector3.ZERO
		movido.y = 0.0
		_pos_pasos = global_position
		if movido.length() > 1.0:
			movido = Vector3.ZERO  # (teletransporte)
		var avance := movido.dot(delante.normalized())
		real = movido.length() / maxf(delta, 0.001)
		var forma := "agachado" if quiere_agacharse > 0.5 else ("correr" if corre else ("andar" if real > 0.1 else "parado"))
		vaiven = _zancada.animar(delta, avance, real, real / (5.0 if corre else 2.5), forma, modelo) * 0.55 * minf(paso, 1.0)
	else:
		# (ángulos positivos: la pierna o el brazo hacia delante; la rodilla dobla hacia atrás en negativo)
		rig["muslo_izq"].rotation.x = vaiven + _agachado * 1.1
		rig["muslo_der"].rotation.x = -vaiven + _agachado * 1.1
		rig["rodilla_izq"].rotation.x = -maxf(0.0, -sin(_fase)) * 0.8 * paso - _agachado * 1.7
		rig["rodilla_der"].rotation.x = -maxf(0.0, sin(_fase)) * 0.8 * paso - _agachado * 1.7
		rig["cadera"].position.y = _alto_cadera * (1.0 - _agachado * 0.337) + absf(cos(_fase)) * 0.03 * paso
	var natural := _zancada != null and Fisica.on("pasos") and Fisica.on("andar_natural")
	var brazo := -vaiven * 0.8
	if natural:
		_postura.calcular(_zancada, delta, _zancada.amplitud * minf(paso, 1.0), corre, 0.0, _agachado)
		_postura.poner(rig, 1.0, _golpe <= 0.0)
	else:
		if _postura:
			_postura.quitar(rig)
		rig["tronco"].rotation.x = (-0.18 if corre else 0.0) - _agachado * 0.35
		rig["hombro_izq"].rotation.x = brazo
		rig["codo_izq"].rotation.x = 0.25 + (0.6 if corre else 0.15) * paso
	# Golpe (pelear o construir): el brazo derecho baja de arriba a delante
	if _golpe > 0.0:
		_golpe = maxf(0.0, _golpe - delta)
		var f := sin((1.0 - _golpe / 0.35) * PI)
		rig["hombro_der"].rotation.x = 1.9 * f
		rig["codo_der"].rotation.x = 0.4 * f
	elif not natural:
		rig["hombro_der"].rotation.x = -brazo
		rig["codo_der"].rotation.x = 0.25 + (0.6 if corre else 0.15) * paso
	# Respirar parado
	rig["pecho"].scale.y = 1.0 + sin(Time.get_ticks_msec() * 0.003) * 0.012 * (1.0 - paso)
	_animar_gestos(delta, paso)
	if natural:  # (los gestos ya han puesto hacia dónde mira)
		rig["cabeza"].rotation = _postura.cabeza + Vector3(0, _giro_cabeza, 0)
	if vicioso:
		vicioso.posar(rig, delta)
	_t_empuja -= delta
	_empuje_k = move_toward(_empuje_k, 1.0 if _t_empuja > 0.0 else 0.0, 4.8 * delta)
	if _empuje_k > 0.0:
		rig["tronco"].rotation.x = lerpf(rig["tronco"].rotation.x, -0.6, _empuje_k)
		for l in ["izq", "der"]:
			rig["hombro_" + l].rotation.x = lerpf(rig["hombro_" + l].rotation.x, 1.45, _empuje_k)
			rig["codo_" + l].rotation.x = lerpf(rig["codo_" + l].rotation.x, 0.3, _empuje_k)
	GestosAccion.superviviente(self, rig, delta)


## ¿Viene a empujar contigo? Solo si te sigue y está cerca.
func ayuda_a_empujar() -> bool:
	return aliado and orden == "seguir" and global_position.distance_to(jugador.global_position) < 15.0


## El vehículo que empuja su líder (null si ninguno). Si el líder es el jugador de otra copia, se mira
## en qué coche cercano cuenta empujando, unas pocas veces por segundo.
func _lo_que_empuja() -> Node3D:
	if jugador == mundo.jugador:
		return jugador.empuja_a if is_instance_valid(jugador.empuja_a) else null
	var ahora := Time.get_ticks_msec()
	if ahora >= _mira_empuje:
		_mira_empuje = ahora + 200
		_empuja_lider = null
		for v in get_tree().get_nodes_in_group("vehiculos"):
			if "empujan" in v and v.empujan.has(jugador.peer) \
					and v.global_position.distance_squared_to(jugador.global_position) < 100.0:
				_empuja_lider = v
				break
	return _empuja_lider if is_instance_valid(_empuja_lider) else null


## Se pone en la otra punta del paragolpes y empuja mientras tú empujas.
func _empujar(v: Node3D, delta: float) -> float:
	var punto: Vector3 = AVERIAS.puesto_de_ayuda(v, jugador.global_position)
	var d := Vector2(punto.x - global_position.x, punto.z - global_position.z).length()
	if d < (1.0 if _t_empuja > 0.0 else 0.55):
		_t_empuja = 0.3
		var s: float = AVERIAS.lado(v, jugador.global_position)
		ruta = PackedVector3Array([punto]) if d > 0.35 else PackedVector3Array()
		_mirar_hacia(-v.global_basis.z * s, delta, 12.0)
		if v.empujan.has(Red.mi_id() if jugador == mundo.jugador else jugador.peer) and s != 0.0:
			v.empujar_con(get_instance_id(), s)
			return VELOCIDAD_ANDAR_ALIADO if d > 0.35 else 0.0
		return 0.0
	if d < 4.0:
		ruta = PackedVector3Array([punto])
	elif espera_ruta <= 0.0 or ruta.is_empty():
		_ir_a(punto)
		espera_ruta = 0.5
	return VELOCIDAD_CORRER_ALIADO if d > 4.0 else VELOCIDAD_ANDAR_ALIADO


## Gestos (P3-56): mirarte, saludar con la mano, hablar con las manos, brazos cruzados,
## saltitos de alegría y manos en alto si le asustas.
func _animar_gestos(delta: float, paso: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	if _tiempo_burbuja > 0.0:
		_tiempo_burbuja -= delta
		if _tiempo_burbuja <= 0.0:
			burbuja.visible = false
	# La cabeza se gira hacia ti si estás cerca (sin pasarse: como mucho un poco más de 60°)
	var objetivo_cabeza := 0.0
	if jugador and global_position.distance_to(jugador.global_position) < 7.0 and paso < 0.5:
		var hacia := jugador.global_position - global_position
		var local := modelo.global_basis.inverse() * hacia
		objetivo_cabeza = clampf(atan2(-local.x, -local.z), -1.1, 1.1)
	_giro_cabeza = lerpf(_giro_cabeza, objetivo_cabeza, 1.0 - exp(-6.0 * delta))
	rig["cabeza"].rotation.y = _giro_cabeza
	rig["cabeza"].rotation.x = 0.0
	if aliado or paso > 0.5 or _golpe > 0.0:
		return
	# Saludo: el brazo derecho arriba, moviendo la mano
	if _saludo > 0.0:
		_saludo -= delta
		rig["hombro_der"].rotation.x = 2.6
		rig["hombro_der"].rotation.z = 0.35
		rig["codo_der"].rotation.x = 0.4 + sin(t * 14.0) * 0.35
		return
	if not (_postura and Fisica.on("andar_natural")):
		rig["hombro_der"].rotation.z = 0.0
	# Manos en alto (asustado)
	if _susto > 0.0:
		_susto -= delta
		for lado in ["_izq", "_der"]:
			rig["hombro" + lado].rotation.x = 2.7
			rig["codo" + lado].rotation.x = 0.6
		return
	# Saltitos de alegría
	if _alegria > 0.0:
		_alegria -= delta
		rig["cadera"].position.y = _alto_cadera + absf(sin(t * 12.0)) * 0.1
		rig["hombro_izq"].rotation.x = 2.2
		rig["hombro_der"].rotation.x = 2.2
		return
	# Hablando contigo: mueve las manos y asiente de vez en cuando
	if estado == "hablando":
		rig["hombro_izq"].rotation.x = 0.5 + sin(t * 2.3) * 0.25
		rig["codo_izq"].rotation.x = 1.1 + sin(t * 3.1) * 0.3
		rig["hombro_der"].rotation.x = 0.35 + sin(t * 1.7 + 1.0) * 0.2
		rig["codo_der"].rotation.x = 0.9 + sin(t * 2.6 + 2.0) * 0.25
		rig["cabeza"].rotation.x = maxf(0.0, sin(t * 2.0)) * 0.12
		return
	# Brazos cruzados: enfadado contigo, o no se fía y estás cerca
	if jugador and (enfadado or confianza < 0) and global_position.distance_to(jugador.global_position) < 6.0:
		for lado in ["_izq", "_der"]:
			rig["hombro" + lado].rotation.x = 0.7
			rig["codo" + lado].rotation.x = 1.7
		rig["gestos_cruza"] = Engine.get_physics_frames()
		rig["hombro_izq"].rotation.y = 0.5
		rig["hombro_der"].rotation.y = -0.5
		return
	rig["hombro_izq"].rotation.y = 0.0
	rig["hombro_der"].rotation.y = 0.0



func _en_el_barrio(p: Vector3) -> bool:
	return mundo.rejilla.is_in_boundsv(Vector2i(floori(p.x), floori(p.z)))


# ---------------------------------------------------------------- aliado (PS-03)

## Ahora va contigo: te sigue, te ayuda a pelear y, si se lo pides, vigila un sitio.
func hacerse_aliado() -> void:
	_contar("aliarse")
	lider = Red.mi_id() if Red.activa() else 1
	aliado = true
	orden = "seguir"
	estado = "seguir"
	ruta.clear()
	_rotular()
	# En el campo, el mundo borra a la gente de las parcelas que quedan lejos: a un aliado no
	if mundo.get("mundo_grande") != null:
		for c in mundo.mundo_grande.gente:
			(mundo.mundo_grande.gente[c] as Array).erase(self)


## Deja de ir contigo y vuelve a buscarse la vida por aquí cerca.
func dejar_de_ser_aliado() -> void:
	_contar("separarse")
	_levantarse()
	cama = null
	aliado = false
	estado = "rebuscar"
	pausa = 2.0
	origen = global_position
	ruta.clear()
	_rotular()


func seguirte() -> void:
	_contar("seguir")
	lider = Red.mi_id() if Red.activa() else 1
	_levantarse()
	cama = null
	orden = "seguir"
	estado = "seguir"
	ruta.clear()
	_rotular()


## Se queda vigilando el sitio donde está ahora (por ejemplo, tu base).
func vigilar_aqui() -> void:
	_contar("vigilar")
	lider = Red.mi_id() if Red.activa() else 1
	orden = "vigilar"
	_rotular()
	punto_guardia = Vector3(global_position.x, 0, global_position.z)
	estado = "vigilar"
	pausa = 2.0
	ruta.clear()
	_dia_base = mundo.reloj.dia  # la primera vez come y trae cosas mañana


func _pensar_aliado(delta: float) -> void:
	espera_ruta -= delta
	espera_golpe -= delta
	espera_aviso -= delta
	var dist_jugador := _plano(global_position).distance_to(_plano(jugador.global_position))
	etiqueta.visible = _plano(global_position).distance_to(_plano(mundo.jugador.global_position)) < 25.0
	_recibir_mordiscos(delta)
	if muerto:
		return
	var peligro := _peligro_ahora(delta)
	if salud < 100.0 and peligro == null:
		salud = minf(100.0, salud + RECUPERA_POR_SEGUNDO * delta)
	var velocidad := 0.0
	if estado == "hablando":
		ruta.clear()
		_mirar_hacia(jugador.global_position - global_position, delta, 5.0)
	elif salud < SALUD_HUIR and peligro:
		# Muy herido: se aparta de los infectados hasta recuperarse un poco
		_levantarse()
		if estado != "huir" or espera_ruta <= 0.0:
			estado = "huir"
			var lejos := global_position + (global_position - peligro.global_position).normalized() * 8.0
			_ir_a(_sitio_libre_cerca(lejos, 2))
			espera_ruta = 1.5
		velocidad = VELOCIDAD_CORRER_ALIADO
	else:
		var centro := punto_guardia if orden == "vigilar" else jugador.global_position
		var radio := RADIO_VIGILAR if orden == "vigilar" else RADIO_AYUDA
		var enemigo := _enemigo_a_por_el(centro, radio)
		if enemigo:
			if estado in ["dormir", "a_la_cama"]:
				_levantarse()
				decir("Get up! Infected!", 2.5)
			velocidad = _pelear(enemigo, delta)
		elif orden == "vigilar":
			if estado == "dormir":
				_dormir(delta)
				return  # tumbado en la cama: ni se mueve ni se anima
			if _dia_base != mundo.reloj.dia and mundo.reloj.fase() in ["Amanecer", "Día"]:
				_rutina_de_la_manana()
			var de_noche: bool = mundo.reloj.fase() in ["Anochecer", "Noche"]
			_espera_obras -= delta
			_espera_noche -= delta
			if _espera_noche <= 0.0 and trabajo.is_empty():
				_espera_noche = 4.0
				if de_noche:
					_preparar_la_noche()
				else:
					_ya_esta_noche.clear()
			if _espera_obras <= 0.0 and trabajo.is_empty():
				_espera_obras = 20.0
				_buscar_obras_de_aliado()
			if not trabajo.is_empty():
				velocidad = _seguir_obra(delta)
			elif mundo.reloj.fase() == "Noche" and _cama_libre():
				# Antes de acostarse, deja cerradas las puertas y encendidas las lámparas
				if _preparar_la_noche():
					velocidad = _seguir_obra(delta)
				else:
					velocidad = _ir_a_la_cama(delta)
			else:
				velocidad = _vigilar(delta)
		elif ayuda_a_empujar() and _lo_que_empuja() != null:
			velocidad = _empujar(_lo_que_empuja(), delta)
		else:
			velocidad = _seguir(dist_jugador, delta)
	_moverse(velocidad, delta)
	_animar_justo(velocidad)


## El infectado al que va a atacar: el más cercano a ti (o al sitio que vigila), si está a tiro.
func _enemigo_a_por_el(centro: Vector3, radio: float) -> Node3D:
	if is_instance_valid(enemigo_objetivo) and enemigo_objetivo.is_in_group("enemigos") and enemigo_objetivo.get("cargado_por") == null \
			and _plano(enemigo_objetivo.global_position).distance_to(_plano(centro)) < radio + 4.0:
		return enemigo_objetivo
	enemigo_objetivo = null
	var mejor := radio
	for e in get_tree().get_nodes_in_group("enemigos"):
		if absf(e.global_position.y - global_position.y) > 3.0 or not _es_peligro(e):
			continue  # está en el búnker (o él está arriba), o es un rival que solo vigila
		var d := _plano(e.global_position).distance_to(_plano(centro))
		if d < mejor and _plano(e.global_position).distance_to(_plano(global_position)) < radio + 8.0:
			mejor = d
			enemigo_objetivo = e
	return enemigo_objetivo


func _pelear(enemigo: Node3D, delta: float) -> float:
	if estado != "pelear":
		estado = "pelear"
		# Si vigila y tú estás lejos, te avisa
		if orden == "vigilar" and espera_aviso <= 0.0 and global_position.distance_to(jugador.global_position) > 15.0:
			if enemigo.is_in_group("rivales"):
				decir("%s are attacking us! I'm holding on as best I can!" % enemigo.nombre_grupo().to_lower(), 3.5)
			else:
				decir("Infected incoming! I'm holding them back!", 3.5)
			espera_aviso = 40.0
	var d := _plano(global_position).distance_to(_plano(enemigo.global_position))
	if d > ALCANCE_GOLPE:
		if d < 4.0:
			ruta = PackedVector3Array([enemigo.global_position])  # ya está al lado: va derecho
		elif espera_ruta <= 0.0 or ruta.is_empty():
			_ir_a(enemigo.global_position)
			espera_ruta = 0.5
		return VELOCIDAD_CORRER_ALIADO if d > 4.0 else VELOCIDAD_ANDAR_ALIADO
	ruta.clear()
	_mirar_hacia(enemigo.global_position - global_position, delta, 12.0)
	if espera_golpe <= 0.0:
		espera_golpe = ESPERA_GOLPE_ALIADO
		_animar_golpe()
		enemigo.recibir_golpe(DANO_ALIADO, global_position)
	return 0.0


func _seguir(dist: float, delta: float) -> float:
	# Si vas en coche o en bici, o estás en el búnker, te espera donde está
	var viajas: bool = jugador.get("vehiculo") != null if jugador != mundo.jugador else mundo.get("coche_actual") or mundo.get("bici_actual")
	if viajas or absf(jugador.global_position.y - global_position.y) > 3.6:
		estado = "esperar"
		ruta.clear()
		return 0.0
	if dist > DISTANCIA_TELETRANSPORTE or (atascado > 4.0 and dist > 6.0):
		_ponerse_junto_a_ti()
		return 0.0
	if absf(jugador.global_position.y - global_position.y) > 1.0:
		dist = maxf(dist, DISTANCIA_SEGUIR + 1.5)  # estás en otro piso: sube o baja contigo
	if estado != "acercarse" and dist > DISTANCIA_SEGUIR + 1.0:
		estado = "acercarse"
	if estado == "acercarse":
		if dist <= DISTANCIA_SEGUIR:
			estado = "seguir"
			ruta.clear()
			atascado = 0.0
			return 0.0
		if Vector2(velocity.x, velocity.z).length() < 0.4:
			atascado += delta
		else:
			atascado = 0.0
		if espera_ruta <= 0.0 or ruta.is_empty():
			_ir_a(jugador.global_position)
			espera_ruta = 0.6
		return VELOCIDAD_CORRER_ALIADO if dist > 7.0 else VELOCIDAD_ANDAR_ALIADO
	estado = "seguir"
	_mirar_hacia(jugador.global_position - global_position, delta, 3.0)
	return 0.0


func _vigilar(delta: float) -> float:
	var d := _plano(global_position).distance_to(_plano(punto_guardia))
	if d > 5.0:
		if estado != "volver" or espera_ruta <= 0.0 or ruta.is_empty():
			estado = "volver"
			_ir_a(punto_guardia)
			espera_ruta = 1.5
		return VELOCIDAD_ANDAR_ALIADO
	if estado == "vigilar_paseo":
		if ruta.is_empty():
			estado = "vigilar"
			pausa = randf_range(3.0, 7.0)
		return VELOCIDAD_PASEO
	if estado != "vigilar":
		estado = "vigilar"
		pausa = randf_range(2.0, 5.0)
	pausa -= delta
	if pausa <= 0.0:
		estado = "vigilar_paseo"
		_ir_a(punto_guardia + Vector3(randf_range(-3.0, 3.0), 0, randf_range(-3.0, 3.0)))
	return 0.0


## Se pone a tu lado de golpe (si se ha quedado muy atrás o atascado).
func _ponerse_junto_a_ti() -> void:
	var j := jugador.global_position
	var m: float = jugador.mirando if jugador == mundo.jugador else jugador._mirando
	var detras := Vector3(sin(m), 0, cos(m))
	for lado in [detras, detras.rotated(Vector3.UP, 1.2), detras.rotated(Vector3.UP, -1.2), -detras]:
		var p: Vector3 = j + lado * (1.6 if j.y < 1.0 else 0.7)  # (en un piso de arriba, bien pegado a ti)
		p.y = 0.0 if j.y < 1.0 else j.y
		var casilla := Vector2i(floori(p.x), floori(p.z))
		if mundo.rejilla.is_in_boundsv(casilla) and mundo.rejilla.is_point_solid(casilla):
			continue
		global_position = p
		break
	ruta.clear()
	velocity = Vector3.ZERO
	atascado = 0.0
	estado = "seguir"


## Los infectados que tiene pegados le hacen daño.
func _recibir_mordiscos(delta: float) -> void:
	espera_mordisco -= delta
	if espera_mordisco > 0.0:
		return
	var cuantos := 0
	for e in get_tree().get_nodes_in_group("enemigos"):
		if absf(e.global_position.y - global_position.y) < 3.0 and _plano(e.global_position).distance_to(_plano(global_position)) < 1.3 and _es_peligro(e):
			cuantos += 1
	if cuantos == 0:
		return
	espera_mordisco = 1.1
	salud -= DANO_MORDISCO * cuantos
	_parpadeo_rojo()
	if salud <= 0.0 and not _caer_herido():
		_morir()


func _morir() -> void:
	if cargado_por != null:
		mundo.modulo("cargar").soltar_a(self)
	herido = false
	Red.extra.gente.gesto(self, "muere")
	muerto = true
	aliado = false
	set_physics_process(false)
	remove_from_group("supervivientes")
	remove_from_group("interactuables")
	etiqueta.visible = false
	if mundo:
		mundo.mostrar_mensaje("%s has died." % nombre, 4.0)
	collision_layer = 0
	var cuerpo: Node3D = preload("res://scripts/3d/caido.gd").poner(self, modelo, rig, hash(nombre), false)
	cuerpo.caer(cuerpo.lado_de(_golpe_desde))
	var t := create_tween()
	t.tween_interval(30.0)
	t.tween_callback(queue_free)


# ---------------------------------------------------------------- herido en el suelo (CG-01)

## Se queda sin salud: los aliados siempre, y los demás seis de cada diez veces, caen heridos en vez de morir.
## Rematarlo en el suelo sí lo mata. (Interruptor "heridos".)
func _caer_herido() -> bool:
	if herido or not Fisica.on("heridos") or salud < -40.0 or (not aliado and randf() > 0.6):
		return false
	_levantarse()
	herido = true
	estado = "herido"
	salud = SALUD_HERIDO
	furia = 0.0
	trabajo = {}
	ruta.clear()
	velocity = Vector3.ZERO
	_sangra = SE_DESANGRA
	liberar()
	GestosAccion.cortar(rig)
	if cargado_por == null:
		_postura_herido()
	etiqueta.text = nombre + " · wounded"
	mundo.mostrar_mensaje("%s is down! Carry them somewhere quiet, comrade." % nombre, 4.0)
	return true


func _estar_herido(delta: float) -> void:
	estado = "herido"
	velocity = Vector3.ZERO
	etiqueta.visible = global_position.distance_to(mundo.jugador.global_position) < (25.0 if aliado else 7.0)
	_postura_herido()
	_mira_peligro -= delta
	if _mira_peligro <= 0.0:
		_mira_peligro = 0.5
		_en_peligro = _infectado_cerca() != null
	if _en_peligro:
		_desangrarse(delta)
		return
	salud = minf(SE_LEVANTA, salud + 0.6 * delta)  # tranquilo, se recupera solo
	if salud >= SE_LEVANTA:
		_recuperarse()


func _desangrarse(delta: float) -> void:
	_sangra -= delta
	if _sangra <= 0.0:
		_morir()


func _recuperarse() -> void:
	herido = false
	modelo.rotation = Vector3(0, mirando, 0)  # (sin tocar la escala: en las aldeas hay gente más alta y más baja)
	modelo.position = Vector3.ZERO
	estado = "vigilar" if aliado else "rebuscar"
	pausa = 2.0
	_rotular()
	decir("I'm up. The five-year plan continues.", 3.0)


func _postura_herido() -> void:
	modelo.rotation = Vector3(PI / 2.0, mirando, 0)
	modelo.position = Vector3(0, ALTO_TUMBADO, 0)
	if rig.is_empty():
		return
	var t := Time.get_ticks_msec() * 0.001
	var quejido := sin(t * 1.7) * 0.06
	rig["cadera"].position.y = _alto_cadera
	rig["tronco"].rotation = Vector3.ZERO
	rig["cabeza"].rotation = Vector3(0.1, sin(t * 0.6) * 0.35, 0)
	rig["muslo_izq"].rotation = Vector3(0.75 + quejido, 0, 0)  # una pierna encogida y una mano en la barriga
	rig["rodilla_izq"].rotation = Vector3(-1.35, 0, 0)
	rig["muslo_der"].rotation = Vector3(0.05, 0, 0)
	rig["rodilla_der"].rotation = Vector3(-0.1, 0, 0)
	rig["hombro_der"].rotation = Vector3(0.5, 0, 0)
	rig["codo_der"].rotation = Vector3(1.5 + quejido, 0, 0)
	rig["hombro_izq"].rotation = Vector3(0.1, 0, 0.5)
	rig["codo_izq"].rotation = Vector3(0.3, 0, 0)


## Una venda (E) lo pone de pie al momento.
func _vendar() -> void:
	var venda := "Stickov Bandage"
	if mundo.mochila.cantidad(venda) <= 0:
		mundo.mostrar_mensaje("No bandages. Carry %s somewhere quiet to recover." % nombre, 3.0)
		return
	mundo.mochila.quitar(venda, 1)
	if remoto:
		Red.extra.gente.orden(self, "curar")
	else:
		curado()


func curado() -> void:
	if not herido:
		return
	salud = 45.0
	confianza = mini(100, confianza + 25)
	enfadado = false
	_recuperarse()


## Quien lo llevaba al hombro lo ha dejado en el suelo.
func al_bajarlo(quien: Node3D, peleaba: bool) -> void:
	if muerto:
		return
	if herido:
		estado = "herido"
		if _infectado_cerca() == null and not _agradecido:
			_agradecido = true
			confianza = mini(100, confianza + 15)
			decir("You carried me. I'll put it in the report, comrade.", 3.0)
		return
	_rotular()
	estado = "vigilar" if aliado else "rebuscar"
	pausa = 1.5
	if aliado and orden == "vigilar":
		punto_guardia = global_position  # se queda de guardia donde lo dejas
	if not peleaba or quien == null:
		return
	jugador = quien
	if caracter == "amable" or salud <= SALUD_HUIR:
		huir_de_ti()
	else:
		enfadado = true
		furia = 12.0


## El golpe: el brazo derecho (y un empujón hacia delante).
func _animar_golpe() -> void:
	Red.extra.gente.gesto(self, "golpe")
	_golpe = 0.35
	var delante := Vector3(-sin(mirando), 0, -cos(mirando)) * 0.2
	var t := create_tween()
	t.tween_property(modelo, "position", delante, 0.1)
	t.tween_property(modelo, "position", Vector3.ZERO, 0.25)


func _parpadeo_rojo() -> void:
	if not muerto and salud > 0.0 and estado != "dormir":
		GestosAccion.golpeado(rig)
	var rojo: StandardMaterial3D = load("res://scripts/3d/enemigo_3d.gd").material_rojo()  # uno para todos
	var piezas := modelo.find_children("*", "MeshInstance3D", true, false)
	for p in piezas:
		p.material_overlay = rojo
	await get_tree().create_timer(0.12).timeout
	for p in piezas:
		if is_instance_valid(p):
			p.material_overlay = null


func _plano(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


## Para guardar la partida.
func datos_aliado() -> Dictionary:
	return {"nombre": nombre, "pos": global_position, "orden": orden, "guardia": punto_guardia,
		"salud": salud, "confianza": confianza, "ayudado": ayudado, "dia_base": _dia_base, "herido": herido}


## Al cargar la partida: vuelve a poner a un aliado (lo busca por su nombre o lo crea).
static func poner_aliado(el_mundo: Node, d: Dictionary) -> void:
	var s = null
	for otro in el_mundo.get_tree().get_nodes_in_group("supervivientes"):
		if otro.nombre == d["nombre"]:
			s = otro
	if s == null:
		var persona := {}
		for p in load("res://datos/supervivientes.gd").todos():
			if p["nombre"] == d["nombre"]:
				persona = p
		if persona.is_empty():
			return
		s = CharacterBody3D.new()
		s.set_script(load(persona.get("guion", "res://scripts/3d/superviviente_3d.gd")))
		s.position = d["pos"]
		s.mundo = el_mundo
		s.jugador = el_mundo.jugador
		s.nombre = persona["nombre"]
		s.ropa = persona["ropa"]
		s.pantalon = persona["pantalon"]
		s.sin_gafas = not persona["gafas"]
		s.frases = persona["frases"]
		el_mundo.add_child(s)
	s.global_position = d["pos"]
	s.confianza = d.get("confianza", 50)
	s.ayudado = d.get("ayudado", true)
	s.salud = d.get("salud", 100.0)
	s.hacerse_aliado()
	if d.get("orden", "seguir") == "vigilar":
		s.orden = "vigilar"
		s.punto_guardia = d["guardia"]
		s.estado = "volver"
		s._dia_base = d.get("dia_base", el_mundo.reloj.dia)
	if d.get("herido", false):
		s.salud = 0.0
		s._caer_herido()


# ---------------------------------------------------------------- la base (PS-05)

## Cada mañana, si vigila tu base: come del almacén y deja lo que ha encontrado por ahí.
func _rutina_de_la_manana() -> void:
	_dia_base = mundo.reloj.dia
	var caja: Node3D = mundo.almacen_cerca(punto_guardia, RADIO_BASE)
	var cerca := _plano(global_position).distance_to(_plano(jugador.global_position)) < 40.0
	if caja == null:
		if not _avisado_sin_almacen and cerca:
			_avisado_sin_almacen = true
			decir("If you put a storage chest in the base (B), I'll keep whatever I find in it.", 4.0)
		return
	# 1) Desayuno: 1 lata y 1 agua
	var lata: int = mundo.almacen_sacar("l", 1)
	var agua: int = mundo.almacen_sacar("a", 1)
	var frase := ""
	if lata > 0 and agua > 0:
		salud = 100.0
		confianza = mini(100, confianza + 2)
		mundo.almacen_nota("%s had breakfast (1 can and 1 water)" % nombre)
	else:
		confianza = maxi(-100, confianza - 5)
		salud = minf(salud, 70.0)
		var falta := "food or water" if lata == 0 and agua == 0 else ("food" if lata == 0 else "water")
		frase = "There's no %s left in the storage. I can't keep watch like this." % falta
		mundo.almacen_nota("%s found no %s in the storage" % [nombre, falta])
	# 2) Lo que ha encontrado rebuscando por los alrededores
	var traido := []
	for i in randi_range(2, 3):
		var a: Array = APORTES[randi() % APORTES.size()]
		var n := randi_range(a[1], a[2])
		mundo.almacen_meter(a[0], n)
		traido.append("%d %s" % [n, String(load("res://datos/objetos.gd").OBJETOS[a[0]]["nombre"])])
	mundo.almacen_nota("%s stored: %s" % [nombre, ", ".join(PackedStringArray(traido))])
	if cerca:
		decir(frase if frase != "" else "I left in the storage: %s." % ", ".join(PackedStringArray(traido)), 4.0)


## Al anochecer: cierra las puertas de la base que estén abiertas y enciende las lámparas de obra.
## Devuelve true si ha encontrado algo que hacer.
func _preparar_la_noche() -> bool:
	for p in get_tree().get_nodes_in_group("construcciones"):
		if p.is_queued_for_deletion() or p.has_meta("refugio") or absf(p.global_position.y - global_position.y) > 3.0:
			continue
		if _plano(p.global_position).distance_to(_plano(punto_guardia)) > RADIO_BASE:
			continue
		var puerta_abierta: bool = p.es_puerta() and p.abierta and _plano(p.global_position).distance_to(_plano(jugador.global_position)) > 4.0
		var lampara_apagada: bool = p.pieza == "lampara" and p.abierta
		if not (puerta_abierta or lampara_apagada) or p in _ya_esta_noche:
			continue
		_ya_esta_noche.append(p)
		var pieza: Node3D = p
		encargar_obra(_junto_a(pieza), 0.8, func():
			if not is_instance_valid(pieza) or not pieza.abierta:
				return
			if pieza.es_puerta():
				if _plano(pieza.global_position).distance_to(_plano(jugador.global_position)) > 2.0:
					pieza.usar(mundo)
					decir("I'm closing the door, night is falling.", 2.0)
			else:
				pieza.usar(mundo)
				decir("I'm turning on the lamp: that way we'll see them coming.", 2.0))
		return true
	return false


## Un sitio por donde se puede andar al lado de una pieza (para no meterse dentro de la puerta).
func _junto_a(p: Node3D) -> Vector3:
	var fuera := (_plano(punto_guardia) - _plano(p.global_position))
	var lado := Vector3(0, 0, 1) if p.a_lo_largo_x else Vector3(1, 0, 0)
	if Vector2(lado.x, lado.z).dot(fuera) < 0.0:
		lado = -lado  # del lado de dentro de la base
	return Vector3(p.global_position.x, 0, p.global_position.z) + lado * 0.8


## ¿Tiene (o encuentra) una cama libre en la base?
func _cama_libre() -> bool:
	if is_instance_valid(cama) and not cama.is_queued_for_deletion():
		return true
	cama = null
	var ocupadas := []
	for otro in get_tree().get_nodes_in_group("supervivientes"):
		if otro != self and is_instance_valid(otro.cama):
			ocupadas.append(otro.cama)
	var mejor := RADIO_BASE
	for p in get_tree().get_nodes_in_group("construcciones"):
		if p.pieza != "cama" or p.is_queued_for_deletion() or p.has_meta("refugio") or p in ocupadas:
			continue
		if absf(p.global_position.y - global_position.y) > 3.0:
			continue
		var d := _plano(p.global_position).distance_to(_plano(punto_guardia))
		if d < mejor:
			mejor = d
			cama = p
	return cama != null


func _ir_a_la_cama(delta: float) -> float:
	var d := _plano(global_position).distance_to(_plano(cama.global_position))
	if d > 1.3:
		if estado != "a_la_cama" or espera_ruta <= 0.0 or ruta.is_empty():
			estado = "a_la_cama"
			_ir_a(_junto_a(cama))
			espera_ruta = 2.0
		return VELOCIDAD_ANDAR_ALIADO * 0.6
	_tumbarse()
	return 0.0


## Se acuesta en su cama: boca arriba y estirado (en un catre corto, con las rodillas dobladas).
func _tumbarse() -> void:
	estado = "dormir"
	ruta.clear()
	velocity = Vector3.ZERO
	var almohada: Vector3 = cama.global_basis * Vector3(-1, 0, 0)  # la almohada está a la izquierda
	almohada = Vector3(almohada.x, 0, almohada.z).normalized()
	mirando = atan2(almohada.x, almohada.z)
	global_position = Vector3(cama.global_position.x, cama.global_position.y, cama.global_position.z) - almohada * (1.35 if cama.pies < 0 else 0.93)
	_postura_dormido()


func _postura_dormido() -> void:
	modelo.rotation = Vector3(PI / 2.0, mirando, 0)
	modelo.position = Vector3(0, 0.62, 0)
	if not rig.is_empty():
		if _postura:
			_postura.soltar(rig)
		var doblado: bool = is_instance_valid(cama) and cama.pies < 0
		for lado in ["izq", "der"]:
			rig["muslo_" + lado].rotation.x = 1.3 if doblado else 0.0
			rig["rodilla_" + lado].rotation.x = -2.1 if doblado else 0.0
			rig["hombro_" + lado].rotation.x = 0.15
			rig["codo_" + lado].rotation.x = 0.9
		rig["tronco"].rotation.x = 0.0
		rig["cadera"].position.y = _alto_cadera
	etiqueta.text = nombre + " · sleeping"


func _dormir(delta: float) -> void:
	salud = minf(100.0, salud + RECUPERA_POR_SEGUNDO * 3.0 * delta)
	if not is_instance_valid(cama) or cama.is_queued_for_deletion() or mundo.reloj.fase() != "Noche":
		_levantarse()
		return
	# Respira despacio
	if not rig.is_empty():
		rig["pecho"].scale.y = 1.0 + sin(Time.get_ticks_msec() * 0.0015) * 0.03


## Se levanta de la cama (si estaba acostado) y se pone de pie al lado.
func _levantarse() -> void:
	if estado != "dormir":
		if estado == "a_la_cama":
			estado = "vigilar"
		return
	estado = "vigilar"
	pausa = 1.0
	modelo.rotation = Vector3(0, mirando, 0)
	modelo.position = Vector3.ZERO
	if is_instance_valid(cama):
		global_position = _junto_a(cama)
	_rotular()


## "¿Cómo va la base?" (en la conversación): almacén, cama y defensas.
func informe_base() -> String:
	var partes := []
	if mundo.almacen_cerca(punto_guardia, RADIO_BASE) == null:
		partes.append("We have no storage. Put a storage chest here (B) and I'll keep what I find; I'll eat from it too.")
	else:
		var latas: int = mundo.almacen_cuantos("l")
		var agua: int = mundo.almacen_cuantos("a")
		var t := "The storage has %d %s and %d water." % [latas, "can" if latas == 1 else "cans", agua]
		if latas == 0 or agua == 0:
			t += " Bring food and water, or I won't have breakfast tomorrow."
		partes.append(t)
	if _cama_libre():
		partes.append("At night I sleep in my bed.")
	else:
		partes.append("There's no free bed for me: at night I stay on watch without sleeping.")
	var defensas := 0
	var rotas := 0
	for p in get_tree().get_nodes_in_group("construcciones"):
		if p.has_meta("refugio") or p.is_queued_for_deletion() or not p.bloquea() and p.pieza != "pinchos":
			continue
		if p.pieza in ["cama", "mesa", "almacen", "hoguera", "lampara"]:
			continue
		if _plano(p.global_position).distance_to(_plano(punto_guardia)) < RADIO_BASE:
			defensas += 1
			if p.danada():
				rotas += 1
	if defensas == 0:
		partes.append("And there isn't a single fence. If a horde comes, we're in trouble.")
	elif rotas > 0:
		partes.append("There are %d defences; %d are damaged, I'll fix them." % [defensas, rotas])
	else:
		partes.append("All %d defences are fine." % defensas)
	return " ".join(PackedStringArray(partes))


# ---------------------------------------------------------------- en compañía (scripts/red/red_gente.gd)

## El letrero de encima de la cabeza.
func _rotular() -> void:
	var conmigo: bool = aliado and (not Red.activa() or lider == Red.mi_id())
	etiqueta.text = nombre + (" · with you" if conmigo else (" · with a comrade" if aliado else ""))
	etiqueta.modulate = Color(0.6, 0.85, 1.0) if aliado else Color(0.85, 1.0, 0.8)


## (invitado) Lo que le pido a mi muñeco lo hace de verdad el suyo, en el ordenador del anfitrión.
func _contar(que: String) -> void:
	if remoto:
		Red.extra.gente.orden(self, que)
	elif que in ["alegria", "susto"]:
		Red.extra.gente.gesto(self, que)


## (anfitrión) A quién hace caso: a quien sigue, a quien le habla, al ladrón que persigue o al que tenga más cerca.
func _elegir_jugador(delta: float) -> void:
	_espera_jugador -= delta
	if _espera_jugador > 0.0 and is_instance_valid(jugador):
		return
	_espera_jugador = 0.5
	var con := ocupado_con if ocupado_con != 0 else (lider if aliado else 0)
	if con != 0:
		var j: Node3D = mundo.jugador if con == 1 else Red.extra.remoto(con)
		if j:
			jugador = j
			return
	if furia <= 0.0 or not is_instance_valid(jugador):
		jugador = Red.jugador_cercano(global_position)


func _jugador_muerto() -> bool:
	return mundo.supervivencia.esta_muerto if jugador == mundo.jugador else jugador.muerto


## (anfitrión) Un invitado empieza a hablar con él.
func empezar_charla(quien: int, su_jugador: Node3D) -> void:
	ocupado_con = quien
	jugador = su_jugador
	if estado == "dormir":
		_levantarse()
		decir("Huh? What's going on? ...Oh, it's you.", 2.0)
	estado = "hablando"
	ruta.clear()


## (anfitrión) Ese invitado ya no habla con él.
func liberar() -> void:
	ocupado_con = 0
	terminar_charla()


## (invitado) El anfitrión me da el turno: se abre la ventana de siempre.
func abrir_charla_de_red(d: Array, memoria: Array) -> void:
	hablo_yo = true
	confianza = d[0]
	salud = d[1]
	ayudado = d[2]
	aliado = d[3]
	orden = d[4]
	punto_guardia = d[5]
	_confianza_contada = confianza
	_salud_contada = salud
	conversacion.recordar(memoria)
	estado = "hablando"
	var ventana: CanvasLayer = load("res://scripts/ventana_dialogo.gd").new()
	mundo.add_child(ventana)
	ventana.abrir(mundo, self)


## (invitado) Después de cada respuesta: lo que ha cambiado.
func charla_cambio() -> void:
	if not remoto or not hablo_yo:
		return
	Red.extra.gente.charla_cambio(self, confianza - _confianza_contada, salud - _salud_contada)
	_confianza_contada = confianza
	_salud_contada = salud


## Se queda aquí, arregla lo roto y pone defensas (lo pides en la conversación).
func construir_aqui() -> void:
	_contar("construir")
	vigilar_aqui()
	obras_hoy = 0
	_espera_obras = 0.5


func gesto_de_red(cual: String) -> void:
	match cual:
		"golpe":
			_animar_golpe()
		"saludo":
			_saludo = 1.6
		"alegria":
			_alegria = 1.2
		"susto":
			_susto = 1.5


## (invitado) Lo que manda el anfitrión: [número, posición, mirando, estado, señales, confianza, salud, a quién sigue, orden]
func objetivo_red(d: Array) -> void:
	_red_pos = d[1]
	_red_mirando = d[2]
	_red_estado = d[3]
	if hablo_yo:
		return  # mientras hablo, lo que cuenta es lo que voy diciendo
	if d[6] < salud - 1.0 and is_inside_tree():
		_parpadeo_rojo()
	var antes := [aliado, lider]
	aliado = bool(d[4] & 1)
	enfadado = bool(d[4] & 2)
	ayudado = bool(d[4] & 4)
	confianza = d[5]
	salud = d[6]
	lider = d[7]
	orden = d[8]
	if antes != [aliado, lider]:
		_rotular()


func _seguir_red(delta: float) -> void:
	if _red_pos == Vector3.INF:
		return
	jugador = mundo.jugador
	etiqueta.visible = global_position.distance_to(jugador.global_position) < (25.0 if aliado else 7.0)
	herido = _red_estado == "herido"
	if herido:
		if estado != "herido":
			estado = "herido"
			etiqueta.text = nombre + " · wounded"
		global_position = _red_pos
		mirando = _red_mirando
		_postura_herido()
		return
	if _red_estado == "dormir":
		if estado != "dormir":
			estado = "dormir"
			etiqueta.text = nombre + " · sleeping"
		global_position = _red_pos
		mirando = _red_mirando
		_postura_dormido()
		return
	if estado in ["dormir", "herido"]:
		modelo.position = Vector3.ZERO
		modelo.rotation = Vector3.ZERO
		_rotular()
	estado = _red_estado
	var antes := global_position
	if antes.distance_to(_red_pos) > 6.0:
		global_position = _red_pos
		antes = _red_pos
	else:
		global_position = antes.lerp(_red_pos, 1.0 - exp(-9.0 * delta))
	velocity = velocity.lerp((global_position - antes) / maxf(delta, 0.001), 1.0 - exp(-10.0 * delta))
	mirando = lerp_angle(mirando, _red_mirando, 1.0 - exp(-10.0 * delta))
	modelo.rotation.y = mirando
	_animar_justo(velocity.length())
