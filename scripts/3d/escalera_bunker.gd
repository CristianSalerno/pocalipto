extends Node3D
## La escalera de mano que hay debajo de cada trampilla del búnker. E: subir a la superficie.
## Desde arriba (tercera persona) solo se ve el trozo de abajo, para que no tape la vista.

const Atrezo = preload("res://scripts/3d/atrezo.gd")

var bunker: Node
var escotilla: Node3D
var arriba: Node3D  # el trozo que sube por el agujero


func _ready() -> void:
	add_to_group("interactuables")
	var madera := Atrezo.mat("madera_mueble", Color(0.6, 0.48, 0.36), 2.0)
	var alto: float = absf(bunker.PROFUNDIDAD)
	var techo: float = bunker.ALTO
	arriba = Node3D.new()
	add_child(arriba)
	for lado in [-0.22, 0.22]:
		Atrezo.caja(self, Vector3(0.06, techo, 0.06), Vector3(lado, techo / 2.0, -0.38), madera)
		Atrezo.caja(arriba, Vector3(0.06, alto - techo, 0.06), Vector3(lado, techo + (alto - techo) / 2.0, -0.38), madera)
	var y := 0.3
	while y < alto:
		Atrezo.caja(self if y < techo else arriba, Vector3(0.44, 0.04, 0.05), Vector3(0, y, -0.38), madera)
		y += 0.35


func _process(_delta: float) -> void:
	arriba.visible = bunker.mundo != null and bunker.mundo.vista_interior()


func texto_accion() -> String:
	return "subir a la superficie"


func usar(_principal) -> void:
	bunker.subir(escotilla)
