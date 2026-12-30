extends Node
## TODO MOJADO: cuando llueve, el mundo se va mojando de a poco (y se seca despacio cuando para):
##   · el suelo, el asfalto, las aceras, los ladrillos, los tejados, los coches y la bici se oscurecen
##     un poco y brillan (menos rugosos): las luces (farolas, faros, linterna, rayos) se reflejan en ellos.
##   · el personaje (y los demás) brillan "en algunas partes": cada pieza de ropa, pelo o piel
##     se moja distinto (la capucha y los hombros más que otras).
##   · con el suelo empapado, reflejos en el suelo (reflejos en pantalla, SSR), si están prendidos.
## No cambia los materiales de dentro de las casas (yeso, madera del suelo, muebles).
## Solo se tocan números (rugosidad, color, brillo): no se recompila nada, no hay tirones.
## Interruptores en la vitrina del clima (F7): "mojado" y "reflejos".

## Texturas de fuera que se mojan (de scripts/3d/atrezo.gd).
const DE_FUERA := ["tierra", "hormigon", "asfalto", "acera", "tejado", "ladrillo", "hierba", "chapa_oxidada", "metal_pintado"]
const SE_MOJA := 1.0 / 25.0  # (por segundo) en unos 25 s de lluvia fuerte queda empapado
const SE_SECA := 1.0 / 150.0  # y tarda unos 2 minutos y medio en secarse

static var con_mojado := true
static var con_reflejos := true

var mundo: Node3D
var mojado := 0.0  # 0 seco, 1 empapado
var _originales := {}  # material → [rugosidad, color, brillo especular, cuánto se moja (0 a 1)]
var _sombreados := {}  # material con sombreador propio que tiene el parámetro "mojado" → cuánto se moja
var _aplicado := -1.0
var _buscar_en := 0.0


func _process(delta: float) -> void:
	if mundo == null or mundo.clima == null:
		return
	var lluvia: float = mundo.clima.valor("lluvia")
	var objetivo := clampf(lluvia * 1.4, 0.0, 1.0)
	if objetivo > mojado:
		mojado = move_toward(mojado, objetivo, delta * SE_MOJA * lerpf(0.4, 1.0, lluvia))
	else:
		mojado = move_toward(mojado, objetivo, delta * SE_SECA)
	var m := mojado if con_mojado else 0.0
	# Los materiales nuevos (trozos del mapa que aparecen, coches...), cada tanto
	_buscar_en -= delta
	if _buscar_en <= 0.0 and (m > 0.001 or _aplicado > 0.001):
		_buscar_en = 4.0
		_buscar_materiales()
		_aplicado = -1.0  # (para aplicar también a los recién encontrados)
	if absf(m - _aplicado) > 0.01 or (m == 0.0 and _aplicado != 0.0):
		_aplicar(m)
	# Reflejos en el suelo mojado (solo con calidad alta: cuestan)
	var entorno: Environment = mundo.entorno
	var quiere: bool = con_reflejos and Ajustes.calidad_alta and m > 0.35 and mundo.jugador.suelo_y > -1.0
	if entorno.ssr_enabled != quiere:
		entorno.ssr_enabled = quiere
		entorno.ssr_max_steps = 48
		entorno.ssr_fade_in = 0.2
		entorno.ssr_fade_out = 2.0
		entorno.ssr_depth_tolerance = 0.3


func _aplicar(m: float) -> void:
	_aplicado = m
	for mat: ShaderMaterial in _sombreados:
		mat.set_shader_parameter("mojado", m * float(_sombreados[mat]))
	for mat: StandardMaterial3D in _originales:
		var o: Array = _originales[mat]
		var k: float = m * float(o[3])
		var rug: float = o[0]
		mat.roughness = lerpf(rug, minf(rug, 0.12), k)
		mat.albedo_color = (o[1] as Color).darkened(0.28 * k)
		mat.metallic_specular = lerpf(o[2], 0.9, k)


func _guardar(mat: Material, cuanto: float) -> void:
	if mat is ShaderMaterial and not _sombreados.has(mat) and (mat as ShaderMaterial).get_shader_parameter("mojado") != null:
		_sombreados[mat] = cuanto  # (la bici nueva: su sombreador tiene un "mojado")
		return
	if not (mat is StandardMaterial3D) or _originales.has(mat):
		return
	var s := mat as StandardMaterial3D
	if s.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or s.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or s.emission_enabled:
		return  # (cristales, agua, luces: así quedan)
	_originales[s] = [s.roughness, s.albedo_color, s.metallic_specular, cuanto]


func _buscar_materiales() -> void:
	# Las texturas de fuera
	var Atrezo = load("res://scripts/3d/atrezo.gd")
	for clave: String in Atrezo._materiales:
		for nombre in DE_FUERA:
			if clave.begins_with(nombre + "_"):
				_guardar(Atrezo._materiales[clave], 1.0)
	# El campo (mundo grande): suelo, carreteras, árboles
	var mg: Node = mundo.mundo_grande
	if mg:
		for v in ["_mat_suelo", "_mat_asfalto", "_mat_carretera", "_mat_raya", "_mat_madera", "_mat_teja"]:
			var mat = mg.get(v)
			if mat is Material:
				_guardar(mat, 1.0)
		if mg.relieve:
			_guardar(mg.relieve.material, 1.0)
		if mg.red_malla:
			for mat in mg.red_malla.materiales():
				_guardar(mat, 1.0)
		for mm in mg.find_children("*", "MultiMeshInstance3D", true, false):
			var malla: Mesh = (mm as MultiMeshInstance3D).multimesh.mesh if (mm as MultiMeshInstance3D).multimesh else null
			if malla:
				for i in malla.get_surface_count():
					_guardar(malla.surface_get_material(i), 0.8)
	for manto in get_tree().get_nodes_in_group("mantos"):  # calles, veredas y sendas (scripts/3d/suelos/manto.gd)
		_guardar(manto.material_override, 1.0)
	# Coches y bicis: brillan mucho mojados
	for grupo in ["vehiculos", "bicis"]:
		for v in get_tree().get_nodes_in_group(grupo):
			_materiales_de(v, 1.0, false)
	# Las personas: cada pieza se moja distinto ("brilloso en algunas partes")
	_materiales_de(mundo.jugador, 1.0, true)
	for grupo in ["supervivientes", "jugadores_remotos"]:
		for p in get_tree().get_nodes_in_group(grupo):
			_materiales_de(p, 1.0, true)


func _materiales_de(raiz: Node, cuanto: float, persona: bool) -> void:
	if raiz == null:
		return
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var lista: Array[Material] = [mi.material_override]
		if mi.mesh:
			for i in mi.mesh.get_surface_count():
				lista.append(mi.get_active_material(i))
		for mat in lista:
			if mat == null:
				continue
			var k := cuanto
			if persona:
				# Algunas piezas brillan mucho y otras casi nada (sale del nombre del material: siempre igual)
				k = [0.9, 0.35, 0.7, 0.15, 0.8, 0.5][absi(hash(mat.resource_name + str(mat.get_instance_id() % 7))) % 6]
			_guardar(mat, k)
