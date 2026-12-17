extends RefCounted
## Guido experimental: volúmenes rígidos y editables, sin armature ni texturas.
## El frente es -Z. Las articulaciones son Node3D (animadas por jugador_3d.gd).
## El mismo modelo se usa en el mundo y en el retrato del inventario.

const PIEL := Color("#dba178")
const OREJA := Color("#bf8163")
const PELO := Color("#302321")
const RIZO := Color("#46312c")
const TINTA := Color("#26212a")
const TELA := Color("#e0d1b3")
const COSTURA := Color("#bba88a")
const PANTALON := Color("#424653")
const RAYA := Color("#d0c4aa")
const ZAPATO := Color("#61534c")
const SUELA := Color("#c0ab8a")
const OLIVA := Color("#6a7046")
const OLIVA_CLARO := Color("#8d8a57")
const CORREA := Color("#3d4032")
const METAL := Color("#cfa062")

var _esfera: Mesh
var _cubo: BoxMesh
var _materiales: Dictionary = {}
var _capa := 1


func construir(raiz: Node3D, capa := 1) -> Dictionary:
	_capa = capa
	_cubo = BoxMesh.new()
	_esfera = _crear_esfera_faceteada()
	var cadera := _nudo(raiz, "Cadera", Vector3(0, 0.95, 0))
	var tronco := _nudo(cadera, "Tronco", Vector3(0, 0.02, 0))
	var pecho := _nudo(tronco, "Pecho", Vector3(0, 0.22, 0))
	var cabeza := _nudo(pecho, "Cabeza", Vector3(0, 0.37, 0))
	var rig := {"cadera": cadera, "tronco": tronco, "pecho": pecho, "cabeza": cabeza}
	_volumen(tronco, "Cintura", Vector3(0, -0.02, 0), Vector3(0.255, 0.13, 0.176), PANTALON, true)
	_volumen(pecho, "Camiseta", Vector3(0, 0.065, -0.014), Vector3(0.325, 0.315, 0.235), TELA, true)
	_volumen(pecho, "CuelloCamiseta", Vector3(0, 0.319, -0.01), Vector3(0.114, 0.036, 0.091), COSTURA, false)
	_volumen(pecho, "Cuello", Vector3(0, 0.346, -0.015), Vector3(0.079, 0.053, 0.068), PIEL, true)
	_dibujo_camiseta(pecho)
	_cara(cabeza)
	_mochila(pecho)
	for lado in [-1, 1]:
		var sufijo := "Izq" if lado < 0 else "Der"
		var clave := "_izq" if lado < 0 else "_der"
		var muslo := _nudo(cadera, "Muslo" + sufijo, Vector3(lado * 0.144, 0, 0))
		var rodilla := _nudo(muslo, "Rodilla" + sufijo, Vector3(0, -0.45, 0))
		var hombro := _nudo(pecho, "Hombro" + sufijo, Vector3(lado * 0.305, 0.243, 0.005))
		var codo := _nudo(hombro, "Codo" + sufijo, Vector3(0, -0.29, 0))
		rig["muslo" + clave] = muslo
		rig["rodilla" + clave] = rodilla
		rig["hombro" + clave] = hombro
		rig["codo" + clave] = codo
		_pierna(muslo, rodilla, lado)
		_brazo(hombro, codo, lado)
		if lado > 0:
			# Las vistas de equipo conservan la convención del antiguo enganche (Y hacia la mano).
			var mano := _nudo(codo, "EngancheManoDer", Vector3(0, -0.245, -0.01))
			mano.rotation.x = PI
			rig["mano_der"] = mano
	return rig


