extends Node3D
## LA RADIACIÓN DE LA PLANTA. Va en el grupo "zonas_radiactivas" (medidor, mapa y rótulo ya lo entienden).
## Tres escalones: patio y oficinas (poca), sala de turbinas (bastante) y la sala del reactor (mata en segundos sin equipo).

const Datos = preload("res://datos/planta.gd")
const DATOS := {"planta": {"nombre": "THE PLANT", "frase": "It did not explode. Please ignore the hole."}}
const RADIO := 95.0

var tipo := "planta"
var recinto: Node3D
var sellada := false
var puerta_abierta := false


func nombre() -> String:
	return DATOS[tipo]["nombre"]


func zona() -> Rect2:
	return Rect2(global_position.x - 78, global_position.z - 58, 156, 116)


## Se descubre al ver la chimenea, bastante antes de llegar.
func cerca(p: Vector3) -> bool:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() < 150.0


func nivel_en(p: Vector3) -> float:
	var l := to_local(p)
	var d := Vector2(l.x, l.z).length()
	if d >= Datos.RAD_ALCANCE or absf(l.y) > 14.0:
		return 0.0
	var n := Datos.RAD_PATIO * clampf((Datos.RAD_ALCANCE - d) / 25.0, 0.0, 1.0)
	var al_pozo := Vector2(l.x - recinto.POZO.x, l.z - recinto.POZO.z).length()
	if recinto.en_reactor(l):
		n = Datos.RAD_REACTOR * clampf(1.2 - al_pozo / 40.0, 0.5, 1.0)
	elif recinto.en_nave(l):
		n = Datos.RAD_NAVES * (1.35 if puerta_abierta and l.x > 8.0 else 1.0)
	else:
		n += 2.0 * clampf(1.0 - al_pozo / 34.0, 0.0, 1.0)
	return n * (Datos.SELLADA if sellada else 1.0)


## Pastillas antirradiación en la garita (lo pide el mundo al empezar una partida nueva).
func poner_objetos() -> void:
	recinto.mundo._crear_objeto("r", global_position + Vector3(3.0, 0.1, 53.5), 2)
