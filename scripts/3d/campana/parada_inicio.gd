extends Node3D
## LA PARADA DEL AUTOBÚS QUE NO VIENE: donde empieza una partida nueva, en mitad de la nada.
## Modelos: _referencias/blender/campana/objetos.py. Mosaico y letreros: tools/campana/parada.py.
## El suelo de la parada es y = 0 y mira a +Z, donde está la carretera (a 7,5 m).

const Datos = preload("res://datos/campana.gd")
const Cosa = preload("res://scripts/3d/campana/cosa_parada.gd")
const Lectura = preload("res://scripts/3d/muebles/lectura.gd")
const CorteCamara = preload("res://scripts/3d/corte_camara.gd")
const CARPETA := "res://assets/campana/"
const SONIDOS := "res://assets/audio/mundo/campana/"
const R_MURO := 3.325       # el muro curvo: su centro está en (0, 1.7)
const R_ASIENTO := 2.98
const LUZ := 1.5
const ASIENTO_JUGADOR := 14.0   # grados sobre el muro
const ASIENTO_CIUDADANO := -20.0

var modulo: Node3D  # scripts/modulos/campana.gd
var mundo: Node3D
var buzon_abierto := false
var maleta_abierta := false
var _puerta: Node3D
var _sobres: Node3D
var _tapa: Node3D
var _mat_letras: StandardMaterial3D
var _banco: Node3D
var _techo: Node3D
var _luz: OmniLight3D
var _voz: AudioStreamPlayer3D
var _chirrido: AudioStreamPlayer3D
var _viento: AudioStreamPlayer3D
var _espera_chirrido := 4.0
var _turno := {}
var _parpadeo := 3.0


func construir(p_modulo: Node3D) -> void:
	modulo = p_modulo
	mundo = modulo.mundo
	MundoVivo.tarima = self
	_mat_letras = StandardMaterial3D.new()
	_mat_letras.albedo_texture = load(CARPETA + "letreros.jpg")
	_mat_letras.roughness = 0.85
	_pieza("refugio", Vector3.ZERO)
	_techo = _pieza("techo", Vector3.ZERO)
	_mosaico()
	_bombilla()
	_letras(_techo, Rect2(0, 0, 1024, 96), Vector2(6.5, 0.61), Vector3(0, 3.98, 2.875))
	# El mástil con el nombre y la hoja del horario
	var mastil := _pieza("mastil", Vector3(-5.6, 0, 1.6), 0.12)
	_letras(mastil, Rect2(410, 104, 100, 800), Vector2(0.4, 3.2), Vector3(0, 2.9, 0.352))
	var horario := _pieza("horario", Vector3(-4.1, 0, 2.3), 0.2)
	var hoja := _letras(horario, Rect2(520, 104, 496, 640), Vector2(0.62, 0.8), Vector3(0, 1.45, 0.05))
	hoja.rotation.z = deg_to_rad(-1.5)
	_cosa(horario, Vector3(0, 0, 0.3), func(): return "read the timetable", _leer.bind(Datos.HORARIO))
	_poste()
	_buzon()
	_telefono()
	_gente()
	_banco = _cosa(self, _en_banco(ASIENTO_JUGADOR, 0.0) + Vector3(0, 0, 0.35), func(): return "wait for the bus", sentarse, 0.3)
	_voz = _sonido(3.0)
	_chirrido = _sonido(5.0)
	_chirrido.position.y = 3.0
	_viento = _sonido(3.2)
	_viento.stream = SonidoVivo.en_bucle(load(SONIDOS + "refugio_bucle.ogg"))
	_viento.volume_db = -10.0
	_viento.autoplay = true


