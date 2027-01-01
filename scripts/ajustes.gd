extends Node
## Ajustes del juego: volumen, pantalla completa, calidad gráfica, hora de inicio,
## duración del día y tipo de mapa.
## Está siempre cargado (es un "autoload" llamado Ajustes, ver project.godot),
## así que el menú principal, el menú de pausa y el reloj pueden leerlo.
## Se guardan en el ordenador de quien juega (user://ajustes.cfg), así que
## se recuerdan aunque cierres el juego.

const ARCHIVO := "user://ajustes.cfg"
const Mando = preload("res://scripts/mando.gd")
const Controles = preload("res://scripts/controles.gd")

## BRILLO (de 0.6 a 1.8; 1 = como está pensado). Sube o baja la exposición y la luz mínima de la noche:
## bien calibrado, de noche siempre se ve poco, pero se ve. Se calibra la primera vez que se juega
## (scripts/menus/ventana_brillo.gd) y se cambia en Options.
var brillo := 1.0
var brillo_calibrado := false
## Volumen general, de 0.0 (silencio) a 1.0 (máximo).
var volumen := 0.8
## Volumen de la música, de 0 a 1. Se MULTIPLICA con lo que la baja el director de tensión en
## partida (scripts/audio/sonido_vivo.gd, volumen_bus), así no se pisan.
var volumen_musica := 1.0
## Volumen de las emisoras de radio (vehículos, casas y la de bolsillo), de 0 a 1. No toca la música ni los altavoces.
var volumen_radio := 1.0
## VOZ jugando en compañía (scripts/red/red_voz.gd). El micrófono viene APAGADO: lo enciende cada uno en Options.
var voz_activa := false
var volumen_voces := 1.0  # cómo se oye a los demás
## Modo de pantalla: 0 = ventana, 1 = pantalla completa (sin bordes, cambia rápido de programa),
## 2 = pantalla completa exclusiva (el juego se queda la pantalla: a veces algo más fluido).
var modo_pantalla := 0
const MODOS_PANTALLA := ["Window", "Fullscreen", "Exclusive fullscreen"]
var _ultimo_completo := 1  # a qué pantalla completa vuelve F11
## ¿Pantalla completa? (de las dos). Se sigue pudiendo usar como antes (las herramientas de pruebas lo hacen).
var pantalla_completa: bool:
	get:
		return modo_pantalla != 0
	set(valor):
		modo_pantalla = _ultimo_completo if valor else 0
