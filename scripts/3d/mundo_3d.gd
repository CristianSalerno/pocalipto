extends Node3D
## Escena principal en 3D. Construye el mundo a partir del mapa de texto
## (datos/mapa.gd): 1 casilla = 1 metro. La cámara mira en diagonal desde arriba
## y sigue al jugador. Reutiliza las mismas piezas que la versión 2D:
## reloj, supervivencia (barras), mochila e inventario.

## Mapa: si MAPA_ALEATORIO es true, cada partida inventa un barrio nuevo
## (scripts/3d/generador_mapa.gd). Si es false, se usa el mapa fijo de datos/mapa.gd.
var patio: Node3D  # el patio de pruebas de los vehículos (null en una partida normal)
var MAPA_ALEATORIO := true  # se elige en el menú: Opciones → Mapa
## Para repetir un mapa concreto, pon aquí su número (se ve abajo a la derecha). 0 = al azar.
const SEMILLA_FIJA := 0
const MAPA_FIJO = preload("res://datos/mapa.gd").MAPA
const Generador = preload("res://scripts/3d/generador_mapa.gd")
const CaminosTierra = preload("res://scripts/3d/caminos_tierra.gd")
const Partida = preload("res://scripts/partida.gd")
const SuavizadoVisual = preload("res://scripts/3d/suavizado_visual.gd")
const Mando = preload("res://scripts/mando.gd")
const Bruma3D = preload("res://scripts/3d/bruma_3d.gd")
const EstiloLuces = preload("res://scripts/3d/estilo_luces.gd")
const CieloDia = preload("res://scripts/3d/cielo_dia.gd")
var datos_cargados := {}  # partida guardada que se está cargando (vacío = partida nueva)
var MAPA: Array = []
## Si es true, alrededor del barrio hay un mundo de 10 × 10 km (scripts/3d/mundo_grande.gd)
const MUNDO_GRANDE := true
var mundo_grande: Node3D
var agua: Node3D  # el agua (fuentes y lagos): scripts/3d/agua.gd
var _marca_arbol: Node3D  # marca invisible del árbol del campo que estás talando
var fabrica: Node3D  # la fábrica del bosque (scripts/3d/fabrica_3d.gd)
var bici: Node3D  # la bici eléctrica de la intro
var bici_actual: Node3D = null  # la bici en la que vas montado (o null)
var tutorial: CanvasLayer
var tutorial_paso := -1  # -1 = no ha empezado; 99 = terminado
var vinetas_vistas: Array = []  # viñetas de cómic que ya has visto
var intro_activa := false
var ventana_mapa: CanvasLayer
var rueda: CanvasLayer  # la rueda de acciones (scripts/hud/rueda_acciones.gd)
var bunker: Node3D  # el búnker bajo tierra
var depuracion: CanvasLayer  # menú F2 (scripts/menu_depuracion.gd)
var precalentador: Node3D = null  # prepara los sombreadores al empezar (scripts/3d/precalentar.gd)
var _llegada := false
var _sin_bateria_avisado := false
var semilla_mapa := 0
var agua_entra := true  # el mapa tiene el mar metido en la tierra (se guarda: una partida vieja conserva su mapa)
## ¿Hay supervivientes, refugios y grupos rivales? En compañía lo decide el anfitrión (F2, "gente_online") al crear el mundo.
var con_gente := true
var centro_mapa := Vector3(23, 0, 12)
const DatosObjetos = preload("res://datos/objetos.gd")
const DatosMuebles = preload("res://datos/muebles.gd")
var OBJETOS: Dictionary = DatosObjetos.OBJETOS
var modulos: Node3D  # las partes nuevas del mundo (scripts/modulos/modulos.gd)
var MUEBLES: Dictionary = DatosMuebles.MUEBLES
var MUEBLES_DESMONTAR: Dictionary = DatosMuebles.DESMONTAR
const Construccion = preload("res://scripts/3d/construccion_3d.gd")
const TechoObra = preload("res://scripts/3d/techo_obra.gd")
const Mochila = preload("res://scripts/mochila.gd")

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const Camara3D = preload("res://scripts/3d/camara_3d.gd")
const CorteCamara = preload("res://scripts/3d/corte_camara.gd")
const DatosConstrucciones = preload("res://datos/construcciones.gd")
const DatosRecetas = preload("res://datos/recetas.gd")

const ALTO_PARED := 3.0  # metros (techos altos: los personajes miden unos 2,1 m con la cabeza grande)
const GROSOR_PARED := 0.24  # las paredes son finas, como las de verdad
const CARA_PARED := 0.88  # distancia del centro de una casilla a la cara de la pared vecina
## Letras del mapa que son "dentro de la casa" (llevan suelo de madera)
const INTERIOR := ".DBSEWRZmclaAJ"
const ALTO_PARED_BAJADA := 0.45  # altura de las paredes que tapan al jugador
const DISTANCIA_USO := 1.3  # metros a los que se puede usar algo con E

## Cámara de arriba: su colocación, el muelle, mirar adelante y el temblor están en
## scripts/3d/camara_3d.gd (ahí se afinan los números).
const ZOOM_MIN := 0.55
const ZOOM_MAX := 1.6

# Colores del cielo y del ambiente
const AMBIENTE_NOCHE := Color(0.12, 0.14, 0.25)
const AMBIENTE_DIA := Color(0.72, 0.68, 0.62)
const FONDO_NOCHE := Color(0.01, 0.012, 0.02)
const FONDO_DIA := Color(0.55, 0.52, 0.48)
const NIEBLA_NOCHE := Color(0.03, 0.04, 0.07)
const NIEBLA_DIA := Color(0.68, 0.6, 0.5)
const SOL_DIA := Color(1.0, 0.88, 0.72)
const SOL_ATARDECER := Color(1.0, 0.55, 0.3)
const LUNA := Color(0.5, 0.6, 0.9)
# Luces nuevas (ver scripts/3d/estilo_luces.gd), noche de terror al estilo Silent Hill:
# muy poca luz ambiente (azul apagado: se adivinan las formas cerca, lo lejano es negro),
# niebla del color de la noche que se traga el fondo, una bruma con volumen que solo se ve
# donde le da una luz, y los colores algo apagados (de noche el ojo casi no ve color).
const N_AMBIENTE_NOCHE := Color(0.2, 0.25, 0.44)
static var N_AMBIENTE_NOCHE_ENERGIA := 0.025  # (Pablo, barras de luces 21/12)
const N_FONDO_NOCHE := Color(0.005, 0.007, 0.013)
const N_NIEBLA_NOCHE := Color(0.005, 0.007, 0.013)  # casi negra: a lo lejos todo termina en oscuridad
const N_NIEBLA_DENSIDAD_NOCHE := 0.03  # vista desde arriba (antes 0.022; la cámara está lejos)
const N_DISTANCIA_CAMARA_REF := 16.0  # vista desde arriba: la niebla está pensada para la cámara a esta distancia
const N_NIEBLA_DENSIDAD_NOCHE_FP := 0.085  # en primera persona: a unos 25 m ya no se ve nada
const N_LUNA := Color(0.55, 0.66, 1.0)
static var N_LUNA_ENERGIA := 0.03  # (Pablo, barras de luces 21/12)
const N_SATURACION_NOCHE := 0.65
# Niebla con volumen: lo que hace que se vean los conos de luz de farolas, faros y linterna
const N_NIEBLA_VOL_NOCHE := 0.008  # bruma de fondo, pareja y muy fina (vista desde arriba)
const N_NIEBLA_VOL_NOCHE_FP := 0.012  # en primera persona
const N_BRUMA_PARCHES := 0.13  # lo espesa que es la bruma a parches de noche (ver bruma_3d.gd)
const N_NIEBLA_VOL_DIA := 0.003
const N_NIEBLA_VOL_COLOR := Color(0.7, 0.72, 0.76)  # gris claro: refleja bien la luz que le llega
static var N_FAROLA_ENERGIA := 52.0  # (Pablo, barras de luces 21/12)

var jugador: CharacterBody3D
var bruma_parches: FogVolume  # bruma a parches que va con Guido (solo luces nuevas, calidad alta)
var camara: Camera3D
var camara_arriba := Camara3D.new()  # cómo se mueve la cámara de arriba (ver camara_3d.gd)
var _transicion := 1.0  # viaje de la cámara al pulsar V: 0 = empieza, 1 = ha llegado
var _transicion_desde: Transform3D
var _transicion_fov := 40.0
var mat_silueta: ShaderMaterial  # silueta de Guido a través de lo que lo tapa (ver corte_camara.gd)
var zoom := 1.0
var reloj: Node
var clima: Node  # el tiempo que hace (ver scripts/clima.gd)
var tormenta: Node3D  # rayos, truenos, sonido de lluvia y viento (ver scripts/3d/tormenta_3d.gd)
var mojado: Node  # el mundo y la gente se mojan con la lluvia (ver scripts/3d/mojado_3d.gd)
var vitrina_clima: CanvasLayer  # F7: probar los climas (ver scripts/vitrina_clima.gd)
var lluvia: GPUParticles3D
var mat_lluvia: ShaderMaterial  # se vuelve verde con la lluvia ácida
var supervivencia: Node
var mochila: Node
var inventario := {}
var hud: CanvasLayer
var ventana_inventario: CanvasLayer
var entorno: Environment
var atributos_camara: CameraAttributesPractical  # desenfoque de lo lejano (solo en la vista de arriba)
var _dentro_de_casa := 0.0  # 0 = fuera, 1 = bajo un techo (para quitar bruma)
var respiro_niebla_fijo := -1.0  # para las capturas: deja la niebla que va y viene quieta (0,3 a 0,85); -1 = suelta
var calles_nuevas := false  # montañas y red de caminos nueva (CA-01): se decide al empezar y se guarda
var mundo_lleno := false  # ciudades, más pueblos y campo con cosas (ML-01): se decide al empezar y se guarda
var primera_persona := false  # tecla V: vista desde los ojos del personaje
const PoseSentado := preload("res://scripts/3d/vehiculos/pose_sentado.gd")
const Especial := preload("res://scripts/3d/vehiculos/especial_vehiculo.gd")
const DatosVehiculos := preload("res://datos/vehiculos.gd")
const GRANDES := ["helicoptero", "bus", "acoplado", "trailer", "tractor", "bote", "lancha", "cisne"]  # no entran (o no pegan) aparcados en el barrio
var mi_asiento := 0  # en qué asiento del vehículo vas (1 = conduces)
var plegado: Node3D  # vehículo plegado que llevas a cuestas (monopatín, silla...)
var mirada_coche := 0.0  # dentro de un vehículo: cuánto giras la cabeza
var mirada_coche_v := 0.0
var _ultima_mirada_coche := -10000
var _rig_sentado := {}
var _espera_torreta := 0.0
var mirada_vertical := -0.12  # primera persona: hacia arriba (+) o hacia abajo (-), en radianes (ratón)
var raton_fp: Node  # atrapa el ratón en primera persona (scripts/raton_fp.gd)
## LA PISTOLA DE INICIO (pedida por Conie para probar el juego): se empieza con ella, el cargador lleno y
## otro de repuesto en la mochila, hasta que haya armas y balas para encontrar. En false, no hay pistola.
const ARMA_DE_PRUEBAS := true
var golpes_vista: CanvasLayer  # arcos de "te pegaron de allá" y cabezazo de cámara (scripts/hud/golpe_recibido.gd)
var disparos: Node3D  # las armas de fuego (scripts/3d/armas/disparos.gd): balas, recarga y tiros
var arsenal = null  # armas de época (MS-07): scripts/3d/armas/arsenal.gd; lo pone el módulo «sovietico»
var _clic_disparo := -1000  # cuándo se hizo clic para disparar (primera persona)
var movil: CanvasLayer  # el celular (tecla M): scripts/celular/celular.gd, o el móvil viejo (scripts/movil.gd) si se apaga en F2
var _mats_pantalla_movil: Array[StandardMaterial3D] = []  # las caras del móvil 3D de la mano (muestran su pantalla)
var brazos_fp: Node3D  # brazos que se ven en primera persona
var brazo_der_fp: Node3D
var brazo_izq_fp: Node3D
var puno_der_fp: Node3D
var agarre_der_fp: Node3D
## MANOS NUEVAS (P3-90, Ajustes.manos_nuevas): los mismos brazos de Guido que en tercera persona, con
## dedos que agarran cada cosa (scripts/3d/manos_fp_nuevas.gd). Se intercambian los nodos de arriba
## (poses, anclas y brazos sueltos) por los nuevos; con las manos viejas todo queda como antes.
const MANOS_FP_NUEVAS = preload("res://scripts/3d/manos_fp_nuevas.gd")
var manos_fp_nuevas: Node3D = null
var _fp_viejo := {}
var _fp_nuevo := {}
const CLAVES_FP := ["pose_pistola", "pose_linterna", "pose_movil", "pose_pala", "boca_fp", "foco_fp",
	"brazo_der_fp", "brazo_izq_fp", "puno_der_fp", "agarre_der_fp"]
var pistola_fp: Node3D
var boca_fp: Node3D  # punta del cañón de la pistola en primera persona
var luz_brazos: OmniLight3D
var linterna_fp: Node3D
var cristal_linterna: StandardMaterial3D
var foco: SpotLight3D  # el haz de la linterna de mano
var lleva_pistola := false  # tecla 1
var lleva_linterna := false  # tecla L
var _sacar_pistola := 0.0  # 0 = guardada, 1 = en la mano (para la animación de sacarla)
var _sacar_pala := 0.0
var lleva_pala := false  # tecla 2
## ALMACÉN DE LA BASE (PS-05): lo que hay guardado en las cajas de almacén (letra del objeto -> cuántos).
## Es uno solo y compartido: todas tus cajas de almacén abren lo mismo, y tus aliados guardan y comen de aquí.
var almacen := {}
var notas_almacen := []  # lo último que han dejado o cogido tus aliados (se ve al abrir el almacén)
var pose_pala: Node3D
var _sacar_linterna := 0.0
var _sacar_movil := 0.0
var _leer_movil := 0.0   # 0..1: el celular abierto, leyéndolo (la cabeza baja un poco)
const BAILE_FP := 0.3  # cuánto se mueve el celular al correr con la linterna (1 = lo de antes, exagerado)
var _baile_luz := 0.0    # 0..1: corriendo con la linterna del celular, el brazo se balancea y la luz baila
var movil_fp: Node3D  # el móvil en la mano izquierda (primera persona)
## Manos hechas en Blender cogiendo cada cosa (assets/personaje/manos_fp.glb): cada pose
## tiene su posición de reposo y se mueve entera (sacar, apuntar, culatazo...).
var pose_pistola: Node3D
var pose_linterna: Node3D
var pose_movil: Node3D
var _base_poses := {}  # pose -> Transform3D de reposo
var foco_fp: Node3D  # punta de la linterna de la mano
var _tiempo_brazos := 0.0
var _mirando_antes := 0.0
var _inercia_brazos := 0.0
var _patada_fp := 0.0  # retroceso del arma, suavizado: sube en un par de fotogramas
var _apunta_fp := 0.0  # 0 arma en reposo → 1 arma al centro
## Peso de los brazos (balanceo, atraso al girar, inercia): scripts/3d/peso_brazos.gd, interruptor "brazos_peso" en F9
var _peso_brazos: RefCounted = preload("res://scripts/3d/peso_brazos.gd").new()
var _ojos_fp := 0.0  # altura de los ojos sin el balanceo de la cámara (para el peso de los brazos)
const CAPA_BRAZOS_FP := 1 << 18  # capa visual 19: solo los brazos de primera persona
const FOV_ARRIBA := 40.0
## (El campo de visión en primera persona se elige en Options > Graphics: Ajustes.fov; antes era 72 fijo.)
const FOV_COCHE := 76.0  # sentado al volante se ve un poco más abierto
const ALTURA_OJOS := 1.75  # a la altura de los ojos de Guido (así los demás no parecen gigantes)
var _altura_ojos := ALTURA_OJOS  # la del cuerpo elegido
var sol: DirectionalLight3D
var luna: DirectionalLight3D
var nubes: Decal  # sombras de nubes que pasan por el suelo
var tratamiento: CanvasLayer  # el acabado "Chernóbil" de la imagen (ver tratamiento.gd)
var aire: Node3D  # cielo, rayos de sol, polvo, humo lejano y acabado de color (lote 7, ver aire.gd)
var luciernagas: CPUParticles3D
const TAM_NUBES := 160.0
var cosa_cercana: Node3D = null
var _espera_descubrir := 0.0  # para no buscar lugares nuevos en cada fotograma
var _espera_cercana := 0.0  # R-07: cuándo volver a buscar lo más cercano para usar con E
var _arbol_campo := Vector3.INF
var _tiempo_pista_vista := 0.0  # HUD nuevo: segundos que se enseña la pista de V tras cambiar de vista
## OLEADAS NOCTURNAS: cada noche llega una horda hacia el refugio (donde empezaste).
const HORDA_BASE := 4  # infectados la primera noche
const HORDA_POR_NOCHE := 3  # cuántos más cada noche siguiente
const HORDA_MAXIMO := 18
const ENEMIGOS_MAXIMO := 30  # nunca más de esto a la vez (para que el juego vaya fluido)
var tope_enemigos := ENEMIGOS_MAXIMO  # las mediciones de rendimiento lo suben para sacar la horda entera
var refugio := Vector3.ZERO
var energia_mundo: Node3D  # nafta y electricidad (scripts/3d/energia/energia_mundo.gd)
var tamano_mapa := Vector2i.ZERO
var sitios_hierba_barrio := []  # casillas del barrio con hierba (Vector2i)
var noches_con_horda := 0
var construccion: Node3D  # modo construcción (tecla B), ver scripts/3d/modo_construccion.gd
var subir_bajar: Node  # animaciones de subir y bajar del coche y la bici
var efectos: Node3D = null  # efectos de la física nueva (ver scripts/3d/efectos_fisica.gd)
var coche_actual: Node3D = null  # el coche que conduces (o null)
var zoom_coche := 1.0  # al conducir la cámara se aleja un poco
var _alejar_velocidad := 0.0  # rapidez del vehículo (0 a 1) suavizada: aleja la cámara (vehiculos_suaves)
var paredes := []  # [MeshInstance3D, posición x, posición z] para bajarlas si tapan
var luces_terror: Node  # luces que fallan, cálidas, porches y charcos con luna (ver luces_terror.gd)
var luz_de_casilla := {}  # casilla de una habitación -> su luz (ver scripts/3d/luz_habitacion.gd)
var jugador_iluminado := false  # de noche en una habitación con la luz encendida (te ven más)
var radio: Node3D  # la radio de la casa (ver scripts/3d/radio_3d.gd)
var ventanas := {}  # casilla -> ventana (ver scripts/3d/ventana_3d.gd)
var desmontables := {}  # casilla del mapa -> mueble que se puede desmontar (ver datos/muebles.gd)
var talando: Node3D = null  # lo que estás talando o arreglando ahora
var tarea := {}  # la tarea larga en curso (ver empezar_tarea)
var progreso_tala := 0.0
var espera_hachazo := 0.0
var arboles_talados := []
var coches_abandonados := []  # [posición, giro, casilla] (se crean cuando ya hay rejilla)  # casillas de los árboles talados (para guardar)
var muebles_desmontados := []  # casillas de los muebles que ya has desmontado (para guardar)
var rejilla := AStarGrid2D.new()  # mapa de casillas para que los enemigos busquen caminos
## Otra igual, pero en la que las puertas cerradas y lo que construyes se pueden "atravesar"
## rompiéndolo (cuesta más que rodear). La usan los infectados que te persiguen y las hordas.
var rejilla_romper := AStarGrid2D.new()
const PESO_PUERTA := 8.0  # una puerta cerrada "cuesta" como andar 8 casillas
const PESO_VENTANA := 4.0  # romper un cristal "cuesta" como andar 4 casillas
const PESO_OBRA := 10.0  # una valla, muro o barricada, como andar 10
## Si es true, un infectado que te persigue puede echar abajo una puerta cerrada.
## Ponlo en false si prefieres que las puertas cerradas les paren siempre.
const LOS_INFECTADOS_ROMPEN_PUERTAS := true
## Letras del mapa que los enemigos no pueden atravesar (paredes, vallas, muebles grandes...)
const BLOQUEA_ENEMIGOS := "#FTrGNUVXABSEWJqQ"  # (qQ: la fuente de la plaza)
var espera_paredes := 0.0

var mat_suelo: StandardMaterial3D
var mat_ladrillo: StandardMaterial3D
var mat_yeso: StandardMaterial3D
var mat_zocalo: StandardMaterial3D
var mat_tierra: StandardMaterial3D
var mat_acera: StandardMaterial3D
var mat_asfalto: StandardMaterial3D


func _exit_tree() -> void:
	Brotes.soltar()
	Reparto.vaciar()  # lo que quedaba por crear era de este mundo: hacerlo ya sin él daba errores


func _ready() -> void:
	load("res://scripts/hilos.gd").cerrando = false
	randomize()
	if Ajustes.semilla_pruebas != 0:
		seed(Ajustes.semilla_pruebas)  # pruebas: la misma partida cada vez (ver tools/rendimiento/fotos_iguales.gd)
	_configurar_controles()

	reloj = Node.new()
	reloj.set_script(load("res://scripts/reloj.gd"))
	add_child(reloj)
	supervivencia = Node.new()
	supervivencia.set_script(load("res://scripts/supervivencia.gd"))
	add_child(supervivencia)
	reloj.tiempo_pasado.connect(supervivencia.avanzar)
	clima = Node.new()
	clima.set_script(load("res://scripts/clima.gd"))
	clima.reloj = reloj
	add_child(clima)
	reloj.tiempo_pasado.connect(clima.avanzar)
	clima.cambiado.connect(_al_cambiar_clima)
	reloj.cambio_de_fase.connect(_al_cambiar_fase)
	reloj.nuevo_dia.connect(_al_nuevo_dia)
	supervivencia.muerto.connect(_al_morir)
	mochila = Node.new()
	mochila.set_script(load("res://scripts/mochila.gd"))
	add_child(mochila)
	inventario = mochila.contenido
	golpes_vista = preload("res://scripts/hud/golpe_recibido.gd").new()
	golpes_vista.mundo = self
	add_child(golpes_vista)
	disparos = Node3D.new()
	disparos.name = "Disparos"
	disparos.set_script(load("res://scripts/3d/armas/disparos.gd"))
	disparos.mundo = self
	add_child(disparos)
	disparos.equipo_inicial()

	Decreto.preparar(self)  # (campaña) qué dificultad toca, antes de armar a nadie
	Personajes.preparar_partida()  # infectados y supervivientes se van armando en otro hilo mientras carga
	_elegir_mapa()
	if Red.activa():
		seed(semilla_mapa)  # (online) que el azar al construir el mundo sea igual en todos los ordenadores
	_crear_materiales()
	modulos = Node3D.new()
	modulos.name = "Modulos"
	modulos.set_script(load("res://scripts/modulos/modulos.gd"))
	add_child(modulos)
	modulos.preparar(self)
	agua = Node3D.new()
	agua.name = "Agua"
	agua.set_script(load("res://scripts/3d/agua.gd"))
	agua.mundo = self
	add_child(agua)
	_construir_mapa()
	# Alrededor del barrio, el mundo grande (bosques, campos, lagos, carreteras...)
	if MUNDO_GRANDE:
		mundo_grande = Node3D.new()
		mundo_grande.set_script(load("res://scripts/3d/mundo_grande.gd"))
		add_child(mundo_grande)
		mundo_grande.configurar(self, semilla_mapa, tamano_mapa)
		agua.mundo_grande = mundo_grande
		if not en_patio():  # (el patio de pruebas no tiene lugares, bandas ni radiación)
			_crear_fabrica()
			_crear_lugares()
			_crear_zonas_radiactivas()
			_crear_territorios()
			_crear_refugios()
			modulos.llamar("poner_lugares")
			mundo_grande.secar_caminos()
	_crear_techos()
	_crear_luces()
	energia_mundo = Node3D.new()
	energia_mundo.set_script(load("res://scripts/3d/energia/energia_mundo.gd"))
	add_child(energia_mundo)
	energia_mundo.preparar(self)
	luces_terror = Node.new()
	luces_terror.set_script(load("res://scripts/3d/luces_terror.gd"))
	luces_terror.name = "LucesTerror"
	add_child(luces_terror)
	luces_terror.preparar(self)
	_colocar_radio()
	_crear_ambiente()
	_crear_lluvia()
	tormenta = Node3D.new()
	tormenta.set_script(load("res://scripts/3d/tormenta_3d.gd"))
	tormenta.mundo = self
	tormenta.clima = clima
	add_child(tormenta)
	var goteras := Node3D.new()
	goteras.set_script(load("res://scripts/3d/goteras.gd"))
	goteras.name = "Goteras"
	goteras.mundo = self
	add_child(goteras)
	mojado = Node.new()
	mojado.set_script(load("res://scripts/3d/mojado_3d.gd"))
	mojado.mundo = self
	add_child(mojado)
	load("res://scripts/3d/lluvia_mundo.gd").poner_en(self)  # charcos, plantas mojadas y goteo

	camara = Camera3D.new()
	camara.fov = 40.0
	camara.cull_mask &= ~(1 << 19)  # capa 20: tejados escondidos
	add_child(camara)
	jugador.camara = camara
	_crear_vision_minima()
	mat_silueta = CorteCamara.material_silueta()
	CorteCamara.poner_silueta(jugador.modelo, mat_silueta)
	Fisica.cambiada.connect(_al_cambiar_personajes)
	if jugador.has_signal("golpe_acertado"):
		jugador.golpe_acertado.connect(func(): camara_arriba.sacudir(0.18))
	# Móvil (tecla M)
	_crear_movil()

	_altura_ojos = Personajes.altura_ojos(Ajustes.personaje, ALTURA_OJOS)
	_crear_brazos_fp()
	_colocar_camara(1.0)

	hud = CanvasLayer.new()
	# HUD nuevo "papel y tinta" (scripts/hud/hud_papel.gd) o el de antes (interruptor en Ajustes / F2)
	var hud_nuevo: bool = Ajustes.hud_nuevo and ResourceLoader.exists("res://scripts/hud/hud_papel.gd")
	hud.set_script(load("res://scripts/hud/hud_papel.gd" if hud_nuevo else "res://scripts/hud.gd"))
	add_child(hud)
	hud.configurar(supervivencia)
	hud.actualizar_mochila(mochila)
	if MAPA_ALEATORIO:
		hud.poner_semilla(semilla_mapa)
	mochila.cambiada.connect(func(): hud.actualizar_mochila(mochila))
	if not hud_nuevo:  # (el HUD nuevo lleva su propia batería, encima de los hints de teclas)
		var icono_bateria := Control.new()  # batería de la bici eléctrica (solo cuando vas en una)
		icono_bateria.set_script(load("res://scripts/icono_bateria.gd"))
		icono_bateria.mundo = self
		hud.add_child(icono_bateria)

	ventana_inventario = CanvasLayer.new()
	ventana_inventario.set_script(load("res://scripts/ventana_inventario.gd"))
	add_child(ventana_inventario)
	ventana_inventario.configurar(mochila, supervivencia)
	ventana_inventario.objeto_pulsado.connect(consumir)
	ventana_inventario.objeto_soltado.connect(_tirar_al_suelo)
	ventana_inventario.receta_pulsada.connect(fabricar)
	# El búnker subterráneo (se cava con la pala; ver scripts/3d/bunker_3d.gd)
	bunker = Node3D.new()
	bunker.set_script(load("res://scripts/3d/bunker_3d.gd"))
	bunker.mundo = self
	add_child(bunker)
	construccion = Node3D.new()
	construccion.set_script(load("res://scripts/3d/modo_construccion.gd"))
	construccion.mundo = self
	add_child(construccion)

	if not datos_cargados.is_empty():
		_aplicar_partida(datos_cargados)
		energia_mundo.cargar.call_deferred(datos_cargados.get("energia_mundo", {}))
	elif reloj.fase() == "Noche":
		# Si la partida empieza de noche, la primera horda llega a los 15 segundos
		get_tree().create_timer(15.0).timeout.connect(_lanzar_horda)

	if not Ajustes.calidad_alta:
		for farola in get_tree().get_nodes_in_group("farolas"):
			farola.shadow_enabled = false  # calidad baja: menos sombras

	# Partida nueva: infectados en la fábrica y, si toca, la intro en bici
	var con_intro: bool = datos_cargados.is_empty() and fabrica != null and Ajustes.intro and not Red.activa() \
			and not (modulo("campana") and modulo("campana").empieza_lejos())  # (la campaña empieza en la parada del autobús)
	if datos_cargados.is_empty() and fabrica:
		fabrica.crear_infectados()
		for lugar in get_tree().get_nodes_in_group("lugares"):
			lugar.poner_objetos()
		energia_mundo.poner_objetos(true)
		_poner_cemento()
		_poner_cosas_radiacion()
		_poner_semillas()
		_poner_armas()
	else:
		if not datos_cargados.get("cemento_puesto", false):
			_poner_cemento()  # partida de antes de que hubiera cemento: se pone ahora
		if not datos_cargados.get("radiacion_puesta", false):
			_poner_cosas_radiacion()  # partida de antes de la radiación
		if not datos_cargados.get("semillas_puestas", false):
			_poner_semillas()  # partida de antes del huerto
		if not datos_cargados.get("armas_puestas", false):
			_poner_armas()  # partida de antes de las armas tiradas por ahí
		if not datos_cargados.get("energia_puesta", false):
			energia_mundo.poner_objetos(false)  # partida de antes de la energía
	# Ratón en primera persona: mirar libre (scripts/raton_fp.gd)
	raton_fp = Node.new()
	raton_fp.set_script(load("res://scripts/raton_fp.gd"))
	raton_fp.mundo = self
	add_child(raton_fp)
	# Menú de depuración (F2): materiales infinitos, inmortal y teletransporte
	hud.minimapa.mundo = self
	# Física nueva: temblor de cámara, chispas, marcas de frenada y sonidos (ver efectos_fisica.gd)
	var suelo_objetos := StaticBody3D.new()  # suelo invisible solo para barriles y neumáticos (capa 6)
	suelo_objetos.collision_layer = 32
	suelo_objetos.collision_mask = 0
	var plano_suelo := CollisionShape3D.new()
	plano_suelo.shape = WorldBoundaryShape3D.new()
	suelo_objetos.add_child(plano_suelo)
	add_child(suelo_objetos)
	efectos = Node3D.new()
	efectos.set_script(load("res://scripts/3d/efectos_fisica.gd"))
	add_child(efectos)
	subir_bajar = Node.new()
	subir_bajar.name = "SubirBajar"
	subir_bajar.set_script(load("res://scripts/3d/subir_bajar.gd"))
	add_child(subir_bajar)
	depuracion = CanvasLayer.new()
	depuracion.set_script(load("res://scripts/menu_depuracion.gd"))
	depuracion.mundo = self
	add_child(depuracion)
	vitrina_clima = CanvasLayer.new()
	vitrina_clima.set_script(load("res://scripts/vitrina_clima.gd"))
	vitrina_clima.mundo = self
	add_child(vitrina_clima)
	# Mapa (tecla J)
	ventana_mapa = CanvasLayer.new()
	# (HUD nuevo: mapa de papel a pantalla completa, solo lo descubierto y con tus notas)
	ventana_mapa.set_script(load("res://scripts/hud/mapa_papel.gd" if Ajustes.hud_nuevo else "res://scripts/ventana_mapa.gd"))
	ventana_mapa.mundo = self
	add_child(ventana_mapa)
	# Rueda de acciones (mantener ← del mando, la rueda del ratón o Q)
	rueda = CanvasLayer.new()
	rueda.set_script(load("res://scripts/hud/rueda_acciones.gd"))
	rueda.mundo = self
	jugador.rueda = rueda
	add_child(rueda)
	if con_intro:
		_empezar_intro()
	# Rótulo de entrada
	if en_patio():
		hud.rotulo("Vehicle yard", "Every vehicle, no infected. Nothing here is saved.", 4.5, true)
	elif Red.es_cliente():
		var anfitrion: String = Red.jugadores.get(1, {}).get("nombre", "the host")
		hud.rotulo("You joined %s's game" % anfitrion, "Day %d. Stick together." % Red.bienvenida.get("dia", 1), 3.5, false)
	elif Red.es_anfitrion():
		hud.rotulo("Online game ready", "Give your friends this code: " + Red.codigo, 6.0, false)
	elif con_intro:
		hud.rotulo("Today is day 1\nsince the plant did not explode.",
			"The bike's battery is almost dead. Shelter has been approved. Find it yourself.", 4.5, true)
	elif datos_cargados.is_empty():
		hud.rotulo("Today is day 1\nsince the plant did not explode.",
			"Everyone is equal now. One person still works. It is you.", 4.5, true)
	else:
		hud.rotulo("Day %d since the plant did not explode." % reloj.dia, "You're still alive. Productivity: acceptable.", 3.0, true)

	modulos.llamar("empezar", [datos_cargados.is_empty()])
	modulos.cargar(datos_cargados.get("modulos", {}))

	# Menú de pausa (Esc). Ver scripts/menus/menu_pausa.gd
	var pausa := CanvasLayer.new()
	pausa.set_script(load("res://scripts/menus/menu_pausa.gd"))
	pausa.mundo = self
	add_child(pausa)
	if Red.activa():
		randomize()
		Red.mundo_listo(self)  # (online) ver scripts/red.gd
	# R-05: lo que no se mueve del barrio, junto en pocas mallas grandes (ver fundir_barrio.gd)
	if Ajustes.con_ahorro("barrio"):
		var Fundir = load("res://scripts/3d/fundir_barrio.gd")
		var t0 := Time.get_ticks_usec()
		var raices_paredes := []
		for p in paredes:
			raices_paredes.append(p[0])
			if p[0].get_script() == null and not (p[0] is MeshInstance3D):
				Fundir.fundir_dentro(p[0])  # cada pared, sus piezas juntas (sigue bajando entera)
		for d in desmontables.values():
			if is_instance_valid(d) and d.get_script() == null:
				Fundir.fundir_dentro(d)  # estanterías, camas, sofás...: se quitan enteros al desmontarlos
		var cuenta: Array = Fundir.fundir(self, raices_paredes)
		print("BARRIO FUNDIDO: %d piezas → %d (%d ms)" % [cuenta[0], cuenta[1], (Time.get_ticks_usec() - t0) / 1000])
	# MS-25: las piezas sueltas del barrio, con la sombra junta (ver sombra_junta.gd)
	if not en_patio() and DisplayServer.get_name() != "headless":
		var t1 := Time.get_ticks_usec()
		var junta := Node3D.new()
		junta.name = "SombraJunta"
		junta.set_script(load("res://scripts/3d/sombra_junta.gd"))
		add_child(junta)
		var hechas: Array = junta.construir(self, mundo_grande.barrio if mundo_grande else Rect2(-200, -200, 600, 600))
		print("SOMBRA JUNTA: %d piezas → %d mallas (%d ms)" % [hechas[0], hechas[1], (Time.get_ticks_usec() - t1) / 1000])
	if en_patio():
		patio = Node3D.new()
		patio.name = "Patio"
		patio.set_script(load("res://scripts/3d/patio_vehiculos.gd"))
		add_child(patio)
		patio.montar(self)
	# R-02: con la pantalla de carga delante, se preparan los sombreadores de todo lo que puede salir
	if Ajustes.con_ahorro("precalentar") and DisplayServer.get_name() != "headless":
		precalentador = Node3D.new()
		precalentador.set_script(load("res://scripts/3d/precalentar.gd"))
		add_child(precalentador)
		precalentador.empezar(self)


## true mientras se están preparando los sombreadores (pantalla de "LOADING" delante)
func precalentando() -> bool:
	return is_instance_valid(precalentador) and not precalentador.terminado


## true = no es una partida: es el patio de pruebas de los vehículos (scripts/3d/patio_vehiculos.gd)
func en_patio() -> bool:
	return Ajustes.patio_vehiculos and not Red.activa()


func _elegir_mapa() -> void:
	if Red.activa():
		con_gente = bool(Red.bienvenida.get("gente", false)) if Red.es_cliente() else Fisica.on("gente_online")
	MAPA_ALEATORIO = Ajustes.mapa_aleatorio
	calles_nuevas = Fisica.on("calles_nuevas") and not en_patio()
	mundo_lleno = calles_nuevas and Fisica.on("mundo_lleno")
	if en_patio():
		var Patio = load("res://scripts/3d/patio_vehiculos.gd")
		Ajustes.cargar_partida = false
		MAPA_ALEATORIO = false
		semilla_mapa = Patio.SEMILLA
		MAPA = Patio.mapa()
		centro_mapa = Vector3(Patio.ANCHO / 2.0, 0, Patio.ALTO / 2.0)
		return
	if Red.es_cliente():  # (online) el mismo barrio que el anfitrión
		Ajustes.cargar_partida = false
		MAPA_ALEATORIO = Red.bienvenida["mapa_aleatorio"]
		calles_nuevas = bool(Red.bienvenida.get("calles_nuevas", false))
		mundo_lleno = bool(Red.bienvenida.get("mundo_lleno", false))
		semilla_mapa = Red.bienvenida["semilla"]
		agua_entra = Red.bienvenida.get("agua_entra", false)  # el mapa del anfitrión, no mi interruptor
		MAPA = Generador.generar(semilla_mapa) if MAPA_ALEATORIO else MAPA_FIJO
		var ancho_c := 0
		for fila in MAPA:
			ancho_c = max(ancho_c, fila.length())
		centro_mapa = Vector3(ancho_c / 2.0, 0, MAPA.size() / 2.0)
		return
	agua_entra = Fisica.on("agua_entra")
	if Ajustes.cargar_partida:
		Ajustes.cargar_partida = false
		datos_cargados = Partida.cargar()
		if not datos_cargados.is_empty():
			MAPA_ALEATORIO = datos_cargados["mapa_aleatorio"]
			calles_nuevas = bool(datos_cargados.get("calles_nuevas", false))  # (una partida vieja sigue con sus calles)
			mundo_lleno = bool(datos_cargados.get("mundo_lleno", false))
			agua_entra = datos_cargados.get("agua_entra", false)
	if MAPA_ALEATORIO:
		semilla_mapa = SEMILLA_FIJA if SEMILLA_FIJA != 0 else randi() % 1000000
		if OS.get_environment("POCALIPTO_SEMILLA") != "":  # para las pruebas y capturas: siempre el mismo mapa
			semilla_mapa = int(OS.get_environment("POCALIPTO_SEMILLA"))
		if not datos_cargados.is_empty():
			semilla_mapa = datos_cargados["semilla"]
		MAPA = Generador.generar(semilla_mapa)
	else:
		MAPA = MAPA_FIJO
	var ancho := 0
	for fila in MAPA:
		ancho = max(ancho, fila.length())
	centro_mapa = Vector3(ancho / 2.0, 0, MAPA.size() / 2.0)