func _process(delta: float) -> void:
	if not _cerca(60.0):
		return
	# Desde arriba, el tejado se quita cuando estás debajo o detrás (como en las casas)
	var l: Vector3 = to_local(mundo.jugador.global_position)
	var tapa: bool = absf(l.x) < 4.6 and l.z > -5.0 and l.z < 3.2 and not mundo.primera_persona and modulo.intro == null
	CorteCamara.fundir(_techo, not tapa, delta)
	_parpadeo -= delta
	if _parpadeo < 0.0:  # la bombilla del pueblo
		_luz.light_energy = LUZ if _luz.light_energy < LUZ or randf() < 0.6 else LUZ * 0.35
		_parpadeo = randf_range(0.03, 0.1) if _luz.light_energy < LUZ else randf_range(0.1, 7.0)
	_espera_chirrido -= delta
	if _espera_chirrido < 0.0:
		_espera_chirrido = randf_range(5.0, 14.0)
		if _cerca(40.0):
			_chirrido.stream = load(SONIDOS + "chirrido_%d.ogg" % randi_range(1, 3))
			_chirrido.play()


## Cuánto levanta los pies la plataforma en un punto (lo suma MundoVivo.altura). El canto sube en
## una rampa corta, para que el paso no dé un salto. Medidas de refugio() en objetos.py.
func alto_en(p: Vector3) -> float:
	var x := p.x - global_position.x
	var z := p.z - global_position.z
	if absf(x) > 5.0 or absf(z) > 5.0:
		return 0.0
	var l := to_local(p)
	var dentro := minf(3.6 - Vector2(l.x, l.z - 1.55).length(), 2.1 - l.z)
	var losa := 0.16 * clampf(dentro / 0.2 + 0.5, 0.0, 1.0)
	var paso := 0.1 * clampf(minf(2.7 - absf(l.x), 2.5 - l.z) / 0.15 + 0.5, 0.0, 1.0) if l.z > 1.9 else 0.0
	return maxf(losa, paso)


func _cerca(metros: float) -> bool:
	return mundo.jugador != null and mundo.jugador.global_position.distance_to(global_position) < metros


# ---------------------------------------------------------------- piezas

func _pieza(clave: String, pos: Vector3, giro := 0.0, padre: Node3D = self) -> Node3D:
	var n: Node3D = (load(CARPETA + clave + ".glb") as PackedScene).instantiate()
	padre.add_child(n)
	n.position = pos
	n.rotation.y = giro
	return n


func _cosa(padre: Node3D, pos: Vector3, texto: Callable, accion: Callable, alcance := 0.0) -> Node3D:
	var c := Node3D.new()
	c.set_script(Cosa)
	padre.add_child(c)
	c.position = pos
	c.preparar(texto, accion, alcance)
	return c


func _sonido(alto: float) -> AudioStreamPlayer3D:
	var s := SonidoVivo.crear_emisor(self, &"Ambiente", 24.0)
	s.position.y = alto
	return s


func sonar(clave: String, donde: Vector3, volumen := 0.0) -> void:
	_voz.stream = load(SONIDOS + clave + ".ogg")
	_voz.global_position = donde
	_voz.volume_db = volumen
	_voz.pitch_scale = randf_range(0.96, 1.04)
	_voz.play()


## Un trozo de letreros.jpg pegado en un cartel.
func _letras(padre: Node3D, px: Rect2, tam: Vector2, pos: Vector3, giro := 0.0) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = tam
	var m: StandardMaterial3D = _mat_letras.duplicate()
	m.uv1_scale = Vector3(px.size.x / 1024.0, px.size.y / 1024.0, 1)
	m.uv1_offset = Vector3(px.position.x / 1024.0, px.position.y / 1024.0, 0)
	q.material = m
	var n := MeshInstance3D.new()
	n.mesh = q
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(n)
	n.position = pos
	n.rotation.y = giro
	return n


func _mosaico() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	for i in n + 1:
		var k := float(i) / n
		var a := deg_to_rad(lerpf(-58.0, 58.0, k))
		for alto in 2:
			st.set_normal(Vector3(-sin(a), 0, cos(a)))
			st.set_uv(Vector2(k, 1.0 - alto))
			st.add_vertex(Vector3(sin(a) * R_MURO, 0.95 + 2.0 * alto, 1.7 - cos(a) * R_MURO))
	for i in n:
		var b := i * 2
		for v in [b, b + 1, b + 2, b + 1, b + 3, b + 2]:
			st.add_index(v)
	st.generate_tangents()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(CARPETA + "mosaico.jpg")
	mat.normal_enabled = true
	mat.normal_texture = load(CARPETA + "mosaico_relieve.jpg")
	mat.normal_scale = 0.8
	mat.roughness = 0.42
	mat.metallic_specular = 0.6
	mat.emission_enabled = true  # (a la sombra del tejado, que las teselas se lean)
	mat.emission_texture = mat.albedo_texture
	mat.emission_energy_multiplier = 0.1
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	add_child(m)


