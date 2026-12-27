extends Node3D
## VENTANA: un trozo de pared con un hueco de cristal (letra "O" en el mapa).
##   - Entera: nadie pasa, pero se ve a través (los infectados también te ven por ella).
##   - Un infectado que te persigue o va en horda puede romper el cristal a golpes.
##   - Rota: los infectados se cuelan por ella, y tú la puedes saltar con Espacio.
##   - Se abre sin ruido si no tiene el pestillo echado, y rota o abierta se trepa (scripts/3d/hogar/ventana_uso.gd).
##   - Se tapia con una barricada (modo construcción: B, Q hasta "Barricada", E).
##
## Capas de choque (para que el cristal pare el paso pero no la vista):
##   capa 1 = pared normal · capa 3 = alféizar roto (solo choca el jugador) · capa 5 = cristal

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const CAPA_SOLO_JUGADOR := 4  # capa 3
const CAPA_CRISTAL := 16  # capa 5
const VIDA := 30.0  # el cristal aguanta 3 golpes
const ALTO_ALFEIZAR := 0.95  # de aquí para abajo, pared
const ALTO_DINTEL := 2.3  # de aquí para arriba, pared
const ALTO := 3.0
const GROSOR := 0.24

signal cambiada(ventana)

var casilla := Vector2i.ZERO
var horizontal := true  # true si las paredes están a izquierda y derecha
var rota := false
var abierta := false  # hojas abiertas hacia dentro: se pasa sin romper nada
var limpia := false  # rota, y ya sin cristales en el marco
var agrietada := false
var ancho := 1.0
var bajo := ALTO_ALFEIZAR
var alto := ALTO_DINTEL
var piso := 0
var piezas_pared = null  # (casas nuevas) la lista de lo que se vuelve transparente con su pared
var _hojas: Array[Node3D] = []
var _grieta: MeshInstance3D
var _restos: MeshInstance3D  # (barrio) cristales y astillas del marco roto

const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")
const Malla = preload("res://scripts/3d/casas/malla_casa.gd")
static var _malla_restos := {}
static var _malla_grieta: ArrayMesh
static var _malla_anico: BoxMesh
var lados_con_yeso := []  # +1 / -1: caras que dan a una habitación (llevan yeso como las paredes)
var salud := VIDA
var mat_pared: Material
var mat_yeso: Material
var cuerpo_bajo: StaticBody3D  # alféizar (debajo del cristal)
var cuerpo_cristal: StaticBody3D
var cristal: MeshInstance3D
var marco: Node3D
var dibujo: Node3D  # lo que se ve (para bajarlo si tapa al jugador)
var barra: Node3D


func configurar(p_casilla: Vector2i, p_horizontal: bool, p_mat_pared: Material, p_mat_yeso: Material) -> void:
	casilla = p_casilla
	horizontal = p_horizontal
	mat_pared = p_mat_pared
	mat_yeso = p_mat_yeso
	position = Vector3(casilla.x + 0.5, 0, casilla.y + 0.5)
	if not horizontal:
		rotation.y = PI / 2.0


