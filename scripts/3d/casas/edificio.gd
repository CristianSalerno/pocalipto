extends Node3D
## UN EDIFICIO puesto en el mundo. El modelo (mallas, choques, habitaciones) lo calcula obra_casa.gd y se
## comparte entre casas iguales; aquí van las cosas propias: puertas, ventanas, luces, muebles y lo que está roto.
##   Lejos   fachada barata (hasta 430 m)          Piso0, Piso1…  casa de verdad, se construye al acercarte
##   Techo   tejado (siempre el mismo)             Porche         porche o portal

const Hilos := preload("res://scripts/hilos.gd")
const Obra = preload("res://scripts/3d/casas/obra_casa.gd")
const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")
const CorteCamara = preload("res://scripts/3d/corte_camara.gd")
const PuertaCasa = preload("res://scripts/3d/casas/puerta_casa.gd")
const VentanaCasa = preload("res://scripts/3d/casas/ventana_casa.gd")
const Letrero = preload("res://scripts/3d/letrero.gd")
const Rotulos := preload("res://scripts/3d/rotulos.gd")
const Huecos = preload("res://datos/huecos.gd")
const VISTA := 430.0
var vista := VISTA        # (en las ciudades, menos: hay muchas casas juntas)
var montar_a := 110.0     # m a los que se arma el interior
var desmontar_a := 170.0  # m a los que se quita
const DE_CERCA := 60.0
const GIROS := {"s": 0.0, "n": PI, "e": PI / 2, "o": -PI / 2}

var modulo: Node3D
var mundo: Node3D
var obra: RefCounted
var nombre := ""
const TODOS := 99
var indice := 0
var semilla := 0
var rect: Rect2  # en el mundo
var riqueza := 0.4
var estado := 0.4  # 0 intacta .. 1 arrasada
var callado := true  # sin sonidos mientras se monta

var pisos: Array[Node3D] = []
var techo: Node3D
var porche: MeshInstance3D
var alto: Node3D = null  # áticos, azotea y escaleras de fuera (techos/techo_edificio.gd)
var lejos: MeshInstance3D
var puertas: Array = []
var ventanas: Array = []
var luces: Array = []
var montada := false  # ya tiene interior
var pedida := false
var cuartos: Array = []
var rutas: RefCounted
var rotura: RefCounted  # los agujeros que lleva (scripts/3d/destruccion/rotura_casa.gd); null = entero
var guardado := {}  # lo que cambió (de una partida guardada)
var muros: Array = []  # por piso: [{nodo, dir, k, a, b}]
var juntas: Array = []  # por piso: MeshInstance de todas las paredes fundidas
var _sueltas := false
var _aire := -1  # piso con el sol o la luna a la vista (ver _poner_al_aire)
var _inv: Transform3D
var bajo_tierra := false  # metro y túneles (planta con "base" muy por debajo del suelo)
var _pasos_pendientes := 0
var _tarea := -1  # las rutas se calculan en otro hilo
var _rutas_nuevas: RefCounted


## p_rect: hueco que ocupa en el mundo (esquina entera). giro: cuartos de vuelta (0 = la puerta mira al sur).
func configurar(p_modulo: Node3D, p_nombre: String, esquina: Vector2i, giro: int, p_semilla: int, p_indice: int) -> void:
	modulo = p_modulo
	mundo = modulo.mundo
	nombre = p_nombre
	indice = p_indice
	semilla = p_semilla
	obra = Obra.pedir(nombre, semilla)
	var tam := Vector2(obra.ancho, obra.fondo) if giro % 2 == 0 else Vector2(obra.fondo, obra.ancho)
	rect = Rect2(Vector2(esquina), tam)
	var base := Basis(Vector3.UP, giro * PI / 2)
	var c := rect.get_center()
	transform = Transform3D(base.orthonormalized(), Vector3(c.x, obra.planta.get("base", 0.0), c.y) - base * Vector3(obra.ancho / 2.0, 0, obra.fondo / 2.0))
	_inv = transform.affine_inverse()
	bajo_tierra = transform.origin.y < -3.0
	var r := RandomNumberGenerator.new()
	r.seed = semilla + 5
	riqueza = r.randf_range(0.15, 0.8)
	estado = r.randf_range(0.1, 0.75)
	if obra.planta.get("cuidada", false):  # aquí vive gente
		riqueza = 0.7
		estado = 0.0


