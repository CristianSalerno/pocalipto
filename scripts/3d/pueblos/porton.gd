extends Node3D
## PORTÓN de dos hojas de un garage. E lo abre y lo cierra; cerrado corta el paso de verdad.
## Un vehículo que viene fuerte se lo lleva puesto (queda abierto y torcido para siempre).

const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")
const ABIERTO := 1.86  # radianes: un poco más que en ángulo recto, para que no estorbe
const VELOCIDAD := 3.2
const FUERZA_ROMPER := 5.0  # m/s

var garage: Node3D
var ancho := 3.0
var alto := 2.3
var abierto := false
var roto := false
var hojas: Array[Node3D] = []
var forma: CollisionShape3D
var _quieto := true


func configurar(p_garage: Node3D, medidas: Array, hoja: Array) -> void:
	garage = p_garage
	ancho = medidas[0]
	alto = medidas[1]
	var malla := Mat.pieza(hoja[0])
	for lado in [-1.0, 1.0]:
		var b := Node3D.new()
		b.position = Vector3(lado * ancho / 2.0, 0.03, 0.02)
		add_child(b)
		var m := MeshInstance3D.new()
		m.mesh = malla
		m.scale = Vector3(ancho / 2.0 - 0.015, (alto - 0.05) / float(hoja[1]), 1)
		if lado > 0:
			m.rotation.y = PI
		m.visibility_range_end = 190.0
		b.add_child(m)
		hojas.append(b)
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = 1
	cuerpo.collision_mask = 0
	forma = CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(ancho, alto, 0.16)
	forma.shape = caja
	forma.position.y = alto / 2.0
	cuerpo.add_child(forma)
	add_child(cuerpo)


func _ready() -> void:
	add_to_group("interactuables")


func distancia_uso(p: Vector3) -> float:
	var l := to_local(p)
	return Vector2(maxf(absf(l.x) - ancho / 2.0, 0.0), l.z).length()


func texto_accion() -> String:
	if roto:
		return ""
	return "close the garage" if abierto else "open the garage"


func pistas_accion() -> Array:
	return [] if roto else [{"accion": "interactuar", "texto": "Close garage" if abierto else "Open garage"}]


func usar(principal) -> void:
	if roto:
		return
	if abierto and _estorba(principal):
		principal.mostrar_mensaje("Something is in the way of the garage door.")
		return
	poner(not abierto)
	garage.modulo.porton_cambiado(garage.clave, 1 if abierto else 0)


## ¿Hay alguien o algo en el hueco? (así no se cierra encima de un auto)
func _estorba(principal) -> bool:
	var cosas := [principal.jugador]
	cosas.append_array(get_tree().get_nodes_in_group("vehiculos"))
	cosas.append_array(get_tree().get_nodes_in_group("enemigos"))
	for c in cosas:
		if not is_instance_valid(c) or c.global_position.distance_to(global_position) > 8.0:
			continue
		var l := to_local(c.global_position)
		var margen := 0.45
		if c.get("medio_largo") != null:
			var d: Vector3 = global_transform.basis.inverse() * c.global_transform.basis.z
			margen = absf(d.z) * float(c.medio_largo) + absf(d.x) * float(c.medio_ancho) + 0.1
		if absf(l.z) < margen and absf(l.x) < ancho / 2.0 + 0.4:
			return true
	return false


func poner(si: bool, de_golpe := false, con_sonido := true) -> void:
	if abierto == si and not de_golpe:
		return
	abierto = si
	forma.set_deferred("disabled", si)
	_quieto = false
	if de_golpe:
		_quieto = true
		for i in 2:
			hojas[i].rotation.y = _meta(i)
	elif con_sonido:
		SonidoVivo.emitir("pueblos/porton_abre" if si else "pueblos/porton_cierra", global_position + Vector3.UP, &"Suspenso", 0.0, 1.0, 32.0)


func _meta(i: int) -> float:
	if not abierto:
		return 0.0
	var a := ABIERTO * (0.82 if roto and i == 0 else 1.0)
	return -a if i == 0 else a


func romper(con_sonido := true) -> void:
	if roto:
		return
	roto = true
	poner(true, false, false)
	if not abierto:
		return
	hojas[0].rotation.z = 0.09
	hojas[1].rotation.x = -0.06
	remove_from_group("interactuables")
	if con_sonido:
		SonidoVivo.emitir("pueblos/porton_golpe", global_position + Vector3.UP, &"Suspenso", 3.0, 1.0, 60.0)


func _process(delta: float) -> void:
	if _quieto:
		return
	var fin := true
	for i in 2:
		var m := _meta(i)
		hojas[i].rotation.y = lerpf(hojas[i].rotation.y, m, 1.0 - exp(-VELOCIDAD * (3.0 if roto else 1.0) * delta))
		if absf(hojas[i].rotation.y - m) > 0.004:
			fin = false
	_quieto = fin


## Lo llama el módulo con el vehículo que se conduce cuando está cerca.
func mirar_embestida(v: Node3D) -> void:
	if abierto:
		return
	var vel: Vector3 = v.get("velocity") if v.get("velocity") != null else Vector3.ZERO
	var l := to_local(v.global_position)
	var n: Vector3 = global_transform.basis.inverse() * vel
	if absf(l.x) < ancho / 2.0 and absf(l.z) < float(v.medio_largo) + 0.7 and absf(n.z) > FUERZA_ROMPER and signf(n.z) != signf(l.z):
		romper()
		garage.modulo.porton_cambiado(garage.clave, 2)
