extends "res://scripts/3d/animales/animal_3d.gd"
## El perro de una ALDEA (AL-02): sentado en su puesto, mira quién llega, ladra a los infectados (y así avisa a toda
## la aldea), le gruñe a quien la traicionó y de noche aúlla. Se le puede acariciar. No huye nunca.
## No es una mascota: nadie se lo lleva. En compañía lo mueve el anfitrión y a los demás les llega como un animal más.

const HUELE := 22.0  # metros a los que nota un infectado

var aldea: Node3D
var frase := "Woof."
var _t_ladra := 0.0
var _t_aulla := 20.0
var _saludo_hecho := false
var _burbuja: Label3D
var _t_burbuja := 0.0


func _ready() -> void:
	add_to_group("interactuables")
	_burbuja = Label3D.new()
	_burbuja.position.y = 1.15
	_burbuja.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_burbuja.font_size = 34
	_burbuja.outline_size = 12
	_burbuja.pixel_size = 0.004
	_burbuja.modulate = Color(1, 1, 0.92)
	_burbuja.no_depth_test = true
	_burbuja.visible = false
	add_child(_burbuja)
	ha_muerto.connect(func(_a): _burbuja.visible = false)


func _decir() -> void:
	_burbuja.text = frase
	_burbuja.visible = true
	_t_burbuja = 2.0


func _pensar() -> void:
	if estado in ["muerto", "caido"]:
		return
	_t_ladra -= PIENSA
	_t_aulla -= PIENSA
	_t_burbuja -= PIENSA
	if _t_burbuja <= 0.0:
		_burbuja.visible = false
	var e := _infectado_cerca()
	if e:
		_parar()
		_ponerse_de_pie()
		_encarar(e.global_position)
		modelo.gestos.mira = e.global_position + Vector3.UP
		modelo.gestos.orejas = 1.0
		modelo.gestos.cola = 0.0
		if aldea:
			aldea.alarma = 4.0
		_ladrar(1, 4.0)
		return
	var d := global_position.distance_to(_j.global_position)
	modelo.gestos.mira = _j.global_position + Vector3(0, 1.4, 0) if d < 14.0 else null
	modelo.gestos.orejas = 0.6 if d < 14.0 else 0.0
	if aldea and aldea.hostil and d < 14.0:
		_ponerse_de_pie()
		_encarar(_j.global_position)
		modelo.gestos.cola = 0.0
		_ladrar(1, 1.0)
		return
	var amigos: bool = aldea != null and aldea.son_amigos()
	modelo.gestos.cola = 1.0 if amigos and d < 8.0 else 0.15
	modelo.gestos.jadeo = 0.7 if amigos and d < 8.0 else 0.0
	if d > 20.0:
		_saludo_hecho = false
	elif d < 5.0 and not _saludo_hecho:
		_saludo_hecho = true
		_ladrar(0, 0.0)
		return
	if _plano(global_position).distance_to(_plano(casa)) > 1.2:
		_ponerse_de_pie()
		_ir(casa, datos.anda)
		return
	_parar()
	if d < 9.0:
		_encarar(_j.global_position)
	if _t_aulla <= 0.0 and _de_noche():
		_t_aulla = _azar.randf_range(45.0, 120.0)
		_ponerse_de_pie()
		_gesto("aullar")
		SonidoVivo.emitir("animales/lobo_aullido", modelo.hocico(), &"Bichos", -4.0, 1.35, 70.0)
		return
	_sentarse()


func _ladrar(cual: int, db: float) -> void:
	if _t_ladra > 0.0 or _t_gesto > 0.0:
		return
	_t_ladra = _azar.randf_range(0.7, 1.8)
	_ponerse_de_pie()
	_gesto("ladrar", 1.3)
	_hablar(0 if cual == 0 or _azar.randf() < 0.7 else 1, db, 55.0)
	_decir()


func _infectado_cerca() -> Node3D:
	var mejor: Node3D = null
	var md := HUELE
	for e in get_tree().get_nodes_in_group("enemigos"):
		var d := global_position.distance_to(e.global_position)
		if d < md and absf(e.global_position.y - global_position.y) < 2.5 and (not e.has_method("esta_vivo") or e.esta_vivo()):
			md = d
			mejor = e
	return mejor


func _sentarse() -> void:
	if modelo.actual == "sentado" or _t_gesto > 0.0 or _rapidez > 0.1 or velocity.length() > 0.3:
		return
	if modelo.actual == "sentarse":
		modelo.poner("sentado", 0.15)
	else:
		_t_gesto = modelo.gesto("sentarse", 0.2)


func _ponerse_de_pie() -> void:
	if modelo.actual in ["sentado", "sentarse"]:
		_t_gesto = 0.0
		modelo.poner("quieto", 0.25)


func _animar_quieto_o_andar(rapidez: float) -> void:
	if modelo.actual in ["sentado", "sentarse"] and rapidez < 0.5 and _destino == Vector3.INF:
		return
	super(rapidez)


func asustar(_donde: Vector3, _contagia := true) -> void:
	pass


func recibir_golpe(dano: float, desde: Vector3) -> void:
	super(dano, desde)
	# (si le pegó un infectado, la aldea no se enoja contigo)
	if aldea and _infectado_cerca() == null:
		aldea.ofendida()


func texto_accion() -> String:
	return "Pat " + String(datos.nombre)


func usar(_m: Node) -> void:
	if estado in ["muerto", "caido"]:
		return
	if aldea and aldea.hostil:
		_ladrar(1, 2.0)
		return
	_mano(1.6)
	modelo.gestos.mira = mundo.jugador.global_position + Vector3(0, 1.4, 0)
	modelo.gestos.cola = 1.0
	_hablar(0, -2.0, 22.0)
	_decir()
	if aldea and aldea.union and _m == mundo:
		aldea.union.acariciado()
