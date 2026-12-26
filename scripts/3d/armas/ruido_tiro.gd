extends RefCounted
## EL RUIDO DE UN TIRO: a quién le llega y qué hace. Los infectados van al LUGAR del ruido, no a donde estás:
## los de cerca vuelven la cabeza enseguida; los de lejos lo oyen después y aciertan peor el sitio.
## Llega menos lejos con lluvia, bajo techo o con paredes en medio, y varios tiros seguidos atraen más.
## En línea lo calcula solo el anfitrión, también el de los invitados (scripts/red/red_mundo.gd, tiro_de).
## Interruptor "ruido_tiro". Lo crea disparos.gd.

const Blancos := preload("res://scripts/3d/animales/blancos.gd")
const VELOCIDAD := 90.0        # m/s: más lento que el de verdad, para que se note que les va llegando
const BAJO_TECHO := 0.6
const CON_PARED := 0.65        # a este tanto del radio, con una pared en medio, ya no llega
const RACHA_MAX := 1.35
const CERCA := 12.0

var mundo: Node3D
var ultimo := {}               # para probar: {"radio", "oyeron"}
var _rachas := {}              # quién dispara -> cuánto lleva tirando (1 = un tiro suelto)


func avanzar(delta: float) -> void:
	for quien in _rachas.keys():
		_rachas[quien] = float(_rachas[quien]) - delta * 0.09
		if _rachas[quien] <= 1.0:
			_rachas.erase(quien)


## `quien`: 0 si eres tú, o el número del invitado.
func sonar(pos: Vector3, radio: float, quien: int) -> void:
	if not Fisica.on("ruido_tiro"):
		if not (quien == 0 and Red.activa() and not Red.es_anfitrion()):
			mundo.energia_mundo.ruido(pos, radio)
		return
	if Red.activa() and not Red.es_anfitrion():
		return  # al anfitrión ya le llega el disparo
	var racha: float = _rachas.get(quien, 1.0)
	_rachas[quien] = minf(RACHA_MAX, racha + 0.07)
	var alcance := radio * racha
	if mundo.clima:
		alcance *= 1.0 - 0.3 * float(mundo.clima.valor("lluvia"))
	if SonidoVivo.bajo_techo(pos):
		alcance *= BAJO_TECHO
	var lugares := 3 if racha > 1.2 else 2  # con una ráfaga buscan más rato
	var oyeron := 0
	var espacio := mundo.get_world_3d().direct_space_state
	for e in Blancos.todos(mundo.get_tree()):
		var d: float = e.global_position.distance_to(pos)
		if d > alcance:
			continue
		if d > alcance * CON_PARED:  # en el borde, una pared en medio lo apaga
			var rayo := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 1.4, e.global_position + Vector3.UP * 1.4, 1)
			if not espacio.intersect_ray(rayo).is_empty():
				continue
		oyeron += 1
		var error := 0.4 + d * 0.09
		var donde := pos + Vector3(randf_range(-error, error), 0, randf_range(-error, error))
		if e.has_method("oir_tiro"):
			e.oir_tiro(donde, randf_range(0.12, 0.35) if d < CERCA else d / VELOCIDAD + randf_range(0.35, 1.1), lugares)
		else:
			e.oir_grunido(donde, d / VELOCIDAD + randf_range(0.1, 0.5))
	ultimo = {"radio": alcance, "oyeron": oyeron}
