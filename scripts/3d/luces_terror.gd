extends Node
## LUCES DE TERROR (pedido de Pablo, 19/12/2026): ambiente de película de miedo, tipo Silent Hill.
##   - Fallos: cada luz tiene su "salud". Todas están encendidas y algunas se apagan un instante
##     de vez en cuando (unas pocas veces, otras a menudo y a rachas). Unas cuantas están
##     MUY ROTAS (3 de cada 10): no alumbran, solo sueltan un chispazo de vez en cuando.
##   - Cálidas: farolas de sodio más anaranjadas, bombillas de casa más amarillas.
##   - Más luces: lámparas en la puerta de fuera de muchas casas, y al empezar algunas
##     habitaciones ya tienen la luz encendida (como si alguien se hubiera ido corriendo).
##   - Con volumen: los conos de luz se ven más en la bruma, también dentro de las casas.
##   - Luna en los charcos: charcos en la calle que reflejan la luna (y las farolas).
##   - Tensión: con infectados cerca, las luces de alrededor empiezan a fallar todas.
##   - Zumbido: las luces encendidas cercanas zumban (más las que fallan); al cortarse, el zumbido
##     calla de golpe con un "tac", y las muy rotas suenan a chispazo. Sonidos hechos por nosotros
##     con tools/sonidos_luces/hacer_sonidos_luces.py.
## Todo se prende y se apaga desde el menú F2 (un interruptor general y uno por mejora).
## Con todo apagado, las luces se ven como antes.

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const EstiloLuces = preload("res://scripts/3d/estilo_luces.gd")

enum { SANA, TIEMBLA, MUERE, ROTA }

# Colores cálidos
const COLOR_FAROLA := Color(1.0, 0.85, 0.69)  # cálida, casi blanca (Pablo, 21/12)
const COLOR_CASA := Color(1.0, 0.66, 0.36)  # bombilla vieja de filamento
const COLOR_PORCHE := Color(1.0, 0.6, 0.3)
# Cuánto se ve cada luz en la bruma (con volumen)
const BRUMA_FAROLA := 0.2  # luz en el aire (Pablo, 21/12; antes 4.5 hacía una nube)
const BRUMA_CASA := 2.6
const BRUMA_PORCHE := 3.2
const ENERGIA_PORCHE := 2.2
const ENERGIA_CASA := 1.5  # (la de luz_habitacion.gd)
const EMISION_CASA := 4.0
const DISTANCIA_TENSION := 22.0
# Cuántas luces de cada tipo (de 0 a 1). Pablo: "luces rotas 3 de 10". El resto van bien.
const ROTAS := 0.3
const MUEREN := 0.25
const TIEMBLAN := 0.25  # hasta dónde llegan los fallos por tener infectados cerca

# Interruptores (menú F2)
var nueva := true
var con_fallos := true
var con_calidas := true
var con_mas_luces := true
var con_volumen := true
var con_charcos := true
var con_tension := true
var con_zumbido := true

var mundo: Node3D
var porches: Array[OmniLight3D] = []
var charcos: Node3D
var mat_charco: ShaderMaterial
var tension := 0.0  # 0 = tranquilo, 1 = un infectado encima
var _espera_tension := 0.0
## Metros a partir de los que ya no se dibuja nada de la lámpara de un cuarto (la bombilla llega a 70)
const LAMPARA_LEJOS := 90.0
var _lista_lamparas: Array = []  # ver _lamparas()
var _casillas_vistas := -1
var _espera_lamparas := 0.0

# Sonido
const ALCANCE_SONIDO := 14.0  # metros: más lejos, las luces no se oyen
const VOCES_ZUMBIDO := 3
var _zumbidos: Array[AudioStreamPlayer3D] = []
var _luz_de_voz: Array = []  # qué luz lleva cada voz de zumbido
var _efectos: Array[AudioStreamPlayer3D] = []  # clics y chispazos
var _efecto_siguiente := 0
var _sonido_clic: AudioStream
var _sonidos_chispazo: Array[AudioStream] = []
var _brillo := {}  # luz -> [brillo ahora, tipo, posición] (lo apuntan las luces cada fotograma)
var _brillo_antes := {}
var _espera_voces := 0.0
var _ultimo_efecto := {}  # luz -> cuándo sonó su último clic o chispazo (para no saturar)
var _ultimo_efecto_total := 0.0


