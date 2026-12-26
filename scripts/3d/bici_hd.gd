extends RefCounted
## BICI NUEVA (alta calidad, 20/12/2026): el modelo de _referencias/blender/bici/bici.py (Blender por
## código) en lugar de las cajas y tubos de antes. La física no cambia: solo el dibujo.
##
## Hay dos modelos: "ebike" (eléctrica moderna) y "clasica" (sin motor), según bici.tipo.
## El color del cuadro (bici.color_cuadro) y el desgaste (bici.desgaste) cambian en cada bici.
## Cada .glb trae 8 piezas; aquí se cuelgan de los nodos que mueve bici_3d.gd:
##   cuadro            -> fijo
##   direccion         -> "manillar" (gira con giro_manillar alrededor del eje inclinado de la dirección)
##   rueda_tras/_del   -> giran con la velocidad (la delantera, dentro de "manillar")
##   biela_izq/_der    -> los dos hijos de "bielas" (izquierda, derecha), como en la bici de antes
##   pedal_izq/_der    -> dentro de cada biela; se quedan planos al girar (bici_3d._nivelar_pedales)
## Los materiales se cambian por el sombreador de desgaste (pintura rayada, óxido, polvo): más o menos
## según bici.desgaste.
## Se prende y apaga en el menú de desarrollo (F2): "Bike: new 3D model".

## Un modelo por tipo de bici (mismas medidas: la pose del ciclista vale para las dos)
const ESCENAS := {
	"ebike": "res://assets/vehiculos/bici_hd/bici_ebike.glb",
	"clasica": "res://assets/vehiculos/bici_hd/bici_clasica.glb",
}
## Lo más lejos que se dibuja una bici (m): más allá no se ve desde la cámara y ahorra trabajo
const DISTANCIA_VISIBLE := 110.0
const D := preload("res://scripts/3d/bici_hd_datos.gd")
const SOMBREADOR := preload("res://scripts/3d/bici_desgaste.gdshader")
const EstiloLuces = preload("res://scripts/3d/estilo_luces.gd")

## Cómo se ve cada material del modelo (nombres puestos en bici.py).
## Colores: nada de negro puro (de noche no se ve): lo más oscuro es gris 0,12.
const MATERIALES := {
	"pintura": {"color": Color(0.35, 0.39, 0.2), "metal": 0.15, "rug": 0.48, "rayones": 0.45, "oxido": 0.1, "mugre": 0.35, "polvo": 0.6},
	"metal": {"color": Color(0.62, 0.62, 0.6), "metal": 0.85, "rug": 0.4, "oxido": 0.15, "mugre": 0.4, "polvo": 0.4},
	"metal_osc": {"color": Color(0.22, 0.22, 0.23), "metal": 0.55, "rug": 0.5, "rayones": 0.35, "mugre": 0.4, "polvo": 0.6},
	"goma": {"color": Color(0.14, 0.135, 0.13), "metal": 0.0, "rug": 0.92, "mugre": 0.3, "polvo": 0.35, "altura": 2.0},
	"goma_lateral": {"color": Color(0.46, 0.33, 0.2), "metal": 0.0, "rug": 0.85, "mugre": 0.55, "polvo": 0.4, "altura": 2.0},
	"plastico": {"color": Color(0.16, 0.16, 0.16), "metal": 0.0, "rug": 0.6, "rayones": 0.25, "mugre": 0.4, "polvo": 0.5},
	"cuero": {"color": Color(0.25, 0.19, 0.15), "metal": 0.0, "rug": 0.55, "rayones": 0.5, "mugre": 0.5, "color_rayon": Color(0.42, 0.36, 0.3)},
	"cadena": {"color": Color(0.3, 0.27, 0.24), "metal": 0.7, "rug": 0.55, "oxido": 0.6, "mugre": 0.6},
	"disco": {"color": Color(0.7, 0.7, 0.69), "metal": 0.95, "rug": 0.3, "mugre": 0.3, "oxido": 0.2},
	"piloto": {"color": Color(0.75, 0.06, 0.04), "metal": 0.0, "rug": 0.25, "mugre": 0.3, "emision": 0.35},
	"pantalla": {"color": Color(0.1, 0.2, 0.16), "metal": 0.0, "rug": 0.2, "mugre": 0.2, "emision": 0.6},
	"led": {"color": Color(0.25, 0.95, 0.35), "metal": 0.0, "rug": 0.3, "mugre": 0.0, "emision": 1.5},
	"reflector": {"color": Color(0.95, 0.6, 0.12), "metal": 0.2, "rug": 0.25, "mugre": 0.3, "emision": 0.15},
}