func _cara(cabeza: Node3D) -> void:
	_volumen(cabeza, "Cara", Vector3(0, 0.187, -0.025), Vector3(0.24, 0.247, 0.205), PIEL, true)
	_volumen(cabeza, "Menton", Vector3(0, 0.068, -0.102), Vector3(0.163, 0.113, 0.139), PIEL, true)
	_volumen(cabeza, "PeloBase", Vector3(0, 0.289, 0.052), Vector3(0.244, 0.189, 0.203), PELO, false)
	# Rizos grandes y deterministas: silueta clara desde la cámara alta.
	var rizos := [
		Vector3(-0.174, 0.367, -0.045), Vector3(-0.105, 0.416, -0.085),
		Vector3(-0.022, 0.426, -0.081), Vector3(0.066, 0.445, -0.055),
		Vector3(0.137, 0.419, -0.055), Vector3(0.194, 0.365, -0.011),
		Vector3(-0.184, 0.411, 0.066), Vector3(-0.087, 0.46, 0.059),
		Vector3(0.023, 0.474, 0.072), Vector3(0.134, 0.449, 0.081),
		Vector3(0.202, 0.391, 0.101), Vector3(-0.133, 0.394, 0.159),
		Vector3(-0.027, 0.426, 0.182), Vector3(0.08, 0.402, 0.192),
		Vector3(0.16, 0.36, 0.168), Vector3(-0.218, 0.284, 0.047),
		Vector3(0.226, 0.281, 0.056), Vector3(0.002, 0.397, -0.151),
	]
	for i in rizos.size():
		var radio := 0.062 + float(i % 4) * 0.006
		_volumen(cabeza, "Rizo%02d" % i, rizos[i], Vector3(radio, radio * 1.07, radio),
			RIZO if i % 3 == 1 else PELO, false).rotation = Vector3(i * 0.71, i * 0.33, 0)
	_caja(cabeza, "Puente", Vector3(0, 0.236, -0.241), Vector3(0.042, 0.026, 0.028), TINTA)
	_volumen(cabeza, "Nariz", Vector3(0, 0.179, -0.233), Vector3(0.048, 0.049, 0.061), PIEL.lightened(0.065), false)
	_caja(cabeza, "Boca", Vector3(0, 0.074, -0.231), Vector3(0.073, 0.012, 0.016), OREJA.darkened(0.4))
	for lado in [-1, 1]:
		_volumen(cabeza, "Oreja", Vector3(lado * 0.236, 0.175, 0), Vector3(0.039, 0.058, 0.043), PIEL, false)
		_volumen(cabeza, "Mejilla", Vector3(lado * 0.113, 0.136, -0.189), Vector3(0.067, 0.045, 0.043), PIEL, true)
		_volumen(cabeza, "Bigote", Vector3(lado * 0.052, 0.114, -0.236), Vector3(0.069, 0.035, 0.025),
			PELO, false).rotation.z = lado * -0.24
		var lente := _nudo(cabeza, "CostaGafas", Vector3(lado * 0.105, 0.23, -0.219))
		lente.rotation.y = lado * -0.16
		_caja(lente, "MonturaSuperior", Vector3(0, 0.056, -0.014), Vector3(0.183, 0.026, 0.03), TINTA)
		_caja(lente, "MonturaInferior", Vector3(0, -0.055, -0.014), Vector3(0.167, 0.022, 0.029), TINTA)
		for extremo in [-1, 1]:
			_caja(lente, "MonturaLateral", Vector3(extremo * 0.078, 0, -0.014), Vector3(0.026, 0.11, 0.031), TINTA).rotation.z = -extremo * 0.12
		_caja(cabeza, "Patilla", Vector3(lado * 0.212, 0.247, -0.107), Vector3(0.022, 0.021, 0.217), TINTA).rotation.y = lado * 0.11
		_caja(lente, "ReflejoMontura", Vector3(0.038, 0.063, -0.03), Vector3(0.064, 0.007, 0.006), Color("#686475"))
		_volumen(lente, "Ojo", Vector3(0, 0.002, -0.002), Vector3(0.045, 0.04, 0.02), Color("#fff1d2"), false)
		_volumen(lente, "Pupila", Vector3(-lado * 0.007, 0, -0.022), Vector3(0.018, 0.023, 0.009), TINTA, false)
		_volumen(lente, "BrilloOjo", Vector3(-lado * 0.009 - 0.004, 0.008, -0.03), Vector3(0.007, 0.007, 0.004), Color("#fff8e4"), false)