func _ready() -> void:
	add_to_group("ventanas")
	dibujo = Node3D.new()
	add_child(dibujo)
	# Pared de abajo y de arriba (ladrillo), con remate arriba
	Atrezo.caja_recta(dibujo, Vector3(1.0, ALTO_ALFEIZAR, GROSOR), Vector3(0, ALTO_ALFEIZAR / 2.0, 0), mat_pared)
	Atrezo.caja_recta(dibujo, Vector3(1.0, ALTO - ALTO_DINTEL, GROSOR), Vector3(0, (ALTO + ALTO_DINTEL) / 2.0, 0), mat_pared)
	Atrezo.caja(dibujo, Vector3(1.0, 0.05, GROSOR + 0.04), Vector3(0, ALTO, 0), Atrezo.color(Color(0.5, 0.48, 0.45)))
	# Yeso por el lado de la habitación
	for lado in lados_con_yeso:
		var z: float = lado * (GROSOR / 2.0 + 0.006)
		Atrezo.caja(dibujo, Vector3(1.0, ALTO_ALFEIZAR, 0.012), Vector3(0, ALTO_ALFEIZAR / 2.0, z), mat_yeso)
		Atrezo.caja(dibujo, Vector3(1.0, ALTO - ALTO_DINTEL - 0.04, 0.012), Vector3(0, (ALTO + ALTO_DINTEL - 0.04) / 2.0, z), mat_yeso)
	# Alféizar de piedra que sobresale un poco
	Atrezo.caja(dibujo, Vector3(1.0, 0.05, GROSOR + 0.12), Vector3(0, ALTO_ALFEIZAR + 0.025, 0), Atrezo.color(Color(0.72, 0.7, 0.66)))
	# Marco de madera
	marco = Node3D.new()
	dibujo.add_child(marco)
	var madera := Atrezo.mat("madera_mueble", Color(0.85, 0.82, 0.78), 2.0)
	var hueco := ALTO_DINTEL - ALTO_ALFEIZAR
	for x in [-0.47, 0.47]:
		Atrezo.caja(marco, Vector3(0.06, hueco, 0.1), Vector3(x, ALTO_ALFEIZAR + hueco / 2.0, 0), madera)
	Atrezo.caja(marco, Vector3(1.0, 0.06, 0.1), Vector3(0, ALTO_DINTEL - 0.03, 0), madera)
	Atrezo.caja(marco, Vector3(0.04, hueco, 0.06), Vector3(0, ALTO_ALFEIZAR + hueco / 2.0, 0), madera)  # parteluz
	Atrezo.caja(marco, Vector3(0.9, 0.04, 0.06), Vector3(0, ALTO_ALFEIZAR + hueco / 2.0, 0), madera)  # travesaño
	# Cristal: transparente, un poco azulado y con reflejos; no hace sombra
	var vidrio := StandardMaterial3D.new()
	vidrio.albedo_color = Color(0.65, 0.8, 0.9, 0.22)
	vidrio.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vidrio.roughness = 0.05
	vidrio.metallic = 0.3
	cristal = Atrezo.caja(dibujo, Vector3(0.9, hueco - 0.04, 0.02), Vector3(0, ALTO_ALFEIZAR + hueco / 2.0, 0), vidrio)
	cristal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Cuerpos de choque
	# El dintel solo para al jugador: así un infectado alto cabe por la ventana rota
	var arriba := StaticBody3D.new()
	arriba.collision_layer = CAPA_SOLO_JUGADOR
	_forma(arriba, Vector3(1.0, ALTO - ALTO_DINTEL, GROSOR), (ALTO + ALTO_DINTEL) / 2.0)
	add_child(arriba)
	cuerpo_bajo = StaticBody3D.new()
	_forma(cuerpo_bajo, Vector3(1.0, ALTO_ALFEIZAR, GROSOR), ALTO_ALFEIZAR / 2.0)
	add_child(cuerpo_bajo)
	cuerpo_cristal = StaticBody3D.new()
	cuerpo_cristal.collision_layer = CAPA_CRISTAL
	cuerpo_cristal.collision_mask = 0
	_forma(cuerpo_cristal, Vector3(1.0, hueco, 0.1), ALTO_ALFEIZAR + hueco / 2.0)
	add_child(cuerpo_cristal)

	barra = Node3D.new()
	barra.set_script(load("res://scripts/3d/barra_vida_3d.gd"))
	add_child(barra)
	_presentar.call_deferred()


## El módulo "hogar" le pone lo que se guardó de ella (rota, abierta, limpia) o le echa el pestillo.
func _presentar() -> void:
	var h := get_tree().get_first_node_in_group("modulo_hogar") if is_inside_tree() else null
	if h:
		h.al_montar(self)


func _forma(cuerpo: StaticBody3D, tam: Vector3, y: float) -> void:
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tam
	forma.shape = caja
	forma.position.y = y
	cuerpo.add_child(forma)


## Un infectado (o tu puño) la golpea.
func recibir_dano(cantidad: float) -> void:
	if rota or abierta:
		return
	salud -= cantidad
	barra.poner(salud / VIDA, global_position + Vector3(0, ALTO + 0.4, 0))
	if salud <= 0.0:
		romper()
		return
	agrietar()
	var t := create_tween()
	t.tween_property(cristal, "scale", Vector3(1.0, 1.0, 1.6), 0.05)
	t.tween_property(cristal, "scale", Vector3.ONE, 0.08)


# ---------------------------------------------------------------- lo que sabe de sí misma

## Hacia dónde está la calle (en el mundo).
func fuera() -> Vector3:
	var s := -1.0 if (1 in lados_con_yeso and not -1 in lados_con_yeso) else 1.0
	return (global_basis.z * s).normalized()


func centro() -> Vector3:
	return global_position + Vector3(0, (bajo + alto) / 2.0, 0)


func pasable() -> bool:
	return rota or abierta


## ¿Cabe y llega una persona? (las de arriba y las altas del baño se rompen, pero no se trepan)
func trepable() -> bool:
	return piso == 0 and bajo <= 1.2 and alto - bajo > 0.7 and ancho > 0.55


# ---------------------------------------------------------------- romper, abrir, limpiar