## Las teclas y botones ya los pone Ajustes al arrancar el juego (scripts/controles.gd, con lo que
## el jugador haya cambiado en Options > Controls). Aquí solo se repasan por si acaso.
func _configurar_controles() -> void:
	Ajustes.aplicar_controles()


# ---------------------------------------------------------------- construir el mundo

func _color(c: Color, rugosidad := 0.85) -> StandardMaterial3D:
	return Atrezo.color(c, rugosidad)


func _crear_materiales() -> void:
	# Texturas "de mundo": continúan de una casilla a otra sin cortes
	mat_suelo = Atrezo.mat("madera_suelo", Color.WHITE, 0.5, true)
	mat_ladrillo = Atrezo.mat("ladrillo", Color.WHITE, 0.8, true)
	mat_yeso = Atrezo.mat("yeso", Color(0.95, 0.95, 0.9), 0.4, true)
	mat_zocalo = Atrezo.mat("madera_mueble", Color(0.55, 0.45, 0.38), 1.0, true)
	mat_tierra = Atrezo.mat("tierra", Color.WHITE, 0.35, true)
	mat_acera = Atrezo.mat("acera", Color.WHITE, 0.5, true)
	mat_asfalto = Atrezo.mat("asfalto", Color.WHITE, 0.25, true)


func _plano(mat: Material, pos: Vector3, tam := Vector2(1, 1)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = tam
	mi.mesh = p
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _variante(x: int, y: int, n: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663)) % n


func _letra(x: int, y: int) -> String:
	if y < 0 or y >= MAPA.size():
		return " "
	var fila: String = MAPA[y]
	return fila[x] if x >= 0 and x < fila.length() else " "


## F2: personajes nuevos o los de siempre (quien juega cambia al momento; los demás, según van apareciendo).
func _al_cambiar_personajes(clave: String, _valor: bool) -> void:
	if clave != "personajes_nuevos":
		return
	jugador.rehacer_muneco()
	_altura_ojos = Personajes.altura_ojos(Ajustes.personaje, ALTURA_OJOS)
	CorteCamara.poner_silueta(jugador.modelo, mat_silueta)
	aplicar_manos_fp()


func _construir_mapa() -> void:
	var alto := MAPA.size()
	var ancho := 0
	for fila in MAPA:
		ancho = max(ancho, fila.length())

	# Suelo exterior: un plano grande con textura de hierba seca
	var margen := 14
	# (con un hueco debajo de cada fuente, para que se vea el fondo del estanque)
	var huecos: Array[Rect2] = []
	for y in alto:
		for x in ancho:
			if _letra(x, y) == "Q":
				huecos.append(Rect2(x - 4, y - 4, 9, 9))
	var trozos_suelo: Array[Rect2] = [Rect2(-margen, -margen, ancho + margen * 2, alto + margen * 2)]
	for h in huecos:
		var nuevos: Array[Rect2] = []
		for r in trozos_suelo:
			if not r.intersects(h):
				nuevos.append(r)
				continue
			var i := r.intersection(h)
			if i.position.y > r.position.y:
				nuevos.append(Rect2(r.position.x, r.position.y, r.size.x, i.position.y - r.position.y))
			if i.end.y < r.end.y:
				nuevos.append(Rect2(r.position.x, i.end.y, r.size.x, r.end.y - i.end.y))
			if i.position.x > r.position.x:
				nuevos.append(Rect2(r.position.x, i.position.y, i.position.x - r.position.x, i.size.y))
			if i.end.x < r.end.x:
				nuevos.append(Rect2(i.end.x, i.position.y, r.end.x - i.end.x, i.size.y))
		trozos_suelo = nuevos
	SueloBarrio.cesped(self, trozos_suelo)

	# Límites invisibles para no salir del mapa (con el mundo grande, el límite está a 5 km)
	for r in ([] if MUNDO_GRANDE else [Rect2(-1, -1, ancho + 2, 1), Rect2(-1, alto, ancho + 2, 1), Rect2(-1, 0, 1, alto), Rect2(ancho, 0, 1, alto)]):
		var limite := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(r.size.x, 4, r.size.y)
		forma.shape = caja
		limite.position = Vector3(r.position.x + r.size.x / 2.0, 2, r.position.y + r.size.y / 2.0)
		limite.add_child(forma)
		add_child(limite)

	var inicio := Vector3(ancho / 2.0, 0, alto - 2)
	tamano_mapa = Vector2i(ancho, alto)
	var pueblos: Node = null if en_patio() else modulo("pueblos")
	if pueblos:
		MAPA = pueblos.buscar_garage(MAPA)  # (donde va el garage del barrio no crece pasto)
	var sitios_hierba := []
	sitios_hierba_barrio = sitios_hierba  # el pasto nuevo (scripts/3d/pasto_vivo.gd) crece en las mismas casillas
	var semilla := 0
	var suelo_barrio := SueloBarrio.new()
	for y in range(-5, alto + 5):
		for x in range(-5, ancho + 5):
			var c := _letra(x, y)
			var centro := Vector3(x + 0.5, 0, y + 0.5)
			semilla += 1
			if c in INTERIOR:
				_plano(mat_suelo, centro + Vector3(0, 0.002, 0))
				suelo_barrio.casa(x, y)
			match c:
				"#":
					_crear_pared(x, y)
				",", "P":
					var losa := _plano(mat_tierra, centro + Vector3(0, 0.004, 0))  # (estilo viejo)
					losa.add_to_group("camino_viejo")
					losa.visible = not Ajustes.caminos_nuevos
					if c == "P":
						inicio = centro
				"_":
					suelo_barrio.vereda(x, y)
				"=", "K":
					suelo_barrio.calle(x, y)
					if c == "K":  # mirando hacia el este, a lo largo de la calle
						crear_coche(centro, -PI / 2.0, Vector2i(x, y), false, "calle_%d_%d" % [x, y])
				"D":
					_crear_puerta(x, y)
				"O":
					_crear_ventana(x, y)
				"A", "J", "B", "S", "E":
					_crear_mueble(c, x, y, semilla)
				"W":
					_hacer_desmontable(Atrezo.mesa(self, centro, _variante(x, y, 4) * PI / 2.0, semilla), c, Vector2i(x, y))
				"R":
					Atrezo.alfombra(self, centro, (PI / 2.0 if _es_pared(x - 1, y) or _es_pared(x + 1, y) else 0.0))
				"Z":
					_hacer_desmontable(Atrezo.cajas(self, centro, semilla), c, Vector2i(x, y))
				"F":
					var vecinas := [_letra(x, y - 1) == "F", _letra(x, y + 1) == "F", _letra(x + 1, y) == "F", _letra(x - 1, y) == "F"]
					Atrezo.valla(self, centro, vecinas, semilla)
				"Q":  # fuente de la plaza (ocupa 9 × 9 casillas, las 'q')
					var fuente := Node3D.new()
					fuente.set_script(load("res://scripts/3d/fuente_3d.gd"))
					fuente.configurar(agua, mat_acera)
					fuente.position = centro
					add_child(fuente)
				"V":
					Atrezo.farola(self, centro, 0.0 if y < alto / 2.0 else PI)
				"G":
					Atrezo.barril(self, centro, semilla)
				"N":
					Atrezo.neumaticos(self, centro, semilla)
				"U":
					Atrezo.contenedor(self, centro, 0.2, semilla)
				"T":
					_crear_arbol(Atrezo.arbol_seco(self, centro, semilla), Vector2i(x, y))
				"b":
					Atrezo.arbusto(self, centro, semilla)
				"r":
					Atrezo.roca(self, centro, semilla)
				"X":  # coche abandonado y averiado (se puede arreglar con R)
					coches_abandonados.append([centro + Vector3(0, 0, -0.3), -PI / 2.0 + 0.12, Vector2i(x, y)])
			# Debajo de farolas y coches: acera o asfalto, según lo que haya al lado
			if c in "VXK":
				var al_lado := _letra(x - 1, y) + _letra(x + 1, y)
				if "_" in al_lado and c == "V":
					suelo_barrio.vereda(x, y)
				elif "=" in al_lado and c == "X":
					suelo_barrio.calle(x, y)
			if OBJETOS.has(c):
				_crear_objeto(c, centro)
			# La hierba crece en el exterior (no en caminos, acera ni carretera)
			if c in " TbrGNUFI" and not (pueblos and pueblos.en_garage_inicial(Vector2i(x, y))):
				sitios_hierba.append(Vector2i(x, y))

	# Calles, veredas y caminitos: una sola capa que se funde con el pasto (scripts/3d/suelos/)
	suelo_barrio.tender(self, CaminosTierra.tramos_de_mapa(MAPA), huecos)

	# Hierba en trozos de 8 x 8 casillas: cada trozo se oculta solo cuando está lejos
	# de la cámara (visibility_range), así la hierba que no se ve no gasta.
	var trozos := {}
	for s in sitios_hierba:
		var clave := Vector2i(floori(s.x / 8.0), floori(s.y / 8.0))
		if not trozos.has(clave):
			trozos[clave] = []
		trozos[clave].append(s)
	for clave in trozos:
		var hierba := MultiMeshInstance3D.new()
		hierba.set_script(load("res://scripts/3d/hierba_3d.gd"))
		hierba.matas_por_casilla = 5 if Ajustes.calidad_alta else 2
		hierba.add_to_group("hierba_barrio")
		add_child(hierba)
		hierba.configurar(trozos[clave], clave.x * 1000 + clave.y, Vector3(clave.x * 8 + 4, 0, clave.y * 8 + 4), 36.0)

	jugador = CharacterBody3D.new()
	jugador.set_script(load("res://scripts/3d/jugador_3d.gd"))
	jugador.position = inicio
	refugio = inicio
	jugador.supervivencia = supervivencia
	add_child(jugador)

	_preparar_rejilla(ancho, alto)
	for datos_coche in coches_abandonados:
		var abandonado := crear_coche(datos_coche[0], datos_coche[1], datos_coche[2], true, "calle_%d_%d" % [datos_coche[2].x, datos_coche[2].y])
		for dx in range(-2, 3):
			abandonado.celdas_bloqueadas.append(datos_coche[2] + Vector2i(dx, 0))
	_poner_bicis_barrio(ancho, alto)
	# Enemigos ('I' en el mapa)
	for y in alto:
		for x in ancho:
			if _letra(x, y) == "I":
				crear_enemigo(Vector3(x + 0.5, 0, y + 0.5))
	_crear_supervivientes()


## Rejilla de caminos para los enemigos: cada casilla es libre u ocupada.
func _preparar_rejilla(ancho: int, alto: int) -> void:
	for r in [rejilla, rejilla_romper]:
		r.region = Rect2i(0, 0, ancho, alto)
		r.cell_size = Vector2(1, 1)
		r.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		r.update()
	for y in alto:
		for x in ancho:
			var c := _letra(x, y)
			if c in BLOQUEA_ENEMIGOS:
				rejilla.set_point_solid(Vector2i(x, y), true)
				rejilla_romper.set_point_solid(Vector2i(x, y), true)
			if c == "X":  # el coche ocupa varias casillas
				for dx in range(-2, 3):
					var casilla := Vector2i(x + dx, y)
					if rejilla.is_in_boundsv(casilla):
						rejilla.set_point_solid(casilla, true)
						rejilla_romper.set_point_solid(casilla, true)
	for puerta in get_tree().get_nodes_in_group("puertas"):
		_actualizar_casilla(puerta.casilla)  # las puertas empiezan cerradas
		puerta.cambiada.connect(func(p): _actualizar_casilla(p.casilla))
	for casilla in ventanas:
		_actualizar_casilla(casilla)
		ventanas[casilla].cambiada.connect(func(v): _actualizar_casilla(v.casilla))


## Vuelve a calcular si los infectados pueden pasar por una casilla con puerta o con algo construido.
func _actualizar_casilla(casilla: Vector2i) -> void:
	if not rejilla.is_in_boundsv(casilla):
		return  # fuera del barrio no hay rejilla de caminos (lo construido allí solo estorba físicamente)
	var puerta := puerta_en(casilla)
	var obra := construccion_en(casilla)
	if obra and not obra.bloquea():
		obra = null  # suelo, pinchos, trampilla o una puerta tuya abierta: se puede pasar
	var cerrada: bool = puerta != null and not puerta.abierta
	var ventana := ventana_en(casilla)
	var cristal: bool = ventana != null and not ventana.pasable()
	rejilla.set_point_solid(casilla, cerrada or cristal or obra != null)
	rejilla_romper.set_point_solid(casilla, cerrada and not LOS_INFECTADOS_ROMPEN_PUERTAS)
	rejilla_romper.set_point_weight_scale(casilla, 1.0 + (PESO_PUERTA if cerrada else 0.0) + (PESO_VENTANA if cristal else 0.0) + (PESO_OBRA if obra else 0.0))


## Lo que un infectado tendría que romper para pasar por esa casilla (o null).
func obstaculo_en(casilla: Vector2i) -> Node3D:
	var obra := construccion_en(casilla)
	if obra and obra.bloquea():
		return obra
	var puerta := puerta_en(casilla)
	if puerta and not puerta.abierta and LOS_INFECTADOS_ROMPEN_PUERTAS:
		return puerta
	var ventana := ventana_en(casilla)
	if ventana and not ventana.pasable():
		return ventana
	return null


## La casilla libre de la rejilla más cercana a un punto (hasta "radio" casillas). Vector2i.MAX = ninguna.
func casilla_libre(r: AStarGrid2D, p: Vector3, radio: int) -> Vector2i:
	var centro := Vector2i(floori(p.x), floori(p.z)).clamp(r.region.position, r.region.end - Vector2i.ONE)
	var mejor := Vector2i.MAX
	var nota := INF
	for x in range(-radio, radio + 1):
		for y in range(-radio, radio + 1):
			var c := centro + Vector2i(x, y)
			if not r.is_in_boundsv(c) or r.is_point_solid(c):
				continue
			var d := Vector2(c.x + 0.5 - p.x, c.y + 0.5 - p.z).length_squared()
			if d < nota:
				nota = d
				mejor = c
	return mejor


## Camino (lista de puntos) desde "desde" hasta "hasta" esquivando paredes y puertas cerradas.
## Con romper = true, el camino puede pasar por puertas y construcciones (habrá que romperlas).
func ruta(desde: Vector3, hasta: Vector3, romper := false) -> PackedVector3Array:
	if modulo("techos"):  # azoteas, áticos y escaleras de fuera (scripts/modulos/techos.gd)
		var por_arriba: PackedVector3Array = modulo("techos").ruta(desde, hasta, romper)
		if not por_arriba.is_empty():
			return por_arriba
	if modulo("casas"):  # casas nuevas: puertas, escaleras y rodeos (scripts/modulos/casas.gd)
		var por_casa: PackedVector3Array = modulo("casas").ruta(desde, hasta, romper)
		if not por_casa.is_empty():
			return por_casa
	var r: AStarGrid2D = rejilla_romper if romper else rejilla
	var a := Vector2i(floori(desde.x), floori(desde.z))
	var b := Vector2i(floori(hasta.x), floori(hasta.z))
	var puntos := PackedVector3Array()
	if not r.is_in_boundsv(a) or not r.is_in_boundsv(b):
		return puntos
	if r.is_point_solid(b):
		return puntos  # no se puede llegar (por ejemplo, detrás de una puerta cerrada)
	var desde_1 := 1
	if r.is_point_solid(a):
		# Pegado a una valla o a un mueble: sale primero a la casilla libre que tiene más a mano, que es la
		# de su lado. (Antes el camino podía salir por el otro lado y se quedaba empujando la valla.)
		var libre := casilla_libre(r, desde, 1)
		if libre != Vector2i.MAX:
			a = libre
			desde_1 = 0
	var era_solido := r.is_point_solid(a)
	r.set_point_solid(a, false)  # por si no tiene ninguna libre al lado
	var camino := r.get_id_path(a, b, true)
	r.set_point_solid(a, era_solido)
	for i in range(desde_1, camino.size()):
		puntos.append(Vector3(camino[i].x + 0.5, 0, camino[i].y + 0.5))
	if not puntos.is_empty():
		puntos[puntos.size() - 1] = Vector3(hasta.x, 0, hasta.z)
	return puntos


# ---------------------------------------------------------------- guardar y cargar

## Guarda la partida. Devuelve "" si ha ido bien, o el motivo por el que no se pudo.
func guardar_partida() -> String:
	if en_patio():
		return "The vehicle yard is not saved"
	if Red.es_cliente() or (modulo("planta") and modulo("planta").de_otro):
		return "In an online game only the host saves"
	if supervivencia.esta_muerto:
		return "Can't save: you're dead"
	if coche_actual:
		return "Get out of the car to save"
	if bici_actual:
		return "Get off the bike to save"
	var d := {}
	d["mapa_aleatorio"] = MAPA_ALEATORIO
	d["calles_nuevas"] = calles_nuevas
	d["mundo_lleno"] = mundo_lleno
	d["semilla"] = semilla_mapa
	d["agua_entra"] = agua_entra
	d["dia"] = reloj.dia
	d["minutos"] = reloj.minutos
	d["hora_inicio"] = reloj.hora_inicio
	d["noches_con_horda"] = noches_con_horda
	for barra in ["salud", "hambre", "sed", "energia", "radiacion", "mojado", "altura_mojado"]:
		d[barra] = supervivencia.get(barra)
	d["mochila"] = mochila.contenido.duplicate()
	d["jugador_pos"] = jugador.global_position
	d["jugador_mirando"] = jugador.mirando
	d["refugio"] = refugio
	var abiertas := []
	for puerta in get_tree().get_nodes_in_group("puertas"):
		if puerta.abierta:
			abiertas.append(puerta.casilla)
	d["puertas_abiertas"] = abiertas
	var registrados := []
	for mueble in get_tree().get_nodes_in_group("muebles"):
		if mueble.registrado:
			registrados.append(mueble.clave())
	d["muebles_registrados"] = registrados
	var objetos := []
	for cosa in get_tree().get_nodes_in_group("interactuables"):
		if cosa.get("tipo") != null and cosa.get("cantidad") != null and not cosa.is_queued_for_deletion():
			objetos.append([cosa.tipo, cosa.global_position, cosa.cantidad])
	d["objetos"] = objetos
	var enemigos := []
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.has_meta("del_campo") or e.has_meta("de_zona") or e.is_in_group("rivales"):
			continue  # los del campo, los de las zonas radiactivas y los rivales salen solos otra vez
		enemigos.append([e.global_position, e.salud, "horda" if e.estado == "horda" or (e.estado == "romper" and e.estado_antes == "horda") else "deambular", e.origen, e.radiactivo])
	d["enemigos"] = enemigos
	var coches := []
	for coche in get_tree().get_nodes_in_group("vehiculos"):
		coches.append({"n": str(coche.name), "e": coche.estado()})
	d["coches"] = coches
	var bicis := []  # las abandonadas (la de la intro va aparte, en "bici")
	for b in get_tree().get_nodes_in_group("bicis"):
		if b != bici and not b.is_queued_for_deletion():
			bicis.append([str(b.name), b.global_position, b.rotation, b.tipo, b.color_cuadro.to_html(), b.bateria, b.desgaste, b.apoyada, b.tumbada, b.cadena_salida])
	bicis.append_array(Red.extra.bicis.para_guardar())
	d["bicis"] = bicis
	d["bici_cadena"] = is_instance_valid(bici) and bici.cadena_salida
	var construidas := []
	for p in get_tree().get_nodes_in_group("construcciones"):
		if not p.is_queued_for_deletion() and not p.has_meta("refugio"):  # (las de los refugios van aparte)
			construidas.append([p.pieza, p.casilla, p.a_lo_largo_x, p.salud, p.nivel, p.abierta, p.forma_guardada(), p.cultivo_guardar()])
	d["construcciones"] = construidas
	d["bunker"] = bunker.excavadas.keys()
	d["bunker_hormigon"] = bunker.revestidas.keys()
	d["cemento_puesto"] = true
	d["radiacion_puesta"] = true
	d["semillas_puestas"] = true
	d["armas_puestas"] = true
	d["energia_puesta"] = true
	d["energia_mundo"] = energia_mundo.guardar()
	d["modulos"] = modulos.guardar()
	var salud_puertas := {}  # solo las golpeadas o rotas
	for puerta in get_tree().get_nodes_in_group("puertas"):
		if puerta.salud < puerta.VIDA:
			salud_puertas[puerta.casilla] = puerta.salud
	d["salud_puertas"] = salud_puertas
	var salud_ventanas := {}
	for casilla in ventanas:
		if ventanas[casilla].salud < ventanas[casilla].VIDA:
			salud_ventanas[casilla] = ventanas[casilla].salud
	d["salud_ventanas"] = salud_ventanas
	d["muebles_desmontados"] = muebles_desmontados.duplicate()
	d["arboles_talados"] = arboles_talados.duplicate()
	d["vinetas_vistas"] = vinetas_vistas.duplicate()
	d["personaje"] = Ajustes.personaje.duplicate()  # cómo es tu personaje
	d["tutorial_paso"] = tutorial.paso if tutorial and tutorial.activo else tutorial_paso
	if bici:
		d["bici"] = [bici.global_position, bici.rotation.y, bici.bateria, bici.tipo, bici.color_cuadro.to_html(), bici.desgaste]
		d["camino"] = mundo_grande.camino if mundo_grande else PackedVector2Array()
	if mundo_grande:
		d["arboles_campo"] = mundo_grande.arboles_talados.keys()
	d["clima"] = [clima.siguiente, clima.minutos_para_cambiar]
	if radio:
		d["radio_oidas"] = radio.oidas.duplicate()
	var encendidas := []
	for luz in get_tree().get_nodes_in_group("luces"):
		if luz.encendida:
			encendidas.append(luz.clave)
	d["luces_encendidas"] = encendidas
	d["en_mano"] = [lleva_pistola, lleva_linterna, lleva_pala]
	d["armas"] = disparos.guardar()
	if movil and movil.has_method("guardar"):
		d["celular"] = movil.guardar()
	elif datos_cargados.has("celular"):
		d["celular"] = datos_cargados["celular"]  # (con el móvil viejo no se pierde)
	var aliados := []  # PS-03: la gente que va contigo
	for s in get_tree().get_nodes_in_group("supervivientes"):
		if s.aliado:
			aliados.append(s.datos_aliado())
	d["aliados"] = aliados
	d["almacen"] = almacen.duplicate()  # PS-05
	d["notas_almacen"] = notas_almacen.duplicate()
	var grupos := {}  # PS-04: cuántos quedan de cada grupo rival y cuándo atacaron
	for t in get_tree().get_nodes_in_group("territorios"):
		grupos[t.id] = t.datos_guardar()
	d["grupos_rivales"] = grupos
	var refugios := {}  # P3-51: refugios de supervivientes
	for r in get_tree().get_nodes_in_group("refugios"):
		refugios[r.dueno_nombre] = r.datos_guardar()
	d["refugios"] = refugios
	if has_node("Descubierto"):  # mapa de papel (HUD nuevo): lo descubierto y tus notas
		d["mapa_papel"] = get_node("Descubierto").datos_guardar()
	elif datos_cargados.has("mapa_papel"):
		d["mapa_papel"] = datos_cargados["mapa_papel"]  # (con el HUD viejo no se pierde)
	return "" if Partida.guardar(d) else "The game could not be saved"


## Pone el mundo como estaba en la partida guardada (después de construirlo).
func _aplicar_partida(d: Dictionary) -> void:
	reloj.dia = d["dia"]
	reloj.hora_inicio = d["hora_inicio"]
	reloj.minutos = d["minutos"]
	reloj.fase_actual = reloj.fase()
	noches_con_horda = d["noches_con_horda"]
	for barra in ["salud", "hambre", "sed", "energia", "radiacion", "mojado", "altura_mojado"]:
		supervivencia.set(barra, d.get(barra, 0.0))
	supervivencia.cambiado.emit()
	mochila.contenido.clear()
	mochila.contenido.merge(Mochila.nombres_nuevos(d["mochila"]))
	mochila.cambiada.emit()
	refugio = d["refugio"]
	jugador.global_position = d["jugador_pos"]
	jugador.mirando = d["jugador_mirando"]
	jugador.modelo.rotation.y = jugador.mirando
	for puerta in get_tree().get_nodes_in_group("puertas"):
		if puerta.casilla in d["puertas_abiertas"] and not puerta.abierta:
			puerta.alternar()
	for mueble in get_tree().get_nodes_in_group("muebles"):
		if mueble.clave() in d["muebles_registrados"]:
			mueble.marcar_registrado()
	# Objetos del suelo: se quitan los del mapa y se ponen los guardados
	for cosa in get_tree().get_nodes_in_group("interactuables"):
		if cosa.get("tipo") != null and cosa.get("cantidad") != null:
			cosa.remove_from_group("interactuables")
			cosa.queue_free()
	for o in d["objetos"]:
		_crear_objeto(o[0], o[1], o[2])
	# Infectados: igual
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.remove_from_group("enemigos")
		e.queue_free()
	for datos_e in d["enemigos"]:
		var e := crear_enemigo(datos_e[0], datos_e.size() > 4 and datos_e[4])
		e.salud = datos_e[1]
		e.origen = datos_e[3]
		if datos_e[2] == "horda":
			e.ir_al_refugio.call_deferred(refugio)
	var refugios: Dictionary = d.get("refugios", {})  # P3-51
	for r in get_tree().get_nodes_in_group("refugios"):
		if refugios.has(r.dueno_nombre):
			r.cargar(refugios[r.dueno_nombre])
	var grupos: Dictionary = d.get("grupos_rivales", {})  # PS-04
	for t in get_tree().get_nodes_in_group("territorios"):
		if grupos.has(t.id):
			t.cargar(grupos[t.id])
	almacen = d.get("almacen", {}).duplicate()  # PS-05
	notas_almacen = d.get("notas_almacen", []).duplicate()
	for datos_aliado in d.get("aliados", []):  # PS-03
		load("res://scripts/3d/superviviente_3d.gd").poner_aliado(self, datos_aliado)
	if mundo_grande:
		for clave in d.get("arboles_campo", []):
			mundo_grande.arboles_talados[clave] = true
	# Los vehículos: cada uno por su nombre; el que no esté (campo, río...) se crea otra vez.
	# (Las partidas de antes de los vehículos nuevos los guardaban de otra forma: esos se ignoran.)
	for g in d["coches"]:
		if not g is Dictionary:
			continue
		var v := vehiculo_llamado(g["n"])
		if v == null:
			v = crear_vehiculo_guardado(g["n"], g["e"])
		else:
			v.aplicar_estado(g["e"], true)
		if v == null:
			continue
		if v.global_position.distance_to(v.origen) > 1.5 and not v.celdas_bloqueadas.is_empty():
			liberar_celdas(v.celdas_bloqueadas)
			v.celdas_bloqueadas = []
		if v.distancia_a(jugador.global_position) < 0.2 and absf(v.global_position.y - jugador.global_position.y) < 2.5:
			jugador.global_position = v.to_global(v.lado_de(1))  # guardaste sentado dentro: apareces al lado
	if d.has("clima"):
		clima.poner(d["clima"][0], d["clima"][1])
	if radio and d.has("radio_oidas"):
		radio.oidas = d["radio_oidas"]
	disparos.cargar(d.get("armas", {}))  # (las partidas de antes no lo traen: arma llena y un cargador)
	var en_mano: Array = d.get("en_mano", [false, false])
	lleva_pistola = en_mano[0]
	lleva_linterna = en_mano[1]
	jugador.lleva_pistola = lleva_pistola
	lleva_pala = en_mano.size() > 2 and en_mano[2]
	jugador.lleva_pala = lleva_pala
	var encendidas: Array = d.get("luces_encendidas", [])
	for luz in get_tree().get_nodes_in_group("luces"):
		if luz.clave in encendidas and not luz.encendida:
			luz.alternar()
	vinetas_vistas = d.get("vinetas_vistas", ["fabrica"])
	tutorial_paso = d.get("tutorial_paso", 99)
	if tutorial_paso >= 0 and tutorial_paso < 99:
		empezar_tutorial(tutorial_paso)
	if d.has("bici"):
		if mundo_grande and d.get("camino", PackedVector2Array()).size() > 1:
			mundo_grande.poner_camino(d["camino"])
		bici = CharacterBody3D.new()
		bici.set_script(load("res://scripts/3d/bici_3d.gd"))
		bici.name = "bici_intro"  # (online: el mismo nombre en todas las copias)
		if d["bici"].size() > 5:
			bici.tipo = d["bici"][3]
			bici.color_cuadro = Color.html(d["bici"][4])
			bici.desgaste = d["bici"][5]
		add_child(bici)
		bici.global_position = d["bici"][0]
		bici.rotation.y = d["bici"][1]
		bici.bateria = d["bici"][2]
	if d.get("bici_cadena", false) and is_instance_valid(bici):
		bici.sacar_cadena(true)
	for g in d.get("bicis", []):
		var b: Node3D = get_node_or_null(String(g[0]))
		if b == null:
			b = crear_bici(g[1], g[2].y, String(g[0]))
		b.tipo = g[3]
		b.color_cuadro = Color.html(g[4])
		b.desgaste = g[6]
		b.rehacer_modelo()
		b.global_position = g[1]
		b.rotation = Vector3(0, g[2].y, 0)
		b.bateria = g[5]
		b.tumbada = 0.0
		b.apoyada = 0.0
		if g[8] != 0.0:
			b.tirar_quieta(g[8])
		elif g[7] != 0.0:
			b.apoyar(g[7])
		if (g.size() > 9 and g[9]) != b.cadena_salida:
			if b.cadena_salida:
				b.poner_cadena()
			else:
				b.sacar_cadena(true)
	for casilla in d.get("arboles_talados", []):
		for arbol in get_tree().get_nodes_in_group("arboles"):
			if arbol.casilla == casilla and not arbol.talado:
				arbol.caer(Vector3.ZERO, true)
				arboles_talados.append(casilla)
				rejilla.set_point_solid(casilla, false)
				rejilla_romper.set_point_solid(casilla, false)
	for casilla in d.get("muebles_desmontados", []):
		if desmontables.has(casilla):
			quitar_mueble(desmontables[casilla])
	var salud_ventanas: Dictionary = d.get("salud_ventanas", {})
	for casilla in salud_ventanas:
		if ventanas.has(casilla):
			ventanas[casilla].salud = salud_ventanas[casilla]
			if salud_ventanas[casilla] <= 0.0:
				ventanas[casilla].romper(false)
	var salud_puertas: Dictionary = d.get("salud_puertas", {})
	for puerta in get_tree().get_nodes_in_group("puertas"):
		if salud_puertas.has(puerta.casilla):
			puerta.salud = salud_puertas[puerta.casilla]
			if puerta.salud <= 0.0:
				puerta.romper(false)
			else:
				puerta.barra.poner.call_deferred(puerta.salud / puerta.VIDA, puerta.global_position + Vector3(0, puerta.ALTO + 0.4, 0))
	bunker.cargar(d.get("bunker", []), d.get("bunker_hormigon", []))
	var obras: Array = d.get("construcciones", []).duplicate()
	obras.sort_custom(func(a, b): return a[0] != "cama" and b[0] == "cama")  # las camas al final: buscan sitio para los pies
	for c in obras:
		var p := crear_construccion(c[0], c[1], c[2], c[3] if c.size() > 3 else 0.0, c[4] if c.size() > 4 else 0.0, c[6] if c.size() > 6 else -1)
		if c.size() > 5 and c[5]:
			p.usar(self)  # puerta que estaba abierta
		if c.size() > 7 and not c[7].is_empty():
			p.cultivo_cargar(c[7])  # lo plantado en el huerto
	jugador.suelo_y = jugador.global_position.y if jugador.global_position.y < -1.0 else 0.0
	_colocar_camara(1.0)
	mostrar_mensaje("Game loaded", 2.0)


## Al caer la noche aparece una horda por los bordes del mapa y va hacia el refugio.
func _lanzar_horda() -> void:
	if en_patio():
		return
	if tutorial and tutorial.activo:
		return  # durante el tutorial no hay hordas
	noches_con_horda += 1
	var cuantos := mini(HORDA_BASE + HORDA_POR_NOCHE * (noches_con_horda - 1), HORDA_MAXIMO)
	if Ajustes.con_flojo("flojo_gente"):
		cuantos = ceili(cuantos * 0.6)
	cuantos = mini(cuantos, tope_enemigos - get_tree().get_nodes_in_group("enemigos").size())
	var puestos := 0
	for intento in 400:
		if puestos >= cuantos:
			break
		# Una casilla libre cerca de un borde del mapa, lejos del jugador
		var borde := randi() % 4
		var x := randi_range(1, tamano_mapa.x - 2)
		var y := randi_range(1, tamano_mapa.y - 2)
		match borde:
			0: y = randi_range(1, 3)
			1: y = randi_range(tamano_mapa.y - 4, tamano_mapa.y - 2)
			2: x = randi_range(1, 3)
			3: x = randi_range(tamano_mapa.x - 4, tamano_mapa.x - 2)
		var casilla := Vector2i(x, y)
		if rejilla.is_point_solid(casilla) or _letra(x, y) != " ":
			continue
		var pos := Vector3(x + 0.5, 0, y + 0.5)
		if pos.distance_to(jugador.global_position) < 22.0:
			continue
		if Reparto.activo():
			Reparto.encargar(_infectado_de_horda.bind(pos), Reparto.NORMAL)  # uno por fotograma, no 18 de golpe
		else:
			var enemigo := crear_enemigo(pos)
			enemigo.ir_al_refugio(refugio)
		puestos += 1
	Registro.anotar("horda", {"noche": noches_con_horda, "infectados": puestos})
	if puestos > 0:
		mostrar_mensaje("Night has fallen. A horde of %d infected is coming for your shelter!" % puestos, 4.5)
	else:
		mostrar_mensaje("Night has fallen. Be careful.", 3.0)


func _infectado_de_horda(pos: Vector3) -> void:
	var enemigo := crear_enemigo(pos)
	enemigo.ir_al_refugio(refugio)


## Hacia dónde caben los pies de una cama con la almohada en esa casilla (ver Construccion.PIES), empezando por
## "primero". -1 = hacia ningún lado: queda un catre de una casilla.
func pies_de_cama(casilla: Vector2i, nivel: float, primero := 0) -> int:
	for k in [0, 2, 1, 3]:
		var i: int = (primero + k) % 4
		if motivo_pies_de_cama(casilla, nivel, i) == "":
			return i
	return -1


## "" si la cama cabe entera hacia ese lado, o por qué no.
func motivo_pies_de_cama(casilla: Vector2i, nivel: float, pies: int) -> String:
	const NO := "The bed takes two tiles and it doesn't fit that way (R: rotate)"
	var c2: Vector2i = casilla + Construccion.PIES[pies]
	if construccion_en(c2, nivel) != null:
		return NO
	var a := Vector3(casilla.x + 0.5, nivel, casilla.y + 0.5)
	var b := Vector3(c2.x + 0.5, nivel, c2.y + 0.5)
	if nivel < -1.0:
		if not bunker.esta_excavada(c2):
			return NO
		for e in bunker.entradas:
			if is_instance_valid(e) and e.casilla == c2:
				return NO
	else:
		if puerta_en(c2) or ventana_en(c2) or _letra(c2.x, c2.y) in "#DOFTrGNUVXABSEWJ" or (rejilla.is_in_boundsv(c2) and rejilla.is_point_solid(c2)):
			return NO
		a.y = MundoVivo.altura(a)
		b.y = MundoVivo.altura(b)
		if absf(a.y - b.y) > 0.3:
			return NO
	# De la almohada a los pies no puede haber nada, tampoco un tabique entre las dos casillas
	var forma := PhysicsShapeQueryParameters3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(1.7, 0.7, 0.7) if pies % 2 == 0 else Vector3(0.7, 0.7, 1.7)
	forma.shape = caja
	forma.transform = Transform3D(Basis(), (a + b) / 2.0 + Vector3(0, 0.65, 0))
	forma.collision_mask = 0xFFFFFFFF & ~64
	if jugador:
		forma.exclude = [jugador.get_rid()]
	return "" if get_world_3d().direct_space_state.intersect_shape(forma, 1).is_empty() else NO


