extends SceneTree
## Cigarros al empezar, puntos de coolness y guardar/cargar (CI-01), sin ventana:
##   godot --headless --path . -s res://tools/cigarros/cuentas.gd

var fallos := 0


func _initialize() -> void:
	var aj := root.get_node("Ajustes")
	aj.mapa_aleatorio = false
	aj.intro = false
	aj.hora_inicio = 10
	aj.ahorro["precalentar"] = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_todo.call_deferred()


func mira(que: String, bien: bool, dato: Variant) -> void:
	print("%s  %s  (%s)" % ["BIEN" if bien else "MAL ", que, dato])
	fallos += 0 if bien else 1


func _todo() -> void:
	var mundo: Node = null
	while mundo == null or mundo.get("jugador") == null or mundo.get("arsenal") == null:
		await process_frame
		mundo = current_scene
	for i in 20:
		await process_frame
	mundo.depuracion.inmortal = true
	var v: Node = mundo.modulo("vicios")
	var nombre: String = v._nombre("cigarrillos")
	var al_empezar: int = mundo.mochila.cantidad(nombre)
	mira("cigarros al empezar", al_empezar == v.EMPIEZA_CON, al_empezar)
	mira("sin coolness", v.coolness == 0, v.coolness)
	v.usar_objeto("cigarrillos", {})
	mira("empieza a encender", v._t_encender >= 0.0, v._t_encender)
	while v._t_encender >= 0.0:
		await process_frame
	mira("encender suma", v.coolness == v.COOL_ENCENDER, v.coolness)
	mira("hay hilo de humo", v._humazo.punta != null, v._humazo.punta)
	v._espera_calada = 0.0
	await process_frame
	await process_frame
	while v._t_calada >= 0.0:
		await process_frame
	mira("la calada suma", v.coolness == v.COOL_ENCENDER + v.COOL_CALADA, v.coolness)
	var e: Dictionary = mundo.hud.estados._por_id.get("coolness", {})
	mira("sale en pantalla", not e.is_empty() and e["intensidad"].call() > 0.0, e["efecto"].call() if e else "no está")
	v.cigarro = 0.01
	for i in 30:
		await process_frame
	var total: int = v.COOL_ENCENDER + v.COOL_CALADA + v.COOL_TERMINAR
	mira("terminarlo suma", v.coolness == total and v.cigarro <= 0.0, v.coolness)
	var d: Dictionary = JSON.parse_string(JSON.stringify(v.guardar()))
	v.coolness = 0
	v.cargar(d)
	mira("se guarda y se carga", v.coolness == total, v.coolness)
	v._sumar_coolness(300)
	mira("rango más alto", v.rango_cool() == v.RANGOS_COOL.size() - 1, v.RANGOS_COOL[v.rango_cool()][1])
	print("FALLOS: %d" % fallos)
	quit(fallos)
