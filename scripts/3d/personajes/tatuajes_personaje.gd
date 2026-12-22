class_name TatuajesPersonaje
extends RefCounted
## Los tatuajes son imágenes sueltas de assets/personajes/tatuajes/ (cuadradas, fondo transparente). Se juntan una vez en
## una sola textura con capas, que usan todos: cada personaje solo dice qué capa, en qué parte del cuerpo y de qué tamaño.

const Catalogo := preload("res://datos/personajes/catalogo.gd")
const LADO := 384
## Dónde está cada lugar en la piel de cada cuerpo: centro (UV) y cuántos metros hay por UV (derecha x2, abajo x2).
## Medido sobre las mallas; si se rehacen los cuerpos en Blender hay que volver a medirlo.
const SITIOS := {
	"neutro": {"antebrazo_izq": [0.9110, 0.1596, 0.259, -2.608, 1.676, 0.310], "antebrazo_der": [0.0838, 0.1596, 0.259, 2.608, -1.676, 0.310],
		"hombro_der": [0.1991, 0.1540, 0.273, 2.021, -2.104, 0.248], "hombro_izq": [0.7957, 0.1540, 0.274, -2.019, 2.104, 0.246],
		"pierna_izq": [0.7380, 0.7622, 2.094, -0.451, 0.538, 4.380], "pierna_der": [0.2568, 0.7622, 2.094, 0.454, -0.538, 4.383]},
	"gordo": {"antebrazo_izq": [0.9200, 0.1581, 0.416, -3.777, 1.391, 0.494], "antebrazo_der": [0.0749, 0.1581, 0.416, 3.777, -1.391, 0.494],
		"hombro_der": [0.1869, 0.1511, 0.347, 2.873, -1.847, 0.482], "hombro_izq": [0.8079, 0.1511, 0.349, -2.873, 1.847, 0.480],
		"pierna_izq": [0.7436, 0.7614, 2.418, -0.578, 0.584, 4.362], "pierna_der": [0.2513, 0.7614, 2.417, 0.582, -0.585, 4.366]},
	"flaco": {"antebrazo_izq": [0.9108, 0.1618, 0.043, -1.636, 1.803, 0.050], "antebrazo_der": [0.0841, 0.1618, 0.043, 1.636, -1.803, 0.050],
		"hombro_der": [0.2115, 0.1573, 0.378, 1.027, -2.277, 0.047], "hombro_izq": [0.7833, 0.1573, 0.380, -1.026, 2.276, 0.046],
		"pierna_izq": [0.7392, 0.7691, 1.463, 0.039, 0.557, 4.024], "pierna_der": [0.2556, 0.7691, 1.463, -0.036, -0.558, 4.026]},
	"enano": {"antebrazo_izq": [0.9199, 0.1603, 0.241, -2.463, 1.178, 0.105], "antebrazo_der": [0.0750, 0.1603, 0.241, 2.463, -1.178, 0.105],
		"hombro_der": [0.1869, 0.1511, 0.110, 2.279, -1.232, 0.140], "hombro_izq": [0.8079, 0.1511, 0.111, -2.279, 1.232, 0.139],
		"pierna_izq": [0.7380, 0.7622, 2.199, -0.523, 0.213, 2.206], "pierna_der": [0.2568, 0.7622, 2.198, 0.501, -0.217, 2.253]},
	"gorda": {"antebrazo_izq": [0.9108, 0.1618, 0.196, -2.558, 1.526, 0.218], "antebrazo_der": [0.0841, 0.1618, 0.196, 2.558, -1.526, 0.218],
		"hombro_der": [0.1869, 0.1511, 0.143, 2.183, -1.435, 0.097], "hombro_izq": [0.8079, 0.1511, 0.144, -2.183, 1.435, 0.096],
		"pierna_izq": [0.7436, 0.7614, 2.399, -0.236, 0.189, 3.040], "pierna_der": [0.2513, 0.7614, 2.399, 0.238, -0.190, 3.044]},
	"flaca": {"antebrazo_izq": [0.9105, 0.1641, 0.050, -1.719, 1.692, 0.214], "antebrazo_der": [0.0843, 0.1641, 0.050, 1.719, -1.692, 0.214],
		"hombro_der": [0.2058, 0.1494, 0.366, 1.225, -1.900, 0.453], "hombro_izq": [0.7891, 0.1494, 0.367, -1.223, 1.900, 0.451],
		"pierna_izq": [0.7380, 0.7622, 1.384, -0.073, 0.251, 3.190], "pierna_der": [0.2568, 0.7622, 1.384, 0.073, -0.252, 3.192]},
}
const EN_CABEZA := {"cachete": [0.7028, 0.6237, -0.050, -0.655, 0.370, 0.0], "frente": [0.42, 0.5, 0.0, -0.65, 0.40, 0.0]}
const TAMANO := {"antebrazo": 0.10, "hombro": 0.115, "pierna": 0.12, "cachete": 0.05, "frente": 0.066}

static var _textura: Texture2DArray


## Todos los dibujos juntos (null si la carpeta está vacía). La primera vez los lee: llamarla al cargar.
static func textura() -> Texture2DArray:
	if _textura != null:
		return _textura
	var capas: Array[Image] = []
	for id in Catalogo.tatuajes():
		if id == "":
			continue
		var img := Image.create_empty(LADO, LADO, false, Image.FORMAT_RGBA8)
		for ext in ["png", "webp", "jpg", "svg"]:
			if ResourceLoader.exists(Catalogo.TATUAJES + id + "." + ext):
				var leida: Image = (load(Catalogo.TATUAJES + id + "." + ext) as Texture2D).get_image()
				if leida.is_compressed():
					leida.decompress()
				leida.clear_mipmaps()
				leida.convert(Image.FORMAT_RGBA8)
				leida.resize(LADO, LADO, Image.INTERPOLATE_LANCZOS)
				img = leida
				break
		img.fix_alpha_edges()
		img.generate_mipmaps()
		capas.append(img)
	if capas.is_empty():
		return null
	_textura = Texture2DArray.new()
	_textura.create_from_images(capas)
	return _textura


## [sitio, matriz] para el sombreador de la piel. sitio.x > 0 = va en el cuerpo, < 0 = en la cabeza, 0 = no tiene.
static func datos(r: Dictionary) -> Array[Vector4]:
	var capa := Catalogo.tatuajes().find(r.get("tatuaje", ""))
	var lugar: String = r.get("lugar_tatuaje", "antebrazo_izq")
	var q: Array = EN_CABEZA.get(lugar, SITIOS.get(r.get("cuerpo", "neutro"), {}).get(lugar, []))
	if capa <= 0 or q.is_empty():
		return [Vector4.ZERO, Vector4.ZERO]
	return [Vector4(-capa if lugar in EN_CABEZA else capa, q[0], q[1], TAMANO[lugar.get_slice("_", 0)]), Vector4(q[2], q[3], q[4], q[5])]
