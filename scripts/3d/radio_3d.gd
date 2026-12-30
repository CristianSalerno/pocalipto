extends Node3D
## RADIO de pilas, en la casa más cercana a donde empiezas, sobre una mesita.
## Con el interruptor "propaganda" sintoniza las emisoras (scripts/3d/propaganda/emisora.gd): E la enciende,
## pasa a la siguiente y después de la última la apaga. Suena de verdad y el ruido atrae infectados.
## Con el interruptor apagado, como antes: con E se escucha (en texto) lo que dicen, y cada día hay
## emisiones nuevas; si ya las has oído, solo hay ruido.

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const Emisora = preload("res://scripts/3d/propaganda/emisora.gd")
const EMISIONES := [
	# día 1
	["«...we repeat: do not leave your homes. The infected are drawn to noise and light...»",
	 "«...the army has abandoned the city centre. This station will keep going while the battery lasts...»",
	 "«...if anyone can hear me, there are six of us at the sports centre. We have water but no food...»"],
	# día 2
	["«...to everyone still out there: there's a camp at the north gas station. Come by day...»",
	 "«...watch out for a group on bikes and armoured cars. They call themselves the Crows. They loot houses...»"],
	# día 3
	["«...the sports centre has fallen. If anyone has a working car, stay away...»",
	 "«...tip of the day: board up your windows. They get in through windows before doors...»"],
	# día 4
	["«...gas station here. There are twenty of us now. We trade food for wood and nails...»",
	 "«...the Crows have marked their territory with red paint. Don't cross those streets...»"],
	# día 5 en adelante
	["«...lots of people on this frequency. You're not alone. Hold on...»",
	 "«...a woman is asking for help from the low houses district. She says she has medicine...»"],
]

var oidas := {}  # "dia_indice" -> true
var lista := []
var receptor: AudioStreamPlayer3D  # encendida: por aquí suena la emisora
var emisora_n := 0  # en qué emisora está (0 = apagada)
var _espera_ruido := 0.0


func _ready() -> void:
	add_to_group("interactuables")
	# Mesita de madera
	var madera := Atrezo.mat("madera_mueble", Color(0.8, 0.72, 0.62), 1.5)
	Atrezo.caja(self, Vector3(0.5, 0.04, 0.4), Vector3(0, 0.6, 0), madera)
	for x in [-0.21, 0.21]:
		for z in [-0.16, 0.16]:
			Atrezo.caja(self, Vector3(0.04, 0.58, 0.04), Vector3(x, 0.29, z), madera)
	# Radio: caja con rejilla del altavoz, dial, botones y antena
	var plastico := Atrezo.color(Color(0.18, 0.17, 0.16), 0.6)
	Atrezo.caja(self, Vector3(0.32, 0.18, 0.11), Vector3(0, 0.71, 0), plastico)
	Atrezo.caja(self, Vector3(0.13, 0.13, 0.005), Vector3(-0.07, 0.71, 0.056), Atrezo.color(Color(0.35, 0.34, 0.32), 0.9))  # altavoz
	Atrezo.caja(self, Vector3(0.1, 0.035, 0.005), Vector3(0.09, 0.75, 0.056), Atrezo.color(Color(0.85, 0.75, 0.4), 0.3))  # dial
	for x in [0.06, 0.12]:
		Atrezo.cilindro(self, 0.012, 0.012, 0.02, Vector3(x, 0.68, 0.06), Atrezo.color(Color(0.6, 0.6, 0.6), 0.4, 0.5), Vector3(PI / 2, 0, 0), 10)
	Atrezo.cilindro(self, 0.004, 0.004, 0.45, Vector3(0.12, 0.98, -0.02), Atrezo.color(Color(0.7, 0.7, 0.72), 0.3, 0.8), Vector3(0, 0, -0.35), 6)  # antena
	var cuerpo := StaticBody3D.new()
	add_child(cuerpo)
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.5, 0.8, 0.4)
	forma.shape = caja
	forma.position.y = 0.4
	cuerpo.add_child(forma)


func _process(delta: float) -> void:
	if receptor == null:
		return
	_espera_ruido -= delta
	if _espera_ruido <= 0.0:
		_espera_ruido = 6.0
		get_parent().energia_mundo.ruido(global_position, 9.0)


func apagar(emisora: Node) -> void:
	if receptor:
		emisora.apagar(receptor)
		receptor = null
	emisora_n = 0


func texto_accion() -> String:
	if Fisica.on("propaganda"):
		return Emisora.accion(emisora_n)
	return "listen to the radio"


func usar(principal) -> void:
	var propaganda: Node = principal.modulo("propaganda")
	if propaganda and Fisica.on("propaganda"):
		var n: int = Emisora.siguiente(emisora_n)
		if n == 0:
			apagar(propaganda.emisora)
		elif receptor:
			propaganda.emisora.sintonizar(receptor, n)
		else:
			receptor = propaganda.emisora.encender(self, Vector3(0, 0.75, 0), 11.0, 0.0, n)
			_espera_ruido = 2.0
		emisora_n = n
		propaganda.emisora.anunciar(n)
		return
	var dia: int = principal.reloj.dia
	var bloque: Array = EMISIONES[mini(dia, EMISIONES.size()) - 1]
	for i in bloque.size():
		var clave := "%d_%d" % [dia, i]
		if not oidas.has(clave):
			oidas[clave] = true
			principal.mostrar_mensaje("RADIO: " + bloque[i], 8.0)
			return
	principal.mostrar_mensaje("RADIO: «...shhhhh... krrrr...» Nothing more today. Come back tomorrow.", 3.0)