## Se llama después de crear el mapa y las luces de las habitaciones.
func preparar(p_mundo: Node3D) -> void:
	mundo = p_mundo
	_crear_porches()
	_crear_charcos()
	_crear_sonidos()
	# Habitaciones con la luz ya encendida al empezar (no al cargar una partida: ahí manda lo guardado)
	if not Ajustes.cargar_partida:
		var vistas := {}
		for luz in mundo.luz_de_casilla.values():
			if vistas.has(luz):
				continue
			vistas[luz] = true
			if _azar(float(luz.clave.x), float(luz.clave.y) + 0.5) < 0.4:
				luz.encendida_al_empezar = true
				if activa("mas_luces"):
					luz.encendida = true
					luz._aplicar()
	aplicar.call_deferred()  # al final: el ambiente (entorno) se crea después de las luces


func activa(cual: String) -> bool:
	return nueva and get("con_" + cual)


## Vuelve a poner colores, bruma y visibilidad según los interruptores (al cambiar uno en F2).
func aplicar() -> void:
	for f in get_tree().get_nodes_in_group("farolas"):
		EstiloLuces.farola(f)
		if activa("calidas"):
			f.light_color = COLOR_FAROLA
			var b: StandardMaterial3D = f.get_meta("bombilla")
			b.emission = COLOR_FAROLA.lightened(0.15)
		if activa("volumen"):
			f.light_volumetric_fog_energy = BRUMA_FAROLA
	for luz in mundo.luz_de_casilla.values():
		luz.luz.light_color = COLOR_CASA if activa("calidas") else luz.COLOR_LUZ
		luz.bombilla.emission = luz.luz.light_color
		luz.luz.light_volumetric_fog_energy = BRUMA_CASA if activa("volumen") else 1.0
		luz.rota = activa("fallos") and not luz.cuidada and _tipo(luz.clave.x * 1.37, luz.clave.y * 0.71, ROTAS, MUEREN, TIEMBLAN) == ROTA
		luz.brillo(1.0)
		# Encender o apagar las que esta mejora encendió al empezar (si nadie las tocó)
		if luz.encendida_al_empezar and not luz.tocada:
			luz.encendida = activa("mas_luces")
			luz._aplicar()
	for p in porches:
		p.get_parent().visible = activa("mas_luces")
		p.light_color = COLOR_PORCHE if activa("calidas") else Color(1.0, 0.82, 0.6)
		p.light_volumetric_fog_energy = BRUMA_PORCHE if activa("volumen") else 1.0
	if charcos:
		charcos.visible = activa("charcos")
	# (Los reflejos de pantalla, SSR, los maneja el suelo mojado: scripts/3d/mojado_3d.gd)


## Cuánto se deja de bruma con volumen dentro de casa con volumen (en mundo_3d.gd): con la mejora de
## volumen queda más, para que se vea el halo de la bombilla en el cuarto.
func bruma_dentro() -> float:
	return 0.6 if activa("volumen") else 0.35


## Brillo de una farola (0 apagada, 1 normal). Si la mejora está apagada, el parpadeo de antes.
func factor_farola(farola: Node3D, t: float) -> float:
	var p := farola.global_position
	var tipo := _tipo(p.x, p.z, ROTAS, MUEREN, TIEMBLAN)
	var f := _factor(tipo, _semilla(p.x, p.z), t, _tension_en(p))
	_anotar(farola, f if farola.visible else 0.0, tipo, p)
	return f


func _process(delta: float) -> void:
	if mundo == null or mundo.reloj == null:
		return
	var dia: float = mundo.reloj.luz_del_dia()
	var t := Time.get_ticks_msec() / 1000.0
	_actualizar_tension(delta)
	var yo: Vector3 = mundo.jugador.global_position
	var fallos := activa("fallos")
	# Lámparas de las habitaciones (cada una una vez: en el mapa están repetidas por casilla)
	for datos in _lamparas(delta):
		if not is_instance_valid(datos[0]) or not datos[0].encendida:
			continue
		var luz: Node3D = datos[0]
		var lejos: float = luz.pos_lampara.distance_to(yo)
		if lejos > LAMPARA_LEJOS:
			continue  # ni la luz ni la bombilla se dibujan desde aquí
		var f := 1.0
		if (fallos and not luz.cuidada) or luz.rota:
			var tipo: int = ROTA if luz.rota else datos[1]
			f = _factor(tipo, datos[2], t, _tension_en(luz.pos_lampara))
			if lejos < ALCANCE_SONIDO + 8.0:
				_anotar(luz, f, tipo, luz.pos_lampara + Vector3(0, 2.6, 0))
		luz.brillo(f)
	# Lámparas de los porches: solo de noche
	if activa("mas_luces"):
		for p in porches:
			var pos := p.global_position
			var f: float = mundo.luz_calle_encendida(pos, dia)  # de noche, o de día con el cielo oscuro
			var b: StandardMaterial3D = p.get_meta("bombilla")
			if f <= 0.03:
				if p.visible or b.emission_energy_multiplier != 0.0:
					p.visible = false
					b.emission_energy_multiplier = 0.0
				continue
			p.visible = true
			if fallos:
				var tipo := _tipo(pos.x, pos.z, ROTAS, MUEREN, TIEMBLAN)
				f *= _factor(tipo, _semilla(pos.x, pos.z), t, _tension_en(pos))
				_anotar(p, f, tipo, pos)
			p.light_energy = ENERGIA_PORCHE * f
			b.emission_energy_multiplier = 5.0 * f
	# Charcos: la luna en el agua
	if charcos and activa("charcos"):
		_actualizar_charcos(dia)
	_actualizar_sonidos(delta)


