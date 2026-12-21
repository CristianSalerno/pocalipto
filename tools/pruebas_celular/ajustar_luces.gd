extends SceneTree
## Barras para ajustar la luz de la noche en vivo (farolas, linterna del celular, noche).
## Partida de noche, dentro de una casa, sin infectados. F7 muestra/oculta las barras (y suelta el ratón).
## Cada cambio se guarda solo en _capturas_celular/ajuste_luces.txt.
##   tools/pruebas_celular/ajustar_luces.sh

var n := 0
var mundo: Node
var valores := {}
var panel: Control
var raton_libre := true

const BARRAS := [
	["Noche: luz general", "amb", 0.0, 0.4, 0.085, 0.005],
	["Noche: luna", "luna", 0.0, 0.6, 0.13, 0.01],
	["Farola: fuerza", "f_fuerza", 0.0, 60.0, 27.0, 0.5],
	["Farola: ancho (grados)", "f_ancho", 20.0, 89.0, 68.0, 1.0],
	["Farola: borde (bajo = suave)", "f_borde", 0.1, 6.0, 1.0, 0.1],
	["Farola: alcance (m)", "f_alcance", 4.0, 25.0, 12.0, 0.5],
	["Farola: calidez (0 blanca · 1 naranja)", "f_calidez", 0.0, 1.0, 0.25, 0.01],
	["Farola: cono visible", "f_cono", 0.0, 0.05, 0.0024, 0.0004],
	["Farola: luz en el aire (bruma)", "f_bruma", 0.0, 5.0, 0.5, 0.05],
	["Linterna: fuerza", "l_fuerza", 0.0, 100.0, 40.0, 1.0],
	["Linterna: ancho (grados)", "l_ancho", 10.0, 70.0, 35.0, 1.0],
	["Linterna: borde (bajo = suave)", "l_borde", 0.1, 4.0, 0.8, 0.05],
	["Linterna: alcance (m)", "l_alcance", 4.0, 30.0, 14.0, 0.5],
	["Linterna: se apaga a lo lejos", "l_caida", 0.2, 4.0, 1.3, 0.05],
]
const ARCHIVO := "res://_capturas_celular/ajuste_luces.txt"


func _initialize() -> void:
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_d: float) -> bool:
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	n += 1
	if n % 30 == 0:
		for z in mundo.get_tree().get_nodes_in_group("enemigos"):
			if not z.is_queued_for_deletion():
				z.queue_free()
	if n == 30:
		mundo.reloj.minutos = 22 * 60
		_crear_barras()
	if n > 30:
		mundo.reloj.minutos = 22 * 60  # la noche quieta
		if Input.is_key_pressed(KEY_F7) and n % 1 == 0 and not _f7:
			_f7 = true
			panel.visible = not panel.visible
		elif not Input.is_key_pressed(KEY_F7):
			_f7 = false
		var raton = mundo.get("raton_fp")
		if raton:
			raton.process_mode = Node.PROCESS_MODE_DISABLED if panel.visible else Node.PROCESS_MODE_INHERIT
		if panel.visible and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	return false

var _f7 := false


func _crear_barras() -> void:
	var guardado := {}
	var f := FileAccess.open(ARCHIVO, FileAccess.READ)
	if f:
		for linea in f.get_as_text().split("\n"):
			var p := linea.split(" = ")
			if p.size() == 2:
				guardado[p[0].strip_edges()] = float(p[1])
	var capa := CanvasLayer.new()
	capa.layer = 120
	root.add_child(capa)
	panel = PanelContainer.new()
	panel.position = Vector2(16, 140)
	capa.add_child(panel)
	var caja := VBoxContainer.new()
	caja.custom_minimum_size.x = 420
	panel.add_child(caja)
	var titulo := Label.new()
	titulo.text = "Luces de noche   (F7 oculta)"
	caja.add_child(titulo)
	for b in BARRAS:
		var clave: String = b[1]
		valores[clave] = guardado.get(clave, b[4])
		var et := Label.new()
		et.name = "E_" + clave
		caja.add_child(et)
		var barra := HSlider.new()
		barra.min_value = b[2]
		barra.max_value = b[3]
		barra.step = b[5]
		barra.value = valores[clave]
		barra.focus_mode = Control.FOCUS_NONE
		barra.custom_minimum_size.x = 400
		barra.value_changed.connect(func(v: float):
			valores[clave] = v
			et.text = "%s: %s" % [b[0], snappedf(v, b[5])]
			_aplicar()
			_guardar())
		et.text = "%s: %s" % [b[0], snappedf(valores[clave], b[5])]
		caja.add_child(barra)
	_aplicar()


func _aplicar() -> void:
	var M = mundo.get_script()
	M.N_AMBIENTE_NOCHE_ENERGIA = valores["amb"]
	M.N_LUNA_ENERGIA = valores["luna"]
	M.N_FAROLA_ENERGIA = valores["f_fuerza"]
	var calido := Color(1.0, 0.68, 0.38)
	var color := Color(1.0, 0.97, 0.93).lerp(calido, valores["f_calidez"])
	for l in mundo.get_tree().get_nodes_in_group("farolas"):
		l.spot_angle = valores["f_ancho"]
		l.spot_angle_attenuation = valores["f_borde"]
		l.spot_range = valores["f_alcance"]
		l.light_color = color
		l.light_volumetric_fog_energy = valores["f_bruma"]
	var mat = load("res://scripts/3d/atrezo.gd").get("_mat_farola")
	if mat:
		mat.set_shader_parameter("intensidad", valores["f_cono"])
		mat.set_shader_parameter("color", color.lerp(Color.WHITE, 0.3))
	var luz: SpotLight3D = mundo.movil.get("luz")
	if luz:
		luz.light_energy = valores["l_fuerza"]
		luz.spot_angle = valores["l_ancho"]
		luz.spot_angle_attenuation = valores["l_borde"]
		luz.spot_range = valores["l_alcance"]
		luz.spot_attenuation = valores["l_caida"]


func _guardar() -> void:
	var t := "Ajuste de luces de noche\n"
	for k in valores:
		t += "%s = %s\n" % [k, valores[k]]
	var f := FileAccess.open(ARCHIVO, FileAccess.WRITE)
	if f:
		f.store_string(t)
		f.close()