## Pone una pieza construida (valla, muro...) en una casilla. Los infectados ya no pasan por ahí.
func crear_construccion(pieza: String, casilla: Vector2i, a_lo_largo_x: bool, salud := 0.0, nivel := 0.0, esquina := -1) -> Node3D:
	var p := StaticBody3D.new()
	p.set_script(load("res://scripts/3d/construccion_3d.gd"))
	if pieza == "cama" and esquina < 0:
		esquina = pies_de_cama(casilla, nivel, 0 if a_lo_largo_x else 1)
	p.configurar(pieza, casilla, a_lo_largo_x, nivel, esquina)
	p.salud = salud  # 0 = nueva
	p.mundo = self
	add_child(p)
	if nivel > -1.0:
		var puerta := puerta_en(casilla)
		if puerta and DatosConstrucciones.PIEZAS[pieza].get("solo_en_puertas", false):
			puerta.atrancada = true  # barricada: la puerta ya no se abre
		_actualizar_casilla(casilla)
		_actualizar_casilla(p.casilla2)
	if pieza == "escotilla":
		bunker.preparar_entrada(p)
	if nivel > -1.0 and TechoObra.es_barrera(p):
		avisar_techos(casilla)
	Red.construccion_creada(pieza, casilla, a_lo_largo_x, salud, nivel, esquina)
	return p


## Techos automáticos (P3-55): al poner o quitar una pared, se mira (una vez por fotograma)
## si se ha cerrado o abierto algún recinto. Ver scripts/3d/techo_obra.gd.
var _techos_pendientes := {}
var avisar_techo := false  # true si lo último lo has construido tú (para avisarte del techo nuevo)


func avisar_techos(casilla: Vector2i) -> void:
	if _techos_pendientes.is_empty():
		_revisar_techos.call_deferred()
	_techos_pendientes[casilla] = true


func _revisar_techos() -> void:
	var cambiadas := _techos_pendientes.keys()
	_techos_pendientes.clear()
	if cambiadas.is_empty():
		return
	TechoObra.revisar(self, cambiadas)
	avisar_techo = false
	Cobijos.de(self).revisar()


## Se acaba de poner un techo sobre lo que has construido.
func techo_nuevo(techo: Node3D) -> void:
	if techo.casillas.is_empty() or jugador == null or not avisar_techo:
		return
	var c: Vector2i = techo.casillas.keys()[0]
	if Vector2(c.x - jugador.global_position.x, c.y - jugador.global_position.z).length() < 30.0:
		mostrar_mensaje("Enclosure closed! A %s roof has been added" % ("corrugated iron" if techo.tipo == "chapa" else "wooden plank"), 2.5)


## Una puerta tuya se ha abierto o cerrado: los infectados ya pueden (o no) pasar por ahí.
func actualizar_paso(casilla: Vector2i) -> void:
	_actualizar_casilla(casilla)


## Dormir en la cama de campaña: de noche y sin infectados cerca, pasas a las 7:00.
func dormir() -> void:
	if Red.es_cliente():
		mostrar_mensaje("In an online game only the host can sleep", 2.0)
		return
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.global_position.distance_to(jugador.global_position) < 18.0 and absf(e.global_position.y - jugador.global_position.y) < 3.0:
			mostrar_mensaje("You can't sleep: there are infected nearby", 2.0)
			return
	var hora: float = reloj.hora()
	if hora > 7.0 and hora < 19.0:
		mostrar_mensaje("You're not sleepy (you can only sleep at night)", 2.0)
		return
	var hasta := 7.0 * 60.0
	var faltan: float = (hasta - reloj.minutos) if reloj.minutos < hasta else (24.0 * 60.0 - reloj.minutos + hasta)
	reloj.minutos += faltan
	if reloj.minutos >= 24.0 * 60.0:
		reloj.minutos -= 24.0 * 60.0
		reloj.dia += 1
		reloj.nuevo_dia.emit(reloj.dia)  # (P4-01: así el huerto crece aunque duermas)
	supervivencia.sumar("energia", supervivencia.tope("energia"))
	supervivencia.sumar("hambre", -15.0)
	supervivencia.sumar("sed", -20.0)
	sonar_mano("equipo/tela", -6.0, 0.7)
	Registro.anotar("dormir", {"dia": reloj.dia})
	hud.rotulo("You slept", "Day %d · 07:00" % reloj.dia, 2.5, true)


# ---------------------------------------------------------------- almacén de la base (PS-05)

## E en una caja de almacén: abre la ventana para guardar y sacar cosas (scripts/ventana_almacen.gd).
func abrir_almacen(caja: Node3D) -> void:
	if ventana_inventario.abierta:
		return
	var ventana: CanvasLayer = load("res://scripts/ventana_almacen.gd").new()
	add_child(ventana)
	ventana.abrir(self, caja)


## La caja de almacén más cercana a "pos" (a menos de "radio" metros y a la misma altura), o null.
func almacen_cerca(pos: Vector3, radio: float) -> Node3D:
	var mejor: Node3D = null
	var dist := radio
	for p in get_tree().get_nodes_in_group("construcciones"):
		if p.pieza != "almacen" or p.is_queued_for_deletion() or p.has_meta("refugio") or absf(p.global_position.y - pos.y) > 3.0:
			continue
		var d := Vector2(p.global_position.x - pos.x, p.global_position.z - pos.z).length()
		if d < dist:
			dist = d
			mejor = p
	return mejor


func almacen_cuantos(tipo: String) -> int:
	return almacen.get(tipo, 0)


func almacen_total() -> int:
	var total := 0
	for tipo in almacen:
		total += almacen[tipo]
	return total


func almacen_meter(tipo: String, cuantos: int) -> void:
	if cuantos > 0:
		almacen[tipo] = almacen_cuantos(tipo) + cuantos
		Red.extra.base.almacen_mueve(tipo, cuantos)


## Saca hasta "cuantos" (devuelve cuántos ha sacado de verdad).
func almacen_sacar(tipo: String, cuantos: int) -> int:
	var n := mini(cuantos, almacen_cuantos(tipo))
	if n > 0:
		almacen[tipo] -= n
		if almacen[tipo] <= 0:
			almacen.erase(tipo)
		Red.extra.base.almacen_mueve(tipo, -n)
	return n


## Apunta lo que ha hecho un aliado con el almacén (se guardan las 5 últimas).
func almacen_nota(texto: String) -> void:
	notas_almacen.push_front("Day %d · %s" % [reloj.dia, texto])
	if notas_almacen.size() > 5:
		notas_almacen.resize(5)
	Red.extra.base.almacen_notas()


func quitar_construccion(p: Node3D) -> void:
	Red.construccion_quitada(p.pieza, p.casilla, p.nivel)
	p.remove_from_group("construcciones")
	p.queue_free()
	if p.nivel > -1.0 and TechoObra.es_barrera(p):
		avisar_techos(p.casilla)
	if p.nivel > -1.0:
		var puerta := puerta_en(p.casilla)
		if puerta:
			puerta.atrancada = false
		_actualizar_casilla(p.casilla)
		_actualizar_casilla(p.casilla2)
	if p.pieza == "escotilla":
		bunker.quitar_entrada(p)


## Los infectados han roto una pieza: desaparece y deja una madera en el suelo.
func construccion_rota(p: Node3D) -> void:
	var nombre: String = DatosConstrucciones.PIEZAS[p.pieza]["nombre"]
	Registro.anotar("construccion_rota", {"pieza": p.pieza})
	_crear_objeto("m", p.global_position + Vector3(randf_range(-0.2, 0.2), 0, 0.3))
	quitar_construccion(p)
	if p.global_position.distance_to(jugador.global_position) < 30.0:
		mostrar_mensaje("The infected broke your %s!" % nombre, 2.5)


## La pieza construida que hay en esa casilla, o null.
## Sacos de cemento en la fábrica, la gasolinera y la granja (una vez por partida).
func _poner_cemento() -> void:
	if fabrica:
		var cuantos := [4, 4, 3]
		var sitios: Array = fabrica.sitios_cemento()
		for i in sitios.size():
			_crear_objeto("e", sitios[i], cuantos[i])
	for lugar in get_tree().get_nodes_in_group("lugares"):
		for s in lugar.sitios_cemento():
			_crear_objeto("e", s[0], s[1])


## ¿Se ve el interior desde dentro? (primera persona, pero no en el modo libre de construir)
func vista_interior() -> bool:
	return primera_persona and not (construccion and construccion.libre)


func construccion_en(casilla: Vector2i, nivel := 0.0) -> Node3D:
	for p in get_tree().get_nodes_in_group("construcciones"):
		if p.ocupa(casilla) and absf(p.nivel - nivel) < 1.0 and not p.is_queued_for_deletion():
			return p
	return null


## La puerta que hay en esa casilla, o null.
func puerta_en(casilla: Vector2i) -> Node3D:
	for puerta in get_tree().get_nodes_in_group("puertas"):
		if puerta.casilla == casilla:
			return puerta
	return null


## Otras personas vivas (Fase 3B): salen fuera, lejos de ti, y pasean buscando comida.
func _crear_supervivientes() -> void:
	if Red.es_cliente() or not con_gente or en_patio():
		return  # (en compañía los pone el anfitrión: scripts/red/red_gente.gd)
	var datos = load("res://datos/supervivientes.gd")
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla_mapa + 77
	var puestos: Array[Vector3] = []
	for persona in datos.LISTA.slice(0, datos.CUANTOS):
		for intento in 200:
			var casilla := Vector2i(rnd.randi_range(1, tamano_mapa.x - 2), rnd.randi_range(1, tamano_mapa.y - 2))
			var pos := Vector3(casilla.x + 0.5, 0, casilla.y + 0.5)
			if not casilla_de_fuera_libre(casilla) or pos.distance_to(jugador.global_position) < 15.0:
				continue
			var junto := false
			for otro in puestos:
				if otro.distance_to(pos) < 10.0:
					junto = true
			if junto:
				continue
			puestos.append(pos)
			var s := CharacterBody3D.new()
			s.set_script(load("res://scripts/3d/superviviente_3d.gd"))
			s.position = pos
			s.mundo = self
			s.jugador = jugador
			s.nombre = persona["nombre"]
			s.ropa = persona["ropa"]
			s.pantalon = persona["pantalon"]
			s.sin_gafas = not persona["gafas"]
			s.frases = persona["frases"]
			add_child(s)
			break


## Casilla de fuera (hierba, camino, acera o carretera) por la que se puede andar.
func casilla_de_fuera_libre(casilla: Vector2i) -> bool:
	if not rejilla.is_in_boundsv(casilla) or rejilla.is_point_solid(casilla):
		return false
	return _letra(casilla.x, casilla.y) in " ,_=" and not _techado(casilla)


func _techado(casilla: Vector2i) -> bool:
	for techo in get_tree().get_nodes_in_group("techos"):
		if techo.cubre(casilla):
			return true
	return false


func crear_enemigo(pos: Vector3, radiactivo := false) -> CharacterBody3D:
	var enemigo := CharacterBody3D.new()
	enemigo.set_script(load("res://scripts/3d/enemigo_3d.gd"))
	enemigo.position = pos
	enemigo.radiactivo = radiactivo
	enemigo.mundo = self
	enemigo.jugador = jugador
	add_child(enemigo)
	return enemigo


## Un enemigo ha golpeado al jugador.
func jugador_herido(dano: float, desde: Vector3, tipo := "mordida") -> void:
	if absf(desde.y - jugador.global_position.y) > 3.0:
		return  # uno está en el búnker y el otro arriba
	if supervivencia.esta_muerto or jugador.modo == "rodar" or coche_actual:
		return  # rodando se esquivan los golpes, y dentro del coche no te alcanzan
	var entero := dano
	dano = modulo("equipo").amortiguar(dano, tipo) if modulo("equipo") else dano  # casco y chaleco
	if dano >= entero:  # nada paró el golpe (el casco y el chaleco ya suenan solos)
		efectos.sonar("cuerpo_golpe", jugador.global_position + Vector3.UP * 1.2, clampf(0.45 + dano / 40.0, 0.5, 1.0), randf_range(0.95, 1.1))
	Registro.anotar("herido", {"por": tipo, "dano": snappedf(dano, 0.1), "tenia": roundi(supervivencia.salud)})
	supervivencia.sumar("salud", -dano * Personajes.rasgo("dano"))
	modulos.llamar("al_herir", [dano * Personajes.rasgo("dano")])
	hud.destello_dano()
	camara_arriba.sacudir(clampf(0.25 + dano / 40.0, 0.3, 0.7))  # la cámara se sacude con el golpe
	golpes_vista.recibir(desde, dano / 30.0)
	Mando.vibrar(0.5, 0.8, 0.3)  # el mando vibra al recibir un golpe
	var empuje := jugador.global_position - desde
	empuje.y = 0
	jugador.velocity += empuje.normalized() * 3.0
	if supervivencia.salud <= 0.0 and not supervivencia.esta_muerto:
		supervivencia.esta_muerto = true
		supervivencia.muerto.emit()


func _es_pared(x: int, y: int) -> bool:
	if y < 0 or y >= MAPA.size():
		return false
	var fila: String = MAPA[y]
	return x >= 0 and x < fila.length() and fila[x] in "#O"


## Pared fina que se une sola con las paredes y puertas vecinas.
## Por fuera es de ladrillo; por el lado de las habitaciones lleva yeso y zócalo.
func _crear_pared(x: int, y: int) -> void:
	var raiz := Node3D.new()  # todo lo que se dibuja (para poder bajarla si tapa)
	raiz.position = Vector3(x + 0.5, 0, y + 0.5)
	add_child(raiz)
	var cuerpo := StaticBody3D.new()
	cuerpo.position = raiz.position
	add_child(cuerpo)

	var g := GROSOR_PARED / 2.0
	var une := func(dx: int, dy: int) -> bool:
		var c := _letra(x + dx, y + dy)
		return c == "#" or c == "D" or c == "O"
	var n: bool = une.call(0, -1)
	var s: bool = une.call(0, 1)
	var e: bool = une.call(1, 0)
	var o: bool = une.call(-1, 0)
	# Trozos: el poste del centro y un brazo hacia cada vecina
	var trozos := [[Vector3(GROSOR_PARED, 0, GROSOR_PARED), Vector3.ZERO]]
	if n: trozos.append([Vector3(GROSOR_PARED, 0, 0.5 - g), Vector3(0, 0, -(0.5 + g) / 2.0)])
	if s: trozos.append([Vector3(GROSOR_PARED, 0, 0.5 - g), Vector3(0, 0, (0.5 + g) / 2.0)])
	if e: trozos.append([Vector3(0.5 - g, 0, GROSOR_PARED), Vector3((0.5 + g) / 2.0, 0, 0)])
	if o: trozos.append([Vector3(0.5 - g, 0, GROSOR_PARED), Vector3(-(0.5 + g) / 2.0, 0, 0)])
	for trozo in trozos:
		var tam: Vector3 = trozo[0] + Vector3(0, ALTO_PARED, 0)
		var centro: Vector3 = trozo[1] + Vector3(0, ALTO_PARED / 2.0, 0)
		Atrezo.caja_recta(raiz, tam, centro, mat_ladrillo)
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = tam
		forma.shape = caja
		forma.position = centro
		cuerpo.add_child(forma)
	# Remate de la parte de arriba
	Atrezo.caja(raiz, Vector3(GROSOR_PARED + 0.04, 0.05, GROSOR_PARED + 0.04), Vector3(0, ALTO_PARED, 0), _color(Color(0.5, 0.48, 0.45)))

	# Yeso y zócalo en las caras que dan a una habitación
	var ancho_x := Vector2(-0.5 if o else -g, 0.5 if e else g)  # de dónde a dónde va la pared en X
	var ancho_z := Vector2(-0.5 if n else -g, 0.5 if s else g)  # y en Z
	var caras := [
		[Vector2i(0, -1), Vector3(0, 0, -g - 0.006), Vector3(ancho_x.y - ancho_x.x, 0, 0.012), (ancho_x.x + ancho_x.y) / 2.0, true],
		[Vector2i(0, 1), Vector3(0, 0, g + 0.006), Vector3(ancho_x.y - ancho_x.x, 0, 0.012), (ancho_x.x + ancho_x.y) / 2.0, true],
		[Vector2i(1, 0), Vector3(g + 0.006, 0, 0), Vector3(0.012, 0, ancho_z.y - ancho_z.x), (ancho_z.x + ancho_z.y) / 2.0, false],
		[Vector2i(-1, 0), Vector3(-g - 0.006, 0, 0), Vector3(0.012, 0, ancho_z.y - ancho_z.x), (ancho_z.x + ancho_z.y) / 2.0, false],
	]
	for cara in caras:
		var lado: Vector2i = cara[0]
		if not (_letra(x + lado.x, y + lado.y) in INTERIOR) or _letra(x + lado.x, y + lado.y) == "D":
			continue
		var pos: Vector3 = cara[1]
		var tam: Vector3 = cara[2]
		if cara[4]:
			pos.x = cara[3]
		else:
			pos.z = cara[3]
		Atrezo.caja(raiz, tam + Vector3(0, ALTO_PARED - 0.04, 0), pos + Vector3(0, ALTO_PARED / 2.0, 0), mat_yeso)
		var hacia := Vector3(lado.x, 0, lado.y) * 0.012
		Atrezo.caja(raiz, tam + Vector3(0, 0.12, 0) + Vector3(absf(hacia.x), 0, absf(hacia.z)), pos + hacia + Vector3(0, 0.06, 0), mat_zocalo)
	paredes.append([raiz, x + 0.5, y + 0.5])


func _crear_ventana(x: int, y: int) -> void:
	var horizontal := _es_pared(x - 1, y) or _es_pared(x + 1, y) or _letra(x - 1, y) == "D" or _letra(x + 1, y) == "D"
	var v := Node3D.new()
	v.set_script(load("res://scripts/3d/ventana_3d.gd"))
	v.configurar(Vector2i(x, y), horizontal, mat_ladrillo, mat_yeso)
	# Qué caras dan a una habitación (en el giro de la ventana, +z es sur si es horizontal y este si no)
	var delante := Vector2i(0, 1) if horizontal else Vector2i(1, 0)
	for lado in [1, -1]:
		var c := _letra(x + delante.x * lado, y + delante.y * lado)
		if c in INTERIOR and c != "D":
			v.lados_con_yeso.append(lado)
	add_child(v)
	ventanas[Vector2i(x, y)] = v
	paredes.append([v.dibujo, x + 0.5, y + 0.5])


## La ventana que hay en esa casilla, o null.
func ventana_en(casilla: Vector2i) -> Node3D:
	return ventanas.get(casilla)


func _crear_puerta(x: int, y: int) -> void:
	var horizontal := _es_pared(x - 1, y) or _es_pared(x + 1, y)
	var puerta := StaticBody3D.new()
	puerta.set_script(load("res://scripts/3d/puerta_3d.gd"))
	puerta.configurar(Vector2i(x, y), horizontal)
	add_child(puerta)
	# Dintel: el trozo de pared que hay encima de la puerta (así el hueco llega hasta arriba)
	var dintel := Node3D.new()
	dintel.position = Vector3(x + 0.5, 0, y + 0.5)
	dintel.rotation.y = 0.0 if horizontal else PI / 2.0
	add_child(dintel)
	var alto_dintel: float = ALTO_PARED - puerta.ALTO
	Atrezo.caja_recta(dintel, Vector3(1.0, alto_dintel, GROSOR_PARED), Vector3(0, puerta.ALTO + alto_dintel / 2.0, 0), mat_ladrillo)
	Atrezo.caja(dintel, Vector3(1.0, 0.05, GROSOR_PARED + 0.04), Vector3(0, ALTO_PARED, 0), _color(Color(0.5, 0.48, 0.45)))
	paredes.append([dintel, x + 0.5, y + 0.5])


## Muebles que se pegan a la pared que tengan al lado (mira arriba, abajo, derecha, izquierda).
## La espalda del mueble queda contra la pared.
func _crear_mueble(letra: String, x: int, y: int, semilla: int) -> void:
	var fondo: float = {"A": 0.5, "J": 0.45, "B": 2.0, "S": 0.85, "E": 0.35}[letra]  # profundidad
	var giro := 0.0
	var hacia := Vector3.ZERO  # dirección hacia la pared
	if _es_pared(x, y - 1):
		hacia = Vector3(0, 0, -1)
	elif _es_pared(x, y + 1):
		hacia = Vector3(0, 0, 1)
		giro = PI
	elif _es_pared(x + 1, y):
		hacia = Vector3(1, 0, 0)
		giro = -PI / 2.0
	elif _es_pared(x - 1, y):
		hacia = Vector3(-1, 0, 0)
		giro = PI / 2.0
	var pos := Vector3(x + 0.5, 0, y + 0.5) + hacia * (CARA_PARED - fondo / 2.0 - 0.01)
	var nodo: Node3D
	match letra:
		"A", "J":
			var datos: Dictionary = MUEBLES[letra]
			var mueble := StaticBody3D.new()
			mueble.set_script(load("res://scripts/3d/mueble_3d.gd"))
			mueble.configurar(datos["clase"], datos, pos, giro)
			add_child(mueble)
			nodo = mueble
		"B":
			nodo = Atrezo.cama(self, pos, giro, semilla)
		"S":
			nodo = Atrezo.sofa(self, pos, giro, semilla)
		"E":
			nodo = Atrezo.estanteria(self, pos, giro, semilla)
	_hacer_desmontable(nodo, letra, Vector2i(x, y))


func _hacer_desmontable(nodo: Node3D, letra: String, casilla: Vector2i) -> void:
	nodo.add_to_group("desmontables")
	nodo.set_meta("letra", letra)
	nodo.set_meta("casilla", casilla)
	desmontables[casilla] = nodo


## El mueble desmontable que ocupa esa casilla (o null). Los grandes (cama, sofá) ocupan dos.
func mueble_en_casilla(casilla: Vector2i) -> Node3D:
	if desmontables.has(casilla):
		return desmontables[casilla]
	var forma := PhysicsShapeQueryParameters3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.6, 0.6, 0.6)
	forma.shape = caja
	forma.transform = Transform3D(Basis(), Vector3(casilla.x + 0.5, 0.4, casilla.y + 0.5))
	for choque in get_world_3d().direct_space_state.intersect_shape(forma, 6):
		var n: Node = choque["collider"]
		while n and n != self:
			if n.is_in_group("desmontables"):
				return n
			n = n.get_parent()
	return null


## Quita un mueble desmontado: desaparece y su casilla queda libre.
func quitar_mueble(nodo: Node3D) -> void:
	var casilla: Vector2i = nodo.get_meta("casilla")
	desmontables.erase(casilla)
	muebles_desmontados.append(casilla)
	nodo.remove_from_group("desmontables")
	nodo.remove_from_group("interactuables")
	nodo.queue_free()
	rejilla.set_point_solid(casilla, false)
	rejilla_romper.set_point_solid(casilla, false)


## Termina de desmontar un mueble: te da sus materiales (lo que no cabe cae al suelo).
## Envuelve un árbol dibujado para que se pueda talar (scripts/3d/arbol_3d.gd).
func _crear_arbol(dibujo: Node3D, casilla: Vector2i) -> void:
	var a := Node3D.new()
	a.set_script(load("res://scripts/3d/arbol_3d.gd"))
	add_child(a)
	a.global_position = Vector3(dibujo.global_position.x, 0, dibujo.global_position.z)
	a.mundo = self
	a.casilla = casilla
	dibujo.reparent(a)
	a.arbol = dibujo


func empezar_a_talar(arbol: Node3D) -> void:
	empezar_tarea(arbol, "CHOPPING TREE", arbol.SEGUNDOS, _acabar_tala.bind(arbol))


## Los árboles del mundo grande no son nodos sueltos: se pone una marca donde está el árbol.
func _talar_arbol_del_campo(q: Vector3) -> void:
	if _marca_arbol == null:
		_marca_arbol = Node3D.new()
		add_child(_marca_arbol)
	_marca_arbol.global_position = q
	empezar_tarea(_marca_arbol, "CHOPPING TREE", 5.0, func():
		mundo_grande.talar(q)
		var metidos: int = mochila.anadir("m", 5)
		if metidos < 5:
			soltar_en_suelo("m", 5 - metidos)
		Construccion.astillas(self, q + Vector3(0, 1.0, 0))
		mostrar_mensaje("Tree chopped!  (+5 wood)", 2.5))


func _acabar_tala(arbol: Node3D) -> void:
	arbol.caer(jugador.global_position)
	arboles_talados.append(arbol.casilla)
	rejilla.set_point_solid(arbol.casilla, false)
	rejilla_romper.set_point_solid(arbol.casilla, false)
	var cuantos: int = arbol.MADERA
	var metidos: int = mochila.anadir("m", cuantos)
	if metidos < cuantos:
		soltar_en_suelo("m", cuantos - metidos)
	mostrar_mensaje("Tree chopped!  (+%d wood)" % cuantos, 2.5)


## Tareas que llevan un rato (talar, arreglar un coche...): das golpes cada 0,6 s, haces ruido
## y sale una barra de progreso. Si te mueves o te alejas, paras.
func empezar_tarea(objetivo: Node3D, titulo: String, segundos: float, al_acabar: Callable) -> void:
	Registro.anotar("tarea", {"titulo": titulo, "segundos": segundos})
	tarea = {"objetivo": objetivo, "titulo": titulo, "segundos": segundos, "al_acabar": al_acabar}
	progreso_tala = 0.0
	espera_hachazo = 0.0
	talando = objetivo


func _lejos_de_la_tarea(objetivo: Node3D) -> bool:
	if objetivo.has_method("distancia_a"):  # vehículos: hasta su borde (un bus mide 10 m)
		return objetivo.distancia_a(jugador.global_position) > 2.5
	return jugador.global_position.distance_to(objetivo.global_position) > 3.2


func _seguir_tarea(delta: float) -> void:
	var objetivo: Node3D = tarea["objetivo"]
	if not is_instance_valid(objetivo) or Vector2(jugador.velocity.x, jugador.velocity.z).length() > 0.5 or _lejos_de_la_tarea(objetivo):
		talando = null
		hud.poner_construccion("")
		mostrar_mensaje("You stopped halfway", 1.2)
		return
	progreso_tala += delta
	espera_hachazo -= delta
	var hacia := objetivo.global_position - jugador.global_position
	jugador.mirando = atan2(-hacia.x, -hacia.z)
	if espera_hachazo <= 0.0:
		espera_hachazo = 0.6
		if tarea.has("gesto"):  # ordeñar, faenar, cavar...: su propio gesto y sonido, sin astillas
			tarea["gesto"].call()
			return
		jugador.tiempo_golpe = 0.3
		Construccion.astillas(self, jugador.global_position + Vector3(0, 0.9, 0) + hacia.normalized() * 0.7)
	var total: float = tarea["segundos"]
	var llenos := int(clampf(progreso_tala / total, 0.0, 1.0) * 20.0)
	hud.poner_construccion(String(tarea["titulo"]) + "\n[" + "|".repeat(llenos) + ".".repeat(20 - llenos) + "]  %d%%\nMove to stop" % int(100.0 * progreso_tala / total))
	if progreso_tala >= total:
		talando = null
		hud.poner_construccion("")
		tarea["al_acabar"].call()


## Tecla R junto a un vehículo: apagar el fuego, arreglar la chapa o, si le falta algo, abrir el capó.
func arreglar_coche(coche: Node3D) -> void:
	if coche.ardiendo and not coche.explotado:
		if coche.inapagable:
			mostrar_mensaje("Battery fire: water won't stop it. RUN!", 2.0, "peligro")
			return
		var agua: String = OBJETOS["a"]["nombre"]
		if mochila.cantidad(agua) < 1:
			mostrar_mensaje("You need 1 Water to put it out", 2.0)
			return
		empezar_tarea(coche, "PUTTING THE FIRE OUT", 2.0, func():
			if mochila.quitar(agua, 1) > 0:
				coche.apagar())
		return
	if coche.explotado:
		mostrar_mensaje("There's nothing left to fix", 1.5)
		return
	var kit: String = OBJETOS[DatosVehiculos.chapa_de(coche.modelo).pide]["nombre"]
	var faltan := false
	for parte in coche.partes:
		faltan = faltan or coche.le_falta(parte)
	if coche.necesita_chapa() and mochila.cantidad(kit) > 0 and not faltan:
		var que: String = coche.Averias.que_arreglar(coche)
		empezar_tarea(coche, {"Plug the fuel leak": "PLUGGING THE FUEL LEAK", "Fix the brakes": "FIXING THE BRAKES"}.get(que, "REPAIRING THE BODYWORK"), DatosVehiculos.chapa_de(coche.modelo).segundos, func():
			if mochila.quitar(kit, 1) > 0:
				coche.arreglar_chapa()
				mostrar_mensaje("Bodywork fixed" if que == "Fix bodywork" else "Fixed. Glory to the mechanic", 2.0))
	elif not coche.partes.is_empty():
		abrir_capo(coche)
	elif coche.necesita_chapa():
		mostrar_mensaje("You need a " + kit.to_lower(), 1.5)
	else:
		mostrar_mensaje("This one is fine", 1.2)


## Un coche aparcado se ha ido: sus casillas vuelven a ser de paso.
func liberar_celdas(celdas: Array) -> void:
	for casilla in celdas:
		if rejilla.is_in_boundsv(casilla) and not _es_pared(casilla.x, casilla.y):
			rejilla.set_point_solid(casilla, false)
			rejilla_romper.set_point_solid(casilla, false)


## Vehículo nuevo: modelo y estado según la casilla (siempre el mismo en el mismo mapa).
## modelo: "" = al azar (en el barrio, solo los que entran en la calle).
func crear_coche(pos: Vector3, giro: float, casilla: Vector2i, abandonado: bool, nombre := "", modelo := "", estado := {}) -> Node3D:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla_mapa * 7919 + casilla.x * 131 + casilla.y * 17
	var cual := modelo
	if cual == "":
		cual = DatosVehiculos.al_azar(rnd)
		while nombre.begins_with("calle_") and cual in GRANDES:
			cual = DatosVehiculos.al_azar(rnd)
	var coche := _vehiculo_vacio(cual, rnd.randi(), pos, giro, nombre)
	add_child(coche)
	coche.empezar_en_la_calle(DatosVehiculos.estado_al_azar(cual, rnd) if estado.is_empty() else estado)
	coche.reset_physics_interpolation()
	Red.vehiculo_creado(coche)
	return coche


func _vehiculo_vacio(modelo: String, semilla: int, pos: Vector3, giro: float, nombre: String) -> Node3D:
	var coche := CharacterBody3D.new()
	coche.set_script(load("res://scripts/3d/vehiculo_3d.gd"))
	coche.modelo = modelo
	coche.semilla = semilla
	coche.mundo = self
	if nombre != "":
		coche.name = nombre
	coche.position = pos
	coche.rotation.y = giro
	return coche


## Un vehículo de una partida guardada o de la partida del anfitrión.
func crear_vehiculo_guardado(nombre: String, estado: Dictionary) -> Node3D:
	if not DatosVehiculos.existe(String(estado.get("m", ""))):
		return null
	var coche := _vehiculo_vacio(estado["m"], estado["s"], estado["p"], estado["g"], nombre)
	add_child(coche)
	coche.aplicar_estado(estado, true)
	coche.reset_physics_interpolation()
	Red.vehiculo_creado(coche)
	return coche


func vehiculo_llamado(nombre: String) -> Node3D:
	if nombre == "" or not nombre.is_valid_filename():
		return null
	var v := get_node_or_null(NodePath(nombre)) as Node3D
	return v if v and v.is_in_group("vehiculos") else null


## Hacia dónde mira un jugador (el de aquí o uno de la partida en línea): apunta la torreta.
func mirada_de(peer: int) -> float:
	if peer == Red.mi_id() or not Red.remotos.has(peer) or not is_instance_valid(Red.remotos[peer]):
		return jugador.mirando
	return Red.remotos[peer]._mirando


## Golpe estando dentro de un vehículo (choque, vuelco, zarpazo por la ventana, explosión).
func herir_en_vehiculo(dano: float) -> void:
	if supervivencia.esta_muerto or dano <= 0.0:
		return
	supervivencia.sumar("salud", -dano * Personajes.rasgo("dano"))
	hud.destello_dano()
	camara_arriba.sacudir(clampf(0.25 + dano / 40.0, 0.3, 0.7))
	Mando.vibrar(0.5, 0.8, 0.3)
	if supervivencia.salud <= 0.0 and not supervivencia.esta_muerto:
		supervivencia.esta_muerto = true
		supervivencia.muerto.emit()


func abrir_maletero(v: Node3D) -> void:
	_guardar_celular()
	v.preparar_maletero()
	var ventana := CanvasLayer.new()
	ventana.set_script(load("res://scripts/ventana_maletero.gd"))
	ventana.vehiculo = v  # (el título de la ventana depende de qué se abre)
	add_child(ventana)
	ventana.abrir(self, v)


func abrir_capo(v: Node3D) -> void:
	_guardar_celular()
	var ventana := CanvasLayer.new()
	ventana.set_script(load("res://scripts/ventana_capo.gd"))
	add_child(ventana)
	ventana.abrir(self, v)


## Una bici abandonada (como los coches): tipo, color, desgaste y batería salen de su nombre y de la
## semilla del mapa, así cada partida tiene las suyas pero siempre las mismas en el mismo sitio.
## Las eléctricas tienen entre un tercio y algo más de batería (nunca descargadas); las clásicas, ninguna.
## Con "tipo" se elige cuál ("ebike" o "clasica") en vez de sortearla.
func crear_bici(pos: Vector3, giro: float, clave: String, tipo := "") -> Node3D:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = hash(clave) ^ (semilla_mapa * 7919)
	var b := CharacterBody3D.new()
	b.set_script(load("res://scripts/3d/bici_3d.gd"))
	b.name = clave
	var sorteada := "ebike" if rnd.randf() < 0.45 else "clasica"
	b.tipo = tipo if tipo != "" else sorteada
	b.color_cuadro = b.color_al_azar(rnd)
	b.desgaste = rnd.randf_range(0.5, 1.0)
	b.bateria = rnd.randf_range(34.0, 62.0) if b.tipo == "ebike" else 0.0
	b.fase_pedal = rnd.randf_range(0.0, TAU)
	b.position = pos
	b.rotation.y = giro
	add_child(b)
	if Red.activa():
		Red.extra.bicis.nacida.call_deferred(b)
	return b


## Bicis abandonadas en el barrio: apoyadas contra paredes y vallas (por fuera) o tiradas en el suelo.
func _poner_bicis_barrio(ancho: int, alto: int) -> void:
	var puestas: Array[Vector2] = []
	var libre := func(c: String) -> bool: return c in [" ", ",", "_"]
	for y in alto:
		for x in ancho:
			if not libre.call(_letra(x, y)):
				continue
			var rnd := RandomNumberGenerator.new()
			rnd.seed = semilla_mapa * 31 + x * 977 + y * 131
			var tirada := rnd.randf()
			if tirada > 0.035:
				continue
			var cerca := false
			for p in puestas:
				if p.distance_to(Vector2(x, y)) < 9.0:
					cerca = true
			if cerca:
				continue
			# ¿Hay una pared o valla al lado, y sigue a lo largo del largo de la bici?
			var hecho := false
			for dir in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]:
				if hecho:
					break
				var w := _letra(x + dir.x, y + dir.y)
				if not w in ["#", "F"]:
					continue
				var t := Vector2i(-dir.y, dir.x)  # a lo largo de la pared
				if not (_letra(x + t.x + dir.x, y + t.y + dir.y) in ["#", "F"] and _letra(x - t.x + dir.x, y - t.y + dir.y) in ["#", "F"]):
					continue
				if not (libre.call(_letra(x + t.x, y + t.y)) and libre.call(_letra(x - t.x, y - t.y))):
					continue
				var medio := GROSOR_PARED / 2.0 if w == "#" else 0.06
				var centro_pared := Vector3(x + dir.x + 0.5, 0, y + dir.y + 0.5)
				var hacia := Vector3(dir.x, 0, dir.y)
				var pos := centro_pared - hacia * (medio + 0.3) + Vector3(t.x, 0, t.y) * rnd.randf_range(-0.25, 0.25)
				var sentido := 1.0 if rnd.randf() < 0.5 else -1.0
				var giro := atan2(-t.x * sentido, -t.y * sentido)
				var b := crear_bici(pos, giro, "bici_%d_%d" % [x, y])
				var izquierda := Vector3(-cos(giro), 0, sin(giro))
				b.apoyar(0.3 * signf(izquierda.dot(hacia)))
				hecho = true
			if not hecho and tirada < 0.006 and _junto_a_casa(x, y):
				# tirada en el suelo, en medio del camino o del jardín
				var b := crear_bici(Vector3(x + 0.5, 0, y + 0.5), rnd.randf_range(0.0, TAU), "bici_%d_%d" % [x, y])
				b.tirar_quieta(1.0 if rnd.randf() < 0.5 else -1.0)
				hecho = true
			if hecho:
				puestas.append(Vector2(x, y))


## Donde alguien dejaría una bici tirada: a dos pasos de una pared, una valla o la vereda.
func _junto_a_casa(x: int, y: int) -> bool:
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if _letra(x + dx, y + dy) in ["#", "F", "_", "D"]:
				return true
	return false


func desmontar_mueble(nodo: Node3D) -> void:
	var datos: Dictionary = MUEBLES_DESMONTAR[nodo.get_meta("letra")]
	Construccion.astillas(self, nodo.global_position + Vector3(0, 0.6, 0))
	quitar_mueble(nodo)
	Red.extra.hogar.desmontar(nodo.get_meta("casilla"), _dar_desmontado.bind(datos))


