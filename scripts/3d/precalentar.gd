extends Node3D
## PRECALENTAR SOMBREADORES (R-02 del plan de rendimiento).
## La primera vez que algo se dibuja, la tarjeta gráfica tiene que "preparar" (compilar) su
## material, y mientras tanto el juego se congela (hasta 120 ms). Pasaba cada vez que aparecía
## algo nuevo: un infectado radiactivo, un coche con faros, la lluvia, un fogonazo...
##
## Solución: al empezar la partida, con la pantalla de "LOADING" delante, se pone delante de la
## cámara una muestra pequeñita de CADA material que hay en el mundo (y de las cosas que todavía
## no existen pero pueden salir: infectado radiactivo, cada modelo de coche, la lluvia...).
## Se dibujan unos fotogramas con luces con sombra al lado, así se preparan también las sombras,
## y se quitan. Lo preparado se guarda en la caché del juego, así la segunda vez va rapidísimo.
##
## Interruptor: F2 → "Performance · Prewarm shaders while loading" (Ajustes.ahorro["precalentar"]).

const CUADROS := 6  # fotogramas que se dibuja la muestra (con 2-3 basta; unos pocos más por si acaso)
const DISTANCIA := 3.0  # metros delante de la cámara
const TIPOS_A_COPIAR := ["GPUParticles3D", "CPUParticles3D", "Label3D", "Sprite3D", "FogVolume"]

var mundo: Node
var terminado := false
var _capa: CanvasLayer
var _vitrina: Node3D
var _muestras: Array[Node] = []
var _cuadros := 0
var _t0 := 0


## Pone la pantalla de carga y empieza. Al acabar, `terminado` pasa a true.
func empezar(p_mundo: Node) -> void:
	mundo = p_mundo
	_t0 = Time.get_ticks_msec()
	_poner_pantalla()
	_crear_muestras()
	# Un fotograma para que las muestras construyan su dibujo (_ready) antes de copiar sus materiales
	await get_tree().process_frame
	_montar_vitrina()


func _poner_pantalla() -> void:
	_capa = CanvasLayer.new()
	_capa.layer = 120  # por encima del HUD, por debajo del contador F3
	add_child(_capa)
	var fondo := ColorRect.new()
	fondo.color = Color.BLACK
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa.add_child(fondo)
	var texto := Label.new()
	texto.text = "LOADING..."
	texto.add_theme_font_override("font", load("res://assets/fuentes/Pocalipto-Cartilla.ttf"))
	texto.add_theme_font_size_override("font_size", 18)
	texto.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	texto.grow_horizontal = Control.GROW_DIRECTION_BOTH
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fondo.add_child(texto)


## (31/12) Modelos y sonidos del campo que se leían del disco la primera vez que salían (bici, mochilas, fogón,
## collar del perro: 5-15 ms cada uno en mitad del paseo). Se leen acá y quedan en memoria: son 4 MB.
static var _guardados := []

static func _guardar_del_campo() -> void:
	if not _guardados.is_empty():
		return
	var Piezas = load("res://scripts/3d/botin/piezas_botin.gd")
	for archivo in ResourceLoader.list_directory("res://assets/botin"):
		if archivo.ends_with(".glb"):
			Piezas.modelo(archivo.get_basename()).free()
	for t in load("res://scripts/3d/botin/hallazgo.gd").TIPOS.values():
		_guardados.append(load("res://assets/audio/sfx/%s.wav" % t["suena"]))
	_guardados.append(load("res://assets/animales/objetos/fogon.glb"))
	_guardados.append(load("res://assets/animales/objetos/collar.glb"))
	for r in load("res://scripts/3d/bici_hd.gd").ESCENAS.values():
		_guardados.append(load(r))