func _ready() -> void:
	name = "Casa%d_%s" % [indice, nombre]
	lejos = _dibujo(obra.malla_lejos, self, "Lejos")
	for p in obra.pisos:
		var n := Node3D.new()
		n.name = "Piso%d" % p
		add_child(n)
		pisos.append(n)
	techo = Node3D.new()
	techo.name = "Techo"
	add_child(techo)
	_dibujo(obra.malla_techo, techo, "Tejado")
	for p in obra.mallas_extra:
		_dibujo(obra.mallas_extra[p], pisos[p], "Extra")
	if obra.malla_porche != null:
		porche = _dibujo(obra.malla_porche, self, "Porche")
	_rotulo()


func _dibujo(malla: Mesh, padre: Node, n: String) -> MeshInstance3D:
	var d := MeshInstance3D.new()
	d.name = n
	d.mesh = malla
	d.visibility_range_end = vista
	d.visibility_range_end_margin = 20.0
	padre.add_child(d)
	if malla != null and malla.has_meta("sombra") and Ajustes.con_ahorro("sombra_unida"):
		# Su sombra la hace una hija de una sola pieza: se esconde y se funde con ella
		var s := MeshInstance3D.new()
		s.name = "Sombra"
		s.mesh = malla.get_meta("sombra")
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		s.visibility_range_end = vista
		s.visibility_range_end_margin = 20.0
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.add_child(s)
	return d


## El letrero de la entrada. Los pintados salen de Rotulos (clave: el nombre en ruso); si un edificio nuevo
## todavía no tiene el suyo en la lámina, se escribe con las letras del juego.
func _rotulo() -> void:
	for q in obra.planta["piezas"]:  # los tableros que ya vienen en la pieza (Fort Mullet)
		if Rotulos.EN_PIEZA.has(q[0]):
			var e: Array = Rotulos.EN_PIEZA[q[0]]
			Rotulos.poner(porche if porche != null and q[5] == 0 else techo, e[0], Vector3(q[1], q[2], q[3]) + e[1], 0.0, 220.0, 0.004)
	var t: Array = obra.planta.get("rotulo", [])
	if t.is_empty():
		return
	var z: Array = obra.planta["piezas"][0]
	var padre: Node = porche if porche != null and z[0] != "portico" else techo
	if Rotulos.hay(t[0]):
		var cara := Vector3(z[1], 3.04, z[3] + Obra.GRUESO / 2 + 1.3)
		if z[0] == "portico":
			cara = Vector3(z[1], 5.52, z[3] + Obra.GRUESO / 2 + 2.01)  # entre las dos cornisas
		elif z[0] == "porche":
			cara = Vector3(z[1] - 2.2, 2.45, z[3] + 0.2)
		Rotulos.poner(padre, t[0], cara, 0.0, 160.0, 0.06 if z[0] == "porche" else 0.02)
		return
	var lugar := Vector3(z[1], 3.16, z[3] + 1.42)
	var tam := 0.36
	var ancho := 2.76  # lo que cabe dentro del marco
	if z[0] == "portico":
		lugar = Vector3(z[1], 5.42, z[3] + 2.2)
		tam = 0.62
		ancho = 7.2
	elif z[0] == "porche":
		lugar = Vector3(z[1] - 2.2, 2.62, z[3] + 0.2)
		tam = 0.3
	for i in 2:
		var l := Label3D.new()
		l.text = t[i]
		l.font = load("res://assets/fuentes/Pocalipto-Plan.ttf" if i == 0 else "res://assets/fuentes/PTSansNarrow-Bold.ttf")
		l.font_size = 96
		l.pixel_size = (tam if i == 0 else tam * 0.36) / 96.0
		l.outline_size = 0
		l.modulate = Color("8f1f17") if i == 0 else Color("3a332a")
		l.shaded = true
		l.position = lugar + Vector3(0, 0.0 if i == 0 else -tam * 0.78, 0)
		l.visibility_range_end = 140.0 if i == 0 else 40.0
		Letrero.ajustar(l, ancho, i == 1)
		padre.add_child(l)


# ---------------------------------------------------------------- interior (al acercarse)

func a_local(p: Vector3) -> Vector3:
	return _inv * p


func dentro(p: Vector3) -> bool:
	if not rect.has_point(Vector2(p.x, p.z)):
		return false
	var l := _inv * p
	return obra.letra(0, floori(l.x), floori(l.z)) != "."