## Las lámparas del mapa sin repetir: [luz, tipo de fallo, semilla]. "luz_de_casilla" lleva la misma
## lámpara en cada casilla de su cuarto, y antes se recorría entera cada fotograma.
func _lamparas(delta: float) -> Array:
	_espera_lamparas -= delta
	if mundo.luz_de_casilla.size() != _casillas_vistas or _espera_lamparas <= 0.0:
		_casillas_vistas = mundo.luz_de_casilla.size()
		_espera_lamparas = 0.5
		_lista_lamparas.clear()
		var vistas := {}
		for luz in mundo.luz_de_casilla.values():
			if vistas.has(luz) or not is_instance_valid(luz):
				continue
			vistas[luz] = true
			var k: Vector2i = luz.clave
			_lista_lamparas.append([luz, _tipo(k.x * 1.37, k.y * 0.71, ROTAS, MUEREN, TIEMBLAN), _semilla(float(k.x), float(k.y))])
	return _lista_lamparas


# ---------------------------------------------------------------- fallos de las luces

## Qué le pasa a cada luz: lo decide su sitio (siempre igual para la misma luz).
## rotas, mueren y tiemblan son las partes (de 0 a 1) de cada tipo; el resto van bien.
func _tipo(x: float, z: float, rotas: float, mueren: float, tiemblan: float) -> int:
	var a := _azar(x * 0.913, z * 1.171)
	if a < rotas:
		return ROTA
	if a < rotas + mueren:
		return MUERE
	if a < rotas + mueren + tiemblan:
		return TIEMBLA
	return SANA


func _semilla(x: float, z: float) -> float:
	return _azar(x * 3.1, z * 2.3) * 100.0


## Número "al azar" entre 0 y 1, pero siempre el mismo para los mismos a y b.
static func _azar(a: float, b: float) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)


## Brillo de una luz en este momento según su tipo (0 = apagada, 1 = normal, algo más = chispazo).
## Como pidió Pablo: las luces están ENCENDIDAS y de vez en cuando se apagan un instante
## (unas décimas de segundo), no al revés. Solo las rotas pasan casi todo el rato apagadas.
func _factor(tipo: int, semilla: float, t: float, tension_aqui: float) -> float:
	if not activa("fallos"):
		return 1.0
	var fase := semilla * 0.37
	var f := 1.0 - 0.02 * sin(t * 31.0 + fase)  # el zumbido de la corriente
	var tramo := floorf(t / 0.07)  # trozos de 70 milisegundos: lo que dura un apagón corto
	match tipo:
		TIEMBLA:
			# Un apagón cortito cada 5-6 segundos
			if _azar(tramo, semilla) < 0.013:
				f = 0.0
		MUERE:
			# Un apagón cortito cada 1-2 s, y a ratos (medio segundo) una racha de varios seguidos
			var racha := _azar(floorf(t / 0.5), semilla + 2.0) < 0.12
			if _azar(tramo, semilla) < (0.45 if racha else 0.04):
				f = 0.0 if _azar(tramo, semilla + 5.0) < 0.7 else 0.35
		ROTA:
			# Muy rota: apagada. Cada 9-17 s suelta un chispazo (dos o tres destellos muy cortos)
			var periodo := 9.0 + fmod(semilla * 0.7, 8.0)
			var c := fposmod(t + fase * 10.0, periodo)
			f = 0.0
			if c < 0.35 and _azar(floorf(t * 30.0), semilla) < 0.35:
				f = 1.3
	# Tensión: con un infectado cerca, hasta las luces buenas se apagan a cada momento
	if tension_aqui > 0.01 and tipo != ROTA:
		var corto := floorf(t / 0.06)
		if _azar(corto, semilla + 3.1) < tension_aqui * 0.35:
			f = 0.0
	return f