## Cosas que pueden salir más tarde y que al empezar no están en el mundo.
func _crear_muestras() -> void:
	_guardar_del_campo()
	var lejos := Vector3(0, -50, 0)  # bajo tierra, para que no se vean ni choquen mientras tanto
	# Infectados: normal y radiactivo (con sus luces y motas verdes)
	for radiactivo in [false, true]:
		var e: Node3D = mundo.crear_enemigo(lejos, radiactivo)
		_apartar(e)
		# Con el parpadeo rojo de cuando le pegas puesto (material compartido, ver enemigo_3d.gd)
		if not radiactivo:
			for p in e.find_children("*", "MeshInstance3D", true, false).slice(0, 1):
				var copia := MeshInstance3D.new()
				copia.mesh = p.mesh
				copia.material_overlay = e.get_script().material_rojo()
				e.add_child(copia)
	# Vehículos: se cargan todos (aparecen en mitad de la partida) y se dibujan unos pocos
	# (comparten material), con los faros encendidos
	for cual in load("res://datos/vehiculos.gd").LISTA:
		load("res://scripts/3d/vehiculos/modelo_vehiculo.gd").escena(cual)
	var muestra := ["hatch", "bus", "segway"]
	for i in muestra.size():
		var c: Node3D = CharacterBody3D.new()
		c.set_script(load("res://scripts/3d/vehiculo_3d.gd"))
		c.modelo = muestra[i]
		c.mundo = mundo
		c.semilla = i
		c.position = lejos
		mundo.add_child(c)
		_apartar(c)
		if c.has_method("abollar_al_azar"):
			c.abollar_al_azar()
		for f in c.get("faros"):
			f.visible = true
	# Una bici de cada clase (la primera que aparecía en el campo daba un tirón)
	var azar := RandomNumberGenerator.new()
	azar.seed = 1
	for tipo in ["ebike", "clasica"]:
		var b := CharacterBody3D.new()
		b.set_script(load("res://scripts/3d/bici_3d.gd"))
		b.tipo = tipo
		b.color_cuadro = b.color_al_azar(azar)
		b.position = lejos
		mundo.add_child(b)
		load("res://scripts/3d/bici_junta.gd").muestra(b)  # (y como se dibuja aparcada, de una pieza)
		_apartar(b)
	# Las hojas de las puertas de cada casa, con su color
	if mundo.modulo("casas"):
		var Puerta = load("res://scripts/3d/casas/puerta_casa.gd")
		for e in mundo.modulo("casas").edificios:
			for d in e.obra.puertas:
				var h: Array = e.hoja_de(d)
				Puerta._malla_hoja(h[0], h[1])
	# Humo, fuego y vidrios rotos de los vehículos (el primer incendio daba un tirón)
	var Efectos = load("res://scripts/3d/vehiculos/efectos_vehiculo.gd")
	for clase in ["blanco", "negro", "fuego"]:
		var col: Node3D = Efectos.columna(mundo, lejos, clase)
		_apartar(col)
	# Armas de época (MS-07): todas comparten material; el fuego de la botella es el de los vehículos
	for cual in ["asalto", "botella"]:
		var arma: Node3D = load("res://scripts/3d/armas/modelo_arma.gd").crear(cual, 1, true)
		arma.position = lejos
		mundo.add_child(arma)
		_apartar(arma)
	# Astillas (al romper puertas, vallas y muebles)
	load("res://scripts/3d/construccion_3d.gd").astillas(mundo, Vector3(0, -50, 0))
	for n in mundo.get_children():
		if n is CPUParticles3D and n.global_position.y < -40.0:
			_muestras.append(n)
	# Efectos de la física nueva (chispas, polvo...) si saben enseñarse
	if mundo.efectos and mundo.efectos.has_method("muestras_para_precalentar"):
		for n in mundo.efectos.muestras_para_precalentar():
			_muestras.append(n)


func _apartar(n: Node) -> void:
	# Que no piense, no choque y no cuente como infectado ni como coche de verdad
	n.process_mode = Node.PROCESS_MODE_DISABLED
	for g in n.get_groups():
		n.remove_from_group(g)
	if n is CollisionObject3D:
		n.collision_layer = 0
		n.collision_mask = 0
	_muestras.append(n)


