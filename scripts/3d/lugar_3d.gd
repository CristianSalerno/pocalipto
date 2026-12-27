extends Node3D
## LUGARES DEL CAMPO: sitios grandes que se descubren explorando el mundo de 10 × 10 km.
##   - "gasolinera": la gasolinera del norte (la de los rumores de la radio). Marquesina con
##     surtidores, tienda en la que se puede entrar (estanterías con comida y agua) y coches.
##   - "granja": casa de campo en ruinas con granero, silo y valla de madera. Dentro hay
##     herramientas y materiales.
##   - "pueblo": Villaespina, un pueblo pequeño a más de un kilómetro, a los dos lados de la
##     carretera del este. Tiene seis casas en las que se puede entrar (con puertas de verdad,
##     ventanas, tejado y muebles que se registran con E), una tienda de ultramarinos, una
##     plaza con fuente, farolas e infectados.
## La primera vez que llegas sale un rótulo con su nombre (se guarda en la partida).

const CorteCamara = preload("res://scripts/3d/corte_camara.gd")
const Atrezo = preload("res://scripts/3d/atrezo.gd")
const Gasolinera = preload("res://scripts/3d/energia/gasolinera.gd")  # las tres gasolineras (22/12/2026)
const DATOS := {
	"gasolinera": {"nombre": "STATE GAS STATION No. 1", "frase": "They said there were people here. The queue says so too.", "radio": 22.0},
	"gasolinera_media": {"nombre": "FUEL BY COUPON", "frase": "Gas and go. The going part was cancelled.", "radio": 20.0},
	"gasolinera_chica": {"nombre": "LAST PUMP OF THE PLAN", "frase": "One pump, one windmill, 100% of the quota.", "radio": 17.0},
	"granja": {"nombre": "ELM TREE FARM", "frase": "An abandoned farm. With luck, there's something left in the barn.", "radio": 26.0},
	"pueblo": {"nombre": "THORNVILLE", "frase": "A whole village, empty. The houses are still locked... who could be inside?", "radio": 40.0},
}

## CASAS DEL PUEBLO: [x (metros a lo largo de la carretera), lado (-1 norte, 1 sur), ancho, fondo, clase]
## Clases: "casa" (una sala con cama y sofá), "grande" (salón y dormitorio) y "tienda".
## Todas miran a la carretera. Para añadir una casa, añade una línea (que no se pise con otra).
const CASAS_PUEBLO := [
	[-27.0, -1, 9.0, 8.0, "casa"],
	[-9.0, -1, 11.0, 9.0, "grande"],
	[9.0, -1, 10.0, 8.0, "tienda"],
	[26.0, -1, 8.0, 7.0, "casa"],
	[-22.0, 1, 11.0, 8.0, "grande"],
	[20.0, 1, 9.0, 8.0, "casa"],
]
const FRENTE_PUEBLO := 7.0  # metros desde el centro de la carretera hasta la fachada
const ALTO_CASA := 3.0  # igual que las paredes del barrio
const GROSOR := 0.24

var tipo := "gasolinera"
var mundo: Node
var cuerpo: StaticBody3D
var marquesina: Node3D  # gasolineras: el techo de los surtidores
var modelo_nuevo := false  # gasolinera con el modelo de Blender
var bajo_marquesina := Rect2()
var techo_tienda: Node3D  # se esconde desde arriba si estás dentro
var interior := Rect2(-7.0, -11.0, 14.0, 9.0)  # gasolineras: el suelo de la tienda (local, x y z)
var marcas_energia := {}  # gasolineras: sitios de surtidores, barriles... (energia/gasolinera.gd)
var casas := []  # pueblo: [casa (StaticBody3D), ancho, fondo, tejado]


func construir(p_mundo: Node, p_tipo: String) -> void:
	mundo = p_mundo
	tipo = p_tipo
	add_to_group("lugares")
	cuerpo = StaticBody3D.new()
	add_child(cuerpo)
	if Gasolinera.es(tipo):
		modelo_nuevo = Gasolinera.construir(self)
		if modelo_nuevo:
			_suelo_de_gasolinera()
		else:
			_gasolinera()
	elif tipo == "pueblo":
		_pueblo()
	else:
		_granja()


func nombre() -> String:
	return DATOS[tipo]["nombre"]


func zona() -> Rect2:
	var r: float = DATOS[tipo]["radio"] + 6.0
	return Rect2(global_position.x - r, global_position.z - r, r * 2.0, r * 2.0)


func cerca(p: Vector3) -> bool:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() < DATOS[tipo]["radio"]


func _bloque(tam: Vector3, centro: Vector3, material: Material, padre: Node3D = null) -> MeshInstance3D:
	var mi := Atrezo.caja(padre if padre else self, tam, centro, material)
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tam
	forma.shape = caja
	forma.position = centro
	cuerpo.add_child(forma)
	return mi


