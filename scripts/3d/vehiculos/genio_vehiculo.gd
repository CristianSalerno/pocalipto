extends RefCounted
## EL GENIO DE LA LATA (MS-07): los vehículos con "tose" en sus datos arrancan cuando quieren.
##   tose: 0.0 = nunca falla · 0.25 = una de cada cuatro. Con frío, de noche o golpeado, más.
## Nunca falla más de tres veces seguidas: es un chiste, no una condena. Andando, de vez en cuando tose.
## Lo llama vehiculo_3d.gd (_paso_motor) solo en la computadora de quien conduce.

const EfectosVehiculo := preload("res://scripts/3d/vehiculos/efectos_vehiculo.gd")
const MAX_SEGUIDAS := 3
const EXCUSAS := [
	"It coughs. Try again, comrade",
	"The engine requests a second opinion",
	"Starting is scheduled for the next quarter",
	"It wants a kind word. Or a kick",
	"The Lazya is thinking about it",
]
const EXCUSAS_FRIO := ["Frozen solid. So is the engine. Again!", "Too cold for the engine. It is striking", "The oil has become butter. Again!"]


## Grados bajo los 12: 0 = templado, 1 = helado. Sin el módulo del frío, la noche refresca un poco.
static func frio(v: Node3D) -> float:
	var m: Node = v.mundo.modulo("frio") if v.mundo.has_method("modulo") else null
	if m and m.has_method("grados_fuera"):
		return clampf((12.0 - float(m.grados_fuera(v.global_position))) / 22.0, 0.0, 1.0)
	return clampf(float(v.factor_luz), 0.0, 1.0) * 0.45


## Se llama cuando el motor iba a arrancar. true = no quiso.
static func no_quiso(v: Node3D) -> bool:
	var tose: float = v.datos.get("tose", 0.0)
	if tose <= 0.0:
		return false
	var seguidas: int = v.get_meta("tos_seguidas", 0)
	var f := frio(v)
	var golpeado: float = 1.0 - clampf(v.salud / maxf(v.vida_max, 1.0), 0.0, 1.0)
	if seguidas >= MAX_SEGUIDAS or randf() > tose + f * 0.5 + golpeado * 0.2:
		if seguidas > 0:
			v.mundo.mostrar_mensaje("It lives!", 1.4)
		v.set_meta("tos_seguidas", 0)
		return false
	v.set_meta("tos_seguidas", seguidas + 1)
	v._sonar("lata_tos_%d" % randi_range(1, 3), 0.9, randf_range(0.94, 1.06))
	_bocanada(v)
	var lista: Array = EXCUSAS_FRIO if f > 0.55 else EXCUSAS
	v.mundo.mostrar_mensaje(lista[randi() % lista.size()], 1.8)
	return true


## Andando: cada tanto un tirón, una explosión del escape y una nube. Solo pierde un poco de velocidad.
static func paso(v: Node3D, delta: float) -> void:
	if float(v.datos.get("tose", 0.0)) <= 0.0:
		return
	var falta: float = v.get_meta("tos_falta", 12.0) - delta * (1.0 + frio(v))
	if falta <= 0.0:
		falta = randf_range(18.0, 50.0)
		if absf(v.velocidad) > 2.0:
			v.velocidad *= 0.82
			v._sonar("lata_petardeo_%d" % randi_range(1, 2), 0.95, randf_range(0.93, 1.07))
			_bocanada(v)
			v.mundo.energia_mundo.ruido(v.global_position, 26.0)
	v.set_meta("tos_falta", falta)


## Una nube negra del escape: la misma columna del humo de motor, prendida un momento.
static func _bocanada(v: Node3D) -> void:
	var h := EfectosVehiculo.columna(v.cuerpo, Vector3(-0.45, 0.35, v.medio_largo), "negro")
	v.get_tree().create_timer(0.45).timeout.connect(func() -> void:
		if is_instance_valid(h):
			EfectosVehiculo.parar(h))