## Construye el interior por partes (cola Reparto), empezando por lo que choca.
func montar(prioridad := 1) -> void:
	if pedida:
		return
	pedida = true
	var pasos: Array[Callable] = []
	for p in obra.pisos:
		pasos.append(_montar_choques.bind(p))
	for p in obra.pisos:
		if Ajustes.con_ahorro("creacion_fina"):
			pasos.append(_montar_suelos.bind(p))
			pasos.append(_montar_paredes.bind(p))
		else:
			pasos.append(_montar_mallas.bind(p))
	for i in obra.puertas.size():
		pasos.append(_montar_puerta.bind(i))
	for i in obra.ventanas.size():
		pasos.append(_montar_ventana.bind(i))
	pasos.append(_terminar_casa)
	for i in obra.cuartos.size():
		pasos.append(_montar_cuarto.bind(i))
	pasos.append(_terminar)
	_pasos_pendientes = pasos.size()
	for c in pasos:
		Reparto.encargar(_paso.bind(c), prioridad)


func _paso(c: Callable) -> void:
	if is_inside_tree():
		c.call()
	_pasos_pendientes -= 1


func _montar_choques(p: int) -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "Choques"
	for c in obra.cajas[p]:
		cuerpo.add_child(_forma(c[1], c[0]))
	if p > 0:  # suelo de arriba (para lo que cae; quien anda usa altura())
		for c in _losas(p):
			cuerpo.add_child(_forma(c[1], c[0]))
	pisos[p].add_child(cuerpo)


func _forma(tam: Vector3, centro: Vector3) -> CollisionShape3D:
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	f.shape = b
	f.position = centro
	return f


func _losas(p: int) -> Array:
	var r := []
	for z in obra.fondo:
		var ini := -1
		for x in obra.ancho + 1:
			var hay := false
			for i in obra.de_casilla.get(Vector2i(x, z), []):
				var s: Dictionary = obra.superficies[i]
				if s["piso"] == p and not s["rampa"]:
					hay = true
			for d in Obra.DIR.values():  # junto a la escalera no: se engancharía quien sube
				for i in obra.de_casilla.get(Vector2i(x, z) + d, []):
					if obra.superficies[i]["rampa"] and obra.superficies[i]["piso"] == p - 1:
						hay = false
			if hay and ini < 0:
				ini = x
			elif not hay and ini >= 0:
				r.append([Vector3((ini + x) / 2.0, p * 3.0 - 0.1, z + 0.5), Vector3(x - ini, 0.2, 1.0)])
				ini = -1
	return r


func _montar_mallas(p: int) -> void:
	_montar_suelos(p)
	_montar_paredes(p)


func _montar_suelos(p: int) -> void:
	var n := pisos[p]
	n.visible = true
	_dibujo(obra.suelos[p], n, "Suelo")
	_dibujo(obra.cielos[p], pisos[p + 1] if p + 1 < pisos.size() else techo, "Cielo")
	var junta := _dibujo(obra.junta(p), n, "Paredes")
	juntas.append(junta)


func _montar_paredes(p: int) -> void:
	var n := pisos[p]
	var l := []
	for w in obra.paredes[p]:
		var d := _dibujo(w["malla"], n, "Pared")
		d.visible = false
		d.set_meta("piezas_pared", [d] + d.get_children())  # (con su sombra)
		l.append({"nodo": d, "dir": w["dir"], "k": w["k"], "a": w["a"], "b": w["b"]})
	muros.append(l)


func _clave(j: int, p: int) -> Vector2i:
	return Vector2i(100000 + indice * 100 + j, 100000 + p)


## [modelo, tinte] de la hoja de una puerta.
func hoja_de(d: Dictionary) -> Array:
	if obra.piel["muro"] in ["panel"] and d["fuera"]:
		return ["puerta_portal", Obra.col("6b4a34")]
	if d["fuera"]:
		return ["puerta_dermatina" if obra.piel["muro"] in ["revoque", "ladrillo"] else "puerta_madera",
			[Obra.col("5f7a63"), Obra.col("7a3b2a"), Obra.col("6d8fa8"), Obra.col("8a6a3c")][semilla % 4]]
	if d["bano"]:
		return ["puerta_interior", Obra.col("a9bfb0")]
	return ["puerta_dermatina" if obra.nombre_cuarto_pasillo(d) else "puerta_interior", Obra.col("d9cdb0")]


