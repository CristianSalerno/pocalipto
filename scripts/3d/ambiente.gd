extends RefCounted
## AMBIENTACIÓN POSTAPOCALÍPTICA (lote 6 del mundo vivo, interruptor "ambiente" en F2).
## Todo sale de reglas (mismo mapa = mismas cosas en el mismo sitio):
##   - postes de luz de madera con cables a lo largo de las carreteras, cada 38 m, del mismo lado;
##     algunos torcidos, alguno caído (sin cables) o cortado
##   - farolas, contenedores y papeleras en las carreteras cerca del barrio (hasta 170 m)
##   - cartel grande de pueblo donde cada carretera sale del barrio (a 140 m)
##   - vehículos parados en la ruta, siempre con una historia (scripts/3d/pueblos/escenas_ruta.gd)
##   - escenas: BARRICADA (vallas,
##     cajas, bidones y neumáticos cortando un carril; 3 %) y CAMPAMENTO (tienda, fogata apagada,
##     troncos para sentarse, cajas; 2,5 % de las parcelas de campo, lejos de la carretera)
##   - cercas de madera rotas paralelas a la carretera en pradera y campo de cultivo (a tramos)
##   - carteles torcidos y basura en las banquinas; manchas de aceite en el asfalto
##   - casas dañadas: la mitad de las cabañas en ruinas ahora son casas de material (ver casa())
## TELAS AL VIENTO (lote 7, interruptor "telas"; no usan el azar de lo demás, salen de un hash del sitio):
##   - un trapo o bandera rota atada a uno de cada 6 postes de luz que siguen en pie
##   - una lona azul colgada en cada barricada
##   - un trapo colgado de una de cada 10 cercas
##   - en cada campamento, un tendedero (dos estacas y una soga) con 3 prendas

const Flora = preload("res://scripts/3d/flora.gd")
const MG = preload("res://scripts/3d/mundo_grande.gd")
const EscenasRuta = preload("res://scripts/3d/pueblos/escenas_ruta.gd")
const VidaDelCamino = preload("res://scripts/3d/pueblos/vida_del_camino.gd")
const MatCasa = preload("res://scripts/3d/casas/materiales_casa.gd")
const SEPARACION_POSTES := 38.0
## Colores de las telas: rojo desteñido, lona azul, blanco sucio, verde oliva, amarillo gastado
const COLORES_TELA := [Color(0.45, 0.13, 0.1), Color(0.15, 0.3, 0.5), Color(0.72, 0.7, 0.64), Color(0.3, 0.33, 0.18), Color(0.62, 0.5, 0.2)]

## nombre -> [modelo, alto en metros, color: "" normal, "oxido" o "gris"]
const MODELOS := {
	"tienda": ["tent_1", 2.1, ""],
	"fogata": ["bonfire_1", 0.25, ""],
	"troncos": ["logs_1", 0.35, ""],
	"contenedor": ["dumpster_1", 1.6, "oxido"],
	"farola": ["street_light_1", 6.5, "gris"],
	"cono": ["traffic_cone_1", 0.65, ""],
	"cartel_pueblo": ["town_sign_1", 4.0, ""],
	"barricada": ["barrier_trash_1", 2.0, ""],
	"valla": ["metal_fence_1", 2.4, "oxido"],
	"cerca": ["fence_5", 1.15, ""],
	"cerca_corta": ["fence_4", 1.1, ""],
	"cartel": ["sign_3", 2.8, ""],
	"cartel_bajo": ["sign_2", 1.3, ""],
	"flecha": ["arrow_sign_1", 2.0, ""],
	"papelera": ["trashcan_2", 1.4, "oxido"],
	"cajas": ["cardboard_boxes_1", 0.5, ""],
	"cajas_altas": ["cardboard_boxes_3", 1.6, ""],
	"bidon": ["barrel_1", 1.0, "oxido"],
	"caja": ["crate_2", 0.8, ""],
	"bolsas": ["trash_bags_1", 0.5, ""],
	"neumatico": ["tires_1", 1.0, ""],
	"arbol_seco": ["dead_tree_3", 6.0, ""],
}

var mg: Node
var _cache := {}
var _poste: Mesh
var _mat_cable: StandardMaterial3D
var _textura_mancha: ImageTexture
var _malla_tela: Mesh


func _init(p_mg: Node) -> void:
	mg = p_mg


func olvidar(c = null) -> void:
	if c == null:
		_cache.clear()
	else:
		_cache.erase(c)


func _suelo(x: float, z: float) -> float:
	return mg.relieve.pisable(x, z) + MG.SUELO_Y


## Lo que hay en una parcela: "modelo" -> [Transform3D], más "postes", "cables", "manchas" y "choques".
func datos(c: Vector2i) -> Dictionary:
	if _cache.has(c):
		return _cache[c]
	var d := calcular(c)
	_cache[c] = d
	return d


## Guarda lo calculado en otro hilo (lo hace mundo_grande.gd al enganchar la parcela).
func guardar(c: Vector2i, d: Dictionary) -> void:
	_cache[c] = d


