extends RefCounted
## PANEL Y BATERÍA DE LA BICI ELÉCTRICA (21/12/2026), hechos por código.
##   - Una pantallita LCD en el centro del manillar, mirando a los ojos del ciclista: muestra la
##     batería en número (87%) y en 5 rayitas. Se ve bien en primera persona.
##   - Un LED verde al lado de la pantalla: "la bici está prendida" (solo mientras vas montado y
##     queda batería).
##   - Una parrilla atrás con una batería grande encima (caja gris con una franja de LEDs verdes),
##     para que se note desde arriba que es una bici eléctrica.
## Todo se cuelga dentro del dibujo de la bici (bici._cuerpo y bici.manillar), así que vale para la
## bici nueva (Blender) y la de antes. Los materiales se crean una sola vez y los comparten todas.
## bici_3d.gd llama a actualizar() cada fotograma: solo cambia algo cuando cambia el número.

## Lo más lejos que se dibujan las piezas chicas (la pantalla) y las grandes (parrilla y batería)
const DISTANCIA_PANEL := 30.0
const DISTANCIA_BATERIA := 110.0
const RAYITAS := 5
## Color de los números de la pantalla (verde LCD), con poca batería (ámbar) y vacía (rojo)
const COLOR_LCD := Color(0.55, 1.0, 0.6)
const COLOR_POCA := Color(1.0, 0.72, 0.25)
const COLOR_VACIA := Color(1.0, 0.3, 0.22)

static var _m := {}  # materiales compartidos (nombre -> material)


