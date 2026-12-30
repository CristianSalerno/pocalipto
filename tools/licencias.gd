extends SceneTree
## Escribe LICENSES.txt para ponerlo junto al juego compilado: nuestros créditos (CREDITOS.md), las letras
## y los avisos del motor con su texto entero. Lo llama tools/compilar_beta.sh:
##   godot --headless --path . -s res://tools/licencias.gd -- /ruta/LICENSES.txt


func _initialize() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string("POCALIPTO - CREDITS AND LICENSES\n\n")
	for linea in FileAccess.get_file_as_string("res://CREDITOS.md").split("\n"):
		if not linea.begins_with("|") or linea.begins_with("|---") or linea.begins_with("| Qué"):
			continue
		var c := Array(linea.trim_prefix("|").trim_suffix("|").split("|")).map(func(x: String) -> String: return x.strip_edges())
		f.store_string("- %s\n  %s\n  %s\n  %s\n" % [c[0], c[1], c[2], c[3]])
	for carpeta in ["res://assets/fuentes", "res://assets/animaciones", "res://assets/vehiculos/licencias"]:
		for a in DirAccess.get_files_at(carpeta):
			if a.ends_with(".txt") and ("OFL" in a or "LICENSE" in a):
				f.store_string("\n\n==== %s ====\n\n%s" % [a, FileAccess.get_file_as_string(carpeta.path_join(a))])
	f.store_string("\n\n==== Godot Engine ====\n\n" + Engine.get_license_text())
	for parte in Engine.get_copyright_info():
		f.store_string("\n\n-- %s\n" % parte["name"])
		for p in parte["parts"]:
			f.store_string("%s\nLicense: %s\n" % ["\n".join(PackedStringArray(p["copyright"])), p["license"]])
	var textos := Engine.get_license_info()
	for nombre in textos:
		f.store_string("\n\n==== %s ====\n\n%s" % [nombre, textos[nombre]])
	f.close()
	quit()
