extends "res://tools/rendimiento/medir_recorrido.gd"
## PERFIL: ¿QUIÉN SE COME EL FOTOGRAMA? (21/12/2026)
## Con el jugador quieto en un sitio, apaga una cosa por vez (los scripts de un tipo, un efecto o
## una mejora de F2), mide cuánto dura el fotograma sin ella y la vuelve a prender. Entre cada
## prueba mide otra vez "con todo", así el ruido de la máquina les toca a todas por igual.
##
## Uso (con ventana, sin robar el foco):
##   tools/rendimiento/godot_quieto.sh --disable-vsync --path . -s res://tools/rendimiento/perfil.gd -- SITIO HORA salida.json
## SITIO: barrio (al lado de una farola) · bosque · campo (este, a 200 m) · quieto (donde empieza)
## Variables: QUE=scripts,efectos,mejoras (de fábrica, todo) o QUE=motor (lo que no son scripts:
## física, animaciones, dibujo de personajes, interfaz, sonido) · LENTO=1 (como PC lenta) · CUADROS=90 (fotogramas por medida)
##
## Lo que apunta (en la consola y en el JSON): para cada cosa, ms por fotograma "con" y "sin" y
## cuánto ahorra apagarla. Ojo: apagar los scripts de algo puede dejarlo quieto o roto un momento;
## no importa, es solo para medir.

var _fase := 0  # 0 cargando · 1 calentando · 2 midiendo
var _t0 := 0.0
var _pruebas: Array = []  # [nombre, func apagar, func prender]
var _i := -1
var _paso := 0  # dentro de una prueba: 0 base, 1 sin
var _cuadros := 0
var _espera := 0
var _acum: Array[float] = []
var _base: Array[float] = []
var _resultados: Array = []
var _n_cuadros := 90
var _ultimo := 0


func _process(_delta: float) -> bool:
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	if mundo.has_method("precalentando") and mundo.precalentando():
		return false
	var ahora := Time.get_ticks_usec()
	var ms := (ahora - _ultimo) / 1000.0
	_ultimo = ahora
	match _fase:
		0:
			if OS.get_environment("CUADROS") != "":
				_n_cuadros = int(OS.get_environment("CUADROS"))
			var con_horda := ruta == "horda"  # (31/12) la horda más grande, ya encima
			ruta = ruta if ruta in ["barrio", "bosque", "quieto"] else ("quieto" if con_horda else "este")
			_preparar()
			if ruta == "este":  # al campo: 200 m al este del barrio, quieto
				_poner(mundo.jugador, mundo.jugador.global_position + Vector3(200, 0, 0))
			if ruta == "barrio":  # al lado de una farola, como medir.gd
				var mejor: Node3D = null
				for f in get_nodes_in_group("farolas"):
					if mejor == null or f.global_position.distance_to(mundo.jugador.global_position) < mejor.global_position.distance_to(mundo.jugador.global_position):
						mejor = f
				if mejor:
					_poner(mundo.jugador, mejor.global_position + Vector3(1.6, 0, 1.2))
			_t0 = Time.get_ticks_msec() / 1000.0
			if con_horda:
				mundo.noches_con_horda = 99
				mundo.tope_enemigos = 999
				mundo._lanzar_horda()
				_t0 += 8.0
			_fase = 1
		1:
			if Time.get_ticks_msec() / 1000.0 - _t0 > 6.0:
				_armar_pruebas()
				_fase = 2
				_siguiente()
		2:
			_medir(ms)
	return false