## Lo mismo que datos(), sin tocar la caché (vale para un hilo aparte: no toca nodos).
func calcular(c: Vector2i) -> Dictionary:
	var d := {"postes": [], "cables": PackedVector3Array(), "manchas": [], "choques": [], "telas": [], "autos": [], "sangre": [], "pueblos": {}, "escenas": [], "bicis": []}
	var telas: bool = MundoVivo.on("telas")
	var rnd: RandomNumberGenerator = mg._azar_de(c, 606)
	var zona := Rect2(c.x * MG.TAM, c.y * MG.TAM, MG.TAM, MG.TAM)
	var medio: float = MG.ANCHO_CARRETERA * 0.5
	# Las carreteras que cruzan la parcela: [coordenada fija, va de este a oeste]
	var tramos := []
	for cz in mg.carreteras_x:
		if cz >= zona.position.y - 12.0 and cz < zona.end.y + 12.0:
			tramos.append([cz, true])
	for cx in mg.carreteras_z:
		if cx >= zona.position.x - 12.0 and cx < zona.end.x + 12.0:
			tramos.append([cx, false])
	if mg.red:  # donde la carretera nueva se fue para otro lado, lo de la vieja no se pone
		tramos = tramos.filter(func(tr): return mg.red.sigue_recta(tr[1], tr[0], zona.position.x if tr[1] else zona.position.y, zona.end.x if tr[1] else zona.end.y))
		_postes_de_la_red(d, c)
	for tr in tramos:
		var fijo: float = tr[0]
		var eo: bool = tr[1]
		var lado := 1.0 if absi(hash(int(fijo))) % 2 == 0 else -1.0  # de qué lado van los postes
		var desde: float = zona.position.x if eo else zona.position.y
		# --- Postes y cables
		var k0 := ceili(desde / SEPARACION_POSTES)
		var k1 := floori((desde + MG.TAM - 0.01) / SEPARACION_POSTES)
		for k in range(k0, k1 + 1):
			var p := _poste_en(fijo, eo, lado, k)
			if p.is_empty():
				continue
			d["postes"].append(p["t"])
			if p["estado"] != "caido" and p["estado"] != "cortado":
				d["choques"].append([Transform3D(Basis(), p["t"].origin + Vector3(0, 2.0, 0)), Vector3(0.3, 4.0, 0.3)])
			var sig := _poste_en(fijo, eo, lado, k + 1)
			if p["estado"] in ["bien", "torcido"] and not sig.is_empty() and sig["estado"] in ["bien", "torcido"]:
				_cables(d["cables"], p["t"], sig["t"], hash(Vector2i(k, int(fijo))))
			var ht := absi(hash(Vector3i(k, int(fijo), 41)))
			if telas and p["estado"] in ["bien", "torcido"] and ht % 6 == 0:
				var tam := Vector3(0.7 + ht % 5 * 0.08, 0.45 + ht % 3 * 0.1, 1.0)
				_tela(d, p["t"].orthonormalized() * Transform3D(Basis().scaled(tam), Vector3(0.1, 5.0 + ht % 4 * 0.3, 0)), ht, 1.0)
		# --- Mobiliario cerca del barrio: farolas del otro lado, papeleras y contenedores
		var largo := 0.0
		while largo < MG.TAM:
			var a := desde + largo + 15.0
			largo += 30.0
			var pos := _en_tramo(fijo, eo, a, -lado * (medio + 1.6))
			var cerca: float = _dist_rect(mg.barrio, pos.x, pos.z)
			if cerca < 6.0 or cerca > 170.0 or not zona.has_point(Vector2(pos.x, pos.z)) or mg._reservado(pos.x, pos.z, 2.0) or _cruce(pos, eo) or (mg.costa and mg.costa.impide(pos.x, pos.z, eo)):
				continue
			var giro := (0.0 if eo else PI / 2.0) + (PI if lado > 0 else 0.0)
			var t := Transform3D(Basis(Vector3.UP, giro), Vector3(pos.x, _suelo(pos.x, pos.z), pos.z))
			var tirada := rnd.randf()
			if tirada < 0.1:  # farola caída
				t.basis = Basis(Vector3.UP, giro + PI / 2.0) * Basis(Vector3.FORWARD, PI / 2.0 - 0.05)
				t.origin += t.basis.y * 0.2
				_poner(d, "farola", t)
			else:
				if tirada < 0.3:
					t.basis = t.basis * Basis(Vector3.RIGHT, rnd.randf_range(0.1, 0.22))
				_poner(d, "farola", t)
				d["choques"].append([Transform3D(Basis(), t.origin + Vector3(0, 1.5, 0)), Vector3(0.3, 3.0, 0.3)])
			if rnd.randf() < 0.3:
				var q := _en_tramo(fijo, eo, a + 4.0, -lado * (medio + 2.2))
				var nombre := "contenedor" if rnd.randf() < 0.35 else "papelera"
				var tq := Transform3D(Basis(Vector3.UP, giro + rnd.randf_range(-0.4, 0.4)), Vector3(q.x, _suelo(q.x, q.z), q.z))
				if rnd.randf() < 0.25:
					tq.basis = tq.basis * Basis(Vector3.RIGHT, PI / 2.0)  # volcado
					tq.origin.y += 0.5
				_poner(d, nombre, tq)
				d["choques"].append([tq, Vector3(1.8, 1.6, 1.0) if nombre == "contenedor" else Vector3(0.8, 1.4, 0.8)])
		# --- Cartel del pueblo donde la carretera sale del barrio
		for borde in ([mg.barrio.position.x - 140.0, mg.barrio.end.x + 140.0] if eo else [mg.barrio.position.y - 140.0, mg.barrio.end.y + 140.0]):
			var pos := _en_tramo(fijo, eo, borde, lado * (medio + 4.5))
			if zona.has_point(Vector2(pos.x, pos.z)) and not _cruce(pos, eo):
				var giro := (0.0 if eo else PI / 2.0) + rnd.randf_range(-0.15, 0.15)
				var t := Transform3D(Basis(Vector3.UP, giro) * Basis(Vector3.FORWARD, 0.08), Vector3(pos.x, _suelo(pos.x, pos.z) - 0.1, pos.z))
				_poner(d, "cartel_pueblo", t)
				d["choques"].append([t, Vector3(5.0, 4.0, 0.6)])
		if _dist_rect(mg.barrio, zona.get_center().x, zona.get_center().y) < 40.0:
			continue  # dentro del barrio, lo demás no
		var centro := desde + MG.TAM * 0.5
		# --- Un vehículo con su historia: sin nafta, atacado, éxodo, choque en cadena, control... (escenas_ruta.gd,
		# con su propia tirada). En una de cada dos parcelas hay uno seguro: ~130 m sin ver ninguno como mucho.
		if fijo >= (zona.position.y if eo else zona.position.x) and fijo < (zona.end.y if eo else zona.end.x):
			var azar: RandomNumberGenerator = mg._azar_de(c, 7031 + int(fijo) + (1 if eo else 0))
			EscenasRuta.poner(self, d, azar, fijo, eo, desde, posmod(c.x + c.y, 2) == 0)
		# --- Escena: barricada cortando un carril
		if d["escenas"].is_empty() and rnd.randf() < 0.03:
			var carril := 1.0 if rnd.randf() < 0.5 else -1.0
			var pos := _en_tramo(fijo, eo, centro, carril * medio * 0.5)
			if not _cruce(pos, eo):
				var dir := (0.0 if eo else PI / 2.0) + PI / 2.0
				var base := Transform3D(Basis(Vector3.UP, dir + rnd.randf_range(-0.2, 0.2)), Vector3(pos.x, _suelo(pos.x, pos.z) + 0.02, pos.z))
				_poner(d, "barricada", base)
				if telas:
					_tela(d, base * Transform3D(Basis().scaled(Vector3(2.2, 1.3, 1)), Vector3(-1.3, 1.9, 0.66)), 1, 0.0)
				d["choques"].append([base * Transform3D(Basis(), Vector3(0, 1.0, 0)), Vector3(3.6, 2.0, 1.2)])
				for v in [[Vector3(0, 0, -2.2), 0.1], [Vector3(-1.0, 0, 2.0), -0.15]]:
					var t: Transform3D = base * Transform3D(Basis(Vector3.UP, v[1]), v[0])
					_poner(d, "valla", t)
					d["choques"].append([t * Transform3D(Basis(), Vector3(0, 1.2, 0)), Vector3(3.0, 2.4, 0.2)])
				for v in [["neumatico", Vector3(2.6, 0, 0.6)], ["bidon", Vector3(-2.7, 0, -0.5)], ["caja", Vector3(2.4, 0, -1.4)], ["caja", Vector3(2.6, 0.8, -1.3)], ["cono", Vector3(0, 0, 4.5)], ["cono", Vector3(1.5, 0, 6.5)]]:
					_poner(d, v[0], base * Transform3D(Basis(Vector3.UP, rnd.randf() * TAU), v[1]))
		# --- Cercas de madera rotas del otro lado (en pradera y cultivos)
		var x := 0.0
		while x < MG.TAM:
			var a := desde + x + 3.0
			x += 6.0
			var pos := _en_tramo(fijo, eo, a, -lado * (medio + 9.0))
			var b: String = mg.bioma(pos.x, pos.z)
			if not (b in ["pradera", "campo"]) or mg._ruido_detalle.get_noise_2d(a * 0.06, fijo) < -0.05 or _cruce(pos, eo) or not _libre(pos):
				continue
			var tirada := rnd.randf()
			if tirada < 0.12:
				continue  # tramo que falta
			var t := Transform3D(Basis(Vector3.UP, 0.0 if eo else PI / 2.0), Vector3(pos.x, _suelo(pos.x, pos.z) - 0.03, pos.z))
			if tirada < 0.28:
				t.basis = t.basis * Basis(Vector3.RIGHT, rnd.randf_range(0.2, 0.6) * (1.0 if rnd.randf() < 0.5 else -1.0))
			_poner(d, "cerca", t)
			var hc := absi(hash(Vector2i(int(a), int(fijo) + 77)))
			if telas and hc % 10 == 0:
				_tela(d, t * Transform3D(Basis(Vector3.UP, 0.1).scaled(Vector3(0.65, 0.6, 1)), Vector3(-1.5 + hc % 3, 1.05, 0.09)), hc, 0.0)
			d["choques"].append([t * Transform3D(Basis(), Vector3(0, 0.6, 0)), Vector3(5.8, 1.2, 0.2)])
		# --- Carteles torcidos, basura en las banquinas y manchas de aceite
		if rnd.randf() < 0.08:
			var pos := _en_tramo(fijo, eo, centro + rnd.randf_range(-25, 25), lado * (medio + 2.2))
			if not _cruce(pos, eo):
				var nombre: String = ["cartel", "cartel_bajo", "flecha"][rnd.randi() % 3]
				_poner(d, nombre, Transform3D(Basis(Vector3.UP, (0.0 if eo else PI / 2.0) + rnd.randf_range(-0.4, 0.4)) * Basis(Vector3.FORWARD, rnd.randf_range(-0.25, 0.25)), Vector3(pos.x, _suelo(pos.x, pos.z) - 0.1, pos.z)))
		for i in 10:
			if rnd.randf() > 0.3:
				continue
			var pos := _en_tramo(fijo, eo, desde + rnd.randf() * MG.TAM, (1.0 if rnd.randf() < 0.5 else -1.0) * rnd.randf_range(medio + 0.8, medio + 5.0))
			if _cruce(pos, eo) or not _libre(pos):
				continue
			var nombre: String = ["bolsas", "cajas", "neumatico", "bidon", "cono", "cajas"][rnd.randi() % 6]
			var t := Transform3D(Basis(Vector3.UP, rnd.randf() * TAU), Vector3(pos.x, _suelo(pos.x, pos.z) - 0.03, pos.z))
			if nombre in ["bidon", "cono"] and rnd.randf() < 0.6:
				t.basis = t.basis * Basis(Vector3.FORWARD, PI / 2.0)
				t.origin.y += 0.3 if nombre == "bidon" else 0.22
			_poner(d, nombre, t)
		for i in 2:
			if rnd.randf() < 0.5:
				var pos := _en_tramo(fijo, eo, desde + rnd.randf() * MG.TAM, rnd.randf_range(-medio + 0.8, medio - 0.8))
				d["manchas"].append(Transform3D(Basis(Vector3.UP, rnd.randf() * TAU).scaled(Vector3.ONE * rnd.randf_range(1.2, 2.8)), pos))
	# --- Campamento abandonado o auto perdido en el campo (lejos de las carreteras)
	var p := Vector3(zona.position.x + rnd.randf_range(10, 54), 0, zona.position.y + rnd.randf_range(10, 54))
	var tirada := rnd.randf()
	if _dist_rect(mg.barrio, p.x, p.z) > 60.0 and not mg.en_carretera(p.x, p.z, 15.0) and _libre(p):
		var b: String = mg.bioma(p.x, p.z)
		if tirada < 0.025 and b in ["pradera", "bosque", "secarral"]:
			var base := Transform3D(Basis(Vector3.UP, rnd.randf() * TAU), Vector3(p.x, _suelo(p.x, p.z), p.z))
			_poner(d, "tienda", base * Transform3D(Basis(), Vector3(0, -0.05, -3.0)))
			d["choques"].append([base * Transform3D(Basis(), Vector3(0, 1.0, -3.0)), Vector3(2.6, 2.0, 3.6)])
			_poner(d, "fogata", base * Transform3D(Basis(), Vector3(0, 0, 1.0)))
			_poner(d, "troncos", base * Transform3D(Basis(Vector3.UP, 0.3), Vector3(-1.6, 0, 1.4)))
			_poner(d, "troncos", base * Transform3D(Basis(Vector3.UP, 1.9), Vector3(1.4, 0, 2.2)))
			_poner(d, "caja", base * Transform3D(Basis(Vector3.UP, 0.5), Vector3(2.2, 0, -2.2)))
			_poner(d, "bidon", base * Transform3D(Basis(), Vector3(-2.3, 0, -2.0)))
			_poner(d, "bolsas", base * Transform3D(Basis(Vector3.UP, 2.0), Vector3(-1.2, 0, -5.2)))
			_poner(d, "cajas", base * Transform3D(Basis(Vector3.UP, 1.0), Vector3(2.5, 0, 0.4)))
			if telas:
				_tendedero(d, base, absi(hash(c)))
	if mg.mundo.mundo_lleno:  # rutas con curvas, caminos de tierra, senderos y campo (con su propio azar)
		VidaDelCamino.poner(self, d, c)
	return d


