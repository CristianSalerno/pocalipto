extends RefCounted
## CARTELES PINTADOS (30/12/2026). Todos salen de una sola lámina (assets/carteles/carteles.jpg) y comparten un material.
## Para añadir o cambiar uno: tools/letras/carteles.js y después python3 tools/letras/carteles.py
## Uso: Rotulos.poner(padre, "ХЛЕБ", posición, giro) — pos es el centro de la CARA; el grosor va hacia atrás.

const Datos := preload("res://datos/rotulos.gd")
const LAMINA := "res://assets/carteles/carteles.jpg"

## Tableros que ya vienen en una pieza de Blender (Fort Mullet): pieza -> [cartel, centro de la cara].
const EN_PIEZA := {
	"fm_frente_rancho": ["EL RANCHO", Vector3(0, 1.1, 0.1)],
	"fm_frente_wholestock": ["WHOLESTOCK", Vector3(0, 1.25, 0.1)],
	"fm_frente_bbq": ["BOONE'S BBQ", Vector3(0, 1.0, 0.1)],
	"fm_frente_garage": ["BERTHA'S GARAGE", Vector3(0, 0.85, 0.1)],
	"fm_letrero_rhonda": ["RHONDA'S", Vector3(0, 0.17, 0.05)],
}

static var _mat: StandardMaterial3D
static var _mallas := {}


static func hay(clave: String) -> bool:
	return Datos.SITIO.has(clave)


static func tam(clave: String) -> Vector2:
	return Datos.SITIO[clave][1]


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.albedo_texture = load(LAMINA)
		_mat.roughness = 0.82
		_mat.metallic_specular = 0.3
		_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _mat


## medida: si no se da, la del cartel. hasta: metros a los que deja de verse.
static func poner(padre: Node, clave: String, pos: Vector3, giro := 0.0, hasta := 140.0, grosor := 0.02, medida := Vector2.ZERO) -> MeshInstance3D:
	if not hay(clave):
		push_warning("Rotulos: no existe el cartel «%s»" % clave)
		return null
	var d := MeshInstance3D.new()
	d.name = "Rotulo"
	d.mesh = _malla(clave, medida if medida != Vector2.ZERO else tam(clave), grosor)
	d.position = pos
	d.rotation.y = giro
	d.visibility_range_end = hasta
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.set_meta("rotulo", clave)
	padre.add_child(d, true)
	return d


## Tabla sin tapa de atrás: la cara lleva el dibujo y los cantos, el color de su orilla.
static func _malla(clave: String, m: Vector2, g: float) -> ArrayMesh:
	var id := "%s|%s|%s" % [clave, m, g]
	if _mallas.has(id):
		return _mallas[id]
	var r: Rect2 = Datos.SITIO[clave][0]
	var a := r.position / Datos.HOJA
	var b := r.end / Datos.HOJA
	var x := m.x / 2.0
	var y := m.y / 2.0
	var p := [Vector3(-x, y, 0), Vector3(x, y, 0), Vector3(x, -y, 0), Vector3(-x, -y, 0)]
	var u := [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cara(st, p, u, Vector3.BACK)
	if g > 0.0:
		var h := Vector3(0, 0, -g)
		var n := [Vector3.UP, Vector3.RIGHT, Vector3.DOWN, Vector3.LEFT]
		for i in 4:
			var j := (i + 1) % 4
			_cara(st, [p[i] + h, p[j] + h, p[j], p[i]], [u[i], u[j], u[j], u[i]], n[i])
	st.set_material(material())
	_mallas[id] = st.commit()
	return _mallas[id]


static func _cara(st: SurfaceTool, p: Array, u: Array, n: Vector3) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.set_uv(u[i])
		st.add_vertex(p[i])
