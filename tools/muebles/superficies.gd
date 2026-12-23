extends SceneTree
# Mide dónde se puede apoyar algo en cada mueble (el rectángulo liso más grande de arriba) y a qué altura se sienta uno.
# godot --headless --path <repo> -s tools/muebles/superficies.gd   -> escribe datos/muebles_superficies.gd
const PASO := 0.03
const MESAS := ["mesada", "mesada_chica", "mesada_celeste", "mesada_pileta", "mesada_pileta_celeste", "aparador", "mesa_hule_rojo", "mesa_hule_azul",
	"mesa_hule_flores", "mesa_madera", "mesa_plegable", "mesa_tele", "mesa_ratona", "mesa_comedor", "mesa_redonda", "estanteria_baja", "piano",
	"comoda", "comoda_clara", "mesita", "mesita_blanca", "escritorio_chico", "mesa_telefono", "banco_taller", "banco_carpintero", "escritorio_maestro",
	"escritorio_oficina", "escritorio_metal", "escritorio_vacio", "archivador_bajo", "mesa_mapa", "mostrador", "mostrador_vidrio", "barra_bar",
	"taburete", "taburete_madera", "cajon_madera", "cajon_ayuda", "baul", "heladera", "heladera_verde", "heladera_crema", "lavarropas", "caja_fuerte", "zapatero", "mueble_pared", "mueble_pared_chico", "pupitre", "ventanilla", "cocina_dos_hornallas",
	"kiosco", "heladera_exhibicion_vacia", "barril_200", "banco_espera", "mesa_formica", "horno_pan"]
const ASIENTOS := ["taburete", "taburete_madera", "silla_cocina", "silla_roja", "silla_tapizada", "sofa_cama", "sofa_verde", "sofa_rojo", "sillon",
	"sillon_verde", "sillon_rojo", "mecedora", "pupitre", "silla_escolar", "silla_oficina", "banco_espera", "taburete_bar", "sillon_dentista",
	"banco_plaza", "columpio", "banco_gimnasia", "inodoro_cadena", "inodoro_mochila", "camilla", "cama_hierro", "cama_madera", "cama_doble", "mesa_ajedrez", "trineo", "fardo", "cama_soldado", "litera", "cama_doble_hierro"]

func _initialize() -> void:
	var s := "class_name MueblesSuperficies\nextends RefCounted\n# LO ESCRIBE tools/muebles/superficies.gd. No tocar a mano.\n\n# mueble: [altura, rectángulo libre (x, z)]\nconst APOYO := {\n"
	for k in MESAS:
		var r := _apoyo(k)
		if r.is_empty():
			print("# sin apoyo ", k)
			continue
		s += '\t"%s": [%.3f, Rect2(%.2f, %.2f, %.2f, %.2f)],\n' % [k, r[0], r[1].position.x, r[1].position.y, r[1].size.x, r[1].size.y]
	s += "}\n\n# asiento: altura a la que cae la cadera\nconst ASIENTO := {\n"
	for k in ASIENTOS:
		s += '\t"%s": %.3f,\n' % [k, _asiento(k)]
	s += "}\n"
	var f := FileAccess.open("res://datos/muebles_superficies.gd", FileAccess.WRITE)
	f.store_string(s)
	f.close()
	print("# escrito")
	quit()

func _mallas(k: String) -> Array:
	var p := ModelosMuebles.dar(k)
	var r := [[(p["malla"] as Mesh).generate_triangle_mesh(), Vector3.ZERO]]
	for q in p["partes"]:
		if q != "botin":
			r.append([(p["partes"][q][0] as Mesh).generate_triangle_mesh(), p["partes"][q][1]])
	return r

func _baja(mallas: Array, x: float, z: float) -> float:
	var alto := -1.0
	for m in mallas:
		if m[0] == null:
			continue
		var c: Dictionary = (m[0] as TriangleMesh).intersect_ray(Vector3(x, 4, z) - (m[1] as Vector3), Vector3.DOWN)
		if not c.is_empty():
			alto = maxf(alto, (c["position"] as Vector3).y + (m[1] as Vector3).y)
	return alto

func _asiento(k: String) -> float:
	var m: Array = MueblesMedidas.M[k]
	var ms := _mallas(k)
	var c: Vector3 = m[1] + m[2] * 0.5
	if k == "pupitre":
		c.z = m[1].z + m[2].z - 0.17
	var l := []
	for dx in [-0.1, 0.0, 0.1]:
		for dz in [-0.05, 0.02, 0.08]:
			l.append(_baja(ms, (c.x if m[2].x < 1.3 else c.x + 0.35) + dx, c.z + dz))
	l.sort()
	return l[4]

func _apoyo(k: String) -> Array:
	var m: Array = MueblesMedidas.M[k]
	var ms := _mallas(k)
	var nx := int(m[2].x / PASO)
	var nz := int(m[2].z / PASO)
	var alt := []
	var cuenta := {}
	for i in nx:
		var col := []
		for j in nz:
			var y := _baja(ms, m[1].x + (i + 0.5) * PASO, m[1].z + (j + 0.5) * PASO)
			col.append(y)
			var q := roundi(y / 0.01)
			if y > 0.2:
				cuenta[q] = cuenta.get(q, 0) + 1
		alt.append(col)
	var mejor := []
	var area := 0.0
	for q in cuenta:
		if cuenta[q] < nx * nz * 0.12:
			continue
		# rectángulo más grande de celdas a esa altura (histograma)
		var h := []
		h.resize(nx)
		h.fill(0)
		for j in nz:
			for i in nx:
				h[i] = h[i] + 1 if absf(alt[i][j] - q * 0.01) < 0.012 else 0
			for a in nx:
				var minimo := 9999
				for b in range(a, nx):
					minimo = mini(minimo, h[b])
					if minimo == 0:
						break
					var s: float = (b - a + 1) * minimo * (1.0 + 0.15 * q * 0.01)
					if minimo >= 4 and b - a >= 3 and s > area:
						area = s
						mejor = [q * 0.01 + 0.002, Rect2(m[1].x + a * PASO, m[1].z + (j + 1 - minimo) * PASO, (b - a + 1) * PASO, minimo * PASO), j]
	if not mejor.is_empty():
		var c: Vector2 = mejor[1].get_center()
		mejor[0] = _baja(ms, c.x, c.y)
	return mejor