## Sincronía vertical: sin ella, la imagen puede "rasgarse"; con ella, los fps no pasan de los del monitor.
var vsync := true
## Límite de fotogramas por segundo (índice de LIMITES_FPS; 0 = sin límite, como siempre).
var limite_fps := 0
const LIMITES_FPS := [0, 30, 60, 90, 120, 144, 165, 240]
## Calidad de las sombras: 0 = baja (más rápida), 1 = media (como siempre), 2 = alta.
## Cambia el tamaño de los "álbumes" donde se dibujan las sombras (más grande = bordes más finos)
## y lo suaves que son sus bordes.
var sombras := 1
const SOMBRAS := ["Low (faster)", "Medium", "High (sharper, slower)"]
## [tamaño álbum de sombras de sol y luna, tamaño álbum de farolas y lámparas, filtro suave (0 = duro)]
const SOMBRAS_DATOS := [[2048, 2048, 0], [4096, 4096, 2], [8192, 8192, 3]]
## Campo de visión en primera persona (grados; antes era fijo: FOV_PRIMERA_PERSONA = 72)
var fov := 72.0
## CONTROLES
var sens_raton := 1.0  # sensibilidad del ratón en primera persona (1 = como siempre)
var sens_stick := 1.0  # sensibilidad del stick derecho al mirar en primera persona
var invertir_y := false  # mirar arriba/abajo al revés (ratón y stick)
var vibracion := true
## Teclas y botones cambiados por el jugador (acción → código; ver scripts/controles.gd)
var teclas_propias := {}
var botones_propios := {}
## Resolución a la que se dibuja el mundo 3D (índice de RESOLUCIONES; se guarda por su altura). El menú y los textos
## se dibujan siempre a la resolución del monitor (son baratos y así se ven nítidos), pero el 3D,
## que es lo caro, se dibuja a esta altura y luego se amplía (con FSR, que lo deja nítido).
## Sin esto, en un monitor 5K (o un Mac Retina) el juego dibujaba hasta 7 veces más píxeles que en FHD.
var resolucion := 3
const RESOLUCIONES := [
	["Native (monitor)", 0],
	["3840×2160 (4K)", 2160],
	["2560×1440 (QHD)", 1440],
	["1920×1080 (FHD)", 1080],
	["1600×900", 900],
	["1366×768", 768],
	["1280×720 (HD)", 720],
]
## MEJORAS DE RENDIMIENTO (19/12/2026). Se pueden apagar desde el menú de depuración (F2)
## para comparar con cómo era antes. "general" apaga todas a la vez. No se guardan.
var ahorro := {
	"general": true,
	"msaa_2x": true,  # suavizado de bordes MSAA 2x en vez de 4x (casi igual, mucho más barato)
	"sin_ssil": true,  # sin luz rebotada (SSIL): poco visible y de lo más caro
	"luces_lejos": true,  # las luces (y antes sus sombras) se apagan lejos de la cámara
	"plano_lejano": true,  # no se dibuja lo que la niebla ya tapa
	"oclusion": true,  # no se dibuja lo que tapan los tejados
	"luna_2": true,  # sombra de la luna en 2 trozos en vez de 4
	# Plan "80 fps siempre" (PLAN_RENDIMIENTO.md)
	"reparto": true,  # R-01: lo que se crea o se borra se reparte en varios fotogramas (scripts/reparto.gd)
	"campo_hilos": true,  # R-03: las parcelas del campo se calculan en otro hilo (scripts/3d/mundo_grande.gd)
	"personajes": true,  # R-04: piezas de infectados y supervivientes fundidas (scripts/3d/fundir_personaje.gd). Cuenta para los nuevos
	"barrio": true,  # R-05: lo que no se mueve del barrio, junto en mallas grandes (scripts/3d/fundir_barrio.gd). Cuenta al empezar partida
	"tope_sombras": true,  # R-06: como mucho 8 luces con sombra a la vez (las que más se ven)
	"niebla_48": true,  # R-06: niebla con volumen en una rejilla de 48 en vez de 64 (más barata, casi igual)
	"ssao_bajo": true,  # R-06: sombras de las esquinas (SSAO) en calidad baja
	"menos_trabajo": true,  # R-07: infectados lejanos piensan menos; "lo más cercano con E" 10 veces/s
	"precalentar": true,  # R-02: preparar los sombreadores al cargar (scripts/3d/precalentar.gd). Cuenta al empezar partida
	# Rendimiento 21/12/2026 (PLAN_RENDIMIENTO.md, sección 7)
	"pasto_trozos": true,  # el pasto en trozos: no se calcula el que queda fuera de la pantalla. Cuenta al empezar partida
	"dof_bajo": true,  # desenfoque de lo lejano en calidad baja (es muy suave: se ve igual)
	"lods": true,  # árboles, plantas y piezas con versiones más simples para lejos (LOD). Cuenta al empezar partida
	# Fluidez del mundo nuevo (MS-14, 23/12/2026)
	"montaje_fino": true,  # choques del campo calculados en otro hilo y creados de a pocos; casas en pasos más chicos
	# Fluidez (24/12/2026)
	"sombra_unida": true,  # cada piso de una casa hace su sombra de una pieza, no una vez por material (casas que se levanten desde ahora)
	"sombra_muebles": true,  # los muebles de una casa con el tejado puesto no se calculan en la sombra del sol ni de la luna
	"creacion_fina": true,  # infectados, techos, vehículos y parcelas se crean en pasos chicos (sin tirones)
	"calculo_fino": true,  # menos cálculo por fotograma: caminos por turnos, vecinos en rejilla, lo lejano descansa
	# MS-25 y MS-16 (26/12/2026)
	"sombra_junta": true,  # las piezas sueltas del barrio hacen su sombra juntas, por trozos (scripts/3d/sombra_junta.gd)
	"interfaz_junta": true,  # el minimapa y el cinturón de teclas se pintan en pocas órdenes (scripts/hud/tinta_junta.gd)
	"pasto_justo": true,  # un tercio menos de matas de pasto cerca, algo más anchas (scripts/3d/pasto_vivo.gd)
	"armas_lejos": true,  # armas del suelo y de otros jugadores con su modelo liviano (scripts/3d/armas/modelo_arma.gd)
	"bicis_juntas": true,  # la bici aparcada se dibuja de una pieza (scripts/3d/bici_junta.gd)
	# Recortes que más rinden (AR-fps, 26/12/2026; PLAN_RENDIMIENTO.md, sección 9)
	"res_75": true,  # el 3D se calcula al 75 % de la altura elegida y se amplía con FSR (nunca menos de 720 líneas)
	"sin_dof": true,  # sin desenfoque de lo lejano en la vista de arriba
	"ssao_noche": true,  # sombras de las esquinas (SSAO) solo de día: de noche no hay luz ambiente que tapar
	"sol_corto": true,  # sombra del sol en 2 trozos y hasta 30 m (antes 4 y 40 m); la de la luna hasta 22 m (antes 30)
	"sombra_filtro": true,  # bordes de sombra con menos muestras
	# Calidad MUY BAJA (29/12/2026, computadoras viejas; PLAN_RENDIMIENTO.md, sección 10). Solo cuentan
	# con esa calidad elegida (ver con_flojo)
	"flojo_res": true,  # el 3D en 540 líneas como mucho
	"flojo_brillos": true,  # sin suavizado de bordes MSAA, sin brillo alrededor de las luces ni sombras de nubes
	"flojo_sombras": true,  # la sombra del sol en 1 trozo y hasta 20 m; solo 4 lámparas con sombra
	"flojo_vista": true,  # más niebla y mundo más corto: 7 × 7 parcelas en vez de 9 × 9
	"flojo_pasto": true,  # menos matas de pasto y más cerca. Cuenta al empezar partida
	"guiones_justos": true,  # cielo, minimapa, iconos, sonido y personajes de lejos no se recalculan en cada fotograma
	"flojo_pasos": true,  # si la PC no llega, los movimientos se calculan 30 veces por segundo y no 60 (a pie)
	"flojo_chicas": true,  # las piezas chicas sueltas no se dibujan de lejos (scripts/3d/chicas_lejos.gd)
	# 31/12/2026: lo que más pesaba en Windows es el procesador, no la tarjeta de video
	"autos_dormidos": true,  # los vehículos estacionados lejos descansan enseguida (también acoplados y barcos en su tráiler)
	"paso_por_cuadro": true,  # la gente a más de 12 m da un paso largo por fotograma dibujado, no dos o tres cortos
	"suelo_recordado": true,  # de lejos, la altura del piso se mira cada 25 cm andados; las ventanas, cada 12
	"sonido_en_hilo": true,  # los sonidos se leen del disco en otro núcleo
	"suavizado_cerca": true,  # de lejos o detrás de la cámara no se calcula el punto intermedio entre dos pasos
	"luz_justa": true,  # la sombra del resplandor de la linterna en 2 caras y no 6; la lámpara en un apagón no se calcula
	"fuera_a_saltos": true,  # los infectados que no se ven dan pasos largos (15 por segundo) y su voz se revisa 20 veces por segundo
	"resolucion_justa": true,  # por debajo de 50 fps, si lo que frena es la placa de video, el 3D se dibuja un poco más chico
	"pasos_justos": true,  # con cualquier calidad: por debajo de 45 fps, a pie, 30 pasos de movimiento por segundo y no 60
	"mirar_por_turnos": true,  # techos, pistas de teclas, vaho y rivales que te ven: 7-10 veces por segundo, no en cada fotograma
	"flojo_gente": true,  # hordas más chicas, y los infectados que pasean lejos piensan menos
}
const NOMBRES_AHORRO := {
	"general": "Performance savings (all)",
	"msaa_2x": "MSAA 2x edges (instead of 4x)",
	"sin_ssil": "No bounced light (SSIL)",
	"luces_lejos": "Far lights and shadows off",
	"plano_lejano": "Skip what the fog hides",
	"oclusion": "Skip what roofs hide",
	"luna_2": "Moon shadow in 2 splits",
	"reparto": "Spread new things over frames",
	"campo_hilos": "Field built on other CPU cores",
	"personajes": "Cheap characters (new ones)",
	"barrio": "Merged neighbourhood (next game)",
	"tope_sombras": "At most 8 light shadows at once",
	"niebla_48": "Volumetric fog grid 48 (instead of 64)",
	"ssao_bajo": "Corner shadows (SSAO) low quality",
	"menos_trabajo": "Less work per frame (far infected, E search)",
	"precalentar": "Prewarm shaders while loading (next game)",
	"pasto_trozos": "Grass in chunks, off-screen skipped (next game)",
	"dof_bajo": "Far blur (DOF) low quality",
	"lods": "Simpler trees/plants far away, LOD (next game)",
	"montaje_fino": "Smoother world streaming (collisions, houses)",
	"sombra_unida": "Buildings cast one merged shadow per floor",
	"sombra_muebles": "Furniture under a roof skips sun and moon shadows",
	"creacion_fina": "Create infected, roofs and vehicles in small steps",
	"calculo_fino": "Lighter thinking per frame (paths, crowds, far things)",
	"sombra_junta": "Neighbourhood casts merged shadows",
	"interfaz_junta": "Minimap and key belt drawn in one go",
	"pasto_justo": "A third fewer grass tufts, slightly wider (next game)",
	"armas_lejos": "Light gun models on the ground and on others",
	"bicis_juntas": "Parked bikes drawn as one piece",
	"res_75": "3D drawn at 75% and upscaled (FSR)",
	"sin_dof": "No far blur (DOF)",
	"ssao_noche": "Corner shadows (SSAO) only by day",
	"sol_corto": "Shorter sun and moon shadows",
	"sombra_filtro": "Cheaper shadow edges",
	"flojo_res": "Very low: 3D at 540 lines",
	"flojo_brillos": "Very low: no glow, clouds' shadows or MSAA",
	"flojo_sombras": "Very low: short sun shadow, 4 lamp shadows",
	"flojo_vista": "Very low: shorter view, more fog",
	"flojo_pasto": "Very low: thinner grass (next game)",
	"guiones_justos": "Lighter scripts: sky, HUD, items, far characters",
	"flojo_pasos": "Very low: 30 movement steps when the PC struggles",
	"flojo_chicas": "Very low: tiny things not drawn far away",
	"autos_dormidos": "Parked vehicles far away rest at once",
	"paso_por_cuadro": "Far people take one long step per frame",
	"suelo_recordado": "Far people check the ground less often",
	"sonido_en_hilo": "Sounds loaded on another core",
	"suavizado_cerca": "Smooth movement only where you can see it",
	"luz_justa": "Flashlight glow: cheaper shadow",
	"fuera_a_saltos": "Off-screen infected take longer steps",
	"resolucion_justa": "Lower 3D resolution when the GPU struggles",
	"pasos_justos": "30 movement steps when the PC struggles",
	"mirar_por_turnos": "Roofs, key hints, breath: 10 checks a second",
	"flojo_gente": "Very low: smaller hordes, lazier far infected",
}


