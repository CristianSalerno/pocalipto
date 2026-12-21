extends Node3D
## ÁRBOL QUE SE PUEDE TALAR: con E te pones a dar hachazos (tardas unos segundos y haces ruido).
## Al terminar, el árbol cae hacia el lado contrario a ti, te da madera y queda el tocón.
## Lo que da y lo que tarda está en las constantes de abajo.

const SEGUNDOS := 5.0
const MADERA := 5

var mundo: Node
var arbol: Node3D  # el árbol dibujado (tronco, ramas y su choque)
var casilla := Vector2i.ZERO
var talado := false


func _ready() -> void:
	add_to_group("interactuables")
	add_to_group("arboles")


func texto_accion() -> String:
	return "chop tree (takes %d s and makes noise · gives %d wood)" % [int(SEGUNDOS), MADERA]


## Para las pistas de teclas del HUD nuevo (scripts/hud/pistas_teclas.gd).
func pistas_accion() -> Array:
	return [{"accion": "interactuar", "texto": "Chop tree", "detalle": "%d s · noisy · +%d wood" % [int(SEGUNDOS), MADERA]}]


func usar(principal) -> void:
	principal.empezar_a_talar(self)


## El árbol cae. Con "de_golpe" (al cargar partida) desaparece sin animación.
func caer(desde: Vector3, de_golpe := false) -> void:
	talado = true
	remove_from_group("interactuables")
	# El choque deja de estorbar
	for cuerpo in arbol.find_children("*", "StaticBody3D", true, false):
		cuerpo.queue_free()
	# Tocón
	if load("res://scripts/3d/corteza.gd").encendido():
		var nuevo := MeshInstance3D.new()
		nuevo.mesh = load("res://scripts/3d/corteza.gd").tocon()
		nuevo.scale = Vector3.ONE * 0.85
		add_child(nuevo)
		_seguir_cayendo(desde, de_golpe)
		return
	var toco := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.24
	cil.bottom_radius = 0.28
	cil.height = 0.35
	toco.mesh = cil
	var corteza := StandardMaterial3D.new()
	corteza.albedo_color = Color(0.3, 0.24, 0.19)
	corteza.roughness = 0.95
	toco.material_override = corteza
	toco.position = Vector3(0, 0.17, 0)
	add_child(toco)
	var corte := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.22
	disco.bottom_radius = 0.22
	disco.height = 0.01
	corte.mesh = disco
	var madera := StandardMaterial3D.new()
	madera.albedo_color = Color(0.78, 0.62, 0.42)
	corte.material_override = madera
	corte.position = Vector3(0, 0.355, 0)
	add_child(corte)
	_seguir_cayendo(desde, de_golpe)


func _seguir_cayendo(desde: Vector3, de_golpe: bool) -> void:
	if de_golpe:
		arbol.queue_free()
		return
	# Cae hacia el lado contrario a quien lo tala, girando sobre la base
	var lejos := global_position - desde
	lejos.y = 0
	lejos = lejos.normalized() if lejos.length() > 0.01 else Vector3.FORWARD
	var eje := Vector3.UP.cross(lejos).normalized()
	var pivote := Node3D.new()
	add_child(pivote)
	pivote.global_position = global_position + Vector3(0, 0.35, 0)
	var base_global := arbol.global_transform
	arbol.reparent(pivote)
	arbol.global_transform = base_global
	var t := create_tween()
	t.tween_method(func(a: float): pivote.basis = Basis(eje, a), 0.0, PI / 2 - 0.05, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_interval(2.5)
	t.tween_property(pivote, "scale", Vector3(1, 1, 1) * 0.01, 0.6)
	t.tween_callback(pivote.queue_free)
