extends "res://scripts/3d/ventana_3d.gd"
## VENTANA DE UNA CASA NUEVA: se comporta como las del barrio (se rompe, la saltan, te ven por ella),
## con marco de Blender y del tamaño que diga el edificio. Su eje +Z mira a la calle.

const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")
const Malla = preload("res://scripts/3d/casas/malla_casa.gd")

var modelo_marco := "ventana_simple"
var tinte := Color.WHITE
var ancho := 1.0
var bajo := 0.95
var alto := 2.3
var piso := 0
var muro := "tabla"
var tinte_muro := Color.WHITE
var edificio: Node3D

static var _marcos := {}
static var _cajas := {}
static var _cristales := {}


func _ready() -> void:
	add_to_group("ventanas")
	dibujo = Node3D.new()
	add_child(dibujo)
	var hueco := alto - bajo
	marco = MeshInstance3D.new()
	(marco as MeshInstance3D).mesh = _malla_marco()
	dibujo.add_child(marco)
	cristal = MeshInstance3D.new()
	var kc := Vector2(ancho, hueco)
	if not _cristales.has(kc):
		var c := BoxMesh.new()
		c.size = Vector3(ancho - 0.08, hueco - 0.06, 0.014)
		c.material = Mat.vidrio()
		_cristales[kc] = c
	cristal.mesh = _cristales[kc]
	cristal.position = Vector3(0, bajo + hueco / 2, 0)
	cristal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dibujo.add_child(cristal)

	cuerpo_bajo = StaticBody3D.new()
	if bajo < 1.2:  # (las altas ya llevan pared debajo)
		cuerpo_bajo.add_child(_choque(Vector3(ancho, bajo, GROSOR), bajo / 2))
	add_child(cuerpo_bajo)
	cuerpo_cristal = StaticBody3D.new()
	cuerpo_cristal.collision_layer = CAPA_CRISTAL
	cuerpo_cristal.collision_mask = 0
	cuerpo_cristal.add_child(_choque(Vector3(ancho, hueco, 0.1), bajo + hueco / 2))
	add_child(cuerpo_cristal)
	barra = Node3D.new()
	barra.set_script(load("res://scripts/3d/barra_vida_3d.gd"))
	add_child(barra)


func _choque(tam: Vector3, y: float) -> CollisionShape3D:
	if not _cajas.has(tam):
		var c := BoxShape3D.new()
		c.size = tam
		_cajas[tam] = c
	var f := CollisionShape3D.new()
	f.shape = _cajas[tam]
	f.position.y = y
	return f


func _malla_marco() -> Mesh:
	var hueco := alto - bajo
	var k := "%s/%s/%.2f/%.2f/%.2f" % [modelo_marco, tinte.to_html(), ancho, bajo, alto]
	if _marcos.has(k):
		return _marcos[k]
	var m := Malla.new()
	var p := Mat.pieza(modelo_marco)
	if p != null:
		m.malla(p, Transform3D(Basis.from_scale(Vector3(ancho, hueco / 1.35, 1.0)), Vector3(0, bajo, 0)), tinte)
	else:
		for x in [-1.0, 1.0]:
			m.caja("pintura", Vector3(x * (ancho / 2 - 0.03), bajo + hueco / 2, 0), Vector3(0.06, hueco, 0.12), tinte)
		m.caja("pintura", Vector3(0, alto - 0.03, 0), Vector3(ancho, 0.06, 0.12), tinte)
		m.caja("pintura", Vector3(0, bajo + 0.03, 0.05), Vector3(ancho, 0.06, 0.32), tinte)
		m.caja("pintura", Vector3(0, bajo + hueco / 2, 0), Vector3(0.04, hueco, 0.06), tinte)
	_marcos[k] = m.hacer()
	return _marcos[k]


func romper(con_animacion := true) -> void:
	if rota:
		return
	if con_animacion:
		SonidoVivo.emitir("casas/cristal", global_position + Vector3(0, 1.5, 0), &"Suspenso", 2.0, randf_range(0.92, 1.1), 50.0)
	super(con_animacion)
	if piso > 0 or bajo > 1.2:
		cuerpo_bajo.remove_from_group("valla")  # de arriba no se salta
