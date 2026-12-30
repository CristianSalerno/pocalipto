extends CanvasLayer
## LO QUE SE LLEVA PUESTO: el exoesqueleto y la mochila cohete. Tiene batería y calor. Vuelve solo a la mochila.
## La mochila cohete se engancha en jugador_3d.gd (_pegar_al_suelo) como "vuelo".

const Fichas = preload("res://datos/legendarios.gd")
const Estilo = preload("res://scripts/menus/estilo_menu.gd")
const DURA := {"leg_exo": 240.0, "leg_cohete": 45.0}
const TOPE := 40.0  # metros sobre el suelo
const SUBE := 7.0  # m/s

var modulo: Node3D
var mundo: Node3D
var clave := ""
var resta := 0.0
var calor := 0.0
var cortado := 0.0  # segundos que le quedan parado por calor
var vy := 0.0
var volando := false
var _empuja := false
var _modelo: Node3D
var _lienzo := Control.new()
var _llama: GPUParticles3D
var _ruido := 0.0
var _golpe_antes := 0.0
var _r := 0.0  # segundos con R apretada
var _tecla := ""


func configurar(el_modulo: Node3D, la_clave: String, cuanto: float) -> void:
	modulo = el_modulo
	mundo = modulo.mundo
	clave = la_clave
	resta = cuanto
	layer = 3
	_tecla = Fichas.tecla_r()
	_lienzo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.draw.connect(_dibujar)
	add_child(_lienzo)
	var j: Node3D = mundo.jugador
	_modelo = colgar(load(ruta(clave)), j.modelo, clave)
	if clave == "leg_cohete":
		j.vuelo = self
		_llama = poner_llama(_modelo)
	else:
		_exo(j, 0.0)
		_kilos()


static func ruta(la_clave: String) -> String:
	return "res://assets/legendarios/%s.glb" % Fichas.FICHAS[la_clave]["modelo"]


## Se lo cuelga a un muñeco: el tuyo o el de otro jugador (red/legendario_ajeno.gd).
static func colgar(escena: PackedScene, muneco: Node3D, la_clave: String) -> Node3D:
	var n: Node3D = escena.instantiate()
	muneco.add_child(n)
	n.position = Vector3(0, 0.85, 0.2) if la_clave == "leg_cohete" else Vector3(0, 0.05, 0.03)
	return n


## ¿Está echando fuego? (viaja por la red)
func encendido() -> bool:
	return _empuja


static func poner_llama(mochila: Node3D) -> GPUParticles3D:
	var llama := GPUParticles3D.new()
	llama.amount = 40
	llama.lifetime = 0.35
	llama.emitting = false
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.DOWN
	m.spread = 9.0
	m.initial_velocity_min = 5.0
	m.initial_velocity_max = 8.0
	m.gravity = Vector3.ZERO
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.13, 0.01, 0.02)
	m.scale_min = 0.8
	m.scale_max = 1.3
	var encoge := Curve.new()
	encoge.add_point(Vector2(0, 1))
	encoge.add_point(Vector2(1, 0.25))
	var tam := CurveTexture.new()
	tam.curve = encoge
	m.scale_curve = tam
	m.color_ramp = _rampa([0.0, 0.25, 0.7, 1.0],
		[Color(1, 0.95, 0.7), Color(1, 0.65, 0.2), Color(0.85, 0.2, 0.05, 0.7), Color(0.3, 0.1, 0.05, 0)], false)
	llama.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.3, 0.3)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _rampa([0.0, 0.35, 1.0], [Color.WHITE, Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)], true)
	q.material = mat
	llama.draw_pass_1 = q
	mochila.add_child(llama)
	llama.position = Vector3(0, 0.03, -0.055)
	return llama


## Un degradado hecho textura: redondo (la mancha de la llama) o en tira (sus colores según envejece).
static func _rampa(donde: Array, colores: Array, redondo: bool) -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(donde)
	g.colors = PackedColorArray(colores)
	if not redondo:
		var tira := GradientTexture1D.new()
		tira.gradient = g
		return tira
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 64
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


func _exit_tree() -> void:
	_desenganchar()


## Se saca: el jugador vuelve a ser el de siempre.
func soltar() -> void:
	_desenganchar()
	_kilos()
	queue_free()


func _desenganchar() -> void:
	set_process(false)
	var j = mundo.jugador
	if is_instance_valid(j):
		if j.vuelo == self:
			j.vuelo = null
		j.efectos.erase("legendario")
	if is_instance_valid(_modelo):
		_modelo.queue_free()


func _kilos() -> void:
	var e: Node = mundo.modulo("equipo")
	if e != null:
		e._limites()


## (jugador_3d) Lleva la altura mientras se vuela. false = que siga la caída de siempre.
func volar(j: Node3D, h: float, delta: float) -> bool:
	if j.suelo_y < -1.0 or j.trepando != null:
		vy = 0.0
		volando = false
		_empuja = false
		return false
	var alto: float = j.global_position.y - h
	_empuja = Input.is_action_pressed("rodar") and j.puede_moverse and cortado <= 0.0 and resta > 0.0
	if not volando:
		if not _empuja:
			return false
		volando = true
		vy = j._cae_vy
	if _empuja:
		vy = move_toward(vy, SUBE * clampf((TOPE - alto) / 6.0, -0.5, 1.0), 20.0 * delta)
	else:
		vy = maxf(vy - 12.0 * delta, -24.0)
	j._cae_vy = 0.0
	j.global_position.y = maxf(h, j.global_position.y + vy * delta)
	if j.global_position.y <= h and vy <= 0.0:
		volando = false
		var golpe := vy * vy / 34.0  # (los metros de caída que darían esa velocidad)
		vy = 0.0
		if MundoVivo.techos != null:
			MundoVivo.techos.al_caer(j, golpe)
	return true