## [clase, traba] que le toca a una puerta: lo que diga el plano y, si no dice nada, la suerte de este edificio.
func clase_de(i: int) -> Array:
	var d: Dictionary = obra.puertas[i]
	var c := Huecos.de_plano(obra.planta, d)
	if c[0] != "" or c[1] != "" or not Fisica.on("fachadas") or obra.planta.get("cuidada", false):
		return c
	var r := RandomNumberGenerator.new()
	r.seed = semilla * 7 + 131 * i
	var suerte := r.randf()
	var muro: String = obra.piel["muro"]
	if not d["fuera"]:
		if hoja_de(d)[0] == "puerta_dermatina" and suerte < Huecos.ACOLCHADA_ROTA:
			return ["acolchada_rota", ""]
		return c
	if doble(i) >= 0 and muro in ["revoque", "ladrillo"]:
		return ["vidrio", ""]
	if muro == "panel":
		return ["hierro", ""]
	var principal: bool = d["lado"] == "s"
	if not principal and d["piso"] == 0:
		if suerte < Huecos.CANDADO:
			return ["", "candado"]
		if suerte < Huecos.CANDADO + Huecos.TABLAS:
			return ["", "tablas"]
	return c


## La otra hoja si esta puerta de calle es de dos (dos puertas seguidas en la misma pared). -1 si no.
func doble(i: int) -> int:
	var d: Dictionary = obra.puertas[i]
	for j in obra.puertas.size():
		var o: Dictionary = obra.puertas[j]
		if j != i and o["piso"] == d["piso"] and o["dir"] == d["dir"] and o["fuera"] == d["fuera"] and absf(o["pos"].distance_to(d["pos"]) - 1.0) < 0.01:
			return j
	return -1


func _montar_puerta(i: int) -> void:
	var d: Dictionary = obra.puertas[i]
	var q := StaticBody3D.new()
	q.set_script(PuertaCasa)
	q.configurar(_clave(i, d["piso"]), true)
	q.position = d["pos"]
	q.rotation.y = GIROS[d["lado"]] if d["fuera"] else (0.0 if d["dir"] == "x" else PI / 2)
	q.edificio = self
	var h := hoja_de(d)
	q.modelo_hoja = h[0]
	q.tinte = h[1]
	var cl := clase_de(i)
	if cl[0] != "":
		q.clase = Huecos.PUERTAS[cl[0]]
		q.modelo_hoja = q.clase["modelo"]
		q.tinte = Obra.col("7a8a78") if cl[0] == "hierro" else Color.WHITE
	if cl[1] != "" and not q.casilla in guardado.get("libres", []) and not q.casilla in guardado.get("abiertas", []):
		q.traba = cl[1]
	var otra := doble(i)
	if otra >= 0 and cl[0] != "reja":  # bisagras a los lados de fuera, y se abren a la vez
		var lado: Vector3 = Basis(Vector3.UP, q.rotation.y).x
		q.espejo = (obra.puertas[otra]["pos"] - d["pos"]).dot(lado) < 0.0
	pisos[d["piso"]].add_child(q)
	puertas.append(q)
	if otra >= 0 and otra < i:
		q.pareja = puertas[otra]
		puertas[otra].pareja = q
	if guardado.is_empty():
		var r := RandomNumberGenerator.new()
		r.seed = semilla + 31 * i
		if q.pareja != null:
			if q.pareja.abierta:
				_abrir(q)
		elif q.traba == "" and r.randf() < (0.2 if d["fuera"] else 0.45) and not q.clase.has("tarda"):
			_abrir(q)
	else:
		if q.casilla in guardado.get("rotas", []):
			q.romper(false)
		elif q.casilla in guardado.get("abiertas", []):
			_abrir(q)
	if modulo.ajenos.has(q.casilla):  # lo que hizo otro jugador cuando esta casa aquí no tenía interior
		_puerta_ajena(q, modulo.ajenos[q.casilla])
		modulo.ajenos.erase(q.casilla)
	q.cambiada.connect(_cambio)


## Deja la puerta "abierta", "cerrada" o "rota", sin ruido ni avisos.
func _puerta_ajena(q: Node3D, como: String) -> void:
	if q.rota:
		return
	if como == "rota":
		q.romper(false)
	elif como == "abierta":
		_abrir(q)
	else:
		q.poner(false)


