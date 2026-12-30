extends Node3D
## LOS VICIOS EN PRIMERA PERSONA (MS-08): un brazo izquierdo propio con el cigarrillo o la botella y uno derecho
## con el mechero. Cuelga de los brazos de siempre (mundo.brazos_fp) sin tocarlos.
## Coordenadas de la cámara: X derecha, Y arriba, -Z delante.

const BrazoGuido := preload("res://scripts/3d/brazo_guido.gd")

const REPOSO := Vector3(-0.175, -0.17, -0.36)
## En los labios de verdad estaría debajo de la cámara: se queda un poco más lejos, donde se ven los dedos y la brasa.
const LABIOS := Vector3(-0.035, -0.135, -0.2)

var capa := 1
var izq: Node3D
var der: Node3D
var cigarro: Node3D
var colgado: Node3D  # el cigarrillo en los labios (manos ocupadas)
var botella: Node3D
var vaso: Node3D
var mechero: Node3D
var _licor: Node3D
var _cafe: Node3D
var _brasas := []
var _llama: MeshInstance3D
var _cig_en := Transform3D.IDENTITY
var _bot_en := Transform3D.IDENTITY
var _mec_en := Transform3D(Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)), Vector3(0.05, 0.065, 0.035))
var _k := 0.0
var _reloj := 0.0


func montar(p_capa: int, aspecto: Dictionary) -> void:
	capa = p_capa
	izq = BrazoGuido.crear("Izq", capa, aspecto)
	der = BrazoGuido.crear("Der", capa, aspecto)
	add_child(izq)
	add_child(der)
	Vicioso.preparar_mano(izq)
	Vicioso.preparar_mano(der)
	der.poner_pose("puno", true)
	izq.poner_pose("cigarro", true)
	_cig_en = Vicioso.cigarro_en_mano(izq)
	_bot_en = Vicioso.botella_en_mano(izq)
	cigarro = _cosa(Vicioso.CIGARRO)
	colgado = _cosa(Vicioso.CIGARRO)
	botella = _cosa(Vicioso.BOTELLA)
	vaso = _cosa(Vicioso.VASO)
	_cafe = vaso.find_child("Cafe", true, false)
	mechero = _cosa(Vicioso.MECHERO)
	Vicioso._quitar_tapon(botella)
	_licor = botella.find_child("Licor", true, false)
	_brasas = [Vicioso.vestir_brasa(cigarro, capa), Vicioso.vestir_brasa(colgado, capa)]
	_llama = Vicioso.crear_llama(capa)
	mechero.add_child(_llama)
	vestir(aspecto)
	visible = false


func _cosa(e: PackedScene) -> Node3D:
	var n := Vicioso.pieza(e, capa, false)
	add_child(n)
	return n


func vestir(aspecto: Dictionary) -> void:
	for b in [izq, der]:
		for m in b.encima:
			m.queue_free()
		b.encima.clear()
		RopaInvierno.vestir_brazo(b, aspecto.get("receta", {}), true)
		b.poner_capa(capa, false)


