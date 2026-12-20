extends RefCounted
## Guido experimental: volúmenes rígidos y editables, sin armature ni texturas.
## El frente es -Z. Las articulaciones son Node3D (animadas por jugador_3d.gd).
## El mismo modelo se usa en el mundo y en el retrato del inventario.
## Con "aspecto" se hacen otras personas con el mismo estilo (los supervivientes):
##   sexo: "hombre" o "mujer" (la mujer: hombros y cintura más estrechos, pecho, cara más fina,
##         labios y pestañas) · peinado: "rizos" (Guido), "corto", "rapado", "calvo", "melena",
##         "coleta" o "moño" · barba: "bigote" (Guido), "barba", "perilla" o "" · gafas: true/false
##   colores: piel, pelo, camiseta, pantalon, zapato · mochila: true/false · estampa: true/false
##   complexion: "delgado", "normal" o "fuerte" (más estrecho o más ancho de cuerpo, brazos y piernas)
##   altura: 0.94 (bajo), 1.0 o 1.06 (alto): escala todo el muñeco
##   hd: true = el Guido nuevo de alta calidad (scripts/3d/guido_hd.gd) cuando sirve para este aspecto

const GuidoHD := preload("res://scripts/3d/guido_hd.gd")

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
static var _esfera_comun: Mesh = null
static var _cubo_comun: BoxMesh = null
var _materiales: Dictionary = {}
var _capa := 1
var _asp := {}
var _piel := PIEL
var _pelo := PELO
var _rizo := RIZO
var _tela := TELA
var _costura := COSTURA
var _pantalon := PANTALON
var _zapato := ZAPATO
var _mujer := false


func construir(raiz: Node3D, capa := 1, aspecto := {}) -> Dictionary:
	_capa = capa
	_asp = aspecto
	_mujer = aspecto.get("sexo", "hombre") == "mujer"
	_piel = aspecto.get("piel", PIEL)
	_pelo = aspecto.get("pelo", PELO)
	_rizo = _pelo.lightened(0.12)
	_tela = aspecto.get("camiseta", TELA)
	_costura = _tela.darkened(0.18)
	_pantalon = aspecto.get("pantalon", PANTALON)
	_zapato = aspecto.get("zapato", ZAPATO)
	# Una esfera y un cubo para TODOS los muñecos (antes cada uno hacía los suyos): así las
	# piezas iguales se pueden juntar (ver fundir_personaje.gd)
	if _esfera_comun == null:
		_esfera_comun = _crear_esfera_faceteada()
		_cubo_comun = BoxMesh.new()
	_cubo = _cubo_comun
	_esfera = _esfera_comun
	var cadera := _nudo(raiz, "Cadera", Vector3(0, 0.95, 0))
	var tronco := _nudo(cadera, "Tronco", Vector3(0, 0.02, 0))
	var pecho := _nudo(tronco, "Pecho", Vector3(0, 0.22, 0))
	var cabeza := _nudo(pecho, "Cabeza", Vector3(0, 0.37, 0))
	var rig := {"cadera": cadera, "tronco": tronco, "pecho": pecho, "cabeza": cabeza}
	var ancho := 0.86 if _mujer else 1.0  # la mujer, más estrecha de hombros y cintura
	_volumen(tronco, "Cintura", Vector3(0, -0.02, 0), Vector3(0.255 * (0.97 if _mujer else 1.0), 0.13, 0.176), _pantalon, true)
	_volumen(pecho, "Camiseta", Vector3(0, 0.065, -0.014), Vector3(0.325 * ancho, 0.315, 0.235 * (0.92 if _mujer else 1.0)), _tela, true)
	if _mujer:
		for lado in [-1, 1]:
			_volumen(pecho, "PechoMujer", Vector3(lado * 0.085, 0.12, -0.19), Vector3(0.09, 0.08, 0.075), _tela, false)
	_volumen(pecho, "CuelloCamiseta", Vector3(0, 0.319, -0.01), Vector3(0.114 * ancho, 0.036, 0.091), _costura, false)
	_volumen(pecho, "Cuello", Vector3(0, 0.346, -0.015), Vector3(0.079 * (0.85 if _mujer else 1.0), 0.053, 0.068), _piel, true)
	if aspecto.get("estampa", aspecto.is_empty()):
		_dibujo_camiseta(pecho)
	_cara(cabeza)
	if aspecto.get("mochila", true):
		_mochila(pecho)
	for lado in [-1, 1]:
		var sufijo := "Izq" if lado < 0 else "Der"
		var clave := "_izq" if lado < 0 else "_der"
		var muslo := _nudo(cadera, "Muslo" + sufijo, Vector3(lado * 0.144, 0, 0))
		var rodilla := _nudo(muslo, "Rodilla" + sufijo, Vector3(0, -0.45, 0))
		var hombro := _nudo(pecho, "Hombro" + sufijo, Vector3(lado * 0.305 * (0.88 if _mujer else 1.0), 0.243, 0.005))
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
	_complexion(rig, String(aspecto.get("complexion", "normal")))
	var altura: float = aspecto.get("altura", 1.0)
	if not is_equal_approx(altura, 1.0):
		raiz.scale *= altura
	# Guido nuevo (modelo de alta calidad) si está encendido y sabe hacer este aspecto
	if GuidoHD.sirve(aspecto):
		GuidoHD.poner(raiz, rig, aspecto, capa)
	return rig


