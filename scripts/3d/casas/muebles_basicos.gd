extends RefCounted
## MUEBLES DE EMERGENCIA: solo se usan si no está el módulo "muebles". Pocos, contra las paredes, sin tapar puertas.

const Atrezo = preload("res://scripts/3d/atrezo.gd")
## tipo de cuarto -> muebles: [qué, ancho, fondo]
const QUE := {
	"dormitorio": [["cama", 1.1, 2.1], ["armario", 0.95, 0.55]],
	"dormitorio_ninos": [["cama", 1.1, 2.1], ["cajonera", 0.9, 0.5]],
	"sala": [["sofa", 2.1, 1.0], ["estanteria", 1.0, 0.45], ["cajonera", 0.9, 0.5]],
	"cocina": [["cajonera", 0.9, 0.5], ["armario", 0.95, 0.55]],
	"comedor": [["estanteria", 1.0, 0.45]],
	"cuartel": [["cama", 1.1, 2.1], ["cama", 1.1, 2.1], ["armario", 0.95, 0.55]],
	"tienda": [["estanteria", 1.0, 0.45], ["estanteria", 1.0, 0.45], ["armario", 0.95, 0.55]],
	"altillo": [["cajas", 1.2, 1.0]], "deposito": [["cajas", 1.2, 1.0], ["estanteria", 1.0, 0.45]],
	"establo": [["cajas", 1.2, 1.0]], "garaje": [["cajas", 1.2, 1.0]], "taller": [["estanteria", 1.0, 0.45]],
	"despacho": [["estanteria", 1.0, 0.45], ["cajonera", 0.9, 0.5]], "oficina": [["armario", 0.95, 0.55]],
	"consultorio": [["cama", 1.1, 2.1], ["armario", 0.95, 0.55]], "aula": [["estanteria", 1.0, 0.45]],
}


static func amueblar(mundo: Node3D, h: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = h["semilla"]
	var libre: Rect2 = h["rect"]
	var ocupado: Array[Rect2] = []
	for p in h["puertas"]:
		var a: float = p["ancho"] / 2 + 0.35
		ocupado.append(Rect2(p["pos"] - Vector2(a, a), Vector2(a, a) * 2).grow(0.35))
	for z in h["huecos"]:
		ocupado.append(z)
	for q in QUE.get(h["tipo"], []):
		for intento in 24:
			var lado := r.randi() % 4
			var ancho: float = q[1]
			var fondo: float = q[2]
			var pos: Vector2
			var tam := Vector2(ancho, fondo) if lado < 2 else Vector2(fondo, ancho)
			if tam.x > libre.size.x or tam.y > libre.size.y:
				continue
			pos.x = r.randf_range(libre.position.x, libre.end.x - tam.x)
			pos.y = r.randf_range(libre.position.y, libre.end.y - tam.y)
			match lado:
				0: pos.y = libre.position.y
				1: pos.y = libre.end.y - tam.y
				2: pos.x = libre.position.x
				3: pos.x = libre.end.x - tam.x
			var sitio := Rect2(pos, tam)
			if ocupado.any(func(o): return o.intersects(sitio)):
				continue
			ocupado.append(sitio.grow(0.1))
			_poner(mundo, h, q[0], Vector3(sitio.get_center().x, h["y"], sitio.get_center().y), [0.0, PI, PI / 2, -PI / 2][lado], r.randi() % 9999)
			break


static func _poner(mundo: Node3D, h: Dictionary, que: String, pos: Vector3, giro: float, semilla: int) -> void:
	var padre: Node3D = h["padre"]
	match que:
		"cama": Atrezo.cama(padre, pos, giro, semilla)
		"sofa": Atrezo.sofa(padre, pos, giro, semilla)
		"estanteria": Atrezo.estanteria(padre, pos, giro, semilla)
		"cajas": Atrezo.cajas(padre, pos, semilla)
		_:
			var datos: Dictionary = mundo.MUEBLES["A" if que == "armario" else "J"]
			var m := StaticBody3D.new()
			m.set_script(load("res://scripts/3d/mueble_3d.gd"))
			m.configurar(datos["clase"], datos, padre.global_transform * pos, giro)
			padre.add_child(m)
			m.position = pos
			m.rotation.y = giro