func _dar_desmontado(datos: Dictionary) -> void:
	var partes := []
	for tipo in datos["da"]:
		var cuantos: int = datos["da"][tipo]
		var metidos: int = mochila.anadir(tipo, cuantos)
		if metidos < cuantos:
			soltar_en_suelo(tipo, cuantos - metidos)
		partes.append("+%d %s" % [cuantos, String(OBJETOS[tipo]["nombre"])])
	mostrar_mensaje("You dismantled: %s  (%s)" % [String(datos["nombre"]), ", ".join(partes)], 2.5)


func _crear_objeto(tipo: String, pos: Vector3, cantidad := 1) -> void:
	var objeto := Node3D.new()
	objeto.set_script(load("res://scripts/3d/objeto_3d.gd"))
	objeto.configurar(tipo, OBJETOS[tipo], pos, cantidad)
	add_child(objeto)
	Red.extra.base.objeto_nace(tipo, objeto.global_position, cantidad)


func _crear_ambiente() -> void:
	entorno = Environment.new()
	entorno.background_mode = Environment.BG_COLOR
	entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# Colores "de cine" (AgX): las luces fuertes no se queman a blanco y los tonos quedan naturales
	entorno.tonemap_mode = Environment.TONE_MAPPER_AGX
	entorno.tonemap_exposure = 1.15
	entorno.ssao_enabled = Ajustes.calidad_alta  # sombras suaves en las esquinas
	entorno.ssao_intensity = 2.5
	# Luz rebotada: una pared iluminada tiñe un poco lo que tiene al lado
	entorno.ssil_enabled = Ajustes.calidad_alta
	entorno.ssil_intensity = 0.8
	entorno.glow_enabled = true  # brillo alrededor de las luces
	entorno.glow_intensity = 0.6
	entorno.fog_enabled = true
	# Niebla con volumen: se ven los conos de las farolas y las lámparas en la bruma
	entorno.volumetric_fog_enabled = Ajustes.calidad_alta
	entorno.volumetric_fog_density = 0.0
	entorno.volumetric_fog_gi_inject = 0.0
	EstiloLuces.entorno(entorno)  # largo, brillo y forma de la niebla según "luces nuevas"
	if Ajustes.luces_nuevas and Ajustes.calidad_alta:
		bruma_parches = Bruma3D.new()
		add_child(bruma_parches)
	# Un poco más de contraste y un pelín menos de saturación: aspecto más apagado y real
	entorno.adjustment_enabled = true
	entorno.adjustment_contrast = 1.06
	entorno.adjustment_saturation = 0.92
	# Bordes suaves (antialiasing)
	get_viewport().msaa_3d = Viewport.MSAA_4X if Ajustes.calidad_alta else Viewport.MSAA_2X  # (lo cambia aplicar_rendimiento)
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if not Ajustes.calidad_alta else Viewport.SCREEN_SPACE_AA_DISABLED
	var mundo := WorldEnvironment.new()
	mundo.environment = entorno
	# Desenfoque de lo que está lejos (profundidad)
	var atributos := CameraAttributesPractical.new()
	atributos.dof_blur_far_enabled = Ajustes.calidad_alta
	atributos.dof_blur_far_distance = 19.0
	atributos.dof_blur_far_transition = 8.0
	atributos.dof_blur_amount = 0.08
	mundo.camera_attributes = atributos
	atributos_camara = atributos
	add_child(mundo)

	sol = DirectionalLight3D.new()
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 40.0
	add_child(sol)
	luna = DirectionalLight3D.new()
	luna.light_color = LUNA
	luna.shadow_enabled = true
	luna.directional_shadow_max_distance = 30.0
	EstiloLuces.luna(luna)
	luna.rotation_degrees = Vector3(-55, 30, 0)
	add_child(luna)
	_crear_nubes()
	_crear_luciernagas()
	aire = load("res://scripts/3d/aire.gd").new()
	aire.configurar(self)
	add_child(aire)
	tratamiento = load("res://scripts/3d/tratamiento.gd").new()
	tratamiento.mundo = self
	add_child(tratamiento)
	add_child(preload("res://scripts/3d/calidad_sola.gd").new())
	add_child(preload("res://scripts/3d/descanso_lejano.gd").new())
	add_child(preload("res://scripts/3d/resolucion_justa.gd").new())
	add_child(preload("res://scripts/3d/chicas_lejos.gd").new())
	aplicar_rendimiento()


## Pone o quita las mejoras de rendimiento (ver Ajustes.ahorro). Se llama al empezar y desde F2.
func aplicar_rendimiento() -> void:
	var vp := get_viewport()
	if Ajustes.calidad_alta:
		vp.msaa_3d = Viewport.MSAA_2X if Ajustes.con_ahorro("msaa_2x") else Viewport.MSAA_4X
		entorno.ssil_enabled = not Ajustes.con_ahorro("sin_ssil")
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	else:
		entorno.ssil_enabled = false
		entorno.ssao_enabled = false
		vp.msaa_3d = Viewport.MSAA_DISABLED if Ajustes.con_flojo("flojo_brillos") else Viewport.MSAA_2X
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	entorno.volumetric_fog_enabled = Ajustes.calidad_alta
	entorno.glow_enabled = not Ajustes.con_flojo("flojo_brillos")
	if nubes:
		nubes.visible = not Ajustes.con_flojo("flojo_brillos")
	if mundo_grande:
		mundo_grande.revisar_radio()
	vp.use_occlusion_culling = Ajustes.con_ahorro("oclusion")
	# R-06: tope de sombras de luces (farolas, lámparas, faros...). Godot reparte las sombras en un
	# "álbum" con huecos; dando las más grandes primero. De fábrica había 4+4 huecos grandes y 16+64
	# pequeños (88 sombras a la vez). Con el tope, solo los 8 grandes: las 8 luces que más se ven
	# siguen con la misma sombra que antes; las lejanas y pequeñas, luz sin sombra (casi no se notaba).
	# R-06: la niebla con volumen se calcula en una rejilla de "cubitos" delante de la cámara. Con
	# 48 × 48 × 48 en vez de 64 × 64 × 64 (lo de fábrica) cuesta bastante menos y, como es una bruma
	# suave, casi no se nota. Ahorra ~0,4 ms por fotograma en la horda.
	var niebla := 48 if Ajustes.con_ahorro("niebla_48") else 64
	RenderingServer.environment_set_volumetric_fog_volume_size(niebla, niebla)
	# R-06: sombras de las esquinas (SSAO) en calidad "baja" en vez de "media" (lo de fábrica)
	var ssao_bajo: bool = Ajustes.con_ahorro("ssao_bajo")
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW if ssao_bajo else RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50, 300)
	# 21/12/2026: desenfoque de lo lejano (DOF) en calidad baja. Es un desenfoque muy suave
	# (dof_blur_amount 0,08): con menos muestras se ve igual y cuesta bastante menos.
	var dof_bajo: bool = Ajustes.con_ahorro("dof_bajo")
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_LOW if dof_bajo else RenderingServer.DOF_BLUR_QUALITY_MEDIUM, true)
	var tope: bool = Ajustes.con_ahorro("tope_sombras")
	vp.positional_shadow_atlas_quad_2 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_DISABLED if tope else Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16
	vp.positional_shadow_atlas_quad_3 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_DISABLED if tope else Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_64
	# Muebles bajo techo (capa 3): ni el sol ni la luna les llegan, así que no se calculan en su sombra.
	# Las lámparas y la linterna sí les sacan sombra. Quién está bajo techo lo dice edificio.gd (al_aire).
	var quien := 0xFFFFF & ~(1 << 2) if Ajustes.con_ahorro("sombra_muebles") else 0xFFFFF
	sol.shadow_caster_mask = quien
	luna.shadow_caster_mask = quien
	var corto: bool = Ajustes.con_ahorro("sol_corto")
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if corto else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sol.directional_shadow_max_distance = 30.0 if corto else 40.0
	luna.directional_shadow_max_distance = 22.0 if corto else 30.0
	# Calidad muy baja: 4 lámparas con sombra (no 8), y la del sol y la luna de un solo trozo y corta
	var flojo: bool = Ajustes.con_flojo("flojo_sombras")
	vp.positional_shadow_atlas_quad_1 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_DISABLED if flojo else Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4
	if flojo:
		sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sol.directional_shadow_max_distance = 20.0
		luna.directional_shadow_max_distance = 16.0
	Ajustes.aplicar_filtro_sombras()
	Ajustes.ajustar_3d()
	_poner_dof()
	luna.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if Ajustes.con_ahorro("luna_2") else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	if flojo:
		luna.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	for luz in get_tree().get_nodes_in_group("luces_cercanas"):
		luz.distance_fade_enabled = Ajustes.con_ahorro("luces_lejos")
	if camara and not Ajustes.con_ahorro("plano_lejano"):
		camara.far = 4000.0


## Desenfoque de lo lejano: solo en la vista de arriba, y ninguno con el ahorro "sin_dof"
func _poner_dof() -> void:
	atributos_camara.dof_blur_far_enabled = Ajustes.calidad_alta and not primera_persona and not Ajustes.con_ahorro("sin_dof")


## Sombras de nubes: una textura de ruido proyectada desde arriba que se mueve con el viento.
func _crear_nubes() -> void:
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.012
	ruido.fractal_octaves = 4
	var textura := NoiseTexture2D.new()
	textura.noise = ruido
	textura.width = 256
	textura.height = 256
	textura.seamless = true
	await textura.changed
	# La repetimos 2x2 para poder moverla sin que se note el salto
	var base := textura.get_image()
	var grande := Image.create(512, 512, false, Image.FORMAT_RGBA8)
	for y in 512:
		for x in 512:
			var v := base.get_pixel(x % 256, y % 256).r
			var sombra := clampf((v - 0.5) * 3.0, 0.0, 1.0)  # solo las zonas "densas" hacen sombra
			grande.set_pixel(x, y, Color(0, 0, 0, sombra))
	nubes = Decal.new()
	nubes.texture_albedo = ImageTexture.create_from_image(grande)
	nubes.size = Vector3(TAM_NUBES, 30, TAM_NUBES)
	nubes.position = centro_mapa + Vector3(0, 10, 0)
	nubes.albedo_mix = 1.0
	nubes.modulate = Color(1, 1, 1, 0.35)
	nubes.visible = not Ajustes.con_flojo("flojo_brillos")
	nubes.cull_mask = 1 | (1 << 2) | (1 << 5)  # (capa 3: muebles bajo techo) el muñeco (capa 2) no se oscurece raro
	add_child(nubes)


## Luciérnagas: puntitos de luz que flotan por el exterior de noche.
func _crear_luciernagas() -> void:
	luciernagas = CPUParticles3D.new()
	luciernagas.amount = 90
	luciernagas.lifetime = 7.0
	luciernagas.preprocess = 7.0
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(0.85, 1.0, 0.45)
	# Un puntito redondo con el borde difuminado (sin textura, de cerca eran cuadrados)
	var punto := GradientTexture2D.new()
	punto.width = 32
	punto.height = 32
	punto.fill = GradientTexture2D.FILL_RADIAL
	punto.fill_from = Vector2(0.5, 0.5)
	punto.fill_to = Vector2(1.0, 0.5)
	punto.gradient = Gradient.new()
	punto.gradient.set_color(0, Color(1, 1, 1, 1))
	punto.gradient.set_color(1, Color(1, 1, 1, 0))
	punto.gradient.add_point(0.35, Color(1, 1, 1, 0.9))
	m.albedo_texture = punto
	m.emission_enabled = true
	m.emission = Color(0.8, 1.0, 0.4)
	m.emission_energy_multiplier = 4.0
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	quad.material = m
	luciernagas.mesh = quad
	luciernagas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	luciernagas.amount = 160
	luciernagas.emission_box_extents = Vector3(centro_mapa.x, 0.6, centro_mapa.z)
	luciernagas.position = centro_mapa + Vector3(0, 1.0, 0)
	luciernagas.direction = Vector3(1, 0.3, 0)
	luciernagas.spread = 180.0
	luciernagas.gravity = Vector3.ZERO
	luciernagas.initial_velocity_min = 0.1
	luciernagas.initial_velocity_max = 0.4
	luciernagas.angular_velocity_min = -40
	luciernagas.angular_velocity_max = 40
	var rampa := Gradient.new()
	rampa.set_color(0, Color(1, 1, 1, 0))
	rampa.add_point(0.2, Color(1, 1, 1, 1))
	rampa.add_point(0.5, Color(1, 1, 1, 0.2))
	rampa.add_point(0.7, Color(1, 1, 1, 1))
	rampa.set_color(rampa.get_point_count() - 1, Color(1, 1, 1, 0))
	luciernagas.color_ramp = rampa
	luciernagas.emitting = false
	add_child(luciernagas)


# ---------------------------------------------------------------- techos y clima

## Un tejado por casa: junta las habitaciones que se tocan (por puertas) y cubre también sus paredes.
func _crear_techos() -> void:
	var tejado: StandardMaterial3D = Atrezo.mat("tejado", Color.WHITE, 1.0).duplicate()
	tejado.cull_mode = BaseMaterial3D.CULL_DISABLED
	var techo_yeso := Atrezo.color(Color(0.8, 0.78, 0.72), 0.95).duplicate() as StandardMaterial3D
	techo_yeso.cull_mode = BaseMaterial3D.CULL_DISABLED
	var vistas := {}
	var numero := 0
	for y in MAPA.size():
		for x in String(MAPA[y]).length():
			var inicio := Vector2i(x, y)
			if vistas.has(inicio) or not _letra(x, y) in INTERIOR:
				continue
			# Todas las casillas de dentro conectadas con esta
			var interior := {}
			var pendientes := [inicio]
			vistas[inicio] = true
			while not pendientes.is_empty():
				var c: Vector2i = pendientes.pop_back()
				interior[c] = true
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var v: Vector2i = c + d
					if not vistas.has(v) and _letra(v.x, v.y) in INTERIOR:
						vistas[v] = true
						pendientes.append(v)
			if interior.size() < 6:
				continue  # un objeto suelto en la calle, no una casa
			# Y las paredes, puertas y ventanas que las rodean (también en diagonal, por las esquinas)
			var cubre := interior.duplicate()
			for c in interior:
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						var v: Vector2i = c + Vector2i(dx, dy)
						if _letra(v.x, v.y) in "#DO":
							cubre[v] = true
			var techo := Node3D.new()
			techo.set_script(load("res://scripts/3d/techo_3d.gd"))
			techo.configurar(cubre, interior, tejado, techo_yeso, numero * 101 + semilla_mapa)
			add_child(techo)
			numero += 1


## La radio va en la habitación más cercana a donde empiezas, pegada a una pared.
func _colocar_radio() -> void:
	var mejor := Vector2i(-1, -1)
	var mejor_d := INF
	var junto := Vector2i.ZERO
	for y in MAPA.size():
		for x in String(MAPA[y]).length():
			if _letra(x, y) != ".":
				continue
			var c := Vector2i(x, y)
			if desmontables.has(c) or rejilla.is_point_solid(c):
				continue
			var cerca_puerta := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if _letra(x + d.x, y + d.y) == "D":
					cerca_puerta = true
			if cerca_puerta:
				continue
			for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1)]:
				if _letra(x + d.x, y + d.y) == "#":
					var dist := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(refugio.x, refugio.z))
					if dist < mejor_d:
						mejor_d = dist
						mejor = c
						junto = d
					break
	if mejor.x < 0:
		return
	radio = Node3D.new()
	radio.set_script(load("res://scripts/3d/radio_3d.gd"))
	radio.position = Vector3(mejor.x + 0.5 + junto.x * 0.25, 0, mejor.y + 0.5 + junto.y * 0.25)
	radio.rotation.y = atan2(-junto.x, -junto.y)  # mirando hacia la habitación
	add_child(radio)
	rejilla.set_point_solid(mejor, true)
	rejilla_romper.set_point_solid(mejor, true)


## Una luz por habitación (las habitaciones las separan paredes y puertas),
## con su interruptor en la pared, al lado de una puerta.
func _crear_luces() -> void:
	var vistas := {}
	var direcciones := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for y in MAPA.size():
		for x in String(MAPA[y]).length():
			var inicio := Vector2i(x, y)
			if vistas.has(inicio) or not _letra(x, y) in INTERIOR or _letra(x, y) == "D":
				continue
			var cuarto := {}
			var pendientes := [inicio]
			vistas[inicio] = true
			while not pendientes.is_empty():
				var c: Vector2i = pendientes.pop_back()
				cuarto[c] = true
				for d in direcciones:
					var v: Vector2i = c + d
					if not vistas.has(v) and _letra(v.x, v.y) in INTERIOR and _letra(v.x, v.y) != "D":
						vistas[v] = true
						pendientes.append(v)
			if cuarto.size() < 4:
				continue
			# La lámpara, en la casilla del cuarto más cercana al centro
			var centro := Vector2.ZERO
			var minimo := Vector2i(999, 999)
			var maximo := Vector2i(-999, -999)
			for c in cuarto:
				centro += Vector2(c) + Vector2(0.5, 0.5)
				minimo = Vector2i(mini(minimo.x, c.x), mini(minimo.y, c.y))
				maximo = Vector2i(maxi(maximo.x, c.x), maxi(maximo.y, c.y))
			centro /= cuarto.size()
			var mejor: Vector2i = cuarto.keys()[0]
			for c in cuarto:
				if (Vector2(c) + Vector2(0.5, 0.5)).distance_to(centro) < (Vector2(mejor) + Vector2(0.5, 0.5)).distance_to(centro):
					mejor = c
			var lampara := Vector3(mejor.x + 0.5, 0, mejor.y + 0.5)
			var tam := maximo - minimo + Vector2i.ONE
			var alcance := maxf(tam.x, tam.y) * 0.8 + 2.7  # (la bombilla cuelga de un techo de 3 m)
			# El interruptor: en la pared de al lado de una puerta del cuarto
			var sitio := _sitio_interruptor(cuarto)
			if sitio.is_empty():
				continue
			var luz := Node3D.new()
			luz.set_script(load("res://scripts/3d/luz_habitacion.gd"))
			luz.configurar(cuarto, inicio, sitio[0], sitio[1], lampara, alcance, Ajustes.calidad_alta)
			add_child(luz)
			for c in cuarto:
				luz_de_casilla[c] = luz


## Dónde va el interruptor de un cuarto: [posición, giro], o [] si no hay pared buena.
func _sitio_interruptor(cuarto: Dictionary) -> Array:
	var direcciones := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var g := GROSOR_PARED / 2.0 + 0.02
	# Mejor junto a una puerta: en la pared que hay al lado de la puerta, mirando al cuarto
	for c in cuarto:
		for n in direcciones:
			var puerta: Vector2i = c - n  # la puerta está detrás de esta casilla
			if _letra(puerta.x, puerta.y) != "D":
				continue
			for lado in [Vector2i(n.y, n.x), Vector2i(-n.y, -n.x)]:
				var pared: Vector2i = puerta + lado
				if _letra(pared.x, pared.y) == "#" and cuarto.has(c + lado):
					var pos := Vector3(pared.x + 0.5, 1.15, pared.y + 0.5) + Vector3(n.x, 0, n.y) * g - Vector3(lado.x, 0, lado.y) * 0.28
					return [pos, atan2(n.x, n.y)]
	# Si no, en cualquier pared del cuarto
	for c in cuarto:
		for m in direcciones:
			var pared: Vector2i = c + m
			if _letra(pared.x, pared.y) == "#":
				var pos := Vector3(pared.x + 0.5, 1.15, pared.y + 0.5) - Vector3(m.x, 0, m.y) * g
				return [pos, atan2(-m.x, -m.y)]
	return []


## Desde arriba se esconde el tejado de la casa en la que estás y el de la que te tapa.
func _actualizar_techos() -> void:
	var j := Vector2i(floori(jugador.global_position.x), floori(jugador.global_position.z))
	for techo in get_tree().get_nodes_in_group("techos"):
		var esconder := false
		if not primera_persona:
			for dz in range(0, 5):
				for dx in range(-2, 3):
					if techo.cubre(j + Vector2i(dx, dz)):
						esconder = true
		techo.poner_visto(not esconder, camara_arriba.nueva and camara_arriba.con_fundido)


## Lluvia: gotas que caen alrededor del jugador y se paran en tejados y suelo.
func _crear_lluvia() -> void:
	lluvia = GPUParticles3D.new()
	lluvia.amount = 7000 if Ajustes.calidad_alta else 2600  # (espesa: con las luces se nota mucho)
	lluvia.lifetime = 1.0
	lluvia.visibility_aabb = AABB(Vector3(-22, -16, -22), Vector3(44, 20, 44))
	lluvia.local_coords = false
	# Las gotas las mueve un pequeño programa (sombreador) que las borra al llegar al suelo
	# o si están encima de un tejado: así nunca llueve dentro de casa.
	var sombreador := Shader.new()
	sombreador.code = """
shader_type particles;
""" + Cobijos.CODIGO + """
uniform vec3 caja = vec3(18.0, 0.5, 18.0);
uniform vec3 viento = vec3(1.2, 0.0, 0.6);  // lo que tuerce las gotas (lo pone el mundo según el clima)

float azar(uint n) {
	n = (n << 13u) ^ n;
	n = n * (n * n * 15731u + 789221u) + 1376312589u;
	return float(n & 0x7fffffffu) / float(0x7fffffff);
}

void start() {
	if (RESTART_POSITION) {
		uint s = INDEX * 7919u + NUMBER * 104729u + RANDOM_SEED;
		vec3 desvio = (vec3(azar(s), azar(s + 1u), azar(s + 2u)) * 2.0 - 1.0) * caja;
		TRANSFORM = mat4(1.0);
		TRANSFORM[3].xyz = EMISSION_TRANSFORM[3].xyz + desvio - viento * 0.7;  // (sale de donde sopla: cubre lo que se ve)
	}
	if (RESTART_VELOCITY) {
		uint s = INDEX * 31u + NUMBER * 7u + RANDOM_SEED;
		VELOCITY = vec3(viento.x, -16.0 - azar(s) * 4.0, viento.z);
	}
}

void process() {
	VELOCITY.y -= 9.8 * DELTA;
	// La gota se pone en la dirección en que cae (con viento, torcida)
	vec3 eje = normalize(VELOCITY);
	vec3 otro = normalize(cross(eje, vec3(1.0, 0.0, 0.0)));
	TRANSFORM[0].xyz = cross(eje, otro);
	TRANSFORM[1].xyz = eje;
	TRANSFORM[2].xyz = otro;
	vec3 p = TRANSFORM[3].xyz;
	// (se mira dónde va a estar la punta en el próximo fotograma: que no asome por el cielo raso)
	if (p.y < 0.0 || bajo_techo(p + vec3(0.0, VELOCITY.y * DELTA - 0.3, 0.0))) {
		ACTIVE = false;
	}
}
"""
	var proceso := ShaderMaterial.new()
	proceso.shader = sombreador
	proceso.set_shader_parameter("cobijos", Cobijos.de(self).textura)
	lluvia.process_material = proceso
	var gota := QuadMesh.new()
	gota.size = Vector2(0.02, 0.55)
	# La gota: una raya que mira a la cámara pero sigue la dirección en que cae (con viento, torcida).
	# Las que pasan muy cerca de la cámara se desvanecen (si no, se ven enormes).
	var sombreador_gota := Shader.new()
	sombreador_gota.code = """
shader_type spatial;
// Las gotas SUMAN luz (blend_add): en la oscuridad casi no se ven, y donde les da una luz
// (faro de la bici o del coche, farola, linterna, rayo) brillan mucho, sobre todo a contraluz.
render_mode blend_add, cull_disabled, shadows_disabled, depth_draw_never, ambient_light_disabled, specular_disabled;
uniform vec4 color : source_color = vec4(0.75, 0.8, 0.9, 0.35);
uniform float base = 0.15;  // lo que se ven sin luces (el mundo lo sube de día)
uniform float con_luces = 1.0;  // cuánto las encienden las luces (0 = como antes)
varying float cerca;
varying float lejos;  // de lejos las luces la encienden menos (allí el desenfoque la haría un manchón)
void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	vec3 eje = normalize(MODEL_MATRIX[1].xyz);
	vec3 a_cam = normalize(CAMERA_POSITION_WORLD - centro);
	vec3 lado = cross(eje, a_cam);
	lado = length(lado) > 0.001 ? normalize(lado) : vec3(1.0, 0.0, 0.0);
	vec3 p = centro + lado * VERTEX.x + eje * VERTEX.y;
	cerca = smoothstep(1.2, 3.5, distance(CAMERA_POSITION_WORLD, p));
	lejos = 1.0 - 0.75 * smoothstep(13.0, 26.0, distance(CAMERA_POSITION_WORLD, p));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	ALBEDO = color.rgb;
	EMISSION = color.rgb * base;
	ALPHA = color.a * cerca * (1.0 - abs(UV.y - 0.5) * 1.4);
}
void light() {
	// El sol y la luna casi no (si no, de día todo blanco); las luces cercanas, mucho.
	float k = LIGHT_IS_DIRECTIONAL ? 0.02 : 6.0 * lejos;
	// A contraluz (la luz detrás de la gota, hacia la cámara) brilla más: el cono del faro se llena de rayas
	float contraluz = pow(max(dot(LIGHT, -VIEW), 0.0), 3.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * k * (0.5 + 2.5 * contraluz) * SPECULAR_AMOUNT * con_luces / PI;
	// Tope: pegada a la bombilla la gota se quemaba y el desenfoque la volvía un disco borroso
	DIFFUSE_LIGHT = min(DIFFUSE_LIGHT, vec3(1.6));
}
"""
	var agua := ShaderMaterial.new()
	agua.shader = sombreador_gota
	gota.material = agua
	mat_lluvia = agua
	lluvia.draw_pass_1 = gota
	lluvia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lluvia.emitting = false
	add_child(lluvia)


## PISO DE LUZ (pedido por Pablo, 19/12): por oscura que sea la noche, la tormenta, la niebla o el búnker,
## SIEMPRE se ve algo: poco y con esfuerzo, pero se ve. El ambiente y la niebla nunca bajan de un mínimo
## (un gris azulado de luna). El brillo de Options (Ajustes.brillo, que se calibra al empezar)
## sube o baja ese mínimo y la exposición de todo.
const PISO_AMBIENTE := 0.2  # luminancia mínima de la luz ambiente (con brillo 100 %)
const PISO_NIEBLA := 0.03  # y del color de la niebla y del fondo (lo lejano se lee como silueta)
const COLOR_PISO := Color(0.5, 0.56, 0.72)  # gris azulado de luna


## VISIÓN MÍNIMA (pedido por Pablo, 19/12): donde la imagen queda NEGRA del todo (rincones sin ninguna luz,
## sombras profundas, lo lejano en la oscuridad), un retoque de pantalla aclara SOLO lo casi negro: lo
## estira un poco (aparecen las formas) y le da un velo azulado muy leve. Lo que ya se ve no cambia.
## Va pegado a la cámara (un cuadro que tapa la pantalla) y sube o baja con el brillo de Options.
var mat_vision_minima: ShaderMaterial


func _crear_vision_minima() -> void:
	var sombreador := Shader.new()
	sombreador.code = """
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D pantalla : hint_screen_texture, filter_linear;
uniform float piso = 0.004;     // lo mínimo que se ve lo más negro (luz lineal, antes del tono final)
uniform float umbral = 0.02;    // por debajo de esto se considera "casi negro"
uniform float ganancia = 3.0;   // cuánto se estiran las sombras más negras
uniform vec3 tinte : source_color = vec3(0.55, 0.62, 0.8);
void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}
void fragment() {
	vec3 c = texture(pantalla, SCREEN_UV).rgb;
	float lum = dot(c, vec3(0.2126, 0.7152, 0.0722));
	float negro = 1.0 - smoothstep(0.0, umbral, lum);  // 1 en lo negro, 0 en lo que ya se ve
	ALBEDO = c * mix(1.0, ganancia, negro) + tinte * piso * negro;
}
"""
	mat_vision_minima = ShaderMaterial.new()
	mat_vision_minima.shader = sombreador
	mat_vision_minima.render_priority = -100  # (antes que la lluvia y el resto de lo transparente)
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2(2, 2)
	var mi := MeshInstance3D.new()
	mi.mesh = cuadro
	mi.material_override = mat_vision_minima
	mi.extra_cull_margin = 16384.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 0xFFFFF
	camara.add_child(mi)


func _piso_de_luz() -> void:
	if mat_vision_minima:
		mat_vision_minima.set_shader_parameter("piso", 0.004 * Ajustes.brillo * Ajustes.brillo)
		mat_vision_minima.set_shader_parameter("ganancia", 3.0 * Ajustes.brillo)
	var b: float = Ajustes.brillo
	entorno.tonemap_exposure = 1.15 * b
	var piso := PISO_AMBIENTE * b
	var ambiente := entorno.ambient_light_color.get_luminance() * entorno.ambient_light_energy
	if ambiente < piso:
		entorno.ambient_light_color = entorno.ambient_light_color.lerp(COLOR_PISO, 0.6)
		entorno.ambient_light_energy = piso / maxf(entorno.ambient_light_color.get_luminance(), 0.05)
	var piso_niebla := PISO_NIEBLA * b
	for propiedad in ["fog_light_color", "background_color"]:
		var c: Color = entorno.get(propiedad)
		var lum := c.get_luminance()
		if lum < piso_niebla:
			entorno.set(propiedad, c.lerp(COLOR_PISO * (piso_niebla / COLOR_PISO.get_luminance()), 1.0 - lum / piso_niebla))


func _al_cambiar_clima(nombre: String) -> void:
	var textos := {
		"despejado": "The sky is clearing",
		"nublado": "It's clouding over",
		"niebla": "A fog is rising...",
		"niebla_densa": "A thick fog is rolling in. You can barely see your hands.",
		"llovizna": "It's drizzling",
		"lluvia": "It's starting to rain (the rain covers your noise)",
		"tormenta": "A storm is coming",
		"relampagos": "Lightning on the horizon...",
		"acida": "ACID RAIN! Take cover: it burns your skin and gives you radiation",
		"nevada": "It's starting to snow. Winter has been nationalised.",
		"ventisca": "A blizzard is coming. Find a stove, a coat or a bottle.",
	}
	mostrar_mensaje(textos.get(nombre, ""), 3.0)
	if nombre == "acida":
		hud.rotulo("ACID RAIN", "Find a roof, get in the car or go down to the bunker.", 3.0, false)


## Una frase distinta cada mañana, para que se note el paso del tiempo.
func _frase_del_dia() -> String:
	var frases := [
		"Another night survived. It will be deducted from your holidays.",
		"The green glow is a sunrise. There are two sunrises now. Production has doubled.",
		"Gunshots last night. The queue for bread is getting longer.",
		"Today's plan: board up the house. Yesterday's plan was the same. It was exceeded.",
		"There are fewer cans every day. Hunger has been abolished by a show of hands.",
		"The dead do not work either. They do not ask for a job. They ask for a coin.",
		"If someone sees you, let it be a comrade. If it bites you, it was a colleague.",
		"The fire at the plant is out. It is a different fire now.",
		"Nobody is in charge. This was always the goal.",
	]
	return frases[(reloj.dia - 2) % frases.size()]


func _al_cambiar_fase(fase: String) -> void:
	match fase:
		"Amanecer":
			hud.rotulo("Day %d since the plant did not explode" % reloj.dia, _frase_del_dia(), 3.5)
			# Guardado automático cada amanecer
			if guardar_partida() == "":
				mostrar_mensaje("Dawn... (game saved)", 3.0)
			else:
				mostrar_mensaje("Dawn...", 3.0)
		"Día": mostrar_mensaje("It's daytime", 2.5)
		"Atardecer": mostrar_mensaje("Night is falling...", 3.0)
		"Noche": _lanzar_horda()


# ---------------------------------------------------------------- cada fotograma

var _delta_dia := 0.0  # tiempo desde la última vez que se puso la luz del día
var _toco_dia := false
var _vista_dia := false

## La luz del día cambia muy despacio: con "calculo_fino" se pone en un fotograma sí y otro no (con
## relámpagos, al cambiar de vista o si el juego va lento, en todos). La linterna y la lluvia, siempre.
func _luz_del_dia(delta: float) -> void:
	_delta_dia += delta
	var descansa := delta < 0.025
	if Ajustes.con_ahorro("guiones_justos"):  # (29/12) por tiempo: también descansa con el juego lento
		descansa = _delta_dia < (0.2 if Ajustes.muy_baja else 0.05)
	if _toco_dia and Ajustes.con_ahorro("calculo_fino") and descansa and clima.destello <= 0.0 and _vista_dia == primera_persona:
		_toco_dia = Ajustes.con_ahorro("guiones_justos")
		_mover_foco()
		lluvia.global_position = jugador.global_position + Vector3(0, 12, 0)
		return
	_actualizar_dia_y_noche()
	_toco_dia = clima.destello <= 0.0
	_vista_dia = primera_persona
	_delta_dia = 0.0


var _usables: Array = []  # copia de "interactuables" que se está repasando
var _usables_i := 0
var _usables_cerca: Array = []

## Repasa un trozo de las cosas que se pueden usar y aparta las de cerca. Devuelve true al acabar la vuelta
## (unos 6 fotogramas). Las que están a más de 12 m no pueden ganar nunca (se usan a menos de 2).
func _repasar_usables(todo: bool) -> bool:
	if todo or _usables.is_empty():
		_usables = get_tree().get_nodes_in_group("interactuables")
		_usables_i = 0
		_usables_cerca.clear()
	var hasta := _usables.size() if todo else mini(_usables.size(), _usables_i + _usables.size() / 6 + 1)
	var j := jugador.global_position
	while _usables_i < hasta:
		var cosa: Variant = _usables[_usables_i]
		_usables_i += 1
		if is_instance_valid(cosa) and cosa.is_inside_tree():
			var p: Vector3 = cosa.global_position
			if absf(p.x - j.x) < 14.0 and absf(p.z - j.z) < 14.0:
				_usables_cerca.append(cosa)
	if _usables_i < _usables.size():
		return false
	_usables = []
	return true


