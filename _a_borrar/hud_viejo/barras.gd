extends VBoxContainer
## Las barras de abajo a la izquierda: salud, hambre, sed y energía.

const BARRAS := [
	# [nombre de la variable, texto, color]
	["salud", "Salud", Color(0.85, 0.2, 0.2)],
	["hambre", "Hambre", Color(0.9, 0.6, 0.2)],
	["sed", "Sed", Color(0.3, 0.6, 0.95)],
	["energia", "Energía", Color(0.95, 0.85, 0.3)],
]

var supervivencia: Node
var barras := {}  # nombre -> ProgressBar


func configurar(p_supervivencia: Node) -> void:
	supervivencia = p_supervivencia
	supervivencia.cambiado.connect(actualizar)


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	for datos in BARRAS:
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 8)
		add_child(fila)

		var texto := Label.new()
		texto.text = datos[1]
		texto.custom_minimum_size = Vector2(64, 0)
		texto.add_theme_font_size_override("font_size", 16)
		texto.add_theme_color_override("font_shadow_color", Color.BLACK)
		fila.add_child(texto)

		var barra := ProgressBar.new()
		barra.custom_minimum_size = Vector2(180, 16)
		barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		barra.max_value = 100
		barra.show_percentage = false
		barra.add_theme_stylebox_override("background", _estilo(Color(0.1, 0.1, 0.1, 0.8)))
		barra.add_theme_stylebox_override("fill", _estilo(datos[2]))
		fila.add_child(barra)
		barras[datos[0]] = barra
	actualizar()


func actualizar() -> void:
	if supervivencia == null:
		return
	for nombre in barras:
		var valor: float = supervivencia.get(nombre)
		barras[nombre].value = valor
		# Cuando una barra está muy baja, parpadea para avisar
		barras[nombre].modulate.a = 1.0 if valor > 20.0 else 0.6 + 0.4 * abs(sin(Time.get_ticks_msec() / 200.0))


func _process(_delta: float) -> void:
	actualizar()  # para el parpadeo de las barras bajas


func _estilo(color: Color) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = color
	estilo.set_corner_radius_all(3)
	estilo.border_color = Color(0, 0, 0, 0.8)
	estilo.set_border_width_all(1)
	return estilo