## Solo para pruebas: si no es 0, cada partida sale igual (mismo azar). No se guarda.
var semilla_pruebas := 0


## ¿Está activa esta mejora de rendimiento?
func con_ahorro(cual: String) -> bool:
	return ahorro["general"] and ahorro[cual]


## Lo mismo, para los recortes que solo cuentan con la calidad MUY BAJA
func con_flojo(cual: String) -> bool:
	return muy_baja and con_ahorro(cual)


## Calidad gráfica en un número: 0 alta, 1 baja, 2 muy baja
const CALIDADES := ["High", "Low", "Very low (old computers)"]
func calidad() -> int:
	return 0 if calidad_alta else (2 if muy_baja else 1)


## Cambia la calidad y, si hay partida, la pone en marcha (el pasto y las lámparas, en la próxima partida)
func poner_calidad(cual: int) -> void:
	calidad_alta = cual <= 0
	muy_baja = cual >= 2
	ajustar_3d()
	var escena := get_tree().current_scene
	if escena and escena.has_method("aplicar_rendimiento"):
		escena.aplicar_rendimiento()


## Contador de fotogramas por segundo en la esquina (también con F3)
var mostrar_fps := false
var _texto_fps: Label
## Hora a la que empieza cada partida nueva (16 = las 16:00).
var hora_inicio := 16
## Calidad alta: sombras suaves en esquinas, desenfoque de lejos, más hierba y sombras de farolas.
## Calidad baja: para ordenadores más justos.
var calidad_alta := true
## Calidad MUY BAJA: para computadoras viejas. Va siempre con calidad_alta = false (ver con_flojo).
var muy_baja := false
## Si el juego anda lento un rato, baja la calidad solo (scripts/3d/calidad_sola.gd)
var calidad_sola := true
## Luces nuevas (noche más real, conos de luz en la bruma). Siempre activadas; las de antes solo
## se usan para sacar capturas de comparación (POCALIPTO_LUCES_VIEJAS=1, ver tools/capturas_luz/).
var luces_nuevas := OS.get_environment("POCALIPTO_LUCES_VIEJAS") == ""
## Cielo nuevo (20/12/2026): colores de verdad según la hora (amanecer azulado, atardecer naranja),
## niebla de día clara que va y viene. Se apaga en el menú F2 o con POCALIPTO_CIELO_VIEJO=1.
var cielo_nuevo := OS.get_environment("POCALIPTO_CIELO_VIEJO") == ""
## Tratamiento visual "Chernóbil" (30/12/2026): colores apagados y verdosos, más volumen, viñeta y grano.
## Solo cambia la imagen, no el mundo (scripts/3d/tratamiento.gd). Se apaga en el menú F2 o con
## POCALIPTO_TRATAMIENTO_VIEJO=1.
var tratamiento_visual := OS.get_environment("POCALIPTO_TRATAMIENTO_VIEJO") == ""
## Guido nuevo de alta calidad (rondas de fidelidad, 19/12/2026). Se apaga en el menú F2 o con
## POCALIPTO_GUIDO_VIEJO=1 para comparar con el muñeco de caricatura de antes.
var guido_hd := OS.get_environment("POCALIPTO_GUIDO_VIEJO") == ""
## Manos y brazos nuevos (P3-90): la misma mano en tercera y primera persona, con dedos que se mueven y
## agarran cada cosa (scripts/3d/brazo_guido.gd). Se apaga en el menú F2 o con POCALIPTO_MANOS_VIEJAS=1.
var manos_nuevas := OS.get_environment("POCALIPTO_MANOS_VIEJAS") == ""
## Caminos de tierra nuevos (borde que se funde con el pasto, rodadas, sin losas rectas;
## scripts/3d/caminos_tierra.gd). Se apaga en el menú F2 o con POCALIPTO_CAMINOS_VIEJOS=1.
var caminos_nuevos := OS.get_environment("POCALIPTO_CAMINOS_VIEJOS") == ""
## Bici nueva de alta calidad (20/12/2026, Blender por código). Se apaga en el menú F2 o con
## POCALIPTO_BICI_VIEJA=1 para comparar con la bici de cajas y tubos de antes.
var bici_hd := OS.get_environment("POCALIPTO_BICI_VIEJA") == ""
## HUD nuevo "papel y tinta" (20/12/2026, scripts/hud/hud_papel.gd): iconos con mini barra que solo
## salen cuando hacen falta, columna de estados, avisos apilados. Se apaga en el menú F2 (vale desde
## la siguiente partida) o con POCALIPTO_HUD_VIEJO=1 para comparar con el HUD de antes.
var hud_nuevo := OS.get_environment("POCALIPTO_HUD_VIEJO") == ""
## Con el HUD nuevo: fila chiquita con las teclas de lo que se puede hacer siempre (mochila, fabricar,
## construir, móvil, linterna...), abajo a la derecha (scripts/hud/cinturon.gd). Se apaga en el menú F2.
var teclas_a_la_vista := true
## Celular nuevo (P3-84: señal, batería, mensajes, ubicación, mandar el mapa, linterna, timbre;
## scripts/celular/celular.gd). Se apaga en el menú F2 o con POCALIPTO_CELULAR_VIEJO=1 (el móvil de antes).
var celular_nuevo := OS.get_environment("POCALIPTO_CELULAR_VIEJO") == ""
## Partida nueva con la intro en bici y el tutorial (las pruebas automáticas la quitan)
var intro := OS.get_environment("POCALIPTO_SIN_INTRO") == ""
## Campaña: el decreto (dificultad) de la partida y con cuáles se ha ganado ya (scripts/3d/campana/decretos.gd)
var decreto := "base"
var decretos_ganados := []
## Duración de un día entero: 0 = corto (8 min), 1 = normal (12 min), 2 = largo (24 min)
var duracion_dia := 1
const DURACIONES := ["Short (8 min)", "Normal (12 min)", "Long (24 min)"]
const MINUTOS_POR_SEGUNDO := [3.0, 2.0, 1.0]  # minutos de juego por cada segundo real
## true = un barrio nuevo en cada partida; false = siempre el mapa fijo de datos/mapa.gd
var mapa_aleatorio := true
## Lo pone el menú principal al pulsar "Continuar partida" (no se guarda en el archivo)
var cargar_partida := false
## Lo pone el menú con "Vehicle yard": el patio de pruebas con todos los vehículos y sin infectados
## (scripts/3d/patio_vehiculos.gd). No se guarda en el archivo.
var patio_vehiculos := false
## El personaje que has creado (nombre, cuerpo, piel, pelo, ropa...): ver datos/personaje.gd.
## Lo pone la pantalla de crear personaje; se guarda aquí y en la partida guardada.
var personaje := {}
## true si lo último que se ha tocado es el mando (los avisos enseñan sus botones)
var usando_mando := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # funciona también con el juego en pausa
	_teclas_de_menu()
	Mando.configurar()  # sticks del mando de PS5 y otros (ver scripts/mando.gd)
	Input.joy_connection_changed.connect(_al_conectar_mando)
	usando_mando = not Input.get_connected_joypads().is_empty()
	cargar()
	_calidad_de_prueba()
	aplicar_controles()  # teclas y botones: los de fábrica y, encima, los cambiados (scripts/controles.gd)
	_crear_contador_fps()
	get_tree().root.size_changed.connect(ajustar_3d)
	aplicar()
	if not pantalla_completa:
		_ventana_a_buen_tamano.call_deferred()


