extends CanvasLayer
## TRATAMIENTO VISUAL "CHERNÓBIL" (30/12/2026, elegido por Pablo entre tres con capturas).
## No agrega nada al mundo: retoca la oclusión de las esquinas, el brillo, la luz y la niebla, y pasa
## un acabado de color por encima del 3D (shaders/tratamiento.gdshaderinc), debajo del HUD.
## Interruptor: menú F2 → "Chernobyl look" (Ajustes.tratamiento_visual). Al apagarlo vuelve lo de antes.

## Lo que se cambia del entorno. ssao_enabled no se toca: de noche sigue apagado, que es un ahorro.
const ENTORNO := {
	"ssao_radius": 1.4, "ssao_intensity": 3.4, "ssao_power": 1.5, "ssao_light_affect": 0.12, "ssao_detail": 0.7,
	"glow_intensity": 0.55, "glow_hdr_threshold": 1.1,
	"glow_levels/2": 0.6, "glow_levels/3": 0.6, "glow_levels/4": 0.4, "glow_levels/5": 0.25,
}
## Por cuánto se multiplica lo que el mundo calcula en cada fotograma
const AMBIENTE := 0.98
const LUNA := 1.1
const NIEBLA := 1.25
const ACABADO := {
	"nitidez": 0.15, "claridad": 0.28, "halo": 0.1, "color_halo": Vector3(0.85, 0.95, 0.8),
	"contraste": 0.1, "exposicion": 1.08, "saturacion": 0.72, "viveza": 0.0, "plata": 0.15,
	"sombras": Vector3(-0.004, 0.02, 0.018), "luces": Vector3(1.0, 1.02, 0.88),
	"vineta": 0.42, "grano": 0.03, "aberracion": 1.5,
}

var mundo: Node
var _material := ShaderMaterial.new()
var _antes := {}  # lo que tenía el entorno, para devolverlo al apagar
var _bordes_antes := Viewport.SCREEN_SPACE_AA_DISABLED


func _ready() -> void:
	layer = -4  # encima del 3D y de la viñeta de aire.gd, debajo de la lluvia ácida y del HUD
	visible = false
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = _material
	add_child(rect)
	for u in ACABADO:
		_material.set_shader_parameter(u, ACABADO[u])


## Lo llama mundo_3d.gd en cada fotograma, cuando ya ha puesto toda la luz: por eso se puede multiplicar.
func aplicar() -> void:
	if visible != Ajustes.tratamiento_visual:
		if visible:
			_apagar()
		else:
			_encender()
	if not visible:
		return
	var e: Environment = mundo.entorno
	e.ambient_light_energy *= AMBIENTE
	e.fog_density *= NIEBLA
	mundo.luna.light_energy *= LUNA
	# El color lo pone el acabado: se quitan el contraste, la corrección y la viñeta de aire.gd
	e.adjustment_contrast = 1.0
	e.adjustment_saturation = 1.0
	if e.adjustment_color_correction:
		e.adjustment_color_correction = null
	if mundo.aire.vineta.visible:
		mundo.aire.vineta.visible = false


func _encender() -> void:
	visible = true
	for p in ENTORNO:
		_antes[p] = mundo.entorno.get(p)
		mundo.entorno.set(p, ENTORNO[p])
	_material.shader = load("res://shaders/tratamiento.gdshader" if Ajustes.calidad_alta else "res://shaders/tratamiento_ligero.gdshader")
	# Bordes suaves (SMAA): se nota porque el 3D se dibuja a menos líneas y se amplía
	_bordes_antes = get_viewport().screen_space_aa
	if Ajustes.calidad_alta:
		get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA


func _apagar() -> void:
	visible = false
	for p in _antes:
		mundo.entorno.set(p, _antes[p])
	get_viewport().screen_space_aa = _bordes_antes
	mundo.aire.reponer_imagen()
