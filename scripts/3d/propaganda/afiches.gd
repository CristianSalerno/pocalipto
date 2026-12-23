extends RefCounted
## AFICHES, VALLAS Y PANCARTAS (23/12/2026). Los dibujos salen de tools/propaganda/afiches.py.
## Todo comparte tres materiales (uno por hoja): cada cartel solo cambia su casilla y su desgaste.

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const CARPETA := "res://assets/propaganda/"
const HOJAS := {
	"afiches": {"col": 6, "fil": 4, "razon": 512.0 / 724.0},
	"vallas": {"col": 3, "fil": 4, "razon": 2.0},
	"pancartas": {"col": 1, "fil": 4, "razon": 6.0},
}
const CUANTOS := {"afiches": 24, "vallas": 12, "pancartas": 4}

static var _materiales := {}
static var _mallas := {}
static var _modelos := {}


static func material(hoja: String) -> ShaderMaterial:
	if not _materiales.has(hoja):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/3d/propaganda/afiche.gdshader")
		m.set_shader_parameter("hoja", load(CARPETA + hoja + ".jpg"))
		m.set_shader_parameter("tela", hoja == "pancartas")
		_materiales[hoja] = m
	return _materiales[hoja]


## Un cartel plano que mira a +Z, centrado en su origen.
static func crear(padre: Node3D, hoja: String, cual: int, alto: float, desgaste := 0.4, mojado := 0.4, semilla := 1.0, luz := 0.0) -> MeshInstance3D:
	var clave := "%s_%.2f" % [hoja, alto]
	if not _mallas.has(clave):
		var q := QuadMesh.new()
		q.size = Vector2(alto * HOJAS[hoja].razon, alto)
		q.subdivide_width = 16 if hoja == "pancartas" else 4
		q.subdivide_depth = 2 if hoja == "pancartas" else 5
		_mallas[clave] = q
	return _poner(padre, _mallas[clave], hoja, cual, desgaste, mojado, semilla, luz)


## Un cartel pegado a una columna redonda de radio r (el centro del cartel mira a +Z).
static func crear_curvo(padre: Node3D, cual: int, alto: float, r: float, desgaste := 0.4, semilla := 1.0) -> MeshInstance3D:
	var clave := "curvo_%.2f_%.2f" % [alto, r]
	if not _mallas.has(clave):
		var ang: float = alto * HOJAS.afiches.razon / r
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 5:
			for i in 9:
				var a := (i / 8.0 - 0.5) * ang
				st.set_normal(Vector3(sin(a), 0, cos(a)))
				st.set_uv(Vector2(i / 8.0, j / 4.0))
				st.add_vertex(Vector3(sin(a) * r, (0.5 - j / 4.0) * alto, cos(a) * r))
		for j in 4:
			for i in 8:
				var k := j * 9 + i
				for n in [k, k + 1, k + 9, k + 1, k + 10, k + 9]:
					st.add_index(n)
		_mallas[clave] = st.commit()
	return _poner(padre, _mallas[clave], "afiches", cual, desgaste, 0.5, semilla, 0.0)


static func _poner(padre: Node3D, malla: Mesh, hoja: String, cual: int, desgaste: float, mojado: float, semilla: float, luz: float) -> MeshInstance3D:
	var h: Dictionary = HOJAS[hoja]
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = material(hoja)
	var c: int = cual % int(CUANTOS[hoja])
	m.set_instance_shader_parameter("celda", Vector4(float(c % int(h.col)) / h.col, floorf(float(c) / h.col) / h.fil, 1.0 / h.col, 1.0 / h.fil))
	m.set_instance_shader_parameter("estado", Vector4(desgaste, mojado, semilla, luz))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 60.0 if hoja == "afiches" else 220.0
	padre.add_child(m)
	return m


## En la pantalla de carga: hojas y modelos ya leídos, para que la primera valla que aparece en la
## carretera no congele la partida (eran unos 125 ms; MS-14).
static func precargar() -> void:
	for hoja in HOJAS:
		material(hoja)
	for clave in ["valla", "parada", "columna", "tablon"]:
		_escena(clave)


static func _escena(clave: String) -> PackedScene:
	if not _modelos.has(clave):
		_modelos[clave] = load(CARPETA + clave + ".glb")
	return _modelos[clave]


## Un modelo de Blender (assets/propaganda/<clave>.glb).
static func modelo(padre: Node3D, clave: String, pos := Vector3.ZERO, giro := 0.0) -> Node3D:
	var n: Node3D = _escena(clave).instantiate()
	n.position = pos
	n.rotation.y = giro
	padre.add_child(n)
	return n