## Busca cada material distinto del mundo y pone una copia pequeñita de algo que lo usa delante
## de la cámara, en una cuadrícula.
func _montar_vitrina() -> void:
	var camara: Camera3D = mundo.camara
	_vitrina = Node3D.new()
	camara.add_child(_vitrina)
	_vitrina.position = Vector3(0, 0, -DISTANCIA)
	if Nevada.actual:
		Nevada.actual.precalentar(true)
	var piezas: Array[Node3D] = []
	var vistos := {}
	var pila: Array[Node] = [mundo]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		if n == _vitrina or n == self:
			continue
		for h in n.get_children():
			pila.append(h)
		var copia := _copia_de(n, vistos)
		if copia:
			piezas.append(copia)
		# Materiales sueltos que alguien usará más tarde (por ejemplo la madera de las cabañas del campo)
		if n.has_method("materiales_para_precalentar"):
			for m in n.materiales_para_precalentar():
				if m is Material and not vistos.has(m.get_instance_id()):
					vistos[m.get_instance_id()] = true
					var cubo := MeshInstance3D.new()
					cubo.mesh = BoxMesh.new()
					cubo.material_override = m
					piezas.append(_escalar(cubo, cubo.mesh.get_aabb()))
	# Cuadrícula que cabe en lo que ve la cámara
	var alto_visible := 2.0 * DISTANCIA * tan(deg_to_rad(camara.fov) / 2.0) * 0.9
	var columnas := maxi(1, ceili(sqrt(piezas.size())))
	var celda := alto_visible / columnas
	for i in piezas.size():
		var p := piezas[i]
		var fila := i / columnas
		var col := i % columnas
		_vitrina.add_child(p)
		p.position = Vector3((col - columnas / 2.0 + 0.5) * celda, (fila - columnas / 2.0 + 0.5) * celda, 0)
	for p in _vitrina.find_children("*", "GeometryInstance3D", true, false):
		if p is GPUParticles3D or p is CPUParticles3D:
			p.emitting = true
	# Luces con sombra (omni y foco) para que se preparen también las sombras de todo
	var omni := OmniLight3D.new()
	omni.shadow_enabled = true
	omni.omni_range = 6.0
	omni.position = Vector3(0, 0, 1.5)
	_vitrina.add_child(omni)
	var foco := SpotLight3D.new()
	foco.shadow_enabled = true
	foco.spot_range = 8.0
	foco.spot_angle = 60.0
	foco.position = Vector3(0, 0, 2.0)
	_vitrina.add_child(foco)
	print("PRECALENTAR: %d materiales y efectos distintos" % piezas.size())


