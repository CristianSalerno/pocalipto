extends Node3D
## RADIO de pilas, en la casa más cercana a donde empiezas, sobre una mesita.
## Con E se enciende y se escucha (en texto) lo que dicen: noticias, avisos y voces
## de otros supervivientes. Cada día hay emisiones nuevas; si ya las has oído, solo hay ruido.

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const EMISIONES := [
	# día 1
	["«...repetimos: no salgan de sus casas. Los infectados se guían por el ruido y la luz...»",
	 "«...el ejército ha abandonado el centro de la ciudad. Esta emisora seguirá mientras haya batería...»",
	 "«...si alguien me oye, somos seis en el polideportivo. Tenemos agua pero no comida...»"],
	# día 2
	["«...a todos los que siguen ahí fuera: hay un campamento en la gasolinera del norte. Llegad de día...»",
	 "«...cuidado con un grupo en motos y coches blindados. Se hacen llamar Los Cuervos. Saquean casas...»"],
	# día 3
	["«...el polideportivo ha caído. Si alguien tiene un coche que funcione, que no se acerque...»",
	 "«...consejo del día: tapiad las ventanas. Por las ventanas entran antes que por las puertas...»"],
	# día 4
	["«...aquí la gasolinera. Ya somos veinte. Cambiamos comida por madera y clavos...»",
	 "«...Los Cuervos han marcado su territorio con pintura roja. No crucéis esas calles...»"],
	# día 5 en adelante
	["«...se oye mucha gente en esta frecuencia. No estáis solos. Aguantad...»",
	 "«...una mujer pide ayuda desde el barrio de las casas bajas. Dice que tiene medicinas...»"],
]

var oidas := {}  # "dia_indice" -> true
var lista := []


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


func texto_accion() -> String:
	return "escuchar la radio"


func usar(principal) -> void:
	var dia: int = principal.reloj.dia
	var bloque: Array = EMISIONES[mini(dia, EMISIONES.size()) - 1]
	for i in bloque.size():
		var clave := "%d_%d" % [dia, i]
		if not oidas.has(clave):
			oidas[clave] = true
			principal.mostrar_mensaje("RADIO: " + bloque[i], 8.0)
			return
	principal.mostrar_mensaje("RADIO: «...shhhhh... krrrr...» Hoy ya no dicen nada más. Vuelve mañana.", 3.0)