## Pantalla completa en cualquier momento: F11, Alt+Intro o Cmd+Ctrl+F (la de los Mac).
func _input(evento: InputEvent) -> void:
	if Mando.es_del_mando(evento):
		usando_mando = true
	elif evento is InputEventKey or evento is InputEventMouseButton:
		usando_mando = false
	if not (evento is InputEventKey and evento.pressed and not evento.echo):
		return
	var tecla: InputEventKey = evento
	var mac := tecla.keycode == KEY_F and tecla.meta_pressed and tecla.ctrl_pressed
	var alt_intro := tecla.keycode == KEY_ENTER and tecla.alt_pressed
	if tecla.keycode == KEY_F3:
		mostrar_fps = not mostrar_fps
		aplicar()
		guardar()
		return
	if tecla.keycode == KEY_F11 or mac or alt_intro:
		if modo_pantalla != 0:
			_ultimo_completo = modo_pantalla
		pantalla_completa = not pantalla_completa
		aplicar()
		guardar()
		get_viewport().set_input_as_handled()


## Los menús se manejan con las flechas, pero también con WASD (arriba/abajo
## para elegir, izquierda/derecha para cambiar un valor) y con E para aceptar.
## Esc (o P) abre y cierra el menú de pausa.
## Con el mando: ✕ acepta y ○ vuelve. Godot solo trae de fábrica la cruceta y el stick para moverse:
## sin esto se podía recorrer el menú con el mando, pero no elegir nada.
func _teclas_de_menu() -> void:
	var extra := {
		"ui_up": [KEY_W],
		"ui_down": [KEY_S],
		"ui_left": [KEY_A],
		"ui_right": [KEY_D],
		"ui_accept": [KEY_E],
		"pausa": [KEY_ESCAPE, KEY_P],
	}
	for accion in extra:
		if not InputMap.has_action(accion):
			InputMap.add_action(accion)
		for tecla in extra[accion]:
			var evento := InputEventKey.new()
			evento.physical_keycode = tecla
			InputMap.action_add_event(accion, evento)
	InputMap.action_add_event("ui_accept", Controles.evento_boton(JOY_BUTTON_A))
	InputMap.action_add_event("ui_cancel", Controles.evento_boton(JOY_BUTTON_B))


