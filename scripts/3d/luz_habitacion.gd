extends Node3D
## LUZ DE UNA HABITACIÓN: una lámpara colgada del techo y un interruptor en la pared,
## junto a la puerta. Con E junto al interruptor se enciende o se apaga.
## De noche, con la luz encendida, los infectados de fuera te ven desde más lejos.
## Este nodo está en el interruptor; la lámpara va aparte, en el centro de la habitación.

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const TECHO = preload("res://scripts/3d/techo_3d.gd")
const COLOR_LUZ := Color(1.0, 0.82, 0.58)  # luz cálida de bombilla

var casillas := {}  # casillas de la habitación (Vector2i -> true)
var clave := Vector2i.ZERO  # para guardar la partida
var pos_lampara := Vector3.ZERO
var alcance := 4.0
var con_sombras := true
var fuerza := 1.5  # cuánto alumbra
var cuidada := false  # casa donde vive gente: la bombilla nunca está rota ni parpadea
var otras: Array[Vector3] = []  # más lámparas con el mismo interruptor (salones grandes)
var luces_otras: Array[OmniLight3D] = []
var encendida := false
var palanca: MeshInstance3D
var bombilla: StandardMaterial3D
var luz: OmniLight3D
# Luces de terror (ver luces_terror.gd)
var rota := false  # la bombilla está fundida: solo suelta chispazos
var tocada := false  # el jugador ya usó el interruptor
var encendida_al_empezar := false  # la partida empezó con esta luz encendida


func configurar(p_casillas: Dictionary, p_clave: Vector2i, posicion: Vector3, giro: float, p_pos_lampara: Vector3, p_alcance: float, p_sombras: bool) -> void:
	casillas = p_casillas
	clave = p_clave
	position = posicion
	rotation.y = giro
	pos_lampara = p_pos_lampara
	alcance = p_alcance
	con_sombras = p_sombras


func _ready() -> void:
	add_to_group("interactuables")
	add_to_group("luces")
	# Interruptor: placa blanca con una palanquita
	_malla_quieta(self, "placa", func(n):
		Atrezo.caja(n, Vector3(0.08, 0.12, 0.015), Vector3(0, 0, 0), Atrezo.color(Color(0.88, 0.86, 0.8), 0.5)), 25.0)
	palanca = Atrezo.caja(self, Vector3(0.025, 0.045, 0.02), Vector3(0, 0, 0.014), Atrezo.color(Color(0.7, 0.68, 0.62), 0.5))
	_de_cerca(palanca, 25.0)

	bombilla = StandardMaterial3D.new()
	bombilla.albedo_color = Color(0.9, 0.88, 0.8)
	bombilla.emission = COLOR_LUZ
	# Lámpara en el centro de la habitación, colgando del techo
	luz = _colgar(pos_lampara, con_sombras)
	for p in otras:
		luces_otras.append(_colgar(p, false))
	_aplicar()


func _colgar(donde: Vector3, sombras: bool) -> OmniLight3D:
	var lampara := Node3D.new()
	lampara.top_level = true
	add_child(lampara)
	lampara.global_position = donde
	_malla_quieta(lampara, "pantalla", func(n):
		var metal := Atrezo.color(Color(0.25, 0.25, 0.27), 0.5, 0.6)
		Atrezo.cilindro(n, 0.006, 0.006, 0.25, Vector3(0, 2.875, 0), metal, Vector3.ZERO, 6)  # cable
		Atrezo.cilindro(n, 0.05, 0.2, 0.13, Vector3(0, 2.7, 0), metal), 45.0)  # pantalla
	_de_cerca(Atrezo.esfera(lampara, 0.05, Vector3(0, 2.63, 0), bombilla), 70.0)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 2.58, 0)
	l.light_color = COLOR_LUZ
	l.light_energy = fuerza
	l.omni_range = alcance
	l.omni_attenuation = 1.1
	l.shadow_enabled = sombras
	Atrezo.luz_cercana(l, 35.0, 18.0)
	l.light_cull_mask &= ~TECHO.CAPA_TEJADO  # está pegada al techo: si no, salpica el tejado por fuera
	lampara.add_child(l)
	return l


static var _quietas := {}  # nombre -> Mesh: la misma malla para todas las lámparas del mundo


# Lo que no se mueve: se arma una vez, se funde en una sola malla y la comparten todas las lámparas.
func _malla_quieta(padre: Node3D, nombre: String, armar: Callable, hasta: float) -> void:
	if not _quietas.has(nombre):
		var taller := Node3D.new()
		armar.call(taller)
		var st := SurfaceTool.new()
		var mat: Material = null
		for mi in taller.find_children("*", "MeshInstance3D", true, false):
			st.append_from(mi.mesh, 0, mi.transform)
			mat = mi.material_override if mi.material_override else mi.get_active_material(0)
		st.set_material(mat)
		_quietas[nombre] = st.commit()
		taller.free()
	var m := MeshInstance3D.new()
	m.mesh = _quietas[nombre]
	padre.add_child(m)
	_de_cerca(m, hasta)


func _de_cerca(m: MeshInstance3D, hasta: float) -> void:
	m.visibility_range_end = hasta
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func texto_accion() -> String:
	return "turn off the light" if encendida else "turn on the light"


func usar(_principal) -> void:
	tocada = true
	alternar()
	var ef := preload("res://scripts/3d/efectos_fisica.gd").de(self)
	if ef:
		ef.sonar("luz_clic", global_position, 0.8)
	Red.extra.hogar.decir("luz", "%d_%d" % [clave.x, clave.y], encendida, global_position)  # (online)


## La ha tocado otro jugador.
func poner_de_otro(si: bool) -> void:
	if si == encendida:
		return
	tocada = true
	alternar()
	var ef := preload("res://scripts/3d/efectos_fisica.gd").de(self)
	if ef:
		ef.sonar("luz_clic", global_position, 0.8)


func alternar() -> void:
	encendida = not encendida
	_aplicar()


func _aplicar() -> void:
	luz.visible = encendida
	for l in luces_otras:
		l.visible = encendida
	bombilla.emission_enabled = encendida
	bombilla.emission_energy_multiplier = 4.0 if encendida else 0.0
	palanca.rotation.x = -0.4 if encendida else 0.4  # la palanca sube o baja


## Brillo de la bombilla en este momento (lo pone luces_terror.gd: parpadeos y fallos).
## 1 = normal, 0 = apagada.
func brillo(f: float) -> void:
	if not encendida:
		return
	luz.light_energy = fuerza * f
	# (31/12) En un apagón, ni luz ni sombra que calcular
	luz.visible = f > 0.002 or not Ajustes.con_ahorro("luz_justa")
	for l in luces_otras:
		l.light_energy = fuerza * f
		l.light_color = luz.light_color
	bombilla.emission_energy_multiplier = 4.0 * f
