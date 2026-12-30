extends "res://scripts/3d/ventana_3d.gd"
## VENTANA DE UNA CASA NUEVA: se comporta como las del barrio (se rompe, la saltan, te ven por ella),
## con marco de Blender y del tamaño que diga el edificio. Su eje +Z mira a la calle.

var modelo_marco := "ventana_simple"
var tinte := Color.WHITE
var muro := "tabla"
var tinte_muro := Color.WHITE
var edificio: Node3D
const Huecos = preload("res://datos/huecos.gd")
var clase := {}  # datos/huecos.gd VENTANAS
var tapa := ""  # "" | "reja" (no se pasa ni rota) | "postigos" (se cierran) | "diarios" y "cortina" (no se ve a través)
var postigos_cerrados := false
var _tapas: Array[Node3D] = []
const VIDA_POSTIGO := 40.0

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
	salud = clase.get("vida", VIDA)
	_poner_tapa()
	_presentar.call_deferred()


# ---------------------------------------------------------------- lo que lleva delante o detrás

func firme() -> bool:
	return tapa == "reja"


func ciega() -> bool:
	return clase.get("ciega", false) or tapa in ["diarios", "cortina"]


func _poner_tapa() -> void:
	var hueco := alto - bajo
	var esc := Vector3(ancho, hueco / 1.35, 1.0)
	match tapa:
		"reja", "diarios", "cortina":
			var n := MeshInstance3D.new()
			n.mesh = Mat.pieza({"reja": "reja_sol"}.get(tapa, tapa))
			n.scale = esc
			n.position.y = bajo
			n.visibility_range_end = 70.0
			dibujo.add_child(n)
			_tapas.append(n)
		"postigos":
			for s in [-1.0, 1.0]:
				var eje := Node3D.new()
				eje.position = Vector3(s * ancho * 0.5, bajo, 0.17)
				var h := MeshInstance3D.new()
				h.mesh = _malla_postigo(tinte_muro)
				h.scale = Vector3(ancho * s, hueco / 1.35, 1.0) * Vector3(-1, 1, 1)
				h.visibility_range_end = 90.0
				eje.add_child(h)
				dibujo.add_child(eje)
				_tapas.append(eje)
			_girar_postigos(false)
	_choque_vista()


static func _malla_postigo(t: Color) -> Mesh:
	var k := "postigo" + t.to_html()
	if not _marcos.has(k):
		var m := Malla.new()
		m.malla(Mat.pieza("hoja_postigo"), Transform3D.IDENTITY, t)
		_marcos[k] = m.hacer()
	return _marcos[k]


func _girar_postigos(con_animacion: bool) -> void:
	for i in _tapas.size():
		var s := -1.0 if i == 0 else 1.0
		var meta := 0.0 if postigos_cerrados else s * deg_to_rad(172.0)
		if con_animacion:
			create_tween().tween_property(_tapas[i], "rotation:y", meta, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			_tapas[i].rotation.y = meta


func alternar_postigos(con_animacion := true) -> void:
	if tapa != "postigos":
		return
	postigos_cerrados = not postigos_cerrados
	if postigos_cerrados:
		salud = maxf(salud, 0.0) + VIDA_POSTIGO
	else:
		salud = clampf(salud - VIDA_POSTIGO, 1.0 if not rota else 0.0, 30.0)
	_girar_postigos(con_animacion)
	_choque_vista()
	cambiada.emit(self)


## Qué para esta ventana: el paso (capa del cristal) y, si está tapada, también la vista (como una pared).
func _choque_vista() -> void:
	if cuerpo_cristal == null:
		return
	if tapa == "postigos" and postigos_cerrados:
		cuerpo_cristal.collision_layer = CAPA_CRISTAL | 1
	elif not pasable():
		cuerpo_cristal.collision_layer = CAPA_CRISTAL | (1 if ciega() and not rota else 0)


func pasable() -> bool:
	return super() and not firme() and not (tapa == "postigos" and postigos_cerrados)


func trepable() -> bool:
	return super() and not firme() and not (tapa == "postigos" and postigos_cerrados)


func recibir_dano(cantidad: float) -> void:
	if tapa == "postigos" and postigos_cerrados:  # primero saltan los postigos
		salud -= cantidad
		SonidoVivo.emitir("casas/puerta_golpe", centro(), &"Suspenso", -2.0, 1.25, 35.0)
		if salud <= (0.0 if rota else 30.0):
			postigos_cerrados = false
			salud = 0.0 if rota else 30.0
			for t in _tapas:
				t.queue_free()
			_tapas.clear()
			tapa = ""
			load("res://scripts/3d/construccion_3d.gd").astillas(get_parent(), centro())
			_poner_aspecto(false)
			cambiada.emit(self)
		return
	if firme() and rota:
		return
	super(cantidad)


func romper(con_animacion := true) -> void:
	if rota:
		return
	super(con_animacion)
	if tapa == "diarios":  # se va con el cristal
		for t in _tapas:
			t.visible = false
	if con_animacion and clase.has("ruido") and edificio != null and edificio.mundo.get("energia_mundo"):
		edificio.mundo.energia_mundo.ruido(centro(), clase["ruido"])


func abrir(si: bool, con_animacion := true) -> void:
	if si and (firme() or clase.get("no_abre", false) or modelo_marco == "ventana_escaparate"):
		return
	super(si, con_animacion)
	if tapa == "diarios":
		for t in _tapas:
			t.visible = not si


func _poner_aspecto(con_animacion: bool) -> void:
	super(con_animacion)
	_choque_vista()


func _choque(tam: Vector3, y: float) -> CollisionShape3D:
	if not _cajas.has(tam):
		var c := BoxShape3D.new()
		c.size = tam
		_cajas[tam] = c
	var f := CollisionShape3D.new()
	f.shape = _cajas[tam]
	f.position.y = y
	return f


func _malla_marco(como := "") -> Mesh:
	var hueco := alto - bajo
	var k := "%s/%s/%.2f/%.2f/%.2f/%s" % [modelo_marco, tinte.to_html(), ancho, bajo, alto, como]
	if _marcos.has(k):
		return _marcos[k]
	var m := Malla.new()
	var p := Mat.pieza(modelo_marco + ("_hueco" if como != "" else ""))
	if como in ["rota", "limpia"]:
		m.malla(malla_restos(ancho, bajo, alto, como == "rota", tinte), Transform3D.IDENTITY)
	if p == null and modelo_marco.begins_with("ventana_") and como != "":
		p = Mat.pieza("ventana_simple_hueco")
	if p != null:
		m.malla(p, Transform3D(Basis.from_scale(Vector3(ancho, hueco / 1.35, 1.0)), Vector3(0, bajo, 0)), tinte)
	else:
		for x in [-1.0, 1.0]:
			m.caja("pintura", Vector3(x * (ancho / 2 - 0.03), bajo + hueco / 2, 0), Vector3(0.06, hueco, 0.12), tinte)
		m.caja("pintura", Vector3(0, alto - 0.03, 0), Vector3(ancho, 0.06, 0.12), tinte)
		m.caja("pintura", Vector3(0, bajo + 0.03, 0.05), Vector3(ancho, 0.06, 0.32), tinte)
		if como == "":
			m.caja("pintura", Vector3(0, bajo + hueco / 2, 0), Vector3(0.04, hueco, 0.06), tinte)
	_marcos[k] = m.hacer()
	return _marcos[k]


func _poner_marco(como: String) -> void:
	(marco as MeshInstance3D).mesh = _malla_marco(como)


func _tinte_hoja() -> Color:
	return tinte