static var _nada: ShaderMaterial  # material que no dibuja nada
static var _mats := {}  # "nombre_nivel de desgaste" -> material (los compartidos entre bicis)
static var _ruido: NoiseTexture2D
static var _rayas: NoiseTexture2D


## Arma la bici nueva dentro de "cuerpo" y deja en "bici" los nodos que usa la física y el ciclista.
static func construir(bici: Node3D, cuerpo: Node3D) -> void:
	var escena: Node3D = (load(ruta(bici.tipo)) as PackedScene).instantiate()
	# Materiales de esta bici: la pintura es solo suya (su color); el resto se comparte por nivel de desgaste
	var nivel := clampi(roundi(float(bici.desgaste) * 4.0), 0, 4)
	var mats := {}
	for nombre in MATERIALES:
		mats[nombre] = _material(nombre, nivel)
	var pintura: ShaderMaterial = (mats["pintura"] as ShaderMaterial).duplicate()
	pintura.set_shader_parameter("color_base", bici.color_cuadro)
	mats["pintura"] = pintura
	var mallas := {}
	for mi in escena.find_children("*", "MeshInstance3D", true, false):
		mallas[String(mi.name)] = mi
	# Cuadro (fijo)
	_poner(mallas, mats, "cuadro", cuerpo, Transform3D.IDENTITY)
	# Rueda trasera
	var tras := _rueda(cuerpo, D.EJE_TRAS)
	_poner(mallas, mats, "rueda_tras", tras, Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3.ZERO))
	bici.ruedas.append(tras)
	# Dirección: un nodo inclinado como el tubo de dirección; dentro, el manillar, que gira sobre ese eje
	var eje := Node3D.new()
	eje.name = "EjeDireccion"
	eje.position = D.ORIGEN_MANILLAR
	eje.rotation.x = D.ANGULO_DIRECCION
	cuerpo.add_child(eje)
	var manillar := Node3D.new()
	manillar.name = "Manillar"
	eje.add_child(manillar)
	var a_manillar := eje.transform.affine_inverse()   # de coordenadas de la bici a las del manillar
	_poner(mallas, mats, "direccion", manillar, a_manillar)
	var del_eje := _rueda(manillar, a_manillar * D.EJE_DEL)
	_poner(mallas, mats, "rueda_del", del_eje, Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3.ZERO))
	bici.ruedas.append(del_eje)
	bici.manillar = manillar
	bici.puno_manillar = D.PUNO
	# Bielas: hijo 0 = izquierda (girada media vuelta), hijo 1 = derecha. Cada una con su pedal.
	var bielas := Node3D.new()
	bielas.name = "Bielas"
	bielas.position = D.PEDALIER
	cuerpo.add_child(bielas)
	for lado in [-1.0, 1.0]:
		var biela := Node3D.new()
		biela.rotation.x = 0.0 if lado > 0 else PI
		bielas.add_child(biela)
		_poner(mallas, mats, "biela_der" if lado > 0 else "biela_izq", biela, Transform3D.IDENTITY)
		var pedal := Node3D.new()
		pedal.position = Vector3(D.PEDAL.x * lado, D.PEDAL.y, D.PEDAL.z)
		biela.add_child(pedal)
		_poner(mallas, mats, "pedal_der" if lado > 0 else "pedal_izq", pedal, Transform3D.IDENTITY)
		bici._pedales.append(pedal)
	bici.bielas = bielas
	bici.pedal_biela = D.PEDAL
	# Faro: el cristal se enciende con el mismo material de antes; la luz sale de delante del faro
	var luz := StandardMaterial3D.new()
	luz.albedo_color = Color(1, 0.97, 0.85)
	luz.emission_enabled = true
	luz.emission = Color(1, 0.95, 0.8)
	luz.emission_energy_multiplier = 0.0
	bici.luz_faro = luz
	for mi in manillar.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m: Material = mi.mesh.surface_get_material(i)
			if m and m.resource_name == "faro_lente":
				mi.set_surface_override_material(i, luz)
	var faro := SpotLight3D.new()
	faro.position = D.FARO + Vector3(0, 0, -0.03)
	faro.spot_range = 14.0
	faro.spot_angle = 26.0
	faro.light_energy = 3.5
	faro.visible = false
	EstiloLuces.faro_bici(faro)
	manillar.add_child(faro)
	# que apunte hacia delante y un poco abajo, como antes (el manillar está inclinado 20°)
	faro.rotation.x = -0.15 - D.ANGULO_DIRECCION
	bici.faro = faro
	escena.free()