func _process(delta: float) -> void:
	var j: Node3D = mundo.jugador
	if mundo.supervivencia.esta_muerto:
		modulo.quitarse()
		return
	if _leer_r(j, delta):
		return
	cortado = maxf(0.0, cortado - delta)
	_ruido -= delta
	if clave == "leg_exo":
		_exo(j, delta)
	else:
		_cohete(j, delta)
	if calor >= 1.0 and cortado <= 0.0:
		cortado = 6.0 if clave == "leg_exo" else 3.0
		calor = 0.7
		mundo.efectos.sonar("arranque_falla", j.global_position + Vector3.UP, 1.0, 0.8)
		mundo.mostrar_mensaje("Overheated! The Party is very disappointed.", 2.5)
	_lienzo.queue_redraw()
	if resta <= 0.0 and not volando:
		mundo.mostrar_mensaje("%s is out of power. Back in the bag." % String(Fichas.FICHAS[clave]["titulo"]).capitalize(), 3.0)
		modulo.quitarse()


func _exo(j: Node3D, delta: float) -> void:
	resta -= delta
	var v := Vector2(j.velocity.x, j.velocity.z).length()
	calor = clampf(calor + (0.045 if v > 3.2 else -0.06) * delta, 0.0, 1.0)
	if j.tiempo_golpe > _golpe_antes + 0.05:
		calor = minf(1.0, calor + 0.09)
		mundo.efectos.sonar("roce_metal", j.global_position + Vector3.UP, 0.7, 0.7)
	_golpe_antes = j.tiempo_golpe
	j.efectos["legendario"] = {"vel": 0.6, "golpe": 1.0, "carga": 3.0} if cortado > 0.0 \
			else {"vel": 1.35, "correr": 1.15, "golpe": 3.0, "ruido": 1.5, "carga": 3.0}


func _cohete(j: Node3D, delta: float) -> void:
	if _empuja:
		resta -= delta
	calor = clampf(calor + (0.16 if _empuja else -0.3) * delta, 0.0, 1.0)
	_llama.emitting = _empuja
	if volando:
		j.efectos["legendario"] = {"vel": 1.7}
	else:
		j.efectos.erase("legendario")
	if _empuja and _ruido <= 0.0:
		_ruido = 0.6
		mundo.efectos.sonar("nafta_prende", j.global_position, 0.9, 0.7)
		mundo.energia_mundo.ruido(j.global_position, 40.0)


## R: un toque suelta calor; mantenerla (sin volar) se lo saca. true = ya no lo llevas.
func _leer_r(j: Node3D, delta: float) -> bool:
	if not j.puede_moverse:
		_r = 0.0
		return false
	if Input.is_action_pressed("reparar"):
		_r += delta
		if _r >= 1.1 and not volando:
			modulo.quitarse()
			return true
	elif _r > 0.0:
		if _r < 0.4:
			ventilar()
		_r = 0.0
	return false


## R: soltar el calor a mano (hay que quedarse quieto).
func ventilar() -> void:
	var j: Node3D = mundo.jugador
	if volando or Vector2(j.velocity.x, j.velocity.z).length() > 0.5:
		mundo.mostrar_mensaje("Stand still to vent the heat", 1.5)
		return
	calor = maxf(0.0, calor - 0.35)
	mundo.efectos.sonar("mueble_chapa_abre", mundo.jugador.global_position + Vector3.UP, 0.7, 1.5)
	mundo.efectos.polvo(mundo.jugador.global_position + Vector3.UP * 1.4, 0.5, Color(0.7, 0.7, 0.7))


func _dibujar() -> void:
	var t := _lienzo.size
	var o := Vector2(t.x * 0.5 - 150, t.y - 182)  # por encima de la barra de teclas
	var fuente: Font = Estilo.FUENTE_TITULO
	_lienzo.draw_rect(Rect2(o - Vector2(12, 26), Vector2(324, 98)), Color(0.06, 0.05, 0.04, 0.72))
	_lienzo.draw_string(fuente, o + Vector2(0, -6), Fichas.FICHAS[clave]["titulo"], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Estilo.COLOR_CREMA)
	_barra(o + Vector2(0, 6), "FUEL" if clave == "leg_cohete" else "POWER", clampf(resta / DURA[clave], 0, 1), Color("7fb35a"))
	var rojo := Color("d8452e") if calor > 0.7 or cortado > 0.0 else Color("d99a3a")
	_barra(o + Vector2(0, 28), "COOLING" if cortado > 0.0 else "HEAT", calor, rojo)
	var pista := "%s vent heat  ·  hold %s: take off" % [_tecla, _tecla]
	_lienzo.draw_string(Estilo.FUENTE_TITULO, o + Vector2(0, 63), pista, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(Estilo.COLOR_CREMA, 0.75))


func _barra(o: Vector2, texto: String, k: float, color: Color) -> void:
	_lienzo.draw_string(Estilo.FUENTE_TITULO, o + Vector2(0, 13), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Estilo.COLOR_CREMA)
	_lienzo.draw_rect(Rect2(o + Vector2(84, 2), Vector2(216, 12)), Color(0, 0, 0, 0.6))
	_lienzo.draw_rect(Rect2(o + Vector2(84, 2), Vector2(216 * k, 12)), color)