## Paredes de una caseta rectangular con un hueco de puerta en la cara de delante (+Z).
func _caseta(centro: Vector3, ancho: float, fondo: float, alto: float, puerta: float, material: Material) -> void:
	var g := 0.25
	var lado := (ancho - puerta) / 2.0
	_bloque(Vector3(lado, alto, g), centro + Vector3(-ancho / 2.0 + lado / 2.0, alto / 2.0, fondo / 2.0), material)
	_bloque(Vector3(lado, alto, g), centro + Vector3(ancho / 2.0 - lado / 2.0, alto / 2.0, fondo / 2.0), material)
	_bloque(Vector3(puerta, alto - 2.3, g), centro + Vector3(0, 2.3 + (alto - 2.3) / 2.0, fondo / 2.0), material)
	_bloque(Vector3(ancho, alto, g), centro + Vector3(0, alto / 2.0, -fondo / 2.0), material)
	_bloque(Vector3(g, alto, fondo), centro + Vector3(-ancho / 2.0, alto / 2.0, 0), material)
	_bloque(Vector3(g, alto, fondo), centro + Vector3(ancho / 2.0, alto / 2.0, 0), material)


## Alrededor de la losa del modelo: tierra y grava que se le suben por los bordes, y las dos entradas
## de asfalto roto que la unen con la carretera (que pasa por delante, hacia +Z).
func _suelo_de_gasolinera() -> void:
	var losa: Rect2 = {"gasolinera": Rect2(-13, -12.3, 26, 25), "gasolinera_media": Rect2(-9, -8, 18, 16), "gasolinera_chica": Rect2(-5, -3.6, 10, 8)}[tipo]
	var calle: float = {"gasolinera": 21.0, "gasolinera_media": 20.5, "gasolinera_chica": 17.5}[tipo]
	var manto := Manto.de(self)
	manto.parametros = {"rodada": 1.0}
	var lado := losa.size.x * 0.36
	for s: float in [-1.0, 1.0]:
		var boca := Vector2(s * (lado + 4.5), calle - 2.5)
		var medio := Vector2(s * (lado + 0.8), (losa.end.y + calle) / 2.0)
		var dentro := Vector2(s * lado, losa.end.y - 1.0)
		manto.linea(Manto.ASFALTO, [boca, medio, dentro], 2.3 if tipo != "gasolinera_chica" else 1.4)
		manto.linea(Manto.TIERRA, [boca, medio, dentro], 3.6 if tipo != "gasolinera_chica" else 2.6)
	manto.orla(Manto.TIERRA, losa.grow(0.5), 1.5)
	manto.disco(Manto.TIERRA, Vector2(losa.end.x + 1.5, 1.0), 3.2)
	manto.disco(Manto.TIERRA, Vector2(losa.position.x - 1.0, losa.end.y - 2.0), 3.8)
	manto.tender_en(mundo, self, 0.045)


func _gasolinera() -> void:
	var blanco := Atrezo.color(Color(0.78, 0.76, 0.7), 0.8)
	var rojo := Atrezo.color(Color(0.62, 0.14, 0.1), 0.6, 0.2)
	var gris := Atrezo.color(Color(0.3, 0.3, 0.32), 0.6, 0.5)
	var manto := Manto.de(self)
	manto.rect(Manto.ASFALTO, Rect2(-17, -13, 34, 26), 5.0)
	manto.tender_en(mundo, self, 0.02)
	# Marquesina sobre los surtidores
	for x in [-7.0, 7.0]:
		for z in [-2.5, 2.5]:
			_bloque(Vector3(0.4, 5.0, 0.4), Vector3(x, 2.5, z + 6.0), blanco)
	Atrezo.caja(self, Vector3(18, 0.5, 9), Vector3(0, 5.2, 6.0), blanco)
	Atrezo.caja(self, Vector3(18.1, 0.6, 9.1), Vector3(0, 5.0, 6.0), rojo)
	var luz := StandardMaterial3D.new()
	luz.albedo_color = Color(1, 0.95, 0.85)
	luz.emission_enabled = true
	luz.emission = Color(1, 0.9, 0.7)
	luz.emission_energy_multiplier = 0.3
	for x in [-5.0, 0.0, 5.0]:
		Atrezo.caja(self, Vector3(2.0, 0.05, 0.5), Vector3(x, 4.93, 6.0), luz)
	# (Los surtidores los pone energia_mundo.gd)
	# Tienda (se puede entrar)
	var tienda := Vector3(0, 0, -6.5)
	_caseta(tienda, 14.0, 9.0, 3.6, 2.2, blanco)
	Atrezo.caja(self, Vector3(14.2, 0.9, 0.3), tienda + Vector3(0, 3.2, 4.65), rojo)
	techo_tienda = Node3D.new()
	add_child(techo_tienda)
	Atrezo.caja(techo_tienda, Vector3(14.4, 0.25, 9.4), tienda + Vector3(0, 3.7, 0), gris)
	Atrezo.caja(self, Vector3(14, 0.05, 9), tienda + Vector3(0, 0.03, 0), Atrezo.mat("acera", Color(0.8, 0.8, 0.78), 0.5, true))
	var letras := Label3D.new()
	letras.text = "GAS STATION · 24 H"
	letras.font = load("res://assets/fuentes/Bangers.ttf")
	letras.font_size = 96
	letras.pixel_size = 0.008
	letras.modulate = Color(0.95, 0.92, 0.85)
	letras.position = tienda + Vector3(0, 3.2, 4.85)
	letras.shaded = true
	add_child(letras)
	# Estanterías y mostrador
	var madera := Atrezo.color(Color(0.42, 0.32, 0.24), 0.9)
	for i in 3:
		_bloque(Vector3(4.0, 1.6, 0.5), tienda + Vector3(-3.0 + (i % 2) * 6.0, 0.8, -2.5 + i * 1.6), madera)
	_bloque(Vector3(3.0, 1.0, 0.8), tienda + Vector3(4.0, 0.5, 2.5), gris)
	# Cartel alto con el precio
	_bloque(Vector3(0.3, 7.0, 0.3), Vector3(13.0, 3.5, 9.0), gris)
	Atrezo.caja(self, Vector3(2.6, 2.2, 0.3), Vector3(13.0, 7.4, 9.0), rojo)
	Atrezo.caja(self, Vector3(2.2, 0.8, 0.32), Vector3(13.0, 7.1, 9.0), Atrezo.color(Color(0.1, 0.1, 0.1), 0.3))


