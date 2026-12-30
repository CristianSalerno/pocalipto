extends Node3D
## UN LUGAR LEGENDARIO en la punta de su cerro: la estructura, la escalera, el cofre arriba, la baliza roja que se ve
## de lejos y los infectados que lo cuidan. El modelo solo existe si hay alguien cerca.

const Cofre = preload("res://scripts/3d/legendarios/cofre.gd")
const PuntoUso = preload("res://scripts/3d/techos/punto_uso.gd")
const Trepar = preload("res://scripts/3d/techos/trepar.gd")
const Zona = preload("res://scripts/3d/legendarios/zona_suelta.gd")
const CERCA := 280.0
const LEJOS := 2500.0
const GUARDIA := 90.0

## piso = altura de la plataforma · rect = la plataforma (x, z) · centro = lo que hay en medio y no se pisa
const TIPOS := {
	"torre": {"nombre": "PEOPLE'S ANTENNA", "piso": 18.0, "rect": Rect2(-2.3, -2.3, 4.6, 4.6), "escala": 2.42,
		"baliza": Vector3(0, 30.05, 0), "cofre": Vector3(0, 18, -1.6), "giro": 0.0},
	"tanque": {"nombre": "WATER TOWER No. 5", "piso": 14.0, "rect": Rect2(-3.7, -3.7, 7.4, 7.4), "escala": 3.82,
		"baliza": Vector3(0, 19.95, 0), "cofre": Vector3(0, 14, -3), "giro": PI},
	"puno": {"nombre": "THE FIST OF LABOUR", "piso": 16.0, "rect": Rect2(-1.95, -1.55, 3.9, 3.17), "escala": 2.55,
		"baliza": Vector3(-1.9, 17.12, -1.5), "cofre": Vector3(0, 16, -0.9), "giro": 0.0},
	"trampolin": {"nombre": "OLYMPIC SKI JUMP 1980", "piso": 22.0, "rect": Rect2(-2.5, -2.1, 5.0, 4.9), "escala": 2.98,
		"baliza": Vector3(0, 25.75, 0), "cofre": Vector3(-1.6, 22, 1.0), "giro": PI / 2},
	"capsula": {"nombre": "THE COSMONAUT CAME BACK", "piso": -1.0, "rect": Rect2(), "escala": 0.0,
		"baliza": Vector3(0, 2.42, -0.35), "cofre": Vector3(0, 0, 3.6), "giro": 0.0},
}
const PISTA := [[-2.1, 22.0], [-4.0, 21.2], [-7.0, 18.7], [-11.0, 15.0], [-15.0, 11.6], [-19.0, 8.7], [-23.0, 6.5],
	[-27.0, 5.0], [-31.0, 4.2], [-35.0, 4.0]]

static var _mat_baliza: StandardMaterial3D
static var _malla_baliza: QuadMesh

var modulo: Node3D
var mundo: Node3D
var numero := 0
var clave := ""  # el objeto que guarda
var tipo := ""
var d: Dictionary
var cofre: Node3D
var edificio: Node3D  # (lo pide trepar.gd)
var _modelo: Node3D
var _baliza: MeshInstance3D
var _luz: OmniLight3D
var _t := 0.0
var _mirar := 0.0
var _lejos := INF
var _guardia := false
var _saludado := false
var _pidiendo := false


func configurar(el_modulo: Node3D, n: int, la_clave: String, el_tipo: String) -> void:
	modulo = el_modulo
	mundo = modulo.mundo
	numero = n
	clave = la_clave
	tipo = el_tipo
	d = TIPOS[tipo]
	edificio = self
	_t = n * 0.37


func _ready() -> void:
	_poner_baliza()
	if tipo == "capsula":
		var z: Node3D = Zona.new()
		z.clase = "capsula"
		z.radio = 16.0
		z.fuerza = 1.2
		add_child(z)


func _poner_baliza() -> void:
	if _mat_baliza == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 0.75, 0.6, 1))
		g.add_point(0.18, Color(1, 0.12, 0.06, 0.95))
		g.set_color(g.get_point_count() - 1, Color(1, 0.02, 0.0, 0))
		var tx := GradientTexture2D.new()
		tx.gradient = g
		tx.fill = GradientTexture2D.FILL_RADIAL
		tx.fill_from = Vector2(0.5, 0.5)
		tx.fill_to = Vector2(1.0, 0.5)
		_mat_baliza = StandardMaterial3D.new()
		_mat_baliza.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_baliza.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_baliza.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_mat_baliza.billboard_keep_scale = true
		_mat_baliza.disable_fog = true
		_mat_baliza.albedo_texture = tx
		_malla_baliza = QuadMesh.new()
		_malla_baliza.size = Vector2(1.6, 1.6)
		_malla_baliza.material = _mat_baliza
	_baliza = MeshInstance3D.new()
	_baliza.mesh = _malla_baliza
	_baliza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_baliza.position = d["baliza"]
	add_child(_baliza)


