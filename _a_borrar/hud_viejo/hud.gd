extends CanvasLayer
## Interfaz en pantalla: ayuda de teclas, mochila, reloj, barras y avisos.
## Se dibuja encima del juego y no le afecta la oscuridad.

var etiqueta_ayuda: Label
var etiqueta_mochila: Label
var etiqueta_reloj: Label
var etiqueta_aviso: Label
var panel_construccion: Label  # explicación del modo construcción (tecla B)
var barras: VBoxContainer
var tiempo_mensaje := 0.0  # segundos que queda visible un mensaje especial
var velo_dano: ColorRect  # parpadeo rojo cuando te hacen daño
var pantalla_final: Control  # "Has sobrevivido N días"


func configurar(supervivencia: Node) -> void:
	barras = VBoxContainer.new()
	barras.set_script(load("res://scripts/barras.gd"))
	barras.configurar(supervivencia)
	barras.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	barras.offset_left = 16
	barras.offset_top = -126
	barras.offset_bottom = -16
	add_child(barras)


func _ready() -> void:
	velo_dano = ColorRect.new()
	velo_dano.color = Color(0.7, 0.0, 0.0, 0.0)
	velo_dano.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo_dano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(velo_dano)

	etiqueta_ayuda = _etiqueta(14)
	etiqueta_ayuda.position = Vector2(16, 12)
	etiqueta_ayuda.text = "Esc: pausa  ·  WASD: mover  ·  Shift: correr  ·  Ctrl/C: agacharse  ·  Espacio: rodar/saltar  ·  F: golpear  ·  E: usar  ·  Tab: inventario  ·  B: construir  ·  V: vista  ·  G: fabricar  ·  M: móvil  ·  K: disparar  ·  Z/X: zoom  ·  T: tiempo rápido"

	etiqueta_mochila = _etiqueta(15)
	etiqueta_mochila.position = Vector2(16, 36)

	etiqueta_reloj = _etiqueta(22)
	etiqueta_reloj.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	etiqueta_reloj.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	etiqueta_reloj.offset_left = -400
	etiqueta_reloj.offset_right = -16
	etiqueta_reloj.offset_top = 40

	etiqueta_aviso = _etiqueta(20)
	etiqueta_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	etiqueta_aviso.offset_left = -360
	etiqueta_aviso.offset_right = 360
	etiqueta_aviso.offset_top = -110
	etiqueta_aviso.offset_bottom = -40
	etiqueta_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta_aviso.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM

	panel_construccion = _etiqueta(17)
	panel_construccion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel_construccion.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	panel_construccion.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel_construccion.offset_left = -500
	panel_construccion.offset_right = 500
	panel_construccion.offset_top = -170
	panel_construccion.offset_bottom = -76
	panel_construccion.add_theme_color_override("font_color", Color(1.0, 0.93, 0.75))


func _etiqueta(tam: int) -> Label:
	var e := Label.new()
	e.add_theme_font_size_override("font_size", tam)
	e.add_theme_color_override("font_shadow_color", Color.BLACK)
	e.add_theme_constant_override("shadow_offset_x", 1)
	e.add_theme_constant_override("shadow_offset_y", 1)
	add_child(e)
	return e


## Pantalla de muerte: "Has sobrevivido N días".
func mostrar_pantalla_final(dias: int, horas: int) -> void:
	pantalla_final = ColorRect.new()
	pantalla_final.color = Color(0.05, 0.0, 0.0, 0.0)
	pantalla_final.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(pantalla_final)
	var caja := VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_CENTER)
	caja.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caja.grow_vertical = Control.GROW_DIRECTION_BOTH
	caja.add_theme_constant_override("separation", 18)
	pantalla_final.add_child(caja)
	var titulo := Label.new()
	titulo.text = "HAS MUERTO"
	titulo.add_theme_font_size_override("font_size", 64)
	titulo.add_theme_color_override("font_color", Color(0.85, 0.15, 0.1))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(titulo)
	var resumen := Label.new()
	var texto_dias := "%d día%s" % [dias, "" if dias == 1 else "s"]
	resumen.text = "Has sobrevivido %s y %d hora%s" % [texto_dias, horas, "" if horas == 1 else "s"]
	resumen.add_theme_font_size_override("font_size", 30)
	resumen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(resumen)
	var ayuda := Label.new()
	ayuda.text = "Intro o R: volver a empezar    ·    Esc: menú principal"
	ayuda.add_theme_font_size_override("font_size", 20)
	ayuda.add_theme_color_override("font_color", Color(0.75, 0.75, 0.7))
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(ayuda)
	caja.modulate.a = 0.0
	var t := create_tween().set_parallel(true)
	t.tween_property(pantalla_final, "color:a", 0.75, 1.5)
	t.tween_property(caja, "modulate:a", 1.0, 1.5)


