extends SceneTree
## Prueba automática del celular nuevo en solitario (sin online).
##   godot --headless --path . -s res://tools/pruebas_celular/probar_solo.gd
##   (con ventana y captura: tools/capturas_luz/godot_quieto.sh --path . -s res://tools/pruebas_celular/probar_solo.gd -- /tmp/celular)
## Al final escribe "TODO BIEN" o la lista de fallos.

var n := 0
var mundo: Node = null
var cel: Node = null
var fallos: Array[String] = []
var carpeta := ""
var paso := 0
var t_paso := 0
var zombi: Node3D = null
var bici: Node3D = null
var datos := {}
var _desde := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		carpeta = args[0]
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 22  # de noche (para ver la linterna)
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _ok(condicion: bool, que: String) -> void:
	print(("  ok   " if condicion else "  FALLA ") + que)
	if not condicion:
		fallos.append(que)


func _process(_delta: float) -> bool:
	n += 1
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null or mundo.get("movil") == null:
		return false
	cel = mundo.movil
	if n < 30:
		return false
	t_paso += 1
	match paso:
		0:
			_ok(cel.has_method("red_recibir"), "el celular nuevo está puesto")
			mundo.reloj.minutos_por_segundo = 0.0
			mundo.clima.fijo = true
			mundo.depuracion.inmortal = true
			_siguiente()
		1:
			if t_paso < 5:
				return false
			print("señal en casa: calidad %.2f, rayas %d" % [cel.calidad, cel.rayas])
			_ok(cel.rayas >= 3, "en el barrio hay buena señal")
			var lejos: float = Senal().calidad(mundo, Vector3(mundo.tamano_mapa.x / 2.0 + 3000.0, 0, mundo.tamano_mapa.y / 2.0 + 3000.0))
			print("señal en el campo a 4 km: %.2f" % lejos)
			_ok(Senal().rayitas(lejos) == 0, "lejos en el campo no hay señal")
			_ok(Senal().calidad(mundo, Vector3(mundo.tamano_mapa.x / 2.0, -5.0, mundo.tamano_mapa.y / 2.0)) < 0.1, "bajo tierra no hay señal")
			mundo.nivel_radiacion = 0.8
			var con_rad: float = Senal().calidad(mundo, mundo.jugador.global_position)
			mundo.nivel_radiacion = 0.0
			_ok(con_rad < cel.calidad * 0.5, "la radiación baja la señal")
			mundo.clima.poner("tormenta", 100.0)
			var con_tormenta: float = Senal().calidad(mundo, mundo.jugador.global_position)
			mundo.clima.poner("despejado", 100.0)
			print("señal con tormenta: %.2f" % con_tormenta)
			_ok(con_tormenta < cel.calidad * 0.75, "la tormenta baja la señal")
			_siguiente()
		2:
			# Abrir, menú, linterna, gasto
			cel.alternar()
			_ok(cel.abierto, "se abre con M")
			cel.carga = 50.0
			_siguiente()
		3:
			if t_paso < 3:
				return false
			_ok(cel.opciones.size() >= 8, "el menú de inicio tiene sus 8 opciones")
			cel._elegir(5)  # Flashlight
			_ok(cel.luz_encendida, "la linterna del celular se enciende")
			_siguiente()
		4:
			if t_paso < 3:
				return false
			_ok(cel.luz.visible, "la luz del celular se ve")
			var antes: float = cel.carga
			for i in 60:
				cel._gastar(1.0)
			var con_luz: float = antes - cel.carga
			cel.luz_encendida = false
			cel.abierto = false
			antes = cel.carga
			for i in 60:
				cel._gastar(1.0)
			var guardado: float = antes - cel.carga
			print("gasto en 1 min: con linterna y pantalla %.2f %%, guardado %.3f %%" % [con_luz, guardado])
			_ok(con_luz > guardado * 10.0, "la linterna gasta mucho más que tenerlo guardado")
			_ok(guardado < 0.2, "guardado casi no gasta")
			cel.abierto = true
			_siguiente()
		5:
			# Mensaje a un contacto viejo: queda pendiente
			cel._abrir_chat("viejo:Mum")
			cel.mandar_mensaje("viejo:Mum", "I'm OK")
			var ultimo: Dictionary = cel.conversaciones["viejo:Mum"].back()
			_ok(ultimo["estado"] == "pendiente", "el mensaje a Mum queda pendiente (nunca llega)")
			_ok(cel.salida.size() == 1, "queda en la bandeja de salida")
			# Ubicación sin nadie
			cel.mandar_ubicacion(false)
			_ok(cel._resultado.contains("Nobody"), "compartir ubicación en solitario avisa que no hay nadie")
			_siguiente()
		6:
			# Timbre: un infectado a 10 m va a mirar
			var p: Vector3 = mundo.jugador.global_position
			for e in mundo.get_tree().get_nodes_in_group("enemigos"):
				if e.global_position.distance_to(p) < 40.0:
					e.global_position += Vector3(200, 0, 200)  # que no molesten
			zombi = mundo.crear_enemigo(p + Vector3(10, 0, 0))
			cel.alternar()  # guardado
			cel.modo_sonido = "timbre"
			_siguiente()
		7:
			if t_paso < 10:
				return false
			zombi.estado = "deambular"
			cel._recibir_mensaje(99, false, "test")
			_desde = Time.get_ticks_msec()
			_siguiente()
		8:
			if Time.get_ticks_msec() - _desde < 3000:
				return false
			print("estado del infectado tras el timbre: ", zombi.estado)
			_ok(zombi.estado in ["investigar", "sospechar", "perseguir", "atacar"], "el timbre atrae al infectado de cerca")
			zombi.global_position += Vector3(300, 0, 300)
			zombi.estado = "deambular"
			_ok(cel.no_leidos.get("p99", 0) == 1, "el mensaje queda sin leer")
			# En silencio no suena
			cel.modo_sonido = "silencio"
			cel.sonar("mensaje")
			_ok(not cel.snd_propio.playing, "en silencio no suena")
			cel.modo_sonido = "timbre"
			_siguiente()
		9:
			# Mojado: falla y se apaga a ratos
			cel.humedad = 1.0
			var apagones := 0
			for i in 600:
				cel._mojarse(0.1)
				if cel.apagon > 0.0:
					apagones += 1
			print("décimas de segundo apagado en 60 s mojado: ", apagones)
			_ok(apagones > 30, "mojado se apaga a ratos")
			cel.humedad = 0.0
			cel.apagon = 0.0
			_siguiente()
		10:
			# Cargar con la bici
			bici = CharacterBody3D.new()
			bici.set_script(load("res://scripts/3d/bici_3d.gd"))
			bici.tipo = "ebike"
			mundo.add_child(bici)
			bici.global_position = mundo.jugador.global_position + Vector3(1.2, 0, 0)
			bici.bateria = 80.0
			bici.set_physics_process(false)
			mundo.refugio = Vector3(99999, 0, 99999)  # (lejos: que no cargue el refugio)
			cel.carga = 20.0
			cel._enchufar()
			print("al enchufar: ", cel._resultado)
			_ok(cel.bici_cargando == bici, "se enchufa a la bici")
			_siguiente()
		11:
			if t_paso < 60:
				return false
			print("tras ~1 s enchufado: celular %.1f %%, bici %.1f %%" % [cel.carga, bici.bateria])
			_ok(cel.carga > 20.0, "el celular se carga con la bici")
			_ok(bici.bateria < 80.0, "la bici pierde batería")
			cel._desenchufar()
			_siguiente()
		12:
			# Interruptor F2: viejo y de vuelta
			cel.carga = 42.0
			mundo.depuracion._alternar_celular()
			_siguiente()
		13:
			if t_paso < 3:
				return false
			_ok(not mundo.movil.has_method("red_recibir"), "F2 pone el móvil viejo")
			mundo.depuracion._alternar_celular()
			_siguiente()
		14:
			if t_paso < 3:
				return false
			_ok(mundo.movil.has_method("red_recibir"), "F2 vuelve al celular nuevo")
			_ok(absf(mundo.movil.carga - 42.0) < 0.5, "al cambiar se conserva la batería")
			var g: Dictionary = mundo.movil.guardar()
			_ok(g.has("carga") and g.has("conversaciones"), "se guarda")
			# Pines en el mapa
			mundo.movil.pines.append({"peer": 5, "nombre": "Test", "pos": mundo.jugador.global_position + Vector3(10, 0, 0), "error": 12.0, "nacido": Time.get_ticks_msec(), "vivo": false})
			mundo.ventana_mapa.alternar()
			mundo.movil.alternar()
			mundo.movil._ir("inicio")
			_siguiente()
		15:
			if t_paso < 20:
				return false
			if carpeta != "":
				RenderingServer.frame_post_draw.connect(func():
					root.get_texture().get_image().save_png(carpeta + "_mapa.png"), CONNECT_ONE_SHOT)
			_siguiente()
		16:
			if t_paso < 5:
				return false
			mundo.ventana_mapa.alternar()
			_siguiente()
		17:
			if t_paso < 20:
				return false
			if carpeta != "":
				RenderingServer.frame_post_draw.connect(func():
					root.get_texture().get_image().save_png(carpeta + "_celular.png"), CONNECT_ONE_SHOT)
			_siguiente()
		18:
			# De noche, guardado, con la linterna del celular encendida
			if t_paso < 5:
				return false
			mundo.movil.alternar()
			mundo.reloj.minutos = 23 * 60
			mundo.movil.luz_encendida = true
			mundo.lleva_linterna = false
			_siguiente()
		19:
			if t_paso < 90:
				return false
			_ok(mundo.movil.luz.visible and mundo.movil.luz.is_inside_tree(), "de noche la luz del celular está encendida en el mundo")
			if carpeta != "":
				RenderingServer.frame_post_draw.connect(func():
					root.get_texture().get_image().save_png(carpeta + "_linterna_noche.png"), CONNECT_ONE_SHOT)
			_siguiente()
		20:
			if t_paso < 5:
				return false
			print("")
			print("TODO BIEN" if fallos.is_empty() else "FALLOS: " + ", ".join(fallos))
			quit(0 if fallos.is_empty() else 1)
	return false


func _siguiente() -> void:
	paso += 1
	t_paso = 0


func Senal():
	return load("res://scripts/celular/senal.gd")