## Lo que cambió otro jugador (casas.gd apuntar). Devuelve false si esa puerta o esa luz todavía no está puesta.
func poner_ajeno(clave: Vector2i, valor) -> bool:
	for l in luces:
		if l.clave == clave:
			if valor is bool and l.encendida != valor:
				l.alternar()
			return true
	for q in puertas:
		if q.casilla == clave:
			if valor is String:
				callado = true
				_puerta_ajena(q, valor)
				callado = not montada
				if rutas != null:
					rutas.sucia = true
			return true
	return false


func _abrir(q: Node3D) -> void:
	q.poner(true)


## Lo que lleva cada ventana delante o detrás: lo decide el edificio entero (rejas, postigos) o ella sola.
func tapa_de(i: int) -> String:
	var d: Dictionary = obra.ventanas[i]
	var cuarto: String = obra.tipo_de(d["piso"], obra.letra(d["piso"], d["casilla"].x, d["casilla"].y))
	var pide: Dictionary = obra.planta.get("tapa_de", {})
	if pide.has(cuarto):
		return pide[cuarto]
	if not Fisica.on("fachadas") or d["modelo"] in ["ventana_escaparate", "ventana_bloques", "ventana_vitral"] or obra.planta.has("sin_tapas"):
		return ""
	var r := RandomNumberGenerator.new()
	r.seed = semilla * 3 + 17
	var clave: String = obra.piel.get("clave", "")
	var rejas: bool = r.randf() < Huecos.REJAS.get(clave, 0.0)
	var postigos: bool = r.randf() < Huecos.POSTIGOS.get(clave, 0.0)
	r.seed = semilla * 3 + 101 * i
	if rejas and d["piso"] == 0:
		return "reja"
	if postigos and d["bajo"] < 1.2:
		return "postigos"
	if r.randf() < Huecos.DIARIOS:
		return "diarios"
	return "cortina" if r.randf() < Huecos.CORTINAS.get(cuarto, 0.0) else ""


func _montar_ventana(i: int) -> void:
	var d: Dictionary = obra.ventanas[i]
	var v := Node3D.new()
	v.set_script(VentanaCasa)
	v.casilla = _clave(i, 100 + d["piso"])
	v.modelo_marco = d["modelo"]
	v.clase = Huecos.VENTANAS.get(d["modelo"], {})
	v.tapa = tapa_de(i)
	v.tinte_muro = [Obra.col("5f7a63"), Obra.col("8c3a2c"), Obra.col("6d8fa8"), Obra.col("b98b4a")][semilla % 4]
	v.tinte = obra.tinte_marco
	v.ancho = d["ancho"]
	v.bajo = d["bajo"]
	v.alto = d["alto"]
	v.piso = d["piso"]
	v.edificio = self
	v.position = d["pos"]
	v.rotation.y = GIROS[d["lado"]]
	pisos[d["piso"]].add_child(v)
	ventanas.append(v)
	var r := RandomNumberGenerator.new()
	r.seed = semilla + 97 * i
	if v.tapa == "postigos" and (v.casilla in guardado["postigos"] if guardado.has("postigos") else r.randf() < 0.3):
		v.alternar_postigos(false)
	if v.casilla in guardado.get("cristales", []) or (guardado.is_empty() and r.randf() < (0.95 if obra.planta.get("quemada", false) else estado * 0.22)):
		v.romper(false)
	v.cambiada.connect(_cambio)
	# se vuelve transparente con su pared
	var k: float = d["pos"].z if d["dir"] == "x" else d["pos"].x
	var u: float = d["pos"].x if d["dir"] == "x" else d["pos"].z
	for w in muros[d["piso"]]:
		if w["dir"] == d["dir"] and absf(w["k"] - k) < 0.1 and u > w["a"] and u < w["b"]:
			w["nodo"].get_meta("piezas_pared").append_array([v.marco, v.cristal] + v.dibujo.find_children("*", "MeshInstance3D", true, false).filter(func(x): return x != v.marco and x != v.cristal))
			v.piezas_pared = w["nodo"].get_meta("piezas_pared")


func _cambio(_c) -> void:
	if rutas != null:
		rutas.sucia = true
	modulo.tocadas[indice] = true


func _terminar_casa() -> void:
	montada = true
	_rutas_nuevas = load("res://scripts/3d/casas/rutas_casa.gd").new()
	_tarea = WorkerThreadPool.add_task(_rutas_nuevas.preparar.bind(self), false, "rutas de casa")
	callado = false


