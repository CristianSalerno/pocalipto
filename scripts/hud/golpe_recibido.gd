extends CanvasLayer
## LO QUE SE SIENTE AL PEGAR Y AL RECIBIR (30/12). Dos cosas:
## - Un arco rojo alrededor del centro que señala de dónde vino cada golpe (más grueso cuanto más dolió).
## - El cabezazo de la cámara en primera persona: "camara" es (arriba, costado, ladeo) y vuelve sola, como un resorte.
## Interruptor "golpes_vista". La crea scripts/3d/mundo_3d.gd.

const ROJO := Color(0.86, 0.1, 0.06)
const TINTA := Color(0.05, 0.03, 0.03)
const DURA := 1.1
const TOPE := 4   # cuántos arcos a la vez

var mundo: Node3D
var camara := Vector3.ZERO
var golpes := []          # [{"desde", "fuerza", "t"}]
var _vel := Vector3.ZERO
var _dibujo: Control


func _init() -> void:
	layer = 3
	_dibujo = Control.new()
	_dibujo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dibujo.draw.connect(_dibujar)
	add_child(_dibujo)


## Un empujón a la cámara. Sirve igual para el golpe que das y para el que te dan.
func patear(cuanto: Vector3) -> void:
	if Fisica.on("golpes_vista"):
		_vel += cuanto * 26.0


## Te dieron: "fuerza" va de 0 a 1.
func recibir(desde: Vector3, fuerza: float) -> void:
	if not Fisica.on("golpes_vista"):
		return
	golpes.push_front({"desde": desde, "fuerza": clampf(fuerza, 0.2, 1.0), "t": DURA})
	if golpes.size() > TOPE:
		golpes.resize(TOPE)
	# la cabeza se va para el lado contrario al golpe
	var a := _angulo(desde)
	patear(Vector3(0.05 * cos(a), 0.06 * sin(a), 0.09 * sin(a)) * lerpf(0.5, 1.3, fuerza))


## De qué lado de la pantalla viene: 0 adelante, positivo a la derecha. Vale para las dos vistas.
func _angulo(desde: Vector3) -> float:
	var cam: Camera3D = mundo.camara
	var b := cam.global_transform.basis
	var delante := -b.z + b.y
	var hacia: Vector3 = desde - mundo.jugador.global_position
	return atan2(hacia.dot(Vector3(b.x.x, 0, b.x.z).normalized()), hacia.dot(Vector3(delante.x, 0, delante.z).normalized()))


func _process(delta: float) -> void:
	var d := minf(delta, 0.033)
	_vel += (-camara * 260.0 - _vel * 22.0) * d
	camara += _vel * d
	camara = camara.clampf(-0.2, 0.2)
	if golpes.is_empty():
		return
	for g in golpes:
		g["t"] -= delta
	golpes = golpes.filter(func(g): return g["t"] > 0.0)
	_dibujo.queue_redraw()


func _dibujar() -> void:
	if golpes.is_empty() or mundo == null or mundo.jugador == null:
		return
	var u := _dibujo.size.y / 1080.0
	var centro := _dibujo.size * 0.5
	for g in golpes:
		var vida: float = g["t"] / DURA
		var alfa := smoothstep(0.0, 0.55, vida)
		var fuerza: float = g["fuerza"]
		var a := _angulo(g["desde"]) - PI / 2.0
		var radio := (215.0 + 45.0 * smoothstep(0.85, 1.0, vida)) * u
		var abre := lerpf(0.22, 0.42, fuerza)
		var grueso := lerpf(9.0, 24.0, fuerza) * u
		# una medialuna: gruesa en el medio, en punta a los costados
		_media_luna(centro, radio, a, abre * 1.08, grueso * 1.45, Color(TINTA, 0.55 * alfa))
		_media_luna(centro, radio, a, abre, grueso, Color(ROJO, 0.9 * alfa))


func _media_luna(centro: Vector2, radio: float, a: float, abre: float, grueso: float, color: Color) -> void:
	var fuera := PackedVector2Array()
	var dentro := PackedVector2Array()
	for i in 17:
		var x := i / 8.0 - 1.0
		var medio := maxf(0.02, 1.0 - x * x) * grueso * 0.5
		var dir := Vector2.from_angle(a + x * abre)
		fuera.append(centro + dir * (radio + medio))
		dentro.append(centro + dir * (radio - medio))
	dentro.reverse()
	fuera.append_array(dentro)
	_dibujo.draw_colored_polygon(fuera, color)
