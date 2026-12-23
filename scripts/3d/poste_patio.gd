extends Node3D
## Poste del patio de pruebas (scripts/3d/patio_vehiculos.gd): con E hace una cosa (ir al lago,
## devolver los vehículos a su sitio, pasar de día a noche).

const Atrezo = preload("res://scripts/3d/atrezo.gd")

var texto := ""
var detalle := ""
var accion: Callable


func preparar(p_texto: String, p_detalle: String, color: Color, p_accion: Callable) -> void:
	texto = p_texto
	detalle = p_detalle
	accion = p_accion
	add_to_group("interactuables")
	Atrezo.caja(self, Vector3(0.12, 1.3, 0.12), Vector3(0, 0.65, 0), Atrezo.color(Color(0.25, 0.25, 0.27), 0.7))
	Atrezo.caja(self, Vector3(0.9, 0.45, 0.08), Vector3(0, 1.3, 0), Atrezo.color(color, 0.6))
	Atrezo.caja(self, Vector3(0.22, 0.22, 0.1), Vector3(0, 1.0, 0.04), Atrezo.color(Color(0.85, 0.15, 0.1), 0.4))


func texto_accion() -> String:
	return texto.to_lower()


func pistas_accion() -> Array:
	return [{"accion": "interactuar", "texto": texto, "detalle": detalle}]


func usar(_principal: Node) -> void:
	accion.call()