func _granja() -> void:
	var madera := Atrezo.color(Color(0.45, 0.32, 0.22), 0.95)
	var granero := Atrezo.color(Color(0.48, 0.13, 0.1), 0.9)
	var teja := Atrezo.color(Color(0.26, 0.22, 0.2), 0.9)
	var piedra := Atrezo.color(Color(0.62, 0.58, 0.52), 0.95)
	# Tierra pisada: alrededor de la casa, del granero y de por donde se anda (no un rectángulo)
	var manto := Manto.de(self)
	manto.rect(Manto.TIERRA, Rect2(-17, -13, 34, 22), 8.0)
	manto.disco(Manto.TIERRA, Vector2(-6, 9), 7.0)
	manto.disco(Manto.TIERRA, Vector2(12, 7), 9.0)
	manto.tender_en(mundo, self, 0.012)
	# Casa de piedra (se puede entrar)
	var casa := Vector3(-9, 0, -6)
	_caseta(casa, 10.0, 8.0, 3.2, 1.6, piedra)
	techo_tienda = Node3D.new()
	add_child(techo_tienda)
	for lado in [-1.0, 1.0]:
		Atrezo.caja(techo_tienda, Vector3(11.0, 0.2, 5.0), casa + Vector3(0, 4.1, lado * 2.2), teja, Vector3(-lado * 0.45, 0, 0))
	Atrezo.caja(self, Vector3(10, 0.05, 8), casa + Vector3(0, 0.03, 0), Atrezo.mat("madera_suelo", Color.WHITE, 0.5, true))
	_bloque(Vector3(2.2, 0.8, 1.2), casa + Vector3(-2.5, 0.4, -2.0), madera)  # mesa
	_bloque(Vector3(1.0, 2.0, 0.6), casa + Vector3(3.8, 1.0, -3.4), madera)  # armario
	# Granero rojo grande (abierto por delante)
	var g := Vector3(10, 0, -4)
	var ancho := 11.0
	var fondo := 14.0
	_bloque(Vector3(ancho, 6.0, 0.3), g + Vector3(0, 3.0, -fondo / 2.0), granero)
	_bloque(Vector3(0.3, 6.0, fondo), g + Vector3(-ancho / 2.0, 3.0, 0), granero)
	_bloque(Vector3(0.3, 6.0, fondo), g + Vector3(ancho / 2.0, 3.0, 0), granero)
	for lado in [-1.0, 1.0]:
		_bloque(Vector3(3.0, 6.0, 0.3), g + Vector3(lado * (ancho / 2.0 - 1.5), 3.0, fondo / 2.0), granero)
		Atrezo.caja(self, Vector3(ancho / 2.0 + 0.6, 0.2, fondo + 0.6), g + Vector3(lado * ancho / 4.0, 7.3, 0), teja, Vector3(0, 0, lado * 0.55))
	Atrezo.caja(self, Vector3(ancho - 6.0, 2.0, 0.3), g + Vector3(0, 5.0, fondo / 2.0), granero)
	for i in 4:  # balas de paja
		_bloque(Vector3(1.4, 0.9, 0.9), g + Vector3(-3.0 + i * 1.6, 0.45, -4.5), Atrezo.color(Color(0.8, 0.68, 0.38), 0.95))
	# Silo
	var silo := Atrezo.cilindro(self, 2.2, 2.2, 11.0, Vector3(19, 5.5, -12), Atrezo.color(Color(0.55, 0.56, 0.57), 0.45, 0.7), Vector3.ZERO, 20)
	silo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	Atrezo.cilindro(self, 0.0, 2.3, 1.6, Vector3(19, 11.8, -12), Atrezo.color(Color(0.45, 0.46, 0.47), 0.45, 0.7), Vector3.ZERO, 20)
	var forma := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 2.2
	cil.height = 11.0
	forma.shape = cil
	forma.position = Vector3(19, 5.5, -12)
	cuerpo.add_child(forma)
	# Valla de madera alrededor (con entrada)
	for t in [[Vector3(-21, 0, -17), Vector3(21, 0, -17)], [Vector3(-21, 0, -17), Vector3(-21, 0, 17)], [Vector3(21, 0, -17), Vector3(21, 0, 17)],
			[Vector3(-21, 0, 17), Vector3(-3, 0, 17)], [Vector3(3, 0, 17), Vector3(21, 0, 17)]]:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var largo := a.distance_to(b)
		var giro := atan2(b.x - a.x, b.z - a.z) - PI / 2.0
		for y in [0.45, 0.95]:
			Atrezo.caja(self, Vector3(largo, 0.1, 0.06), (a + b) / 2.0 + Vector3(0, y, 0), madera, Vector3(0, giro, 0))
		var n := int(largo / 2.5)
		for i in n + 1:
			Atrezo.caja(self, Vector3(0.12, 1.2, 0.12), a.lerp(b, float(i) / n) + Vector3(0, 0.6, 0), madera)
	# Tractor viejo
	var tractor := Node3D.new()
	tractor.position = Vector3(-2, 0, 8)
	tractor.rotation.y = 0.5
	add_child(tractor)
	var verde := Atrezo.color(Color(0.22, 0.35, 0.18), 0.6, 0.3)
	Atrezo.caja(tractor, Vector3(1.2, 1.0, 2.6), Vector3(0, 1.0, 0), verde)
	Atrezo.caja(tractor, Vector3(1.0, 1.1, 1.0), Vector3(0, 2.0, 0.6), Atrezo.color(Color(0.1, 0.12, 0.12), 0.2))
	for p in [Vector3(-0.8, 0.8, 0.8), Vector3(0.8, 0.8, 0.8)]:
		Atrezo.cilindro(tractor, 0.8, 0.8, 0.4, p, Atrezo.color(Color(0.06, 0.06, 0.06), 0.9), Vector3(0, 0, PI / 2), 16)
	for p in [Vector3(-0.65, 0.45, -1.0), Vector3(0.65, 0.45, -1.0)]:
		Atrezo.cilindro(tractor, 0.45, 0.45, 0.3, p, Atrezo.color(Color(0.06, 0.06, 0.06), 0.9), Vector3(0, 0, PI / 2), 14)
	var f2 := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(1.8, 2.5, 3.0)
	f2.shape = caja
	f2.position = Vector3(-2, 1.25, 8)
	f2.rotation.y = 0.5
	cuerpo.add_child(f2)