## Tensión en un sitio: la del jugador, menos cuanto más lejos esté la luz de él.
func _tension_en(pos: Vector3) -> float:
	if not activa("tension") or tension <= 0.0:
		return 0.0
	var d := pos.distance_to(mundo.jugador.global_position)
	return tension * clampf(1.0 - d / DISTANCIA_TENSION, 0.0, 1.0)


## Mira cada poco lo cerca que está el infectado más cercano.
func _actualizar_tension(delta: float) -> void:
	_espera_tension -= delta
	if _espera_tension > 0.0:
		return
	_espera_tension = 0.2
	var cerca := 999.0
	var yo: Vector3 = mundo.jugador.global_position
	for e in get_tree().get_nodes_in_group("enemigos"):
		cerca = minf(cerca, (e as Node3D).global_position.distance_to(yo))
	# 4 m o menos: tensión máxima; a 18 m o más: nada
	var objetivo := clampf(1.0 - (cerca - 4.0) / 14.0, 0.0, 1.0)
	tension = lerpf(tension, objetivo, 0.35)


# ---------------------------------------------------------------- más luces: lámparas de porche

## Una lámpara encima de la puerta de fuera de algunas casas (no de todas).
func _crear_porches() -> void:
	var direcciones := [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]
	for y in mundo.MAPA.size():
		var fila: String = mundo.MAPA[y]
		for x in fila.length():
			if fila[x] != "D":
				continue
			for d in direcciones:
				var fuera: String = mundo._letra(x + d.x, y + d.y)
				var dentro: String = mundo._letra(x - d.x, y - d.y)
				if fuera in mundo.INTERIOR or fuera == "#" or not (dentro in mundo.INTERIOR):
					continue
				if _azar(x * 2.17, y * 3.31) < 0.62:  # 6 de cada 10 puertas de fuera
					_crear_porche(Vector3(x + 0.5, 0, y + 0.5), Vector3(d.x, 0, d.y))
				break


func _crear_porche(centro_puerta: Vector3, fuera: Vector3) -> void:
	var r := Node3D.new()
	mundo.add_child(r)
	r.position = centro_puerta + fuera * (mundo.GROSOR_PARED / 2.0)
	r.rotation.y = atan2(fuera.x, fuera.z)  # +Z de la lámpara mira hacia fuera
	var metal := Atrezo.color(Color(0.14, 0.13, 0.12), 0.6, 0.5)
	Atrezo.caja(r, Vector3(0.12, 0.18, 0.03), Vector3(0, 2.68, 0.015), metal)  # placa en la pared
	Atrezo.caja(r, Vector3(0.03, 0.03, 0.14), Vector3(0, 2.72, 0.08), metal)  # brazo
	Atrezo.cilindro(r, 0.07, 0.05, 0.05, Vector3(0, 2.74, 0.15), metal)  # sombrerete
	var bombilla := StandardMaterial3D.new()
	bombilla.albedo_color = Color(0.9, 0.85, 0.7)
	bombilla.emission_enabled = true
	bombilla.emission = COLOR_PORCHE
	Atrezo.esfera(r, 0.045, Vector3(0, 2.67, 0.15), bombilla)
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 2.6, 0.22)
	luz.light_color = COLOR_PORCHE
	luz.light_energy = ENERGIA_PORCHE
	luz.omni_range = 5.0
	luz.omni_attenuation = 1.3
	luz.shadow_enabled = false  # (rendimiento: hay muchas)
	luz.set_meta("bombilla", bombilla)
	Atrezo.luz_cercana(luz, 35.0, 0.0)
	r.add_child(luz)
	porches.append(luz)


# ---------------------------------------------------------------- la luna en los charcos