func _process(delta: float) -> void:
	_luz_del_dia(delta)
	_actualizar_radiacion(delta)
	# Zoom (Z / X o el stick derecho). En primera persona no: ahí el stick derecho mira
	if not primera_persona and not rueda.abierta:
		if Input.is_action_pressed("acercar"):
			zoom = clampf(zoom - 0.9 * delta, ZOOM_MIN, ZOOM_MAX)
		if Input.is_action_pressed("alejar"):
			zoom = clampf(zoom + 0.9 * delta, ZOOM_MIN, ZOOM_MAX)
	_colocar_camara(delta)
	_seguir_transicion(delta)
	if efectos:
		efectos.aplicar_a_camara(camara, delta)
	espera_paredes -= delta
	if espera_paredes <= 0.0:
		espera_paredes = 0.05
		_bajar_paredes_que_tapan(0.05)

	if supervivencia.esta_muerto:
		if Input.is_action_just_pressed("reiniciar") and hud.pantalla_final_visible():
			get_tree().reload_current_scene()
		return

	# Hablando con alguien (PS-02): la ventana de conversación lleva las teclas
	if not get_tree().get_nodes_in_group("dialogo_abierto").is_empty():
		hud.borrar_aviso()
		return

	if Input.is_action_just_pressed("inventario") and coche_actual == null:
		if construccion.activo:
			construccion.salir()
		if ventana_inventario.abierta:
			ventana_inventario.alternar()
			jugador.puede_moverse = true
		else:
			abrir_inventario()
	if ventana_inventario.abierta:
		hud.borrar_aviso()
		return
	# Subiendo o bajando de un vehículo (animación): las teclas esperan
	if subir_bajar.ocupado and subir_bajar._frenando == null:
		hud.borrar_aviso()
		return

	if coche_actual:
		_en_coche(delta)
		return
	if bici_actual:
		_en_bici(delta)
		return
	# La primera vez que llegas a la fábrica, su viñeta de cómic
	if fabrica and not "fabrica" in vinetas_vistas and fabrica.en_el_patio(jugador.global_position):
		mostrar_vineta("fabrica")
	# (recorre muchos grupos: con mirar 4 veces por segundo alcanza)
	_espera_descubrir -= delta
	if _espera_descubrir <= 0.0:
		_espera_descubrir = 0.25
		_descubrir_lugares()
	# Con la rueda abierta se puede andar, pero los botones son de la rueda
	if rueda.abierta:
		hud.borrar_aviso()
		return

	if Input.is_action_just_pressed("vista"):
		cambiar_vista()
	if Input.is_action_just_pressed("movil"):
		movil.alternar()
	jugador.mira_celular = movil.abierto  # Guido saca el teléfono y lo mira (lo ven los demás)
	# La única linterna es la del celular (tecla L): todo lo que miraba "lleva_linterna" (sigilo, red, HUD) lee su luz
	lleva_linterna = bool(movil.get("luz_encendida")) and movil.funciona() and not supervivencia.esta_muerto
	jugador.alumbra_celular = lleva_linterna and _mano_libre_para_alumbrar() and coche_actual == null
	var teclas_al_celular: bool = movil.abierto and movil.has_method("red_recibir")  # 1-9 son del celular
	if ARMA_DE_PRUEBAS and Input.is_action_just_pressed("pistola") and not construccion.activo and not teclas_al_celular:
		siguiente_de_fuego()
	# R1 del mando: nada → pistola → pala → nada (al construir, R1 cambia de pieza; con el móvil, de mensaje)
	if Input.is_action_just_pressed("cambiar_arma") and not construccion.activo and not movil.abierto:
		cambiar_arma()
	if Input.is_action_just_pressed("linterna"):
		alternar_linterna()
	if Input.is_action_just_pressed("pala") and not teclas_al_celular:
		alternar_pala()
	if lleva_pala and mochila.cantidad("Diglater Shovel") < 1:
		lleva_pala = false  # la has tirado o la has dejado en un baúl
		jugador.lleva_pala = false
	var clic: bool = Time.get_ticks_msec() - _clic_disparo < 150
	_clic_disparo = -1000
	if arsenal and arsenal.en_mano != "" and coche_actual == null:
		if not construccion.activo and not movil.abierto:
			arsenal.usar(clic)
	elif ARMA_DE_PRUEBAS and (clic or Input.is_action_just_pressed("disparar")) and not construccion.activo and not movil.abierto:
		if lleva_pistola:
			disparar()
		elif not clic:
			alternar_pistola()  # la primera vez la saca
	if Input.is_action_just_pressed("fabricar") and not teclas_al_celular and not construccion.activo and _especial_a_pie():
		pass
	elif Input.is_action_just_pressed("fabricar") and not teclas_al_celular:  # (con el celular, la cruceta es suya)
		if construccion.activo:
			construccion.salir()
		abrir_inventario()
		ventana_inventario.elegir_receta(0)
		return

	if rueda.quiere_construir() and not teclas_al_celular:
		if construccion.activo:
			construccion.salir()
		else:
			construccion.entrar()
	if Input.is_action_just_pressed("construir_libre"):
		construccion.alternar_libre()
	if construccion.activo:
		hud.poner_aviso("", delta)
		construccion.actualizar(delta)
		if hud.get("pistas"):
			hud.pistas.poner(construccion.pistas_contexto())
		return

	if talando:
		_seguir_tarea(delta)
		hud.poner_aviso("", delta)
		if hud.get("pistas"):
			hud.pistas.poner([{"accion": "@mover", "texto": "Stop"}])
		return
	# Lo más cercano que se pueda usar con E. R-07: se busca 10 veces por segundo (y siempre al
	# pulsar E), no en cada fotograma: hay cientos de cosas que se pueden usar.
	_espera_cercana -= delta
	var buscar := _espera_cercana <= 0.0 or Input.is_action_just_pressed("interactuar") or not Ajustes.con_ahorro("menos_trabajo")
	var fino: bool = Ajustes.con_ahorro("calculo_fino")
	if buscar and fino:
		buscar = _repasar_usables(Input.is_action_just_pressed("interactuar"))
	if buscar:
		_espera_cercana = 0.0 if fino and not Ajustes.con_ahorro("guiones_justos") else 0.1  # (fino: la siguiente vuelta empieza ya, a trozos)
		cosa_cercana = null
		var mejor := DISTANCIA_USO
		var de_alto: float = 1.6 if MundoVivo.techos and jugador.global_position.y > 2.5 and MundoVivo.techos._arriba(jugador.global_position) else 2.4  # (en el techo no se toca lo de la habitación de abajo)
		for cosa in _usables_cerca if fino else get_tree().get_nodes_in_group("interactuables"):
			if fino and (not is_instance_valid(cosa) or not cosa.is_in_group("interactuables")):
				continue
			if cosa.is_queued_for_deletion() or absf(cosa.global_position.y - jugador.global_position.y) > de_alto:  # (a menos de un piso de altura)
				continue
			var d := Vector2(cosa.global_position.x - jugador.global_position.x, cosa.global_position.z - jugador.global_position.z).length()
			if d < 12.0 and cosa.has_method("distancia_a"):  # vehículos: hasta su borde
				d = cosa.distancia_a(jugador.global_position)
				if d < DISTANCIA_USO and cosa.texto_accion() == "":
					continue
			elif d < mejor + 1.0 and cosa.has_method("distancia_uso"):  # (la bici: hasta su borde)
				d = cosa.distancia_uso(jugador.global_position)
			if d < mejor:
				mejor = d
				cosa_cercana = cosa
		_arbol_campo = Vector3.INF
		if cosa_cercana == null and mundo_grande:
			_arbol_campo = mundo_grande.arbol_cerca(jugador.global_position, 1.5)
	elif cosa_cercana and (not is_instance_valid(cosa_cercana) or cosa_cercana.is_queued_for_deletion() or not cosa_cercana.is_in_group("interactuables")):
		cosa_cercana = null
		_espera_cercana = 0.0
	var aviso := ""
	var arbol_campo := _arbol_campo
	if hud.get("pistas"):  # HUD nuevo: pistas de teclas chiquitas (scripts/hud/pistas_teclas.gd)
		_espera_pistas -= delta
		if _espera_pistas <= 0.0 or cosa_cercana != _pistas_de or not Ajustes.con_ahorro("mirar_por_turnos"):
			_espera_pistas = 0.1
			_pistas_de = cosa_cercana
			_pistas_puestas = _pistas_a_pie(arbol_campo)
		_poner_pistas(_pistas_puestas, delta)
	else:
		if cosa_cercana:
			aviso = "E: " + cosa_cercana.texto_accion()
		elif arbol_campo != Vector3.INF:
			aviso = "E: chop tree (takes 5 s and makes noise · gives 5 wood)"
		elif jugador.valla_cerca:
			aviso = "Space: jump fence"
		hud.poner_aviso(aviso, delta)
	if Input.is_action_just_pressed("interactuar") and cosa_cercana:
		if cosa_cercana.has_method("texto_accion"):
			Registro.anotar("usar", {"accion": cosa_cercana.texto_accion()})
		cosa_cercana.usar(self)
	elif Input.is_action_just_pressed("interactuar") and arbol_campo != Vector3.INF:
		_talar_arbol_del_campo(arbol_campo)
	if Input.is_action_just_pressed("reparar") and cosa_cercana and cosa_cercana.is_in_group("vehiculos"):
		arreglar_coche(cosa_cercana)
	elif Input.is_action_just_pressed("reparar") and cosa_cercana and cosa_cercana.has_method("usar_segundo") and cosa_cercana.usar_segundo(self):
		pass  # (MS-20) llenar o vaciar la bañera, beber de la cisterna
	elif Input.is_action_just_pressed("reparar") and lleva_pistola and not movil.abierto:
		disparos.recargar()


# ---------------------------------------------------------------- pistas de teclas (HUD nuevo)
# Con el HUD nuevo, las teclas no se enseñan con frases largas: el mundo dice qué se puede hacer
# ahora mismo y hud.pistas (scripts/hud/pistas_teclas.gd) dibuja, chiquito, "[E] Open door".
# Con el HUD viejo (hud.get("pistas") == null) nada de esto se usa.

## Pone las pistas (y deja correr el tiempo de los mensajes del HUD, como hacía poner_aviso).
func _poner_pistas(lista: Array, delta: float) -> void:
	hud.poner_aviso("", delta)
	hud.pistas.poner(lista)


## Lo que se puede hacer con algo usable (puerta, mueble, coche...). Si la cosa tiene
## pistas_accion(), se usa eso; si no, se parte su texto_accion() en verbo y detalle.
func _pistas_de_cosa(cosa: Node) -> Array:
	if cosa.has_method("pistas_accion"):
		return cosa.pistas_accion()
	return [hud.pistas.desde_frase("interactuar", cosa.texto_accion())]


## A pie: lo que tienes cerca, y lo que llevas en la mano (solo las primeras veces).
var _espera_pistas := 0.0
var _pistas_de: Variant = null
var _pistas_puestas: Array = []

func _pistas_a_pie(arbol_campo: Vector3) -> Array:
	var lista: Array = []
	if cosa_cercana:
		lista.append_array(_pistas_de_cosa(cosa_cercana))
	elif arbol_campo != Vector3.INF:
		lista.append({"accion": "interactuar", "texto": "Chop tree", "detalle": "5 s · noisy · +5 wood"})
	if jugador.valla_cerca:
		lista.append({"accion": "rodar", "texto": "Jump fence"})
	if lleva_pistola:
		lista.append({"accion": "disparar", "texto": "Shoot", "aprender": "disparar"})
		if disparos.arma.balas == 0 and disparos.arma.repuesto(disparos.enteros()) > 0:
			lista.append({"accion": "reparar", "texto": "Reload"})
	elif lleva_pala:
		lista.append({"accion": "golpear", "texto": "Hit", "aprender": "pala"})
	if construccion.bajo_tierra():
		lista.append({"accion": "construir", "texto": "Dig & build", "aprender": "bunker"})
	lista.append({"accion": "rueda", "texto": "Action wheel", "detalle": "hold", "aprender": "rueda"})
	if _tiempo_pista_vista > 0.0:  # acabas de pulsar V
		_tiempo_pista_vista -= maxf(get_process_delta_time(), 0.1 if Ajustes.con_ahorro("mirar_por_turnos") else 0.0)
		if primera_persona:
			lista.append({"accion": "@raton", "texto": "Look", "aprender": "mirar"})
		lista.append({"accion": "vista", "texto": "Top view" if primera_persona else "First person", "aprender": "vista"})
	lista.append_array(modulos.pistas())
	return lista


## Tecla G a pie: desplegar el vehículo que llevas plegado o usar lo especial del que tienes al lado.
func _especial_a_pie() -> bool:
	if plegado and is_instance_valid(plegado):
		var delante := Vector3(-sin(jugador.mirando), 0, -cos(jugador.mirando))
		var donde := jugador.global_position + delante * 1.2
		if not _hay_sitio(donde):
			mostrar_mensaje("No room to unfold it here", 1.2)
			return true
		Especial.desplegar(plegado, donde, jugador.mirando)
		plegado = null
		return true
	if cosa_cercana and is_instance_valid(cosa_cercana) and cosa_cercana.is_in_group("vehiculos") and Especial.texto(cosa_cercana, false) != "":
		Especial.usar(cosa_cercana, false)
		return true
	return false


