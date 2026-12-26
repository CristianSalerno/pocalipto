## Los grupos rivales en compañía (P3-59). El anfitrión mueve a los rivales (viajan con los infectados: scripts/red.gd),
## decide si un grupo se enfada, cuándo asalta la base y cuántos le quedan. Los campamentos se construyen igual en
## todos los ordenadores; aquí va lo que cambia: avisos, enfado, bajas, derrota y golpes.
extends Node


func limpiar() -> void:
	pass


func _hay() -> bool:
	return Red.extra.en_marcha()


func _territorio(id: String) -> Node3D:
	for t in get_tree().get_nodes_in_group("territorios"):
		if t.id == id:
			return t
	return null


func estado() -> Dictionary:
	var d := {}
	for t in get_tree().get_nodes_in_group("territorios"):
		d[t.id] = [t.datos_guardar(), t.hostil]
	return d


func aplicar(d: Dictionary) -> void:
	for id in d:
		var t := _territorio(id)
		if t:
			t.cargar(d[id][0])
			t.hostil = d[id][1]


## (anfitrión) Lo que va en la lista de infectados cuando es un rival: de qué grupo es y si viene a asaltar.
func ficha(r: Node3D) -> Array:
	return [r.territorio.id if is_instance_valid(r.territorio) else "", r.asaltante]


## (invitado) El muñeco de un rival del anfitrión, sin meterlo todavía en el mundo.
func muneco(d: Array) -> CharacterBody3D:
	var t := _territorio(d[0])
	if t == null:
		return null
	var r := CharacterBody3D.new()
	r.set_script(load("res://scripts/3d/rival_3d.gd"))
	r.territorio = t
	r.datos_grupo = t.datos
	r.asaltante = d[1]
	return r


## (anfitrión) Le ha pasado algo a un grupo: "aviso", "hostil", "calma", "quedan", "derrota" o "asalto".
func paso(t: Node3D, que: String, dato: Array = []) -> void:
	if Red.es_anfitrion() and _hay():
		_paso.rpc(t.id, que, dato)


@rpc("authority", "reliable")
func _paso(id: String, que: String, dato: Array) -> void:
	if Red._para_luego(_paso.bind(id, que, dato)) or not _hay():
		return
	var t := _territorio(id)
	if t:
		t.paso_de_red(que, dato)


## (anfitrión) Un rival da un golpe: los demás ven el bate.
func golpe(red_id: int) -> void:
	if Red.es_anfitrion() and _hay():
		_golpe.rpc(red_id)


@rpc("authority", "unreliable")
func _golpe(red_id: int) -> void:
	var r = Red.zombis.get(red_id)
	if is_instance_valid(r) and r.is_in_group("rivales"):
		r._animar_golpe()