## Cosas para coger (solo en partidas nuevas: al cargar ya vienen guardadas).
## Sacos de cemento (para el hormigón): [posición, cuántos]
func sitios_cemento() -> Array:
	if tipo == "gasolinera":
		return [[to_global(Vector3(8.0, 0.05, 4.0)), 2]]
	if tipo == "granja":
		return [[to_global(Vector3(12.5, 0.05, -1.0)), 3]]  # en el granero
	return []


func poner_objetos() -> void:
	var lista := []
	if Gasolinera.es(tipo):
		return  # las llena energia_mundo.gd (botín en energia/gasolinera.gd)
	elif tipo == "pueblo":
		_objetos_pueblo()
		return
	else:
		var casa := Vector3(-9, 0.05, -6)
		var g := Vector3(10, 0.05, -4)
		lista = [["m", g + Vector3(-3, 0, 2), 4], ["c", g + Vector3(2, 0, 0), 8], ["h", g + Vector3(3.5, 0, -4), 3],
			["l", casa + Vector3(-2, 0, 0), 1], ["a", casa + Vector3(2, 0, -1), 1], ["t", casa + Vector3(3, 0, 2), 2],
			["p", g + Vector3(-1, 0, -3), 1]]  # una pala en el granero (para cavar un búnker)
	for o in lista:
		mundo._crear_objeto(o[0], to_global(o[1]), o[2])


## ¿Ese punto está bajo techo? (la tienda de la gasolinera, la casa de la granja, las casas del pueblo)
func a_cubierto(p: Vector3) -> bool:
	if tipo == "pueblo":
		for c in casas:
			var lc: Vector3 = c[0].to_local(p)
			if absf(lc.x) < c[1] / 2.0 and absf(lc.z) < c[2] / 2.0:
				return true
		return false
	var l := to_local(p)
	if Gasolinera.es(tipo):
		return interior.has_point(Vector2(l.x, l.z))
	return absf(l.x + 9.0) < 5.0 and absf(l.z + 6.0) < 4.0 or _en_granero(l)


func _en_granero(l: Vector3) -> bool:
	return tipo == "granja" and absf(l.x - 10.0) < 5.5 and absf(l.z + 4.0) < 7.0


## Hasta qué altura no llueve ni nieva ahí (scripts/3d/cobijos.gd)
func alto_cobijo(p: Vector3) -> float:
	return 5.8 if _en_granero(to_local(p)) else 2.4


