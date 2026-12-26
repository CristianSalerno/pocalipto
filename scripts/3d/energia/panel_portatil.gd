extends Node3D
## Panel solar portátil puesto en el suelo. De día carga despacio el celular (si estás al lado) y la
## bici o el vehículo eléctrico chico que tenga cerca. E lo recoge.

const Piezas = preload("res://scripts/3d/energia/piezas_energia.gd")
const ALCANCE := 3.0
const ALCANCE_CELULAR := 2.5
const POR_SEGUNDO := 0.25  # % por segundo a pleno sol
const MASA_CHICA := 600.0  # kilos: lo más pesado que puede cargar

var gestor: Node
var clave := ""


func _ready() -> void:
	add_to_group("interactuables")
	add_to_group("paneles_portatiles")
	Piezas.poner(self, "panel_portatil")


func texto_accion() -> String:
	return "pick up the solar panel"


func pistas_accion() -> Array:
	return [{"accion": "interactuar", "texto": "Pick up solar panel", "detalle": "charging" if gestor.sol() > 0.05 else "needs sunlight"}]


func usar(_principal: Node) -> void:
	gestor.recoger_panel(self)


## Cada segundo, desde el gestor. Los vehículos y las bicis los carga quien manda (sin "bicis_online", cada máquina sus bicis).
func pasar(segundos: float, manda: bool) -> void:
	var sol: float = gestor.sol()
	if sol <= 0.05:
		return
	var v: Node3D = gestor.vehiculo_cerca(global_position, ALCANCE, "electrica")
	if v and (manda or (v.is_in_group("bicis") and not Red.extra.bicis.hay())) and not (v.get("masa") != null and float(v.get("masa")) > MASA_CHICA):
		v.cargar_energia(v.energia_max * POR_SEGUNDO / 100.0 * sol * segundos)


func estado() -> Variant:
	return [global_position, rotation.y]


func poner_estado(v: Variant, _de_golpe := false) -> void:
	global_position = v[0]
	rotation.y = v[1]