## QUE=sombras: quién obliga a rehacer las sombras de las lámparas (31/12/2026)
func _pruebas_de_sombras() -> void:
	var luces := root.find_children("*", "Light3D", true, false).filter(func(l): return l.shadow_enabled and l.is_visible_in_tree() and not l is DirectionalLight3D)
	luces.sort_custom(func(a, b): return a.global_position.distance_to(mundo.jugador.global_position) < b.global_position.distance_to(mundo.jugador.global_position))
	for l in luces:
		print("LUZ ", l.get_class(), " a ", snappedf(l.global_position.distance_to(mundo.jugador.global_position), 0.1), " alcance ", l.get("omni_range") if l is OmniLight3D else l.get("spot_range"),
			" modo ", l.get("omni_shadow_mode"), " fin ", l.distance_fade_begin, "/", l.distance_fade_shadow, " energía ", l.light_energy, " ", l.get_path())
	var de := func(nombre: String, cuales: Callable):
		var tocadas := []
		_pruebas.append(["sin sombra: " + nombre, func():
			tocadas.clear()
			for g in root.find_children("*", "GeometryInstance3D", true, false):
				if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and cuales.call(g):
					tocadas.append([g, g.cast_shadow])
					g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			print("tocadas ", tocadas.size()),
			func():
				for t in tocadas:
					if is_instance_valid(t[0]):
						t[0].cast_shadow = t[1]])
	var de_grupo := func(g: Node, grupo: String) -> bool:
		while g:
			if g.is_in_group(grupo):
				return true
			g = g.get_parent()
		return false
	var lejos := func(g: Node3D, m: float) -> bool: return g.global_position.distance_to(root.get_camera_3d().global_position) > m
	de.call("personas", func(g): return g is MeshInstance3D and g.skin != null)
	de.call("personas a más de 15 m", func(g): return g is MeshInstance3D and g.skin != null and lejos.call(g, 15.0))
	de.call("enemigos", func(g): return de_grupo.call(g, "enemigos"))
	de.call("enemigos a más de 15 m", func(g): return de_grupo.call(g, "enemigos") and lejos.call(g, 15.0))
	de.call("vehiculos", func(g): return de_grupo.call(g, "vehiculos"))
	de.call("jugador", func(g): return mundo.jugador.is_ancestor_of(g))
	de.call("todas las sueltas", func(g): return g is MeshInstance3D)
	var modos := []
	_pruebas.append(["omni con 2 caras y no 6", func():
		modos.clear()
		for l in luces:
			if l is OmniLight3D:
				modos.append([l, l.omni_shadow_mode])
				l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID,
		func():
			for m in modos:
				m[0].omni_shadow_mode = m[1]])
	for n in [1, 3, 5]:
		_pruebas.append(["solo %d luces con sombra" % n, func():
			for l in luces.slice(n):
				l.shadow_enabled = false,
			func():
				for l in luces.slice(n):
					l.shadow_enabled = true])


