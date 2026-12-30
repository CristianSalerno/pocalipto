extends Node3D
## LA TUMBA de tu perro: montículo con estrella o cruz (Y cambia una por otra) y su nombre.
## E: guardar un momento de silencio.

const DICHOS := ["Here lies %s. Never missed a shift.", "%s gave everything and asked for scraps.",
	"No state funeral. Just you. %s would have liked that.", "%s is excused from work, permanently."]

var mundo: Node3D
var nombre := ""
var cruz := false
var dia := 1
var _dibujo: Node3D


func preparar(p_mundo: Node3D, d: Dictionary) -> void:
	mundo = p_mundo
	nombre = d.get("nombre", "")
	cruz = d.get("cruz", false)
	dia = d.get("dia", 1)
	add_to_group("interactuables")
	add_to_group("tumbas_mascota")
	_poner()


func datos_guardados() -> Dictionary:
	return {"nombre": nombre, "cruz": cruz, "dia": dia, "x": global_position.x, "z": global_position.z, "giro": rotation.y}


func cambiar() -> void:
	cruz = not cruz
	_poner()
	SonidoVivo.paso(global_position, 0.8, 0.6)


func _poner() -> void:
	if _dibujo:
		_dibujo.queue_free()
	_dibujo = load("res://assets/animales/objetos/%s.glb" % ("tumba_cruz" if cruz else "tumba_estrella")).instantiate()
	add_child(_dibujo)
	var marca: Node3D = _dibujo.find_child("nombre*", true, false)
	var l := Label3D.new()
	l.font = load("res://assets/fuentes/Pocalipto-Cartilla.ttf")
	l.text = "%s\nday %d" % [(nombre if nombre != "" else "A DOG").to_upper(), dia]
	l.font_size = 48
	l.pixel_size = minf(0.0011, 0.34 / maxf(1.0, l.text.length() * 24.0) * 1.5)
	l.outline_size = 0
	l.modulate = Color("2c1a10")
	l.double_sided = false
	l.shaded = true
	(marca if marca else _dibujo).add_child(l)
	l.position.z += 0.004


func texto_accion() -> String:
	return "A minute of silence for %s" % (nombre if nombre != "" else "the dog")


func usar(_m: Node) -> void:
	mundo.jugador.mirando = atan2(-(global_position - mundo.jugador.global_position).x, -(global_position - mundo.jugador.global_position).z)
	mundo.jugador.gesto_abajo = true
	mundo.jugador.gesto_mano = 3.0
	mundo.mostrar_mensaje(DICHOS.pick_random() % (nombre if nombre != "" else "This one"), 4.0, "voz")
