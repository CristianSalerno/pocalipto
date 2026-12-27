extends CanvasLayer
## LA MIRA EN EL AIRE: una cruz fina en el punto donde de verdad va a pegar el tiro. El hueco es la dispersión real
## pasada de grados a píxeles, así que todos los tiros caen dentro; se abre al andar, correr, saltar y con cada tiro.
## La escopeta lleva cuatro arcos: el círculo donde entran los perdigones.
## Si hay una pared entre la punta del cañón y el punto, la cruz se va a ESA pared, con una marca roja.
## En primera persona se esconde al apuntar con las miras. Interruptor "marca_mira". La crea disparos.gd.

const CLARO := Color(0.97, 0.95, 0.9)
const ROJO := Color(0.95, 0.27, 0.16)
const TINTA := Color(0.05, 0.04, 0.03)

var mundo: Node3D
var centro := Vector2.ZERO   # dónde está ahora, en píxeles
var _dibujo: Control
var _se_ve := 0.0
var _tapa := 0.0             # 0 → 1 con una pared delante del cañón
var _nueva := true


func _init() -> void:
	layer = 3
	_dibujo = Control.new()
	_dibujo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dibujo.draw.connect(_dibujar)
	add_child(_dibujo)
	visible = false


## ¿Hay un arma de fuego lista y nada tapando la pantalla?
func toca() -> bool:
	return Fisica.on("marca_mira") and mundo.lleva_pistola and _coche_deja() and mundo.bici_actual == null \
			and not mundo.supervivencia.esta_muerto and not mundo.ventana_inventario.abierta \
			and not mundo.construccion.activo and not mundo.movil.abierto \
			and get_tree().get_nodes_in_group("dialogo_abierto").is_empty()


## En un vehículo, solo con el arma de fuego levantada.
func _coche_deja() -> bool:
	return mundo.coche_actual == null or (mundo.tira_desde_el_coche() and mundo.arsenal.descanso < 0.6 \
			and (mundo.arsenal.en_mano == "" or mundo.arsenal.de_fuego()))


## El hueco de la cruz, en píxeles: hasta dónde se puede apartar un tiro del centro.
func radio() -> float:
	var cam := get_viewport().get_camera_3d()
	if cam == null or mundo.disparos.mira.is_empty():
		return 0.0
	var abre := tan(deg_to_rad(mundo.disparos.apertura()))
	if mundo.primera_persona:
		return abre / tan(deg_to_rad(cam.fov) * 0.5) * _dibujo.size.y * 0.5
	var p: Vector3 = mundo.disparos.mira["punto"]
	return cam.unproject_position(p).distance_to(cam.unproject_position(p + cam.global_basis.x * abre * float(mundo.disparos.mira["lejos"])))


func _process(delta: float) -> void:
	var m: Dictionary = mundo.disparos.mira
	var cam := get_viewport().get_camera_3d()
	if m.is_empty() or cam == null or cam.is_position_behind(m["punto"]):
		visible = false
		_nueva = true
		return
	var fp: bool = mundo.primera_persona
	var tapado: bool = m["tapado"]
	var al_tope: bool = mundo.coche_actual != null and mundo.arsenal.arma_al_tope   # la cruz va donde apunta el arma, no al centro
	var ojo_en_la_mira: float = mundo.arsenal.manejo.mira if fp and mundo.arsenal else 0.0
	var quiere := 1.0 - smoothstep(0.25, 0.8, ojo_en_la_mira)
	if mundo.disparos.arma.recargando > 0.0:
		quiere *= 0.35
	_se_ve = move_toward(_se_ve, quiere, delta * 9.0)
	_tapa = move_toward(_tapa, 1.0 if tapado else 0.0, delta * 10.0)
	var va := _dibujo.size * 0.5 if fp and not tapado and not al_tope else cam.unproject_position(m["punto"])
	if not fp:  # sin nadie delante el punto puede quedar fuera de la pantalla: se queda en el borde
		va = va.clamp(Vector2.ONE * 40.0, _dibujo.size - Vector2.ONE * 40.0)
	centro = va if _nueva else centro.lerp(va, 1.0 - exp(-28.0 * delta))
	if centro.distance_to(va) < 0.5:
		centro = va
	_nueva = false
	visible = _se_ve > 0.01 or _tapa > 0.01
	if visible:
		_dibujo.queue_redraw()


func _dibujar() -> void:
	var u := _dibujo.size.y / 1080.0 * (1.0 if mundo.primera_persona else 1.4)  # desde arriba todo es más chico: trazo más gordo
	var r := maxf(radio(), 3.0 * u)
	var color := Color(CLARO, 0.92 * _se_ve * lerpf(1.0, 0.45, _tapa))
	var sombra := Color(TINTA, 0.5 * _se_ve)
	if mundo.disparos.abanico() > 0.0:
		for paso in [[sombra, 4.2 * u], [color, 2.0 * u]]:
			for i in 4:
				_dibujo.draw_arc(centro, r + 1.5 * u, i * PI / 2 + 0.42, (i + 1) * PI / 2 - 0.42, 14, paso[0], paso[1], true)
	else:
		for paso in [[sombra, 4.2 * u, 1.1 * u], [color, 2.0 * u, 0.0]]:
			for v in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				_dibujo.draw_line(centro + v * (r - paso[2]), centro + v * (r + 11.0 * u + paso[2]), paso[0], paso[1], true)
	_dibujo.draw_circle(centro, 2.4 * u, sombra, true, -1.0, true)
	_dibujo.draw_circle(centro, 1.4 * u, color, true, -1.0, true)
	if _tapa > 0.01:  # el cañón pega acá, no donde mirás
		for paso in [[Color(TINTA, 0.6 * _tapa), 5.0 * u], [Color(ROJO, _tapa), 2.6 * u]]:
			for v in [Vector2(1, 1), Vector2(-1, 1)]:
				_dibujo.draw_line(centro - v * 5.5 * u, centro + v * 5.5 * u, paso[0], paso[1], true)