## Recoge las rutas cuando el otro hilo termina.
func _recoger_rutas(esperar := false) -> void:
	if _tarea < 0 or not (esperar or WorkerThreadPool.is_task_completed(_tarea)):
		return
	Hilos.esperar(_tarea)
	_tarea = -1
	rutas = _rutas_nuevas
	_rutas_nuevas = null
	if rotura != null:
		rotura.abrir_rutas(rutas)
	for h in cuartos:
		if h.has("con_muebles"):
			if esperar or not Ajustes.con_ahorro("creacion_fina"):
				rutas.mirar_muebles(h["piso"], h["rect"])
			else:  # un cuarto por encargo (todos de golpe era un tirón)
				Reparto.encargar(_mirar_cuarto.bind(rutas, h), Reparto.URGENTE)


func _mirar_cuarto(de: RefCounted, h: Dictionary) -> void:
	if rutas == de and is_inside_tree():
		rutas.mirar_muebles(h["piso"], h["rect"])


func _exit_tree() -> void:
	_recoger_rutas(true)


## Los muebles de un cuarto ya chocan: los infectados los rodean.
func cuarto_amueblado(h: Dictionary) -> void:
	h["con_muebles"] = true
	if rutas != null and is_inside_tree():
		rutas.mirar_muebles(h["piso"], h["rect"])


## Quita el interior de una casa que quedó lejos (lo cambiado se recuerda en "guardado").
func desmontar() -> void:
	if not montada or _pasos_pendientes > 0 or _tarea >= 0:
		return
	guardado = guardar()
	montada = false
	pedida = false
	rutas = null
	modulo.casa_desmontada(self)
	for n in pisos + [techo]:
		for h in n.get_children():
			if h.name != "Extra" and h.has_meta("interior"):
				for g in ["puertas", "ventanas", "luces", "interactuables"]:
					if h.is_in_group(g):
						h.remove_from_group(g)
				Reparto.borrar(h)
	for l in [puertas, ventanas, luces, cuartos, muros, juntas]:
		l.clear()
	_sueltas = false
	callado = true


func _montar_cuarto(i: int) -> void:
	var h: Dictionary = obra.cuartos[i].duplicate(true)
	h["padre"] = pisos[h["piso"]]
	h["edificio"] = self
	h["semilla"] = semilla * 31 + i
	h["riqueza"] = riqueza
	h["estado"] = estado
	cuartos.append(h)
	_montar_luz(i, h)
	modulo.amueblar(h)


## Lámpara en medio del cuarto e interruptor junto a la primera puerta.
func _montar_luz(i: int, h: Dictionary) -> void:
	if h["puertas"].is_empty() or h["tipo"] in ["deposito", "altillo", "establo"] or Obra.AL_AIRE.has(h["tipo"]) or Fisica.on("casas_nuevas") == false:
		return
	var r: Rect2 = h["rect"]
	var q: Dictionary = h["puertas"][0]
	var hacia: Vector3 = {"n": Vector3(0, 0, 1), "s": Vector3(0, 0, -1), "e": Vector3(-1, 0, 0), "o": Vector3(1, 0, 0)}[q["lado"]]
	var lat := Vector3(hacia.z, 0, -hacia.x)
	var pos := Vector3(q["pos"].x, h["y"] + 1.25, q["pos"].y) + hacia * 0.14
	var s := 0.78
	var prueba := pos + lat * s + hacia * 0.2
	if not r.has_point(Vector2(prueba.x, prueba.z)):
		s = -s
	pos += lat * s
	var c := r.get_center()
	for z in h["huecos"]:
		if z.grow(0.2).has_point(c) and not h.has("movida"):
			h["movida"] = true
			c = r.position + Vector2(1.0, 1.0) if not z.has_point(r.position + Vector2(1.0, 1.0)) else r.end - Vector2(1.0, 1.0)
	var luz := Node3D.new()
	luz.set_script(load("res://scripts/3d/luz_habitacion.gd"))
	var casillas := {}
	var l := transform * Vector3(c.x, h["piso"] * 3.0 - 0.2, c.y)
	luz.configurar(casillas, Vector2i(100000 + indice * 100 + i, 99990), pos, atan2(hacia.x, hacia.z), l, clampf(r.size.length() * 0.75, 3.5, 9.0), h["piso"] == 0)
	if obra.planta.get("cuidada", false):
		luz.cuidada = true
		luz.fuerza = 2.6
		for q2 in obra.planta.get("lamparas", []) if h["piso"] == 0 else []:  # [x, z, cuánto sube]: la primera es la del interruptor
			var donde := transform * Vector3(q2[0], q2[2] - 0.2, q2[1])
			if q2 == obra.planta["lamparas"][0]:
				luz.pos_lampara = donde
			else:
				luz.otras.append(donde)
	pisos[h["piso"]].add_child(luz)
	luces.append(luz)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla + 13 * i
	var on: bool = luz.clave in guardado["luces"] if guardado.has("luces") else rnd.randf() < (1.0 if obra.planta.get("cuidada", false) else 0.14)
	if modulo.ajenos.has(luz.clave):
		on = modulo.ajenos[luz.clave] == true
		modulo.ajenos.erase(luz.clave)
	if on and not luz.encendida:
		luz.encendida_al_empezar = true
		luz.alternar()