## Arma la pantalla, el LED y la batería de atrás. Devuelve los nodos que hay que tocar luego.
static func construir(bici: Node3D, cuerpo: Node3D) -> Dictionary:
	_crear_materiales()
	var piezas := {}
	# --- Pantalla en el manillar ------------------------------------------------------------
	var man: Node3D = bici.manillar
	# Dónde está el manillar respecto a la bici (en la nueva va dentro de un eje inclinado)
	var a_bici := man.transform
	var p := man.get_parent()
	while p and p != cuerpo:
		a_bici = (p as Node3D).transform * a_bici
		p = p.get_parent()
	# Centrada, un poco por encima de la barra del manillar y casi a la altura de los puños
	var ancla := Vector3(0.0, bici.puno_manillar.y + 0.045, bici.puno_manillar.z - 0.005)
	var en_bici := a_bici * ancla
	# Que mire a los ojos del ciclista (así se lee bien en primera persona)
	var hacia_ojos: Vector3 = (bici.ojos - en_bici).normalized()
	var x := Vector3.UP.cross(hacia_ojos).normalized()
	var y := hacia_ojos.cross(x).normalized()
	var base_bici := Basis(x, y, hacia_ojos)
	var panel := Node3D.new()
	panel.name = "PanelBateria"
	panel.transform = Transform3D(a_bici.basis.inverse() * base_bici, ancla)
	man.add_child(panel)
	# Patita que lo une a la potencia
	var pata := _malla(panel, _caja(Vector3(0.016, 0.05, 0.012)), Vector3(0, -0.03, -0.012), _m.carcasa, DISTANCIA_PANEL)
	pata.rotation.x = -0.5
	# Carcasa y cristal
	_malla(panel, _caja(Vector3(0.112, 0.062, 0.02)), Vector3.ZERO, _m.carcasa, DISTANCIA_PANEL)
	piezas["pantalla"] = _malla(panel, _caja(Vector3(0.094, 0.046, 0.002)), Vector3(0, -0.002, 0.0105), _m.pantalla_off, DISTANCIA_PANEL)
	# Rayitas de batería (izquierda) con su "botoncito" de pila
	var rayitas: Array[MeshInstance3D] = []
	for i in RAYITAS:
		var r := _malla(panel, _caja(Vector3(0.0055, 0.018, 0.001)), Vector3(-0.039 + i * 0.0075, -0.002, 0.0118), _m.rayita_off, DISTANCIA_PANEL)
		r.visible = false
		rayitas.append(r)
	var punta := _malla(panel, _caja(Vector3(0.0025, 0.008, 0.001)), Vector3(-0.0035, -0.002, 0.0118), _m.rayita_off, DISTANCIA_PANEL)
	punta.visible = false
	piezas["rayitas"] = rayitas
	piezas["punta"] = punta
	# Número de batería (derecha)
	var texto := Label3D.new()
	texto.text = ""
	texto.font_size = 64
	texto.pixel_size = 0.00034  # unos 2 cm de alto
	texto.outline_size = 0
	texto.modulate = COLOR_LCD
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.position = Vector3(0.022, -0.002, 0.0122)
	texto.double_sided = false
	texto.visibility_range_end = DISTANCIA_PANEL
	texto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	texto.visible = false
	panel.add_child(texto)
	piezas["texto"] = texto
	# LED verde de "prendida", arriba a la derecha de la carcasa
	var led := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.0035
	esfera.height = 0.007
	esfera.radial_segments = 8
	esfera.rings = 4
	led.mesh = esfera
	led.material_override = _m.led_off
	led.position = Vector3(0.047, 0.024, 0.0105)
	led.visibility_range_end = DISTANCIA_PANEL
	led.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panel.add_child(led)
	piezas["led"] = led
	# --- Parrilla y batería atrás -------------------------------------------------------------
	var atras := Node3D.new()
	atras.name = "BateriaTrasera"
	cuerpo.add_child(atras)
	var y_parrilla := 0.80
	for lado in [-1.0, 1.0]:
		var lx: float = lado * 0.062
		# largueros de la parrilla
		_tubo(atras, Vector3(lx, y_parrilla, 0.33), Vector3(lx, y_parrilla, 0.82), 0.007, _m.parrilla)
		# patas hasta el eje trasero y tirantes hasta los tubos del sillín
		_tubo(atras, Vector3(lx, y_parrilla, 0.7), Vector3(lado * 0.075, 0.37, 0.56), 0.006, _m.parrilla)
		_tubo(atras, Vector3(lx, y_parrilla, 0.36), Vector3(lado * 0.03, 0.72, 0.27), 0.006, _m.parrilla)
	for z in [0.33, 0.82]:
		_tubo(atras, Vector3(-0.062, y_parrilla, z), Vector3(0.062, y_parrilla, z), 0.007, _m.parrilla)
	# La batería: caja gris oscura con tapa clarita, cerradura y franja de LEDs al costado
	var caja := _malla(atras, _caja(Vector3(0.11, 0.08, 0.36)), Vector3(0, y_parrilla + 0.047, 0.6), _m.bateria, DISTANCIA_BATERIA)
	caja.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_malla(atras, _caja(Vector3(0.114, 0.012, 0.364)), Vector3(0, y_parrilla + 0.088, 0.6), _m.tapa, DISTANCIA_BATERIA)
	_malla(atras, _caja(Vector3(0.006, 0.03, 0.045)), Vector3(0.056, y_parrilla + 0.05, 0.47), _m.tapa, DISTANCIA_PANEL)
	var franjas: Array[MeshInstance3D] = []
	for lado in [-1.0, 1.0]:
		for i in 4:
			var f := _malla(atras, _caja(Vector3(0.003, 0.006, 0.018)), Vector3(lado * 0.0565, y_parrilla + 0.06, 0.64 + i * 0.026), _m.led_off, DISTANCIA_PANEL)
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			franjas.append(f)
	piezas["franjas"] = franjas
	piezas["mostrado"] = -2  # nada mostrado todavía (fuerza el primer cambio)
	return piezas


