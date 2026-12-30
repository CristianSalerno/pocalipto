extends RefCounted
## Cómo se cuelga del cuerpo el equipo (mochilas, chalecos, cinturones) para que no atraviese el abrigo.
## Las mallas de equipo traen guardado en COLOR.gba cuánto se corre cada punto cuando abajo hay un abrigo grueso
## (lo calcula _referencias/blender/personajes/piezas/equipo_comun.py). Aquí se aplica una vez y se comparte.

const TOPE := 0.125   ## metros que vale el canal lleno (igual que en equipo_comun.py)
const LUGARES := ["pecho", "cintura", "espalda"]
## Cuánto abulta lo que va abajo (1 = abrigo grueso)
const ABRIGOS := {"telogreika": 1.0, "tapado": 1.0, "piel": 1.0, "deportiva": 0.3, "nuclear": 1.0}
const CHALECOS := {"diarios": 0.42, "alfombra": 0.42, "cartel": 0.5, "miliciano": 0.55,
	"chaleco_bandera": 0.12, "chaleco_bertha": 0.12, "chaleco_caza": 0.14, "delantal_wholestock": 0.12, "delantal_parrilla": 0.12, "pechera": 0.12}

static var _corridas := {}
static var _materiales := {}


static func es_equipo(malla: Mesh) -> bool:
	return malla.get_surface_count() > 0 and (malla as ArrayMesh).surface_get_name(0) == "equipo"


static func material(nombre: String, datos := {}) -> Material:
	if not _materiales.has(nombre):
		_materiales[nombre] = PersonajeDetalle.material_tela(nombre, "equipo", "equipo", {}, datos)
	return _materiales[nombre]


static func empuje(lugar: String, receta: Dictionary) -> float:
	var k: float = ABRIGOS.get(receta.get("torso", ""), 0.0)
	if lugar != "pecho":   # las correas y el cinto van por fuera del chaleco
		k += CHALECOS.get(receta.get("pecho", ""), 0.0) * (1.0 if lugar == "espalda" else 0.6)
	return k


## La malla ya corrida hacia afuera lo que haga falta para esta ropa.
static func acomodada(malla: ArrayMesh, nombre: String, lugar: String, receta: Dictionary) -> ArrayMesh:
	var k := empuje(lugar, receta)
	if k <= 0.0 or not es_equipo(malla):
		return malla
	var clave := "%s@%.2f" % [nombre, k]
	if _corridas.has(clave):
		return _corridas[clave]
	var s := ArrayMesh.new()
	for i in malla.get_surface_count():
		var a := malla.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		for j in v.size():
			v[j] += Vector3(c[j].g - 0.5, c[j].b - 0.5, c[j].a - 0.5) * (2.0 * TOPE * k)
		a[Mesh.ARRAY_VERTEX] = v
		s.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		s.surface_set_name(i, malla.surface_get_name(i))
	s.set_meta(&"datos", malla.get_meta(&"datos", {}))
	_corridas[clave] = s
	return s


## La receta sin el equipo: PersonajeBarato junta el resto en una sola malla y el equipo se cuelga aparte.
static func sin_equipo(receta: Dictionary) -> Dictionary:
	var r := receta
	for lugar: String in LUGARES:
		if CatalogoPersonajes.colgable(lugar, receta.get(lugar, "")):
			if is_same(r, receta):
				r = receta.duplicate()
			r[lugar] = ""
	return r


## Cuelga el equipo de un PersonajeBarato (otros jugadores, supervivientes) y le pone el rebote a la mochila.
static func colgar(p: Node3D, receta: Dictionary, capa: int) -> void:
	for lugar: String in LUGARES:
		var op: String = receta.get(lugar, "")
		var nombre := "%s_%s_%s" % [lugar, op, receta.get("cuerpo", "neutro")]
		if not CatalogoPersonajes.colgable(lugar, op) or not ResourceLoader.exists(PersonajeDetalle.PIEZAS + nombre + ".res"):
			continue
		var original: ArrayMesh = load(PersonajeDetalle.PIEZAS + nombre + ".res")
		var m := MeshInstance3D.new()
		m.name = lugar.capitalize()
		m.mesh = acomodada(original, nombre, lugar, receta)
		m.skin = p.malla.skin
		m.layers = capa
		p.esqueleto.add_child(m)
		m.skeleton = NodePath("..")
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, material("%s_%s" % [lugar, op], original.get_meta(&"datos", {})))
		if lugar == "espalda":
			con_rebote(m)


static func con_rebote(m: MeshInstance3D) -> void:
	var r: Node = load("res://scripts/3d/equipo/rebote_mochila.gd").new()
	r.name = "Rebote"
	m.add_child(r)
