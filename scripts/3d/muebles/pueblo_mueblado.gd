class_name PuebloMueblado
extends RefCounted
## THORNVILLE CON MUEBLES NUEVOS: reparte en cuartos las casas viejas del pueblo (lugar_3d.gd) y arma la plaza y los patios.
## Con el interruptor "casas_nuevas" apagado (menú F2) todo queda como antes.

const GROSOR := 0.24
const ALTO := 3.0

## Plaza y juegos (el pueblo mira a la carretera, que va por z = 0): id, x, z, giro
const PLAZA := [
	["kiosco", -4.9, 9.3, PI], ["maquina_soda", -2.3, 8.5, PI], ["cabina_telefono", 2.4, 9.0, PI], ["buzon_correo", 4.0, 8.3, PI], ["poste_cola", -6.4, 8.0, 0.4],
	["tanque_kvas", 5.8, 11.6, -PI / 2], ["mesa_ajedrez", -5.0, 13.6, 0.1], ["mesa_ajedrez", -5.2, 17.4, -0.15], ["banco_plaza", 4.2, 17.0, -PI / 2], ["banco_plaza", 0.0, 20.4, PI],
	["urna", 4.2, 18.4, 0.0], ["urna", 1.3, 20.4, 0.0], ["urna", -3.0, 11.0, 0.0],
	["columpio", -11.6, 11.2, 0.0], ["arenero", -9.6, 15.0, 0.1], ["calesita", -13.0, 15.4, 0.0], ["tobogan", -9.4, 19.6, 0.0], ["subibaja", -12.9, 19.6, 0.5], ["perekladina", 10.5, 12.0, 0.0],
	["banco_plaza", -11.2, 8.4, 0.0], ["sacudidor_alfombras", 10.8, 16.0, 0.2]]


const BANO_Z := 1.6  # dónde empieza el baño (contra la fachada, a la derecha de la entrada)
const TABIQUE := 0.35  # en las casas chicas, la pared entre la sala y el dormitorio
const PASO_ALTO := 2.1
const PARED := GROSOR / 2.0 + 0.02


## Las paredes de adentro que hacen falta para que haya baño: [eje x, fijo, desde, hasta, huecos] como en lugar_3d._muro.
static func paredes_bano(mundo, clase: String, ancho: float, fondo: float) -> Array:
	if clase == "tienda" or mundo.modulo("muebles") == null or not Fisica.on("casas_nuevas"):
		return []
	var borde := ancho / 2.0 - GROSOR / 2.0
	var hondo := fondo / 2.0 - GROSOR / 2.0
	if clase == "grande":
		var t := ancho / 2.0 - 4.2
		return [[true, BANO_Z, t + GROSOR / 2.0, borde, [[t + 0.95, 0.9, 0.0, PASO_ALTO]]]]
	return [[false, TABIQUE, -hondo, hondo, [[-0.2, 1.0, 0.0, PASO_ALTO], [BANO_Z + 0.85, 0.9, 0.0, PASO_ALTO]]],
		[true, BANO_Z, TABIQUE + GROSOR / 2.0, borde, []]]