## Pone la pantalla y los LEDs según la bici: prendida mientras vas montado, con su batería.
## Solo toca nodos cuando cambia lo que se ve (el % entero o prendida/apagada).
static func actualizar(piezas: Dictionary, prendida: bool, bateria: float) -> void:
	if piezas.is_empty():
		return
	var pct := clampi(ceili(bateria), 0, 100) if bateria > 0.0 else 0
	var estado := pct if prendida else -1
	if estado == piezas["mostrado"]:
		return
	piezas["mostrado"] = estado
	var texto: Label3D = piezas["texto"]
	texto.visible = prendida
	(piezas["pantalla"] as MeshInstance3D).material_override = _m.pantalla_on if prendida else _m.pantalla_off
	(piezas["punta"] as MeshInstance3D).visible = prendida
	var con_bateria := prendida and pct > 0
	(piezas["led"] as MeshInstance3D).material_override = _m.led_on if con_bateria else _m.led_off
	# Franja de la batería trasera: tantos LEDs como cuartos de carga
	var franjas: Array = piezas["franjas"]
	var encendidos := ceili(pct / 25.0) if con_bateria else 0
	for i in franjas.size():
		(franjas[i] as MeshInstance3D).material_override = _m.led_on if (i % 4) < encendidos else _m.led_off
	if not prendida:
		for r in piezas["rayitas"]:
			r.visible = false
		return
	texto.text = "%d%%" % pct
	texto.modulate = COLOR_LCD if pct > 20 else (COLOR_POCA if pct > 0 else COLOR_VACIA)
	var llenas := ceili(pct / 20.0)
	var rayitas: Array = piezas["rayitas"]
	for i in rayitas.size():
		var r: MeshInstance3D = rayitas[i]
		r.visible = true
		r.material_override = (_m.rayita_on if pct > 20 else _m.rayita_poca) if i < llenas else _m.rayita_off


static func _crear_materiales() -> void:
	if not _m.is_empty():
		return
	_m.carcasa = _mat(Color(0.12, 0.12, 0.13), 0.55)
	_m.parrilla = _mat(Color(0.2, 0.2, 0.21), 0.45, 0.6)
	_m.bateria = _mat(Color(0.17, 0.17, 0.18), 0.5)
	_m.tapa = _mat(Color(0.42, 0.43, 0.44), 0.4, 0.3)
	_m.pantalla_off = _mat(Color(0.05, 0.07, 0.06), 0.15)
	_m.pantalla_on = _brilla(Color(0.06, 0.12, 0.08), Color(0.08, 0.22, 0.12), 0.6)
	_m.rayita_off = _mat(Color(0.08, 0.13, 0.1), 0.3)
	_m.rayita_on = _brilla(Color(0.4, 1.0, 0.5), Color(0.35, 1.0, 0.45), 1.4)
	_m.rayita_poca = _brilla(Color(1.0, 0.65, 0.2), Color(1.0, 0.6, 0.15), 1.4)
	_m.led_off = _mat(Color(0.08, 0.16, 0.1), 0.3)
	_m.led_on = _brilla(Color(0.3, 1.0, 0.4), Color(0.2, 1.0, 0.35), 3.0)


static func _mat(c: Color, rug: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rug
	m.metallic = metal
	return m


static func _brilla(c: Color, emision: Color, energia: float) -> StandardMaterial3D:
	var m := _mat(c, 0.3)
	m.emission_enabled = true
	m.emission = emision
	m.emission_energy_multiplier = energia
	return m


static var _cajas := {}


static func _caja(tam: Vector3) -> BoxMesh:
	var clave := str(tam)
	if not _cajas.has(clave):
		var b := BoxMesh.new()
		b.size = tam
		_cajas[clave] = b
	return _cajas[clave]


static func _malla(padre: Node3D, malla: Mesh, pos: Vector3, mat: Material, distancia: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = mat
	mi.position = pos
	mi.visibility_range_end = distancia
	padre.add_child(mi)
	return mi


static var _tubos := {}


## Un tubito de la parrilla entre dos puntos (la malla se comparte por largo y grosor).
static func _tubo(padre: Node3D, a: Vector3, b: Vector3, radio: float, mat: Material) -> void:
	var largo := a.distance_to(b)
	var clave := "%.3f_%.4f" % [largo, radio]
	if not _tubos.has(clave):
		var c := CylinderMesh.new()
		c.top_radius = radio
		c.bottom_radius = radio
		c.height = largo
		c.radial_segments = 8
		c.rings = 1
		_tubos[clave] = c
	var mi := MeshInstance3D.new()
	mi.mesh = _tubos[clave]
	mi.material_override = mat
	mi.visibility_range_end = DISTANCIA_BATERIA
	padre.add_child(mi)
	mi.position = (a + b) / 2.0
	var dir := (b - a).normalized()
	mi.basis = Basis(Quaternion(Vector3.UP, dir)) if absf(dir.dot(Vector3.UP)) < 0.999 else Basis()