## El poste número k de una carretera: {} si no hay (barrio, lago, cruce...).
func _poste_en(fijo: float, eo: bool, lado: float, k: int) -> Dictionary:
	var a := k * SEPARACION_POSTES
	var pos := _en_tramo(fijo, eo, a, lado * (MG.ANCHO_CARRETERA * 0.5 + 4.2))
	if mg.barrio.grow(15.0).has_point(Vector2(pos.x, pos.z)) or mg._reservado(pos.x, pos.z, 3.0) or mg.bioma(pos.x, pos.z) == "lago" or _cruce(pos, eo, 6.0) or (mg.costa and mg.costa.impide(pos.x, pos.z, eo)):
		return {}
	return _un_poste(pos, 0.0 if eo else PI / 2.0, absi(hash(Vector3i(k, int(fijo), 7))) % 1000 / 1000.0)


## Los postes de las carreteras principales que doblan: siguen la curva, y en los túneles se cortan.
func _postes_de_la_red(d: Dictionary, c: Vector2i) -> void:
	var red: RedCaminos = mg.red
	var vistas := {}
	for e in red.tramos_de(c):
		if red.nivel_de(e) == RedCaminos.PRINCIPAL:
			vistas[red.via_de(e)] = true
	var zona := Rect2(Vector2(c) * MG.TAM, Vector2.ONE * MG.TAM)
	for via: int in vistas:
		for k in range(1, floori(red.vias[via].largo / SEPARACION_POSTES)):
			var eje: Vector2 = red.punto(via, k * SEPARACION_POSTES)[0]
			if not zona.has_point(eje):
				continue
			var p := _poste_red(via, k)
			if p.is_empty():
				continue
			d["postes"].append(p["t"])
			if p["estado"] != "caido" and p["estado"] != "cortado":
				d["choques"].append([Transform3D(Basis(), p["t"].origin + Vector3(0, 2.0, 0)), Vector3(0.3, 4.0, 0.3)])
			var sig := _poste_red(via, k + 1)
			if p["estado"] in ["bien", "torcido"] and not sig.is_empty() and sig["estado"] in ["bien", "torcido"]:
				_cables(d["cables"], p["t"], sig["t"], hash(Vector2i(k, via + 5000)))


