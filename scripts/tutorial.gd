extends CanvasLayer
## TUTORIAL: después de la viñeta de la fábrica, te va diciendo qué hacer paso a paso.
## Cada paso se cumple haciendo lo que pide (o pasa solo al rato). F1: saltar el tutorial.
## Arriba en el centro sale un cartel con el paso y una flecha que señala adónde ir.

signal terminado

const PASOS := [
	{"titulo": "¡CORRE!", "texto": "La fábrica está llena de infectados. Mantén Shift y muévete con WASD para alejarte.", "tipo": "lejos_fabrica"},
	{"titulo": "BUSCA UN REFUGIO", "texto": "Sigue la carretera hacia el este (la flecha). Allí hay un barrio con casas.", "tipo": "barrio"},
	{"titulo": "ENTRA EN UNA CASA", "texto": "Acércate a una puerta y pulsa E para abrirla.", "tipo": "puerta"},
	{"titulo": "REGISTRA LOS MUEBLES", "texto": "Junto a un armario o una cajonera, pulsa E: dentro puede haber comida, agua o materiales.", "tipo": "registrar"},
	{"titulo": "TU MOCHILA", "texto": "Pulsa Tab para abrir la mochila. Ahí comes, bebes, te curas y fabricas cosas (E).", "tipo": "mochila"},
	{"titulo": "CUIDA DE TI", "texto": "Mira las barras de abajo: si el hambre o la sed llegan a 0, empiezas a perder salud.", "tipo": "esperar", "segundos": 8.0},
	{"titulo": "LA NOCHE ES PELIGROSA", "texto": "De noche llegan hordas. Pulsa B para construir y tapa puertas y ventanas con barricadas.", "tipo": "construir"},
	{"titulo": "¡A SOBREVIVIR!", "texto": "V: primera persona · J: mapa · 1: pistola · L: linterna · M: móvil · H: teclas. ¡Suerte!", "tipo": "esperar", "segundos": 9.0},
]
## Los mismos textos para quien juega con el mando de PS5
const TEXTOS_MANDO := [
	"La fábrica está llena de infectados. Mantén L2 y mueve el stick izquierdo para alejarte.",
	"Sigue la carretera hacia el este (la flecha). Allí hay un barrio con casas.",
	"Acércate a una puerta y pulsa ✕ para abrirla.",
	"Junto a un armario o una cajonera, pulsa ✕: dentro puede haber comida, agua o materiales.",
	"Pulsa △ para abrir la mochila. Ahí comes, bebes, te curas y fabricas cosas (✕).",
	"Mira las barras de abajo: si el hambre o la sed llegan a 0, empiezas a perder salud.",
	"De noche llegan hordas. Pulsa ← en la cruceta para construir y tapa puertas y ventanas con barricadas.",
	"R3: primera persona · Panel táctil: mapa · R1: pistola · ↑: linterna · ↓: móvil · Create: botones. ¡Suerte!",
]
var _tiempo_saltar := 0.0  # con el mando: mantener Create para saltar el tutorial

var mundo: Node
var paso := 0
var tiempo := 0.0
var activo := false
var panel: PanelContainer
var lbl_titulo: Label
var lbl_texto: Label
var lbl_paso: Label
var flecha: Control
var objetivo := Vector3.INF  # adónde señala la flecha


func empezar(p_mundo: Node, desde := 0) -> void:
	mundo = p_mundo
	paso = desde
	activo = paso < PASOS.size()
	layer = 6
	_crear_panel()
	_mostrar()