func pantalla_final_visible() -> bool:
	return pantalla_final != null


## Parpadeo rojo de la pantalla al recibir un golpe.
func destello_dano() -> void:
	velo_dano.color.a = 0.45
	var t := create_tween()
	t.tween_property(velo_dano, "color:a", 0.0, 0.5)


## Muestra un mensaje abajo en la pantalla durante unos segundos.
func mostrar_mensaje(texto: String, segundos := 1.5) -> void:
	etiqueta_aviso.text = texto
	tiempo_mensaje = segundos


## Pone el aviso normal ("E: abrir puerta"), salvo que haya un mensaje especial.
func poner_aviso(texto: String, delta: float) -> void:
	if tiempo_mensaje > 0.0:
		tiempo_mensaje -= delta
	else:
		etiqueta_aviso.text = texto


## Texto del modo construcción ("" para quitarlo).
func poner_construccion(texto: String) -> void:
	panel_construccion.text = texto


func borrar_aviso() -> void:
	etiqueta_aviso.text = ""
	tiempo_mensaje = 0.0


## Rótulo grande en el centro (al empezar la partida y cada amanecer).
## Con "negro" la pantalla empieza en negro y se aclara poco a poco.
func rotulo(grande: String, pequeno: String, segundos := 4.0, negro := false) -> void:
	var capa := Control.new()
	capa.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(capa)
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 1.0 if negro else 0.0)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(fondo)
	var caja := VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_CENTER)
	caja.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caja.grow_vertical = Control.GROW_DIRECTION_BOTH
	caja.add_theme_constant_override("separation", 14)
	if not negro:
		caja.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		caja.offset_top = 90
	capa.add_child(caja)
	var fuente := load("res://assets/fuentes/ChakraPetch-Bold.ttf")
	var t1 := Label.new()
	t1.text = grande
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t1.add_theme_font_override("font", fuente)
	t1.add_theme_font_size_override("font_size", 40 if negro else 30)
	t1.add_theme_color_override("font_color", Color(0.93, 0.86, 0.72))
	t1.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	t1.add_theme_constant_override("shadow_offset_y", 3)
	t1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t1.custom_minimum_size.x = 820
	caja.add_child(t1)
	if pequeno != "":
		var t2 := Label.new()
		t2.text = pequeno
		t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t2.add_theme_font_size_override("font_size", 20 if negro else 17)
		t2.add_theme_color_override("font_color", Color(0.78, 0.74, 0.66))
		t2.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		t2.add_theme_constant_override("shadow_offset_y", 2)
		caja.add_child(t2)
	caja.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(caja, "modulate:a", 1.0, 1.0)
	t.tween_interval(segundos)
	if negro:
		t.parallel().tween_property(fondo, "color:a", 0.0, segundos + 0.5).set_delay(1.2)
	t.tween_property(caja, "modulate:a", 0.0, 1.2)
	t.tween_callback(capa.queue_free)


## Número del mapa (abajo a la derecha), por si quieres repetir uno que te guste.
func poner_semilla(numero: int) -> void:
	var e := _etiqueta(13)
	e.text = "Mapa nº %d" % numero
	e.modulate = Color(1, 1, 1, 0.6)
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	e.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	e.offset_left = -300
	e.offset_right = -16
	e.offset_top = -34
	e.offset_bottom = -12


func actualizar_mochila(mochila: Node) -> void:
	etiqueta_mochila.text = "Mochila: %d / %d huecos  ·  %.1f / %d kg" % [
		mochila.huecos_usados(), mochila.HUECOS, mochila.peso_total(), int(mochila.PESO_MAXIMO)]