func _poste_red(via: int, k: int) -> Dictionary:
	var red: RedCaminos = mg.red
	var v: Dictionary = red.vias[via]
	var s := k * SEPARACION_POSTES
	if s > v.largo - 4.0:
		return {}
	var q: Array = red.punto(via, s)
	var eje: Vector2 = q[0]
	var u: Vector2 = q[1]
	var eo := absf(u.x) > absf(u.y)
	if absf(u.x if eo else u.y) > 0.9999 and red.sigue_recta(eo, eje.y if eo else eje.x, (eje.x if eo else eje.y) - 40.0, (eje.x if eo else eje.y) + 40.0):
		return {}  # ahí ya los pone la carretera recta
	var p := eje + Vector2(-u.y, u.x) * (MG.ANCHO_CARRETERA * 0.5 + 4.2) * (1.0 if via % 2 == 0 else -1.0)
	if red.tunel(eje.x, eje.y, 8.0) > -INF or red.cerca(p.x, p.y).x < 1.4 or mg._reservado(p.x, p.y, 3.0) or mg.bioma(p.x, p.y) == "lago" or mg.barrio.grow(15.0).has_point(p) or (mg.costa and mg.costa.impide(p.x, p.y, eo)):
		return {}
	return _un_poste(Vector3(p.x, 0.0, p.y), atan2(-u.y, u.x), absi(hash(Vector3i(k, via, 77))) % 1000 / 1000.0)


