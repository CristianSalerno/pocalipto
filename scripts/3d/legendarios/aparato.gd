extends Node3D
## UN OBJETO LEGENDARIO APOYADO EN EL SUELO. E abre su panel (panel_aparato.gd), R lo vuelve a guardar en la mochila.
## Lo que lleva hecho (paso, datos, usos que le quedan) está en "estado", que es del módulo: si lo guardas a medias,
## sigue por donde ibas.

const Fichas = preload("res://datos/legendarios.gd")
const DatosObjetos = preload("res://datos/objetos.gd")
const Panel_ = preload("res://scripts/3d/legendarios/panel_aparato.gd")
const ALCANCE := 2.1

var mundo: Node3D
var modulo: Node3D
var clave := ""
var ficha: Dictionary
var estado: Dictionary
var panel: CanvasLayer
var de_otro := false  # lo apoyó otro jugador: se ve, pero no se toca
var modelo: Node3D
var _piezas := {}
var _t := 0.0
var _bombeo := 0.0
var _giro := 0.0
var _nota := 0.0


func configurar(el_modulo: Node3D, la_clave: String, el_estado: Dictionary) -> void:
	modulo = el_modulo
	mundo = modulo.mundo
	clave = la_clave
	estado = el_estado
	ficha = Fichas.FICHAS[clave]
	modelo = load("res://assets/legendarios/%s.glb" % ficha["modelo"]).instantiate()
	add_child(modelo)
	for n in modelo.find_children("*", "Node3D", true, false):
		_piezas[String(n.name)] = [n, n.transform]
	var cuerpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(0.55, 1.0, 0.5)
	forma.position.y = 0.5
	cuerpo.add_child(forma)
	add_child(cuerpo)


func _ready() -> void:
	if not de_otro:
		add_to_group("interactuables")


func distancia_uso(p: Vector3) -> float:
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	return INF if d > ALCANCE or absf(p.y - global_position.y) > 1.8 or panel != null else maxf(d - 0.6, 0.0)


func gastado_hoy() -> bool:
	return ficha.get("diario", false) and int(estado.get("dia", -1)) == int(mundo.reloj.dia)


func texto_accion() -> String:
	if gastado_hoy():
		return "%s: out of range until tomorrow  ·  %s pack up" % [_nombre(), Fichas.tecla_r()]
	var usos := "" if int(ficha["cargas"]) == 0 else "  (%d left)" % int(estado["cargas"])
	return "Operate %s%s  ·  %s pack up" % [_nombre(), usos, Fichas.tecla_r()]


func _nombre() -> String:
	return DatosObjetos.OBJETOS[clave]["nombre"]


func usar(_m: Node3D) -> void:
	if gastado_hoy():
		mundo.mostrar_mensaje("The satellite is on its lunch break. Come back tomorrow.", 3.0)
		return
	if panel != null:
		return
	mundo._guardar_celular()
	panel = Panel_.new()
	mundo.add_child(panel)
	panel.abrir(mundo, self)


func usar_segundo(_m: Node3D) -> bool:
	if panel != null:
		return false
	modulo.recoger(self)
	return true


# ---------------------------------------------------------------- lo que le pide el panel

func al_avanzar() -> void:
	mundo.efectos.sonar("roce_metal", global_position + Vector3.UP * 0.6, 0.5, 1.2)


func lanzar() -> void:
	modulo.lanzar(self)


func fallar() -> void:
	var p := global_position + Vector3.UP * 0.8
	var dano := float(ficha["fallo"])
	mundo.efectos.sonar("arranque_falla" if dano > 0.0 else "golpe_seco", p, 0.8, 1.1)
	if dano > 0.0:
		mundo.efectos.chispas(p, Vector3.UP, 0.7)
		mundo.jugador_herido(dano, global_position, "chispa")
	mundo.energia_mundo.ruido(global_position, 22.0)
	if clave == "leg_samovar":
		modulo.difundir("fuga", global_position, {})


func mover(que: String, v := 0.0) -> void:
	match que:
		"bombear":
			_bombeo = 1.0
			mundo.efectos.sonar("mueble_resorte", global_position, 0.35, 0.8)
		"girar":
			_giro = v
		"llaves":
			_poner("LlaveA", Vector3.UP, v * PI * 0.5)
			_poner("LlaveB", Vector3.UP, -v * PI * 0.5)


func nota(i: int) -> void:
	_nota = 1.0
	if clave == "leg_acordeon":
		if i >= 0:
			mundo.efectos.sonar("balalaika_%d" % (i + 1), global_position + Vector3.UP * 0.5, 1.0, 1.0)
		else:
			mundo.efectos.sonar("roce_metal", global_position, 0.8, 0.6)


func _poner(pieza: String, eje: Vector3, angulo: float) -> void:
	if _piezas.has(pieza):
		var base: Transform3D = _piezas[pieza][1]
		_piezas[pieza][0].transform = Transform3D(base.basis * Basis(eje, angulo), base.origin)


func _correr(pieza: String, d: Vector3) -> void:
	if _piezas.has(pieza):
		_piezas[pieza][0].transform = Transform3D(_piezas[pieza][1].basis, _piezas[pieza][1].origin + d)


func _process(delta: float) -> void:
	if mundo.jugador == null or global_position.distance_squared_to(mundo.jugador.global_position) > 3600.0:
		return
	_t += delta
	_bombeo = move_toward(_bombeo, 0.0, delta * 5.0)
	_nota = move_toward(_nota, 0.0, delta * 3.0)
	var k := float(estado["paso"]) / float(ficha["pasos"].size())
	_poner("Aguja", Vector3.BACK, -k * 1.6 + sin(_t * 31.0) * 0.05 * (0.3 + k))
	if _piezas.has("Luz"):
		_piezas["Luz"][0].visible = fmod(_t, 1.6 - k * 1.3) < (1.6 - k * 1.3) * 0.6
	_correr("Bomba", Vector3.DOWN * 0.13 * _bombeo)
	_poner("Molinete", Vector3.UP, _t * 1.5)
	_poner("Perilla", Vector3.BACK, _giro * TAU)
	_poner("Plato", Vector3.UP, (_giro - 0.5) * TAU if clave == "leg_sputnik" else 0.0)
	_poner("Manivela", Vector3.RIGHT, _t * (6.0 if panel != null and _nota > 0.0 else 0.0))
	for i in 3:
		_correr("Barra%d" % (i + 1), Vector3.UP * (0.03 + 0.03 * sin(_t * 1.7 + i * 2.1)) * k)
	if clave == "leg_acordeon" and _piezas.has("Fuelle"):
		var abre := 1.0 + 0.45 * _nota
		var b: Transform3D = _piezas["Fuelle"][1]
		_piezas["Fuelle"][0].transform = Transform3D(b.basis.scaled_local(Vector3(abre, 1, 1)), b.origin)
		_correr("CajaI", Vector3.RIGHT * 0.1 * _nota)
		_correr("CajaD", Vector3.LEFT * 0.1 * _nota)


func _exit_tree() -> void:
	if is_instance_valid(panel):
		panel.queue_free()
