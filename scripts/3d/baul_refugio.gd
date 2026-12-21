extends StaticBody3D
## BAÚL de un refugio de superviviente (scripts/3d/refugio_3d.gd). E: robar lo que tenga dentro.

const Atrezo = preload("res://scripts/3d/atrezo.gd")

var refugio: Node3D


func _ready() -> void:
	add_to_group("interactuables")
	var madera := Atrezo.mat("madera_mueble", Color(0.55, 0.38, 0.22), 1.5)
	var hierro := Atrezo.color(Color(0.25, 0.24, 0.23), 0.5, 0.6)
	Atrezo.caja(self, Vector3(0.9, 0.45, 0.5), Vector3(0, 0.225, 0), madera)
	Atrezo.cilindro(self, 0.25, 0.25, 0.9, Vector3(0, 0.45, 0), madera, Vector3(0, 0, PI / 2), 10)
	for x in [-0.32, 0.32]:
		Atrezo.caja(self, Vector3(0.05, 0.47, 0.52), Vector3(x, 0.235, 0), hierro)
	Atrezo.caja(self, Vector3(0.1, 0.12, 0.03), Vector3(0, 0.4, 0.26), hierro)  # cerradura
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.9, 0.7, 0.5)
	forma.shape = caja
	forma.position.y = 0.35
	add_child(forma)


func texto_accion() -> String:
	if refugio.cosas_en_baul() == 0:
		return "chest of " + refugio.dueno_nombre + " (empty)"
	return "steal from the chest of " + refugio.dueno_nombre + " (if they see you, they'll be angry)"


## Para las pistas de teclas del HUD nuevo (scripts/hud/pistas_teclas.gd).
func pistas_accion() -> Array:
	if refugio.cosas_en_baul() == 0:
		return [{"accion": "interactuar", "texto": "Open chest", "detalle": refugio.dueno_nombre + "'s · empty"}]
	return [{"accion": "interactuar", "texto": "Steal", "detalle": refugio.dueno_nombre + "'s chest · angry if seen"}]


func usar(_principal) -> void:
	refugio.robar()