func _armar_pruebas() -> void:
	var que := OS.get_environment("QUE")
	if que == "":
		que = "scripts,efectos,mejoras"
	if "scripts" in que:
		# Nodos que procesan, agrupados por su script (o su clase si no tienen)
		var grupos := {}
		for n in root.find_children("*", "", true, false):
			if not (n.is_processing() or n.is_physics_processing()):
				continue
			var s: Script = n.get_script()
			var clave: String = s.resource_path.get_file() if s and s.resource_path != "" else n.get_class()
			if not grupos.has(clave):
				grupos[clave] = []
			grupos[clave].append(n)
		for clave in grupos:
			var lista: Array = grupos[clave]
			var estado := []
			_pruebas.append(["script %s (%d)" % [clave, lista.size()],
				func():
					estado.clear()
					for n in lista:
						if is_instance_valid(n):
							estado.append([n, n.is_processing(), n.is_physics_processing()])
							n.set_process(false)
							n.set_physics_process(false),
				func():
					for e in estado:
						if is_instance_valid(e[0]):
							e[0].set_process(e[1])
							e[0].set_physics_process(e[2])])
	if "motor" in que:
		_pruebas_del_motor()
	if "sombras" in que:
		_pruebas_de_sombras()
	if "efectos" in que:
		var e: Environment = mundo.entorno
		for prop in ["ssao_enabled", "ssil_enabled", "volumetric_fog_enabled", "glow_enabled", "sdfgi_enabled", "ssr_enabled", "fog_enabled"]:
			var p: String = prop
			if not e.get(p):
				continue  # ya apagado (y al "volver a prender" se prendería algo que no estaba)
			_pruebas.append(["efecto " + p, func(): e.set(p, false), func(): e.set(p, true)])
		var ac = mundo.atributos_camara
		if ac and ac.dof_blur_far_enabled:
			_pruebas.append(["efecto dof", func(): ac.dof_blur_far_enabled = false, func(): ac.dof_blur_far_enabled = true])
		var msaa := root.msaa_3d
		_pruebas.append(["efecto msaa", func(): root.msaa_3d = Viewport.MSAA_DISABLED, func(): root.msaa_3d = msaa])
		var sombras := []
		_pruebas.append(["efecto sombras de luces", func():
			sombras.clear()
			for l in root.find_children("*", "Light3D", true, false):
				if not l is DirectionalLight3D and l.shadow_enabled:
					sombras.append(l)
					l.shadow_enabled = false,
			func():
				for l in sombras:
					l.shadow_enabled = true])
		var luces := []
		_pruebas.append(["efecto luces (no sol/luna)", func():
			luces.clear()
			for l in root.find_children("*", "Light3D", true, false):
				if not l is DirectionalLight3D and l.visible:
					luces.append(l)
					l.visible = false,
			func():
				for l in luces:
					l.visible = true])
		_pruebas.append(["efecto sombra sol y luna", func():
			mundo.sol.shadow_enabled = false
			mundo.luna.shadow_enabled = false,
			func():
				mundo.sol.shadow_enabled = true
				mundo.luna.shadow_enabled = true])
		var pv := root.find_child("PastoVivo", true, false)
		if pv:
			# (el pasto se vuelve a mostrar solo en cada fotograma: se le apaga también el proceso)
			_pruebas.append(["dibujo pasto vivo", func():
				pv.set_process(false)
				pv.visible = false,
				func():
					pv.visible = true
					pv.set_process(true)])
			for k in pv.get_child_count():
				var anillo: Node = pv.get_child(k)
				if anillo is Node3D and anillo.has_meta("paso"):
					_pruebas.append(["dibujo pasto anillo %d" % k, func(): anillo.visible = false, func(): anillo.visible = true])
		var mg = mundo.get("mundo_grande")
		if mg:
			_pruebas.append(["dibujo campo (parcelas)", func():
				for c in mg.parcelas:
					mg.parcelas[c].visible = false,
				func():
					for c in mg.parcelas:
						mg.parcelas[c].visible = true])
		for prefijo in ["Arbol_", "Plantas_", "Pieza_"]:
			var pre: String = prefijo
			var lista_pre := []
			_pruebas.append(["dibujo multimesh " + pre, func():
				lista_pre.clear()
				for m in root.find_children(pre + "*", "MultiMeshInstance3D", true, false):
					if m.visible:
						lista_pre.append(m)
						m.visible = false,
				func():
					for m in lista_pre:
						if is_instance_valid(m):
							m.visible = true])
		var mmis := []
		_pruebas.append(["dibujo todos los multimesh", func():
			mmis.clear()
			for m in root.find_children("*", "MultiMeshInstance3D", true, false):
				if m.visible:
					mmis.append(m)
					m.visible = false,
			func():
				for m in mmis:
					if is_instance_valid(m):
						m.visible = true])
		var sombra_mm := []
		_pruebas.append(["sombras de multimesh", func():
			sombra_mm.clear()
			for m in root.find_children("*", "GeometryInstance3D", true, false):
				if m is MultiMeshInstance3D and m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					sombra_mm.append([m, m.cast_shadow, m.visible])
					if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
						m.visible = false
					m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			func():
				for x in sombra_mm:
					if is_instance_valid(x[0]):
						x[0].cast_shadow = x[1]
						x[0].visible = x[2]])
		var particulas := []
		_pruebas.append(["particulas", func():
			particulas.clear()
			for p in root.find_children("*", "GPUParticles3D", true, false) + root.find_children("*", "CPUParticles3D", true, false):
				if p.visible:
					particulas.append(p)
					p.visible = false,
			func():
				for p in particulas:
					if is_instance_valid(p):
						p.visible = true])
		var subv := []
		_pruebas.append(["subviewports", func():
			subv.clear()
			for v in root.find_children("*", "SubViewport", true, false):
				subv.append([v, v.render_target_update_mode])
				v.render_target_update_mode = SubViewport.UPDATE_DISABLED,
			func():
				for x in subv:
					if is_instance_valid(x[0]):
						x[0].render_target_update_mode = x[1]])
		var audio := []
		_pruebas.append(["audio 3d", func():
			audio.clear()
			for a in root.find_children("*", "AudioStreamPlayer3D", true, false):
				if a.playing:
					audio.append(a)
					a.stream_paused = true,
			func():
				for a in audio:
					if is_instance_valid(a):
						a.stream_paused = false])
	if "mejoras" in que:
		var fisica := root.get_node("Fisica")
		for clave in fisica.activas:
			var c: String = clave
			if fisica.on(c):
				_pruebas.append(["F2 " + c, func(): fisica.poner(c, false), func(): fisica.poner(c, true)])
		var vivo := root.get_node("MundoVivo")
		for clave in vivo.activas:
			var c: String = clave
			if vivo.on(c):
				_pruebas.append(["vivo " + c, func(): vivo.poner(c, false), func(): vivo.poner(c, true)])


func _pasos(cuantos: int) -> void:
	mundo.get_node("DescansoLejano").pasos_a_mano = cuantos  # (si no, el juego lo vuelve a poner en 60)
	Engine.physics_ticks_per_second = cuantos