## h (0..1) decide si está sano, torcido, cortado o caído. giro: hacia dónde va la carretera.
func _un_poste(pos: Vector3, giro: float, h: float) -> Dictionary:
	var t := Transform3D(Basis(Vector3.UP, giro + PI / 2.0), Vector3(pos.x, _suelo(pos.x, pos.z) - 0.2, pos.z))
	var estado := "bien"
	if h < 0.04:
		estado = "caido"
		t.basis = Basis(Vector3.UP, giro + PI / 2.0 + 0.4) * Basis(Vector3.RIGHT, PI / 2.0 - 0.06)
		t.origin.y += 0.25
	elif h < 0.08:
		estado = "cortado"
		t.basis = t.basis.scaled(Vector3(1, 0.12, 1))
	elif h < 0.22:
		estado = "torcido"
		t.basis = t.basis * Basis(Vector3.RIGHT, (h - 0.15) * 2.4)
	return {"t": t, "estado": estado}


## Tres cables colgando (con comba) entre dos postes; a veces uno se cortó y cuelga hasta el suelo.
func _cables(lista: PackedVector3Array, a: Transform3D, b: Transform3D, semilla: int) -> void:
	for i in 3:
		var pa := a * Vector3(-0.65 + 0.65 * i, 7.05, 0)
		var pb := b * Vector3(-0.65 + 0.65 * i, 7.05, 0)
		if absi(semilla + i * 31) % 23 == 0:
			pb = pa.lerp(pb, 0.35)
			pb.y = _suelo(pb.x, pb.z) + 0.05  # cortado: cuelga hasta el suelo
		var antes := pa
		for s in range(1, 11):
			var f := s / 10.0
			var q := pa.lerp(pb, f)
			q.y -= 1.1 * 4.0 * f * (1.0 - f)
			lista.append(antes)
			lista.append(q)
			antes = q