## Reparte la casa en cuartos y los amuebla. Devuelve false si hay que dejar los muebles de antes.
static func amueblar(mundo, casa: Node3D, clase: String, ancho: float, fondo: float, semilla: int) -> bool:
	var m: Node = mundo.modulo("muebles")
	if m == null or not Fisica.on("casas_nuevas"):
		return false
	var a := -ancho / 2.0 + GROSOR / 2.0 + 0.02
	var b := -a
	var c := -fondo / 2.0 + GROSOR / 2.0 + 0.02
	var d := -c
	var px := -ancho / 4.0
	var entrada := {"pos": Vector2(px, d), "lado": "s", "ancho": 1.0}
	var norte := func(x): return {"pos": Vector2(x, c), "lado": "n", "ancho": 1.1, "alfeizar": 0.95}
	var oeste := {"pos": Vector2(a, 0), "lado": "o", "ancho": 1.1, "alfeizar": 0.95}
	var este := {"pos": Vector2(b, 0), "lado": "e", "ancho": 1.1, "alfeizar": 0.95}
	var frente := {"pos": Vector2(ancho / 4.0, d), "lado": "s", "ancho": 1.1, "alfeizar": 0.95}
	var hab := {"padre": casa, "y": 0.055, "alto": ALTO, "piso": 0, "huecos": [], "semilla": semilla, "riqueza": 0.35 + fmod(semilla * 0.37, 0.5), "estado": 0.2 + fmod(semilla * 0.23, 0.6), "lampara": true}
	var cuartos := []
	match clase:
		"tienda":
			frente["ancho"] = 3.2
			frente["alfeizar"] = 0.6
			cuartos = [["tienda", Rect2(a, c, b - a, d - c), [entrada], [norte.call(px), norte.call(-px), oeste, este, frente]]]
		"grande":
			# A la derecha del tabique, el dormitorio; a la izquierda, sala delante y cocina detrás
			var t := ancho / 2.0 - 4.2
			var paso := {"ancho": 1.1}
			var i := t - GROSOR / 2.0 - 0.02
			var corte := -1.1
			cuartos = [
				["cocina", Rect2(a, c, i - a, corte - c), [_abierto(Vector2((a + i) / 2.0, corte), "s")], [norte.call(px)]],
				["sala", Rect2(a, corte, i - a, d - corte), [entrada, paso.merged({"pos": Vector2(i, -0.4), "lado": "e"}), _abierto(Vector2((a + i) / 2.0, corte), "n")], [oeste]],
				["dormitorio", Rect2(t + PARED, c, b - t - PARED, BANO_Z - PARED - c), [paso.merged({"pos": Vector2(t + PARED, -0.4), "lado": "o"}), {"pos": Vector2(t + 0.95, BANO_Z - PARED), "lado": "s", "ancho": 0.9}], [este, norte.call(-px)]],
				["bano", Rect2(t + PARED, BANO_Z + PARED, b - t - PARED, d - BANO_Z - PARED), [{"pos": Vector2(t + 0.95, BANO_Z + PARED), "lado": "n", "ancho": 0.9}], [frente]]]
		_:
			# A la izquierda, la sala con la cocina detrás; a la derecha del tabique, el dormitorio y el baño
			var corte := -0.9
			var i := TABIQUE - PARED
			var e := TABIQUE + PARED
			cuartos = [
				["cocina", Rect2(a, c, i - a, corte - c), [_abierto(Vector2((a + i) / 2.0, corte), "s")], [norte.call(px)]],
				["sala", Rect2(a, corte, i - a, d - corte), [entrada, {"pos": Vector2(i, -0.2), "lado": "e", "ancho": 1.0}, {"pos": Vector2(i, BANO_Z + 0.85), "lado": "e", "ancho": 0.9}, _abierto(Vector2((a + i) / 2.0, corte), "n")], [oeste]],
				["dormitorio", Rect2(e, c, b - e, BANO_Z - PARED - c), [{"pos": Vector2(e, -0.2), "lado": "o", "ancho": 1.0}], [este, norte.call(-px)]],
				["bano", Rect2(e, BANO_Z + PARED, b - e, d - BANO_Z - PARED), [{"pos": Vector2(e, BANO_Z + 0.85), "lado": "o", "ancho": 0.9}], [frente]]]
	for k in cuartos.size():
		var q: Array = cuartos[k]
		m.amueblar(hab.merged({"tipo": q[0], "rect": q[1], "puertas": q[2], "ventanas": q[3], "semilla": semilla + k * 101}, true))
	return true


# Paso entre dos cuartos que no tienen pared en medio.
static func _abierto(pos: Vector2, lado: String) -> Dictionary:
	return {"pos": pos, "lado": lado, "ancho": 1.6}


## La plaza con su quiosco y sus juegos, y los patios de detrás de las casas.
static func plaza(mundo, pueblo: Node3D, casas: Array, frente: float) -> void:
	var m: Node = mundo.modulo("muebles")
	if m == null or not Fisica.on("casas_nuevas"):
		return
	for p in PLAZA:
		var alto := 0.05 if absf(p[1]) < 7.0 else 0.0
		m.crear(p[0], pueblo, Transform3D(Basis(Vector3.UP, p[3]), Vector3(p[1], alto, p[2])))
	var patio := ["tendedero", "palomar", "tronco_hacha", "bomba_agua", "tendedero_vacio", "contenedor"]
	for i in casas.size():
		var c: Array = casas[i]
		var lado: int = c[1]
		var z: float = lado * (frente + c[3] + 2.4)
		var giro := 0.0 if lado > 0 else PI
		var x: float = c[0]
		for k in 2:
			m.crear(patio[(i * 2 + k) % patio.size()], pueblo, Transform3D(Basis(Vector3.UP, giro + 0.1), Vector3(x - 2.0 + k * 4.2, 0, z)))
		m.crear("cucha" if i % 2 == 0 else "tacho", pueblo, Transform3D(Basis(Vector3.UP, giro), Vector3(x + c[2] / 2.0 + 0.8, 0, lado * (frente + c[3] - 1.0))))
		m.crear("tacho", pueblo, Transform3D(Basis(Vector3.UP, giro + PI), Vector3(x + c[2] / 2.0 - 0.4, 0, lado * (frente - 0.6))))