## Pone en marcha los ajustes (sonido, sombras, fps y ventana).
func aplicar() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volumen, 0.0001)))
	AudioServer.set_bus_mute(0, volumen <= 0.001)
	var sonido := get_node_or_null("/root/SonidoVivo")
	if sonido and sonido.has_method("reponer_musica"):
		sonido.reponer_musica()  # el volumen de música (multiplica lo que pida el director de tensión)
	aplicar_radio()
	_texto_fps.visible = mostrar_fps
	Engine.max_fps = LIMITES_FPS[limite_fps]
	_aplicar_sombras()
	ajustar_3d()
	if DisplayServer.get_name() == "headless":
		return  # sin ventana (pruebas automáticas)
	if OS.has_environment("POCALIPTO_QUIETO"):
		return  # pruebas con la ventana escondida: nunca a pantalla completa
	var sincronia := DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
	if DisplayServer.window_get_vsync_mode() != sincronia:
		DisplayServer.window_set_vsync_mode(sincronia)
	var modo: DisplayServer.WindowMode = [DisplayServer.WINDOW_MODE_WINDOWED, DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN][modo_pantalla]
	if DisplayServer.window_get_mode() != modo:
		DisplayServer.window_set_mode(modo)
		if modo == DisplayServer.WINDOW_MODE_WINDOWED:
			_ventana_a_buen_tamano.call_deferred()
	ajustar_3d()