## Una tela: t la pone (con su tamaño en la escala), semilla elige el color, bandera 1 = atada del costado.
func _tela(d: Dictionary, t: Transform3D, semilla: int, bandera: float) -> void:
	d["telas"].append([t, COLORES_TELA[semilla % COLORES_TELA.size()], bandera])


## Tendedero del campamento: dos estacas (el poste de luz achicado), la soga y tres prendas colgadas.
func _tendedero(d: Dictionary, base: Transform3D, semilla: int) -> void:
	var a := base * Vector3(-3.6, 0, 0.5)
	var b := base * Vector3(-3.6, 0, 4.5)
	var puntas := []
	for q in [a, b]:
		var t := Transform3D(base.basis.orthonormalized().scaled(Vector3(0.6, 0.25, 0.6)), Vector3(q.x, _suelo(q.x, q.z) - 0.05, q.z))
		d["postes"].append(t)
		puntas.append(t * Vector3(0, 7.05, 0))
	var antes: Vector3 = puntas[0]
	for s in range(1, 9):
		var f := s / 8.0
		var q: Vector3 = puntas[0].lerp(puntas[1], f)
		q.y -= 0.25 * 4.0 * f * (1.0 - f)
		d["cables"].append(antes)
		d["cables"].append(q)
		antes = q
	var dir: Vector3 = (puntas[1] - puntas[0]).normalized()
	var giro := Basis(dir, Vector3.UP, dir.cross(Vector3.UP))
	for i in 3:
		var f := 0.22 + i * 0.26
		var q: Vector3 = puntas[0].lerp(puntas[1], f)
		q.y -= 0.25 * 4.0 * f * (1.0 - f) + 0.02
		var tam := Vector3(0.55 + (semilla + i) % 3 * 0.15, 0.5 + (semilla + i * 7) % 4 * 0.12, 1.0)
		_tela(d, Transform3D(giro.scaled(tam), q - dir * tam.x * 0.5), semilla + i * 3, 0.0)


func _poner(d: Dictionary, nombre: String, t: Transform3D) -> void:
	if not d.has(nombre):
		d[nombre] = []
	d[nombre].append(t)


## Punto sobre una carretera: "a" a lo largo, "lado" metros hacia un costado.
func _en_tramo(fijo: float, eo: bool, a: float, lado: float) -> Vector3:
	return Vector3(a, 0, fijo + lado) if eo else Vector3(fijo + lado, 0, a)


## ¿Está cerca de una carretera que cruza (la otra dirección)?
func _cruce(p: Vector3, eo: bool, margen := 9.0) -> bool:
	if mg.red and mg.red.cerca(p.x, p.z, 2, 3).x < 1.4:
		return true  # sale un camino nuevo
	for c in (mg.carreteras_z if eo else mg.carreteras_x):
		if absf((p.x if eo else p.z) - c) < MG.ANCHO_CARRETERA * 0.5 + margen:
			return true
	return false


func _libre(p: Vector3) -> bool:
	return not (mg.barrio.grow(4.0).has_point(Vector2(p.x, p.z)) or mg._reservado(p.x, p.z, 3.0) or mg.bioma(p.x, p.z) == "lago" or (mg.costa and mg.costa.impide(p.x, p.z)))


func _dist_rect(r: Rect2, x: float, z: float) -> float:
	var dx := maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
	var dz := maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
	return sqrt(dx * dx + dz * dz)


# ---------------------------------------------------------------- dibujar

func crear(nodo: Node3D, c: Vector2i) -> void:
	for paso in pasos_crear(nodo, c):
		paso.call()


## Lo de crear(), en trozos cortos (para hacerlos en varios fotogramas).
func pasos_crear(nodo: Node3D, c: Vector2i) -> Array[Callable]:
	var d := datos(c)
	var pasos: Array[Callable] = []
	for nombre in d:
		if MODELOS.has(nombre):
			pasos.append(_poner_modelo.bind(nodo, nombre, d[nombre]))
	for nombre in d["pueblos"]:
		pasos.append(func(): nodo.add_child(Flora.copias(MatCasa.pieza(nombre), d["pueblos"][nombre], true, 140.0)))
	if not d["postes"].is_empty():
		pasos.append(_poner_postes.bind(nodo, d["postes"]))
	if not d["cables"].is_empty():
		pasos.append(_poner_cables.bind(nodo, d["cables"]))
	if not d["telas"].is_empty():
		pasos.append(func(): nodo.add_child(_crear_telas(d["telas"])))
	for t in d["manchas"]:
		pasos.append(_poner_mancha.bind(nodo, t, Color(0.05, 0.045, 0.04, 0.85)))
	for t in d["sangre"]:
		pasos.append(_poner_mancha.bind(nodo, t, Color(0.05, 0.045, 0.04, 0.85) if t in d["manchas"] else Color(0.17, 0.02, 0.015, 0.9)))
	return pasos