func _pierna(muslo: Node3D, rodilla: Node3D, lado: int) -> void:
	_volumen(muslo, "Pantalon", Vector3(0, -0.18, 0), Vector3(0.145, 0.263, 0.145), PANTALON, true)
	_caja(muslo, "BolsilloCargo", Vector3(lado * 0.122, -0.22, 0.035), Vector3(0.058, 0.127, 0.142), PANTALON.lightened(0.12), true)
	_caja(muslo, "Raya", Vector3(lado * 0.119, -0.18, -0.057), Vector3(0.022, 0.301, 0.018), RAYA, true).rotation.z = lado * 0.08
	_volumen(rodilla, "Pantorrilla", Vector3(0, -0.158, 0), Vector3(0.087, 0.221, 0.087), PIEL, true)
	_volumen(rodilla, "Calcetin", Vector3(0, -0.335, 0), Vector3(0.087, 0.125, 0.093), TELA, false)
	_caja(rodilla, "Suela", Vector3(0, -0.475, -0.06), Vector3(0.197, 0.042, 0.314), SUELA)
	_volumen(rodilla, "Zapatilla", Vector3(0, -0.432, -0.065), Vector3(0.099, 0.066, 0.161), ZAPATO, false)
	_caja(rodilla, "Cordones", Vector3(0, -0.379, -0.096), Vector3(0.077, 0.013, 0.07), TELA)


func _brazo(hombro: Node3D, codo: Node3D, lado: int) -> void:
	_volumen(hombro, "Brazo", Vector3(0, -0.155, 0), Vector3(0.087, 0.167, 0.088), PIEL, true)
	_volumen(hombro, "Manga", Vector3(0, -0.029, 0), Vector3(0.107, 0.135, 0.112), TELA, true)
	_volumen(codo, "Antebrazo", Vector3(0, -0.107, 0), Vector3(0.082, 0.158, 0.078), PIEL, true)
	_volumen(codo, "Mano", Vector3(0, -0.269, -0.013), Vector3(0.079, 0.097, 0.072), PIEL, true)
	if lado < 0:
		_volumen(codo, "Pulsera", Vector3(0, -0.217, 0), Vector3(0.079, 0.028, 0.08), TINTA, false)
		_caja(codo, "Reloj", Vector3(0, -0.22, -0.081), Vector3(0.065, 0.05, 0.026), Color("#516059"))


func _mochila(pecho: Node3D) -> void:
	_caja(pecho, "Mochila", Vector3(0, 0.105, 0.292), Vector3(0.405, 0.436, 0.243), OLIVA)
	_volumen(pecho, "TapaMochila", Vector3(0, 0.307, 0.291), Vector3(0.22, 0.094, 0.131), OLIVA_CLARO, false)
	_caja(pecho, "BolsilloMochila", Vector3(0, 0.016, 0.433), Vector3(0.316, 0.176, 0.09), OLIVA_CLARO)
	_caja(pecho, "Cremallera", Vector3(0, 0.048, 0.483), Vector3(0.253, 0.014, 0.013), CORREA)
	_caja(pecho, "Parche", Vector3(0, 0.204, 0.421), Vector3(0.143, 0.065, 0.022), CORREA)
	for i in 3:
		_caja(pecho, "MarcaParche", Vector3(float(i - 1) * 0.038, 0.206, 0.435), Vector3(0.013, 0.032, 0.009), METAL).rotation.z = -0.22
	for lado in [-1, 1]:
		_caja(pecho, "Correa", Vector3(lado * 0.167, 0.11, -0.198), Vector3(0.044, 0.37, 0.037), CORREA).rotation.z = lado * 0.15
		_caja(pecho, "Hebilla", Vector3(lado * 0.184, 0.027, -0.22), Vector3(0.05, 0.037, 0.021), METAL).rotation.z = lado * 0.15
		_caja(pecho, "BolsaLateral", Vector3(lado * 0.219, 0.007, 0.293), Vector3(0.083, 0.182, 0.15), OLIVA.darkened(0.12))
	# Del hombro al macuto por detrás: se lee bien con la cámara cenital.
	var tirante := _caja(pecho, "CorreaSuperior", Vector3(0.17, 0.298, 0.044), Vector3(0.042, 0.035, 0.369), CORREA)
	tirante.rotation.x = -0.11
	tirante = _caja(pecho, "CorreaSuperior", Vector3(-0.17, 0.298, 0.044), Vector3(0.042, 0.035, 0.369), CORREA)
	tirante.rotation.x = -0.11