func _bombilla() -> void:
	_luz = OmniLight3D.new()
	_luz.light_color = Color("ffd9a0")
	_luz.light_energy = LUZ
	_luz.omni_range = 5.5
	_luz.position = Vector3(0, 3.0, 0.4)
	_luz.distance_fade_enabled = true
	_luz.distance_fade_begin = 45.0
	_luz.distance_fade_length = 10.0
	add_child(_luz)
	var cristal := SphereMesh.new()
	cristal.radius = 0.055
	cristal.height = 0.13
	var m := StandardMaterial3D.new()
	m.emission_enabled = true
	m.emission = _luz.light_color
	m.emission_energy_multiplier = 2.5
	cristal.material = m
	var b := MeshInstance3D.new()
	b.mesh = cristal
	b.position = Vector3(0, 3.25, 0.4)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_techo.add_child(b)


func _poste() -> void:
	var p := _pieza("poste", Vector3(5.6, 0, 2.4))
	var planta: Vector3 = modulo.donde_planta()
	var gente: Vector3 = modulo.donde_gente()
	_flecha(p, 2.95, planta - global_position, Rect2(0, 104, 400, 100))
	_flecha(p, 2.5, gente - global_position, Rect2(0, 208, 400, 100))
	_flecha(p, 2.05, (planta - global_position).rotated(Vector3.UP, 2.2), Rect2(0, 312, 400, 100)).rotation.z = -0.16  # el pan: ni idea
	_cosa(p, Vector3(0, 0, 0.35), func(): return "read the signpost", func():
		var frase: String = Datos.LETRERO[0] % maxi(1, roundi(planta.distance_to(global_position) / 1000.0))
		_decir("letrero", [frase] + Datos.LETRERO.slice(1)))


func _flecha(p: Node3D, y: float, hacia: Vector3, px: Rect2) -> Node3D:
	var f := _pieza("flecha", Vector3(0, y, 0), atan2(-hacia.z, hacia.x), p)
	_letras(f, px, Vector2(1.18, 0.295), Vector3(0.56, 0, 0.0245))
	_letras(f, px, Vector2(1.18, 0.295), Vector3(0.56, 0, -0.0245), PI)
	return f


func _buzon() -> void:
	var b := _pieza("buzon", Vector3(4.2, 0, 1.7), -0.25)
	_letras(b, Rect2(0, 508, 400, 80), Vector2(0.4, 0.08), Vector3(0, 1.36, 0.2)).visible = false
	_sobres = _pieza("sobres", Vector3.ZERO, 0.0, b)
	_puerta = _pieza("buzon_puerta", Vector3(-0.23, 1.12, 0.17), 0.0, b)
	_cosa(b, Vector3(0, 0, 0.45), func(): return "check the mailbox" if buzon_abierto else "open the mailbox", _abrir_buzon)