func _process(delta: float) -> void:
	if mundo and mundo.jugador and (techo_tienda or not casas.is_empty()):
		var l := to_local(mundo.jugador.global_position)
		var dentro := false
		if tipo == "pueblo":
			# Cada casa esconde su tejado si estás dentro (desde arriba)
			for c in casas:
				var lc: Vector3 = c[0].to_local(mundo.jugador.global_position)
				var en_casa: bool = absf(lc.x) < c[1] / 2.0 and absf(lc.z) < c[2] / 2.0
				CorteCamara.fundir(c[3], mundo.primera_persona or not en_casa, delta, mundo.camara_arriba.nueva and mundo.camara_arriba.con_fundido)
			return
		if Gasolinera.es(tipo):
			dentro = interior.grow(1.0).has_point(Vector2(l.x, l.z))  # también bajo el alero
			if marquesina:
				CorteCamara.fundir(marquesina, mundo.primera_persona or not bajo_marquesina.has_point(Vector2(l.x, l.z)), delta, mundo.camara_arriba.nueva and mundo.camara_arriba.con_fundido)
		else:
			dentro = absf(l.x + 9.0) < 5.0 and absf(l.z + 6.0) < 4.0
		CorteCamara.fundir(techo_tienda, mundo.primera_persona or not dentro, delta, mundo.camara_arriba.nueva and mundo.camara_arriba.con_fundido)


# ---------------------------------------------------------------- el pueblo (Villaespina)

func _pueblo() -> void:
	var acera: Material = mundo.mat_acera if mundo.mat_acera else Atrezo.color(Color(0.6, 0.6, 0.58))
	# Aceras a los dos lados de la carretera y una plaza al sur, en el centro
	var manto := Manto.de(self)
	Trazado.quietos.append(Rect2(global_position.x - 40.0, global_position.z - 4.0, 80.0, 8.0))
	manto.calle(Vector2(-38, 0), Vector2(38, 0), 3.6, 3.4)
	manto.rect(Manto.BALDOSA, Rect2(-7.5, 5, 15, 17), 3.0)
	manto.tender_en(mundo, self, 0.02)
	Manto.cordones(self, manto.bordes_de_calles(), 0.0, acera)
	# Fuente de la plaza
	var piedra := Atrezo.color(Color(0.6, 0.57, 0.52), 0.95)
	Atrezo.cilindro(self, 1.7, 1.8, 0.55, Vector3(0, 0.28, 17.0), piedra, Vector3.ZERO, 24)
	var agua := Atrezo.color(Color(0.18, 0.26, 0.24), 0.1, 0.1)
	Atrezo.cilindro(self, 1.5, 1.5, 0.05, Vector3(0, 0.5, 17.0), agua, Vector3.ZERO, 24)
	Atrezo.cilindro(self, 0.18, 0.25, 1.6, Vector3(0, 0.8, 17.0), piedra, Vector3.ZERO, 10)
	Atrezo.cilindro(self, 0.6, 0.15, 0.25, Vector3(0, 1.6, 17.0), piedra, Vector3.ZERO, 14)
	var f := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 1.8
	cil.height = 0.9
	f.shape = cil
	f.position = Vector3(0, 0.45, 17.0)
	cuerpo.add_child(f)
	# Farolas en las aceras (se encienden de noche)
	for x in [-30.0, -2.0, 16.0, 34.0]:
		Atrezo.farola(self, Vector3(x, 0, -4.4), PI)
	for x in [-34.0, 8.0, 30.0]:
		Atrezo.farola(self, Vector3(x, 0, 4.4), 0.0)
	# Carteles con el nombre a la entrada (este y oeste)
	for lado in [-1.0, 1.0]:
		var poste := Vector3(lado * 42.0, 0, lado * 5.0)
		var gris := Atrezo.color(Color(0.35, 0.36, 0.37), 0.5, 0.6)
		Atrezo.cilindro(self, 0.05, 0.05, 2.4, poste + Vector3(0, 1.2, 0), gris, Vector3.ZERO, 8)
		var placa := Atrezo.caja(self, Vector3(0.06, 0.6, 1.9), poste + Vector3(0, 2.2, 0), Atrezo.color(Color(0.92, 0.9, 0.84), 0.6))
		placa.rotation.z = 0.05 * lado  # un poco torcido
		for cara in [-1.0, 1.0]:
			var letras := Label3D.new()
			letras.text = "THORNVILLE"
			letras.font = load("res://assets/fuentes/Bangers.ttf")
			letras.font_size = 64
			letras.pixel_size = 0.005
			letras.modulate = Color(0.12, 0.12, 0.12)
			letras.position = poste + Vector3(cara * 0.04, 2.2, 0)
			letras.rotation.y = cara * PI / 2.0
			letras.shaded = true
			add_child(letras)
	# Un coche abandonado en medio de la calle, contenedores y barriles
	Atrezo.coche(self, Vector3(-3.0, 0, 1.4), 0.25, "lata_familiar")
	Atrezo.contenedor(self, Vector3(18.0, 0, -5.6), PI, 3)
	Atrezo.contenedor(self, Vector3(-14.0, 0, 5.6), 0.0, 4)
	Atrezo.barril(self, Vector3(31.0, 0, 6.0), 7)
	Atrezo.barril(self, Vector3(-36.0, 0, -6.0), 8)
	Atrezo.neumaticos(self, Vector3(5.5, 0, 9.0), 2)
	# Las casas
	for i in CASAS_PUEBLO.size():
		_casa_pueblo(i, CASAS_PUEBLO[i])
	PuebloMueblado.plaza(mundo, self, CASAS_PUEBLO, FRENTE_PUEBLO)