func _crear_charcos() -> void:
	mat_charco = ShaderMaterial.new()
	mat_charco.shader = load("res://scripts/3d/charco_luna.gdshader")
	var ruido := NoiseTexture2D.new()
	ruido.seamless = true
	ruido.width = 256
	ruido.height = 256
	var n := FastNoiseLite.new()
	n.frequency = 0.02
	ruido.noise = n
	mat_charco.set_shader_parameter("ruido", ruido)
	charcos = Node3D.new()
	charcos.name = "Charcos"
	mundo.add_child(charcos)
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE
	for y in mundo.MAPA.size():
		var fila: String = mundo.MAPA[y]
		for x in fila.length():
			var c := fila[x]
			var prob := 0.0
			var alto := 0.0
			match c:
				"=":
					prob = 0.09
					alto = 0.006
				"_":
					prob = 0.035
					alto = 0.064
				",":
					prob = 0.05
					alto = 0.008
			if prob == 0.0 or _azar(x * 0.77, y * 1.91) >= prob:
				continue
			var m := MeshInstance3D.new()
			m.mesh = plano
			m.material_override = mat_charco
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var a := _azar(x * 5.3, y * 0.37)
			var b := _azar(x * 0.11, y * 7.7)
			var tam := Vector3(lerpf(0.9, 1.9, a), 1.0, lerpf(0.7, 1.4, b))
			if c == "_":
				tam *= 0.6
			m.scale = tam
			m.rotation.y = a * TAU
			m.position = Vector3(x + 0.5 + (b - 0.5) * 0.4, alto, y + 0.5 + (a - 0.5) * 0.4)
			charcos.add_child(m)


## Hacia dónde ponemos la luna en el agua. Desde la cámara de arriba la luna de verdad casi nunca
## se vería reflejada (habría que mirar hacia ella), así que se pone donde el reflejo cae delante
## de la cámara, un poco movida hacia el lado de la luna: el disco aparece en los charcos que
## pasan por el centro de la pantalla, como en las películas.
func _actualizar_charcos(dia: float) -> void:
	var cam: Camera3D = mundo.camara
	if cam == null:
		return
	var adelante := -cam.global_basis.z
	var rebote := Vector3(adelante.x, -adelante.y, adelante.z).normalized()  # la mirada rebotada en el agua
	var real: Vector3 = mundo.luna.global_basis.z  # hacia la luna
	var lado := Vector3(real.x, 0.0, real.z)
	var dir := (rebote + lado.normalized() * 0.12 + Vector3(0, 0.1, 0)).normalized() if lado.length() > 0.01 else rebote
	mat_charco.set_shader_parameter("dir_luna", dir)
	var nubes := clampf(mundo.clima.valor("luz") * 1.4, 0.0, 1.0)
	var bajo_tierra: bool = mundo.jugador.suelo_y < -1.0
	mat_charco.set_shader_parameter("fuerza_luna", 0.0 if bajo_tierra else (1.0 - dia) * lerpf(0.25, 1.0, nubes))
	mat_charco.set_shader_parameter("lluvia", mundo.clima.valor("lluvia"))
	# Tamaño: de noche, enteros (para la luna); de día, según lo mojado que esté el suelo:
	# con sol se van secando y encogiendo hasta desaparecer
	var mojado: float = mundo.mojado.mojado if mundo.mojado else 0.0
	var tamano := clampf(maxf(1.0 - dia * 1.4, mojado * 1.5), 0.0, 1.0)
	mat_charco.set_shader_parameter("tamano", tamano)
	charcos.visible = tamano > 0.05
	# De día, el gris del cielo (el color de la niebla lejana) reflejado en el agua
	var cielo: Color = mundo.entorno.fog_light_color if mundo.entorno else Color.BLACK
	mat_charco.set_shader_parameter("color_cielo", Color(0, 0, 0) if bajo_tierra else cielo * 0.45 * dia)


# ---------------------------------------------------------------- sonido: zumbido, clics y chispazos

func _crear_sonidos() -> void:
	var bucle: AudioStream = load("res://assets/audio/sfx/luz_zumbido.wav")
	if bucle is AudioStreamWAV:
		bucle.loop_mode = AudioStreamWAV.LOOP_FORWARD
		bucle.loop_begin = 0
		bucle.loop_end = int(bucle.get_length() * bucle.mix_rate)
	for i in VOCES_ZUMBIDO:
		var v := AudioStreamPlayer3D.new()
		v.stream = bucle
		v.bus = &"Master"
		v.unit_size = 1.0  # se oye solo de cerca (antes 2.5: se oía fuerte desde lejos)
		v.max_distance = ALCANCE_SONIDO
		v.volume_db = -80.0
		v.pitch_scale = 1.0 + (i - 1) * 0.03  # cada voz algo distinta
		mundo.add_child(v)
		_zumbidos.append(v)
		_luz_de_voz.append(null)
	_sonido_clic = load("res://assets/audio/sfx/luz_clic.wav")
	for i in 3:
		_sonidos_chispazo.append(load("res://assets/audio/sfx/luz_chispazo_%d.wav" % (i + 1)))
	for i in 3:
		var e := AudioStreamPlayer3D.new()
		e.bus = &"Master"
		e.unit_size = 3.0
		e.max_distance = ALCANCE_SONIDO + 4.0
		mundo.add_child(e)
		_efectos.append(e)