func _poner_modelo(nodo: Node3D, nombre: String, sitios: Array) -> void:
	var m: Array = MODELOS[nombre]
	var malla := _tenir(Flora.malla(m[0], m[1], 999.0, 0.0), m[2])
	var grande: bool = m[1] > 1.2
	var mmi := Flora.copias(malla, sitios, grande, 160.0 if grande else 70.0)
	mmi.name = "Ambiente_" + nombre
	nodo.add_child(mmi)


func _poner_postes(nodo: Node3D, sitios: Array) -> void:
	var mmi := Flora.copias(malla_poste(), sitios, true, 200.0)  # como los cables: más lejos la bruma ya los tapa
	mmi.name = "Ambiente_postes"
	nodo.add_child(mmi)


func _poner_cables(nodo: Node3D, puntos) -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = puntos
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr)
	if _mat_cable == null:
		_mat_cable = StandardMaterial3D.new()
		_mat_cable.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_cable.albedo_color = Color(0.08, 0.08, 0.08)
	malla.surface_set_material(0, _mat_cable)
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.name = "Ambiente_cables"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 200.0
	nodo.add_child(mi)


func _poner_mancha(nodo: Node3D, t: Transform3D, color: Color) -> void:
	var decal := Decal.new()
	decal.texture_albedo = textura_mancha()
	decal.modulate = color
	decal.size = Vector3(1.0, 1.2, 1.0)
	decal.transform = t
	decal.position.y = _suelo(t.origin.x, t.origin.z)
	decal.distance_fade_enabled = true
	decal.distance_fade_begin = 45.0
	decal.distance_fade_length = 15.0
	decal.cull_mask = 1 | (1 << 2)  # (capa 3: muebles bajo techo)
	nodo.add_child(decal)


func _crear_telas(lista: Array) -> MultiMeshInstance3D:
	if _malla_tela == null:
		# Tela de 1 x 1 m partida en 8 x 8 para que pueda ondear: x de 0 a 1, y de 0 a -1
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 8
		for j in n:
			for i in n:
				for v in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
					st.set_uv(Vector2(v.x, v.y) / n)
					st.set_normal(Vector3.BACK)
					st.add_vertex(Vector3(float(v.x) / n, -float(v.y) / n, 0))
		_malla_tela = st.commit()
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/tela.gdshader")
		_malla_tela.surface_set_material(0, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _malla_tela
	mm.instance_count = lista.size()
	for i in lista.size():
		mm.set_instance_transform(i, lista[i][0])
		mm.set_instance_color(i, lista[i][1])
		mm.set_instance_custom_data(i, Color(lista[i][2], 0, 0, 0))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.name = "Ambiente_telas"
	mmi.visibility_range_end = 120.0
	return mmi


func choques(cuerpo: StaticBody3D, c: Vector2i) -> void:
	for ch in datos(c)["choques"]:
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = ch[1]
		forma.shape = caja
		forma.transform = Transform3D(ch[0].basis.orthonormalized(), ch[0].origin)
		cuerpo.add_child(forma)


## Óxido para los autos y los metales; gris para las farolas (una vez por malla).
func _tenir(malla: Mesh, como: String) -> Mesh:
	if como == "" or malla.has_meta("tenida"):
		return malla
	malla.set_meta("tenida", true)
	for i in malla.get_surface_count():
		var m := malla.surface_get_material(i) as ShaderMaterial
		if m == null:
			continue
		var col: Color = m.get_shader_parameter("color")
		var l := col.r * 0.3 + col.g * 0.59 + col.b * 0.11
		if como == "oxido":
			# Los colores vivos se apagan y tiran a óxido; los vidrios y gomas quedan oscuros
			var oxido := Color(0.42, 0.24, 0.13).lerp(Color(0.3, 0.27, 0.24), absf(sin(i * 2.3)))
			m.set_shader_parameter("color", col.lerp(oxido * (0.6 + l * 0.8), 0.7))
		else:
			m.set_shader_parameter("color", Color(l, l, l * 0.97).lerp(Color(0.4, 0.4, 0.38), 0.5))
		m.set_shader_parameter("rugosidad", 0.9)
	return malla


## Poste de luz de madera de 7,5 m con travesaño y aisladores.
func malla_poste() -> Mesh:
	if _poste:
		return _poste
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var palo := CylinderMesh.new()
	palo.top_radius = 0.11
	palo.bottom_radius = 0.15
	palo.height = 7.5
	palo.radial_segments = 7
	mg._pieza(st, palo, Transform3D(Basis(), Vector3(0, 3.75, 0)), Color(0.3, 0.23, 0.17), 0.02)
	var trav := BoxMesh.new()
	trav.size = Vector3(1.7, 0.12, 0.12)
	mg._pieza(st, trav, Transform3D(Basis(), Vector3(0, 6.95, 0)), Color(0.27, 0.21, 0.15))
	for i in 3:
		var ais := CylinderMesh.new()
		ais.top_radius = 0.04
		ais.bottom_radius = 0.05
		ais.height = 0.14
		ais.radial_segments = 6
		mg._pieza(st, ais, Transform3D(Basis(), Vector3(-0.65 + 0.65 * i, 7.08, 0)), Color(0.55, 0.6, 0.55))
	st.generate_normals()
	_poste = st.commit()
	_poste.surface_set_material(0, mg._material_color())
	return _poste


## Mancha de aceite: borde irregular y más oscura en el medio (hecha una vez, 128 px).
func textura_mancha() -> ImageTexture:
	if _textura_mancha:
		return _textura_mancha
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.06
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var dx := (x - 63.5) / 63.5
			var dy := (y - 63.5) / 63.5
			var r := sqrt(dx * dx + dy * dy) + ruido.get_noise_2d(x, y) * 0.35
			var a := clampf(1.0 - smoothstep(0.45, 0.8, r), 0.0, 1.0) * (0.55 + 0.45 * (1.0 - r))
			img.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0.0, 1.0)))
	img.generate_mipmaps()
	_textura_mancha = ImageTexture.create_from_image(img)
	return _textura_mancha