## Una casa del pueblo. Se construye mirando a +Z (la carretera) y luego se gira si está al sur.
func _casa_pueblo(i: int, d: Array) -> void:
	var ancho: float = d[2]
	var fondo: float = d[3]
	var clase: String = d[4]
	var lado: int = d[1]
	var casa := StaticBody3D.new()
	casa.position = Vector3(d[0], 0, lado * (FRENTE_PUEBLO + fondo / 2.0))
	casa.rotation.y = 0.0 if lado < 0 else PI
	add_child(casa)
	# Fachada: ladrillo, o enlucida y pintada
	var colores := [Color(0.86, 0.8, 0.66), Color(0.78, 0.62, 0.5), Color(0.9, 0.88, 0.82), Color(0.7, 0.72, 0.62)]
	var fuera: Material = mundo.mat_ladrillo if i % 2 == 0 else Atrezo.mat("yeso", colores[i % colores.size()], 0.4, true)
	var dentro: Material = mundo.mat_yeso
	var x0 := -ancho / 2.0
	var x1 := ancho / 2.0
	var z0 := -fondo / 2.0
	var z1 := fondo / 2.0
	var g := GROSOR
	var puerta_x := -ancho / 4.0
	var alto_puerta: float = load("res://scripts/3d/puerta_3d.gd").ALTO
	# Paredes (huecos: [centro, ancho, desde abajo, hasta arriba])
	var huecos_frente := [[puerta_x, 1.0, 0.0, alto_puerta]]
	if clase == "tienda":
		huecos_frente.append([ancho / 4.0, 3.2, 0.6, 2.2])  # escaparate
	else:
		huecos_frente.append([ancho / 4.0, 1.1, 0.95, 2.2])
	_muro(casa, true, z1, x0 - g / 2.0, x1 + g / 2.0, huecos_frente, fuera, dentro, -1.0)
	_muro(casa, true, z0, x0 - g / 2.0, x1 + g / 2.0, [[-ancho / 4.0, 1.1, 0.95, 2.2], [ancho / 4.0, 1.1, 0.95, 2.2]], fuera, dentro, 1.0)
	_muro(casa, false, x0, z0 + g / 2.0, z1 - g / 2.0, [[0.0, 1.1, 0.95, 2.2]], fuera, dentro, 1.0)
	_muro(casa, false, x1, z0 + g / 2.0, z1 - g / 2.0, [[0.0, 1.1, 0.95, 2.2]], fuera, dentro, -1.0)
	# Tabique entre el salón y el dormitorio (con un hueco para pasar)
	var tabique := x1 - 4.2
	if clase == "grande":
		_muro(casa, false, tabique, z0 + g / 2.0, z1 - g / 2.0, [[-0.4, 1.1, 0.0, alto_puerta]], dentro, null, 0.0)
	for w in PuebloMueblado.paredes_bano(mundo, clase, ancho, fondo):  # (hogar) el baño, y en las chicas también el dormitorio
		_muro(casa, w[0], w[1], w[2], w[3], w[4], dentro, null, 0.0)
	# Suelo de madera
	Atrezo.caja(casa, Vector3(ancho, 0.05, fondo), Vector3(0, 0.03, 0), mundo.mat_suelo)
	# Puerta de verdad (se abre con E). Va en el mundo, para que se guarde abierta o cerrada.
	var puerta := StaticBody3D.new()
	puerta.set_script(load("res://scripts/3d/puerta_3d.gd"))
	var donde := casa.to_global(Vector3(puerta_x, 0, z1))
	puerta.configurar(Vector2i(floori(donde.x), floori(donde.z)), true)
	mundo.add_child(puerta)
	puerta.global_position = donde
	puerta.rotation.y = casa.rotation.y
	# Tejado a dos aguas (se esconde desde arriba si estás dentro)
	var tejado := Node3D.new()
	casa.add_child(tejado)
	var inclinacion := 0.42
	var subida := tan(inclinacion) * fondo / 2.0
	var tejas := Atrezo.mat("tejado", [Color(0.75, 0.45, 0.35), Color(0.55, 0.5, 0.48), Color(0.7, 0.55, 0.45)][i % 3], 1.0)
	for s in [-1.0, 1.0]:
		var faldon := Atrezo.caja(tejado, Vector3(ancho + 0.7, 0.14, fondo / 2.0 / cos(inclinacion) + 0.45), Vector3(0, ALTO_CASA + subida / 2.0 + 0.05, s * fondo / 4.0), tejas)
		faldon.rotation.x = s * inclinacion
	for s in [-1.0, 1.0]:  # hastiales (el triángulo de pared bajo el tejado)
		var hastial := MeshInstance3D.new()
		var prisma := PrismMesh.new()
		prisma.size = Vector3(fondo, subida, g)
		hastial.mesh = prisma
		hastial.material_override = fuera
		hastial.position = Vector3(s * ancho / 2.0, ALTO_CASA + subida / 2.0, 0)
		hastial.rotation.y = PI / 2.0
		tejado.add_child(hastial)
	Atrezo.caja(tejado, Vector3(ancho + 0.8, 0.12, 0.2), Vector3(0, ALTO_CASA + subida + 0.08, 0), tejas)  # cumbrera
	casas.append([casa, ancho, fondo, tejado])
	# Muebles
	var semilla := i * 31 + 7
	if clase == "tienda":
		_rotulo_tienda(casa, z1)
	if PuebloMueblado.amueblar(mundo, casa, clase, ancho, fondo, semilla):  # muebles nuevos (módulo "muebles")
		return
	match clase:
		"casa":
			_mueble(casa, "A", Vector3(x0 + 1.0, 0, z0 + g / 2.0 + 0.26), 0.0)
			_mueble(casa, "J", Vector3(x1 - g / 2.0 - 0.24, 0, z1 - 1.6), -PI / 2.0)
			Atrezo.cama(casa, Vector3(x1 - 1.3, 0, z0 + g / 2.0 + 1.02), 0.0, semilla)
			Atrezo.sofa(casa, Vector3(x0 + g / 2.0 + 0.44, 0, 0.6), PI / 2.0, semilla)
			Atrezo.alfombra(casa, Vector3(-0.3, 0, 0.6), 0.0)
			Atrezo.mesa(casa, Vector3(0.3, 0, -0.9), 0.0, semilla)
		"grande":
			# Salón (a la izquierda) y dormitorio (a la derecha del tabique)
			_mueble(casa, "A", Vector3(x0 + 1.0, 0, z0 + g / 2.0 + 0.26), 0.0)
			_mueble(casa, "A", Vector3(x1 - 0.8, 0, z1 - g / 2.0 - 0.26), PI)
			_mueble(casa, "J", Vector3(x1 - g / 2.0 - 0.24, 0, -0.2), -PI / 2.0)
			Atrezo.cama(casa, Vector3(x1 - 2.4, 0, z0 + g / 2.0 + 1.02), 0.0, semilla)
			Atrezo.estanteria(casa, Vector3(tabique - 0.32, 0, z0 + 1.0), -PI / 2.0, semilla)
			Atrezo.sofa(casa, Vector3(x0 + g / 2.0 + 0.44, 0, 0.8), PI / 2.0, semilla)
			Atrezo.alfombra(casa, Vector3(x0 + 2.5, 0, 0.8), 0.0)
			Atrezo.mesa(casa, Vector3(x0 + 3.4, 0, -1.6), 0.0, semilla)
		"tienda":
			# Estanterías en filas y mostrador
			for fila in 2:
				for k in 3:
					Atrezo.estanteria(casa, Vector3(x0 + 1.4 + k * 1.05, 0, z0 + 1.5 + fila * 2.3), 0.0, semilla + fila * 3 + k)
			_bloque_en(casa, Vector3(3.0, 1.0, 0.7), Vector3(x1 - 2.2, 0.5, 0.4), Atrezo.color(Color(0.4, 0.3, 0.22), 0.8))
			_mueble(casa, "J", Vector3(x1 - g / 2.0 - 0.24, 0, -1.4), -PI / 2.0)
			_mueble(casa, "A", Vector3(x1 - 1.0, 0, z0 + g / 2.0 + 0.26), 0.0)
			Atrezo.cajas(casa, Vector3(x0 + 0.8, 0, z1 - 1.0), semilla)