func _abrir_buzon() -> void:
	var b := _puerta.global_position
	if buzon_abierto:
		sonar("buzon", b, -6.0)
		_decir("buzon", Datos.BUZON_VACIO)
		return
	buzon_abierto = true
	sonar("buzon", b)
	mundo.energia_mundo.ruido(b, 9.0)
	var t := create_tween()
	t.tween_property(_puerta, "rotation:y", deg_to_rad(-118), 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(func():
		sonar("papel", b)
		_sobres.visible = false
		_leer(modulo.carta())
		modulo.cumplir("carta"))


func _telefono() -> void:
	var t := _pieza("telefono", Vector3(-7.4, 0, 0.4), 0.35)
	_letras(t, Rect2(0, 424, 400, 76), Vector2(0.7, 0.133), Vector3(0, 2.12, 0.455))
	_cosa(t, Vector3(0, 0, 0.6), func(): return "call the Committee", func():
		if _voz.playing:
			return
		sonar("telefono", t.global_position + Vector3(0, 1.5, 0))
		get_tree().create_timer(2.6).timeout.connect(_decir.bind("telefono", Datos.TELEFONO)))


func _en_banco(grados: float, alto: float) -> Vector3:
	var a := deg_to_rad(grados)
	return Vector3(sin(a) * R_ASIENTO, alto, 1.7 - cos(a) * R_ASIENTO)


func _gente() -> void:
	var a := deg_to_rad(ASIENTO_CIUDADANO)
	var c := _pieza("ciudadano", _en_banco(ASIENTO_CIUDADANO, 0.63), -a)
	var papel := _letras(c, Rect2(0, 600, 200, 140), Vector2(0.17, 0.12), Vector3(0, 0.125, 0.43))
	papel.rotation.x = deg_to_rad(-58)
	_cosa(self, _en_banco(ASIENTO_CIUDADANO, 0.0) + Vector3(0.1, 0, 0.5), func(): return "ask how long he has waited", func():
		sonar("papel", c.global_position, -8.0)
		_decir("ciudadano", Datos.CIUDADANO), 0.1)
	var m := _pieza("maleta", Vector3(-1.95, 0.16, 0.1), 0.5)
	_tapa = _pieza("maleta_tapa", Vector3(0, 0.2, -0.2), 0.0, m)
	_cosa(m, Vector3(0, 0, 0.1), func(): return "" if maleta_abierta else "open the suitcase", _abrir_maleta)


func _abrir_maleta() -> void:
	maleta_abierta = true
	sonar("maleta", _tapa.global_position)
	create_tween().tween_property(_tapa, "rotation:x", deg_to_rad(-108), 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var cosas: Array = Datos.REGALO.duplicate()
	if load("res://scripts/3d/campana/decretos.gd").invierno():
		cosas.append_array(Datos.REGALO_FRIO)
	await get_tree().create_timer(0.7).timeout
	var nombres := []
	for c in cosas:
		if not mundo.OBJETOS.has(c[0]):
			continue
		var metidos: int = mundo.recoger(c[0], c[1])
		if metidos < c[1]:
			mundo.soltar_en_suelo(c[0], c[1] - metidos)
		nombres.append(String(mundo.OBJETOS[c[0]]["nombre"]).to_lower())
	mundo.mostrar_mensaje("The suitcase: %s. It belonged to everyone." % ", ".join(nombres), 4.0, "botin")


# ---------------------------------------------------------------- lo que pasa

func _decir(que: String, frases: Array) -> void:
	_turno[que] = _turno.get(que, -1) + 1
	mundo.mostrar_mensaje(frases[_turno[que] % frases.size()], 4.5, "voz")


func _leer(nota: Array) -> void:
	var l := CanvasLayer.new()
	l.set_script(Lectura)
	l.mundo = mundo
	l.nota = [nota[0], nota[1], "maquina"]
	mundo.add_child(l)


func sentarse(callado := false) -> void:
	var muebles: Node = mundo.modulo("muebles")
	if not callado:
		sonar("banco_%d" % randi_range(1, 2), _banco.global_position)
		_decir("banco", Datos.BANCO)
	if muebles == null or muebles.sentado_en or not mundo.jugador.puede_moverse:
		return
	muebles.sentar_en(_banco, asiento())


## La cadera de quien se sienta (las personas miran a -Z).
func asiento() -> Transform3D:
	var a := deg_to_rad(ASIENTO_JUGADOR)
	return global_transform * Transform3D(Basis(Vector3.UP, PI - a), _en_banco(ASIENTO_JUGADOR, 0.73))


## Delante del banco, de pie.
func de_pie() -> Vector3:
	return global_transform * (_en_banco(ASIENTO_JUGADOR, 0.16) + Vector3(-0.15, 0, 0.75))


func guardar() -> Dictionary:
	return {"buzon": buzon_abierto, "maleta": maleta_abierta}


func cargar(d: Dictionary) -> void:
	buzon_abierto = d.get("buzon", false)
	maleta_abierta = d.get("maleta", false)
	if buzon_abierto:
		_puerta.rotation.y = deg_to_rad(-118)
		_sobres.visible = false
	if maleta_abierta:
		_tapa.rotation.x = deg_to_rad(-108)