## Calidad de sombras: tamaño de los álbumes de sombras y bordes suaves (de fábrica, "media" =
## lo que trae Godot: 4096 y filtro bajo, que es como estaba el juego).
var _sombras_puestas := -1  # para no rehacer los álbumes de sombras si no ha cambiado nada


func _aplicar_sombras() -> void:
	if _sombras_puestas == sombras:
		return
	_sombras_puestas = sombras
	var d: Array = SOMBRAS_DATOS[sombras]
	RenderingServer.directional_shadow_atlas_set_size(d[0], true)
	get_tree().root.positional_shadow_atlas_size = d[1]
	aplicar_filtro_sombras()


## Bordes suaves de las sombras (con el ahorro "sombra_filtro", un escalón menos de muestras)
func aplicar_filtro_sombras() -> void:
	var filtro: int = SOMBRAS_DATOS[sombras][2]
	if con_ahorro("sombra_filtro"):
		filtro = maxi(filtro - 1, 0)
	RenderingServer.directional_soft_shadow_filter_set_quality(filtro)
	RenderingServer.positional_soft_shadow_filter_set_quality(filtro)


## Pone las teclas y botones (los de fábrica con los cambiados encima). Se llama al arrancar y al cambiar uno.
func aplicar_controles() -> void:
	Controles.aplicar(teclas_propias, botones_propios)


## Tamaño real (en píxeles de verdad, no los "puntos" del Mac) al que se está dibujando el 3D ahora.
func tamano_3d() -> Vector2i:
	var raiz := get_tree().root
	return Vector2i((Vector2(raiz.size) * raiz.scaling_3d_scale).round())


## Altura en píxeles a la que se dibuja el 3D (0 = la de la ventana).
func alto_3d() -> int:
	return RESOLUCIONES[resolucion][1]


## Dibuja el mundo 3D a la resolución elegida, sea cual sea el tamaño real de la ventana
## (en un monitor 5K a pantalla completa la ventana mide 5120×2880 píxeles: con FHD, el 3D
## se dibuja a 1920×1080 y se amplía). Se llama otra vez cada vez que la ventana cambia de tamaño.
var escala_justa := 1.0  # la baja sola una placa floja (scripts/3d/resolucion_justa.gd)
var escala_prueba := 1.0  # solo pruebas: más de 1 = dibujar de más, para imitar una placa floja

func ajustar_3d() -> void:
	var raiz := get_tree().root
	var alto_ventana := raiz.size.y
	var escala := 1.0
	if alto_3d() > 0 and alto_ventana > 0:
		escala = clampf(float(alto_3d()) / alto_ventana, 0.25, 1.0)
	# AR-fps: casi todo el gasto va por píxel, así que el 75 % de la altura es lo que más rinde.
	# Con pocas líneas ya elegidas (720 o menos) no se baja más: se vería borroso.
	if con_ahorro("res_75") and alto_ventana > 0:
		var alto := escala * alto_ventana
		escala = maxf(alto * 0.75, minf(alto, 720.0)) / alto_ventana
	if con_flojo("flojo_res") and alto_ventana > 0:
		escala = minf(escala, 540.0 / alto_ventana)
	if escala_justa < 1.0 and alto_ventana > 0:
		escala = maxf(escala * escala_justa, minf(escala, 400.0 / alto_ventana))
	escala = minf(escala * escala_prueba, 2.0)
	raiz.scaling_3d_scale = escala
	# FSR 1: amplía sin que se vea borroso. Si no hay que ampliar, el normal (no gasta nada).
	raiz.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if escala < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR


## En ventana: que ocupe más o menos el 80 % de la pantalla (16:9), centrada.
## (Godot la abre con 1280×720 píxeles, que en una pantalla Retina se ve diminuta.)
func _ventana_a_buen_tamano() -> void:
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	var pantalla := DisplayServer.window_get_current_screen()
	var zona := DisplayServer.screen_get_usable_rect(pantalla)
	var alto := int(minf(zona.size.y * 0.8, zona.size.x * 0.8 * 9.0 / 16.0))
	var tam := Vector2i(int(alto * 16.0 / 9.0), alto)
	var inicial := Vector2i(ProjectSettings.get_setting("display/window/size/viewport_width"), ProjectSettings.get_setting("display/window/size/viewport_height"))
	if DisplayServer.window_get_size() != inicial or DisplayServer.get_name() == "headless":
		return  # ya tiene otro tamaño (lo ha cambiado quien juega): no se toca
	DisplayServer.window_set_size(tam)
	DisplayServer.window_set_position(zona.position + (zona.size - tam) / 2)