## El cristal se hace añicos: los infectados ya pueden colarse y tú puedes saltar por ella.
func romper(con_animacion := true) -> void:
	if rota:
		return
	rota = true
	abierta = false
	salud = 0.0
	barra.visible = false
	if con_animacion:
		SonidoVivo.emitir("casas/cristal", centro(), &"Suspenso", 2.0, randf_range(0.92, 1.1), 50.0)
		_anicos()
	_poner_aspecto(false)
	cambiada.emit(self)


## Hojas hacia dentro (o vuelta a cerrar). No hace nada si ya no hay cristal.
func abrir(si: bool, con_animacion := true) -> void:
	if rota or abierta == si:
		return
	abierta = si
	_poner_aspecto(con_animacion)
	cambiada.emit(self)


## Fuera los cristales que quedaban en el marco.
func limpiar(con_animacion := true) -> void:
	if not rota or limpia:
		return
	limpia = true
	if con_animacion:
		_anicos(7)
	_poner_aspecto(false)
	cambiada.emit(self)


## Una telaraña de grietas: el próximo golpe la rompe.
func agrietar() -> void:
	agrietada = true
	if _grieta == null:
		_grieta = MeshInstance3D.new()
		_grieta.mesh = _hacer_grieta()
		_grieta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_grieta.position = Vector3(randf_range(-0.12, 0.12) * ancho, lerpf(bajo, alto, 0.55), 0)
		_grieta.scale = Vector3(ancho, alto - bajo, 1.0) * Vector3(0.8, 0.62, 1.0)
		_sumar_pieza(_grieta)
	_grieta.visible = true


## Choques, marco, hojas y restos según cómo esté.
func _poner_aspecto(con_animacion: bool) -> void:
	var p := pasable()
	cristal.visible = not p
	if _grieta:
		_grieta.visible = agrietada and not p
	cuerpo_cristal.collision_layer = 0 if p else CAPA_CRISTAL
	# El alféizar solo para al jugador (que lo salta); los infectados trepan por él
	cuerpo_bajo.collision_layer = CAPA_SOLO_JUGADOR if p else 1
	if p and trepable():
		cuerpo_bajo.add_to_group("valla")
	elif cuerpo_bajo.is_in_group("valla"):
		cuerpo_bajo.remove_from_group("valla")
	_poner_marco(("limpia" if limpia else "rota") if rota else ("abierta" if abierta or not _hojas.is_empty() else ""))
	_poner_hojas(con_animacion)


## (barrio) Sin parteluz ni travesaño, y con los restos puestos.
func _poner_marco(como: String) -> void:
	for i in [3, 4]:
		(marco.get_child(i) as Node3D).visible = como == ""
	if _restos == null and como in ["rota", "limpia"]:
		_restos = MeshInstance3D.new()
		_sumar_pieza(_restos)
	if _restos:
		_restos.visible = como in ["rota", "limpia"]
		if _restos.visible:
			_restos.mesh = malla_restos(ancho, bajo, alto, como == "rota", Color(0.62, 0.55, 0.45))


## Lo que queda en el marco: astillas de la madera y, si no se ha limpiado, dientes de cristal.
static func malla_restos(p_ancho: float, p_bajo: float, p_alto: float, con_vidrios: bool, tinte: Color) -> Mesh:
	var k := "%.2f/%.2f/%.2f/%s/%s" % [p_ancho, p_bajo, p_alto, con_vidrios, tinte.to_html()]
	if not _malla_restos.has(k):
		var m := Malla.new()
		var t := Transform3D(Basis.from_scale(Vector3(p_ancho, (p_alto - p_bajo) / 1.35, 1.0)), Vector3(0, p_bajo, 0))
		m.malla(Mat.pieza("astillas_marco"), t, tinte)
		if con_vidrios:
			m.malla(Mat.pieza("vidrios_marco"), t)
		_malla_restos[k] = m.hacer(true)
	return _malla_restos[k]


func _tinte_hoja() -> Color:
	return Color(0.8, 0.72, 0.6)