## Cartel encima de la puerta de la tienda.
func _rotulo_tienda(casa: Node3D, z1: float) -> void:
	var rotulo := Label3D.new()
	rotulo.text = "ГАСТРОНОМ\nGROCERIES · WHEN AVAILABLE"
	rotulo.font = load("res://assets/fuentes/RussoOne-Regular.ttf")
	rotulo.font_size = 52
	rotulo.line_spacing = -10
	rotulo.pixel_size = 0.0042  # los dos renglones caben en el alto de la tabla
	rotulo.modulate = Color("e6d9b8")
	rotulo.position = Vector3(0, ALTO_CASA + 0.35, z1 + 0.2)
	rotulo.shaded = true
	casa.add_child(rotulo)
	Atrezo.caja(casa, Vector3(4.6, 0.6, 0.08), Vector3(0, ALTO_CASA + 0.35, z1 + 0.15), Atrezo.color(Color("8c2a20"), 0.8))


## Pared recta con huecos (puertas y ventanas). "eje_x" = va a lo largo de X (en z = fijo);
## si no, a lo largo de Z (en x = fijo). "hacia_dentro" (+1/-1) es de qué lado va el yeso.
func _muro(casa: StaticBody3D, eje_x: bool, fijo: float, desde: float, hasta: float, huecos: Array, fuera: Material, dentro, hacia_dentro: float) -> void:
	var cursor := desde
	for h in huecos:
		var a: float = h[0] - h[1] / 2.0
		var b: float = h[0] + h[1] / 2.0
		_trozo(casa, eje_x, fijo, cursor, a, 0.0, ALTO_CASA, fuera, dentro, hacia_dentro)
		_trozo(casa, eje_x, fijo, a, b, 0.0, h[2], fuera, dentro, hacia_dentro, false)  # (el choque lo pone la ventana)
		_trozo(casa, eje_x, fijo, a, b, h[3], ALTO_CASA, fuera, dentro, hacia_dentro)
		if h[2] > 0.1:
			_ventana(casa, eje_x, fijo, h[0], h[1], h[2], h[3], -hacia_dentro)
		cursor = b
	_trozo(casa, eje_x, fijo, cursor, hasta, 0.0, ALTO_CASA, fuera, dentro, hacia_dentro)


