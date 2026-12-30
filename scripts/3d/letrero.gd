extends RefCounted
## Que el texto de un cartel no se salga de su tabla: si es más ancho, se parte en dos renglones
## (solo las frases, "partir") y, si aún no cabe, se achica la letra lo justo.
## Se comprueba con tools/pruebas_casas/letreros.gd

const APRIETO := 0.87  # si con achicar hasta aquí cabe, no se parte


static func ajustar(l: Label3D, ancho: float, partir := false) -> void:
	var mide := _ancho(l)
	if partir and mide * APRIETO > ancho and not "\n" in l.text:
		l.text = _en_dos(l.text)
		l.line_spacing = -l.font_size * 0.2
		l.position.y -= l.font_size * l.pixel_size * 0.2  # que el primer renglón no roce el nombre
		l.pixel_size *= 0.84
		mide = _ancho(l)
	if mide > ancho:
		l.pixel_size *= ancho / mide


static func _ancho(l: Label3D) -> float:
	var fuente := l.font
	if fuente == null:  # la misma que usa Label3D cuando no se le pone ninguna
		var tema := ThemeDB.get_project_theme()
		fuente = tema.default_font if tema and tema.default_font else ThemeDB.get_default_theme().default_font
	if fuente == null:
		fuente = ThemeDB.fallback_font
	return (fuente.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_CENTER, -1, l.font_size).x + l.outline_size) * l.pixel_size


## Corta por el espacio más cercano a la mitad; mejor si ahí acaba una frase ("·" o punto).
static func _en_dos(t: String) -> String:
	var mejor := -1
	var nota := INF
	for i in range(1, t.length() - 1):
		if t[i] != " " or t[i + 1] == "·":
			continue
		var n := absf(i - t.length() / 2.0) - (6.0 if t[i - 1] in [".", "·"] else 0.0)
		if n < nota:
			nota = n
			mejor = i
	return t if mejor < 0 else t.left(mejor).trim_suffix(" ·") + "\n" + t.substr(mejor + 1)
