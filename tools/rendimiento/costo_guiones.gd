extends "res://tools/rendimiento/perfil.gd"
## CUÁNTO CUESTA CADA GUION (26/12/2026): llama a mano al _process y al _physics_process de cada
## nodo y los cronometra. Se queda con la mediana, así una computadora cargada casi no molesta
## (apagar guiones de a uno, como perfil.gd, se pierde en el ruido cuando ahorran menos de 1 ms).
##
## Uso: tools/capturas_luz/godot_quieto.sh --path . -s res://tools/rendimiento/costo_guiones.gd -- SITIO HORA salida.json
## Variables: VECES=15 (veces que se mide cada guion)

func _armar_pruebas() -> void:
	var veces := int(OS.get_environment("VECES")) if OS.get_environment("VECES") != "" else 15
	var grupos := {}
	for n in root.find_children("*", "", true, false):
		var s: Script = n.get_script()
		if s == null or not (n.is_processing() or n.is_physics_processing()):
			continue
		var clave: String = s.resource_path.get_file()
		if not grupos.has(clave):
			grupos[clave] = []
		grupos[clave].append(n)
	var filas := []
	for clave in grupos:
		var tp: Array[float] = []
		var tf: Array[float] = []
		for v in veces:
			tp.append(_cronometrar(grupos[clave], "_process"))
			tf.append(_cronometrar(grupos[clave], "_physics_process"))
		filas.append([_mediana(tp), _mediana(tf), clave, grupos[clave].size()])
	filas.sort_custom(func(a, b): return a[0] + a[1] > b[0] + b[1])
	var total := [0.0, 0.0]
	for f in filas:
		total[0] += f[0]
		total[1] += f[1]
	print("AB TOTAL por fotograma %.2f ms · por paso de física %.2f ms" % total)
	for f in filas.slice(0, 25):
		print("AB %-28s x%-3d fotograma %.3f ms · física %.3f ms" % [f[2], f[3], f[0], f[1]])


func _cronometrar(nodos: Array, metodo: String) -> float:
	var t := 0
	for n in nodos:
		if not is_instance_valid(n) or not n.has_method(metodo):
			continue
		if not (n.is_processing() if metodo == "_process" else n.is_physics_processing()):
			continue
		var t0 := Time.get_ticks_usec()
		n.call(metodo, 1.0 / 60.0)
		t += Time.get_ticks_usec() - t0
	return t / 1000.0