func _trozo(casa: StaticBody3D, eje_x: bool, fijo: float, a: float, b: float, y0: float, y1: float, fuera: Material, dentro, hacia_dentro: float, con_choque := true) -> void:
	if b - a < 0.01 or y1 - y0 < 0.01:
		return
	var medio := (a + b) / 2.0
	var tam := Vector3(b - a, y1 - y0, GROSOR) if eje_x else Vector3(GROSOR, y1 - y0, b - a)
	var centro := Vector3(medio, (y0 + y1) / 2.0, fijo) if eje_x else Vector3(fijo, (y0 + y1) / 2.0, medio)
	if con_choque:
		_bloque_en(casa, tam, centro, fuera)
	else:
		Atrezo.caja(casa, tam, centro, fuera)
	if dentro and hacia_dentro != 0.0:
		var capa := Vector3(tam.x, tam.y, 0.02) if eje_x else Vector3(0.02, tam.y, tam.z)
		var mover := Vector3(0, 0, hacia_dentro * (GROSOR / 2.0 + 0.011)) if eje_x else Vector3(hacia_dentro * (GROSOR / 2.0 + 0.011), 0, 0)
		Atrezo.caja(casa, capa, centro + mover, dentro)


## Una ventana de verdad, como las de las casas nuevas: se rompe, se abre y se pasa por ella (módulo "hogar").
## Una de cada tres ya estaba rota. "hacia_fuera" (+1/-1) es de qué lado queda la calle.
func _ventana(casa: StaticBody3D, eje_x: bool, fijo: float, c: float, ancho: float, y0: float, y1: float, hacia_fuera: float) -> void:
	var v: Node3D = load("res://scripts/3d/casas/ventana_casa.gd").new()
	v.modelo_marco = "ventana_simple"
	v.tinte = Color(0.85, 0.83, 0.78)
	v.ancho = ancho
	v.bajo = y0
	v.alto = y1
	v.position = Vector3(c, 0, fijo) if eje_x else Vector3(fijo, 0, c)
	v.rotation.y = (0.0 if hacia_fuera > 0.0 else PI) if eje_x else hacia_fuera * PI / 2.0
	casa.add_child(v)
	var antes := v.position + Vector3(0, (y0 + y1) / 2.0, 0)
	if hash(Vector2(antes.x + casa.position.x, antes.z + casa.position.z)) % 3 == 0:
		v.set_meta("ya_rota", true)  # (la rompe el módulo al montarla, salvo que la partida guardada diga otra cosa)


## Caja con choque dentro de una casa.
func _bloque_en(casa: StaticBody3D, tam: Vector3, centro: Vector3, material: Material) -> void:
	Atrezo.caja(casa, tam, centro, material)
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tam
	forma.shape = caja
	forma.position = centro
	casa.add_child(forma)


## Armario ("A") o cajonera ("J") que se registra con E. Va en el mundo, para que se guarde.
func _mueble(casa: Node3D, letra: String, pos: Vector3, giro: float) -> void:
	var datos: Dictionary = mundo.MUEBLES[letra]
	var m := StaticBody3D.new()
	m.set_script(load("res://scripts/3d/mueble_3d.gd"))
	var donde := casa.to_global(pos)
	m.configurar(datos["clase"], datos, donde, casa.rotation.y + giro)
	mundo.add_child(m)
	m.global_position = donde


## Cosas por el suelo e infectados del pueblo (solo en partidas nuevas).
func _objetos_pueblo() -> void:
	var lista := [
		["l", 0, Vector3(-1.0, 0.05, 2.6), 1], ["t", 0, Vector3(1.5, 0.05, 2.8), 1],
		["a", 1, Vector3(1.0, 0.05, 1.5), 1], ["k", 1, Vector3(3.6, 0.05, 2.0), 1], ["c", 1, Vector3(-3.0, 0.05, 2.5), 3],
		["l", 2, Vector3(-2.0, 0.05, 1.2), 2], ["a", 2, Vector3(0.5, 0.05, -2.0), 2], ["l", 2, Vector3(2.0, 0.05, 2.5), 1], ["v", 2, Vector3(3.3, 0.05, -1.4), 1],
		["m", 3, Vector3(0.0, 0.05, 1.0), 2],
		["h", 4, Vector3(-2.0, 0.05, 2.0), 2], ["a", 4, Vector3(3.5, 0.05, 2.0), 1],
		["l", 5, Vector3(1.0, 0.05, 1.5), 1], ["t", 5, Vector3(-2.0, 0.05, -2.5), 2],
	]
	for o in lista:
		var casa: Node3D = casas[o[1]][0]
		mundo._crear_objeto(o[0], casa.to_global(o[2]), o[3])
	# Infectados: unos por la calle y otros encerrados en las casas
	for p in [Vector3(-12, 0, 0.5), Vector3(14, 0, -1.5), Vector3(3, 0, 12)]:
		mundo.crear_enemigo(to_global(p))
	for c in [[1, Vector3(2.5, 0, 0.5)], [4, Vector3(-1.0, 0, 2.0)]]:
		var casa: Node3D = casas[c[0]][0]
		mundo.crear_enemigo(casa.to_global(c[1]))