func _crear_panel() -> void:
	var fuente: Font = load("res://assets/fuentes/Bangers.ttf")
	panel = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	panel.offset_left = -300
	panel.offset_right = 300
	panel.offset_top = 64
	panel.grow_vertical = Control.GROW_DIRECTION_END
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.97, 0.94, 0.86, 0.95)
	fondo.border_color = Color(0.08, 0.07, 0.06)
	fondo.set_border_width_all(3)
	fondo.set_corner_radius_all(4)
	fondo.set_content_margin_all(12)
	fondo.shadow_color = Color(0, 0, 0, 0.45)
	fondo.shadow_size = 8
	fondo.shadow_offset = Vector2(4, 4)
	panel.add_theme_stylebox_override("panel", fondo)
	add_child(panel)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 2)
	panel.add_child(columna)
	var arriba := HBoxContainer.new()
	columna.add_child(arriba)
	lbl_titulo = Label.new()
	lbl_titulo.add_theme_font_override("font", fuente)
	lbl_titulo.add_theme_font_size_override("font_size", 28)
	lbl_titulo.add_theme_color_override("font_color", Color(0.7, 0.12, 0.08))
	lbl_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arriba.add_child(lbl_titulo)
	lbl_paso = Label.new()
	lbl_paso.add_theme_font_size_override("font_size", 12)
	lbl_paso.add_theme_color_override("font_color", Color(0.35, 0.32, 0.28))
	arriba.add_child(lbl_paso)
	lbl_texto = Label.new()
	lbl_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_texto.custom_minimum_size = Vector2(570, 0)
	lbl_texto.add_theme_font_size_override("font_size", 17)
	lbl_texto.add_theme_color_override("font_color", Color(0.1, 0.09, 0.08))
	columna.add_child(lbl_texto)
	flecha = Control.new()
	flecha.set_script(load("res://scripts/tutorial_flecha.gd"))
	flecha.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	flecha.offset_left = -30
	flecha.offset_right = 30
	flecha.offset_top = 6
	flecha.offset_bottom = 60
	add_child(flecha)


func _mostrar() -> void:
	tiempo = 0.0
	if not activo:
		panel.visible = false
		flecha.visible = false
		return
	var p: Dictionary = PASOS[paso]
	lbl_titulo.text = p["titulo"]
	_poner_textos()
	panel.visible = true
	panel.pivot_offset = Vector2(300, 0)
	panel.scale = Vector2(0.9, 0.9)
	panel.modulate.a = 0.0
	var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(panel, "scale", Vector2.ONE, 0.4)
	t.tween_property(panel, "modulate:a", 1.0, 0.25)


func _poner_textos() -> void:
	if paso < 0 or paso >= PASOS.size():
		return
	var mando: bool = Ajustes.usando_mando
	lbl_texto.text = TEXTOS_MANDO[paso] if mando else PASOS[paso]["texto"]
	lbl_paso.text = "TUTORIAL %d/%d  ·  %s: saltar" % [paso + 1, PASOS.size(), "mantén Create" if mando else "F1"]


func _siguiente() -> void:
	paso += 1
	if paso >= PASOS.size():
		activo = false
		terminado.emit()
		mundo.mostrar_mensaje("Tutorial terminado. Pulsa H si olvidas alguna tecla.", 3.0)
	_mostrar()


func saltar() -> void:
	paso = PASOS.size()
	activo = false
	terminado.emit()
	_mostrar()


func _process(delta: float) -> void:
	if not activo or mundo == null or get_tree().paused:
		return
	if Input.is_key_pressed(KEY_F1):
		saltar()
		return
	_tiempo_saltar = _tiempo_saltar + delta if Input.is_action_pressed("ayuda") and Ajustes.usando_mando else 0.0
	if _tiempo_saltar > 1.2:
		saltar()
		return
	_poner_textos()  # por si cambias del teclado al mando (o al revés)
	tiempo += delta
	var p: Dictionary = PASOS[paso]
	var j: Vector3 = mundo.jugador.global_position
	objetivo = Vector3.INF
	var hecho := false
	match p["tipo"]:
		"lejos_fabrica":
			var f: Node3D = mundo.fabrica
			hecho = f == null or j.distance_to(f.global_position) > 45.0 or tiempo > 40.0
			objetivo = mundo.refugio
		"barrio":
			hecho = Rect2(Vector2.ZERO, Vector2(mundo.tamano_mapa)).has_point(Vector2(j.x, j.z))
			objetivo = mundo.refugio
		"puerta":
			for puerta in get_tree().get_nodes_in_group("puertas"):
				if puerta.abierta:
					hecho = true
			objetivo = mundo.refugio
		"registrar":
			for mueble in get_tree().get_nodes_in_group("muebles"):
				if mueble.get("registrado"):
					hecho = true
		"mochila":
			hecho = mundo.ventana_inventario.abierta
		"construir":
			hecho = mundo.construccion.activo
		"esperar":
			hecho = tiempo > p["segundos"]
	# La flecha: dirección del objetivo vista desde arriba (el norte de la pantalla es -Z)
	flecha.visible = objetivo != Vector3.INF
	if flecha.visible:
		var hacia := objetivo - j
		var angulo := atan2(hacia.x, -hacia.z)
		if mundo.primera_persona:
			angulo -= -mundo.jugador.mirando  # en primera persona, relativo a donde miras
		flecha.angulo = angulo
		flecha.distancia = Vector2(hacia.x, hacia.z).length()
	if hecho and tiempo > 1.0:
		_siguiente()