func _crear_contador_fps() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 128  # por encima de todo
	add_child(capa)
	_texto_fps = Label.new()
	_texto_fps.position = Vector2(8, 4)
	_texto_fps.add_theme_font_size_override("font_size", 16)
	_texto_fps.add_theme_color_override("font_color", Color(1, 1, 0.6))
	_texto_fps.add_theme_color_override("font_outline_color", Color.BLACK)
	_texto_fps.add_theme_constant_override("outline_size", 4)
	_texto_fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texto_fps.visible = false
	capa.add_child(_texto_fps)


## F3 también cuenta los TIRONES (fotogramas de más de 25 ms, se notan) y enseña el fotograma más
## lento de los últimos 5 segundos. Así se ven los congelamientos jugando.
const TIRON_MS := 25.0
var _ultimo_us := 0
var _tirones := 0
var _lentos: Array[float] = []  # el fotograma más lento de cada medio segundo (los últimos 10)
var _lento_ahora := 0.0
var _t_tramo := 0.0


func _process(delta: float) -> void:
	var ahora := Time.get_ticks_usec()
	var ms := (ahora - _ultimo_us) / 1000.0 if _ultimo_us > 0 else 0.0
	_ultimo_us = ahora
	if not _texto_fps.visible:
		return
	# Los fotogramas con el juego en pausa o cargando la escena no cuentan como tirón
	if ms > TIRON_MS and ms < 2000.0 and not get_tree().paused:
		_tirones += 1
	_lento_ahora = maxf(_lento_ahora, ms)
	_t_tramo += delta
	if _t_tramo >= 0.5:
		_t_tramo = 0.0
		_lentos.append(_lento_ahora)
		_lento_ahora = 0.0
		if _lentos.size() > 10:
			_lentos.pop_front()
	var peor := 0.0
	for x in _lentos:
		peor = maxf(peor, x)
	var tam_3d := tamano_3d()
	_texto_fps.text = "%d fps  ·  3D %d×%d\nslowest (5 s): %.0f ms  ·  hitches >25 ms: %d" % [Engine.get_frames_per_second(), tam_3d.x, tam_3d.y, peor, _tirones]


## El volumen de las emisoras. Su canal lo crea la partida (scripts/3d/propaganda/emisora.gd): en el menú principal no existe.
func aplicar_radio() -> void:
	var canal := AudioServer.get_bus_index(&"Emisoras")
	if canal >= 0:
		AudioServer.set_bus_volume_db(canal, linear_to_db(maxf(volumen_radio, 0.0001)))
		AudioServer.set_bus_mute(canal, volumen_radio <= 0.001)


func guardar() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("sonido", "volumen", volumen)
	cfg.set_value("sonido", "volumen_musica", volumen_musica)
	cfg.set_value("sonido", "volumen_radio", volumen_radio)
	cfg.set_value("sonido", "voz_activa", voz_activa)
	cfg.set_value("sonido", "volumen_voces", volumen_voces)
	cfg.set_value("pantalla", "pantalla_completa", pantalla_completa)
	cfg.set_value("pantalla", "modo_pantalla", modo_pantalla)
	cfg.set_value("pantalla", "vsync", vsync)
	cfg.set_value("pantalla", "limite_fps", LIMITES_FPS[limite_fps])
	cfg.set_value("pantalla", "sombras", sombras)
	cfg.set_value("pantalla", "fov", fov)
	cfg.set_value("controles", "sens_raton", sens_raton)
	cfg.set_value("controles", "sens_stick", sens_stick)
	cfg.set_value("controles", "invertir_y", invertir_y)
	cfg.set_value("controles", "vibracion", vibracion)
	cfg.set_value("controles", "teclas", teclas_propias)
	cfg.set_value("controles", "botones", botones_propios)
	cfg.set_value("partida", "hora_inicio", hora_inicio)
	cfg.set_value("pantalla", "calidad_alta", calidad_alta)
	cfg.set_value("pantalla", "muy_baja", muy_baja)
	cfg.set_value("pantalla", "calidad_sola", calidad_sola)
	cfg.set_value("pantalla", "alto_3d", alto_3d())
	cfg.set_value("pantalla", "mostrar_fps", mostrar_fps)
	cfg.set_value("partida", "duracion_dia", duracion_dia)
	cfg.set_value("partida", "mapa_aleatorio", mapa_aleatorio)
	cfg.set_value("partida", "personaje", personaje)
	cfg.set_value("partida", "nombre_de_fabrica_nuevo", true)
	cfg.set_value("pantalla", "brillo", brillo)
	cfg.set_value("pantalla", "brillo_calibrado", brillo_calibrado)
	cfg.set_value("campana", "ganados", decretos_ganados)
	# Las pruebas guardan aparte: así nunca cambian los ajustes ni los decretos ganados de verdad (como en partida.gd)
	cfg.save("user://ajustes_prueba.cfg" if preload("res://scripts/partida.gd").es_prueba() else ARCHIVO)