func _dibujo_camiseta(pecho: Node3D) -> void:
	# Insignia de gamepad, hecha con la misma geometría simple que el resto.
	var mando := _nudo(pecho, "EstampaGamepad", Vector3(0, 0.092, -0.244))
	_volumen(mando, "Mando", Vector3.ZERO, Vector3(0.088, 0.044, 0.015), Color("#595650"), true)
	_caja(mando, "CrucetaH", Vector3(-0.037, 0.001, -0.016), Vector3(0.039, 0.009, 0.009), TELA)
	_caja(mando, "CrucetaV", Vector3(-0.037, 0.001, -0.016), Vector3(0.009, 0.039, 0.009), TELA)
	_volumen(mando, "Boton", Vector3(0.031, -0.01, -0.016), Vector3(0.009, 0.009, 0.009), Color("#b66a4c"), false)
	_volumen(mando, "Boton", Vector3(0.054, 0.009, -0.015), Vector3(0.009, 0.009, 0.009), Color("#d8a663"), false)


func _nudo(padre: Node3D, nombre: String, posicion: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = nombre
	n.position = posicion
	padre.add_child(n, true)
	return n


func _volumen(padre: Node3D, nombre: String, posicion: Vector3, radios: Vector3,
		color: Color, heridas: bool) -> MeshInstance3D:
	return _pieza(padre, nombre, posicion, radios, color, _esfera, heridas)


func _caja(padre: Node3D, nombre: String, posicion: Vector3, dimensiones: Vector3,
		color: Color, heridas := false) -> MeshInstance3D:
	return _pieza(padre, nombre, posicion, dimensiones, color, _cubo, heridas)


func _pieza(padre: Node3D, nombre: String, posicion: Vector3, dimensiones: Vector3,
		color: Color, malla: Mesh, heridas: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	mi.position = posicion
	mi.scale = dimensiones
	mi.mesh = malla
	mi.layers = _capa
	if not _materiales.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.9
		_materiales[color] = mat
	mi.material_override = _materiales[color]
	if heridas:
		mi.set_meta(&"heridas_guido", true)
	padre.add_child(mi, true)
	return mi


func _crear_esfera_faceteada() -> ArrayMesh:
	# Una esfera unitaria compartida por cuerpo, rizos y detalles. Normales por
	# triángulo (no suavizadas) para un acabado low-poly bajo la luz del juego.
	var fuente := SphereMesh.new()
	fuente.radius = 1.0
	fuente.height = 2.0
	fuente.radial_segments = 10
	fuente.rings = 4
	var src := fuente.surface_get_arrays(0)
	var vertices: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var normales_base: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = src[Mesh.ARRAY_INDEX]
	var caras := PackedVector3Array()
	var normales := PackedVector3Array()
	for i in range(0, indices.size(), 3):
		var a := vertices[indices[i]]
		var b := vertices[indices[i + 1]]
		var c := vertices[indices[i + 2]]
		var normal := (b - a).cross(c - a)
		if normal.length_squared() < 0.000001:
			continue
		normal = normal.normalized()
		if normal.dot(normales_base[indices[i]]) < 0:
			normal = -normal
		caras.append_array(PackedVector3Array([a, b, c]))
		normales.append_array(PackedVector3Array([normal, normal, normal]))
	var dst := []
	dst.resize(Mesh.ARRAY_MAX)
	dst[Mesh.ARRAY_VERTEX] = caras
	dst[Mesh.ARRAY_NORMAL] = normales
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dst)
	return m
