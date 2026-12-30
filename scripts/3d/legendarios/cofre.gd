extends Node3D
## EL COFRE ROJO. Se rompe el sello (hay que quedarse quieto), se abre y sale el legendario. Uno solo por partida,
## también online: lo reparte el anfitrión, igual que los muebles registrados.

const Fichas = preload("res://datos/legendarios.gd")
const Brillo = preload("res://scripts/3d/botin/brillo.gd")
const SEGUNDOS := 6.0

var sitio: Node3D
var mundo: Node3D
var registrado := false
var _tapa: Node3D
var _brillo: Node3D


func configurar(el_sitio: Node3D) -> void:
	sitio = el_sitio
	mundo = sitio.mundo
	var m: Node3D = load("res://assets/legendarios/cofre.glb").instantiate()
	add_child(m)
	_tapa = m.find_child("tapa", true, false)
	var cuerpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(1.3, 0.65, 0.7)
	forma.position.y = 0.33
	cuerpo.add_child(forma)
	add_child(cuerpo)


func _ready() -> void:
	add_to_group("muebles")
	if sitio.modulo.abierto(sitio.numero):
		registrado = true
		_tapa.rotation.x = -1.95
		return
	add_to_group("interactuables")
	_brillo = Brillo.poner(self, Vector3(0, 0.95, 0.2))


func clave() -> String:
	return sitio.modulo.clave_cofre(sitio.numero)


func distancia_uso(p: Vector3) -> float:
	var v := p - global_position
	return INF if registrado or absf(v.y) > 1.6 or Vector2(v.x, v.z).length() > 2.0 else 0.2


func texto_accion() -> String:
	return "Break the Party's seal"


func usar(_m: Node3D) -> void:
	mundo.empezar_tarea(self, "Breaking the seal", SEGUNDOS, _romper)


func _romper() -> void:
	if registrado:
		return
	marcar_registrado()
	Red.extra.hogar.registrar(clave(), _dar)


## Otro lo abrió (o yo): queda abierto y vacío.
func marcar_registrado() -> void:
	if registrado:
		return
	registrado = true
	remove_from_group("interactuables")
	if is_instance_valid(_brillo):
		_brillo.queue_free()
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_tapa, "rotation:x", -1.95, 0.5)
	mundo.efectos.sonar("mueble_chapa_abre", global_position, 1.0, 0.7)


func _dar() -> void:
	mundo.modulo("botin").apuntar_abierto(clave())
	var que: String = sitio.clave
	var f: Dictionary = Fichas.FICHAS[que]
	mundo.efectos.sonar("sirena", global_position + Vector3.UP, 0.7, 1.3)
	mundo.efectos.chispas(global_position + Vector3.UP * 0.7, Vector3.UP, 1.0)
	if is_instance_valid(mundo.camara_arriba):
		mundo.camara_arriba.sacudir(0.5)
	mundo.hud.rotulo(f["titulo"], f["lema"], 6.0)
	if mundo.recoger(que, 1) == 0:
		mundo.soltar_en_suelo(que, 1)
	var m: Node3D = sitio.modulo
	mundo.get_tree().create_timer(7.0, false).timeout.connect(func() -> void:
		if is_instance_valid(m):
			m.mundo.mostrar_mensaje("A note in the lid: " + m.pista(m.mundo.jugador.global_position), 8.0))
