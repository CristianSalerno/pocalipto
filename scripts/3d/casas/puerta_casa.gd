extends "res://scripts/3d/puerta_3d.gd"
## PUERTA DE UNA CASA NUEVA: funciona igual que las del barrio (se abre con E, se rompe a golpes),
## pero con hoja de Blender y puesta donde diga el edificio (también en los pisos de arriba).

const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")
const Malla = preload("res://scripts/3d/casas/malla_casa.gd")
const Huecos = preload("res://datos/huecos.gd")

var modelo_hoja := "puerta_madera"
var tinte := Color.WHITE
var edificio: Node3D
var clase := {}  # datos/huecos.gd PUERTAS (vacío = una puerta de las de siempre)
var traba := ""  # datos/huecos.gd TRABAS: no se abre hasta quitarla
var espejo := false  # bisagra a la derecha (la otra hoja de una puerta doble)
var pareja: Node3D  # la otra hoja: se abren juntas
var _adorno: MeshInstance3D  # la cadena o las tablas
var _lista := false

static var _hojas := {}


func _ready() -> void:
	super()
	salud = vida()
	if espejo:
		bisagra.position.x = 0.5
		hoja.position.x = -0.5
		if clase.get("modelo", "") == "puerta_vidrio":
			hoja.rotation.y = PI
	if clase.get("se_ve", false):
		collision_layer = 16  # como un cristal: para el paso, no la vista
	if traba != "" and Huecos.TRABAS[traba].has("pieza"):
		_adorno = MeshInstance3D.new()
		_adorno.mesh = Mat.pieza(Huecos.TRABAS[traba]["pieza"])
		_adorno.visibility_range_end = 60.0
		add_child(_adorno)
	cambiada.connect(_sonar)
	cambiada.connect(_con_la_otra)
	_lista = true


func vida() -> float:
	return clase.get("vida", VIDA)


func _process(delta: float) -> void:
	var k := 1.0 - exp(-float(clase.get("giro", VELOCIDAD_GIRO)) * delta)
	if clase.get("corre", false):  # se pliega contra la jamba
		var ancho := lerpf(bisagra.scale.x, 0.14 if abierta else 1.0, k)
		if absf(ancho - bisagra.scale.x) > 0.0005:
			bisagra.scale.x = ancho
		return
	bisagra.rotation.y = lerp_angle(bisagra.rotation.y, giro_abierta() if abierta else 0.0, k)


func giro_abierta() -> float:
	return PI / 2.0 if espejo else -PI / 2.0


## Abierta o cerrada de golpe, sin ruido (al montar la casa o al cargar la partida).
func poner(si: bool) -> void:
	if si:
		quitar_traba(false)
	abierta = si
	forma.disabled = si
	if clase.get("corre", false):
		bisagra.scale.x = 0.14 if si else 1.0
	else:
		bisagra.rotation.y = giro_abierta() if si else 0.0


func romper(con_animacion := true) -> void:
	quitar_traba(false)
	super(con_animacion)
	bisagra.scale.x = 1.0
	if espejo:
		bisagra.position.x = 0.5


func quitar_traba(avisar := true) -> void:
	if traba == "":
		return
	traba = ""
	if is_instance_valid(_adorno):
		_adorno.queue_free()
	if avisar and edificio != null:
		edificio.modulo.tocadas[edificio.indice] = true


## Las dos hojas de una puerta doble van siempre juntas.
func _con_la_otra(_p) -> void:
	if is_instance_valid(pareja) and not rota and not pareja.rota and pareja.abierta != abierta:
		pareja.alternar()


func alternar() -> void:
	quitar_traba(false)  # (la abre otro jugador, o un infectado con llave)
	super()


func texto_accion() -> String:
	if traba != "":
		return Huecos.TRABAS[traba]["texto"]
	if clase.has("tarda") and not atrancada:
		return "turn the wheel"
	return super()


func usar(principal) -> void:
	if traba != "":
		_forzar(principal)
	elif clase.has("tarda") and not atrancada:
		principal.empezar_tarea(self, "Turning the wheel...", clase["tarda"], func(): super.usar(principal))
	else:
		super(principal)


## Con alambre (callado), con herramienta (rápido y ruidoso) o a mano (lento y ruidoso). Los trámites, con sus papeles.
func _forzar(principal) -> void:
	var t: Dictionary = Huecos.TRABAS[traba]
	var cual := traba
	if t.has("pide"):
		for o in t["pide"]:
			if principal.mochila.cantidad(principal.mochila.datos_de_tipo(o)["nombre"]) <= 0:
				principal.mostrar_mensaje(t["mirar"], 3.5)
				return
		principal.mochila.quitar(principal.mochila.datos_de_tipo(t["pide"][0])["nombre"], 1)  # (el sello se lo queda uno)
		quitar_traba()
		principal.mostrar_mensaje(t["hecho"], 3.0)
		super.usar(principal)
		return
	var alambre: String = principal.mochila.datos_de_tipo("alambre")["nombre"]
	var con_alambre: bool = t.has("alambre") and principal.mochila.cantidad(alambre) > 0
	var hogar: Node = principal.modulo("hogar")
	var como := "alambre" if con_alambre else ("herramienta" if hogar and hogar.ventanas.con_herramienta() else "mano")
	principal.mostrar_mensaje(t["mirar"], 2.6)
	principal.empezar_tarea(self, "Picking the lock with wire..." if con_alambre else t["texto"] + "...", t[como][0], func():
		if traba != cual:
			return
		if con_alambre:
			principal.mochila.quitar(alambre, 1)
		quitar_traba()
		if t.has("deja"):
			principal._crear_objeto(t["deja"][0], principal.jugador.global_position + Vector3(0.4, 0.05, 0.2), t["deja"][1])
		principal.energia_mundo.ruido(global_position, t[como][1])
		SonidoVivo.emitir("casas/puerta_golpe", global_position + Vector3(0, 1.2, 0), &"Suspenso", -12.0 if con_alambre else 2.0, 1.2, 40.0)
		principal.mostrar_mensaje(t["hecho"], 3.0))
	principal.tarea["gesto"] = func():
		principal.jugador.gesto_mano = 0.4
		if not con_alambre:
			principal.energia_mundo.ruido(global_position, t[como][1] * 0.6)
			SonidoVivo.emitir("casas/puerta_golpe", global_position + Vector3(0, 1.2, 0), &"Suspenso", -5.0, randf_range(1.1, 1.3), 30.0)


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
		global_position + Vector3(0, 1.2, 0), &"Suspenso", 0.0, randf_range(0.93, 1.07) * (0.72 if clase.has("ruido") else 1.0), 30.0)
	if clase.has("ruido") and not rota and edificio.mundo.get("energia_mundo"):
		edificio.mundo.energia_mundo.ruido(global_position, clase["ruido"])


func recibir_dano(cantidad: float) -> void:
	if not rota:
		SonidoVivo.emitir("casas/puerta_golpe", global_position + Vector3(0, 1.2, 0), &"Suspenso", 2.0, randf_range(0.9, 1.1), 45.0)
	super(cantidad)