## Una copia pequeña de este nodo si usa algún material que aún no está en la vitrina.
func _copia_de(n: Node, vistos: Dictionary) -> Node3D:
	if n is MeshInstance3D:
		var mi: MeshInstance3D = n
		if mi.mesh == null:
			return null
		var clave := _clave(mi, mi.mesh)
		if clave == "" or vistos.has(clave):
			return null
		vistos[clave] = true
		var c := MeshInstance3D.new()
		c.mesh = mi.mesh
		c.material_override = mi.material_override
		c.material_overlay = mi.material_overlay
		for s in mi.get_surface_override_material_count():
			c.set_surface_override_material(s, mi.get_surface_override_material(s))
		_copiar_parametros(mi, c)
		return _escalar(c, mi.mesh.get_aabb())
	if n is MultiMeshInstance3D:
		var mmi: MultiMeshInstance3D = n
		if mmi.multimesh == null or mmi.multimesh.mesh == null:
			return null
		var clave := "mm" + _clave(mmi, mmi.multimesh.mesh)
		if vistos.has(clave):
			return null
		vistos[clave] = true
		var mm := MultiMesh.new()
		mm.transform_format = mmi.multimesh.transform_format
		mm.use_colors = mmi.multimesh.use_colors
		mm.use_custom_data = mmi.multimesh.use_custom_data
		mm.mesh = mmi.multimesh.mesh
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D())
		var c := MultiMeshInstance3D.new()
		c.multimesh = mm
		c.material_override = mmi.material_override
		c.material_overlay = mmi.material_overlay
		_copiar_parametros(mmi, c)
		return _escalar(c, mmi.multimesh.mesh.get_aabb())
	if n.get_class() in TIPOS_A_COPIAR:
		var clave := n.get_class() + str(_materiales_de(n))
		if vistos.has(clave):
			return null
		vistos[clave] = true
		var c: Node3D = n.duplicate(0)  # sin scripts ni señales
		for h in c.get_children():
			c.remove_child(h)
			h.free()
		c.transform = Transform3D()
		if c is GPUParticles3D or c is CPUParticles3D:
			c.one_shot = false  # (se encienden ya dentro de la vitrina, ver _montar_vitrina)
		return c
	return null


## Lo que hace distinto el sombreador de una pieza: sus materiales (y si es transparente o no
## proyecta sombra, que cambia cómo se dibuja).
func _clave(g: GeometryInstance3D, malla: Mesh) -> String:
	var ids := []
	if g.material_override:
		ids.append(g.material_override.get_instance_id())
	else:
		for s in malla.get_surface_count():
			var m: Material = null
			if g is MeshInstance3D and s < g.get_surface_override_material_count():
				m = g.get_surface_override_material(s)
			if m == null:
				m = malla.surface_get_material(s)
			ids.append(m.get_instance_id() if m else 0)
	if g.material_overlay:
		ids.append(g.material_overlay.get_instance_id())
	return str(ids) + str(g.transparency > 0.0) + str(g.cast_shadow)


func _materiales_de(n: Node) -> Array:
	var r := []
	for prop in ["material_override", "process_material", "draw_pass_1", "material", "mesh", "texture"]:
		var v = n.get(prop)
		if v is Resource:
			r.append(v.get_instance_id())
	return r


func _copiar_parametros(desde: GeometryInstance3D, a: GeometryInstance3D) -> void:
	a.transparency = desde.transparency
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if desde.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Los parámetros por pieza (color por instancia, etc.) también cuentan
	for p in desde.get_property_list():
		var nombre: String = p["name"]
		if nombre.begins_with("instance_shader_parameters/"):
			a.set(nombre, desde.get(nombre))


## La pieza, encogida para que quepa en una casilla de la cuadrícula (unos 5 cm).
func _escalar(g: Node3D, caja: AABB) -> Node3D:
	var lado := maxf(caja.size.x, maxf(caja.size.y, caja.size.z))
	var hueco := Node3D.new()
	hueco.add_child(g)
	var esc := 0.05 / maxf(lado, 0.001)
	g.scale = Vector3.ONE * esc
	g.position = -caja.get_center() * esc
	return hueco


func _process(_delta: float) -> void:
	if terminado or _vitrina == null:
		return
	_cuadros += 1
	# (con tope, por si algún cuerpo no llegara nunca: la partida empieza igual)
	if _cuadros < CUADROS or (not Personajes.formas_subidas() and _cuadros < CUADROS + 300):
		return
	# Listo: se quita todo y se enseña el juego
	_vitrina.queue_free()
	if Nevada.actual:
		Nevada.actual.precalentar(false)
	for m in _muestras:
		if is_instance_valid(m):
			m.queue_free()
	_muestras.clear()
	terminado = true
	print("PRECALENTAR: listo en %d ms" % (Time.get_ticks_msec() - _t0))
	var t := create_tween()
	t.tween_property(_capa.get_child(0), "modulate:a", 0.0, 0.35)
	t.tween_callback(queue_free)
