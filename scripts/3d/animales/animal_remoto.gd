## Un animal (o la mascota de otro) que vive en otro ordenador: aquí solo se ve, se oye y se golpea.
## Quien lo lleva decide qué hace, cuánta vida tiene y cuándo muere (scripts/red/red_animales.gd).
extends "res://scripts/3d/animales/animal_3d.gd"

const QUIETOS := ["quieto", "andar", "trotar", "correr"]

var dueno := 1  # quién lo lleva
var numero := 0  # su número allí
var nombre := ""  # solo las mascotas
var mia := false  # (mascotas) ya tiene dueño: no es un perro abandonado
var es_mascota := false
var con_collar := false
var vehiculo: Node3D = null  # la mascota va montada: su sitio llega medido desde el vehículo

var _de_red := false
var _huye := false
var _contento := false
var _de := Vector3.ZERO
var _a := Vector3.INF
var _giro_a := 0.0
var _paso := 0.0
var _dura := 0.2
var _ultimo := 0
var _va := 0.0  # rapidez que tiene allí


func aplicar_ficha(d: Dictionary) -> void:
	nombre = d.get("nombre", "")
	mia = d.get("mia", false)
	ordenada = int(d.get("ordenada", -1))
	if d.get("collar", false) and not con_collar:
		con_collar = true
		var sujeta := BoneAttachment3D.new()
		sujeta.bone_name = "cuello"
		modelo.esqueleto.add_child(sujeta)
		var c: Node3D = load("res://assets/animales/objetos/collar.glb").instantiate()
		sujeta.add_child(c)
		var talla := float(datos.alto) / 0.62
		c.scale = Vector3.ONE * talla * 1.12
		c.position = Vector3(0, 0.055 * talla, 0)
	var coche: String = d.get("coche", "")
	var v: Node3D = mundo.vehiculo_llamado(coche) if coche != "" else null
	if v != vehiculo:
		vehiculo = v
		_a = Vector3.INF
	if es_mascota:
		if coche == "" and estado != "muerto":
			add_to_group("mascotas")
			add_to_group("interactuables")
		else:
			remove_from_group("mascotas")
			if coche != "":
				remove_from_group("interactuables")


func volverse_mascota() -> void:
	es_mascota = true
	remove_from_group("animales")
	add_to_group("mascotas")
	add_to_group("interactuables")
	collision_layer = 0


## Llega dónde está y qué hace.
func recibir(pos: Vector3, giro: float, rapidez: float, cual: String, marcas: int) -> void:
	var ahora := Time.get_ticks_msec()
	var hueco := (ahora - _ultimo) / 1000.0
	_ultimo = ahora
	_dura = clampf(hueco * 1.1, 0.1, 0.6) if hueco < 0.7 else 0.2
	_paso = 0.0
	_giro_a = giro
	_va = rapidez
	_huye = marcas & 1 != 0
	_contento = marcas & 2 != 0
	if es_mascota:
		modelo.gestos.triste = 0.75 if not mia else 0.2
	var aqui := _relativa()
	if _a == Vector3.INF or aqui.distance_to(pos) > 7.0:   # recién llegado o salto grande
		_de = pos
		_poner_en(pos, giro)
	else:
		_de = aqui
	_a = pos
	if estado == "muerto" or not _caida.is_empty():
		return
	estado = "huir" if _huye else "pastar"
	if not cual in QUIETOS:
		modelo.poner(cual, 0.2)
	elif modelo.actual not in QUIETOS:
		modelo.moverse(_va)


func _relativa() -> Vector3:
	return vehiculo.to_local(global_position) if is_instance_valid(vehiculo) else global_position


func _poner_en(pos: Vector3, giro: float) -> void:
	if is_instance_valid(vehiculo):
		global_transform = vehiculo.global_transform.orthonormalized() * Transform3D(Basis(Vector3.UP, giro), pos)
	else:
		global_position = pos
		rotation = Vector3(rotation.x, giro, rotation.z)


