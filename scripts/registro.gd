extends Node
## REGISTRO: apunta en un archivo todo lo que pasa en la partida, para poder medir después cómo juega la gente
## (cuánto dura, de qué muere, qué usa, qué no encuentra, dónde va lento y qué errores salen).
##
## Un archivo por sesión en user://beta_logs/, con una línea JSON por suceso:
##   {"t": 63.2, "tipo": "arma", "de": "", "a": "pistola"}      ("t" = segundos desde que se abrió el juego)
##   Mac:     ~/Library/Application Support/Pocalipto-Caricatura/beta_logs
##   Windows: %APPDATA%\Pocalipto-Caricatura\beta_logs
## Se queda en la computadora de quien juega: el juego NO lo manda a ningún lado. El botón "Log files" del menú
## abre la carpeta para mandarlo a mano. Para resumirlos: python3 tools/registros/resumen.py archivo.jsonl
##
## Nunca apunta: la voz, lo que se escribe con el teclado, los nombres de los jugadores ni los códigos online.
##
## Para apuntar algo nuevo, desde cualquier sitio: Registro.anotar("tipo", {"dato": 1})
## En las pruebas (sin pantalla, con -s o en silencio) está apagado; POCALIPTO_REGISTRO=1 lo prende.

const CARPETA := "user://beta_logs"
## Nota para el probador, dentro de la misma carpeta
const NOTA := """POCALIPTO BETA LOGS

Each .jsonl file here is one play session: what you did, how the game ran and any errors.
If we ask you for your logs, zip this whole folder and send it to us.

Nothing in here is sent automatically. No voice, no typed chat, no passwords.
You can delete these files whenever you want.
"""
const MAX_ARCHIVOS := 30  # sesiones que se guardan; las más viejas se borran
const MAX_LINEAS := 60000  # tope por sesión (unos 10 MB): nunca llena el disco
const CADA_FOTO := 10.0  # segundos entre una foto del estado y la siguiente
const CADA_MIRADA := 0.2  # cada cuánto se mira si cambió algo (arma, vehículo, ventanas...)
const TIRON_MS := 50.0  # un fotograma más lento que esto se cuenta como tirón
const MAX_ERRORES := 200

var activo := false
var ruta := ""
var _archivo: FileAccess = null
var _lineas := 0
var _sucio := 0.0
var _errores: Logger = null
var _escena: Node = null
var _mundo: Node = null
var _antes := {}  # lo último que se vio de cada cosa
var _mochila := {}
var _acciones := {}  # tecla/acción -> veces desde la última foto
var _t_mirada := 0.0
var _t_foto := 0.0
var _fotogramas := 0
var _peor := 0.0
var _tirones := 0
var _ultimo_us := 0


## Lo que Godot avisa como error o advertencia (puede llegar desde cualquier hilo, por eso el candado).
class Oyente extends Logger:
	var candado := Mutex.new()
	var cola: Array[Dictionary] = []
	var vistos := {}

	func _log_error(funcion: String, archivo: String, linea: int, codigo: String, razon: String, _editor: bool, tipo: int, _pilas: Array[ScriptBacktrace]) -> void:
		candado.lock()
		var clave := "%s:%d:%s" % [archivo, linea, codigo]
		vistos[clave] = int(vistos.get(clave, 0)) + 1
		var veces: int = vistos[clave]
		# El mismo error repetido no llena el archivo: la 1.ª vez, la 10.ª, la 100.ª...
		if vistos.size() <= MAX_ERRORES and veces in [1, 10, 100, 1000, 10000]:
			cola.append({"clase": ["error", "aviso", "script", "shader"][clampi(tipo, 0, 3)], "donde": "%s:%d" % [archivo, linea],
				"funcion": funcion, "que": (razon if razon != "" else codigo).left(300), "veces": veces})
		candado.unlock()

	func sacar() -> Array[Dictionary]:
		candado.lock()
		var salen := cola
		cola = []
		candado.unlock()
		return salen


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var prueba: bool = load("res://scripts/partida.gd").es_prueba() or OS.get_environment("POCALIPTO_QUIETO") != ""
	if (prueba and OS.get_environment("POCALIPTO_REGISTRO") == "") or Engine.is_editor_hint():
		set_process(false)
		set_process_input(false)
		return
	_abrir()