## Lo que NO son nuestros scripts: cuánto cuesta cada pieza del motor.
func _pruebas_del_motor() -> void:
	_pruebas.append(["motor NADA (control)", func(): pass, func(): pass])
	_pruebas.append(["motor física a 30 pasos",
			func(): _pasos(30), func(): _pasos(60)])
	var chicas: Node = mundo.get_node("ChicasLejos")
	chicas.set_process(false)
	chicas.repasar(true, 1000000)
	print("HILO piezas chicas: ", chicas._todas.size(), " de ", mundo.find_children("*", "MeshInstance3D", true, false).size())
	_pruebas.append(["motor sin chicas lejos", func(): chicas.repasar(false, 0), func(): chicas.repasar(true, 1000000)])
	_pruebas.append(["motor todos los scripts y animaciones",
		func(): mundo.process_mode = Node.PROCESS_MODE_DISABLED,
		func(): mundo.process_mode = Node.PROCESS_MODE_INHERIT])
	var espacio: RID = mundo.get_world_3d().space
	_pruebas.append(["motor física",
		func(): PhysicsServer3D.set_active(false),
		func(): PhysicsServer3D.set_active(true)])
	print("PERFIL cuerpos activos %d, pares %d, espacio %s" % [Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS), Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS), espacio])
	_apagar_clase("AnimationMixer", "active", false)
	_apagar_clase("Skeleton3D", "visible", false)
	_apagar_clase("SkeletonModifier3D", "active", false)
	_apagar_clase("CanvasLayer", "visible", false)
	_apagar_clase("Light3D", "visible", false)
	_apagar_clase("MultiMeshInstance3D", "visible", false)
	_apagar_clase("GPUParticles3D", "visible", false)
	_apagar_clase("CPUParticles3D", "visible", false)
	_apagar_clase("AudioStreamPlayer3D", "stream_paused", true)
	_apagar_clase("AudioStreamPlayer", "stream_paused", true)
	_apagar_clase("Label3D", "visible", false)
	var mallas := []
	_pruebas.append(["motor MeshInstance3D sueltas", func():
		mallas.clear()
		for m in root.find_children("*", "MeshInstance3D", true, false):
			if m.visible and not m.get_parent() is Skeleton3D:
				mallas.append(m)
				m.visible = false,
		func(): _devolver(mallas, "visible", true)])
	_pruebas.append(["motor TODO el 3D escondido", func(): root.disable_3d = true, func(): root.disable_3d = false])
	_pruebas.append(["motor 3D escondido y scripts parados", func():
		root.disable_3d = true
		mundo.process_mode = Node.PROCESS_MODE_DISABLED,
		func():
			root.disable_3d = false
			mundo.process_mode = Node.PROCESS_MODE_INHERIT])


func _apagar_clase(clase: String, propiedad: String, apagado: bool) -> void:
	var lista := []
	_pruebas.append(["motor " + clase, func():
		lista.clear()
		for n in root.find_children("*", clase, true, false):
			if n.get(propiedad) != apagado:
				lista.append(n)
				n.set(propiedad, apagado)
		print("PERFIL %s: %d" % [clase, lista.size()]),
		func(): _devolver(lista, propiedad, not apagado)])


func _devolver(lista: Array, propiedad: String, valor: bool) -> void:
	for n in lista:
		if is_instance_valid(n):
			n.set(propiedad, valor)


func _siguiente() -> void:
	_i += 1
	_paso = 0
	_acum.clear()
	_base.clear()
	_espera = 10
	if _i >= _pruebas.size():
		_terminar()


func _medir(ms: float) -> void:
	if _i >= _pruebas.size():
		return
	if _espera > 0:
		_espera -= 1
		return
	var prueba: Array = _pruebas[_i]
	if _paso == 0:
		_base.append(ms)
		if _base.size() >= _n_cuadros:
			prueba[1].call()
			_paso = 1
			_espera = 15
	else:
		_acum.append(ms)
		if _acum.size() >= _n_cuadros:
			prueba[2].call()
			var con := _mediana(_base)
			var sin := _mediana(_acum)
			_resultados.append({"que": prueba[0], "con_ms": snappedf(con, 0.01), "sin_ms": snappedf(sin, 0.01), "ahorra_ms": snappedf(con - sin, 0.01)})
			print("PERFIL    dibujo_cpu %.2f gpu %.2f proceso %.2f fisica %.2f" % [
				RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu(),
				RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()),
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
			print("PERFIL %-55s con %6.2f  sin %6.2f  ahorra %6.2f ms" % [prueba[0], con, sin, con - sin])
			_siguiente()


func _mediana(a: Array[float]) -> float:
	var b := a.duplicate()
	b.sort()
	return b[b.size() / 2] if not b.is_empty() else 0.0


func _terminar() -> void:
	print("PERFIL vsync %d, tope %d, ventana %s, 3D %s" % [DisplayServer.window_get_vsync_mode(), Engine.max_fps, root.size, Vector2(root.size) * root.scaling_3d_scale])
	_resultados.sort_custom(func(a, b): return a["ahorra_ms"] > b["ahorra_ms"])
	var f := FileAccess.open(salida, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"sitio": ruta, "hora": hora, "pruebas": _resultados}, "  "))
		f.close()
	quit()