func _terminar() -> void:
	for n in pisos + [techo]:  # lo que se quita al desmontar (no lo de fuera: Extra, tejado, letrero)
		for h in n.get_children():
			if n != techo or h.name.begins_with("Cielo"):
				h.set_meta("interior", true)
	modulo.casa_montada(self)


func guardar() -> Dictionary:
	if not montada:
		return guardado
	return {"abiertas": puertas.filter(func(p): return p.abierta and not p.rota).map(func(p): return p.casilla),
		"rotas": puertas.filter(func(p): return p.rota).map(func(p): return p.casilla),
		"cristales": ventanas.filter(func(v): return v.rota).map(func(v): return v.casilla),
		"libres": puertas.filter(func(p): return p.traba == "").map(func(p): return p.casilla),
		"postigos": ventanas.filter(func(v): return v.postigos_cerrados).map(func(v): return v.casilla),
		"luces": luces.filter(func(l): return l.encendida).map(func(l): return l.clave)}


## Aplica lo guardado a una casa ya montada (la que está al lado al cargar).
func aplicar(d: Dictionary) -> void:
	guardado = d
	if not montada and d.is_empty():
		return
	var rotas: Array = d.get("rotas", [])  # (.get: las partidas viejas no lo traen todo)
	var abiertas: Array = d.get("abiertas", [])
	var cristales: Array = d.get("cristales", [])
	var encendidas: Array = d.get("luces", [])
	callado = true  # (a medio montar: se corrige lo que ya esté puesto; lo que falta sale de "guardado")
	for p in puertas:
		if p.casilla in rotas:
			if not p.rota:
				p.romper(false)
		elif p.abierta != (p.casilla in abiertas) and not p.rota:
			p.poner(not p.abierta)
		if p.casilla in d.get("libres", []):
			p.quitar_traba(false)
	for v in ventanas:
		if v.casilla in cristales and not v.rota:
			v.romper(false)
		if d.has("postigos") and v.tapa == "postigos" and v.postigos_cerrados != (v.casilla in d["postigos"]):
			v.alternar_postigos(false)
	for l in luces:
		l.tocada = true  # (ya no la enciende por su cuenta luces_terror.gd)
		if l.encendida != (l.clave in encendidas):
			l.alternar()
	if rutas != null:
		rutas.sucia = true
	callado = not montada


# ---------------------------------------------------------------- cada fotograma

## d: distancia del jugador al borde de la casa.
func actualizar(j: Vector3, cam: Vector3, d: float, primera: bool, delta: float) -> void:
	_recoger_rutas()
	if bajo_tierra:  # el suelo del campo la tapa: solo existe para quien está abajo
		visible = mundo.jugador.suelo_y < -1.0
		if not visible:
			return
	var cerca := montada and d < DE_CERCA + (8.0 if not lejos.visible else 0.0)
	if lejos.visible == cerca:
		lejos.visible = not cerca
		for n in pisos:
			for h in n.get_children():
				if h.name != "Extra" and h is Node3D:
					h.visible = cerca
		if cerca:
			_sueltas = true
			_soltar(false)
	if not cerca:
		_poner_al_aire(-1)
		if techo.get_meta("fundido", 0.0) > 0.0:
			_fundir(techo, true, delta)
			for n in pisos:
				_fundir(n, true, delta)
		return
	var sitio: String = alto.sitio if alto != null else ""  # subido al techo, en el ático o en la escalera de arriba
	var tapa := not primera and d < 45.0 and sitio != "techo" and _tapa(j, cam)
	var soltar := not primera and (d < 6.0 or tapa)
	if soltar != _sueltas:
		_soltar(soltar)
	var en := sitio in ["atico", "hueco"] or (sitio != "techo" and dentro(j))
	var piso := 0
	if en:
		piso = clampi(floori((j.y - global_position.y + 0.45) / 3.0), 0, pisos.size() - 1)
	elif tapa:
		piso = 0
	# el tejado deja su fantasma solo en el último piso; los pisos de encima se van del todo (si no, se amontonan)
	_fundir(techo, not tapa and (primera or not en), delta, piso == pisos.size() - 1)
	for p in range(1, pisos.size()):
		_fundir(pisos[p], primera or p <= piso if en else not tapa, delta, false)
	if porche != null:
		_fundir(porche, primera or not (en or _bajo_porche(j)), delta)
	if soltar:
		_muros(j, cam, piso, delta)
	# ¿A qué piso le puede entrar el sol o la luna de forma que se note? (tejado quitado, o mirando por dentro)
	if primera and d < 10.0:
		_poner_al_aire(TODOS)
	elif en or tapa or techo.get_meta("fundido", 0.0) > 0.0:
		_poner_al_aire(piso)
	else:
		_poner_al_aire(-1)


