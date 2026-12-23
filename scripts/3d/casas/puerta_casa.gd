extends "res://scripts/3d/puerta_3d.gd"
## PUERTA DE UNA CASA NUEVA: funciona igual que las del barrio (se abre con E, se rompe a golpes),
## pero con hoja de Blender y puesta donde diga el edificio (también en los pisos de arriba).

const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")
const Malla = preload("res://scripts/3d/casas/malla_casa.gd")

var modelo_hoja := "puerta_madera"
var tinte := Color.WHITE
var edificio: Node3D
var _lista := false

static var _hojas := {}


func _ready() -> void:
	super()
	cambiada.connect(_sonar)
	_lista = true


## Solo la hoja de Blender: antes se armaba además la puerta de tablas del barrio (con sus mallas y
## materiales) para tirarla enseguida, y eran 10-25 ms por puerta (MS-14).
func _poner_hoja() -> void:
	var malla := _malla_hoja(modelo_hoja, tinte)
	if malla == null:
		super()
		return
	hoja = MeshInstance3D.new()
	hoja.mesh = malla
	hoja.position = Vector3(0.5, 0, 0)
	bisagra.add_child(hoja)


static func _malla_hoja(nombre: String, t: Color) -> Mesh:
	var k := nombre + t.to_html()
	if not _hojas.has(k):
		var p := Mat.pieza(nombre)
		if p == null:
			_hojas[k] = null
		else:
			var m := Malla.new()
			m.malla(p, Transform3D.IDENTITY, t)
			_hojas[k] = m.hacer()
	return _hojas[k]


func _sonar(_p) -> void:
	if not is_inside_tree() or edificio == null or edificio.callado:
		return
	SonidoVivo.emitir("casas/puerta_rota" if rota else ("casas/puerta_abre" if abierta else "casas/puerta_cierra"),
		global_position + Vector3(0, 1.2, 0), &"Suspenso", 0.0, randf_range(0.93, 1.07), 30.0)


func recibir_dano(cantidad: float) -> void:
	if not rota:
		SonidoVivo.emitir("casas/puerta_golpe", global_position + Vector3(0, 1.2, 0), &"Suspenso", 2.0, randf_range(0.9, 1.1), 45.0)
	super(cantidad)