func _abrir() -> void:
	DirAccess.make_dir_recursive_absolute(CARPETA)
	var viejos := _lista()
	var anterior_cortada := not viejos.is_empty() and not _cerro_bien(CARPETA.path_join(viejos[-1]))
	while viejos.size() >= MAX_ARCHIVOS:
		DirAccess.remove_absolute(CARPETA.path_join(viejos.pop_front()))
	ruta = CARPETA.path_join("pocalipto_%s_%d.jsonl" % [Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_"), OS.get_process_id()])
	_archivo = FileAccess.open(ruta, FileAccess.WRITE)
	if _archivo == null:
		set_process(false)
		set_process_input(false)
		return
	activo = true
	var nota := FileAccess.open(CARPETA.path_join("READ_ME.txt"), FileAccess.WRITE)
	if nota:
		nota.store_string(NOTA)
		nota.close()
	_errores = Oyente.new()
	OS.add_logger(_errores)
	var pantalla := DisplayServer.screen_get_size()
	anotar("sesion", {"version": version(), "motor": Engine.get_version_info()["string"], "fecha": Time.get_datetime_string_from_system(),
		"sistema": OS.get_name(), "sistema_version": OS.get_version(), "procesador": OS.get_processor_name(), "nucleos": OS.get_processor_count(),
		"grafica": RenderingServer.get_video_adapter_name(), "dibujado": RenderingServer.get_current_rendering_method(),
		"ram_gb": snappedf(OS.get_memory_info().get("physical", 0) / 1073741824.0, 0.1), "pantalla": [pantalla.x, pantalla.y],
		"hz": DisplayServer.screen_get_refresh_rate(), "idioma": OS.get_locale_language(), "sesion_anterior_cortada": anterior_cortada})
	_anotar_ajustes()


static func version() -> String:
	return String(ProjectSettings.get_setting("application/config/version", "dev"))


## Apunta un suceso. Si el registro está apagado no hace nada.
func anotar(tipo: String, datos := {}) -> void:
	if not activo or _lineas >= MAX_LINEAS:
		return
	_lineas += 1
	var linea := {"t": snappedf(Time.get_ticks_msec() / 1000.0, 0.01), "tipo": tipo}
	linea.merge(datos)
	_archivo.store_line(JSON.stringify(linea, "", false))
	if _sucio <= 0.0:
		_sucio = 1.0  # al disco como mucho una vez por segundo


## Un mensaje de los que salen en pantalla (scripts/3d/mundo_3d.gd, mostrar_mensaje), sin nombres de jugadores.
func mensaje(texto: String) -> void:
	if activo and texto != _antes.get("mensaje", ""):
		_antes["mensaje"] = texto
		anotar("mensaje", {"texto": _sin_nombres(texto)})


## Abre la carpeta de los registros en el Finder o el Explorador, con el de esta sesión elegido.
func abrir_carpeta() -> void:
	DirAccess.make_dir_recursive_absolute(CARPETA)
	if _archivo:
		_archivo.flush()
	OS.shell_show_in_file_manager(ProjectSettings.globalize_path(ruta if ruta != "" else CARPETA), true)


func _process(delta: float) -> void:
	if not activo:
		return
	var ahora := Time.get_ticks_usec()
	if _ultimo_us > 0:
		var ms := (ahora - _ultimo_us) / 1000.0
		_fotogramas += 1
		_peor = maxf(_peor, ms)
		if ms > TIRON_MS:
			_tirones += 1
	_ultimo_us = ahora
	var real := delta / maxf(Engine.time_scale, 0.01)
	_t_mirada += real
	_t_foto += real
	if _t_mirada >= CADA_MIRADA:
		_t_mirada = 0.0
		_mirar()
	if _t_foto >= CADA_FOTO:
		_foto()
	if _sucio > 0.0:
		_sucio -= real
		if _sucio <= 0.0:
			_archivo.flush()


## Cuenta qué acciones del juego se usan (no qué teclas se escriben).
func _input(evento: InputEvent) -> void:
	if not activo or evento is InputEventMouseMotion or not evento.is_pressed() or evento.is_echo():
		return
	if _mundo == null or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	for accion in InputMap.get_actions():
		if not String(accion).begins_with("ui_") and evento.is_action_pressed(accion):
			_acciones[String(accion)] = int(_acciones.get(String(accion), 0)) + 1


func _notification(que: int) -> void:
	if not activo:
		return
	match que:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			anotar("ventana", {"foco": false})
		NOTIFICATION_APPLICATION_FOCUS_IN:
			anotar("ventana", {"foco": true})
			_ultimo_us = 0


func _exit_tree() -> void:
	if not activo:
		return
	if is_instance_valid(_mundo):
		_foto()
	anotar("fin_sesion", {"segundos": roundi(Time.get_ticks_msec() / 1000.0)})
	activo = false
	OS.remove_logger(_errores)
	_archivo.close()


# ---------------------------------------------------------------- mirar qué cambió

func _mirar() -> void:
	for e in _errores.sacar():
		e["que"] = _sin_casa(e["que"])
		e["donde"] = _sin_casa(e["donde"])
		anotar("error", e)
	var escena := get_tree().current_scene
	if escena != _escena:
		_escena = escena
		_mundo = null
		if escena:
			anotar("escena", {"nombre": escena.scene_file_path.get_file().get_basename()})
			if escena.get("supervivencia") and escena.get("reloj"):
				_empezar_partida(escena)
	if not is_instance_valid(_mundo) or not _mundo.is_inside_tree():
		_mundo = null
		return
	_si_cambia("arma", _arma())
	_si_cambia("vehiculo", _vehiculo())
	_si_cambia("vista", "primera persona" if _mundo.primera_persona else "arriba")
	_si_cambia("inventario", _mundo.ventana_inventario != null and _mundo.ventana_inventario.abierta)
	_si_cambia("celular", _mundo.movil != null and _mundo.movil.get("abierto") == true)
	_si_cambia("linterna", _mundo.lleva_linterna)
	_si_cambia("construyendo", _mundo.construccion != null and _mundo.construccion.activo)
	_si_cambia("tutorial_paso", _mundo.tutorial_paso)
	_si_cambia("pausa", get_tree().paused)
	_si_cambia("mando", Ajustes.usando_mando)
	_si_cambia("jugadores", maxi(Red.jugadores.size(), 1) if Red.activa() else 0)


func _si_cambia(cual: String, valor: Variant) -> void:
	if _antes.get(cual) == valor:
		return
	var de: Variant = _antes.get(cual)
	_antes[cual] = valor
	if de != null:
		anotar(cual, {"de": de, "a": valor})


func _empezar_partida(mundo: Node) -> void:
	_mundo = mundo
	_antes = {}
	_mochila = mundo.mochila.contenido.duplicate()
	var carga := snappedf(_peor / 1000.0, 0.1)  # la carga es un solo fotograma larguísimo: no cuenta como tirón
	_t_foto = 0.0
	_fotogramas = 0
	_peor = 0.0
	_tirones = 0
	anotar("partida_empieza", {"carga_s": carga, "cargada": Ajustes.cargar_partida, "patio": Ajustes.patio_vehiculos, "decreto": Ajustes.decreto,
		"online": ("anfitrion" if Red.es_anfitrion() else "invitado") if Red.activa() else "no", "mochila": _mochila})
	_anotar_ajustes()
	mundo.reloj.nuevo_dia.connect(func(n: int): anotar("nuevo_dia", {"dia": n}))
	mundo.reloj.cambio_de_fase.connect(func(f: String): anotar("fase", {"fase": f}))
	mundo.clima.cambiado.connect(func(n: String): anotar("clima", {"clima": n}))
	mundo.mochila.cambiada.connect(_al_cambiar_mochila)
	mundo.supervivencia.muerto.connect(func(): anotar("muerte", _estado()))
	var planta: Node = mundo.modulo("planta")
	if planta:
		planta.partida_ganada.connect(func(_resumen: Dictionary): anotar("ganada", _estado()))


func _al_cambiar_mochila() -> void:
	if not is_instance_valid(_mundo):
		return
	var ahora: Dictionary = _mundo.mochila.contenido
	var cambios := {}
	for nombre in ahora:
		var d: int = int(ahora[nombre]) - int(_mochila.get(nombre, 0))
		if d != 0:
			cambios[nombre] = d
	for nombre in _mochila:
		if not ahora.has(nombre):
			cambios[nombre] = -int(_mochila[nombre])
	_mochila = ahora.duplicate()
	if not cambios.is_empty():
		anotar("mochila", {"cambios": cambios})


func _arma() -> String:
	if _mundo.arsenal and _mundo.arsenal.en_mano != "":
		return _mundo.arsenal.en_mano
	return "pistola" if _mundo.lleva_pistola else ("pala" if _mundo.lleva_pala else "")


func _vehiculo() -> String:
	var v: Node3D = _mundo.coche_actual
	if is_instance_valid(v):
		var modelo: Variant = v.get("modelo")
		return modelo if modelo is String else "vehiculo"  # hatch, bus, tractor...
	return "bici" if is_instance_valid(_mundo.bici_actual) else ""


# ---------------------------------------------------------------- la foto de cada 10 segundos

func _foto() -> void:
	var datos := {}
	if is_instance_valid(_mundo) and _mundo.is_inside_tree():
		datos = _estado()
		datos["infectados"] = get_tree().get_nodes_in_group("enemigos").size()
		if not _acciones.is_empty():
			datos["acciones"] = _acciones
	datos["fps"] = roundi(_fotogramas / maxf(_t_foto, 0.01))
	datos["peor_ms"] = snappedf(_peor, 0.1)
	datos["tirones"] = _tirones
	datos["memoria_mb"] = roundi(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)
	datos["video_mb"] = roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)
	anotar("foto", datos)
	_acciones = {}
	_t_foto = 0.0
	_fotogramas = 0
	_peor = 0.0
	_tirones = 0


func _estado() -> Dictionary:
	var s: Node = _mundo.supervivencia
	var p: Vector3 = _mundo.jugador.global_position
	return {"dia": _mundo.reloj.dia, "hora": snappedf(_mundo.reloj.hora(), 0.01), "pos": [snappedf(p.x, 0.1), snappedf(p.y, 0.1), snappedf(p.z, 0.1)],
		"salud": roundi(s.salud), "hambre": roundi(s.hambre), "sed": roundi(s.sed), "energia": roundi(s.energia), "radiacion": roundi(s.radiacion),
		"arma": _arma(), "vehiculo": _vehiculo(), "clima": _mundo.clima.actual}


func _anotar_ajustes() -> void:
	anotar("ajustes", {"modo_pantalla": Ajustes.modo_pantalla, "vsync": Ajustes.vsync, "limite_fps": Ajustes.limite_fps, "sombras": Ajustes.sombras,
		"resolucion": Ajustes.resolucion, "calidad_alta": Ajustes.calidad_alta, "muy_baja": Ajustes.muy_baja, "volumen": Ajustes.volumen, "voz": Ajustes.voz_activa,
		"brillo": Ajustes.brillo, "fov": Ajustes.fov})


# ---------------------------------------------------------------- limpieza y archivos

func _sin_nombres(texto: String) -> String:
	for id in Red.jugadores:
		var nombre := String(Red.jugadores[id].get("nombre", ""))
		if nombre != "":
			texto = texto.replace(nombre, "<player>")
	return texto


## La carpeta personal lleva el nombre de la persona: se cambia por ~
func _sin_casa(texto: String) -> String:
	for variable in ["HOME", "USERPROFILE"]:
		var casa := OS.get_environment(variable)
		if casa != "":
			texto = texto.replace(casa, "~").replace(casa.replace("\\", "/"), "~")
	return texto


func _lista() -> Array:
	var archivos := Array(DirAccess.get_files_at(CARPETA)).filter(func(a: String): return a.begins_with("pocalipto_") and a.ends_with(".jsonl"))
	archivos.sort()  # el nombre empieza por la fecha: el más viejo, primero
	return archivos


## ¿Acabó con "fin_sesion"? Si no, el juego se cerró de golpe (o lo mataron).
func _cerro_bien(archivo: String) -> bool:
	var f := FileAccess.open(archivo, FileAccess.READ)
	if f == null:
		return true
	f.seek(maxi(f.get_length() - 200, 0))
	return f.get_buffer(200).get_string_from_utf8().contains("\"fin_sesion\"")