## Complexión: ensancha o estrecha el cuerpo (tronco, brazos y piernas), sin tocar la cabeza.
func _complexion(rig: Dictionary, tipo: String) -> void:
	var k := 1.0
	match tipo:
		"delgado": k = 0.88
		"fuerte": k = 1.16
	if is_equal_approx(k, 1.0):
		return
	rig["tronco"].scale = Vector3(k, 1.0, k)
	rig["cabeza"].scale = Vector3(1.0 / k, 1.0, 1.0 / k)  # la cabeza, igual
	for lado in ["_izq", "_der"]:
		rig["muslo" + lado].scale = Vector3(k, 1.0, k)


func _cara(cabeza: Node3D) -> void:
	var fina := 0.9 if _mujer else 1.0
	_volumen(cabeza, "Cara", Vector3(0, 0.187, -0.025), Vector3(0.24 * (0.95 if _mujer else 1.0), 0.247, 0.205), _piel, true)
	_volumen(cabeza, "Menton", Vector3(0, 0.068 + (0.012 if _mujer else 0.0), -0.102), Vector3(0.163 * fina, 0.113 * fina, 0.139 * fina), _piel, true)
	_peinado(cabeza, _asp.get("peinado", "rizos"))
	var gafas: bool = _asp.get("gafas", true)
	if gafas:
		_caja(cabeza, "Puente", Vector3(0, 0.236, -0.241), Vector3(0.042, 0.026, 0.028), TINTA)
	_volumen(cabeza, "Nariz", Vector3(0, 0.179, -0.233), Vector3(0.048 * fina, 0.049 * fina, 0.061 * fina), _piel.lightened(0.065), false)
	if _mujer:
		_volumen(cabeza, "Labios", Vector3(0, 0.08, -0.228), Vector3(0.05, 0.017, 0.02), Color("#b0544e"), false)
	else:
		_caja(cabeza, "Boca", Vector3(0, 0.074, -0.231), Vector3(0.073, 0.012, 0.016), OREJA.darkened(0.4))
	var barba: String = _asp.get("barba", "bigote")
	if barba == "barba" or barba == "perilla":
		var ancho_b := 0.15 if barba == "barba" else 0.07
		_volumen(cabeza, "Barba", Vector3(0, 0.07, -0.12), Vector3(ancho_b, 0.1, 0.12), _pelo, false)
	for lado in [-1, 1]:
		_volumen(cabeza, "Oreja", Vector3(lado * 0.236 * fina, 0.175, 0), Vector3(0.039, 0.058, 0.043), _piel, false)
		_volumen(cabeza, "Mejilla", Vector3(lado * 0.113, 0.136, -0.189), Vector3(0.067, 0.045, 0.043), _piel.lerp(Color("#e08f80"), 0.3) if _mujer else _piel, true)
		if barba == "bigote" or barba == "barba":
			_volumen(cabeza, "Bigote", Vector3(lado * 0.052, 0.114, -0.236), Vector3(0.069, 0.035, 0.025),
				_pelo, false).rotation.z = lado * -0.24
		if _mujer and _asp.get("pendientes", true):
			_volumen(cabeza, "Pendiente", Vector3(lado * 0.232, 0.115, -0.01), Vector3(0.014, 0.014, 0.014), METAL, false)
		var lente := _nudo(cabeza, "CostaGafas", Vector3(lado * 0.105, 0.23, -0.219))
		lente.rotation.y = lado * -0.16
		if gafas:
			_caja(lente, "MonturaSuperior", Vector3(0, 0.056, -0.014), Vector3(0.183, 0.026, 0.03), TINTA)
			_caja(lente, "MonturaInferior", Vector3(0, -0.055, -0.014), Vector3(0.167, 0.022, 0.029), TINTA)
			for extremo in [-1, 1]:
				_caja(lente, "MonturaLateral", Vector3(extremo * 0.078, 0, -0.014), Vector3(0.026, 0.11, 0.031), TINTA).rotation.z = -extremo * 0.12
			_caja(cabeza, "Patilla", Vector3(lado * 0.212, 0.247, -0.107), Vector3(0.022, 0.021, 0.217), TINTA).rotation.y = lado * 0.11
			_caja(lente, "ReflejoMontura", Vector3(0.038, 0.063, -0.03), Vector3(0.064, 0.007, 0.006), Color("#686475"))
		else:
			_caja(lente, "Ceja", Vector3(0, 0.05, -0.01), Vector3(0.08, 0.014, 0.014), _pelo).rotation.z = lado * 0.1
		if _mujer:
			_caja(lente, "Pestanas", Vector3(lado * 0.02, 0.03, -0.02), Vector3(0.06, 0.01, 0.01), TINTA).rotation.z = lado * -0.15
		_volumen(lente, "Ojo", Vector3(0, 0.002, -0.002), Vector3(0.045, 0.04, 0.02), Color("#fff1d2"), false)
		_volumen(lente, "Pupila", Vector3(-lado * 0.007, 0, -0.022), Vector3(0.018, 0.023, 0.009), TINTA, false)
		_volumen(lente, "BrilloOjo", Vector3(-lado * 0.009 - 0.004, 0.008, -0.03), Vector3(0.007, 0.007, 0.004), Color("#fff8e4"), false)


