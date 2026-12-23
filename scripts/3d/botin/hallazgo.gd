extends "res://scripts/3d/mueble_3d.gd"
## Un recipiente suelto del mundo: mochila, valija, cajón militar, paquetes, el bolsillo de un esqueleto...
## Es un "mueble" más: se registra con E y se guarda (y se comparte en compañía) si ya está vacío.
## Lo que lleva: Botin.ESCENAS. Dónde y con qué se pone: escenas_botin.gd.

const Piezas = preload("res://scripts/3d/botin/piezas_botin.gd")
const Brillo = preload("res://scripts/3d/botin/brillo.gd")

## tipo → nombre en la pantalla, modelo, tamaño del choque, qué lleva y cómo suena
const TIPOS := {
	"mochila": {"nombre": "backpack", "modelo": "mochila", "tam": Vector3(0.46, 0.6, 0.38), "lleva": "mochila", "suena": "mueble_blando_1"},
	"valija": {"nombre": "suitcase", "modelo": "valija", "tam": Vector3(0.68, 0.2, 0.46), "lleva": "valija", "suena": "mueble_tapa"},
	"atado": {"nombre": "bundle", "modelo": "atado", "tam": Vector3(0.6, 0.4, 0.6), "lleva": "valija", "suena": "mueble_blando_2"},
	"militar": {"nombre": "ammunition crate", "modelo": "cajon_militar", "tam": Vector3(0.94, 0.38, 0.44), "lleva": "militar", "suena": "mueble_tapa"},
	"ayuda": {"nombre": "state aid", "modelo": "cajon_ayuda", "tam": Vector3(0.82, 0.58, 0.62), "lleva": "ayuda", "suena": "mueble_tapa"},
	"carga": {"nombre": "lost cargo", "modelo": "cajon_ayuda", "tam": Vector3(0.82, 0.58, 0.62), "lleva": "carga", "suena": "mueble_tapa"},
	"medica": {"nombre": "medical box", "modelo": "cajon_medico", "tam": Vector3(0.54, 0.32, 0.36), "lleva": "medica", "suena": "mueble_tapa"},
	"paquete": {"nombre": "undelivered parcels", "modelo": "paquete", "tam": Vector3(0.75, 0.36, 0.5), "lleva": "paquete", "suena": "mueble_papel_1"},
	"sentado": {"nombre": "patient citizen", "modelo": "esqueleto_sentado", "tam": Vector3(0.5, 0.5, 0.5), "lleva": "esqueleto", "suena": "rodar_ropa"},
	"tirado": {"nombre": "late citizen", "modelo": "esqueleto_tirado", "tam": Vector3(0.5, 0.2, 1.2), "lleva": "esqueleto", "suena": "rodar_ropa"},
}

var cual := ""
var modulo: Node3D
var pieza: Node3D
var brillo: Node3D
var _clave := ""


## "ladeo": cómo quedó tirado el modelo (la mochila caída de costado).
static func poner(padre: Node3D, p_modulo: Node3D, p_cual: String, pos: Vector3, giro: float, ladeo := Vector3.ZERO) -> Node3D:
	var n = new()
	var d: Dictionary = TIPOS[p_cual]
	n.cual = p_cual
	n.modulo = p_modulo
	n._clave = "botin:%d,%d" % [roundi(pos.x * 10.0), roundi(pos.z * 10.0)]
	n.configurar("hallazgo", {"nombre": d["nombre"], "botin": Botin.ESCENAS[d["lleva"]] + Botin.Equipo.filas("ESCENAS/" + d["lleva"])}, pos, giro)
	n.set_meta("ladeo", ladeo)
	padre.add_child(n)
	return n


func clave() -> String:
	return _clave


func _ready() -> void:
	add_to_group("interactuables")
	add_to_group("muebles")
	var tam: Vector3 = TIPOS[cual]["tam"]
	if cual != "tirado":  # (al que está tirado se le pasa por encima)
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = tam
		f.shape = b
		f.position.y = tam.y / 2.0
		add_child(f)
	pieza = Piezas.modelo(TIPOS[cual]["modelo"])
	pieza.rotation = get_meta("ladeo", Vector3.ZERO)
	if absf(pieza.rotation.x) > 1.0:
		pieza.position.y = 0.13
	add_child(pieza)
	for mi: MeshInstance3D in pieza.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 95.0
	brillo = Brillo.poner(self, Vector3(0, tam.y + 0.16, 0))
	if modulo.ya_abierto(_clave):
		marcar_registrado()


func texto_accion() -> String:
	return "Search the " + String(datos["nombre"])


func usar(principal) -> void:
	principal.jugador.gesto_mano = 0.9
	modulo.apuntar_abierto(_clave)
	super.usar(principal)
	var s := AudioStreamPlayer3D.new()
	s.stream = load("res://assets/audio/sfx/%s.wav" % TIPOS[cual]["suena"])
	s.bus = &"Pasos"
	s.volume_db = -4.0
	s.pitch_scale = randf_range(0.93, 1.07)
	s.max_distance = 18.0
	add_child(s)
	s.finished.connect(s.queue_free)
	s.play()


## Queda abierto y revuelto: se nota de lejos que ahí ya no hay nada.
func _abrir() -> void:
	brillo.visible = false
	var tapa := pieza.find_child("tapa", true, false) as Node3D
	if tapa == null and cual in ["sentado", "tirado"]:
		return
	var a := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if tapa:
		a.tween_property(tapa, "rotation:x", -1.95, 0.5)
	else:
		a.tween_property(pieza, "scale", Vector3(1.05, 0.8, 1.05), 0.35)
		a.tween_property(pieza, "rotation:y", pieza.rotation.y + 0.25, 0.35)
