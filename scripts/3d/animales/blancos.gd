extends RefCounted
## BLANCOS: todo lo que puede recibir balas, golpes o ruido. Los infectados son una cápsula de pie; un
## animal es una cápsula acostada a lo largo del lomo. Lo usan disparos.gd, jugador_3d.gd y energia_mundo.gd.
## Tus mascotas no están: ni tus balas ni tus puños les hacen nada.


static func todos(arbol: SceneTree) -> Array:
	var lista: Array = arbol.get_nodes_in_group("enemigos")
	lista.append_array(arbol.get_nodes_in_group("animales"))
	return lista


## Lo que puede parar una bala: además, la gente viva (también tus aliados). La puntería no se va sola a ellos,
## y a golpes no les haces nada.
static func con_gente(arbol: SceneTree) -> Array:
	var lista := todos(arbol)
	for s in arbol.get_nodes_in_group("supervivientes"):
		if not s.muerto and s.has_method("recibir_golpe"):
			lista.append(s)
	return lista


static func es_animal(e: Node) -> bool:
	return e.is_in_group("animales")


## Adónde apuntarle (al pecho). null si es un infectado (disparos.gd ya sabe).
static func pecho(e: Node3D) -> Vector3:
	return e.global_position + Vector3(0, float(e.medidas_cuerpo().y), 0)


## [cola, cabeza, radio] de la cápsula del cuerpo.
static func capsula(e: Node3D) -> Array:
	var m: Vector3 = e.medidas_cuerpo()  # x radio, y altura del centro, z medio largo
	var centro: Vector3 = e.global_position + e.global_basis.y.normalized() * m.y
	var delante: Vector3 = -e.global_basis.z.normalized()
	return [centro - delante * m.z * 0.8, centro + delante * m.z, m.x]


## "cabeza", "piernas" o "cuerpo", según dónde entró la bala.
static func zona(e: Node3D, punto: Vector3) -> String:
	var m: Vector3 = e.medidas_cuerpo()
	var p: Vector3 = e.to_local(punto)
	if p.z < -m.z * 0.62:
		return "cabeza"
	return "piernas" if p.y < m.y - m.x * 0.8 else "cuerpo"