## El pelo según el peinado (todos con el mismo estilo de volúmenes facetados).
func _peinado(cabeza: Node3D, peinado: String) -> void:
	if peinado == "calvo":
		for lado in [-1, 1]:  # solo un poco a los lados y detrás
			_volumen(cabeza, "PeloLado", Vector3(lado * 0.2, 0.22, 0.06), Vector3(0.06, 0.09, 0.12), _pelo, false)
		_volumen(cabeza, "PeloNuca", Vector3(0, 0.2, 0.15), Vector3(0.16, 0.08, 0.07), _pelo, false)
		_volumen(cabeza, "Calva", Vector3(0, 0.3, 0.02), Vector3(0.232, 0.17, 0.2), _piel, false)
		return
	_volumen(cabeza, "PeloBase", Vector3(0, 0.289, 0.052), Vector3(0.244, 0.189 if peinado != "rapado" else 0.17, 0.203), _pelo, false)
	match peinado:
		"rizos":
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
					_rizo if i % 3 == 1 else _pelo, false).rotation = Vector3(i * 0.71, i * 0.33, 0)
		"corto":
			_volumen(cabeza, "PeloArriba", Vector3(0, 0.39, 0.0), Vector3(0.22, 0.09, 0.2), _pelo, false)
			_volumen(cabeza, "Flequillo", Vector3(0.04, 0.37, -0.15), Vector3(0.16, 0.06, 0.07), _rizo, false).rotation.z = -0.2
		"rapado":
			pass
		"melena":
			_volumen(cabeza, "PeloArriba", Vector3(0, 0.39, 0.0), Vector3(0.235, 0.1, 0.21), _pelo, false)
			_volumen(cabeza, "Flequillo", Vector3(0, 0.355, -0.16), Vector3(0.2, 0.07, 0.07), _rizo, false)
			_volumen(cabeza, "MelenaAtras", Vector3(0, 0.1, 0.13), Vector3(0.23, 0.3, 0.13), _pelo, false)
			for lado in [-1, 1]:
				_volumen(cabeza, "MelenaLado", Vector3(lado * 0.2, 0.12, -0.01), Vector3(0.07, 0.27, 0.12), _pelo, false)
		"coleta":
			_volumen(cabeza, "PeloArriba", Vector3(0, 0.385, 0.0), Vector3(0.228, 0.095, 0.205), _pelo, false)
			_volumen(cabeza, "Flequillo", Vector3(-0.05, 0.355, -0.155), Vector3(0.15, 0.06, 0.07), _rizo, false).rotation.z = 0.25
			_volumen(cabeza, "Goma", Vector3(0, 0.31, 0.22), Vector3(0.04, 0.04, 0.03), Color("#c0392b"), false)
			for k in 3:
				_volumen(cabeza, "Coleta", Vector3(0, 0.27 - k * 0.1, 0.25 + k * 0.025), Vector3(0.075 - k * 0.012, 0.075, 0.075 - k * 0.012), _pelo if k % 2 == 0 else _rizo, false)
		"moño":
			_volumen(cabeza, "PeloArriba", Vector3(0, 0.385, 0.0), Vector3(0.228, 0.095, 0.205), _pelo, false)
			_volumen(cabeza, "Mono", Vector3(0, 0.46, 0.1), Vector3(0.1, 0.09, 0.1), _rizo, false)