func _process(delta: float) -> void:
	_t += delta
	_mirar -= delta
	if _mirar <= 0.0:
		_mirar = 0.5
		_revisar()
	_baliza.visible = _lejos < LEJOS and fmod(_t, 2.0) < 0.9
	if _luz != null:
		_luz.visible = _baliza.visible


func _revisar() -> void:
	var p: Vector3 = mundo.jugador.global_position
	_lejos = Vector2(p.x - global_position.x, p.z - global_position.z).length()
	_baliza.scale = Vector3.ONE * maxf(1.0, _lejos / 150.0)
	if _lejos < CERCA and _modelo == null and not _pidiendo:
		_pidiendo = true
		Reparto.encargar(_armar, Reparto.por_distancia(Reparto.NORMAL, global_position, mundo.jugador))
	elif _lejos > CERCA + 60.0 and _modelo != null:
		_modelo.queue_free()
		_modelo = null
		_luz = null
		cofre = null
	if _lejos < 60.0 and not _saludado and not modulo.abierto(numero):
		_saludado = true
		mundo.hud.rotulo(d["nombre"], "Something legendary is up there", 4.0)
	if not _guardia and not Red.es_cliente() and _alguien_cerca() and not modulo.abierto(numero):
		_guardia = true
		for i in (5 if tipo == "capsula" else 4):
			Reparto.encargar(_guardian.bind(i), Reparto.por_distancia(Reparto.NORMAL, global_position, mundo.jugador))


func _alguien_cerca() -> bool:
	if _lejos < GUARDIA:
		return true
	for r in Red.remotos.values():
		if is_instance_valid(r) and r.global_position.distance_to(global_position) < GUARDIA:
			return true
	return false


func _guardian(i: int) -> void:
	var a := i * TAU / 4.0 + 0.6
	var p := global_position + Vector3(cos(a), 0, sin(a)) * (7.0 + i % 2 * 2.0)
	p.y = MundoVivo.altura(p)
	mundo.crear_enemigo(p, tipo == "capsula")


func _armar() -> void:
	_pidiendo = false
	if _modelo != null or not is_inside_tree():
		return
	_modelo = load("res://assets/legendarios/%s.glb" % tipo).instantiate()
	add_child(_modelo)
	if tipo == "capsula":
		var tela := _modelo.find_child("Tela*", true, false) as MeshInstance3D
		if tela != null:
			for i in tela.mesh.get_surface_count():
				var m := tela.mesh.surface_get_material(i) as BaseMaterial3D
				if m != null:
					m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1, 0.15, 0.08)
	_luz.light_energy = 3.0
	_luz.omni_range = 12.0
	_luz.position = d["baliza"] + Vector3(0, 0.3, 0.3)
	_modelo.add_child(_luz)
	cofre = Cofre.new()
	cofre.configurar(self)
	cofre.position = d["cofre"]
	cofre.rotation.y = d["giro"]
	_modelo.add_child(cofre)
	if d["escala"] > 0.0:
		_poner_escalera()


func _poner_escalera() -> void:
	var z: float = d["escala"]
	var e := {"pie": Vector3(0, 0, z), "cima": Vector3(0, d["piso"], z), "salida": Vector3(0, d["piso"], z - 0.95),
		"n": Vector3(0, 0, 1), "paso": -1, "tipo": "metal"}
	for arriba in [false, true]:
		var q: Node3D = PuntoUso.new()
		q.position = e["salida"] if arriba else e["pie"] + Vector3(0, 0, 0.4)
		var dice: String = "Climb down the ladder" if arriba else "Climb the ladder"
		q.texto = func() -> String: return "" if mundo.jugador.trepando != null else dice
		q.al_usar = func() -> void: Trepar.agarrar(mundo.jugador, self, e, arriba)
		_modelo.add_child(q)


## (trepar.gd) Aquí no hay trampillas.
func abrir_para(_paso: int, _por_fuera := false) -> bool:
	return true


## La altura de lo que se pisa de la estructura, en el mundo. -INF = nada, o estás debajo.
func altura(p: Vector3) -> float:
	if d["piso"] < 0.0:
		return -INF
	var q := to_local(p)
	var y := -INF
	if (d["rect"] as Rect2).has_point(Vector2(q.x, q.z)):
		y = d["piso"]
	elif tipo == "trampolin" and absf(q.x) < 1.75 and q.z <= -2.1 and q.z > -35.0:
		for i in PISTA.size() - 1:
			if q.z > PISTA[i + 1][0]:
				y = remap(q.z, PISTA[i][0], PISTA[i + 1][0], PISTA[i][1], PISTA[i + 1][1])
				break
	return -INF if q.y < y - 1.2 else y + global_position.y
