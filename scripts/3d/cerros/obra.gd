extends RefCounted
## OBRA: junta muchas piezas quietas (cajas, vigas, tubos, letras) en UNA malla por material, con un solo
## cuerpo de choque. Una antena de doscientas vigas cuesta así lo mismo de dibujar que una caja.

const Atrezo = preload("res://scripts/3d/atrezo.gd")

static var _mallas := {}  # formas de base, compartidas

var _juntas := {}  # material -> SurfaceTool
var choques: Array = []  # [forma, transform]
var base := Transform3D.IDENTITY  # todo lo que se añade se coloca respecto a esto


static func _caja_base() -> Mesh:
	if not _mallas.has("caja"):
		var b := BoxMesh.new()
		b.size = Vector3.ONE
		_mallas["caja"] = b
	return _mallas["caja"]


static func _tubo_base(arriba: float, lados: int) -> Mesh:
	var k := "tubo_%.2f_%d" % [arriba, lados]
	if not _mallas.has(k):
		var c := CylinderMesh.new()
		c.bottom_radius = 1.0
		c.top_radius = arriba
		c.height = 1.0
		c.radial_segments = lados
		c.rings = 1
		_mallas[k] = c
	return _mallas[k]


func malla(mat: Material, m: Mesh, t: Transform3D) -> void:
	if not _juntas.has(mat):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		_juntas[mat] = s
	for i in m.get_surface_count():
		_juntas[mat].append_from(m, i, base * t)


## Caja: pos es el centro. Con choca, además no se atraviesa.
func caja(mat: Material, tam: Vector3, pos: Vector3, giro := Vector3.ZERO, choca := false) -> void:
	var b := Basis.from_euler(giro)
	malla(mat, _caja_base(), Transform3D(b * Basis.from_scale(tam), pos))
	if choca:
		choque(tam, pos, giro)


## Tubo de pie: pos es el centro.
func tubo(mat: Material, abajo: float, arriba: float, alto: float, pos: Vector3, giro := Vector3.ZERO, lados := 12, choca := false) -> void:
	malla(mat, _tubo_base(arriba / maxf(abajo, 0.001), lados), Transform3D(Basis.from_euler(giro) * Basis.from_scale(Vector3(abajo, alto, abajo)), pos))
	if choca:
		var c := CylinderShape3D.new()
		c.radius = maxf(abajo, arriba)
		c.height = alto
		choques.append([c, base * Transform3D(Basis.from_euler(giro), pos)])


## Viga cuadrada de un punto a otro.
func viga(mat: Material, a: Vector3, b: Vector3, grosor: float, choca := false) -> void:
	var d := b - a
	var largo := d.length()
	if largo < 0.01:
		return
	var y := d / largo
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var giro := Basis(x, y, x.cross(y))
	malla(mat, _caja_base(), Transform3D(giro * Basis.from_scale(Vector3(grosor, largo, grosor)), (a + b) * 0.5))
	if choca:
		var c := BoxShape3D.new()
		c.size = Vector3(grosor, largo, grosor)
		choques.append([c, base * Transform3D(giro, (a + b) * 0.5)])


func choque(tam: Vector3, pos: Vector3, giro := Vector3.ZERO) -> void:
	var c := BoxShape3D.new()
	c.size = tam
	choques.append([c, base * Transform3D(Basis.from_euler(giro), pos)])


## Torre de celosía: cuatro patas que se cierran hacia arriba, con cruces. mats se va turnando por tramos.
func torre(mats: Array, pos: Vector3, abajo: float, arriba: float, alto: float, tramos: int, grosor: float) -> void:
	for i in tramos:
		var y0 := alto * i / tramos
		var y1 := alto * (i + 1) / tramos
		var r0 := lerpf(abajo, arriba, float(i) / tramos)
		var r1 := lerpf(abajo, arriba, float(i + 1) / tramos)
		var m: Material = mats[i % mats.size()]
		for e in 4:
			var a := Vector2(1, 0).rotated(PI * 0.25 + e * PI * 0.5)
			var b := Vector2(1, 0).rotated(PI * 0.25 + (e + 1) * PI * 0.5)
			var a0 := pos + Vector3(a.x * r0, y0, a.y * r0)
			var a1 := pos + Vector3(a.x * r1, y1, a.y * r1)
			var b0 := pos + Vector3(b.x * r0, y0, b.y * r0)
			var b1 := pos + Vector3(b.x * r1, y1, b.y * r1)
			viga(m, a0, a1, grosor, i == 0)
			viga(m, a0, b1, grosor * 0.5)
			viga(m, b0, a1, grosor * 0.5)
			viga(m, a1, b1, grosor * 0.6)


## Lo ya juntado, para usarlo también en la silueta de lejos.
func sacar_mallas() -> Array:
	var r := []
	for mat in _juntas:
		r.append([mat, _juntas[mat].commit()])
	return r


## Crea los nodos. hasta = metros desde los que ya no se dibuja (0 = siempre).
func terminar(padre: Node3D, hasta := 0.0, sombra := true) -> Array:
	var r := sacar_mallas()
	for x in r:
		var mi := MeshInstance3D.new()
		mi.mesh = x[1]
		mi.material_override = x[0]
		mi.visibility_range_end = hasta
		if not sombra:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		padre.add_child(mi)
	if not choques.is_empty():
		var cuerpo := StaticBody3D.new()
		for x in choques:
			var f := CollisionShape3D.new()
			f.shape = x[0]
			f.transform = x[1]
			cuerpo.add_child(f)
		padre.add_child(cuerpo)
	return r
