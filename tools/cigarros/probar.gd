extends SceneTree
## Fotos del cigarrillo de cerca, con ventana invisible y sin atrapar el ratón:
##   QUIETO_MAX=240 tools/capturas_luz/godot_quieto.sh --path . -s res://tools/cigarros/probar.gd -- CARPETA [parte ...]
## Partes: fp, tp, noche (sin ninguna, fp y tp); con "todo", tres encuadres por foto en tp

const ENCENDER := {"1_saca": 0.5, "2_llama": 1.15, "3_prende": 1.6, "4_baja": 2.45}
const CALADA := {"5_sube": 0.3, "6_calada": 1.1, "7_baja": 2.0}

var carpeta := "/tmp"
var partes: PackedStringArray
var mundo: Node
var vicios: Node
var camara: Camera3D
var encuadre := ""


func _initialize() -> void:
	root.disable_3d = true
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var a := OS.get_cmdline_user_args()
	carpeta = a[0]
	partes = a.slice(1)
	var aj := root.get_node("Ajustes")
	aj.mapa_aleatorio = false
	aj.intro = false
	aj.hora_inicio = 10
	aj.ahorro["precalentar"] = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_todo.call_deferred()


func espera(n := 4) -> void:
	for i in n:
		await process_frame


func toca(parte: String) -> bool:
	return parte in partes or (partes.is_empty() and parte != "noche")


func foto(nombre: String) -> void:
	Engine.time_scale = 0.0
	root.disable_3d = false
	for e in ((["cuerpo", "mano", "cara"] if "todo" in partes else ["cuerpo"]) if camara else [""]):
		encuadre = e
		if camara:
			_encuadrar()
		await espera(5)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s%s.jpg" % [carpeta, nombre, "_" + e if e else ""], 0.92)
	root.disable_3d = true
	Engine.time_scale = 1.0


func _encuadrar() -> void:
	var yo = vicios.yo
	var cab: Node3D = yo._rig["cabeza"]
	var frente: Vector3 = vicios._boca()[1]
	frente.y = 0.0
	frente = frente.normalized()
	var lado := frente.cross(Vector3.UP)
	match encuadre:
		"cuerpo":
			camara.global_position = cab.global_position + frente * 1.7 - lado * 0.9 + Vector3(0, -0.15, 0)
			camara.look_at(cab.global_position + Vector3(0, -0.35, 0))
		"mano":
			var m: Vector3 = yo.cigarro.global_position
			camara.global_position = m + frente * 0.32 - lado * 0.22 + Vector3(0, 0.12, 0)
			camara.look_at(m)
		"cara":
			camara.global_position = cab.global_position + frente * 0.62 - lado * 0.5 + Vector3(0, 0.02, 0)
			camara.look_at(cab.global_position + frente * 0.06 + Vector3(0, -0.02, 0))


func hasta(reloj: String, cuanto: float) -> void:
	while vicios.get(reloj) >= 0.0 and vicios.get(reloj) < cuanto:
		await process_frame


func fumar(prefijo: String) -> void:
	vicios.usar_objeto("cigarrillos", {})
	await espera(2)
	for n in ENCENDER:
		await hasta("_t_encender", ENCENDER[n])
		await foto(prefijo + n)
	print("ENCENDIDO: coolness ", vicios.coolness, " quedan ", mundo.mochila.cantidad(vicios._nombre("cigarrillos")))
	while vicios._t_encender >= 0.0:
		await process_frame
	await create_timer(0.7).timeout
	await foto(prefijo + "4b_humo")
	await create_timer(1.6).timeout
	await foto(prefijo + "4c_reposo")
	vicios._espera_calada = 0.0
	await espera(3)
	for n in CALADA:
		await hasta("_t_calada", CALADA[n])
		await foto(prefijo + n)
	while vicios._t_calada >= 0.0:
		await process_frame
	mundo.hud.visible = camara == null
	await create_timer(0.6).timeout
	await foto(prefijo + "8_humo")
	mundo.hud.visible = false
	print("CALADA: coolness ", vicios.coolness)
	await create_timer(1.0).timeout
	await foto(prefijo + "9_humo")
	vicios._tirar_colilla()
	await espera(40)


func _todo() -> void:
	await espera(5)
	mundo = current_scene
	while mundo == null or mundo.get("jugador") == null or mundo.get("arsenal") == null:
		await espera(5)
		mundo = current_scene
	await espera(20)
	print("CARGADO en %d s" % (Time.get_ticks_msec() / 1000))
	root.size = Vector2i(960, 540)
	mundo.depuracion.inmortal = true
	mundo.clima.poner("despejado", 600.0)
	mundo.reloj.minutos = 10 * 60.0
	vicios = mundo.modulo("vicios")
	for r in mundo.find_children("*", "Node", true, false).filter(func(n): return n.get_script() and n.get_script().resource_path.ends_with("raton_fp.gd")):
		r.process_mode = Node.PROCESS_MODE_DISABLED
	print("AL EMPEZAR: cigarrillos ", mundo.mochila.cantidad(vicios._nombre("cigarrillos")), " coolness ", vicios.coolness)
	mundo.hud.visible = false
	if toca("noche"):
		mundo.reloj.minutos = 23 * 60.0
		await espera(30)
	if toca("fp"):
		mundo.primera_persona = true
		mundo.jugador.primera_persona = true
		await espera(20)
		await fumar("fp")
		mundo.primera_persona = false
		mundo.jugador.primera_persona = false
		await espera(20)
	if toca("tp"):
		camara = Camera3D.new()
		camara.fov = 45.0
		camara.near = 0.02
		root.add_child(camara)
		camara.current = true
		await fumar("tp")
	var d: Dictionary = JSON.parse_string(JSON.stringify(vicios.guardar()))
	var antes: int = vicios.coolness
	vicios.coolness = 0
	vicios.cargar(d)
	print("GUARDAR Y CARGAR: ", antes, " -> ", vicios.coolness)
	print("FIN")
	quit()
