extends CanvasLayer
## LA MARCA AL ACERTAR un tiro: cuatro rayitas en la mira que se abren y se van.
## Blanca al cuerpo, amarilla y más larga con un punto a la cabeza, roja al matar (y con un aro si fue de un
## tiro a la cabeza). En primera persona va en el centro; en la vista de arriba, sobre el infectado.
## Interruptor "marca_mira". La crea scripts/3d/armas/disparos.gd.

const BLANCO := Color(0.97, 0.95, 0.9)
const AMARILLO := Color(1.0, 0.8, 0.28)
const ROJO := Color(0.93, 0.16, 0.1)
const TINTA := Color(0.05, 0.04, 0.03)

var mundo: Node3D
var ultima := {}          # para probar: {"zona", "mata"}
var _dibujo: Control
var _t := 0.0
var _dura := 0.3
var _cabeza := false
var _mata := false
var _punto := Vector3.ZERO


func _init() -> void:
	layer = 3
	_dibujo = Control.new()
	_dibujo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dibujo.draw.connect(_dibujar)
	add_child(_dibujo)
	visible = false


func dar(zona: String, mata: bool, punto: Vector3) -> void:
	if not Fisica.on("marca_mira"):
		return
	ultima = {"zona": zona, "mata": mata}
	_cabeza = zona == "cabeza"
	_mata = mata
	_punto = punto
	_dura = 0.5 if mata else (0.36 if _cabeza else 0.26)
	_t = _dura
	visible = true


func _process(delta: float) -> void:
	if not visible:
		return
	_t -= delta
	if _t <= 0.0 or mundo.supervivencia.esta_muerto:
		visible = false
		return
	_dibujo.queue_redraw()


func _dibujar() -> void:
	var c := _dibujo.size * 0.5
	if not mundo.primera_persona:
		var cam := _dibujo.get_viewport().get_camera_3d()
		if cam == null or cam.is_position_behind(_punto):
			return
		c = cam.unproject_position(_punto)
	var k := 1.0 - _t / _dura
	var u := _dibujo.size.y / 1080.0
	var a := 1.0 - smoothstep(0.55, 1.0, k)
	var color := ROJO if _mata else (AMARILLO if _cabeza else BLANCO)
	color.a = a
	var sombra := Color(TINTA, a * 0.55)
	var abre := (1.0 - pow(1.0 - minf(k * 3.0, 1.0), 3.0)) * 7.0
	var hueco := (9.0 + abre) * u
	var largo := (17.0 if _mata else (15.0 if _cabeza else 10.0)) * u
	var grueso := (3.4 if _mata else 2.6) * u
	for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var v: Vector2 = d.normalized()
		_dibujo.draw_line(c + v * (hueco - 1.5 * u), c + v * (hueco + largo + 1.5 * u), sombra, grueso + 3.0 * u, true)
	for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var v: Vector2 = d.normalized()
		_dibujo.draw_line(c + v * hueco, c + v * (hueco + largo), color, grueso, true)
	if _cabeza:
		_dibujo.draw_circle(c, 4.2 * u, sombra, true, -1.0, true)
		_dibujo.draw_circle(c, 2.8 * u, color, true, -1.0, true)
		if _mata:
			var radio := (hueco + largo * 0.55)
			_dibujo.draw_arc(c, radio, 0, TAU, 48, sombra, grueso + 2.0 * u, true)
			_dibujo.draw_arc(c, radio, 0, TAU, 48, color, grueso * 0.8, true)