## Dentro de un vehículo: teclas, postura de tu personaje y avisos.
func _en_coche(delta: float) -> void:
	var c := coche_actual
	jugador.global_position = c.global_position
	_pegar_dibujo(c, true)
	if not c.conduzco:  # de acompañante, A y D miran a los lados
		mirada_coche = wrapf(mirada_coche - Input.get_axis("mover_izquierda", "mover_derecha") * delta * 2.0, -PI, PI)
	elif Time.get_ticks_msec() - _ultima_mirada_coche > 1200 and absf(c.velocidad) > 1.5:
		mirada_coche = lerp_angle(mirada_coche, 0.0, 1.0 - exp(-4.0 * delta))  # al volante, la vista vuelve al frente
		mirada_coche_v = lerpf(mirada_coche_v, 0.0, 1.0 - exp(-4.0 * delta))
	jugador.mirando = wrapf(c.rotation.y + mirada_coche, -PI, PI)
	jugador.visible = not primera_persona
	jugador.linterna.visible = false
	if jugador.visible:
		jugador.modelo.visible = true
		if _rig_sentado.is_empty():
			_rig_sentado = PoseSentado.piezas_de(jugador)
		PoseSentado.sentar(jugador.modelo, _rig_sentado, c, _visual(c, c.transform_camara()), mi_asiento, delta, mirada_coche)
	if hud.get("pistas"):
		_poner_pistas(_pistas_en_coche(), delta)
	else:
		hud.poner_aviso("E: get out   ·   W / S: accelerate and brake   ·   A / D: steer   ·   H: horn   ·   L: lights   ·   1-9: seat   ·   V: view", delta)
	if c.conduzco:
		c.poner_bocina(Input.is_action_pressed("ayuda"))
		if Input.is_action_just_pressed("linterna"):
			c.alternar_luces()
	if Input.is_action_just_pressed("fabricar") and Especial.texto(c, true) != "":
		Especial.usar(c, true)
	if Input.is_action_just_pressed("reparar") and c.ardiendo:
		mostrar_mensaje("Get out! It's going to blow up", 1.5, "peligro")
	if Input.is_action_just_pressed("vista"):
		cambiar_vista()
	_teclas_arma_en_coche()
	_espera_torreta -= delta
	if c.modelo == "blindado" and mi_asiento == 5 and not c.explotado and _espera_torreta <= 0.0 \
			and (Input.is_action_pressed("golpear") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		_disparar_torreta()
	if coche_actual and Input.is_action_just_pressed("interactuar"):
		subir_bajar.pedir_bajar(coche_actual)


func _disparar_torreta() -> void:
	_espera_torreta = 0.13
	var balas := int(coche_actual.extra.get("balas", Especial.BALAS_TORRETA))
	if balas <= 0:
		_espera_torreta = 1.0
		mostrar_mensaje("The turret is out of ammo", 1.2)
		return
	coche_actual.poner_extra("balas", balas - 1)
	disparos.torreta()


## Los números cambian de asiento (1 = el que conduce).
func cambiar_asiento(n: int) -> void:
	var c := coche_actual
	if c == null or n == mi_asiento or n < 1 or n > c.asientos():
		return
	if c.ocupantes.has(n):
		mostrar_mensaje("That seat is taken", 1.0)
		return
	if absf(c.velocidad) > 4.0 and c.conduzco:
		mostrar_mensaje("Slow down first", 1.0)
		return
	mi_asiento = n
	jugador.asiento = mi_asiento
	mirada_coche = 0.0
	c.sentarse(n)
	if n == 1 and c.volante == null:
		_guardar_arma_al_montar()
	mostrar_mensaje("Driver's seat" if n == 1 else "Seat %d" % n, 1.0)


## En el coche: bajarse siempre; lo demás, solo las primeras veces.
func _pistas_en_coche() -> Array:
	var c := coche_actual
	var bajar := {"accion": "interactuar", "texto": "Get out"}
	# La V de cambiar de cámara se ve SIEMPRE (pedido de Pablo, 26/12): si no, nadie sabe que existe
	var lista := [bajar, {"accion": "vista", "texto": "Change camera"}]
	if c.conduzco:
		var motivo: String = c.porque_no_arranca()
		if motivo != "":
			bajar["detalle"] = motivo
		elif c.datos.vuela:
			lista.append({"accion": "@heli_altura", "texto": "Up / down", "aprender": "volar"})
			lista.append({"accion": "@heli_giro", "texto": "Turn", "aprender": "volar"})
			lista.append({"accion": "@heli_inclinar", "texto": "Fly forward / sideways", "detalle": "or Num 8 4 5 6" if not Ajustes.usando_mando else "", "aprender": "volar"})
		else:
			lista.append({"accion": "@acelerar", "texto": "Drive", "aprender": "conducir"})
			lista.append({"accion": "@girar", "texto": "Steer", "aprender": "conducir"})
			if c.datos.caballito > 0.0 and Fisica.on("moto_nueva"):
				lista.append({"accion": "rodar", "texto": "Wheelie", "detalle": "while accelerating", "aprender": "caballito"})
			else:
				lista.append({"accion": "rodar", "texto": "Handbrake", "aprender": "conducir"})
		if c.datos.bocina > 0.0:
			lista.append({"accion": "ayuda", "texto": "Horn", "detalle": "attracts zombies", "aprender": "bocina_coche"})
		if c.datos.luz > 0.0:
			lista.append({"accion": "linterna", "texto": "Lights", "aprender": "luces_coche"})
		if modulo("propaganda") and modulo("propaganda").con_radio(c):
			lista.append({"accion": "rueda" if Ajustes.usando_mando else "radio_coche", "texto": "Radio" if Ajustes.usando_mando else "Radio: next station", "detalle": "attracts zombies", "aprender": "radio_coche"})
	if tira_desde_el_coche():
		if lleva_pistola and (arsenal.en_mano == "" or arsenal.de_fuego()):
			lista.append({"accion": "golpear" if Ajustes.usando_mando else "disparar", "texto": "Shoot", "aprender": "tirar_coche"})
		lista.append({"accion": "cambiar_arma", "texto": "Change weapon", "aprender": "arma_coche"})
	var especial := Especial.texto(c, true)
	if especial != "":
		lista.append({"accion": "fabricar", "texto": especial})
	if c.modelo == "blindado" and mi_asiento == 5:
		lista.append({"accion": "golpear", "texto": "Fire", "detalle": "%d rounds" % int(c.extra.get("balas", Especial.BALAS_TORRETA))})
	return lista


## En la bici: bajarse siempre; pedalear, solo las primeras veces.
func _pistas_en_bici(b: Node3D) -> Array:
	var bajar := {"accion": "interactuar", "texto": "Get off"}
	if b.tipo == "ebike" and b.bateria <= 0.0:
		bajar["detalle"] = "no battery · pedalling alone"
	return [
		bajar,
		{"accion": "vista", "texto": "Change camera"},  # siempre visible
		{"accion": "mover_arriba", "texto": "Pedal", "aprender": "pedalear"},
		{"accion": "@girar", "texto": "Steer", "aprender": "pedalear"},
		{"accion": "mover_abajo", "texto": "Brake", "aprender": "pedalear"},
	]


func _unhandled_input(evento: InputEvent) -> void:
	if coche_actual and evento is InputEventKey and evento.pressed and not evento.echo \
			and evento.physical_keycode >= KEY_1 and evento.physical_keycode <= KEY_9:
		var numero: int = evento.physical_keycode - KEY_0
		# el 1 si ya conduces, y el 8 si no hay tantos asientos, cambian de arma como a pie
		if numero == 1 and mi_asiento == 1 or numero == 8 and coche_actual.asientos() < 8:
			cambiar_arma_en_coche()
		else:
			cambiar_asiento(numero)
		return
	if coche_actual and evento is InputEventMouseButton and evento.pressed and tira_desde_el_coche() \
			and evento.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		cambiar_arma_en_coche(1 if evento.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		return
	# Primera persona, a pie y con el arma en la mano: el clic izquierdo dispara
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT \
			and primera_persona and (lleva_pistola or (arsenal and arsenal.en_mano != "")) and not coche_sin_armas():
		_clic_disparo = Time.get_ticks_msec()
	# Rueda del ratón: acercar o alejar la cámara
	if evento is InputEventMouseButton and evento.pressed and not primera_persona:
		if evento.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = clampf(zoom - 0.08, ZOOM_MIN, ZOOM_MAX)
		elif evento.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = clampf(zoom + 0.08, ZOOM_MIN, ZOOM_MAX)


## Mallas ligeras para la piel. Los gestos y la colocación se siguen leyendo
## de los modelos originales; solo se sustituye la geometría por nombre.
const GUIDO_TINTA_FP = preload("res://scripts/3d/guido_tinta_fp.gd")
const Cobijos = preload("res://scripts/3d/cobijos.gd")  # dónde hay techo: ahí no llueve
const POS_LINTERNA_FIJA := Vector3(0.045, 0.12, 0)
const GIRO_LINTERNA_FIJA := Vector3(0.12, 0.08, 0)
const POS_MOVIL_FIJO := Vector3(0, 0.035, 0)
const MANOS_CARICATURA := "res://assets/personaje/manos_caricatura.glb"
var mallas_manos_caricatura := {}


func _cargar_mallas_manos_caricatura() -> void:
	var recurso := load(MANOS_CARICATURA) as PackedScene
	if recurso == null:
		return
	var modelo := recurso.instantiate()
	for nodo in modelo.find_children("*", "MeshInstance3D", true, false):
		mallas_manos_caricatura[str(nodo.name)] = nodo.mesh
	modelo.free()


## Pone el color de piel elegido en los brazos y manos de primera persona (pintados para la piel
## de Guido: se multiplican por la diferencia entre los dos colores).
func _tenir_piel_fp(piel: Color, camiseta: Color) -> void:
	var base := Color("#dba178")
	var tinte := Color(piel.r / base.r, piel.g / base.g, piel.b / base.b)
	for mi in camara.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(s)
			if not (m is StandardMaterial3D):
				continue
			var nueva: StandardMaterial3D = m.duplicate()
			match m.resource_name:
				"PielCaricatura": nueva.albedo_color = piel  # manos de la caricatura: color liso
				"Piel": nueva.albedo_color = nueva.albedo_color * tinte  # pintadas a mano: se tiñen
				"Camiseta": nueva.albedo_color = camiseta  # la manga
				_: continue
			mi.set_surface_override_material(s, nueva)


## Los brazos del personaje delante de la cámara en primera persona (con su reloj).
func _crear_brazos_fp() -> void:
	# Camiseta de tirantes del color elegido (la piel se tiñe en _tenir_piel_fp)
	var aspecto := Personajes.aspecto_fp(Ajustes.personaje)
	GUIDO_TINTA_FP.poner_color_ropa(aspecto.get("camiseta", Color("#e0d1b3")))
	_tenir_piel_fp.call_deferred(aspecto.get("piel", Color("#dba178")), aspecto.get("camiseta", Color("#e0d1b3")))
	# Antebrazos y manos hechos en Blender (assets/personaje/brazos_fp.glb): codo doblado,
	# dedos de verdad y dos posturas de mano (agarrando y puño cerrado).
	brazos_fp = Node3D.new()
	camara.add_child(brazos_fp)
	brazos_fp.visible = false
	_cargar_mallas_manos_caricatura()
	var modelo: Node = load("res://assets/personaje/brazos_fp.glb").instantiate()
	var mallas := {}
	for n in modelo.find_children("*", "MeshInstance3D", true, false):
		var malla: Mesh = mallas_manos_caricatura.get(str(n.name), n.mesh.duplicate())
		for s in malla.get_surface_count():
			var m := malla.surface_get_material(s)
			if m is StandardMaterial3D:
				m = m.duplicate()
				if m.resource_name == "Piel":
					m.vertex_color_use_as_albedo = true
					m.vertex_color_is_srgb = false
				malla.surface_set_material(s, m)
		mallas[str(n.name)] = malla
	modelo.free()
	# Luz propia de los brazos: la luz del personaje está tan cerca que los quemaría
	luz_brazos = OmniLight3D.new()
	luz_brazos.position = Vector3(0.0, 0.35, 0.15)
	luz_brazos.omni_range = 1.5
	luz_brazos.light_color = Color(1.0, 0.85, 0.65)
	luz_brazos.light_cull_mask = CAPA_BRAZOS_FP
	luz_brazos.light_specular = 0.2
	brazos_fp.add_child(luz_brazos)
	for lado in [-1, 1]:
		var brazo := Node3D.new()
		brazos_fp.add_child(brazo)
		var piezas := {}
		for nombre in ["ManoAgarre", "ManoPuno", "Manga"]:
			var mi := MeshInstance3D.new()
			var malla_lado: String = nombre + "Izq" if lado < 0 and mallas.has(nombre + "Izq") else nombre
			mi.mesh = mallas.get(malla_lado)  # la izquierda es el espejo (hecho en Blender)
			mi.rotation.y = PI / 2  # en el modelo el brazo va hacia +X; aquí hacia delante (-Z)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.layers = CAPA_BRAZOS_FP
			brazo.add_child(mi)
			piezas[nombre] = mi
		piezas["ManoPuno"].visible = false
		piezas["Manga"].visible = false  # la manga queda pegada a la cámara: mejor no verla
		if lado < 0:
			brazo_izq_fp = brazo
			# Reloj en la muñeca izquierda
			var negro := Atrezo.color(Color(0.07, 0.07, 0.07), 0.5)
			var reloj_m := Node3D.new()
			reloj_m.position = Vector3(0, 0, -0.225)
			brazo.add_child(reloj_m)
			var correa := Atrezo.cilindro(reloj_m, 0.036, 0.036, 0.022, Vector3.ZERO, negro, Vector3(PI / 2, 0, 0))
			correa.scale = Vector3(1.25, 1, 0.82)
			var esfera := Atrezo.caja(reloj_m, Vector3(0.034, 0.012, 0.036), Vector3(0, 0.03, 0), Atrezo.color(Color(0.12, 0.16, 0.14), 0.2))
			for pieza in [correa, esfera]:
				pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				pieza.layers = CAPA_BRAZOS_FP
		else:
			brazo_der_fp = brazo
			puno_der_fp = piezas["ManoPuno"]
			agarre_der_fp = piezas["ManoAgarre"]
			pistola_fp = _crear_pistola_fp()
			brazos_fp.add_child(pistola_fp)
	linterna_fp = _crear_linterna_fp()
	brazos_fp.add_child(linterna_fp)
	movil_fp = _crear_movil_fp()
	brazos_fp.add_child(movil_fp)
	_crear_poses_fp()
	for clave in CLAVES_FP:
		_fp_viejo[clave] = get(clave)
	_crear_foco()
	aplicar_manos_fp()


## Pone las manos nuevas o las viejas en primera persona (según Ajustes.manos_nuevas, menú F2).
func aplicar_manos_fp() -> void:
	if Ajustes.manos_nuevas and manos_fp_nuevas == null:
		_crear_manos_fp_nuevas()
	var usar: Dictionary = _fp_nuevo if Ajustes.manos_nuevas else _fp_viejo
	var otro: Dictionary = _fp_viejo if Ajustes.manos_nuevas else _fp_nuevo
	for clave in otro:
		if otro[clave] is Node3D and clave != "boca_fp" and clave != "foco_fp":
			(otro[clave] as Node3D).visible = false
	for clave in usar:
		set(clave, usar[clave])
	if manos_fp_nuevas:
		manos_fp_nuevas.visible = Ajustes.manos_nuevas


func _crear_manos_fp_nuevas() -> void:
	var aspecto := Personajes.aspecto_fp(Ajustes.personaje)
	manos_fp_nuevas = MANOS_FP_NUEVAS.new()
	manos_fp_nuevas.name = "ManosNuevas"
	brazos_fp.add_child(manos_fp_nuevas)
	manos_fp_nuevas.montar(CAPA_BRAZOS_FP, aspecto)
	var m := manos_fp_nuevas
	for p in m.poses.values():
		_base_poses[p] = (p as Node3D).transform
		(p as Node3D).visible = false
	_pantalla_en_movil(m.find_child("Ancla_Movil", true, false))
	var vacio := Node3D.new()   # (las manos nuevas cambian de pose en vez de cambiar de malla)
	m.add_child(vacio)
	_fp_nuevo = {
		"pose_pistola": m.poses["Pose_Pistola"], "pose_linterna": m.poses["Pose_Linterna"],
		"pose_movil": m.poses["Pose_Movil"], "pose_pala": m.poses["Pose_Pala"],
		"boca_fp": m.find_child("Ancla_Boca", true, false), "foco_fp": m.find_child("Ancla_Foco", true, false),
		"brazo_der_fp": m.brazo_der, "brazo_izq_fp": m.brazo_izq, "puno_der_fp": m.mano_der, "agarre_der_fp": vacio,
	}


## ¿Están puestas las manos nuevas en primera persona?
func _manos_fp_son_nuevas() -> bool:
	return manos_fp_nuevas != null and puno_der_fp == manos_fp_nuevas.mano_der


const MANOS_CONDUCIR := preload("res://scripts/3d/manos_conducir.gd")
const MANOS_ANDANDO := preload("res://scripts/3d/manos_andando.gd")
var _manos_andando := MANOS_ANDANDO.new()  # los brazos con las manos vacías al andar
var manos_conducir: RefCounted  # el agarre del manubrio y el volanteo (con las manos nuevas)


## Brazos sueltos (puñetazo, volante, manillar): puño cerrado o mano agarrando.
func _manos_sueltas(puno: bool, pose := "puno") -> void:
	if _manos_fp_son_nuevas():
		puno_der_fp.visible = true
		if manos_conducir == null:
			manos_conducir = MANOS_CONDUCIR.new(manos_fp_nuevas.mano_izq, manos_fp_nuevas.mano_der)
		if puno:
			manos_conducir.soltar_todo()
			manos_fp_nuevas.mano_der.poner_pose(pose)
			manos_fp_nuevas.mano_izq.poner_pose(pose)
		return
	puno_der_fp.visible = puno
	agarre_der_fp.visible = not puno


## Pistola de primera persona: empuñadura vertical en el origen, cañón hacia delante (-Z).
func _crear_pistola_fp() -> Node3D:
	var p := Node3D.new()
	var pavonado := Atrezo.color(Color(0.07, 0.07, 0.08), 0.35, 0.4)
	var gris := Atrezo.color(Color(0.2, 0.2, 0.22), 0.45, 0.3)
	var piezas := [
		Atrezo.caja(p, Vector3(0.03, 0.115, 0.036), Vector3(0, 0, 0.005), gris, Vector3(-0.25, 0, 0)),  # empuñadura
		Atrezo.caja(p, Vector3(0.032, 0.034, 0.2), Vector3(0, 0.07, -0.055), pavonado),  # corredera
		Atrezo.caja(p, Vector3(0.008, 0.01, 0.012), Vector3(0, 0.092, -0.145), pavonado),  # mira
		Atrezo.caja(p, Vector3(0.018, 0.024, 0.05), Vector3(0, 0.04, -0.045), gris),  # guardamonte
	]
	for pieza in piezas:
		pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pieza.layers = CAPA_BRAZOS_FP
	boca_fp = Node3D.new()
	boca_fp.position = Vector3(0, 0.07, -0.16)
	p.add_child(boca_fp)
	return p


## Al volante: las dos manos agarran el aro a las "diez y diez" y giran con él.
func _brazos_en_volante() -> void:
	_destapar_manos()
	brazos_fp.visible = not supervivencia.esta_muerto
	brazos_fp.position = Vector3.ZERO
	brazos_fp.rotation = Vector3.ZERO
	_manos_sueltas(false)
	for p in [pose_pistola, pose_linterna, pose_movil, pose_pala]:
		if p:
			p.visible = false
	pistola_fp.visible = false
	linterna_fp.visible = false
	brazo_der_fp.visible = true
	brazo_izq_fp.visible = true
	var c := coche_actual
	var volante: Node3D = c.volante
	luz_brazos.light_energy = 0.1 + jugador.factor_luz * 0.2
	var armado := _arma_en_el_coche(get_process_delta_time())
	if not c.conduzco or c.explotado or (volante == null and c.agarre(1.0) == null):
		brazos_fp.visible = brazos_fp.visible and armado  # de acompañante (o sin nada que agarrar) solo se ve la del arma
		brazo_izq_fp.visible = false
		brazo_der_fp.visible = false
		return
	if armado and arsenal.izquierda_ocupada():
		brazo_izq_fp.visible = false   # recargando suelta un momento el volante
	if volante == null:
		if _manos_fp_son_nuevas():
			manos_conducir.bici(_visual(c, c.transform_camara()), c.agarre(1.0), camara.global_transform)
		else:
			brazos_fp.visible = false
		return
	if _manos_fp_son_nuevas():
		manos_conducir.volante(volante, _visual(c, (volante.get_parent() as Node3D).global_transform) * c.dibujo.reposo("volante"),
			c._ang_volante, c.radio_volante(), arsenal.frente_coche if armado else camara.global_transform, get_process_delta_time(), armado,
			armado and arsenal.descanso < 0.5 and mirada_coche > 0.3)
		return
	var a_camara: Transform3D = camara.global_transform.affine_inverse() * volante.global_transform
	for lado in [-1, 1]:
		var en_aro: Vector3 = a_camara * Vector3(lado * 0.14, 0, -0.07)  # el aro, a las diez y diez
		var hombro := Vector3(lado * 0.2, -0.42, 0.05)
		var brazo: Node3D = brazo_der_fp if lado > 0 else brazo_izq_fp
		_poner_brazo(brazo, en_aro, en_aro - hombro, lado * GIRO_MANO_VOLANTE)


const GIRO_MANO_VOLANTE := 1.1


## Hasta dónde llega el brazo con el arma desde el asiento, en radianes (27/12/2026). Más allá miras tú, pero el arma
## se queda en el tope.
const ARMA_COCHE_IZQ := 1.15
const ARMA_COCHE_DER := 1.4
const ARMA_COCHE_ALTO := 0.42


## ¿Se puede usar un arma desde este asiento? En primera persona, con volante o de acompañante (la torreta va aparte).
func tira_desde_el_coche() -> bool:
	var c := coche_actual
	return c != null and primera_persona and arsenal != null and not c.explotado and not supervivencia.esta_muerto \
			and _manos_fp_son_nuevas() and (c.volante != null if mi_asiento == 1 else not (c.modelo == "blindado" and mi_asiento == 5))


## ¿Va en un vehículo en el que no se puede usar el arma?
func coche_sin_armas() -> bool:
	return coche_actual != null and not tira_desde_el_coche()


## Con un arma en la mano se maneja con la izquierda. La derecha la lleva descansando, y al mirar a los lados o tirar
## la levanta y sigue la mirada hasta donde da el brazo. Devuelve true si la derecha está ocupada con el arma.
func _arma_en_el_coche(delta: float) -> bool:
	if arsenal == null:
		return false
	var c := coche_actual
	var asiento: Basis = _visual(c, c.transform_camara()).basis * c.sitio(mi_asiento).basis
	var cabeceo: float = c.cabeceo_de(mi_asiento)
	var ojo := camara.global_position
	var patada: Vector2 = disparos.arma.patada
	var giro := clampf(mirada_coche, -ARMA_COCHE_DER, ARMA_COCHE_IZQ)
	var alto := clampf(mirada_coche_v, -ARMA_COCHE_ALTO, ARMA_COCHE_ALTO)
	var frente := Transform3D((asiento * Basis(Vector3.RIGHT, cabeceo)).orthonormalized(), ojo)
	var apunta := Transform3D((asiento * Basis(Vector3.UP, giro + patada.y) * Basis(Vector3.RIGHT, alto + cabeceo + patada.x)).orthonormalized(), ojo)
	var armado: bool = arsenal.en_el_coche(frente, apunta, Vector2(mirada_coche, mirada_coche_v), absf(c.velocidad), tira_desde_el_coche(), delta)
	if armado:
		brazo_der_fp.visible = false
	return armado


## Teclas del arma dentro del vehículo. Con el mando: □ dispara (R2 acelera) y R1 cambia de arma.
func _teclas_arma_en_coche() -> void:
	var clic: bool = Time.get_ticks_msec() - _clic_disparo < 150
	_clic_disparo = -1000
	if not tira_desde_el_coche() or movil.abierto or subir_bajar.ocupado or rueda.abierta:
		return
	if Ajustes.usando_mando and Input.is_action_just_pressed("cambiar_arma"):
		cambiar_arma_en_coche()
	if not lleva_pistola:
		return
	if Input.is_action_just_pressed("reparar") and not coche_actual.ardiendo:
		disparos.recargar()
	var boton := "golpear" if Ajustes.usando_mando else "disparar"
	if arsenal.en_mano != "" and not arsenal.de_fuego():
		return   # con un hacha no se le llega a nadie desde el asiento
	if arsenal.manejo.pide_mira():
		_ultima_mirada_coche = Time.get_ticks_msec()
	var ya := clic or Input.is_action_just_pressed(boton)
	var sigue: bool = arsenal.en_mano != "" and arsenal.datos().get("auto", false) and disparos.arma.balas > 0 and not disparos.arma.trabada \
			and (Input.is_action_pressed(boton) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	if ya or sigue:
		arsenal.levantar_en_coche()
		_ultima_mirada_coche = Time.get_ticks_msec()   # que la vista no se vuelva al frente a mitad de los tiros
		disparar()


## Dentro del auto: nada → pistola → las demás de fuego que lleves → nada.
func cambiar_arma_en_coche(paso := 1) -> void:
	if not tira_desde_el_coche() or movil.abierto:
		return
	var fila := ["", "pistola"]
	for clave in arsenal.ORDEN:
		if Armas.es_fuego(clave) and arsenal.tiene(clave):
			fila.append(clave)
	var ahora: int = fila.find(arsenal.en_mano if arsenal.en_mano != "" else ("pistola" if lleva_pistola else ""))
	var va: String = fila[posmod(maxi(ahora, 0) + paso, fila.size())]
	if va == "pistola":
		arsenal.guardar_arma(true)
		if not lleva_pistola:
			alternar_pistola()
	elif va != "":
		if arsenal.en_mano == "":
			lleva_pistola = false
			jugador.lleva_pistola = false
		arsenal.equipar(va)
	elif arsenal.en_mano != "":
		arsenal.guardar_arma()
	elif lleva_pistola:
		alternar_pistola()


# ---------------------------------------------------------------- la fábrica, la bici y la intro

## La fábrica está al oeste del barrio, junto a la carretera, en medio del bosque.
func _crear_fabrica() -> void:
	var Fabrica = load("res://scripts/3d/fabrica_3d.gd")
	var cz: float = mundo_grande.carreteras_x[0] if not mundo_grande.carreteras_x.is_empty() else tamano_mapa.y + 8.5
	fabrica = Node3D.new()
	fabrica.set_script(Fabrica)
	fabrica.position = Vector3(-110.0 - Fabrica.ANCHO / 2.0, 0, cz - 4.5 - Fabrica.PATIO)
	add_child(fabrica)
	fabrica.construir(self)
	mundo_grande.reservar(fabrica.zona())


## Lugares del campo (scripts/3d/lugar_3d.gd): la gasolinera del norte, junto a la carretera
## que va hacia el norte, una granja en una zona de cultivos al este y el pueblo de Villaespina,
## a más de un kilómetro por la carretera del este.
func _crear_lugares() -> void:
	var mg: Node3D = mundo_grande
	var cx: float = mg.carreteras_z[0] if not mg.carreteras_z.is_empty() else tamano_mapa.x + 30.5
	var g := _nuevo_lugar("gasolinera", Vector3(cx + mg.ANCHO_CARRETERA / 2.0 + 17.5, 0, mg.centro.z - 620.0), -PI / 2.0)
	mg.reservar(g.zona())
	# La mediana, en la carretera que sale del barrio hacia el este; la chica, sola al sur (22/12/2026)
	var via: float = mg.carreteras_x[0] if not mg.carreteras_x.is_empty() else mg.centro.z
	for paso in 40:
		var x: float = tamano_mapa.x + 100.0 + paso * 25.0
		var lado := 1.0 if paso % 2 == 0 else -1.0
		if _sitio_gasolinera("gasolinera_media", Vector3(x, 0, via - lado * (mg.ANCHO_CARRETERA / 2.0 + 17.0)), 0.0 if lado > 0.0 else PI):
			break
	for paso in 40:
		if _sitio_gasolinera("gasolinera_chica", Vector3(cx + mg.ANCHO_CARRETERA / 2.0 + 14.0, 0, mg.centro.z + 850.0 + paso * 30.0), -PI / 2.0):
			break
	# La granja: el primer sitio de cultivos (o pradera) que haya hacia el sureste
	var sitio: Vector3 = mg.centro + Vector3(520, 0, 380)
	var encontrado := false
	for r in range(0, 900, 40):
		for a in 12:
			var p: Vector3 = mg.centro + Vector3(520, 0, 380) + Vector3(cos(a * TAU / 12.0), 0, sin(a * TAU / 12.0)) * r
			if not encontrado and mg.bioma(p.x, p.z) in ["campo", "pradera"] and mg.bioma(p.x + 25, p.z + 25) in ["campo", "pradera"] and mg.bioma(p.x - 25, p.z - 25) in ["campo", "pradera"] and not mg.en_carretera(p.x, p.z, 30.0) \
					and not mg._reservado(p.x, p.z, 30.0):
				sitio = p
				encontrado = true
	var granja := _nuevo_lugar("granja", sitio, 0.0)
	mg.reservar(granja.zona())
	# En la granja siempre hay un tractor con su acoplado
	mg._tractor_de_la_granja.call_deferred(granja)
	# El pueblo (Villaespina): lejos, a los dos lados de la carretera que va hacia el este
	# (o hacia el oeste si al este hay un lago). Busca un sitio sin agua ni cruces.
	var cz: float = mg.carreteras_x[0]
	var sitio_pueblo := Vector3.INF
	for d in range(1400, 3200, 100):
		for sentido in [1.0, -1.0]:
			var px: float = mg.centro.x + d * sentido
			if sitio_pueblo != Vector3.INF or absf(px - mg.centro.x) > mg.MEDIO_MUNDO - 150.0:
				continue
			var vale := true
			for cruce in mg.carreteras_z:
				if absf(px - cruce) < 70.0:
					vale = false
			for ox in range(-60, 61, 15):
				for oz in range(-30, 31, 10):
					if mg.bioma(px + ox, cz + oz) == "lago":
						vale = false
			if vale:
				sitio_pueblo = Vector3(px, 0, cz)
	if sitio_pueblo == Vector3.INF:
		sitio_pueblo = Vector3(mg.centro.x + 1400.0, 0, cz)
	var pueblo := _nuevo_lugar("pueblo", sitio_pueblo, 0.0)
	mg.reservar(pueblo.zona())


## Pone una gasolinera si ahí no hay agua, otra cosa ni un cruce encima.
func _sitio_gasolinera(tipo: String, p: Vector3, giro: float) -> bool:
	var mg: Node3D = mundo_grande
	for ox in [-18.0, 0.0, 18.0]:
		for oz in [-18.0, 0.0, 18.0]:
			if mg.bioma(p.x + ox, p.z + oz) == "lago" or mg._reservado(p.x + ox, p.z + oz, 5.0):
				return false
	if mg.en_carretera(p.x, p.z, 9.0):
		return false
	mg.reservar(_nuevo_lugar(tipo, p, giro).zona())
	return true


## Las tres zonas radiactivas (scripts/3d/zona_radiactiva.gd): el vertedero detrás de la fábrica,
## la cisterna volcada junto a la carretera del sur y el cráter en el bosque del noroeste.
func _crear_zonas_radiactivas() -> void:
	var mg: Node3D = mundo_grande
	var sitios := {}
	if fabrica:
		sitios["vertedero"] = fabrica.to_global(Vector3(0, 0, -fabrica.FONDO - 32.0))
	# La cisterna: en el arcén de la carretera que va hacia el sur, a 1,5-2,5 km
	var x: float = mg.carreteras_z[0] if not mg.carreteras_z.is_empty() else mg.centro.x + 40.0
	for d in range(1500, 2600, 100):
		var p := Vector3(x + mg.ANCHO_CARRETERA / 2.0 + 9.0, 0, mg.centro.z + d)
		if not sitios.has("cisterna") and mg.bioma(p.x, p.z) != "lago" and mg.bioma(p.x + 15, p.z) != "lago" and not mg._reservado(p.x, p.z, 30.0):
			sitios["cisterna"] = p
	# El cráter: en el bosque (o donde se pueda) hacia el noroeste
	for r in range(0, 900, 50):
		for a in 10:
			var p: Vector3 = mg.centro + Vector3(-900, 0, -700) + Vector3(cos(a * TAU / 10.0), 0, sin(a * TAU / 10.0)) * r
			if not sitios.has("crater") and mg.bioma(p.x, p.z) != "lago" and mg.bioma(p.x + 20, p.z + 20) != "lago" and mg.bioma(p.x - 20, p.z - 20) != "lago" \
					and not mg.en_carretera(p.x, p.z, 40.0) and not mg._reservado(p.x, p.z, 40.0):
				sitios["crater"] = p
	for tipo in sitios:
		var z := Node3D.new()
		z.set_script(load("res://scripts/3d/zona_radiactiva.gd"))
		z.position = sitios[tipo]
		add_child(z)
		z.construir(self, tipo)
		mg.reservar(z.zona())


## Territorios de los grupos rivales (PS-04, ver datos/grupos_rivales.gd y scripts/3d/territorio_3d.gd).
## Cada campamento va hacia su rumbo, a su distancia, en un sitio sin agua ni carretera.
func _crear_territorios() -> void:
	if not con_gente:
		return
	var mg: Node3D = mundo_grande
	for grupo in load("res://datos/grupos_rivales.gd").LISTA:
		var rumbo: Vector2 = grupo["rumbo"].normalized()
		var ideal: Vector3 = mg.centro + Vector3(rumbo.x, 0, rumbo.y) * grupo["distancia"]
		var sitio := Vector3.INF
		for r in range(0, 900, 40):
			for a in 12:
				var p := ideal + Vector3(cos(a * TAU / 12.0), 0, sin(a * TAU / 12.0)) * r
				if sitio != Vector3.INF or absf(p.x - mg.centro.x) > mg.MEDIO_MUNDO - 200.0 or absf(p.z - mg.centro.z) > mg.MEDIO_MUNDO - 200.0:
					continue
				var vale: bool = not mg.en_carretera(p.x, p.z, 30.0) and not mg._reservado(p.x, p.z, 60.0)
				for o in [Vector2(0, 0), Vector2(20, 0), Vector2(-20, 0), Vector2(0, 20), Vector2(0, -20), Vector2(14, 14), Vector2(-14, -14), Vector2(14, -14), Vector2(-14, 14)]:
					if mg.bioma(p.x + o.x, p.z + o.y) == "lago":
						vale = false
				if vale:
					sitio = p
		if sitio == Vector3.INF:
			continue
		# Si una esquina pisa la playa o el río (quedaba un charco adentro), se corre tierra adentro
		for paso in 10:
			if mg.costa == null or not _pisa_agua(Rect2(sitio.x - 23, sitio.z - 23, 46, 46)):
				break
			sitio += (mg.centro - sitio).normalized() * 4.0
		var t := Node3D.new()
		t.set_script(load("res://scripts/3d/territorio_3d.gd"))
		t.position = sitio
		add_child(t)
		t.construir(self, grupo)
		mg.reservar(t.zona())


func _pisa_agua(z: Rect2) -> bool:
	for i in 13:
		for j in 13:
			if mundo_grande.costa.agua(z.position.x + z.size.x * i / 12.0, z.position.y + z.size.y * j / 12.0) > 0.0:
				return true
	return false


## Refugios de supervivientes (P3-51): los que tienen "refugio": true en datos/supervivientes.gd
## viven en el campo, en una caseta que van construyendo ellos mismos (scripts/3d/refugio_3d.gd).
func _crear_refugios() -> void:
	if not con_gente:
		return
	var mg: Node3D = mundo_grande
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla_mapa + 515
	var estilos := ["tablas", "chapa"]
	var n := 0
	for persona in load("res://datos/supervivientes.gd").LISTA:
		if not persona.get("refugio", false):
			continue
		var sitio := Vector3.INF
		for intento in 300:
			var a := rnd.randf() * TAU
			var p: Vector3 = mg.centro + Vector3(cos(a), 0, sin(a)) * rnd.randf_range(380.0, 850.0)
			p = Vector3(floorf(p.x) + 0.5, 0, floorf(p.z) + 0.5)
			if absf(p.x - mg.centro.x) > mg.MEDIO_MUNDO - 150.0 or absf(p.z - mg.centro.z) > mg.MEDIO_MUNDO - 150.0:
				continue
			if mg.en_carretera(p.x, p.z, 20.0) or mg._reservado(p.x, p.z, 30.0):
				continue
			var vale := true
			for o in [Vector2(0, 0), Vector2(10, 0), Vector2(-10, 0), Vector2(0, 10), Vector2(0, -10)]:
				if mg.bioma(p.x + o.x, p.z + o.y) == "lago":
					vale = false
			if vale:
				sitio = p
				break
		if sitio == Vector3.INF:
			continue
		var r := Node3D.new()
		r.set_script(load("res://scripts/3d/refugio_3d.gd"))
		r.position = sitio
		add_child(r)
		r.construir(self, persona["nombre"], estilos[n % estilos.size()], rnd)
		mg.reservar(r.zona())
		r.levantar()
		n += 1


## Una persona de un grupo rival (PS-04): guardia de su campamento o asaltante de tu base.
func crear_rival(pos: Vector3, territorio: Node3D, asaltante: bool) -> CharacterBody3D:
	var r := CharacterBody3D.new()
	r.set_script(load("res://scripts/3d/rival_3d.gd"))
	r.position = pos
	r.mundo = self
	r.jugador = jugador
	r.territorio = territorio
	r.datos_grupo = territorio.datos
	r.asaltante = asaltante
	add_child(r)
	return r


## Asalto a tu base (PS-04): los rivales entran por el lado del barrio que da a su campamento
## y van hacia tu casa rompiendo lo que haya en medio (como la horda). Devuelve los que han salido.
func poner_asaltantes(territorio: Node3D, cuantos: int) -> Array:
	var hacia: Vector3 = territorio.global_position - Vector3(tamano_mapa.x / 2.0, 0, tamano_mapa.y / 2.0)
	var borde := 0  # 0 = norte, 1 = sur, 2 = oeste, 3 = este
	if absf(hacia.x) > absf(hacia.z):
		borde = 3 if hacia.x > 0.0 else 2
	else:
		borde = 1 if hacia.z > 0.0 else 0
	var puestos := []
	var junto := -1  # salen juntos, en un tramo del borde
	for intento in 400:
		if puestos.size() >= cuantos:
			break
		var a_lo_largo := tamano_mapa.x if borde < 2 else tamano_mapa.y
		if junto < 0 or intento % 60 == 59:
			junto = randi_range(4, a_lo_largo - 5)
		var k := clampi(junto + randi_range(-5, 5), 1, a_lo_largo - 2)
		var hondo := randi_range(1, 3)
		var casilla: Vector2i
		match borde:
			0: casilla = Vector2i(k, hondo)
			1: casilla = Vector2i(k, tamano_mapa.y - 1 - hondo)
			2: casilla = Vector2i(hondo, k)
			_: casilla = Vector2i(tamano_mapa.x - 1 - hondo, k)
		if rejilla.is_point_solid(casilla) or _letra(casilla.x, casilla.y) != " ":
			continue
		var pos := Vector3(casilla.x + 0.5, 0, casilla.y + 0.5)
		if pos.distance_to(Red.jugador_cercano(pos).global_position) < 14.0:
			continue
		var r := crear_rival(pos, territorio, true)
		r.ir_al_refugio.call_deferred(refugio)
		puestos.append(r)
	return puestos


## Pastillas antirradiación en la gasolinera y la granja, y en el centro de cada zona radiactiva.
func _poner_cosas_radiacion() -> void:
	for lugar in get_tree().get_nodes_in_group("lugares"):
		if lugar.tipo == "gasolinera":
			_crear_objeto("r", lugar.to_global(Vector3(-4.5, 0.05, -8.0)), 2)
		elif lugar.tipo == "granja":
			_crear_objeto("r", lugar.to_global(Vector3(-7.0, 0.05, -5.0)), 1)
	for z in get_tree().get_nodes_in_group("zonas_radiactivas"):
		z.poner_objetos()


## P4-01: sobres de semillas en la casa de la granja (una vez por partida).
func _poner_semillas() -> void:
	for lugar in get_tree().get_nodes_in_group("lugares"):
		if lugar.tipo == "granja":
			_crear_objeto("s", lugar.to_global(Vector3(-10.5, 0.05, -4.5)), 6)


## Armas a la vista donde alguien las habría dejado: la escopeta junto al ropero de la granja, el fusil de cerrojo en el
## dormitorio del cazador y el de asalto en la garita de la planta (y además salen en armeros, roperos y taquillas).
func _poner_armas() -> void:
	if Red.activa() and not Red.es_anfitrion():
		return
	for lugar in get_tree().get_nodes_in_group("lugares"):
		if lugar.tipo == "granja":
			_crear_objeto("doscanos", lugar.to_global(Vector3(-6.6, 0.05, -8.6)))
	var casas: Node = modulo("casas")
	var cabana: Node3D = null
	for e in casas.edificios if casas else []:
		if e.nombre == "cabana" and (cabana == null or e.global_position.length_squared() < cabana.global_position.length_squared()):
			cabana = e
	if cabana:
		_crear_objeto("cerrojo", cabana.to_global(Vector3(2.0, 0.05, 1.9)))
	var planta: Node = modulo("planta")
	if planta and planta.recinto:
		_crear_objeto("asalto", planta.recinto.detalle.to_global(Vector3(3.9, 0.05, 50.2)))


## A medianoche, los huertos crecen (si se regaron) o se van secando (P4-01).
func _al_nuevo_dia(numero: int) -> void:
	if modulos:
		modulos.llamar("al_nuevo_dia", [numero])
	var secos := 0
	var listos := 0
	for p in get_tree().get_nodes_in_group("huertos"):
		match p.pasar_dia():
			"seco": secos += 1
			"listo": listos += 1
	if secos > 0:
		mostrar_mensaje("A vegetable patch dried out: nobody watered it for %d days" % Construccion.DIAS_SECA, 4.0)
	elif listos > 0:
		mostrar_mensaje("Your vegetables are ready to harvest!", 3.5)


## ¿Estás a cubierto de la lluvia? (bajo techo, en el coche, en el búnker, en la fábrica...)
func a_cubierto() -> bool:
	# (31/12) Lo preguntan varios a la vez en cada fotograma: vale la misma respuesta un ratito
	var p := jugador.global_position
	var clave := Vector3i(floori(p.x), floori(p.y), floori(p.z))
	var ahora := Time.get_ticks_msec()
	if clave == _cubierto_en and ahora < _cubierto_hasta and coche_actual == null and Ajustes.con_ahorro("mirar_por_turnos"):
		return _cubierto
	_cubierto_en = clave
	_cubierto_hasta = ahora + 150
	_cubierto = _mirar_si_a_cubierto()
	return _cubierto


var _cubierto := false
var _cubierto_en := Vector3i.MAX
var _cubierto_hasta := 0

func _mirar_si_a_cubierto() -> bool:
	if jugador.suelo_y < -1.0 or coche_actual:
		return true
	var p := jugador.global_position
	var c := Vector2i(floori(p.x), floori(p.z))
	for techo in get_tree().get_nodes_in_group("techos"):
		if techo.cubre(c):
			return true
	var obra := construccion_en(c)
	if obra and obra.pieza == "techo":
		return true
	if fabrica and fabrica.dentro(p):
		return true
	if mundo_grande and mundo_grande.red_malla and mundo_grande.red_malla.techo.dentro(p):
		return true  # (en un túnel)
	for lugar in get_tree().get_nodes_in_group("lugares"):
		if lugar.has_method("a_cubierto") and lugar.a_cubierto(p):
			return true
	return modulo("pueblos") != null and modulo("pueblos").a_cubierto(p)  # (garages)


## Radiación: la lluvia ácida (si no estás a cubierto), las zonas radiactivas y los monstruos.
## "nivel_radiacion" es lo que marca el medidor ahora; supervivencia.radiacion, la dosis que llevas.
var nivel_radiacion := 0.0
var _espera_rad := 0.0
var _expuesto_acido := false


func _actualizar_radiacion(delta: float) -> void:
	if supervivencia.esta_muerto:
		nivel_radiacion = 0.0
		hud.geiger.actualizar(0.0, supervivencia.radiacion, false)
		return
	var p := jugador.global_position
	var nivel := 0.0
	var aire: float = modulo("planta").aire() if modulo("planta") else 1.0  # (después de ganar se va limpiando)
	var acido: float = clima.valor("acido") * aire
	_expuesto_acido = acido > 0.25 and not a_cubierto()
	if _expuesto_acido:
		nivel += 0.7 * acido
		supervivencia.salud = maxf(0.0, supervivencia.salud - 0.3 * acido * delta)  # la lluvia quema
		if supervivencia.salud <= 0.0:
			supervivencia.sumar("salud", 0.0)  # (avisa de la muerte)
	for z in get_tree().get_nodes_in_group("zonas_radiactivas"):
		nivel += z.nivel_en(p) * aire
	for e in get_tree().get_nodes_in_group("radiactivos"):
		var d: float = e.global_position.distance_to(p)
		if d < 7.0:
			nivel += 0.5 * (1.0 - d / 7.0)
	if coche_actual:
		nivel *= 0.5  # la chapa del coche protege algo
	if modulo("planta"):
		nivel *= modulo("planta").proteccion()  # (MS-10) traje de plomo, máscara, yodo
	nivel_radiacion = nivel
	supervivencia.radiacion = clampf(supervivencia.radiacion + nivel * delta, 0.0, supervivencia.MAXIMO)
	_espera_rad -= delta
	if _espera_rad <= 0.0:
		_espera_rad = 0.5
		supervivencia.cambiado.emit()
	hud.geiger.actualizar(nivel, supervivencia.radiacion, _expuesto_acido)


func _nuevo_lugar(tipo: String, pos: Vector3, giro: float) -> Node3D:
	var l := Node3D.new()
	l.set_script(load("res://scripts/3d/lugar_3d.gd"))
	l.position = pos
	l.rotation.y = giro
	add_child(l)
	l.construir(self, tipo)
	return l


## La primera vez que llegas a un lugar, su nombre en grande (y queda marcado en el mapa).
func _descubrir_lugares() -> void:
	for z in get_tree().get_nodes_in_group("zonas_radiactivas"):
		var clave_z: String = "zona_" + z.tipo
		if not clave_z in vinetas_vistas and z.cerca(jugador.global_position):
			vinetas_vistas.append(clave_z)
			hud.rotulo(z.nombre(), z.DATOS[z.tipo]["frase"], 3.5, false)
	for t in get_tree().get_nodes_in_group("territorios"):
		var clave_t: String = "territorio_" + t.id
		if not clave_t in vinetas_vistas and t.cerca(jugador.global_position):
			vinetas_vistas.append(clave_t)
			hud.rotulo("TERRITORY OF " + t.nombre().to_upper(), t.datos["frase"], 3.5, false)
	for r in get_tree().get_nodes_in_group("refugios"):  # P3-51
		var clave_r: String = "refugio_" + r.dueno_nombre
		if not clave_r in vinetas_vistas and r.cerca(jugador.global_position):
			vinetas_vistas.append(clave_r)
			hud.rotulo(r.nombre(), "Someone lives here. They have a chest... and they don't like thieves.", 3.5, false)
	for a in get_tree().get_nodes_in_group("aldeas"):  # AL-01
		if not "aldea_" + a.id in vinetas_vistas and a.cerca(jugador.global_position):
			vinetas_vistas.append("aldea_" + a.id)
			hud.rotulo(a.nombre().to_upper(), a.datos["frase"], 3.5, false)
	for lugar in get_tree().get_nodes_in_group("lugares"):
		var clave: String = "lugar_" + lugar.tipo
		if not clave in vinetas_vistas and lugar.cerca(jugador.global_position):
			vinetas_vistas.append(clave)
			hud.rotulo(lugar.nombre(), lugar.DATOS[lugar.tipo]["frase"], 3.5, false)


## Una persona viva por el campo (la llama el mundo grande). Usa los datos de la lista.
func crear_superviviente_campo(pos: Vector3, rnd: RandomNumberGenerator) -> Node3D:
	if Red.es_cliente() or not con_gente:
		return null
	var datos = load("res://datos/supervivientes.gd")
	var usados := []
	for s in get_tree().get_nodes_in_group("supervivientes"):
		usados.append(s.nombre)
	var libres := []
	for persona in datos.LISTA:
		if not persona["nombre"] in usados and not persona.get("refugio", false):  # (los del refugio viven allí)
			libres.append(persona)
	if libres.is_empty():
		return null
	var persona: Dictionary = libres[rnd.randi() % libres.size()]
	var s := CharacterBody3D.new()
	s.set_script(load("res://scripts/3d/superviviente_3d.gd"))
	s.position = pos
	s.mundo = self
	s.jugador = jugador
	s.nombre = persona["nombre"]
	s.ropa = persona["ropa"]
	s.pantalon = persona["pantalon"]
	s.sin_gafas = not persona["gafas"]
	s.frases = persona["frases"]
	add_child(s)
	return s


## Partida nueva con intro: llegas en bici eléctrica por un sendero del bosque hasta la fábrica.
func _empezar_intro() -> void:
	intro_activa = true
	var g: Vector3 = fabrica.entrada()
	var cz: float = g.z + 2.5
	var puntos := PackedVector2Array([Vector2(g.x - 390, cz - 30), Vector2(g.x - 300, cz - 44), Vector2(g.x - 215, cz - 30),
		Vector2(g.x - 140, cz - 36), Vector2(g.x - 75, cz - 14), Vector2(g.x - 40, cz - 1), Vector2(g.x, cz - 1)])
	mundo_grande.poner_camino(puntos)
	bici = CharacterBody3D.new()
	bici.set_script(load("res://scripts/3d/bici_3d.gd"))
	bici.name = "bici_intro"
	# La eléctrica con la que empiezas: casi nueva, con un tercio de batería (unos 7 minutos pedaleando)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla_mapa * 613 + 7
	bici.tipo = "ebike"
	bici.color_cuadro = bici.color_al_azar(rnd)
	bici.desgaste = 0.12
	add_child(bici)
	bici.global_position = Vector3(puntos[0].x, 0, puntos[0].y)
	bici.rotation.y = atan2(-(puntos[1].x - puntos[0].x), -(puntos[1].y - puntos[0].y))
	bici.bateria = 100.0 / 3.0
	jugador.global_position = bici.global_position
	subir_a_bici(bici)
	reloj.minutos = 19 * 60  # atardecer, como en el cómic
	_colocar_camara(10.0)  # la cámara salta a la bici (no viene volando desde el barrio)
	if hud.get("pistas"):
		mostrar_mensaje("Follow the trail.", 5.0)  # las teclas de pedalear salen como pistas
	else:
		mostrar_mensaje("W: pedal  ·  A/D: steer  ·  S: brake  ·  V: first person.  Follow the trail.", 6.0)


func subir_a_bici(b: Node3D) -> void:
	var pega: String = Red.extra.bicis.pega(b) if Red.activa() else ""
	if pega != "":
		mostrar_mensaje(pega, 2.0)
		return
	if b.has_method("levantar"):
		b.levantar()  # si estaba tirada en el suelo
	_guardar_arma_al_montar()
	_guardar_celular()
	bici_actual = b
	b.conducido = true
	b.remove_from_group("interactuables")
	jugador.puede_moverse = false
	jugador.set_physics_process(false)
	jugador.collision_layer = 0
	jugador.collision_mask = 0
	jugador.velocity = Vector3.ZERO
	jugador.polvo.emitting = false
	if b.tipo == "ebike" and b.bateria <= 0.0:
		mostrar_mensaje("The bike's battery is dead: you'll have to pedal on your own (slow)", 2.5)


## Motos, bicis, remos: hacen falta las dos manos, así que el arma se guarda sola (27/12/2026).
func _guardar_arma_al_montar() -> void:
	if arsenal and arsenal.en_mano != "":
		arsenal.guardar_arma()
	elif lleva_pistola:
		alternar_pistola()


## Al subirte a la bici o al coche, Guido guarda el celular: apaga su linterna (si no, se mezclaba con
## el faro de la bici) y lo cierra si lo estabas mirando. Para volver a alumbrar al bajarte: L.
func _guardar_celular() -> void:
	if movil == null:
		return
	if bool(movil.get("luz_encendida")):
		movil.alternar_luz()
	if movil.abierto:
		movil.alternar()
	lleva_linterna = false
	jugador.alumbra_celular = false
	jugador.mira_celular = false


func bajar_de_bici() -> void:
	var b := bici_actual
	var lado: Vector3 = b.global_transform.basis.x
	var largo: Vector3 = b.global_transform.basis.z
	var sitio: Vector3 = b.global_position + lado * 0.9
	# El primer hueco que esté libre de verdad: a los lados, atrás o adelante (nunca dentro de una pared)
	for d: Vector3 in [lado * 0.9, -lado * 0.9, largo * 1.4, lado * 0.8 + largo, -lado * 0.8 + largo, -largo * 1.5, lado * 1.4, -lado * 1.4]:
		if _hay_sitio(b.global_position + d) and not _pared_entre(b.global_position, b.global_position + d):
			sitio = b.global_position + d
			break
	b.conducido = false
	b.velocidad = 0.0
	b.vel = Vector3.ZERO
	b.add_to_group("interactuables")
	bici_actual = null
	_pegar_dibujo(null, false)
	jugador.global_position = Vector3(sitio.x, 0, sitio.z)
	jugador.puede_moverse = true
	jugador.set_physics_process(true)
	jugador.collision_layer = 1
	jugador.collision_mask = jugador.MASCARA
	jugador.modelo.rotation.z = 0.0
	jugador.modelo.rotation.x = 0.0


## Cada fotograma montado en la bici: el muñeco va sentado y pedaleando; E para bajarse.
func _en_bici(delta: float) -> void:
	var b := bici_actual
	jugador.global_position = b.global_position
	_pegar_dibujo(b, false)
	jugador.mirando = b.rotation.y
	jugador.modelo.rotation.y = b.rotation.y
	jugador.modelo.rotation.z = b.rotation.z
	jugador.modelo.rotation.x = b.rotation.x
	jugador.postura_bici(delta, b)
	b.factor_luz = jugador.factor_luz
	var texto := "E: get off  ·  W: pedal  ·  S: brake  ·  A/D: steer"  # (la batería: iconito arriba)
	if b.tipo == "ebike" and b.bateria <= 0.0:
		texto = "No battery: pedalling on your own (slow).  E: get off"
	if hud.get("pistas"):
		_poner_pistas(_pistas_en_bici(b), delta)
	else:
		hud.poner_aviso(texto, delta)
	if Input.is_action_just_pressed("vista"):
		cambiar_vista()
	# Intro: al llegar a la fábrica, la batería se agota del todo
	if intro_activa and fabrica and not _llegada and b.global_position.distance_to(fabrica.entrada()) < 24.0:
		_llegada = true
		b.bateria = 0.0
		mostrar_mensaje("The bike's battery has died... right in front of a factory.", 3.0)
	if b.tipo == "ebike" and b.bateria <= 0.0 and not _sin_bateria_avisado and not _llegada:
		_sin_bateria_avisado = true
		mostrar_mensaje("The battery's dead: from now on it's all leg power (slow and heavy).", 3.0)
	if _llegada and intro_activa and absf(b.velocidad) < 0.3:
		intro_activa = false
		bajar_de_bici()
		mostrar_vineta("fabrica")
		return
	if Input.is_action_just_pressed("interactuar"):
		subir_bajar.pedir_bajar(b)


## Viñeta de cómic la primera vez que descubres un sitio (ver datos/vinetas.gd).
func mostrar_vineta(clave: String) -> void:
	if clave in vinetas_vistas:
		return
	vinetas_vistas.append(clave)
	var v := CanvasLayer.new()
	v.set_script(load("res://scripts/vineta.gd"))
	v.add_to_group("vinetas")  # (mientras está abierta se suelta el ratón)
	add_child(v)
	v.abrir(clave)
	if clave == "fabrica" and tutorial_paso < 0:
		v.terminada.connect(func(): empezar_tutorial(0))


func empezar_tutorial(desde: int) -> void:
	if tutorial:
		tutorial.queue_free()
	tutorial = CanvasLayer.new()
	tutorial.set_script(load("res://scripts/tutorial.gd"))
	add_child(tutorial)
	tutorial.empezar(self, desde)
	tutorial_paso = desde
	tutorial.terminado.connect(func(): tutorial_paso = 99)


## Primera persona en la bici: los ojos sobre el manillar y las manos en los puños.
## Interruptor "bici_suelo": en primera persona, en suelo liso (asfalto, vereda, piso) la cabeza no sigue
## los temblores chiquitos de la bici: el cabeceo y el ladeo se suavizan (como un amortiguador, ~0,15 s).
## En pasto, tierra o grava (rugosidad 1) va tal cual, como antes. El giro (hacia dónde mira) no se toca.
var _bici_cabeceo := 0.0
var _bici_ladeo := 0.0
var _bici_suave_de: Node3D = null


func _bici_sin_traqueteo(b: Node3D, t: Transform3D) -> Transform3D:
	var e := t.basis.get_euler()  # (cabeceo, giro, ladeo)
	var delta := get_process_delta_time()
	if _bici_suave_de != b:
		_bici_suave_de = b
		_bici_cabeceo = e.x
		_bici_ladeo = e.z
	var k := 1.0 - exp(-7.0 * delta)
	_bici_cabeceo = lerp_angle(_bici_cabeceo, e.x, k)
	_bici_ladeo = lerp_angle(_bici_ladeo, e.z, k)
	var r: float = b.rugosidad
	var cabeceo := lerp_angle(_bici_cabeceo, e.x, r)
	var ladeo := lerp_angle(_bici_ladeo, e.z, r)
	return Transform3D(Basis.from_euler(Vector3(cabeceo, e.y, ladeo)), t.origin)


func _camara_bici() -> void:
	_destapar_manos()
	var b := bici_actual
	var t: Transform3D = _visual(b, b.global_transform)
	if Fisica.on("bici"):
		# Física nueva: la cabeza acompaña la inclinación (a medias, para no marear) y sube
		# y baja un poquito con cada pedalada
		var vaiven: float = sin(b.fase_pedal * 2.0) * 0.012 * clampf(absf(b.velocidad) / 3.0, 0.0, 1.0)
		if Fisica.on("bici_suelo"):
			t = _bici_sin_traqueteo(b, t)
			vaiven *= lerpf(0.2, 1.0, b.rugosidad)
		camara.global_position = t * (b.ojos + Vector3(0, vaiven, 0))
		var arriba: Vector3 = Vector3.UP.slerp(t.basis.y, 0.45)
		camara.look_at(camara.global_position + t.basis * Vector3(0.0, -0.5, -1.0), arriba)
	else:
		camara.global_position = t * b.ojos
		camara.look_at(camara.global_position + t.basis * Vector3(0.0, -0.5, -1.0))
	camara.fov = Ajustes.fov
	brazos_fp.visible = not supervivencia.esta_muerto
	brazos_fp.position = Vector3.ZERO
	brazos_fp.rotation = Vector3.ZERO
	_manos_sueltas(false)
	for p in [pose_pistola, pose_linterna, pose_movil, pose_pala]:
		if p:
			p.visible = false
	pistola_fp.visible = false
	linterna_fp.visible = false
	movil_fp.visible = false
	brazo_der_fp.visible = true
	brazo_izq_fp.visible = true
	luz_brazos.light_energy = 0.15 + jugador.factor_luz * 0.4
	if _manos_fp_son_nuevas():
		if arsenal:
			arsenal.esconder_fp()
		manos_conducir.bici(_visual(b, b.manillar.global_transform), b.puno_manillar, camara.global_transform)
		return
	var a_camara: Transform3D = camara.global_transform.affine_inverse() * _visual(b, b.manillar.global_transform)
	for lado in [-1, 1]:
		var puno: Vector3 = a_camara * (b.puno_manillar * Vector3(lado, 1, 1))
		var hombro := Vector3(lado * 0.22, -0.45, 0.1)
		var brazo: Node3D = brazo_der_fp if lado > 0 else brazo_izq_fp
		_poner_brazo(brazo, puno, puno - hombro, lado * 0.25)


## Coloca un brazo para que la mano (el centro del puño) quede en "mano", con el antebrazo
## apuntando en "direccion" y la mano girada "giro" radianes sobre el antebrazo.
func _poner_brazo(brazo: Node3D, mano: Vector3, direccion: Vector3, giro: float) -> void:
	var dir := direccion.normalized()
	var base := Basis.looking_at(dir, Vector3.UP)
	base = Basis(dir, giro) * base
	brazo.transform = Transform3D(base, mano - base * Vector3(0, -0.03, -0.335))


## DOS MANOS Y NADA MÁS (30/12/2026). Cada cosa de primera persona trae sus propios brazos; aquí se decide
## cuál se ve de cada lado: el primero de la lista que esté a la vista. Los demás se esconden este fotograma.
var _manos_tapadas: Array[Node3D] = []


func manos_fp(lado: String) -> Array:
	var lista := []
	var vicios := modulo("vicios")
	if vicios and vicios._fp:
		lista.append(vicios._fp.izq if lado == "Izq" else vicios._fp.der)
	if lado == "Izq":
		lista.append(pose_movil)   # (con el teléfono: no se queda flotando sin mano)
	if arsenal:
		lista.append(arsenal._izq if lado == "Izq" else arsenal._der)
	if manos_fp_nuevas and _manos_fp_son_nuevas():
		for pose in ["Pose_Pala", "Pose_Pistola", "Pose_Linterna"]:
			lista.append(manos_fp_nuevas.manos.get(pose + "/" + lado))
	lista.append(brazo_izq_fp if lado == "Izq" else brazo_der_fp)
	return lista.filter(func(n): return n != null)


func _destapar_manos() -> void:
	for n in _manos_tapadas:
		if is_instance_valid(n):
			n.visible = true
	_manos_tapadas.clear()


func repartir_manos_fp() -> void:
	_destapar_manos()
	for lado in ["Izq", "Der"]:
		var hay := false
		for n: Node3D in manos_fp(lado):
			if not n.is_visible_in_tree():
				continue
			if hay:
				n.visible = false
				_manos_tapadas.append(n)
			hay = true


func izquierda_con_vicio() -> bool:
	var vicios := modulo("vicios")
	return vicios != null and vicios.izquierda_ocupada()


## La izquierda está llevando el cigarrillo a los labios para quedar libre.
func suelta_el_cigarro() -> bool:
	var vicios := modulo("vicios")
	return izquierda_con_vicio() and not vicios.bebiendo() and vicios.yo.en_labios and _sacar_movil <= 0.0


func _mover_brazos_fp() -> void:
	_destapar_manos()
	var delta := get_process_delta_time()
	var anda := clampf(Vector2(jugador.velocity.x, jugador.velocity.z).length() / 4.0, 0.0, 1.0)
	var corre := 1.0 if jugador.modo == "correr" else 0.0
	_tiempo_brazos += delta
	# Balanceo al andar (en forma de 8), respiración en reposo y retraso al girar
	var paso: float = jugador.fase_paso
	var bob := Vector3(sin(paso) * 0.014, -absf(cos(paso)) * 0.018, 0) * anda * (1.0 + corre * 0.8)
	var respira := Vector3(0, sin(_tiempo_brazos * 1.6) * 0.004, 0) * (1.0 - anda)
	var giro_vista: float = wrapf(jugador.mirando - _mirando_antes, -PI, PI) / maxf(delta, 0.001)
	_mirando_antes = jugador.mirando
	_inercia_brazos = lerpf(_inercia_brazos, clampf(giro_vista * 0.012, -0.05, 0.05), 1.0 - exp(-10.0 * delta))
	if Fisica.on("brazos_peso"):
		# Brazos con peso (scripts/3d/peso_brazos.gd); al apuntar con la pistola, la mitad
		_peso_brazos.avanzar(delta, jugador, mirada_vertical, _ojos_fp)
		var apuntando := clampf(jugador.tiempo_disparo / 0.15, 0.0, 1.0)
		brazos_fp.transform = _peso_brazos.transformada(lerpf(1.0, 0.5, apuntando))
	else:
		brazos_fp.rotation = Vector3.ZERO
		brazos_fp.position = bob + respira + Vector3(_inercia_brazos, 0, 0)
		brazos_fp.rotation.z = _inercia_brazos * 0.8
	# Sacar y guardar: las manos suben desde abajo de la pantalla
	var con_pistola := lleva_pistola
	var con_linterna := false  # la linterna vieja ya no existe: la luz es la del celular
	_sacar_pistola = move_toward(_sacar_pistola, 1.0 if con_pistola else 0.0, delta * 4.0)
	var con_movil: bool = movil.abierto
	# Modo linterna: el celular cerrado con su luz prendida; Guido lo saca solo para alumbrar
	# (si tiene las dos manos ocupadas, la luz sale de ahí, sin sacar el teléfono)
	# (con un arma de una mano, el celular alumbra en la izquierda y se dispara con la derecha)
	var alumbra: bool = lleva_linterna and not con_movil and _mano_libre_para_alumbrar()
	# Para beber guarda el teléfono un momento; y no lo saca hasta que la mano suelta lo que tenía
	var con_vicio := izquierda_con_vicio()
	if modulo("vicios") and modulo("vicios").bebiendo():
		alumbra = false
	var saca_movil: bool = (con_movil or alumbra) and not (con_vicio and _sacar_movil <= 0.0)
	_sacar_movil = move_toward(_sacar_movil, 1.0 if saca_movil else 0.0, delta * 3.5)
	# La izquierda ya tiene algo (teléfono, cigarrillo, botella o vaso): el arma, con la derecha sola
	var izq_ocupada: bool = con_vicio or alumbra or _sacar_movil > 0.0
	var una_mano: bool = izq_ocupada and (lleva_pistola or (arsenal != null and arsenal.en_mano != ""))
	_leer_movil = move_toward(_leer_movil, 1.0 if con_movil else 0.0, delta * 3.5)
	_sacar_linterna = move_toward(_sacar_linterna, 1.0 if con_linterna else 0.0, delta * 4.0)
	var baja_d := Vector3(0, -0.35, 0.1) * (1.0 - ease(_sacar_pistola, 0.5))
	var baja_i := Vector3(0, -0.35, 0.1) * (1.0 - ease(maxf(_sacar_pistola, _sacar_linterna), 0.5))
	# Golpe (F) o martillazos: el puño derecho sale hacia delante
	var golpe: float = sin(clampf(1.0 - jugador.tiempo_golpe / jugador.dura_golpe, 0.0, 1.0) * PI) if jugador.tiempo_golpe > 0.0 else 0.0
	# Disparo: la pistola da un culatazo hacia arriba
	_patada_fp = lerpf(_patada_fp, jugador.golpe_arma * (1.3 if una_mano else 1.0), 1.0 - exp(-40.0 * delta))
	var retroceso := _patada_fp
	_apunta_fp = lerpf(_apunta_fp, clampf(jugador.tiempo_disparo / 0.15, 0.0, 1.0), 1.0 - exp(-16.0 * delta))
	var apunta := _apunta_fp
	_sacar_pala = move_toward(_sacar_pala, 1.0 if lleva_pala else 0.0, delta * 3.5)
	var pala_en_mano := _sacar_pala > 0.0 and _sacar_movil < 0.5
	var pistola_en_mano := _sacar_pistola > 0.0 and golpe <= 0.01 and _leer_movil < 0.5 and not pala_en_mano \
			and (alumbra or _sacar_movil < 0.5)
	# Los brazos viejos solo para el puñetazo (con la pala se golpea con la pala)
	var punetazo := golpe > 0.01 and not pala_en_mano
	var manos_libres := Fisica.on("andar_natural") and _manos_fp_son_nuevas()
	if _manos_fp_son_nuevas():
		_manos_sueltas(true, _manos_andando.pose(punetazo) if manos_libres else "puno")
	else:
		puno_der_fp.visible = punetazo
		agarre_der_fp.visible = false
	brazo_der_fp.visible = punetazo
	brazo_izq_fp.visible = false
	movil_fp.visible = false
	pistola_fp.visible = false
	linterna_fp.visible = false
	if brazo_der_fp.visible:
		var mano_d := Vector3(0.19, -0.3, -0.44).lerp(Vector3(0.05, -0.14, -0.66), golpe)
		_poner_brazo(brazo_der_fp, mano_d, Vector3(-0.3, 0.55, -1).lerp(Vector3(-0.1, 0.15, -1), golpe), lerpf(0.8, 0.3, golpe))
	# Pistola con las dos manos (si sacas el móvil, la bajas)
	pose_pistola.visible = pistola_en_mano
	if pistola_en_mano:
		var fuera := 1.0 - _sacar_pistola
		# Al apuntar sube hacia el centro de la pantalla; al disparar, culatazo hacia arriba y atrás
		var mover := Vector3(0.01, 0.03, -0.11).lerp(Vector3(-0.07, 0.085, -0.07), apunta) + Vector3(0, 0.008, 0.045) * retroceso
		# Recargando, el arma baja y se ladea para cambiar el cargador
		var recarga: float = disparos.arma.bajada_recarga()
		mover += Vector3(-0.02, -0.13, 0.03) * recarga
		if una_mano:
			mover += Vector3(0.05, -0.01, 0.0)  # cada mano a su lado
		_poner_pose(pose_pistola, fuera, mover, Vector3(0.12 + 0.14 * retroceso + 0.35 * recarga, lerpf(0.12, 0.03, apunta), lerpf(-0.08, 0.0, apunta) + 0.5 * recarga))
		_mano_izq_del_arma(not una_mano)
	# Pala con las dos manos: al golpear o cavar, la hoja sale hacia delante y abajo
	if pose_pala:
		pose_pala.visible = pala_en_mano
		if pala_en_mano:
			var mover := Vector3(-0.04, -0.06, -0.2) * golpe + Vector3(0.02, -0.02, 0.02)
			_poner_pose(pose_pala, 1.0 - _sacar_pala, mover, Vector3(-0.3 - 0.6 * golpe, 0.1 * golpe, 0.15 * golpe))
	# Linterna en la izquierda (si llevas la pistola o la pala, la izquierda está ocupada: la luz sale de ahí)
	var linterna_en_mano := _sacar_linterna > 0.0 and not pistola_en_mano and not pala_en_mano and _sacar_movil <= 0.0
	pose_linterna.visible = linterna_en_mano
	if linterna_en_mano:
		_poner_pose(pose_linterna, 1.0 - _sacar_linterna, POS_LINTERNA_FIJA, GIRO_LINTERNA_FIJA)
		_fijar_a_camara(pose_linterna, 0.6)  # con algo de peso, pero el haz sigue a la mirada
	# Móvil: la izquierda lo sube delante de la cara
	pose_movil.visible = _sacar_movil > 0.0
	if pose_movil.visible:
		_poner_pose(pose_movil, 1.0 - _sacar_movil, POS_MOVIL_FIJO)
		# Leyendo, se mueve poco (la pantalla se tiene que leer); con la linterna, algo más
		_fijar_a_camara(pose_movil, 0.2 if con_movil else 0.45)
		var ancla_m := pose_movil.find_child("Ancla_Movil", false, false)
		# La pantalla se sigue dibujando con el celular en la mano (también alumbrando)
		var pant: SubViewport = movil.get("pantalla_3d")
		if pant and pant.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
			pant.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		if ancla_m:
			ancla_m.visible = true   # la pantalla sigue encendida también alumbrando (en primera persona se ve en la mano)
		if manos_fp_nuevas and Ajustes.manos_nuevas:   # alumbrando (no leyendo), lo baja y lo apunta
			manos_fp_nuevas.movil_con_luz(not con_movil, get_process_delta_time())
		# Corriendo con la linterna, el brazo se balancea y la luz apunta para cualquier lado;
		# al volver a caminar se estabiliza
		_baile_luz = move_toward(_baile_luz, 1.0 if alumbra and jugador.modo == "correr" else 0.0, delta * 2.5)
		if _baile_luz > 0.0:
			var f: float = jugador.fase_paso
			var e := ease(_baile_luz, -1.6)
			var giro := Vector3(sin(f) * 0.22 + sin(f * 0.37) * 0.18, sin(f * 0.5 + 1.0) * 0.28, sin(f) * 0.16) * e * BAILE_FP
			var mover := Vector3(sin(f) * 0.035, -absf(cos(f)) * 0.05, cos(f) * 0.03) * e * BAILE_FP
			pose_movil.transform = Transform3D(Basis.from_euler(giro), mover) * pose_movil.transform
	# Luz de los brazos: la misma que da el personaje (de noche) y algo de día
	luz_brazos.light_energy = 0.15 + jugador.factor_luz * 0.55 + (0.35 if lleva_linterna else 0.0)
	if arsenal:
		arsenal.mover_fp(golpe, retroceso, apunta, una_mano)
	# Manos vacías: asoman apenas y se balancean al andar
	if manos_libres:
		var vicios := modulo("vicios")
		var fumando: bool = vicios != null and vicios._fp != null and vicios._fp.visible
		var vacias: bool = not pistola_en_mano and not pala_en_mano and not linterna_en_mano and not pose_movil.visible \
				and not fumando and jugador.modo != "trepar" and (arsenal == null or arsenal.en_mano == "") \
				and (modulo("cargar") == null or modulo("cargar").llevo() == null)  # con alguien al hombro, no
		_manos_andando.mover(self, delta, vacias, punetazo)
	repartir_manos_fp()


## ¿Le queda una mano para el celular? Con las manos vacías, o con un arma de una mano.
func _mano_libre_para_alumbrar() -> bool:
	return not lleva_pala and (not lleva_pistola or disparos.libre_la_izquierda()) and not (arsenal and arsenal.dos_manos())


## La mano que sujeta el arma por debajo se esconde si está ocupada con el celular.
func _mano_izq_del_arma(se_ve: bool) -> void:
	var izq = manos_fp_nuevas.manos.get("Pose_Pistola/Izq") if manos_fp_nuevas and _manos_fp_son_nuevas() else null
	if izq:
		izq.visible = se_ve


func _crear_poses_fp() -> void:
	var escena: PackedScene = load("res://assets/personaje/manos_fp.glb")
	if escena == null:
		return
	var raiz: Node3D = escena.instantiate()
	brazos_fp.add_child(raiz)
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.mesh = mallas_manos_caricatura.get(str(mi.name), mi.mesh)
		mi.layers = CAPA_BRAZOS_FP
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s) as BaseMaterial3D
			if m and m.resource_name == "Piel":
				m.vertex_color_use_as_albedo = true
				m.vertex_color_is_srgb = false
			elif m and m.resource_name == "CristalLinterna":
				m.emission_enabled = true
				m.emission = Color(1, 0.95, 0.8)
				m.emission_energy_multiplier = 3.0
	pose_pistola = raiz.find_child("Pose_Pistola", true, false)
	pose_linterna = raiz.find_child("Pose_Linterna", true, false)
	pose_movil = raiz.find_child("Pose_Movil", true, false)
	pose_pala = raiz.find_child("Pose_Pala", true, false)
	for p in [pose_pistola, pose_linterna, pose_movil, pose_pala]:
		_base_poses[p] = p.transform
		p.visible = false
	# Fijar calcomanías y ropa en la postura de uso, no durante la transición.
	_poner_pose(pose_linterna, 0.0, POS_LINTERNA_FIJA, GIRO_LINTERNA_FIJA)
	GUIDO_TINTA_FP.aplicar(pose_linterna, camara, CAPA_BRAZOS_FP, false)
	pose_linterna.transform = _base_poses[pose_linterna]
	_poner_pose(pose_movil, 0.0, POS_MOVIL_FIJO)
	GUIDO_TINTA_FP.aplicar(pose_movil, camara, CAPA_BRAZOS_FP, true)
	pose_movil.transform = _base_poses[pose_movil]
	boca_fp = raiz.find_child("Ancla_Boca", true, false)
	foco_fp = raiz.find_child("Ancla_Foco", true, false)
	_pantalla_en_movil(raiz.find_child("Ancla_Movil", true, false))


## La pantalla del móvil (el mismo dibujo del móvil de siempre) pegada a la cara del móvil 3D.
func _pantalla_en_movil(ancla: Node3D) -> void:
	var cara := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.047, 0.099)
	cara.mesh = quad
	cara.position = Vector3(0, 0, 0.0012)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = movil.pantalla_3d.get_texture()
	_mats_pantalla_movil.append(mat)
	cara.material_override = mat
	cara.layers = CAPA_BRAZOS_FP
	ancla.add_child(cara)


## Las poses de linterna y móvil acompañan a la cámara (con solo una parte del peso de los brazos).
## El resto de los brazos sigue animándose y no se modifica el gesto de sacar/guardar.
## "peso" (0..1): cuánto del peso de los brazos (peso_brazos.gd) conserva; 0 = quieta del todo.
func _fijar_a_camara(pose: Node3D, peso := 0.0) -> void:
	var padre := pose.get_parent_node_3d()
	var base := brazos_fp.global_transform.affine_inverse() * padre.global_transform
	var actual := camara.global_transform.affine_inverse() * padre.global_transform
	var parte: Transform3D = _peso_brazos.transformada(peso) if Fisica.on("brazos_peso") and peso > 0.0 else Transform3D.IDENTITY
	pose.transform = actual.affine_inverse() * parte * base * pose.transform


## Coloca una pose: "fuera" 0..1 (1 = guardada, abajo y girada), más un desplazamiento y un giro.
func _poner_pose(pose: Node3D, fuera: float, mover := Vector3.ZERO, girar := Vector3.ZERO) -> void:
	var base: Transform3D = _base_poses[pose]
	var e := ease(fuera, 1.8)
	var giro := Basis.from_euler(girar + Vector3(-0.9 * e, 0, 0.25 * e))
	pose.transform = Transform3D(giro * base.basis, base.origin + mover + Vector3(0.03 * e, -0.32 * e, 0.08 * e))


## Linterna de mano: un tubo negro con el cristal que brilla cuando está encendida.
func _crear_linterna_fp() -> Node3D:
	var l := Node3D.new()
	var goma := Atrezo.color(Color(0.06, 0.06, 0.065), 0.6)
	var aluminio := Atrezo.color(Color(0.25, 0.25, 0.27), 0.35, 0.7)
	var piezas := [
		Atrezo.cilindro(l, 0.016, 0.016, 0.15, Vector3(0, 0, -0.03), goma, Vector3(PI / 2, 0, 0)),
		Atrezo.cilindro(l, 0.024, 0.017, 0.05, Vector3(0, 0, -0.125), aluminio, Vector3(PI / 2, 0, 0)),
	]
	cristal_linterna = StandardMaterial3D.new()
	cristal_linterna.albedo_color = Color(1, 0.97, 0.85)
	cristal_linterna.emission_enabled = true
	cristal_linterna.emission = Color(1, 0.95, 0.8)
	cristal_linterna.emission_energy_multiplier = 4.0
	piezas.append(Atrezo.cilindro(l, 0.021, 0.021, 0.004, Vector3(0, 0, -0.151), cristal_linterna, Vector3(PI / 2, 0, 0)))
	for pieza in piezas:
		pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pieza.layers = CAPA_BRAZOS_FP
	return l


## Crea el celular: el nuevo (scripts/celular/celular.gd) o el móvil viejo, según el interruptor de F2.
func _crear_movil() -> void:
	movil = CanvasLayer.new()
	movil.name = "Movil"
	movil.set_script(load("res://scripts/celular/celular.gd" if Ajustes.celular_nuevo else "res://scripts/movil.gd"))
	movil.set("mundo", self)
	movil.reloj = reloj
	movil.clima = clima
	add_child(movil)
	if movil.has_method("cargar"):
		movil.cargar(datos_cargados.get("celular", {}))


## (Menú F2) Cambia entre el celular nuevo y el móvil viejo en plena partida.
var _celular_guardado := {}  # (al pasar al viejo y volver, el nuevo recupera su batería y mensajes)
func cambiar_movil() -> void:
	if movil.has_method("guardar"):
		_celular_guardado = movil.guardar()
	if movil.get("escribiendo"):
		movil._terminar_texto(false)
	movil.name = "MovilViejo"
	movil.queue_free()
	_crear_movil()
	if not _celular_guardado.is_empty() and movil.has_method("cargar"):
		movil.cargar(_celular_guardado)
	for mat in _mats_pantalla_movil:
		mat.albedo_texture = movil.pantalla_3d.get_texture()


## Móvil 3D de la mano: carcasa gris, botones y la pantalla que dibuja el móvil de verdad (scripts/movil.gd).
func _crear_movil_fp() -> Node3D:
	var m := Node3D.new()
	var carcasa := Atrezo.color(Color(0.2, 0.24, 0.3), 0.45, 0.2)
	var piezas := [Atrezo.caja(m, Vector3(0.05, 0.105, 0.016), Vector3(0, 0, -0.008), carcasa)]
	var cara := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.0475, 0.1)
	cara.mesh = quad
	cara.position = Vector3(0, 0, 0.0005)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # se lee bien aunque sea de noche
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = movil.pantalla_3d.get_texture()
	_mats_pantalla_movil.append(mat)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	cara.material_override = mat
	m.add_child(cara)
	piezas.append(cara)
	for pieza in piezas:
		pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pieza.layers = CAPA_BRAZOS_FP
	m.visible = false
	return m


