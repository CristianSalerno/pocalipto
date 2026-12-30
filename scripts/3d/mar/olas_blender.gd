extends RefCounted
## LAS OLAS HORNEADAS EN BLENDER (tools/agua/hornear_olas.py): las carga una vez y dice la altura del
## mar en cualquier punto, con la misma cuenta que shaders/agua_blender.gdshader (los barcos y quien
## nada suben y bajan con lo que se ve).

const CARPETA := "res://assets/agua/"
const N := 32  # casillas por lado de "mar_altura"
const CUADROS := 64

static var datos := {}
static var altura_tex: Texture2DArray
static var _tabla: PackedByteArray


static func preparar() -> void:
	if not _tabla.is_empty():
		return
	datos = load(CARPETA + "olas.json").data
	var hoja: Image = load(CARPETA + "mar_altura.png")
	hoja.convert(Image.FORMAT_R8)
	var cuadros: Array[Image] = []
	var tabla := PackedByteArray()
	for k in CUADROS:
		var c := hoja.get_region(Rect2i((k % 8) * N, (k / 8) * N, N, N))
		cuadros.append(c)
		tabla.append_array(c.get_data())
	altura_tex = Texture2DArray.new()
	altura_tex.create_from_images(cuadros)
	_tabla = tabla


## Pone las láminas y sus medidas en un material de agua.
static func vestir(m: ShaderMaterial) -> void:
	preparar()
	for n: String in ["mar", "picada", "calma"]:
		m.set_shader_parameter("tex_" + n, load(CARPETA + n + ".png"))
		var d: Dictionary = datos[n]
		m.set_shader_parameter("dat_" + n, Vector4(d["tam"], d["dura"], d["alto"], d["pendiente"]))
	m.set_shader_parameter("tex_causticas", load(CARPETA + "causticas.png"))
	m.set_shader_parameter("tope_causticas", datos["causticas"]["tope"])
	m.set_shader_parameter("tex_mar_altura", altura_tex)
	m.set_shader_parameter("alto_mar_altura", datos["mar_altura"]["alto"])


static func altura(x: float, z: float, t: float) -> float:
	if _tabla.is_empty():
		return 0.0
	var d: Dictionary = datos["mar_altura"]
	var f: float = fposmod(t / d["dura"], 1.0) * CUADROS
	var a := int(f) % CUADROS
	return lerpf(_leer(x, z, a, d["tam"]), _leer(x, z, (a + 1) % CUADROS, d["tam"]), f - floorf(f)) * d["alto"]


static func _leer(x: float, z: float, cuadro: int, tam: float) -> float:
	var fx := fposmod(x / tam, 1.0) * N - 0.5
	var fz := fposmod(z / tam, 1.0) * N - 0.5
	var x0 := floori(fx)
	var z0 := floori(fz)
	var u := fx - x0
	var v := fz - z0
	var b := cuadro * N * N
	var xa := posmod(x0, N)
	var xb := (xa + 1) % N
	var za := posmod(z0, N) * N + b
	var zb := posmod(z0 + 1, N) * N + b
	return lerpf(lerpf(_tabla[za + xa], _tabla[za + xb], u), lerpf(_tabla[zb + xa], _tabla[zb + xb], u), v) / 127.5 - 1.0