func mover(v: Vicioso, delta: float) -> void:
	_reloj += delta
	var bebe: bool = v.saca > 0.0 and v.izquierda_libre
	var en_mano: bool = v.fuma and v.izquierda_libre and not v.en_labios and not bebe
	_k = move_toward(_k, 1.0 if en_mano else 0.0, delta * 3.0)
	visible = bebe or v.fuma or _k > 0.0 or v.enciende > 0.0
	if not visible:
		return
	var g := global_transform
	var respira := Vector3(sin(_reloj * 1.1) * 0.003, sin(_reloj * 1.6) * 0.004, 0)
	colgado.visible = v.fuma and not bebe and not en_mano
	cigarro.visible = en_mano
	botella.visible = bebe and not v.cafe
	vaso.visible = bebe and v.cafe
	izq.visible = bebe or _k > 0.0
	if colgado.visible:
		colgado.transform = Transform3D(Basis.looking_at(Vector3(-0.35, -0.22 + sin(_reloj * 2.0) * 0.02, -1.0)), Vector3(-0.004, -0.083, -0.09) + Vector3(0.02, 0.012, -0.07) * v.enciende)
	if bebe and v.cafe:
		_mover_vaso(v, g, respira)
	elif bebe:
		izq.poner_pose("botella")
		var s := smoothstep(0.0, 1.0, v.saca)
		var t := smoothstep(0.0, 1.0, v.trago)
		var y0 := Vector3(0.05, 1.0, 0.12).normalized()
		var y1 := Vector3(0.12, -0.12 - 0.62 * v.empina, 1.0).normalized()
		var y := y0.slerp(y1, t)
		var x := Vector3(0.25, 0.0, -1.0).lerp(Vector3(0.45, 1.0, 0.1), t)
		x = (x - y * x.dot(y)).normalized()
		var base := Basis(x, y, x.cross(y))
		var cuello := (Vector3(-0.13, -0.10, -0.40) + Vector3(0, -0.42, 0.1) * (1.0 - s)).lerp(Vector3(-0.01, -0.075, -0.085), t) + respira
		var bot := Transform3D(base, cuello - base * Vicioso.CUELLO)
		botella.transform = bot * Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3.ZERO)
		if _licor:
			_licor.scale.y = maxf(v.nivel, 0.02)
		izq.colocar_muneca(g * bot * _bot_en.affine_inverse(), g * Vector3(-0.36, -0.42, -0.02))
	elif _k > 0.0:
		izq.poner_pose("cigarro")
		var s := smoothstep(0.0, 1.0, _k)
		var t := smoothstep(0.0, 1.0, v.calada)
		var p := (REPOSO + Vector3(-0.05, -0.3, 0.05) * (1.0 - s)).lerp(LABIOS, t) + respira
		var dir := Vector3(-0.45, 0.5, -0.7).normalized().slerp(Vector3(-0.12, 0.1, -1.0).normalized(), t)
		var cig := Transform3D(Basis.looking_at(dir, Vector3(0.75, 0.75, 0.1)), p)
		cigarro.transform = cig
		izq.colocar_muneca(g * cig * _cig_en.affine_inverse(), g * Vector3(-0.38, -0.5, -0.05))
	var con_mechero: bool = v.enciende > 0.0 and v.derecha_libre
	der.visible = con_mechero
	mechero.visible = con_mechero
	_llama.visible = v.llama
	if con_mechero:
		var e := smoothstep(0.0, 1.0, v.enciende)
		var c := cigarro if en_mano else colgado
		var punta: Vector3 = c.transform * Vicioso.punta_en(c) + Vector3(0, 0.002, 0)
		var m := Transform3D(Basis(Vector3(-0.6, 0.0, 0.8).normalized(), Vector3.UP, Vector3(-0.6, 0.0, 0.8).normalized().cross(Vector3.UP)), punta + Vector3(0.0, -0.078, 0) + Vector3(0.12, -0.35, 0.05) * (1.0 - e))
		mechero.transform = m
		der.colocar_muneca(g * m * _mec_en.affine_inverse(), g * Vector3(0.36, -0.45, -0.02))
	Vicioso.quemar(cigarro, v.quemado)
	Vicioso.quemar(colgado, v.quemado)
	for b in _brasas:
		Vicioso.pintar_brasa(b[0], b[1], b[2], v.brasa)


## El vaso de café: de pie delante del pecho, sube hasta apoyar el borde en el labio y se inclina lo justo.
func _mover_vaso(v: Vicioso, g: Transform3D, respira: Vector3) -> void:
	izq.poner_pose("vaso")
	var s := smoothstep(0.0, 1.0, v.saca)
	var t := smoothstep(0.0, 1.0, v.trago)
	var inclina := lerpf(0.06, 0.22 + 0.5 * v.empina, t)
	var y := Vector3(0.04 * (1.0 - t), cos(inclina), sin(inclina)).normalized()
	var x := Vector3(0.45, 0.0, -1.0)
	x = (x - y * x.dot(y)).normalized()
	var base := Basis(x, y, x.cross(y))
	var hacia_mi := (Vector3.BACK - y * y.z).normalized()  # el lado del borde que toca el labio
	var borde := y * Vicioso.BORDE.y + hacia_mi * Vicioso.BORDE.x
	var reposo := Vector3(-0.1, -0.2, -0.36) + Vector3(-0.03, -0.36, 0.1) * (1.0 - s)
	var en := reposo.lerp(Vector3(0.0, -0.062, -0.1) - borde, t) + respira
	var agarre := Transform3D(base, en)
	vaso.transform = agarre * Transform3D(Basis(Vector3.UP, Vicioso.GIRO_VASO).scaled(Vector3.ONE * Vicioso.ESCALA_VASO), Vector3.ZERO)
	Vicioso.nivelar(_cafe, vaso, v.nivel)
	izq.colocar_muneca(g * agarre * Vicioso.vaso_en_mano(_bot_en).affine_inverse(), g * Vector3(-0.36, -0.42, -0.02))
