extends Node3D
## Radiación que deja un legendario (una fuga de té o el hongo de la valija). La entienden el medidor y el mapa.

const TEXTOS := {
	"hongo": {"nombre": "EQUALITY CRATER", "frase": "Everyone here is equal now."},
	"fuga": {"nombre": "TEA SPILL", "frase": "Do not lick the floor."},
	"capsula": {"nombre": "LANDING SITE", "frase": "The cosmonaut is fine. The cosmonaut is glowing."},
}
var clase := "fuga"
## Con el lugar en el nombre: al descubrir una en el mapa no se descubren las demás.
var tipo: String:
	get: return "%s_%d_%d" % [clase, roundi(global_position.x), roundi(global_position.z)]
var DATOS: Dictionary:  # (así lo pide el rótulo de mundo_3d.gd)
	get: return {tipo: TEXTOS[clase]}
var RADIO: float:  # (así lo piden los mapas)
	get: return radio
var radio := 8.0
var fuerza := 1.6
var resta := INF  # segundos que le quedan


func _ready() -> void:
	add_to_group("zonas_radiactivas")
	set_process(resta < INF)


func _process(delta: float) -> void:
	resta -= delta
	if resta <= 0.0:
		queue_free()


func nombre() -> String:
	return TEXTOS[clase]["nombre"]


func zona() -> Rect2:
	return Rect2(global_position.x - radio, global_position.z - radio, radio * 2, radio * 2)


func cerca(p: Vector3) -> bool:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() < radio * 1.2


func nivel_en(p: Vector3) -> float:
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	if d >= radio or absf(p.y - global_position.y) > 14.0:
		return 0.0
	return fuerza * pow(1.0 - d / radio, 1.5)


func poner_objetos() -> void:
	pass
