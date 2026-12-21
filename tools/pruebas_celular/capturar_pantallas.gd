extends SceneTree
## Saca una captura de cada pantalla del celular (P3-84), en tercera persona, sin robar el foco:
##   QUIETO_MAX=150 tools/capturas_luz/godot_quieto.sh --path . -s res://tools/pruebas_celular/capturar_pantallas.gd -- _capturas_celular/
## Deja <carpeta>/pantalla_<nombre>.png (solo el teléfono) y guido_<n>.png (el muñeco con el teléfono).

var n := 0
var mundo: Node = null
var cel: Node = null
var carpeta := "_capturas_celular/"
var paso := -1
var espera := 0
var pasos: Array = []
var solo_guido := false
var _sacada := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		carpeta = args[0]
	solo_guido = args.size() >= 2 and args[1] == "guido"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 14
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _preparar() -> void:
	var ahora := Time.get_ticks_msec()
	cel.falsos = {7: "Ana", 8: "Leo"}
	cel.contactos = {7: {"rayas": 3, "visto": ahora, "oido": ahora + 600000}, 8: {"rayas": 0, "visto": ahora - 300000, "oido": 0}}
	cel.forzar_rayas = 3
	cel.carga = 64.0
	cel._conv("p7").append_array([
		{"de": "Ana", "texto": "Where are you?", "estado": "leido", "hora": "13:02"},
		{"de": "me", "texto": "At the gas station", "estado": "enviado", "hora": "13:03"},
		{"de": "Ana", "texto": "Careful, 3 infected by the pumps", "estado": "leido", "hora": "13:05"},
		{"de": "me", "texto": "On my way", "estado": "pendiente", "hora": "13:06"},
	])
	cel.no_leidos = {"p8": 2}
	# El celular queda quieto (sin red de verdad cortaría la llamada y el mapa de los de mentira):
	# cada paso pone a mano lo que hace falta y redibuja.
	cel.set_process(false)
	cel.rayas = 3
	pasos = [
		["inicio", func(): cel._ir("inicio")],
		["inicio_linterna", func(): cel.luz_encendida = true; cel.modo_sonido = "vibrar"; cel.cursor = 5; cel._rehacer()],
		["mensajes", func(): cel.luz_encendida = false; cel.modo_sonido = "timbre"; cel._ir("mensajes")],
		["chat", func(): cel.chat_con = "p7"; cel._ir("chat")],
		["frases", func(): cel._ir("frases"); cel.cursor = 3; cel._rehacer()],
		["contactos", func(): cel._ir("contactos")],
		["ubicacion", func(): cel.vivo_queda = 84.0; cel._ir("ubicacion")],
		["mapa", func(): cel.vivo_queda = 0.0; cel.envio_mapa = {"para": 7, "nombre": "Ana", "progreso": 0.42}; cel._ir("mapa_envio")],
		["llamada_entrante", func(): cel.envio_mapa = {}; cel.llamada = {"clave": "p7", "para": 7, "estado": "entrante", "t": 0.0}; cel._ir("llamada")],
		["llamada", func(): cel.llamada = {"clave": "p7", "para": 7, "estado": "hablando", "t": 73.0}; cel._ir("llamada")],
		["cargar", func(): cel.llamada = {}; cel.snd_propio.stop(); cel._ir("cargar")],
		["aviso_mensaje", func(): cel._ir("inicio"); cel._avisar("Leo: Need help! (M)", "mensajes", 30.0)],
		["bateria_baja", func(): cel.carga = 12.0; cel._avisar("Phone battery low (15%)", "bateria", 30.0)],
		["sin_senal", func(): cel._t_aviso = 0.0; cel._aviso = ""; cel.carga = 64.0; cel.rayas = 0; cel._ir("mensajes")],
		["senal_floja", func(): cel.rayas = 1; cel._ir("inicio")],
		["mojado", func(): cel.rayas = 3; cel.humedad = 0.85; cel._parpadeo = 0.25; cel._ir("inicio")],
		["sin_bateria", func(): cel.humedad = 0.0; cel._parpadeo = 0.0; cel.carga = 0.0; cel._rehacer()],
	]


func _process(_delta: float) -> bool:
	n += 1
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null or mundo.get("movil") == null:
		return false
	cel = mundo.movil
	if n < 420:  # (espera a que se vaya el cartel del día 1)
		return false
	if n == 420:
		mundo.reloj.minutos_por_segundo = 0.0
		mundo.clima.fijo = true
		mundo.depuracion.inmortal = true
		_preparar()
		if solo_guido:
			pasos = pasos.slice(0, 6)
		cel.alternar()
		cel.aparato.position = cel._sitio(true)  # (sin esperar a que suba)
		return false
	espera += 1
	if espera < 12:
		return false
	espera = 0
	if paso >= 0 and paso < pasos.size() and not _sacada:
		_foto_telefono(pasos[paso][0])
		_sacada = true  # (la foto sale al final de este fotograma: el paso siguiente, en la vuelta que viene)
		espera = 6
		return false
	_sacada = false
	paso += 1
	if paso < pasos.size():
		pasos[paso][1].call()
		return false
	if paso == pasos.size():
		cel.set_process(true)
		cel.carga = 64.0
		cel._ir("inicio")
		_foto_entera("juego_con_celular")
		return false
	# Guido con el teléfono en la mano, de cerca (cámara de fotos delante de él)
	var j: Node3D = mundo.jugador
	if paso == pasos.size() + 1:
		cel.visible = false
		var foto := Camera3D.new()
		foto.name = "CamaraFoto"
		mundo.add_child(foto)
		var delante := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
		var derecha := Vector3(-delante.z, 0, delante.x)
		foto.global_position = j.global_position + delante * 1.7 + derecha * 0.8 + Vector3(0, 1.55, 0)
		foto.look_at(j.global_position + Vector3(0, 1.3, 0))
		foto.fov = 45.0
		foto.current = true
	if paso == pasos.size() + 2:
		_foto_entera("guido_mirando")
		print("celular_t = ", j.celular_t)
	if paso == pasos.size() + 3:
		cel.alternar()  # lo guarda
		cel.visible = false
	if paso == pasos.size() + 4:
		print("celular_t al guardar = ", j.celular_t)
		cel.alternar()  # lo vuelve a sacar: foto a mitad de camino
		cel.visible = false
		espera = 6
	if paso == pasos.size() + 5:
		_foto_entera("guido_sacando")
		print("celular_t sacando = ", j.celular_t)
	if paso >= pasos.size() + 7:
		print("CAPTURAS HECHAS en ", carpeta)
		quit(0)
	return false


func _foto_telefono(nombre: String) -> void:
	var a: Control = cel.aparato
	var vista := root.get_visible_rect().size
	RenderingServer.frame_post_draw.connect(func():
		var img := root.get_texture().get_image()
		var f := Vector2(img.get_size()) / vista  # (en pantallas retina la imagen es más grande)
		var r := Rect2i(Vector2i(a.global_position * f), Vector2i(a.size * a.scale * f))
		r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		img.get_region(r).save_png(carpeta + "pantalla_" + nombre + ".png"), CONNECT_ONE_SHOT)


func _foto_entera(nombre: String) -> void:
	RenderingServer.frame_post_draw.connect(func():
		root.get_texture().get_image().save_png(carpeta + nombre + ".png"), CONNECT_ONE_SHOT)