# ---------------------------------------------------------------- casa dañada

## Casa de material en ruinas: mismas paredes (y mismos choques) que la cabaña de madera, pero de
## revoque y ladrillo, con ventanas rotas, el techo de chapa caído hacia dentro, chimenea y cascotes.
func casa(nodo: Node3D, pos: Vector3, giro: float, semilla: int) -> void:
	for paso in pasos_casa(nodo, pos, giro, semilla):
		paso.call()


## Lo mismo en trozos: las paredes ahora (sus cajas se hacen al cargar) y cada cascote aparte (cada uno
## tiene su tamaño, y hacer una caja redondeada nueva cuesta).
func pasos_casa(nodo: Node3D, pos: Vector3, giro: float, semilla: int) -> Array[Callable]:
	var Atrezo = load("res://scripts/3d/atrezo.gd")
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var r := Node3D.new()
	r.position = pos
	r.rotation.y = giro
	nodo.add_child(r)
	var revoque = Atrezo.color(Color(0.62, 0.57, 0.5).lerp(Color(0.55, 0.6, 0.58), rnd.randf()), 0.95)
	var ladrillo = Atrezo.color(Color(0.5, 0.28, 0.2), 0.95)
	var chapa = Atrezo.color(Color(0.4, 0.27, 0.18), 0.8)
	# Pared de atrás con ventana (hueco entre 0,9 y 1,9 m)
	Atrezo.caja(r, Vector3(1.8, 2.6, 0.22), Vector3(-1.6, 1.3, -2), revoque)
	Atrezo.caja(r, Vector3(1.8, 2.6, 0.22), Vector3(1.6, 1.3, -2), revoque)
	Atrezo.caja(r, Vector3(1.4, 0.9, 0.22), Vector3(0, 0.45, -2), revoque)
	Atrezo.caja(r, Vector3(1.4, 0.5, 0.22), Vector3(0, 2.35, -2), revoque)
	# Izquierda entera (con zócalo de ladrillo), derecha a media altura con el ladrillo a la vista
	Atrezo.caja(r, Vector3(0.22, 2.6, 4.2), Vector3(-2.5, 1.3, 0), revoque)
	Atrezo.caja(r, Vector3(0.24, 0.6, 4.25), Vector3(-2.5, 0.3, 0), ladrillo)
	Atrezo.caja(r, Vector3(0.22, 1.3, 4.2), Vector3(2.5, 0.65, 0), ladrillo)
	Atrezo.caja(r, Vector3(0.22, 0.5, 1.6), Vector3(2.5, 1.5, -1.2), ladrillo, Vector3(0, 0, 0.1))
	# Frente: un trozo con marco de puerta
	Atrezo.caja(r, Vector3(2.2, 2.6, 0.22), Vector3(-1.4, 1.3, 2), revoque)
	Atrezo.caja(r, Vector3(0.12, 2.1, 0.26), Vector3(-0.25, 1.05, 2), Atrezo.color(Color(0.3, 0.22, 0.15), 0.9))
	# Techo de chapa: una mitad en su sitio, la otra caída hacia dentro
	Atrezo.caja(r, Vector3(5.4, 0.06, 2.4), Vector3(0, 2.7, -1.0), chapa, Vector3(0.12, 0, 0))
	Atrezo.caja(r, Vector3(4.2, 0.06, 2.6), Vector3(0.3, 1.2, 0.9), chapa, Vector3(-0.7, 0.2, 0.15))
	# Chimenea
	Atrezo.caja(r, Vector3(0.6, 1.3, 0.6), Vector3(-1.8, 3.0, -1.6), ladrillo)
	# Cascotes dentro y fuera
	var pasos: Array[Callable] = []
	for i in 6:
		var t := rnd.randf_range(0.2, 0.5)
		pasos.append(Atrezo.caja.bind(r, Vector3(t, t * 0.6, t * 0.8), Vector3(rnd.randf_range(-2, 3.5), t * 0.25, rnd.randf_range(-1.5, 3.2)), revoque if i % 2 == 0 else ladrillo, Vector3(rnd.randf(), rnd.randf(), rnd.randf())))
	return pasos