## El foco de la linterna (tecla L): en primera persona sale de la linterna de la mano;
## desde arriba, de la mano del personaje hacia donde mira.
func _crear_foco() -> void:
	foco = SpotLight3D.new()
	EstiloLuces.linterna(foco)  # alcance, fuerza y haz en la bruma según "luces nuevas"
	foco.light_color = Color(1.0, 0.95, 0.85)
	foco.shadow_enabled = true
	foco.light_cull_mask = 0xFFFFF & ~CAPA_BRAZOS_FP
	# Ni la mano, ni la linterna, ni el cuerpo de Guido (capa 2) tapan su propia luz
	foco.shadow_caster_mask = 0xFFFFF & ~CAPA_BRAZOS_FP & ~(1 << 1)
	foco.visible = false
	add_child(foco)


func _mover_foco() -> void:
	foco.visible = false  # la linterna vieja ya no se usa: la única luz es la del celular (celular.gd)
	if not foco.visible:
		return
	if primera_persona and pose_linterna and (pose_linterna.visible or pose_pistola.visible):
		# La luz sale de la linterna (o de la pistola) y apunta adonde miras
		var desde: Vector3 = (foco_fp if pose_linterna.visible else boca_fp).global_position
		foco.global_position = desde
		foco.look_at(camara.global_position - camara.global_basis.z * 12.0)
	else:
		var delante := Vector3(-sin(jugador.mirando), 0, -cos(jugador.mirando))
		var desde := jugador.global_position + Vector3(0, 1.25, 0) + delante * 0.4
		foco.global_position = desde
		foco.look_at(desde + delante + Vector3(0, -0.18, 0))


func pistola_robada() -> bool:
	return modulo("astucia") != null and modulo("astucia").pistola_robada


func alternar_pistola() -> void:
	if not lleva_pistola and pistola_robada():
		mostrar_mensaje("They stole your pistol: go get it back", 2.0)
		return
	if arsenal:
		arsenal.guardar_arma(true)
	lleva_pistola = not lleva_pistola
	sonar_mano("equipo/hebilla" if lleva_pistola else "equipo/tela", -9.0, 1.1)
	jugador.lleva_pistola = lleva_pistola
	if lleva_pistola and lleva_pala:
		lleva_pala = false  # no se pueden llevar las dos: guardas la pala
		jugador.lleva_pala = false
	if hud.get("pistas"):  # HUD nuevo: la tecla de disparar sale como pista
		mostrar_mensaje("You draw the pistol" if lleva_pistola else "You put the pistol away", 1.5)
	else:
		mostrar_mensaje("You draw the pistol (K: shoot)" if lleva_pistola else "You put the pistol away", 1.5)


## Tecla 1: pasa solo por las armas de fuego que llevas (pistola → escopeta → Mosin → AK → guardada).
## La rueda, la 8 y R1 pasan por todo lo demás también.
func siguiente_de_fuego() -> void:
	if arsenal == null or not (lleva_pistola or arsenal.en_mano != ""):
		alternar_pistola()
		return
	var fila := [] if pistola_robada() else ["pistola"]
	for clave in arsenal.ORDEN:
		if Armas.es_fuego(clave) and arsenal.tiene(clave):
			fila.append(clave)
	var va: int = fila.find(arsenal.en_mano if arsenal.en_mano != "" else "pistola") + 1
	if va == 0:  # con un arma de golpe en la mano: saca la pistola
		alternar_pistola()
	elif va < fila.size():
		if lleva_pistola and arsenal.en_mano == "":
			lleva_pistola = false
			jugador.lleva_pistola = false
		arsenal.equipar(fila[va])
	elif arsenal.en_mano != "":
		arsenal.guardar_arma()
	else:
		alternar_pistola()


## R1 del mando: va rotando nada → pistola → pala → nada (si no tienes pala, de la pistola a nada).
func cambiar_arma() -> void:
	if arsenal and arsenal.siguiente():
		return
	if lleva_pala:
		alternar_pala()  # guardar la pala: manos vacías
	elif lleva_pistola:
		if mochila.cantidad("Diglater Shovel") >= 1:
			alternar_pala()  # saca la pala (y guarda la pistola)
		else:
			alternar_pistola()
	elif ARMA_DE_PRUEBAS and not pistola_robada():
		alternar_pistola()
	elif mochila.cantidad("Diglater Shovel") >= 1:
		alternar_pala()


## Tecla 2: sacar o guardar la pala (si la llevas en la mochila).
## Con la pala en la mano golpeas más fuerte y más lejos (F), y es con lo que se cava.
func alternar_pala() -> void:
	if not lleva_pala and mochila.cantidad("Diglater Shovel") < 1:
		mostrar_mensaje("You have no shovel (craft it at the workbench: 2 wood + 2 scrap)", 2.0)
		return
	if arsenal:
		arsenal.guardar_arma(true)
	lleva_pala = not lleva_pala
	sonar_mano("equipo/chapa" if lleva_pala else "equipo/tela", -10.0, 0.9)
	jugador.lleva_pala = lleva_pala
	if lleva_pala and lleva_pistola:
		lleva_pistola = false
		jugador.lleva_pistola = false
	if hud.get("pistas"):  # HUD nuevo: golpear y cavar salen como pistas
		mostrar_mensaje("You take out the shovel" if lleva_pala else "You put the shovel away", 1.5)
	else:
		mostrar_mensaje("You take out the shovel (F: hit · B: dig in the bunker)" if lleva_pala else "You put the shovel away", 1.5)


## Saca la pala sin mensajes (al ponerte a cavar).
func sacar_pala() -> void:
	if not lleva_pala and mochila.cantidad("Diglater Shovel") >= 1:
		alternar_pala()


## Tecla L: prende o apaga la linterna del celular (gasta su batería; sin batería no prende).
## Con el celular guardado, Guido lo saca solo para alumbrar ("modo linterna").
func alternar_linterna() -> void:
	if not movil.funciona():
		mostrar_mensaje("The phone is dead: no light", 1.5)
		return
	if arsenal and arsenal.dos_manos() and not lleva_linterna:
		mostrar_mensaje("Both hands are busy: put the weapon away to use the light", 2.0)
		return
	movil.alternar_luz()
	lleva_linterna = movil.luz_encendida
	# Prender la luz con el celular abierto lo guarda: pasa a modo linterna (camina normal, sin pantalla)
	if lleva_linterna and movil.abierto:
		movil.alternar()
	mostrar_mensaje("You turn on the phone light" if lleva_linterna else "You turn off the phone light", 1.2)


## Cambia entre la vista de arriba y la de primera persona (tecla V).
func cambiar_vista() -> void:
	_empezar_transicion()
	primera_persona = not primera_persona
	jugador.primera_persona = primera_persona
	jugador.modelo.visible = not primera_persona  # en primera persona no te ves a ti mismo
	camara.fov = Ajustes.fov if primera_persona else FOV_ARRIBA
	_poner_dof()
	if hud.get("pistas"):
		_tiempo_pista_vista = 5.0  # HUD nuevo: en vez del mensaje, pistas chiquitas (las primeras veces)
	elif primera_persona and coche_actual:
		mostrar_mensaje("Driving  ·  W: accelerate  ·  S: brake  ·  A/D: steer  ·  H: horn  ·  L: lights  ·  V: back", 4.0)
	elif primera_persona:
		mostrar_mensaje("First person  ·  Mouse: look  ·  WASD: walk  ·  V: back", 4.0)
	else:
		mostrar_mensaje("Top view   ·   V: first person", 2.0)
	if coche_actual:
		coche_actual.vista_interior(primera_persona)
	_colocar_camara(1.0)
	_seguir_transicion(0.0)  # que este fotograma no se vea ya la vista nueva


## Montado, tu personaje (y la cámara que lo sigue) se dibujan pegados al vehículo: sin temblar entre sí.
func _pegar_dibujo(vehiculo: Node3D, ya_colocado: bool) -> void:
	var s := SuavizadoVisual.de(jugador)
	if s:
		s.sigue = vehiculo
		s.ya_colocado = ya_colocado


## Un transform "de verdad" llevado a donde se DIBUJA ese cuerpo (ver suavizado_visual.gd).
## La cámara tiene que seguir al dibujo, no al cuerpo de la física, o volvería el tirón.
func _visual(cuerpo: Node, t: Transform3D) -> Transform3D:
	var s := SuavizadoVisual.de(cuerpo)
	return s.a_visual(t) if s else t


func _colocar_camara(delta: float) -> void:
	# El círculo transparente y la silueta solo van en la vista de arriba normal. (31/12: antes se apagaban y se
	# volvían a encender en cada fotograma, material por material; ahora se ponen una sola vez)
	_corte_puesto = false
	_colocar_camara_ya(delta)
	if not _corte_puesto:
		_poner_corte(false)
		if mat_silueta:
			mat_silueta.set_shader_parameter("activa", 0.0)


var _corte_puesto := false

func _colocar_camara_ya(delta: float) -> void:
	if modulo("planta") and modulo("planta").camara_propia(camara, delta):
		return  # (MS-10) el final de la planta
	if modulo("campana") and modulo("campana").lleva_camara(camara, delta):
		return  # la intro de la parada
	if construccion and construccion.libre:
		# Modo libre de construcción: cámara desde arriba que manejas con WASD y la rueda
		if mundo_grande:
			mundo_grande.vista_de_arriba(true)
		brazos_fp.visible = false
		movil.poner_en_3d(false)
		jugador.modelo.visible = true
		camara.fov = FOV_ARRIBA
		construccion.modo_libre.colocar_camara(camara, delta)
		return
	if mundo_grande:
		mundo_grande.vista_de_arriba(not primera_persona)
	if primera_persona and bici_actual:
		movil.poner_en_3d(false)
		_camara_bici()
		return
	if primera_persona and coche_actual:
		# Sentado al volante: la cámara va pegada al coche, con un leve temblor del motor
		var t: Transform3D = _visual(coche_actual, coche_actual.transform_camara())  # con física nueva sigue a la carrocería (cabeceo y balanceo)
		var temblor := sin(Time.get_ticks_msec() * 0.06) * 0.0015 * (0.4 + absf(coche_actual.velocidad) / 6.0)
		camara.global_position = t * (coche_actual.ojos_de(mi_asiento) + Vector3(0, temblor, 0))
		# Al frente del asiento; con el ratón giras la cabeza (al volante, vuelve sola al frente)
		var frente: Basis = coche_actual.sitio(mi_asiento).basis
		if coche_actual.modelo == "blindado" and mi_asiento == 5:
			frente = Basis.IDENTITY  # la torreta ya gira con tu mirada
		var mira := t.basis * frente * Basis(Vector3.UP, mirada_coche) * Basis(Vector3.RIGHT, mirada_coche_v + coche_actual.cabeceo_de(mi_asiento) - coche_actual.caballito * 0.7) * Vector3.FORWARD
		if tira_desde_el_coche() and lleva_pistola:   # la patada del arma también mueve la vista
			mira = mira.rotated(Vector3.UP, disparos.arma.patada.y).rotated(mira.cross(Vector3.UP).normalized(), disparos.arma.patada.x)
		camara.look_at(camara.global_position + mira)
		if coche_actual.es_moto():
			camara.rotate_object_local(Vector3.BACK, coche_actual.ladeo() * 0.45)  # el horizonte se tuerce algo al acostarse
		camara.fov = arsenal.manejo.fov(FOV_COCHE) if tira_desde_el_coche() and lleva_pistola else FOV_COCHE
		movil.poner_en_3d(false)
		_brazos_en_volante()
		return
	if primera_persona and coche_actual == null:
		# Ojos del personaje, con un leve balanceo al andar
		var j := _visual(jugador, jugador.global_transform).origin
		var delante := Vector3(-sin(jugador.mirando), 0, -cos(jugador.mirando))
		var balanceo: float = sin(jugador.fase_paso * 2.0) * 0.035 * clampf(Vector2(jugador.velocity.x, jugador.velocity.z).length() / 4.0, 0.0, 1.0)
		if arsenal:
			balanceo *= arsenal.manejo.calma_camara()
		var altura: float = _altura_ojos + balanceo + jugador.modelo.position.y
		if jugador.modo == "agachado":
			altura -= 0.45
		if modulo("vicios"):
			altura -= modulo("vicios").baja_ojos()
		camara.global_position = j + Vector3(0, altura, 0) + delante * 0.15
		_ojos_fp = j.y + altura - balanceo
		# Hacia donde miras: el giro del personaje y la inclinación del ratón (arriba / abajo)
		var mira_v: float = mirada_vertical - 0.14 * ease(_leer_movil, 0.6) + disparos.arma.patada.x + golpes_vista.camara.x  # con el celular, la cabeza baja un poco a mirarlo
		delante = delante.rotated(Vector3.UP, disparos.arma.patada.y + golpes_vista.camara.y)  # la patada del arma también ladea
		var mira := delante * cos(mira_v) + Vector3(0, sin(mira_v), 0)
		camara.look_at(camara.global_position + mira)
		camara.rotate_object_local(Vector3.BACK, golpes_vista.camara.z)
		camara.fov = arsenal.manejo.fov(Ajustes.fov) if arsenal else Ajustes.fov
		camara_arriba.aplicar_temblor(camara, delta, false)  # en primera persona solo se ladea
		if modulo("vicios"):
			modulo("vicios").mover_camara(camara, true)  # borrachera, hipo y tiritona
		if jugador.modelo.visible:
			jugador.modelo.visible = false
		brazos_fp.visible = not supervivencia.esta_muerto
		movil.poner_en_3d(true)
		_mover_brazos_fp()
		return
	brazos_fp.visible = false
	movil.poner_en_3d(false)
	if not jugador.modelo.visible and not primera_persona and jugador.vehiculo == null:
		jugador.modelo.visible = true
	camara.fov = Ajustes.fov if primera_persona and coche_actual == null else FOV_ARRIBA
	zoom_coche = lerpf(zoom_coche, (1.15 + coche_actual.medio_largo * 0.07) if coche_actual else 1.0, 1.0 - exp(-2.0 * delta))
	# Interruptor "vehiculos_suaves": cuanto más rápido vas (coche o bici), más se aleja la cámara,
	# hasta 1,35 veces a tope. La rapidez se suaviza aparte (despacio) para que no "bombee" con cada
	# pedalada o cambio de marcha.
	var vehiculo: Node3D = coche_actual if coche_actual else bici_actual
	var rapidez_rel := 0.0
	if vehiculo and Fisica.on("vehiculos_suaves"):
		rapidez_rel = clampf(absf(vehiculo.velocidad) / maxf(vehiculo.VELOCIDAD_MAX, 1.0), 0.0, 1.0)
	_alejar_velocidad = lerpf(_alejar_velocidad, rapidez_rel, 1.0 - exp(-1.2 * delta))
	var lejos := zoom * zoom_coche * (1.0 + 0.35 * ease(_alejar_velocidad, -1.6))
	if jugador.suelo_y < -1.0:
		lejos = minf(lejos, 0.95)  # en el búnker la cámara se queda bajo tierra (si no, taparía el suelo de arriba)
	var en_vehiculo: bool = coche_actual != null or bici_actual != null or jugador.vehiculo != null
	var pos_dibujada := _visual(jugador, jugador.global_transform).origin  # (suavizado: sin tirones a 120 Hz)
	camara_arriba.contexto(pos_dibujada, _en_casa_desde_arriba(), _enemigos_que_atacan())
	# delta grande (1 o 10) = "ponla ya en su sitio" (al empezar, al cambiar de vista, en el búnker)
	camara_arriba.colocar(camara, pos_dibujada, jugador.mirando, lejos,
		jugador.modo == "correr" and not en_vehiculo, en_vehiculo, delta, delta >= 0.5)
	if modulo("cerros"):
		modulo("cerros").sobre_la_ladera(camara, pos_dibujada, delta)
	if modulo("vicios"):
		modulo("vicios").mover_camara(camara, false)
	_corte_puesto = true
	_poner_corte(camara_arriba.nueva and camara_arriba.con_corte)
	mat_silueta.set_shader_parameter("activa", 1.0 if camara_arriba.nueva and camara_arriba.con_silueta and jugador.modelo.visible else 0.0)
	mat_silueta.set_shader_parameter("pos_jugador", pos_dibujada)
	# Lo que tape desde tan cerca es el propio Guido (un brazo estirado con el celular o la pala, el pie
	# de delante al correr, la mochila): ahí no se dibuja la silueta. A pie era 0.6 y se quedaba corto.
	mat_silueta.set_shader_parameter("radio_propio", (1.5 if en_vehiculo else 0.95) * maxf(jugador.modelo.scale.y, 1.0))


## ¿Está el jugador bajo un tejado (casa del barrio o nave de la fábrica)?
func _en_casa_desde_arriba() -> bool:
	var j := Vector2i(floori(jugador.global_position.x), floori(jugador.global_position.z))
	var ahora := Time.get_ticks_msec()
	if j == _casa_en and ahora < _casa_hasta and Ajustes.con_ahorro("mirar_por_turnos"):
		return _casa_si
	_casa_en = j
	_casa_hasta = ahora + 150
	_casa_si = _mirar_si_en_casa(j)
	return _casa_si


var _casa_en := Vector2i.MAX
var _casa_hasta := 0
var _casa_si := false

func _mirar_si_en_casa(j: Vector2i) -> bool:
	for techo in get_tree().get_nodes_in_group("techos"):
		if techo.cubre(j):
			return true
	return fabrica != null and fabrica.dentro(jugador.global_position)


## Posiciones de los infectados que te persiguen o atacan (para que la cámara los encuadre).
func _enemigos_que_atacan() -> Array:
	var ahora := Time.get_ticks_msec()
	if ahora < _atacan_hasta and Ajustes.con_ahorro("mirar_por_turnos"):
		return _atacan
	_atacan_hasta = ahora + 100  # (la cámara los sigue despacio)
	var lista := []
	_atacan = lista
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.salud > 0.0 and e.estado in ["perseguir", "atacar", "horda"]:
			if absf(e.global_position.y - jugador.global_position.y) < 3.0:  # no los del otro piso
				lista.append(e.global_position)
	return lista


var _atacan := []
var _atacan_hasta := 0


## Viaje suave de la cámara al pulsar V (fase 3): sale de donde estaba y llega a la vista nueva.
func _empezar_transicion() -> void:
	if not (camara_arriba.nueva and camara_arriba.con_transicion):
		return
	_transicion_desde = camara.global_transform
	_transicion_fov = camara.fov
	_transicion = 0.0


func _seguir_transicion(delta: float) -> void:
	if _transicion >= 1.0:
		return
	_transicion = minf(_transicion + delta / camara_arriba.TIEMPO_TRANSICION, 1.0)
	var k := _transicion * _transicion * (3.0 - 2.0 * _transicion)
	camara.global_transform = _transicion_desde.interpolate_with(camara.global_transform, k)
	camara.fov = lerpf(_transicion_fov, camara.fov, k)


## Círculo transparente en árboles y rocas (fase 2 de la cámara, ver corte_camara.gd).
func _poner_corte(si: bool) -> void:
	if mundo_grande:
		mundo_grande.poner_corte(camara.global_position, jugador.global_position, CorteCamara.RADIO_CORTE if si else 0.0)


## Las paredes que quedan entre la cámara y el jugador se bajan para poder verlo.
func _bajar_paredes_que_tapan(delta: float) -> void:
	_actualizar_techos()
	var j := jugador.global_position
	_vehiculos_fantasma(j, delta)
	if Fisica.on("paredes_fantasma"):
		_paredes_fantasma(j, delta)
		return
	for p in paredes:
		var raiz: Node3D = p[0]
		if raiz.has_meta("fantasma_pared"):
			_poner_fantasma_pared(raiz, 0.0)
		var tapa: bool = p[2] > j.z + 0.3 and p[2] < j.z + 4.5 and absf(p[1] - j.x) < 3.0 + (p[2] - j.z) * 0.4
		var objetivo := ALTO_PARED_BAJADA / ALTO_PARED if tapa and not primera_persona else 1.0
		var nuevo := lerpf(raiz.scale.y, objetivo, 1.0 - exp(-12.0 * delta))
		if absf(nuevo - raiz.scale.y) > 0.001:
			raiz.scale.y = nuevo


## Paredes "fantasma": solo las que de verdad están entre la cámara y Guido (en la dirección
## real de la cámara, y solo si la línea de la vista pasa por debajo de su altura) se vuelven
## transparentes, sin bajarlas: queda un 8 % de la pared para que se entienda la forma de la casa.
const PARED_QUEDA := 0.08  # lo que se sigue viendo de la pared que tapa
var _junto_paredes := 0.0
func _paredes_fantasma(j: Vector3, delta: float) -> void:
	# (29/12, "guiones_justos") Se aclaran en un cuarto de segundo: alcanza con mirarlo 30 veces por segundo
	_junto_paredes += delta
	if _junto_paredes < (0.06 if Ajustes.muy_baja else 0.03) and Ajustes.con_ahorro("guiones_justos"):
		return
	delta = _junto_paredes
	_junto_paredes = 0.0
	var cam := camara.global_position
	var hacia := Vector2(cam.x - j.x, cam.z - j.z)
	var lejos := hacia.length()
	var dir := hacia / lejos if lejos > 0.01 else Vector2.ZERO
	var desde := 0.7  # altura del cuerpo de Guido que tiene que verse (cintura)
	# Las que quedan más allá de la cámara no pueden tapar: solo se miran si aún se están aclarando
	# (y todas, una vez cada 10, por si alguna venía bajada)
	_vuelta_paredes += 1
	var fino: bool = Ajustes.con_ahorro("calculo_fino") and _vuelta_paredes % 10 != 0
	var alcance := lejos + 1.7
	for p in paredes:
		if fino and (absf(p[1] - j.x) > alcance or absf(p[2] - j.z) > alcance) and not _con_fantasma.has(p[0]):
			continue
		var raiz: Node3D = p[0]
		if raiz.scale.y != 1.0:
			raiz.scale.y = 1.0  # (por si venía bajada con el interruptor apagado)
		var tapa := false
		if not primera_persona and lejos > 0.01:
			var rel := Vector2(p[1] - j.x, p[2] - j.z)
			var delante := rel.dot(dir)  # cuánto hacia la cámara está la pared
			var costado := absf(rel.x * dir.y - rel.y * dir.x)  # cuánto se aparta de la línea
			if delante > 0.2 and delante < lejos and costado < 1.6:
				# Altura de la línea cámara-Guido al pasar por la pared: si va por encima, no tapa
				var alto_linea := desde + (cam.y - desde) * (delante - 0.5) / lejos
				tapa = alto_linea < ALTO_PARED + 0.1
		var actual: float = raiz.get_meta("fantasma_pared", 0.0)
		var nuevo := move_toward(actual, 1.0 if tapa else 0.0, delta / 0.25)
		if nuevo != actual:
			_poner_fantasma_pared(raiz, nuevo)