## Cada luz que falla apunta aquí su brillo de este fotograma (para el sonido).
func _anotar(luz: Node, brillo: float, tipo: int, pos: Vector3) -> void:
	_brillo[luz] = [brillo, tipo, pos]


func _actualizar_sonidos(delta: float) -> void:
	if not activa("zumbido") or _zumbidos.is_empty() or mundo.jugador.suelo_y < -1.0:
		for v in _zumbidos:
			v.stop()
		_brillo.clear()
		_brillo_antes.clear()
		return
	var yo: Vector3 = mundo.jugador.global_position
	# Cada poco: las voces de zumbido van a las luces encendidas más cercanas
	_espera_voces -= delta
	if _espera_voces <= 0.0:
		_espera_voces = 0.3
		var cerca := []
		for luz in _brillo:
			var d: float = (_brillo[luz][2] as Vector3).distance_to(yo)
			if d < ALCANCE_SONIDO and _brillo[luz][1] != ROTA:
				cerca.append([d, luz])
		cerca.sort_custom(func(a, b): return a[0] < b[0])
		var elegidas := cerca.slice(0, VOCES_ZUMBIDO).map(func(x): return x[1])
		# Las voces que ya llevan una luz elegida se quedan con ella; las libres toman las nuevas
		for i in _zumbidos.size():
			if not (_luz_de_voz[i] in elegidas):
				_luz_de_voz[i] = null
		for luz in elegidas:
			if luz in _luz_de_voz:
				continue
			var libre := _luz_de_voz.find(null)
			if libre >= 0:
				_luz_de_voz[libre] = luz
	# Volumen de cada voz: según el brillo de su luz (apagada = silencio de golpe)
	for i in _zumbidos.size():
		var v := _zumbidos[i]
		var luz = _luz_de_voz[i]
		if luz == null or not is_instance_valid(luz) or not _brillo.has(luz):
			v.volume_db = -80.0
			continue
		var datos: Array = _brillo[luz]
		v.global_position = datos[2]
		var b: float = datos[0]
		v.volume_db = -80.0 if b < 0.05 else (-24.0 if datos[1] != SANA else -34.0)  # zumbido sutil (antes -11 / -20: muy fuerte)
		if not v.playing:
			v.play(randf() * 1.9)
	# Cortes y chispazos de las luces cercanas
	for luz in _brillo:
		var datos: Array = _brillo[luz]
		var pos: Vector3 = datos[2]
		if pos.distance_to(yo) > ALCANCE_SONIDO:
			continue
		var b: float = datos[0]
		var antes: float = _brillo_antes.get(luz, b)
		var ahora := Time.get_ticks_msec() / 1000.0
		if ahora - _ultimo_efecto_total < 0.6 or ahora - float(_ultimo_efecto.get(luz, -9.0)) < 2.0:
			continue  # como mucho un sonido cada 0,6 s en total y uno cada 2 s por luz
		if datos[1] != ROTA and pos.distance_to(yo) > 9.0:
			continue  # los clics solo se oyen de cerca; los chispazos, más lejos
		if datos[1] == ROTA:
			if b > 1.0 and antes <= 1.0:
				_efecto(_sonidos_chispazo[randi() % _sonidos_chispazo.size()], pos, -4.0)
				_ultimo_efecto[luz] = ahora
				_ultimo_efecto_total = ahora
		elif antes > 0.3 and b < 0.05:
			_efecto(_sonido_clic, pos, -9.0)
			_ultimo_efecto[luz] = ahora
			_ultimo_efecto_total = ahora
	_brillo_antes = {}
	for luz in _brillo:
		_brillo_antes[luz] = _brillo[luz][0]
	_brillo.clear()


func _efecto(sonido: AudioStream, pos: Vector3, volumen: float) -> void:
	var e := _efectos[_efecto_siguiente]
	_efecto_siguiente = (_efecto_siguiente + 1) % _efectos.size()
	e.stream = sonido
	e.volume_db = volumen
	e.pitch_scale = randf_range(0.9, 1.1)
	e.global_position = pos
	e.play()