## Nodo de una rueda: su eje Y local es el eje de la rueda (así la hace girar bici_3d.gd).
static func _rueda(padre: Node3D, pos: Vector3) -> Node3D:
	var eje := Node3D.new()
	eje.position = pos
	padre.add_child(eje)
	var rueda := Node3D.new()
	rueda.rotation.z = PI / 2.0
	eje.add_child(rueda)
	return rueda


## Saca una malla del .glb y la cuelga de "padre" con esa colocación, con los materiales de desgaste.
static func ruta(tipo: String) -> String:
	return ESCENAS.get(tipo, ESCENAS["ebike"])


static func _poner(mallas: Dictionary, mats: Dictionary, nombre: String, padre: Node3D, colocacion: Transform3D) -> MeshInstance3D:
	var original: MeshInstance3D = mallas.get(nombre)
	if original == null:
		push_warning("bici_hd: falta la pieza " + nombre)
		return null
	var mi := MeshInstance3D.new()
	mi.name = nombre
	mi.mesh = original.mesh
	mi.transform = colocacion
	mi.visibility_range_end = DISTANCIA_VISIBLE
	padre.add_child(mi)
	for i in mi.mesh.get_surface_count():
		var m: Material = mi.mesh.surface_get_material(i)
		if m and mats.has(m.resource_name):
			mi.set_surface_override_material(i, mats[m.resource_name])
	return mi


## Esconde la cadena puesta (se salió) o la vuelve a mostrar.
static func ocultar_cadena(cuerpo: Node3D, oculta: bool, desgaste: float) -> void:
	if _nada == null:
		_nada = ShaderMaterial.new()
		_nada.shader = Shader.new()
		_nada.shader.code = "shader_type spatial;\nrender_mode unshaded, shadows_disabled;\nvoid vertex() { VERTEX = vec3(0.0); }\nvoid fragment() { discard; }"
	for mi in cuerpo.find_children("cuadro", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m: Material = mi.mesh.surface_get_material(i)
			if m and m.resource_name == "cadena":
				mi.set_surface_override_material(i, _nada if oculta else material_cadena(desgaste))


static func material_cadena(desgaste: float) -> Material:
	return _material("cadena", clampi(roundi(desgaste * 4.0), 0, 4))


## Material de desgaste. nivel: 0 (nueva, limpia) a 4 (muy gastada); 3 es como el modelo de referencia.
static func _material(nombre: String, nivel: int) -> Material:
	var clave := "%s_%d" % [nombre, nivel]
	if _mats.has(clave):
		return _mats[clave]
	if _ruido == null:
		_ruido = NoiseTexture2D.new()
		_ruido.seamless = true
		_ruido.width = 256
		_ruido.height = 256
		var r := FastNoiseLite.new()
		r.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		r.frequency = 0.02
		r.fractal_octaves = 4
		_ruido.noise = r
		_rayas = NoiseTexture2D.new()
		_rayas.seamless = true
		_rayas.width = 256
		_rayas.height = 256
		var c := FastNoiseLite.new()
		c.noise_type = FastNoiseLite.TYPE_CELLULAR
		c.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		c.frequency = 0.035
		c.fractal_type = FastNoiseLite.FRACTAL_NONE
		_rayas.noise = c
		_rayas.normalize = true
	var p: Dictionary = MATERIALES[nombre]
	var k: float = [0.12, 0.4, 0.75, 1.0, 1.35][nivel]  # cuánto desgaste respecto al de la tabla
	var m := ShaderMaterial.new()
	m.shader = SOMBREADOR
	m.set_shader_parameter("color_base", p.color)
	m.set_shader_parameter("metal_base", p.get("metal", 0.0))
	m.set_shader_parameter("rugosidad_base", p.get("rug", 0.5))
	m.set_shader_parameter("rayones", minf(p.get("rayones", 0.0) * k, 1.0))
	m.set_shader_parameter("oxido", minf(p.get("oxido", 0.0) * k * k, 1.0))
	m.set_shader_parameter("mugre", minf(p.get("mugre", 0.3) * lerpf(0.35, 1.2, k / 1.35), 1.0))
	m.set_shader_parameter("polvo_abajo", minf(p.get("polvo", 0.0) * k, 1.0))
	m.set_shader_parameter("altura_polvo", p.get("altura", 0.45))
	m.set_shader_parameter("emision", p.get("emision", 0.0))
	if p.has("color_rayon"):
		m.set_shader_parameter("color_rayon", p.color_rayon)
	m.set_shader_parameter("ruido", _ruido)
	m.set_shader_parameter("rayas", _rayas)
	_mats[clave] = m
	return m