func _poner_hojas(con_animacion: bool) -> void:
	if rota:
		for h in _hojas:
			h.queue_free()
		_hojas.clear()
		return
	if _hojas.is_empty():
		if not abierta:
			return
		var malla := Malla.new()
		malla.malla(Mat.pieza("hoja_ventana"), Transform3D.IDENTITY, _tinte_hoja())
		var hecha: Mesh = malla.hacer()
		for s in [-1.0, 1.0]:
			var eje := Node3D.new()
			eje.position = Vector3(s * 0.44 * ancho, bajo, 0)
			var hoja := MeshInstance3D.new()
			hoja.mesh = hecha
			hoja.scale = Vector3(ancho, (alto - bajo) / 1.35, 1.0)
			if s > 0.0:
				hoja.rotation.y = PI
			eje.add_child(hoja)
			_hojas.append(eje)
			_sumar_pieza(eje)
	var dentro := -signf(fuera().dot(global_basis.z))
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var meta := (s * dentro * deg_to_rad(104.0 if i == 0 else 92.0)) if abierta else 0.0
		if not con_animacion:
			_hojas[i].rotation.y = meta
			if not abierta:
				_hojas[i].queue_free()
			continue
		var t := create_tween()
		t.tween_interval(0.07 * i)
		t.tween_property(_hojas[i], "rotation:y", meta, 0.55).set_trans(Tween.TRANS_BACK if abierta else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if i == 1 and not abierta:
			t.tween_callback(func():
				if not abierta:
					for h in _hojas:
						h.queue_free()
					_hojas.clear()
					_poner_marco(""))
	if not con_animacion and not abierta:
		_hojas.clear()
		_poner_marco("")


## Cuelga una pieza nueva del dibujo y la apunta para que se transparente con su pared.
func _sumar_pieza(n: Node3D) -> void:
	dibujo.add_child(n)
	var mallas: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		mallas.append(n)
	var lista = piezas_pared if piezas_pared != null else dibujo.get_meta("piezas_pared", [])
	if lista == null or lista.is_empty():
		return
	for g in mallas:
		g.transparency = cristal.transparency
		lista.append(g)


## Rayas finas en estrella, quebradas, y dos anillos: el golpe en el cristal (una malla para todas).
static func _hacer_grieta() -> ArrayMesh:
	if _malla_grieta:
		return _malla_grieta
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var raya := func(a: Vector2, b: Vector2, g0: float, g1: float) -> void:
		var n := (b - a).orthogonal().normalized()
		for z in [0.011, -0.011]:
			for v: Vector2 in [a + n * g0, a - n * g0, b + n * g1, b + n * g1, a - n * g0, b - n * g1]:
				st.set_normal(Vector3(0, 0, signf(z)))
				st.add_vertex(Vector3(v.x, v.y, z))
	var radios := []
	for i in 11:
		var a := TAU * i / 11.0 + r.randf_range(-0.2, 0.2)
		var largo := r.randf_range(0.28, 0.55)
		var puntos := [Vector2.ZERO]
		for q in 4:
			a += r.randf_range(-0.16, 0.16)
			puntos.append(puntos[-1] + Vector2.from_angle(a) * largo / 4.0)
		for q in 4:
			raya.call(puntos[q], puntos[q + 1], 0.0042 * (1.0 - q / 4.0), 0.0042 * (0.75 - q / 4.0))
		radios.append(puntos)
	for q in [1, 2]:
		for i in 11:
			if r.randf() < 0.8:
				raya.call(radios[i][q], radios[(i + 1) % 11][q], 0.0022, 0.0018)
	_malla_grieta = st.commit()
	_malla_grieta.surface_set_material(0, Mat.vidrio_roto())
	return _malla_grieta


func _anicos(cuantos := 34) -> void:
	if _malla_anico == null:
		_malla_anico = BoxMesh.new()
		_malla_anico.size = Vector3(0.055, 0.04, 0.005)
		_malla_anico.material = Mat.vidrio_roto()
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = cuantos
	p.lifetime = 0.9
	p.explosiveness = 1.0
	p.mesh = _malla_anico
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.4 * ancho, (alto - bajo) * 0.4, 0.02)
	p.direction = Vector3(0, 0.3, 1)
	p.spread = 80.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 2.6
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.6
	p.gravity = Vector3(0, -9.8, 0)
	p.angular_velocity_min = -500.0
	p.angular_velocity_max = 500.0
	p.position = Vector3(0, (bajo + alto) / 2.0, 0)
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


# ---------------------------------------------------------------- tecla E (scripts/3d/hogar/ventana_uso.gd)

func _uso() -> Node:
	var h := get_tree().get_first_node_in_group("modulo_hogar")
	return h.ventanas if h else null


## (un poco más lejos de lo que está: si debajo hay una pileta o un cajón, gana lo otro)
func distancia_a(p: Vector3) -> float:
	var u := _uso()
	var d: float = u.distancia(self, p) if u else 99.0
	return d if d > 90.0 else 0.75 + d * 0.4


func texto_accion() -> String:
	var u := _uso()
	return u.texto(self) if u else ""


func pistas_accion() -> Array:
	var u := _uso()
	return u.pistas_de(self) if u else []


func usar(_mundo: Node) -> void:
	_uso().usar(self)
