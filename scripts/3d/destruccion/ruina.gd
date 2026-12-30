extends Node3D
## Un edificio que NO es de los de casas (garage, fábrica, gasolinera...) contado como si lo fuera, para que
## escombros.gd lo pueda tirar abajo con el mismo derrumbe. Origen: la esquina del edificio, a ras de suelo.

const EN_PIE := 99


class Plano:
	var ancho := 1.0
	var fondo := 1.0
	var alto_total := 3.0
	var pisos := 1
	var paredes: Array = [[]]

	func letra(_p: int, x: int, z: int) -> String:
		return "x" if x >= 0 and z >= 0 and x < ancho and z < fondo else "."


class Estado:
	const EN_PIE := 99
	var caido := 0
	var material := "hormigon"
	var plano: Plano
	var suelo := 0.0

	func altura(_punto: Vector3, l: Vector3) -> float:
		var borde := minf(minf(l.x, plano.ancho - l.x), minf(l.z, plano.fondo - l.z))
		return suelo + smoothstep(0.0, 1.8, borde) * (0.2 + 0.08 * sin(l.x * 1.7) * cos(l.z * 1.3))


var obra := Plano.new()
var rotura := Estado.new()
var indice := 0
var montada := true
var lejos: Node3D = null
var muros: Array = [[]]
var pisos: Array = []
var techo: Node3D


## d: {"t": esquina y giro, "tam": tamaño, "cajas": [[Transform3D, tamaño]...], "m": material, "id"}
func preparar(d: Dictionary) -> void:
	global_transform = d["t"]
	indice = int(d["id"]) % 1000
	obra.ancho = d["tam"].x
	obra.fondo = d["tam"].z
	obra.alto_total = d["tam"].y
	rotura.material = d["m"]
	rotura.plano = obra
	rotura.suelo = global_position.y
	var vacio := Node3D.new()
	add_child(vacio)
	pisos = [vacio]
	techo = Node3D.new()
	add_child(techo)
	var inv := global_transform.affine_inverse()
	for c: Array in d["cajas"]:
		var l: Transform3D = inv * (c[0] as Transform3D)
		var a: AABB = l * AABB(-c[1] * 0.5, c[1])
		if a.size.y < 1.0 or maxf(a.size.x, a.size.z) < 0.7:
			continue
		var en_x := a.size.x >= a.size.z
		var m := a.get_center()
		obra.paredes[0].append({"dir": "x" if en_x else "z", "a": a.position.x if en_x else a.position.z,
			"b": a.end.x if en_x else a.end.z, "k": m.z if en_x else m.x, "fuera": true, "centro": m})


## Una pieza que va a caer: pared (se vuelca) o losa (cae plana). Se borran solas con quitar_piezas().
func pieza(malla: Mesh, material: Material, t: Transform3D, pared: bool) -> void:
	var n := MeshInstance3D.new()
	n.mesh = malla
	n.material_override = material
	n.visible = false
	(self if pared else techo).add_child(n)
	n.global_transform = t
	if pared:
		muros[0].append({"nodo": n})


func quitar_piezas() -> void:
	for w in muros[0]:
		w["nodo"].queue_free()
	muros = [[]]
	techo.queue_free()
	techo = null