func _physics_process(delta: float) -> void:
	_excepto_t -= delta
	if _excepto != null and _excepto_t <= 0.0:
		if is_instance_valid(_excepto):
			remove_collision_exception_with(_excepto)
			_excepto.remove_collision_exception_with(self)
		_excepto = null
	_empujado -= delta
	if not _caida.is_empty():
		_fisica_caido(delta)
		return
	if _a == Vector3.INF:
		return
	_paso = minf(_paso + delta / _dura, 1.0)
	var antes := global_position
	var giro := lerp_angle(rotation.y if vehiculo == null else _giro_a, _giro_a, 1.0 - exp(-9.0 * delta))
	_poner_en(_de.lerp(_a, _paso), giro)
	velocity = (global_position - antes) / maxf(delta, 0.001)
	if estado == "muerto":
		return
	if vehiculo == null and especie != "cuervo":
		MundoVivo.inclinar(self, delta)
	if modelo.actual in QUIETOS:
		modelo.moverse(_va)
	if es_mascota:
		var g := modelo.gestos
		g.cola = move_toward(g.cola, 1.0 if _contento else 0.2, delta * 2.0)
		g.jadeo = move_toward(g.jadeo, 0.9 if _contento else 0.0, delta * 1.6)


func _hablar(_cual: int, _db: float, _alcance: float) -> void:
	pass  # la voz llega de quien lo lleva


func sonar(cual: int, db: float, alcance: float) -> void:
	super._hablar(clampi(cual, 0, 2), minf(db, 8.0), minf(alcance, 80.0))


func asustar(_donde: Vector3, _contagia := true) -> void:
	pass


func oir_grunido(_donde: Vector3, _retraso: float) -> void:
	pass


## Se ve el golpe ya; la vida la cuenta quien lo lleva.
func recibir_golpe(dano: float, desde: Vector3) -> void:
	if estado == "muerto":
		return
	doler(desde)
	Red.extra.animales.pegar(self, dano, desde)


func doler(desde: Vector3) -> void:
	modelo.rojo()
	modelo.herir(0.18)
	_sangre(desde)


func atropellado(previa: Vector3, n: Vector3, golpe: float, v: Node3D, punto: Vector3) -> String:
	if es_mascota:
		return ""
	var nivel := super(previa, n, golpe, v, punto)
	if nivel != "":
		Red.extra.animales.atropellar(self, previa, n, golpe, v, punto)
	return nivel


## Solo muere cuando lo dice quien lo lleva.
func morir() -> void:
	if not _de_red:
		return
	super()
	if es_mascota:
		remove_from_group("mascotas")
		modelo.gestos.jadeo = 0.0
		modelo.gestos.cola = 0.0
		modelo.gestos.cola_alta = -1.0


func morir_de_verdad(ya_estaba: bool) -> void:
	_de_red = true
	morir()
	_de_red = false
	if ya_estaba:   # murió antes de que yo llegara: tumbado sin teatro
		modelo.poner("morir", 0.0)
		modelo.anim.seek(modelo.dura("morir"), true)


func tumbar(vel: Vector3, vy: float, eje: Vector3) -> void:
	if vehiculo != null:
		return
	velocity = vel
	if estado != "muerto":
		estado = "caido"
	_caida = {"vy": vy, "giro": 0.0, "eje": eje, "fase": "aire", "t": 0.0}
	modelo.rojo()
	modelo.herir(0.28)


# --- Usarlo: se hace aquí y lo reparte quien lo lleva (una sola vez)

func texto_accion() -> String:
	if not es_mascota:
		return super()
	if estado == "muerto":
		return ""
	if mia:
		return "Pet %s" % nombre
	return "Offer food" if Red.extra.mascotas.puedo_adoptar() else "Stray dog"


func usar(m: Node) -> void:
	if es_mascota:
		if estado == "muerto":
			return
		if not mia and Red.extra.mascotas.puedo_adoptar():
			Red.extra.mascotas.pedir_perro(self)
			return
		_mano(1.6)
	else:
		if estado not in ["muerto", "huir", "caido"]:
			Red.extra.animales.acariciar(self)
		super(m)
		return
	Red.extra.animales.acariciar(self)


func _faenar() -> void:
	Red.extra.animales.pedir(self, "faenar")


func _ordenar() -> void:
	Red.extra.animales.pedir(self, "ordenar")
