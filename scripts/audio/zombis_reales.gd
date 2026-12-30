extends RefCounted
## ZOMBIS REALES (26/12). Regla: nada que se pueda confundir con un infectado suena si no hay uno vivo de verdad
## cerca, y lo que suena sale de donde está. Interruptor de F2: "zombis_reales".
##   cerca = 15 m si está quieto o deambula, 25 m si persigue o ataca; con una pared, otro piso o el suelo de por
##   medio, mucho menos (CON_PARED).
## Todo sonido suelto pasa por SonidoVivo.emitir(), y ahí se pregunta deja(): así no se escapa ninguno nuevo.

const QUIETO := 15.0
const CAZANDO := 25.0
const CON_PARED := 0.4
const CAZAN := ["perseguir", "atacar", "romper", "horda", "trepado", "abrazo", "pierna", "ladron"]

# No suenan nunca: se midieron y tienen el tono y la forma de una garganta (o son un gemido, directamente)
const FANTASMAS := ["entorno/lamento", "entorno/metal_lejos", "entorno/persiana", "pajaros/perro", "cuerpo/jadeo",
		"cuerpo/alivio", "invierno/aliento"]
# Animales sanos con voz ronca (o que resoplan y chillan como alguien): solo de cerca y a la vista, nunca como un
# gruñido que llega de lejos o de atrás de una pared (metros)
const RONCOS := {"animales/ciervo_voz": 12.0, "animales/vaca_voz": 15.0, "animales/lobo_grunido": 12.0,
		"animales/jabali_voz": 10.0, "animales/jabali_chillido": 10.0, "animales/cerdo_voz": 10.0,
		"animales/cerdo_chillido": 10.0, "animales/oso_grunido": 18.0, "animales/oso_rugido": 25.0,
		"animales/perro_grunido": 12.0, "animales/perro_olfateo": 6.0}
# Variantes sueltas que suenan a gemido; las demás del mismo grupo están bien
const VARIANTES_MALAS := {"pajaros/lechuza": [3, 4, 5], "suspenso/puerta": [1, 3], "suspenso/radio": [3]}


static func vivo(z: Node) -> bool:
	return is_instance_valid(z) and z.is_inside_tree() and not z.is_queued_for_deletion() and not z.get("muriendo") \
			and (z.get("salud") == null or z.get("salud") > 0.0)


## ¿Hay una pared, otro piso o la tierra entre los oídos y ese punto?
static func tapado(p: Vector3) -> bool:
	return otro_piso(p) or _pared(p)


static func otro_piso(p: Vector3) -> bool:
	var yo: Vector3 = SonidoVivo.mundo.jugador.global_position
	return (p.y < -1.0) != (yo.y < -1.0) or absf(p.y - yo.y) > 2.2


static func _pared(p: Vector3) -> bool:
	var mundo: Node3D = SonidoVivo.mundo
	var rayo := PhysicsRayQueryParameters3D.create(SonidoVivo.cabeza(), p + Vector3(0, 1.5, 0), 1, [mundo.jugador.get_rid()])
	for i in 4:  # (un cuerpo no es una pared: ni el del propio infectado ni los que haya en medio)
		var golpe := mundo.get_world_3d().direct_space_state.intersect_ray(rayo)
		if golpe.is_empty():
			return false
		if not golpe["collider"] is CharacterBody3D:
			return true
		rayo.exclude = rayo.exclude + [golpe["rid"]]
	return false


## Hasta cuántos metros se oye este infectado ahora mismo.
static func alcance(z: Node3D) -> float:
	var a := CAZANDO if z.get("estado") in CAZAN else QUIETO
	if z.global_position.distance_to(SonidoVivo.cabeza()) > a:
		return a  # (ya no se oye: no hace falta mirar si hay pared)
	return a * CON_PARED if tapado(z.global_position) else a


static func se_oye(z: Node3D) -> bool:
	return vivo(z) and z.global_position.distance_to(SonidoVivo.cabeza()) <= alcance(z)


## Los infectados vivos que se pueden oír.
static func cercanos() -> Array:
	return SonidoVivo.get_tree().get_nodes_in_group("enemigos").filter(se_oye)


## ¿Puede sonar esto en ese punto?
static func deja(nombre: String, punto: Vector3) -> bool:
	if nombre in FANTASMAS:
		return false
	var d := punto.distance_to(SonidoVivo.cabeza())
	if RONCOS.has(nombre):
		return d <= RONCOS[nombre] and not tapado(punto - Vector3(0, 0.8, 0))
	if nombre.begins_with("animales/infectado_"):
		var a := CAZANDO if nombre.ends_with("ataque") else QUIETO
		return d <= a * CON_PARED or (d <= a and not tapado(punto - Vector3(0, 0.8, 0)))
	if nombre.begins_with("zombi/") or nombre == "entorno/susto":
		return cercanos().any(func(z): return z.global_position.distance_to(punto) < 4.0)
	return true


## Saca de una lista de variantes las que suenan a gemido.
static func buenas(nombre: String, lista: Array) -> Array:
	var malas: Array = VARIANTES_MALAS.get(nombre, [])
	if malas.is_empty():
		return lista
	return lista.filter(func(s): return not int(s.resource_path.get_basename().get_slice("_", s.resource_path.get_basename().get_slice_count("_") - 1)) in malas)
