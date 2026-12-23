extends "res://scripts/3d/mueble_3d.gd"
## Lo que se registra en los muelles: cajas de pescado, nasas, redes, la bodega del barco varado...
## Es un "mueble" más (se guarda si ya está vacío), con el modelo del mar que se le diga.

const Piezas = preload("res://scripts/3d/mar/piezas_mar.gd")

const CLASES := {
	"caja_pescado": {"nombre": "fish crate", "tam": Vector3(0.9, 0.55, 0.6), "botin": [["pescado", 0.55, 1, 2], ["t", 0.3, 1, 1], ["c", 0.3, 4, 10]]},
	"nasa": {"nombre": "lobster trap", "tam": Vector3(0.8, 0.5, 0.6), "botin": [["pescado", 0.35, 1, 1], ["t", 0.35, 1, 2], ["m", 0.25, 1, 1]]},
	"redes": {"nombre": "nets", "tam": Vector3(1.4, 0.4, 1.2), "botin": [["t", 0.8, 1, 3], ["cana", 0.3, 1, 1], ["pescado", 0.2, 1, 1]]},
	"cajas_pila": {"nombre": "state cargo", "tam": Vector3(1.6, 1.5, 1.2), "botin": [["l", 0.5, 1, 2], ["m", 0.5, 1, 2], ["c", 0.5, 5, 15], ["v", 0.2, 1, 1], ["h", 0.4, 1, 2]]},
}

var pieza := ""


static func poner(padre: Node3D, clase_mar: String, pos: Vector3, giro: float, extra := []) -> Node3D:
	var n = new()
	var c: Dictionary = CLASES[clase_mar]
	n.pieza = clase_mar
	n.configurar("mar", {"nombre": c["nombre"], "botin": c["botin"] + extra}, pos, giro)
	padre.add_child(n)
	return n


func _ready() -> void:
	add_to_group("interactuables")
	add_to_group("muebles")
	var tam: Vector3 = CLASES[pieza]["tam"]
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	f.shape = b
	f.position.y = tam.y / 2.0
	add_child(f)
	Piezas.poner(self, pieza, Vector3.ZERO, 0.0, 90.0)


## Se queda revuelta: un poco girada y hundida.
func _abrir() -> void:
	var m: Node3D = get_child(1)
	var a := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	a.tween_property(m, "rotation", Vector3(0.05, 0.22, -0.06), 0.35)
	SonidoVivo.emitir("suspenso/madera", global_position, &"Pasos", -10.0, 0.8, 14.0)