func cargar(archivo := ARCHIVO) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(archivo) != OK:
		return  # primera vez: se quedan los valores de arriba
	volumen = clampf(cfg.get_value("sonido", "volumen", volumen), 0.0, 1.0)
	pantalla_completa = cfg.get_value("pantalla", "pantalla_completa", pantalla_completa)
	modo_pantalla = clampi(cfg.get_value("pantalla", "modo_pantalla", modo_pantalla), 0, 2)
	if modo_pantalla != 0:
		_ultimo_completo = modo_pantalla
	volumen_musica = clampf(cfg.get_value("sonido", "volumen_musica", volumen_musica), 0.0, 1.0)
	# Antes la radio iba con la música: quien no lo haya tocado nunca, sigue con el volumen que tenía
	volumen_radio = clampf(cfg.get_value("sonido", "volumen_radio", volumen_musica), 0.0, 1.0)
	voz_activa = bool(cfg.get_value("sonido", "voz_activa", false))
	volumen_voces = clampf(cfg.get_value("sonido", "volumen_voces", volumen_voces), 0.0, 1.0)
	vsync = cfg.get_value("pantalla", "vsync", vsync)
	limite_fps = maxi(LIMITES_FPS.find(cfg.get_value("pantalla", "limite_fps", 0)), 0)
	sombras = clampi(cfg.get_value("pantalla", "sombras", sombras), 0, 2)
	fov = clampf(cfg.get_value("pantalla", "fov", fov), 60.0, 100.0)
	decretos_ganados = Array(cfg.get_value("campana", "ganados", []))
	sens_raton = clampf(cfg.get_value("controles", "sens_raton", sens_raton), 0.2, 3.0)
	sens_stick = clampf(cfg.get_value("controles", "sens_stick", sens_stick), 0.2, 3.0)
	invertir_y = cfg.get_value("controles", "invertir_y", invertir_y)
	vibracion = cfg.get_value("controles", "vibracion", vibracion)
	teclas_propias = _solo_acciones(cfg.get_value("controles", "teclas", {}))
	botones_propios = _solo_acciones(cfg.get_value("controles", "botones", {}))
	hora_inicio = clampi(cfg.get_value("partida", "hora_inicio", hora_inicio), 0, 23)
	calidad_alta = cfg.get_value("pantalla", "calidad_alta", calidad_alta)
	muy_baja = cfg.get_value("pantalla", "muy_baja", muy_baja) and not calidad_alta
	calidad_sola = cfg.get_value("pantalla", "calidad_sola", calidad_sola)
	var alto_guardado: int = cfg.get_value("pantalla", "alto_3d", alto_3d())
	for i in RESOLUCIONES.size():
		if RESOLUCIONES[i][1] == alto_guardado:
			resolucion = i
	mostrar_fps = cfg.get_value("pantalla", "mostrar_fps", mostrar_fps)
	duracion_dia = clampi(cfg.get_value("partida", "duracion_dia", duracion_dia), 0, 2)
	mapa_aleatorio = cfg.get_value("partida", "mapa_aleatorio", mapa_aleatorio)
	personaje = cfg.get_value("partida", "personaje", {})
	# El de fábrica antes se llamaba Guido: a quien nunca le cambió el nombre se le pone el nuevo, una vez.
	if not cfg.get_value("partida", "nombre_de_fabrica_nuevo", false) and personaje.get("nombre", "") == "Guido":
		personaje["nombre"] = "Guzman Barbato"
	brillo = clampf(cfg.get_value("pantalla", "brillo", brillo), 0.6, 1.8)
	brillo_calibrado = cfg.get_value("pantalla", "brillo_calibrado", brillo_calibrado)


## Solo en las herramientas de medir (se lanzan con -s): la calidad que pide la variable CALIDAD
## (alta, baja o muy_baja). Va aquí, y no en cada herramienta, porque ellas arrancan ANTES de que se
## lean los ajustes guardados: lo que ponían se perdía y se medía siempre la calidad guardada.
func _calidad_de_prueba() -> void:
	var pedida := OS.get_environment("CALIDAD")
	if pedida == "" or not preload("res://scripts/partida.gd").es_prueba():
		return
	calidad_alta = pedida == "alta"
	muy_baja = pedida == "muy_baja"
	calidad_sola = false  # que no cambie sola en mitad de una medida


## Del archivo solo se aceptan acciones que existen y números (por si el archivo está viejo o roto).
func _solo_acciones(guardado: Variant) -> Dictionary:
	var limpio := {}
	if guardado is Dictionary:
		for accion in guardado:
			if Controles.TECLAS.has(accion) and (guardado[accion] is int):
				limpio[accion] = guardado[accion]
	return limpio


## Minutos de juego que pasan por cada segundo real (según la duración del día elegida).
func minutos_por_segundo() -> float:
	return MINUTOS_POR_SEGUNDO[duracion_dia]


## Se ha enchufado o quitado un mando: se avisa en la partida.
func _al_conectar_mando(_id: int, conectado: bool) -> void:
	usando_mando = conectado
	var escena := get_tree().current_scene
	if escena and escena.has_method("mostrar_mensaje"):
		escena.mostrar_mensaje("Controller connected  ·  Create: show buttons" if conectado else "Controller disconnected", 3.0)
