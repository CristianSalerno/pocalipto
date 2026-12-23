extends RefCounted
## PARTIDA GUARDADA: guarda y carga el estado de la partida en el ordenador
## (user://partida.cfg). Hay una sola partida guardada a la vez.
##
## Qué se guarda: el número del barrio (para volver a construir el mismo), el día y
## la hora, salud, hambre, sed y energía, la mochila, dónde estás, qué puertas están
## abiertas, qué muebles ya registraste, los objetos que hay en el suelo, los
## infectados (dónde están y su salud), el coche y cuántas noches han pasado.
##
## Al morir se borra (como en los juegos de supervivencia "de una sola vida"):
## cambia BORRAR_AL_MORIR a false si prefieres poder volver a la última partida guardada.

## Las pruebas (guiones con -s, o sin pantalla) guardan aparte: así nunca pisan ni borran la partida de verdad.
static var RUTA := "user://partida_prueba.cfg" if es_prueba() else "user://partida.cfg"
const BORRAR_AL_MORIR := true
const VERSION := 1


static func es_prueba() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	for a in OS.get_cmdline_args():
		if a == "-s" or a == "--script":
			return true
	return false


static func existe() -> bool:
	return FileAccess.file_exists(RUTA)


static func borrar() -> void:
	if existe():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))


static func guardar(datos: Dictionary) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("partida", "version", VERSION)
	cfg.set_value("partida", "fecha", Time.get_datetime_string_from_system(false, true))
	for clave in datos:
		cfg.set_value("datos", clave, datos[clave])
	return cfg.save(RUTA) == OK


static func cargar() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(RUTA) != OK or not cfg.has_section("datos"):
		return {}
	var datos := {}
	for clave in cfg.get_section_keys("datos"):
		datos[clave] = cfg.get_value("datos", clave)
	return datos


## Texto corto para el menú: "Día 3 · 21:40".
static func resumen() -> String:
	var d := cargar()
	if d.is_empty():
		return ""
	var minutos: int = int(d.get("minutos", 0))
	return "Day %d · %02d:%02d" % [int(d.get("dia", 1)), floori(minutos / 60.0), minutos % 60]