## Lo mismo con los vehículos altos y cerrados (blindado, furgoneta, autobús; botes y tractores no llegan a 2,3 m): si la línea de la vista los atraviesa, se aclaran.
var _tapan := {}  # vehículo -> tapa ahora
var _espera_tapan := 0.0
func _vehiculos_fantasma(j: Vector3, delta: float) -> void:
	_espera_tapan -= delta
	if _espera_tapan <= 0.0:
		_espera_tapan = 0.12
		var ver: bool = Fisica.on("vehiculos_fantasma") and not primera_persona and coche_actual == null
		var pecho := j + Vector3(0, 0.8, 0)
		for v: Node3D in get_tree().get_nodes_in_group("vehiculos"):
			var cerca := ver and v.global_position.distance_squared_to(j) < 144.0
			if not cerca and not _tapan.has(v):
				continue
			var tapa := false
			if cerca:
				if not v.has_meta("caja_tapa"):
					v.set_meta("caja_tapa", _caja_de(v))
				var caja: AABB = v.get_meta("caja_tapa")
				tapa = caja.size.y > 2.3 and caja.intersects_segment(v.to_local(pecho), v.to_local(camara.global_position)) != null
			if tapa or _tapan.has(v):
				_tapan[v] = tapa
	for v in _tapan.keys():
		if not is_instance_valid(v):
			_tapan.erase(v)
			continue
		var actual: float = v.get_meta("fantasma_pared", 0.0)
		var quiere := 0.87 if _tapan[v] else 0.0  # (un poco más visible que las paredes: es algo que se usa)
		if actual != quiere:
			_poner_fantasma_pared(v, move_toward(actual, quiere, delta / 0.25))
			_con_fantasma.erase(v)
		elif not _tapan[v]:
			_tapan.erase(v)


func _caja_de(v: Node3D) -> AABB:
	var caja := AABB()
	var inversa := v.global_transform.affine_inverse()
	for g: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		if g.is_visible_in_tree() and g.mesh:
			var una: AABB = inversa * g.global_transform * g.get_aabb()
			if una.size.length() < 16.0:  # (los haces de los faros no cuentan)
				caja = una if caja.size == Vector3.ZERO else caja.merge(una)
	return caja.grow(-0.1)


var _vuelta_paredes := 0
var _con_fantasma := {}  # paredes que ahora mismo están algo transparentes

## 0 = pared normal, 1 = pared fantasma (se ve un PARED_QUEDA).
func _poner_fantasma_pared(raiz: Node3D, cuanto: float) -> void:
	if cuanto > 0.0:
		_con_fantasma[raiz] = true
	else:
		_con_fantasma.erase(raiz)
	raiz.set_meta("fantasma_pared", cuanto)
	var t := cuanto * cuanto * (3.0 - 2.0 * cuanto) * (1.0 - PARED_QUEDA)
	var piezas: Array = raiz.get_meta("piezas_pared", [])
	if piezas.is_empty():
		piezas = raiz.find_children("*", "GeometryInstance3D", true, false)
		if raiz is GeometryInstance3D:
			piezas.append(raiz)
		raiz.set_meta("piezas_pared", piezas)
	for i in piezas.size():
		if not is_instance_valid(piezas[i]):
			continue  # (el vidrio de una ventana rota ya no está)
		var g: GeometryInstance3D = piezas[i]
		g.transparency = t
		CorteCamara.sin_nieve(g, t > 0.0)
		# Orden fijo entre las piezas de la pared (si no, al mover la cámara se turnan y "vibran")
		g.sorting_use_aabb_center = false
		g.sorting_offset = float(i) * 0.05
		# Casi invisible: no hace sombra sobre sí misma (la sombra temblaba sobre los ladrillos)
		CorteCamara.apagar_sombra(g, cuanto > 0.5)


func _actualizar_dia_y_noche() -> void:
	var dia: float = reloj.luz_del_dia()  # 0 = noche, 1 = día
	var dia_reloj := dia  # (para lo que no es solo aspecto: farolas, sigilo, linterna)
	RenderingServer.global_shader_parameter_set("noche", 1.0 - dia_reloj)
	if Ajustes.cielo_nuevo:
		# Cielo nuevo: el amanecer y el atardecer se ven con más luz (a las 6:30 ya hay sol; antes
		# a esa hora todavía parecía de noche). Solo cambia lo que se ve: el reloj, las farolas y
		# los infectados siguen usando reloj.luz_del_dia() como siempre.
		dia = pow(dia, 0.55)
	# El SSAO solo oscurece la luz ambiente, y de noche casi no hay: se paga y no se ve
	var con_ssao: bool = Ajustes.calidad_alta and (dia_reloj > 0.02 or not Ajustes.con_ahorro("ssao_noche"))
	if entorno.ssao_enabled != con_ssao:
		entorno.ssao_enabled = con_ssao
	var tono := sin(dia * PI)  # fuerte al amanecer y al anochecer
	var nuevas: bool = Ajustes.luces_nuevas  # luces nuevas o las de antes (ver estilo_luces.gd)
	var ambiente_noche := N_AMBIENTE_NOCHE if nuevas else AMBIENTE_NOCHE
	var niebla_noche := N_NIEBLA_NOCHE if nuevas else NIEBLA_NOCHE
	# Cielo nuevo: los colores del día cambian con la hora (amanecer azulado, mediodía claro,
	# atardecer naranja-rosado). Ver scripts/3d/cielo_dia.gd. Apagado: los colores fijos de antes.
	var cielo: bool = Ajustes.cielo_nuevo
	var hora: float = reloj.hora()
	var ambiente_dia: Color = CieloDia.ambiente(hora) if cielo else AMBIENTE_DIA
	var niebla_dia: Color = CieloDia.niebla(hora) if cielo else NIEBLA_DIA
	entorno.ambient_light_color = ambiente_noche.lerp(ambiente_dia, dia)
	entorno.ambient_light_energy = lerpf(N_AMBIENTE_NOCHE_ENERGIA if nuevas else 0.25, 0.5 if cielo else 0.45, dia) + clima.destello * 1.6  # relámpagos
	entorno.adjustment_saturation = lerpf(N_SATURACION_NOCHE if nuevas else 0.92, 0.95 if cielo else 0.92, dia)
	entorno.background_color = (N_FONDO_NOCHE if nuevas else FONDO_NOCHE).lerp(niebla_dia if cielo else FONDO_DIA, dia)
	entorno.fog_light_color = niebla_noche.lerp(niebla_dia, dia)
	if not cielo:
		entorno.fog_light_color = entorno.fog_light_color.lerp(Color(0.7, 0.45, 0.3), tono * 0.5)
	entorno.fog_density = lerpf(N_NIEBLA_DENSIDAD_NOCHE if nuevas else 0.022, 0.004, dia)
	# Vista desde arriba: si la cámara se aleja, la niebla se aclara en proporción, para que la
	# bruma entre la cámara y Guido no lo tape todo (lo que importa es lo que rodea a Guido)
	var ajuste_camara := 1.0
	if nuevas and not primera_persona:
		ajuste_camara = clampf(N_DISTANCIA_CAMARA_REF / maxf(camara.global_position.distance_to(jugador.global_position), 1.0), 0.25, 1.5)
		entorno.fog_density *= ajuste_camara
	if primera_persona:
		entorno.fog_density = lerpf(N_NIEBLA_DENSIDAD_NOCHE_FP if nuevas else 0.06, 0.022, dia)  # bruma: así no se ve el final del mapa
	# Clima: más bruma, niebla pegada al suelo, menos sol con nubes o lluvia
	var luz_clima: float = clima.valor("luz")
	var bruma: float = clima.valor("bruma")
	# Cielo nuevo: de día la niebla VA Y VIENE (se espesa y se abre sola, ver CieloDia.respiro).
	# De noche queda como siempre: espesa y quieta, que da miedo.
	var respiro := 1.0
	if cielo:
		var ahora: float = respiro_niebla_fijo if respiro_niebla_fijo >= 0.0 else CieloDia.respiro(reloj.dia * 1440.0 + reloj.minutos)
		respiro = lerpf(1.0, ahora, dia)
		bruma *= respiro
		# Con el cielo tapado (niebla, nublado) casi no llega sol, pero el cielo entero ilumina:
		# más luz ambiente, como en un día gris de verdad (con lluvia, menos).
		entorno.ambient_light_energy += (1.0 - luz_clima) * 0.45 * dia * (1.0 - clima.valor("lluvia") * 0.7)
	entorno.fog_density += bruma * (1.3 if primera_persona else 1.0)
	# Dentro de casa (en primera persona) casi no hay bruma: se ve la habitación limpia
	var bajo_techo := 0.0
	if primera_persona and not coche_actual:
		var j := Vector2i(floori(jugador.global_position.x), floori(jugador.global_position.z))
		for techo in get_tree().get_nodes_in_group("techos"):
			if techo.cubre(j):
				bajo_techo = 1.0
	_dentro_de_casa = lerpf(_dentro_de_casa, bajo_techo, 1.0 - exp(-4.0 * _delta_dia))
	entorno.fog_density *= lerpf(1.0, 0.25, _dentro_de_casa)
	# Cerca de un cerro el aire está más limpio: desde el pie se leen las letras de la cima
	var cerros: Node3D = modulo("cerros")
	if cerros:
		entorno.fog_density *= lerpf(1.0, 0.45, cerros.cerca() * dia)
	entorno.fog_height = 0.8
	entorno.fog_height_density = clima.valor("bruma_suelo") * respiro
	# Niebla con volumen: casi nada con sol, más de noche y con lluvia o niebla
	if nuevas:
		entorno.volumetric_fog_density = (lerpf(N_NIEBLA_VOL_NOCHE_FP if primera_persona else N_NIEBLA_VOL_NOCHE * ajuste_camara, N_NIEBLA_VOL_DIA, dia) + bruma * 1.2) * lerpf(1.0, luces_terror.bruma_dentro(), _dentro_de_casa)
		entorno.volumetric_fog_albedo = N_NIEBLA_VOL_COLOR.lerp(niebla_dia.lightened(0.3), dia)
	else:
		entorno.volumetric_fog_density = (0.004 + (1.0 - dia) * 0.012 + bruma * 1.2) * lerpf(1.0, 0.35, _dentro_de_casa)
		entorno.volumetric_fog_albedo = NIEBLA_NOCHE.lerp(niebla_dia, dia).lightened(0.3)
	# La niebla con volumen recibe la luz del cielo. Con las luces nuevas de noche, nada (la bruma
	# es negra y solo se ve donde le da una farola o la linterna). Con el cielo nuevo, de día el
	# cielo la ilumina entera: la niebla de día es blanca-gris y brilla, no marrón y oscura.
	var inyeccion := 0.0 if nuevas else 0.15
	entorno.volumetric_fog_ambient_inject = lerpf(inyeccion, 1.0, dia) if cielo else inyeccion
	if bruma_parches:
		# Más de noche, algo con lluvia o niebla, casi nada de día y dentro de casa
		var espesor := (N_BRUMA_PARCHES * (1.0 - dia) + bruma * 2.0) * lerpf(1.0, 0.15, _dentro_de_casa)
		bruma_parches.poner(jugador.global_position, espesor)
	var gris := Color(0.4, 0.42, 0.45)
	var gris_ambiente := Color(0.5, 0.53, 0.58)
	if cielo:
		# Niebla y nublado: un gris claro y luminoso (con un poco del color de la hora);
		# solo con lluvia fuerte o tormenta se oscurece de verdad.
		gris = Color(0.36, 0.38, 0.42).lerp(Color(0.8, 0.82, 0.85), clampf((luz_clima - 0.3) / 0.25, 0.0, 1.0)).lerp(niebla_dia, 0.3)
		gris_ambiente = Color(0.5, 0.53, 0.58).lerp(Color(0.66, 0.69, 0.75), clampf((luz_clima - 0.3) / 0.25, 0.0, 1.0)).lerp(ambiente_dia, 0.3)
	gris = gris.lerp(Color(0.05, 0.06, 0.08), 1.0 - dia)
	entorno.fog_light_color = entorno.fog_light_color.lerp(gris, clampf(bruma * 30.0 + (1.0 - luz_clima) * 0.6, 0.0, 0.85))
	entorno.ambient_light_color = entorno.ambient_light_color.lerp(gris_ambiente * lerpf(0.3, 1.0, dia), (1.0 - luz_clima) * 0.6)
	entorno.background_color = entorno.background_color.lerp(gris, (1.0 - luz_clima) * 0.7).lightened(clima.destello * 0.25)
	# El sol sale por el este (6:00), sube hasta las 13:00 y se pone por el oeste (20:00).
	# Cuanto más bajo está, más largas y doradas son las sombras.
	var recorrido := clampf((hora - 6.0) / 14.0, 0.0, 1.0)  # 0 = sale, 1 = se pone
	var elevacion := sin(recorrido * PI) * 62.0 + 6.0
	sol.rotation_degrees = Vector3(-elevacion, 90.0 - recorrido * 180.0, 0)
	sol.light_color = SOL_ATARDECER.lerp(SOL_DIA, clampf((elevacion - 6.0) / 30.0, 0.0, 1.0))
	if cielo:
		sol.light_color = CieloDia.sol(hora)
		# Sol bajo (amanecer, atardecer): sombras largas y de borde suave. Desenfocar la sombra
		# no cuesta casi nada (no es una sombra nueva, es la misma más borrosa).
		sol.shadow_blur = lerpf(2.2, 1.0, clampf((elevacion - 6.0) / 30.0, 0.0, 1.0))
	else:
		sol.shadow_blur = 1.0
	sol.light_energy = lerpf(0.0, 1.6, dia) * luz_clima
	sol.visible = dia > 0.01
	if nuevas:
		luna.light_color = N_LUNA
		luna.light_energy = lerpf(N_LUNA_ENERGIA, 0.0, dia) * lerpf(0.35, 1.0, clampf(luz_clima * 1.4, 0.0, 1.0))  # con nubes, menos luna
	else:
		luna.light_color = LUNA
		luna.light_energy = lerpf(0.14, 0.0, dia)
	luna.visible = dia < 0.99
	# Nubes (solo se notan de día) y luciérnagas (solo de noche)
	if nubes:
		nubes.modulate.a = clima.valor("nubes") * dia
		nubes.position.x = jugador.global_position.x + fmod(Time.get_ticks_msec() / 1000.0 * 0.6, TAM_NUBES / 2.0) - TAM_NUBES / 4.0
		nubes.position.z = jugador.global_position.z + fmod(Time.get_ticks_msec() / 1000.0 * 0.25, TAM_NUBES / 2.0) - TAM_NUBES / 4.0
	var luz_cuarto: Node3D = luz_de_casilla.get(Vector2i(floori(jugador.global_position.x), floori(jugador.global_position.z)))
	jugador_iluminado = dia_reloj < 0.5 and (luz_cuarto != null and luz_cuarto.encendida or lleva_linterna)
	_mover_foco()
	var cantidad_lluvia: float = clima.valor("lluvia")
	luciernagas.emitting = dia_reloj < 0.2 and cantidad_lluvia < 0.3
	luciernagas.transparency = _dentro_de_casa  # bajo techo se apagan: se colaban por las paredes
	luciernagas.visible = _dentro_de_casa < 0.98
	lluvia.emitting = cantidad_lluvia > 0.03
	lluvia.amount_ratio = cantidad_lluvia
	if lluvia.process_material is ShaderMaterial:
		# El viento tuerce la lluvia (de la tormenta, mucho), y su dirección gira despacio
		var fuerza_viento: float = clima.valor("viento") if tormenta == null or tormenta.activo.lluvia_viento else 0.15
		var giro := Time.get_ticks_msec() / 1000.0 * 0.01
		var soplo := Vector3(cos(giro) * 1.0 + 0.3, 0.0, sin(giro) * 0.6 + 0.4).normalized() * lerpf(0.8, 9.0, fuerza_viento)
		(lluvia.process_material as ShaderMaterial).set_shader_parameter("viento", soplo)
	# Lluvia ácida: gotas verdes y gruesas, y el aire con un tinte verdoso
	var acido: float = clima.valor("acido")
	if mat_lluvia:
		mat_lluvia.set_shader_parameter("color", Color(0.75, 0.8, 0.9, 0.45).lerp(Color(0.55, 1.0, 0.3, 0.6), acido))
		# Sin luces cerca: de día se ve la lluvia gris; de noche casi solo donde hay luz
		mat_lluvia.set_shader_parameter("base", lerpf(0.004, 0.06, dia) + clima.destello * 1.0)
		mat_lluvia.set_shader_parameter("con_luces", 1.0 if tormenta == null or tormenta.activo.lluvia_luces else 0.0)
	if acido > 0.01:
		entorno.fog_light_color = entorno.fog_light_color.lerp(Color(0.45, 0.6, 0.25), acido * 0.7)
		entorno.ambient_light_color = entorno.ambient_light_color.lerp(Color(0.6, 0.85, 0.45), acido * 0.5)
		entorno.background_color = entorno.background_color.lerp(Color(0.3, 0.38, 0.2), acido * 0.6)
	lluvia.global_position = jugador.global_position + Vector3(0, 12, 0)
	# Con el cielo muy oscuro (tormenta) la linterna también se enciende un poco
	jugador.factor_luz = 1.0 - dia_reloj * clampf(luz_clima * 1.6, 0.0, 1.0)
	for coche in get_tree().get_nodes_in_group("vehiculos"):
		coche.factor_luz = 1.0 - dia_reloj
	var t := Time.get_ticks_msec() / 1000.0
	for farola in get_tree().get_nodes_in_group("farolas"):
		var parpadeo := 1.0
		if luces_terror.nueva and luces_terror.con_fallos:
			parpadeo = luces_terror.factor_farola(farola, t)  # rotas, muriéndose, tiemblan...
		elif nuevas:
			parpadeo = _parpadeo_farola(farola, t)
		var encendida := luz_calle_encendida(farola.global_position, dia_reloj) * parpadeo
		farola.light_energy = (N_FAROLA_ENERGIA if nuevas else 5.0) * encendida
		farola.visible = encendida > 0.002  # apagada del todo: ni luz ni sombra que calcular
		var bombilla: StandardMaterial3D = farola.get_meta("bombilla")
		bombilla.emission_energy_multiplier = (2.5 if nuevas else 3.0) * encendida  # (nuevas: antes 5, mucho resplandor)
		var cono: MeshInstance3D = farola.get_meta("cono", null)
		if cono:
			cono.set_instance_shader_parameter("fuerza", encendida)
	hud.actualizar_reloj(reloj, clima, lleva_pistola, lleva_linterna)
	# Bajo tierra (en el búnker): ni sol ni luna, casi sin luz ambiente, sin niebla ni lluvia
	if jugador.suelo_y < -1.0:
		sol.visible = false
		luna.visible = false
		if bruma_parches:
			bruma_parches.visible = false
		entorno.ambient_light_energy = 0.12
		entorno.ambient_light_color = Color(0.5, 0.45, 0.4)
		entorno.background_color = Color(0.02, 0.018, 0.015)
		entorno.fog_light_color = Color(0.02, 0.018, 0.015)  # el fondo se ve negro, no del color del cielo
		entorno.volumetric_fog_albedo = Color(0.3, 0.25, 0.2)
		entorno.fog_density = 0.002
		entorno.fog_height_density = 0.0
		entorno.volumetric_fog_density = 0.01
		lluvia.emitting = false
		luciernagas.emitting = false
	_piso_de_luz()
	if cerros and cerros.oscuridad() > 0.0:  # dentro de la mina no llega la luz del cielo
		entorno.ambient_light_energy *= lerpf(1.0, 0.45, cerros.oscuridad())
		jugador.factor_luz = maxf(jugador.factor_luz, cerros.oscuridad())
	if aire:
		aire.aplicar(dia, luz_clima, bruma)
		tratamiento.aplicar()  # siempre después de poner toda la luz
	# RENDIMIENTO: la cámara no dibuja más allá de donde la niebla ya lo tapa casi todo (98 %):
	# lo que hay más lejos se vería del color de la niebla igualmente, así que no se nota.
	if Ajustes.con_flojo("flojo_vista"):
		# Calidad muy baja: siempre algo de niebla, y se dibuja solo hasta donde tapa el 95 %.
		# Desde arriba, muy poca: la cámara no llega a ver el fondo y más niebla solo lava los colores.
		var minima := 0.015 if primera_persona else 0.003
		entorno.fog_density = maxf(entorno.fog_density, minima * lerpf(1.0, 0.25, _dentro_de_casa))
		camara.far = clampf(3.0 / entorno.fog_density, 60.0, 200.0)
	elif Ajustes.con_ahorro("plano_lejano"):
		camara.far = clampf(4.0 / maxf(entorno.fog_density, 0.0001), 80.0, 1000.0)


## FOTOCÉLULA de las luces de la calle (farolas y lámparas de porche): de 0 (apagada) a 1.
## De noche se prenden todas. De día también, si el cielo está oscuro (tormenta, lluvia, niebla
## espesa); cada una tiene su sensibilidad, así no se prenden todas a la vez: con nublado
## alguna suelta, con lluvia casi todas, con tormenta todas.
func luz_calle_encendida(pos: Vector3, dia: float) -> float:
	var oscuro_clima := clampf((0.62 - clima.valor("luz")) / 0.3, 0.0, 1.0)
	var sensibilidad := 0.1 + 0.6 * fposmod(sin(pos.x * 12.9898 + pos.z * 78.233) * 43758.5453, 1.0)
	var por_clima := 0.85 if oscuro_clima > sensibilidad else 0.0
	return maxf(1.0 - dia, por_clima)


## Las farolas viejas: una de cada cinco parpadea (zumbido de tubo que falla) y a veces se apaga un momento.
## Devuelve de 0 (apagada) a 1 (normal). Cada farola tiene su ritmo según dónde está.
func _parpadeo_farola(farola: Node3D, t: float) -> float:
	var semilla := absi(int(farola.global_position.x * 7.0) * 31 + int(farola.global_position.z * 13.0))
	if semilla % 5 != 0:
		return 1.0
	var fase := float(semilla % 97)
	var nivel := 1.0 - 0.06 * sin(t * 9.0 + fase) - 0.04 * sin(t * 23.0 + fase * 2.0)
	# De vez en cuando dos ondas lentas coinciden y la farola titila o se apaga
	var hueco := sin(t * 0.7 + fase) * sin(t * 1.9 + fase * 0.5)
	if hueco > 0.82:
		nivel *= 0.15 if fmod(t * 14.0, 1.0) < 0.5 else 0.9
	return nivel


# ---------------------------------------------------------------- acciones (las usan puertas, objetos y muebles)

func subir_al_coche(coche: Node3D) -> void:
	var asiento: int = coche.asiento_libre()
	if asiento == 0:
		mostrar_mensaje("It's full", 1.5)
		return
	if asiento == 1 and coche.volante == null:
		_guardar_arma_al_montar()
	_guardar_celular()
	coche_actual = coche
	mi_asiento = asiento
	jugador.asiento = mi_asiento
	mirada_coche = 0.0
	mirada_coche_v = 0.0
	coche.sentarse(asiento)
	coche.vista_interior(primera_persona)
	jugador.vehiculo = coche
	jugador.visible = not primera_persona
	jugador.puede_moverse = true  # (sin su física, las teclas las lee el vehículo)
	jugador.set_physics_process(false)
	jugador.collision_layer = 0
	jugador.collision_mask = 0
	jugador.velocity = Vector3.ZERO
	jugador.polvo.emitting = false
	if asiento != 1:
		mostrar_mensaje("Seat %d  ·  1-9: change seat" % asiento, 2.0)
		return
	var motivo: String = coche.porque_no_arranca()
	if motivo != "":
		mostrar_mensaje(motivo, 3.0)
	elif coche.le_falta("rueda"):
		mostrar_mensaje("A wheel is missing: it's very slow", 2.0)
	elif coche.datos.energia != "" and coche.energia < coche.energia_max * 0.12:
		mostrar_mensaje("Battery almost flat" if coche.datos.energia == "electrica" else "Almost out of fuel", 2.0)


## forzado: sales sí o sí (te echan, explota...), aunque no haya un hueco cómodo.
func bajar_del_coche(forzado := false) -> void:
	var coche := coche_actual
	if coche == null:
		return
	# Primero por tu puerta; si no hay sitio, por el otro lado, detrás o delante
	var tuyo: Vector3 = coche.lado_de(mi_asiento)
	var ancho_c: float = coche.medio_ancho + 0.5
	var largo_c: float = coche.medio_largo + 0.6
	var lados: Array[Vector3] = [tuyo, Vector3(-tuyo.x, 0, tuyo.z), Vector3(-ancho_c, 0, 0), Vector3(ancho_c, 0, 0), Vector3(0, 0, largo_c), Vector3(0, 0, -largo_c),
		Vector3(-ancho_c, 0, largo_c), Vector3(ancho_c, 0, largo_c), Vector3(-ancho_c, 0, -largo_c), Vector3(ancho_c, 0, -largo_c)]
	if coche.datos.agua:  # de un bote se salta a donde hagas pie, aunque no sea justo al lado
		for lejos in [0.8, 1.7, 2.6]:
			for i in 12:
				var hacia := Vector2.from_angle(TAU * i / 12.0)
				lados.append(Vector3(hacia.x * (ancho_c + lejos), 0, hacia.y * (largo_c + lejos)))
	var sitio := Vector3.INF
	for lado in lados:
		var pos := pie_al_bajar(coche, lado)
		if _hay_sitio(pos):
			sitio = pos
			break
	if sitio == Vector3.INF:
		if not forzado:
			mostrar_mensaje("Too deep here. Get closer to the shore" if coche.datos.agua else "There's no room to get out here", 1.5)
			return
		sitio = coche.global_position + Vector3(0, coche.alto_caja() + 0.1, 0)
	coche.poner_bocina(false)
	coche.levantarse()
	coche.vista_interior(false)
	coche_actual = null
	mi_asiento = 0
	jugador.asiento = mi_asiento
	jugador.vehiculo = null
	_pegar_dibujo(null, false)
	if not _rig_sentado.is_empty():
		PoseSentado.soltar(jugador.modelo, _rig_sentado)
	jugador.modelo.position = Vector3.ZERO
	jugador.modelo.rotation = Vector3(0, jugador.mirando, 0)
	jugador.global_position = sitio
	jugador.reset_physics_interpolation()
	jugador.visible = true
	jugador.puede_moverse = true
	jugador.set_physics_process(true)
	jugador.collision_layer = 1
	jugador.collision_mask = jugador.MASCARA


## Dónde quedan tus pies si bajas por "lado" (en coordenadas del vehículo).
func pie_al_bajar(coche: Node3D, lado: Vector3) -> Vector3:
	var pos: Vector3 = coche.global_transform * lado
	pos.y = MundoVivo.altura(pos) if coche.global_position.y > -1.0 else coche.global_position.y
	if coche.datos.agua:
		if MundoVivo.mar:  # amarrado a un muelle: se baja a las tablas
			var muelle: float = MundoVivo.mar.tablero(pos.x, pos.z)
			if muelle < 1.3:
				pos.y = maxf(pos.y, muelle)
		pos.y += 0.12  # el fondo está en cuesta: que los pies no empiecen metidos en él
	return pos


## ¿Hay algo firme entre dos puntos? (para no bajar de la bici al otro lado de una pared o de una valla)
func _pared_entre(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a + Vector3.UP * 0.7, b + Vector3.UP * 0.7, jugador.MASCARA, [jugador.get_rid()])
	if bici_actual:
		q.exclude = [jugador.get_rid(), bici_actual.get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _hay_sitio(pos: Vector3) -> bool:
	var forma := PhysicsShapeQueryParameters3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3
	capsula.height = 1.6
	forma.shape = capsula
	forma.transform = Transform3D(Basis(), pos + Vector3(0, 0.82, 0))
	forma.exclude = [jugador.get_rid()]
	forma.collision_mask = 0xFFFFFFFF & ~64  # la orilla del agua solo para a infectados y vehículos
	return get_world_3d().direct_space_state.intersect_shape(forma, 1).is_empty()


## "tipo" (opcional, solo HUD nuevo): "info", "bien", "peligro", "botin" o "voz". Sin él, el HUD lo adivina.
func mostrar_mensaje(texto: String, segundos := 1.5, tipo := "") -> void:
	Registro.mensaje(texto)
	if tipo != "" and hud.has_method("tipo_de_mensaje"):
		hud.mostrar_mensaje(texto, segundos, tipo)
	else:
		hud.mostrar_mensaje(texto, segundos)


## Ruidito de las manos (sacar, guardar, recoger, tirar...): flojo y solo de cerca.
## Si se recogen varias cosas de golpe suena una sola vez.
var _mano_sono := -1000
func sonar_mano(nombre: String, db := -9.0, tono := 1.0) -> void:
	if Time.get_ticks_msec() - _mano_sono < 90:
		return
	_mano_sono = Time.get_ticks_msec()
	SonidoVivo.emitir(nombre, jugador.global_position + Vector3.UP, &"Cuerpo", db, tono, 8.0)


func recoger(tipo: String, cantidad: int) -> int:
	var metidos: int = mochila.anadir(tipo, cantidad)
	if metidos > 0:
		sonar_mano("equipo/tela", -9.0, 1.2)
	if metidos < cantidad:
		mostrar_mensaje(mochila.motivo_lleno(tipo), 2.0)
	return metidos


func soltar_en_suelo(tipo: String, cantidad: int) -> void:
	if cantidad <= 0:
		return
	var pos := jugador.global_position + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
	_crear_objeto(tipo, pos, cantidad)


func _tirar_al_suelo(nombre: String) -> void:
	if mochila.quitar(nombre, 1) > 0:
		sonar_mano("equipo/tela", -8.0, 0.85)
		soltar_en_suelo(mochila.tipo_de(nombre), 1)
		ventana_inventario.mostrar_nota("You dropped: " + nombre)


func consumir(nombre: String) -> void:
	if mochila.cantidad(nombre) <= 0 or supervivencia.esta_muerto:
		return
	var datos: Dictionary = mochila.datos_de(nombre)
	if datos.has("poner"):
		energia_mundo.usar_objeto(datos["poner"])  # bidón de nafta o panel solar
		return
	if datos.has("modulo"):  # vodka, monedas, collar... (scripts/modulos/)
		var parte: Node = modulo(datos["modulo"])
		if parte and parte.usar_objeto(mochila.tipo_de(nombre), datos):
			mochila.quitar(nombre, 1)
			modulos.llamar("al_consumir", [mochila.tipo_de(nombre), datos])
		return
	if not datos.has("consumir"):
		return
	var hace_falta := false
	for barra in datos["consumir"]:
		var cuanto: float = datos["consumir"][barra]
		if (cuanto > 0.0 and supervivencia.get(barra) < supervivencia.tope(barra) - 1.0) or (cuanto < 0.0 and supervivencia.get(barra) > 1.0):
			hace_falta = true
	if not hace_falta:
		ventana_inventario.mostrar_nota("You don't need that right now")
		return
	for barra in datos["consumir"]:
		supervivencia.sumar(barra, datos["consumir"][barra])
	mochila.quitar(nombre, 1)
	ventana_inventario.mostrar_nota("%s: %s" % [datos.get("verbo", "Use"), nombre])
	modulos.llamar("al_consumir", [mochila.tipo_de(nombre), datos])


## Una parte del mundo nuevo (scripts/modulos/), o null si no está.
func modulo(nombre: String) -> Node:
	return modulos.activos.get(nombre) if modulos else null


## Un tiro con el arma que lleva en la mano (balas, dispersión y daño: scripts/3d/armas/disparos.gd).
func disparar() -> void:
	if arsenal and arsenal.manejo.aguanta_tiro():
		return
	disparos.gatillo()


## ¿Tapa una loma la línea entre dos puntos? (el suelo del campo no tiene choques: se mira su altura)
func _loma_en_medio(a: Vector3, b: Vector3) -> bool:
	if not MundoVivo.on("relieve"):
		return false
	var pasos := int(a.distance_to(b) / 1.5)
	for i in range(1, pasos):
		var p := a.lerp(b, float(i) / pasos)
		if MundoVivo.altura(p) > p.y + 0.15:
			return true
	return false


## Abre el inventario (Tab, o E en una mesa de trabajo).
func abrir_inventario(desde_la_mesa := false) -> void:
	if ventana_inventario.abierta:
		return
	ventana_inventario.cerca_de_mesa = cerca_de_mesa()
	ventana_inventario.lleva_pistola = lleva_pistola
	ventana_inventario.alternar()
	if desde_la_mesa:
		ventana_inventario.elegir_receta_de_mesa()
	jugador.puede_moverse = false


## ¿Hay una mesa de trabajo a menos de 2 metros?
func cerca_de_mesa() -> bool:
	for p in get_tree().get_nodes_in_group("construcciones"):
		if p.pieza == "mesa" and p.global_position.distance_to(jugador.global_position) < 2.0:
			return true
	return false


## Fabrica una receta de datos/recetas.gd: gasta los ingredientes y te da el resultado.
func fabricar(indice: int) -> void:
	if supervivencia.esta_muerto:
		return
	var receta: Dictionary = DatosRecetas.RECETAS[indice]
	var nombre: String = OBJETOS[receta["resultado"]]["nombre"]
	if ventana_inventario.falta_mesa(indice):
		ventana_inventario.mostrar_nota("To craft %s you need to be next to a workbench" % nombre)
		return
	if not ventana_inventario.faltan_para(indice).is_empty():
		ventana_inventario.mostrar_nota("You're missing things to craft: " + nombre)
		return
	for tipo in receta["ingredientes"]:
		mochila.quitar(OBJETOS[tipo]["nombre"], receta["ingredientes"][tipo])
	sonar_mano("equipo/hebilla", -5.0, 0.8)
	Registro.anotar("fabricar", {"que": nombre})
	var cantidad: int = receta["cantidad"]
	var metidos := mochila.anadir(receta["resultado"], cantidad) as int
	if metidos < cantidad:
		soltar_en_suelo(receta["resultado"], cantidad - metidos)
		ventana_inventario.mostrar_nota("You crafted: %s (it doesn't fit in your backpack: you leave it on the ground)" % nombre)
	else:
		ventana_inventario.mostrar_nota("You crafted: %s%s" % [nombre, " x%d" % cantidad if cantidad > 1 else ""])


func _al_morir() -> void:
	if Red.activa():
		_caer_online()
		return
	if Partida.BORRAR_AL_MORIR and not en_patio() and not (modulo("planta") and modulo("planta").protege_partida()):
		Partida.borrar()
	jugador.morir()
	if ventana_inventario.abierta:
		ventana_inventario.alternar()
	if construccion.activo:
		construccion.salir()
	if primera_persona:
		cambiar_vista()  # para ver caer al personaje
	hud.borrar_aviso()
	# Tiempo sobrevivido: días completos y horas
	var horas_totales := int(((reloj.dia - 1) * 1440.0 + reloj.minutos - reloj.hora_inicio * 60.0) / 60.0)
	await get_tree().create_timer(1.2).timeout
	hud.mostrar_pantalla_final(floori(horas_totales / 24.0), horas_totales % 24)


## (online) Al caer no se acaba la partida: los demás siguen y tú te levantas a los 8 segundos.
func _caer_online() -> void:
	jugador.morir()
	if ventana_inventario.abierta:
		ventana_inventario.alternar()
	if construccion.activo:
		construccion.salir()
	if primera_persona:
		cambiar_vista()
	hud.borrar_aviso()
	hud.rotulo("YOU'RE DOWN", "You'll get back up in 8 seconds...", 5.0, false)
	await get_tree().create_timer(8.0).timeout
	if not is_inside_tree():
		return
	supervivencia.esta_muerto = false
	supervivencia.salud = 50.0
	supervivencia.hambre = maxf(supervivencia.hambre, 30.0)
	supervivencia.sed = maxf(supervivencia.sed, 30.0)
	supervivencia.cambiado.emit()
	jugador.muerto = false
	# Se incorpora en medio segundo (antes aparecía de pie de golpe)
	var pararse := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	pararse.tween_property(jugador.modelo, "rotation:x", 0.0, 0.5)
	pararse.tween_property(jugador.modelo, "position:y", 0.0, 0.5)
	pararse.chain().tween_callback(func(): jugador.puede_moverse = true)
	mostrar_mensaje("You got back up. Be careful!", 3.0)


## Cambia entre los caminos de tierra nuevos y las losas de antes (menú F2).
func aplicar_estilo_caminos() -> void:
	for n in get_tree().get_nodes_in_group("camino_viejo"):
		n.visible = not Ajustes.caminos_nuevos
	for n in get_tree().get_nodes_in_group("camino_nuevo"):
		n.visible = Ajustes.caminos_nuevos
	if mundo_grande:
		mundo_grande.cambiar_estilo_camino()  # el sendero de la bici (y el suelo que pinta debajo)