func _pierna(muslo: Node3D, rodilla: Node3D, lado: int) -> void:
	var fino := 0.88 if _mujer else 1.0
	_volumen(muslo, "Pantalon", Vector3(0, -0.18, 0), Vector3(0.145 * fino, 0.263, 0.145 * fino), _pantalon, true)
	_caja(muslo, "BolsilloCargo", Vector3(lado * 0.122 * fino, -0.22, 0.035), Vector3(0.058, 0.127, 0.142), _pantalon.lightened(0.12), true)
	_caja(muslo, "Raya", Vector3(lado * 0.119, -0.18, -0.057), Vector3(0.022, 0.301, 0.018), RAYA, true).rotation.z = lado * 0.08
	_volumen(rodilla, "Pantorrilla", Vector3(0, -0.158, 0), Vector3(0.087 * fino, 0.221, 0.087 * fino), _piel, true)
	_volumen(rodilla, "Calcetin", Vector3(0, -0.335, 0), Vector3(0.087, 0.125, 0.093), TELA, false)
	_caja(rodilla, "Suela", Vector3(0, -0.475, -0.06), Vector3(0.197, 0.042, 0.314), SUELA)
	_volumen(rodilla, "Zapatilla", Vector3(0, -0.432, -0.065), Vector3(0.099, 0.066, 0.161), _zapato, false)
	_caja(rodilla, "Cordones", Vector3(0, -0.379, -0.096), Vector3(0.077, 0.013, 0.07), TELA)


func _brazo(hombro: Node3D, codo: Node3D, lado: int) -> void:
	var fino := 0.85 if _mujer else 1.0
	_volumen(hombro, "Brazo", Vector3(0, -0.155, 0), Vector3(0.087 * fino, 0.167, 0.088 * fino), _piel, true)
	_volumen(hombro, "Manga", Vector3(0, -0.029, 0), Vector3(0.107 * fino, 0.135, 0.112 * fino), _tela, true)
	_volumen(codo, "Antebrazo", Vector3(0, -0.107, 0), Vector3(0.082 * fino, 0.158, 0.078 * fino), _piel, true)
	_volumen(codo, "Mano", Vector3(0, -0.269, -0.013), Vector3(0.079 * fino, 0.097, 0.072 * fino), _piel, true)
	if lado < 0 and _asp.is_empty():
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


static func _crear_esfera_faceteada() -> ArrayMesh:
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
