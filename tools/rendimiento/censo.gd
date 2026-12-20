extends SceneTree
## CENSO: cuenta de qué está hecho el mundo (nodos, piezas que se dibujan, luces, choques) y
## cronometra cuánto tarda en crearse cada cosa nueva (un infectado, un coche, una parcela de
## campo, sus choques). Sirve para saber de dónde vienen los tirones.
##
## Uso: tools/rendimiento/godot_quieto.sh --path . -s res://tools/rendimiento/censo.gd -- salida.json

var salida := "censo.json"
var mundo: Node = null
var cuadros := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		salida = args[0]
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.pantalla_completa = false
	ajustes.hora_inicio = 13
	var t0 := Time.get_ticks_usec()
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	set_meta("t0", t0)


func _process(_delta: float) -> bool:
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	cuadros += 1
	if cuadros == 1:
		set_meta("carga_ms", (Time.get_ticks_usec() - int(get_meta("t0"))) / 1000.0)
	if cuadros < 60:
		return false
	_censo()
	quit()
	return true


func _crono(veces: int, f: Callable) -> Dictionary:
	var ms: Array[float] = []
	for i in veces:
		var t := Time.get_ticks_usec()
		f.call(i)
		ms.append((Time.get_ticks_usec() - t) / 1000.0)
	ms.sort()
	return {"mediana_ms": snappedf(ms[ms.size() / 2], 0.01), "peor_ms": snappedf(ms[-1], 0.01), "primera_vez_no_incluida": false}


func _censo() -> void:
	var clases := {}
	var mallas := {}
	var materiales := {}
	var formas := 0
	var total := 0
	var con_sombra := 0
	var pila: Array[Node] = [mundo]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		total += 1
		var c := n.get_class()
		clases[c] = clases.get(c, 0) + 1
		if n is MeshInstance3D:
			if n.mesh:
				mallas[n.mesh.get_rid()] = true
			var m: Material = n.material_override
			if m == null and n.mesh and n.mesh.get_surface_count() > 0:
				m = n.mesh.surface_get_material(0)
			if m:
				materiales[m.get_rid()] = true
		if n is Light3D and n.shadow_enabled:
			con_sombra += 1
		if n is CollisionShape3D:
			formas += 1
		pila.append_array(n.get_children())
	var orden := clases.keys()
	orden.sort_custom(func(a, b): return clases[a] > clases[b])
	var top := {}
	for c in orden.slice(0, 18):
		top[c] = clases[c]

	var j = mundo.jugador
	var lejos: Vector3 = j.global_position + Vector3(0, 0, 0)
	var nodos_antes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var e0 = mundo.crear_enemigo(lejos + Vector3(900, 0, 900))
	var nodos_enemigo := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodos_antes
	var piezas_enemigo: int = e0.find_children("*", "MeshInstance3D", true, false).size()
	var crono := {}
	crono["infectado"] = _crono(12, func(i): mundo.crear_enemigo(lejos + Vector3(900 + i * 3, 0, 905)))
	crono["infectado_radiactivo"] = _crono(6, func(i): mundo.crear_enemigo(lejos + Vector3(900 + i * 3, 0, 910), true))
	nodos_antes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	mundo.crear_coche(lejos + Vector3(880, 0, 900), 0.0, Vector2i(880, 900), true)
	var nodos_coche := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodos_antes
	crono["coche_abandonado"] = _crono(8, func(i): mundo.crear_coche(lejos + Vector3(880, 0, 910 + i * 6), 0.0, Vector2i(880, 910 + i * 6), true))
	var mg = mundo.get("mundo_grande")
	if mg:
		crono["parcela_campo"] = _crono(12, func(i): mg._crear_parcela(Vector2i(40 + i, 40)))
		crono["choques_parcela"] = _crono(12, func(i): mg._crear_fisica(Vector2i(40 + i, 42)))
		# Lo que va en otro hilo (las cuentas) y lo que queda en el principal (enganchar)
		var calculadas := []
		crono["parcela_solo_calcular"] = _crono(12, func(i): calculadas.append(mg._calcular_parcela(Vector2i(60 + i, 60), {}, [])))
		crono["parcela_solo_enganchar"] = _crono(12, func(i): mg._armar_parcela(Vector2i(60 + i, 60), calculadas[i]))
		crono["parcela_calcular_cosas"] = _crono(12, func(i): mg._cosas_de(Vector2i(80 + i, 80)))
	var datos := {
		"carga_inicial_ms": snappedf(float(get_meta("carga_ms")), 1.0),
		"nodos_totales": total,
		"clases_mas_comunes": top,
		"mallas_distintas": mallas.size(),
		"materiales_distintos": materiales.size(),
		"formas_de_choque": formas,
		"luces_con_sombra": con_sombra,
		"enemigos_al_empezar": get_nodes_in_group("enemigos").size(),
		"nodos_por_infectado": nodos_enemigo,
		"piezas_dibujadas_por_infectado": piezas_enemigo,
		"nodos_por_coche": nodos_coche,
		"crear_ms": crono,
	}
	DirAccess.make_dir_recursive_absolute(salida.get_base_dir())
	var f := FileAccess.open(salida, FileAccess.WRITE)
	f.store_string(JSON.stringify(datos, "  "))
	f.close()
	print("CENSO ", JSON.stringify(datos, "  "))