## Piso cuyos muebles hacen sombra con el sol y la luna (-1 ninguno, TODOS todos).
func _poner_al_aire(p: int) -> void:
	if p == _aire:
		return
	_aire = p
	for n in pisos:
		for h in n.get_children():
			if h.has_method("poner_sombra"):
				h.poner_sombra()


func al_aire(p: int) -> bool:
	return _aire == TODOS or p == _aire


func _fundir(n: Node3D, se_ve: bool, delta: float, con_fantasma := true) -> void:
	CorteCamara.fundir(n, se_ve, delta)
	if not con_fantasma and n.get_meta("fundido", 0.0) >= 1.0:
		n.visible = false
	elif not n.visible and (n.get_meta("fundido", 0.0) < 1.0 or CorteCamara.cuanto_fantasma() > 0.0):
		n.visible = true


func _bajo_porche(j: Vector3) -> bool:
	var l := _inv * j
	return l.z > obra.fondo - 0.2 and l.z < obra.fondo + 2.4 and l.x > 0 and l.x < obra.ancho


func _soltar(si: bool) -> void:
	_sueltas = si
	for p in juntas.size():
		juntas[p].visible = not si
		for w in muros[p]:
			w["nodo"].visible = si
			if not si and w["nodo"].get_meta("fantasma_pared", 0.0) > 0.0:
				mundo._poner_fantasma_pared(w["nodo"], 0.0)


## ¿El edificio queda entre la cámara y el jugador?
func _tapa(j: Vector3, cam: Vector3) -> bool:
	var a := _inv * (j + Vector3(0, 1.0, 0))
	var b := _inv * cam
	return AABB(Vector3(-0.3, 0, -0.3), Vector3(obra.ancho + 0.6, obra.alto_total, obra.fondo + 0.6)).intersects_segment(a, b) != null


## Paredes del piso en el que estás: transparentes solo las que cruzan la línea cámara-jugador.
func _muros(j: Vector3, cam: Vector3, piso: int, delta: float) -> void:
	var a := _inv * j
	var b := _inv * cam
	for p in muros.size():
		var suelo := p * 3.0
		for w in muros[p]:
			var tapa := false
			if p <= piso:
				var x: bool = w["dir"] == "x"
				var da: float = a.z if x else a.x
				var db: float = b.z if x else b.x
				var lat: float = absf(b.x - a.x) if x else absf(b.z - a.z)
				if absf(db - da) > 0.4 and lat < absf(db - da) * 4.0:
					var t := (float(w["k"]) - da) / (db - da)
					if t > 0.0 and t < 1.0:
						var u := lerpf(a.x if x else a.z, b.x if x else b.z, t)
						var h := lerpf(a.y + 0.6, b.y, t)
						tapa = u > w["a"] - 0.9 and u < w["b"] + 0.9 and h < suelo + 3.1 and (p == piso or h > suelo)
			var actual: float = w["nodo"].get_meta("fantasma_pared", 0.0)
			var nuevo := move_toward(actual, 1.0 if tapa else 0.0, delta / 0.25)
			if nuevo != actual:
				mundo._poner_fantasma_pared(w["nodo"], nuevo)


## ¿Está ahora mismo escondido ese piso? (para no dibujar infectados flotando)
func piso_oculto(p: int) -> bool:
	return p > 0 and p < pisos.size() and pisos[p].get_meta("fundido", 0.0) > 0.5
