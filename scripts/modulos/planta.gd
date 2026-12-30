extends Node3D
## LA PLANTA NUCLEAR (MS-10, 23/12/2026): una por partida, lejos, y dentro está la forma de GANAR.
## Interruptor: Fisica "planta" (apagado, no se construye nada).
##   1. Enterarse de dónde está: letreros en la carretera, periódico y radio (o verla de lejos).
##   2. Tres fusibles en el cuadro y combustible en el generador -> hay luz y se abre la puerta del reactor.
##   3. La llave del director en la consola de la sala de control -> suelta el cabrestante.
##   4. Girar la manivela (mantener E) mientras vienen todos. La tapa baja. Los compañeros ayudan.
##   5. Tapa cerrada: final (scripts/3d/planta/final.gd) y se avisa con la señal partida_ganada.
## Lo que se ve: scripts/3d/planta/recinto.gd. Los números y los textos: datos/planta.gd.
## Online (MS-10c): cualquiera da los pasos y todos ven lo mismo, pero los apunta el anfitrión (scripts/red/red_planta.gd).
## Cada paso va en dos mitades: atender() lo apunta (solo el anfitrión) y respuesta() es lo que nota quien lo hizo.

signal partida_ganada(resumen: Dictionary)

const Datos = preload("res://datos/planta.gd")
const Recinto = preload("res://scripts/3d/planta/recinto.gd")
const Zona = preload("res://scripts/3d/planta/zona_planta.gd")
const Usable = preload("res://scripts/3d/planta/usable.gd")
const Final = preload("res://scripts/3d/planta/final.gd")
const Piezas = preload("res://scripts/3d/planta/piezas.gd")
const Modulos = preload("res://scripts/modulos/modulos.gd")
const Traje = preload("res://scripts/3d/planta/traje.gd")
const DatosTraje = preload("res://datos/traje_nuclear.gd")
const CASA := Vector3(-62, 0, 14)  # esquina de las oficinas, desde el centro de la planta
const LEJOS := 1000.0
const ALCANCE_MANIVELA := 2.6

static var _vuelve_de_morir := false  # sigue puesto al recargar la escena

var mundo: Node3D
var sitio := Vector3.INF
var recinto: Node3D
var zona: Node3D
var edificio: Node3D
var abajo: Node3D
var arriba: Node3D

# lo que se guarda
var registrado := {}
var fusibles := 0
var gasolina := false
var encendido := false
var llave_puesta := false
var progreso := 0.0  # 0 colgada, 1 cerrada
var ganada := false
var gano_en := -1.0  # minuto de juego (contando los días) en que se cerró la tapa; -1 = todavía no
var monedas_dadas := 0

var casillas := {}  # (grupo "techos")
var interior := {}
var ataque := false
var girando := false
var final: Node = null
var traje: Node  # las siete piezas para entrar (scripts/3d/planta/traje.gd)
var _de_antes := false  # partida que ya había empezado la planta antes de que hiciera falta el traje: no se le exige
var _yodo := 0.0
var _puesto := {}  # si el módulo del frío no está, aquí se recuerda el traje puesto
var _muertos := 0
var _dia := 1
var _bichos: Array = []
var _pendientes := 0
var _t := 0.0
var _callar := 0.0
var _espera_oleada := 0.0
var _espera_voz := 0.0
var _espera_ruido := 0.0
var _espera_respira := 0.0
var _diente := 0.0
var _mentira := 0
var _rumor_radio := false
var _gente := 0  # compañeros que ayudan con la manivela
var _ritmo := 0.0  # (invitado) a qué ritmo baja la tapa, según el anfitrión
var de_otro := false  # la partida era de un anfitrión que ya se fue: aquí no se guarda
var _azar := RandomNumberGenerator.new()
var _capa: CanvasLayer
var _letra: Label
var _vaho: ColorRect
var autoguardado := true  # (las pruebas lo apagan para no pisar la partida de nadie)
var _pantalla: Label3D
var _luces_tablero: Array = []
var _s_reactor: AudioStreamPlayer3D
var _s_motor: AudioStreamPlayer3D
var _s_sirena: AudioStreamPlayer3D
var _s_cadena: AudioStreamPlayer3D


# ------------------------------------------------------------------ el sitio

func poner_lugares() -> void:
	if not Fisica.on("planta") or mundo.mundo_grande == null or mundo.en_patio():
		return
	_azar.randomize()
	sitio = _buscar_sitio()
	if sitio == Vector3.INF:
		push_warning("Planta: no hay sitio en este mapa")
		return
	recinto = Node3D.new()
	recinto.name = "Recinto"
	recinto.set_script(Recinto)
	add_child(recinto)
	recinto.position = sitio
	recinto.construir(mundo)
	zona = Node3D.new()
	zona.set_script(Zona)
	zona.name = "ZonaPlanta"
	zona.recinto = recinto
	recinto.add_child(zona)
	zona.add_to_group("zonas_radiactivas")
	add_to_group("techos")
	var casas: Node = mundo.modulo("casas")
	if casas and casas.get("activo"):
		var e := sitio + CASA
		edificio = casas.levantar_casa("planta_admin", Vector2i(int(e.x), int(e.z)), 0)
		casas.visitadas[edificio.indice] = true  # sin inquilinos
		recinto.oficinas = edificio


func _buscar_sitio() -> Vector3:
	var mg: Node3D = mundo.mundo_grande
	var mar: Node = mundo.modulo("mar")
	if mar and mar.has_method("sitio_planta"):
		var p: Vector3 = mar.sitio_planta()
		if p != Vector3.INF:
			return Vector3(roundf(p.x), 0, roundf(p.z))
	var mejor := INF
	var donde := Vector3.INF
	for cz in mg.carreteras_x:
		for paso in range(-45, 46):
			var c := Vector3(roundf(mg.centro.x + paso * 40.0), 0, roundf(cz - 74.0))
			var d := Vector2(c.x - mg.centro.x, c.z - mg.centro.z).length()
			if d < 650.0 or absf(d - LEJOS) >= mejor:
				continue
			if _libre(Rect2(c.x - 82, c.z - 62, 164, 128)):
				mejor = absf(d - LEJOS)
				donde = c
	if donde != Vector3.INF:
		mg.reservar(Rect2(donde.x - 80, donde.z - 60, 160, 128))
	return donde


func _libre(r: Rect2) -> bool:
	var mg: Node3D = mundo.mundo_grande
	if mg.barrio.grow(25).intersects(r):
		return false
	for q in mg.reservas:
		if q.grow(10).intersects(r):
			return false
	for x in mg.carreteras_z:
		if x > r.position.x - 14 and x < r.end.x + 14:
			return false
	for cz in mg.carreteras_x:
		if cz > r.position.y - 8 and cz < r.end.y:
			return false
	for i in 6:
		for j in 5:
			if mg.bioma(r.position.x + r.size.x * i / 5.0, r.position.y + r.size.y * j / 4.0) == "lago":
				return false
	return true


# (grupo "techos": la lluvia, el sonido y la cámara solo preguntan si hay techo encima)
func poner_visto(_visto: bool, _suave := false) -> void:
	pass


func rectangulos() -> Array:
	return []


func cubre(c: Vector2i) -> bool:
	if recinto == null:
		return false
	return recinto.en_nave(Vector3(c.x + 0.5, 0, c.y + 0.5) - sitio)


# ------------------------------------------------------------------ cosas que se usan

func empezar(_nueva: bool) -> void:
	_crear_traje()
	if recinto == null:
		return
	_dia = mundo.reloj.dia
	abajo = Node3D.new()
	arriba = Node3D.new()
	recinto.detalle.add_child(abajo)
	recinto.detalle.add_child(arriba)
	_poner_botin()
	_poner_pasos()
	_poner_rumores()
	_interfaz()
	_sonidos()
	_al_dia()


func _crear_traje() -> void:
	if traje:
		return
	traje = Traje.new()
	traje.planta = self
	add_child(traje)


func _usable(padre: Node3D, pos: Vector3, texto: Callable, accion: Callable, margen := 0.0) -> Node3D:
	var u := Node3D.new()
	u.set_script(Usable)
	u.texto = texto
	u.accion = accion
	u.margen = margen
	padre.add_child(u)
	u.position = pos
	return u


func _mueble(id: String, padre: Node3D, pos: Vector3, giro := 0.0) -> void:
	var m: Node = mundo.modulo("muebles")
	if m:
		m.crear(id, padre, Transform3D(Basis(Vector3.UP, deg_to_rad(giro)), pos))


## Sitio dentro de las oficinas (o, si las casas nuevas están apagadas, en la sala de turbinas).
func _en_oficina(x: float, y: float, z: float, si_no: Vector3) -> Vector3:
	return CASA + Vector3(x, y, z) if edificio else si_no


func _poner_botin() -> void:
	var o := _en_oficina(1.3, 0.05, 0.5, Vector3(-23.2, 0.05, 8.0))
	_mueble("taquilla", abajo, o)
	_cajon("vestuario", abajo, o + Vector3(0, 0, 0.3), 0.2)
	o = _en_oficina(2.6, 0.05, 0.5, Vector3(-23.2, 0.05, 10.5))
	_mueble("taquilla", abajo, o)
	_cajon("vestuario2", abajo, o + Vector3(0, 0, 0.3))
	o = _en_oficina(0.5, 0.05, 9.4, Vector3(-6.0, 0.05, -7.4))
	_mueble("vitrina_medica", abajo, o, 90.0 if edificio else 0.0)
	_cajon("enfermeria", abajo, o + Vector3(0.3, 0, 0), 0.4)
	o = _en_oficina(16.0, 0.05, 0.5, Vector3(-9.0, 0.05, -7.4))
	_mueble("archivador", abajo, o)
	_cajon("deposito", abajo, o + Vector3(0, 0, 0.3), 0.6)
	var d: Node3D = recinto.detalle
	_cajon("garita", d, Vector3(5.2, 0.05, 49.3), 0.6)
	_cajon("camion", d, Vector3(-20, 0.05, 41), 2.0)
	_mueble("armero", d, Vector3(12.5, 0.05, -7.4))
	_cajon("armero", d, Vector3(12.5, 0.05, -7.2))
	_mueble("caja_fuerte", d, Vector3(-23.3, 0.05, 6.4), 90)
	_cajon("taller", d, Vector3(-23.1, 0.05, 6.4))
	_mueble("pila_formularios", d, Vector3(26.0, 0.05, 7.6), 30)
	_cajon("reactor", d, Vector3(26.0, 0.05, 7.6))


func _cajon(clave: String, padre: Node3D, pos: Vector3, margen := 0.0) -> void:
	var u := _usable(padre, pos, Callable(), Callable(), margen)
	u.name = "Botin_" + clave
	u.texto = func() -> String: return "" if registrado.has(clave) else Datos.BOTIN[clave][0]
	u.accion = _registrar.bind(clave, u)


func _registrar(clave: String, u: Node3D) -> void:
	mundo.empezar_tarea(u, "Searching...", 1.8, func():
		if not registrado.has(clave):
			_hacer("cajon", clave))
	mundo.tarea["gesto"] = func():
		mundo.jugador.gesto_mano = 0.4
		SonidoVivo.emitir("planta/fusible_%d" % randi_range(1, 3), u.global_position + Vector3.UP, &"Cuerpo", -10.0, randf_range(0.7, 0.9), 8.0)


## Lo que había en el cajón, a la mochila (y lo que no cabe, al suelo).
func _cobrar_cajon(clave: String) -> void:
	var lista: Array[String] = []
	for q in Datos.BOTIN[clave][1]:
		var tipo: String = q[0]
		if tipo == "@arma":
			tipo = _un_arma()
		if tipo == "":
			continue
		var n: int = mundo.recoger(tipo, q[1])
		if n < q[1]:
			mundo.soltar_en_suelo(tipo, q[1] - n)
		lista.append("%s x%d%s" % [mundo.OBJETOS[tipo]["nombre"], q[1], " (on the ground)" if n < q[1] else ""])
	mundo.mostrar_mensaje("Found: " + ", ".join(lista), 3.5, "bien")


## El arma del armero de los guardias, según el mapa (datos/objetos_extra/armas.gd, MS-07).
func _un_arma() -> String:
	var armas: Array = ["doscanos", "cerrojo", "asalto"].filter(func(id): return mundo.OBJETOS.has(id) and not id in Botin.ESCONDIDAS)
	if armas.is_empty():
		return ""
	return armas[Modulos.azar(mundo.semilla_mapa, "arma_planta").randi() % armas.size()]


func _nota(clave: String, padre: Node3D, pos: Vector3, texto: String, margen := 0.0) -> void:
	_usable(padre, pos, func() -> String: return texto, _leer.bind(clave), margen)


func _leer(clave: String) -> void:
	var n: Array = Datos.NOTAS[clave].duplicate()
	if "%s" in n[1]:
		n[1] = n[1] % Datos.rumbo(mundo.mundo_grande.centro, sitio)
	var m: Node = mundo.modulo("muebles")
	if m:
		m.leer(n)
	else:
		mundo.mostrar_mensaje(n[1], 6.0)
	if clave == "rumor":
		descubrir()


## Marca la planta en el mapa.
func descubrir() -> void:
	if conocida():
		return
	mundo.vinetas_vistas.append("zona_planta")
	mundo.mostrar_mensaje("Marked on your map: the plant that did not explode", 3.5)


func conocida() -> bool:
	return "zona_planta" in mundo.vinetas_vistas


func _poner_pasos() -> void:
	var d: Node3D = recinto.detalle
	# cuadro de fusibles
	_usable(d, Vector3(-21.4, 0.05, -6.9), func() -> String:
		if encendido or fusibles >= Datos.FUSIBLES:
			return ""
		if _tengo("fusible") > 0:
			return "Fit a fuse  (%d/%d)" % [fusibles, Datos.FUSIBLES]
		return "Fuse board: %d of %d  —  look in the offices and the trucks" % [fusibles, Datos.FUSIBLES],
		_poner_fusible, 0.2)
	# generador: primero el combustible, después el arranque
	_usable(d, Vector3(-17, 0.05, -4.2), func() -> String:
		if encendido:
			return ""
		if not gasolina:
			return "Pour the fuel into the generator" if _tengo("n") > 0 else "Generator: empty tank  —  it wants a Fuel can"
		if fusibles < Datos.FUSIBLES:
			return "Generator: ready, but the board is missing fuses  (%d/%d)" % [fusibles, Datos.FUSIBLES]
		return "Start the generator",
		_usar_generador, 1.0)
	# caja roja con la llave, en el despacho del director
	var p := _en_oficina(3.6, 3.05, 0.35, Vector3(-3.4, 0.05, -7.6))
	var caja := Recinto.Malla.new()
	caja.caja("pintura_roja", Vector3(0, 1.45, 0), Vector3(0.5, 0.6, 0.14), Recinto.c(Recinto.ROJO))
	caja.caja("vidrio", Vector3(0, 1.45, 0.08), Vector3(0.38, 0.44, 0.02), Color.WHITE)
	var mi: MeshInstance3D = recinto.colgar(caja, arriba, "CajaLlave")
	mi.position = p
	var llave := Piezas.poner("llave", arriba, p + Vector3(0, 1.4, 0.1), 0, 1.6)
	llave.name = "Llave"
	_usable(arriba, p + Vector3(0, 0, 0.3), func() -> String: return "" if registrado.has("llave") else "Take the Director's key", _hacer.bind("llave"), 0.7)
	_nota("director", arriba, _en_oficina(1.4, 3.05, 1.0, Vector3(-1.4, 0.05, -7.4)), "Read the memo on the wall")
	_hoja(arriba, _en_oficina(1.4, 4.5, 0.28, Vector3(-1.4, 1.5, -7.72)))
	_nota("operador", arriba, _en_oficina(6.6, 3.05, 7.8, Vector3(1.0, 0.05, -7.4)), "Read the night shift notes")
	_hoja(arriba, _en_oficina(6.6, 4.5, 7.28, Vector3(1.0, 1.5, -7.72)))
	_nota("garita", d, Vector3(3.2, 0.05, 50.9), "Read the gate log")
	_hoja(d, Vector3(3.2, 1.5, 50.84))
	# sala de control: tablero en la pared y tres pupitres
	var c := _en_oficina(11.0, 3.02, 7.25, Vector3(-8, 0.04, 8.6))
	var tab := Piezas.poner("tablero", arriba, c, 0)
	tab.name = "Tablero"
	_pantalla = Label3D.new()
	_pantalla.font = load("res://assets/fuentes/VT323-Regular.ttf")
	_pantalla.font_size = 72
	_pantalla.pixel_size = 0.0045
	_pantalla.outline_size = 0
	_pantalla.position = c + Vector3(0, 1.5, 0.27)
	arriba.add_child(_pantalla)
	for lado in [-1, 1]:
		var l := MeshInstance3D.new()
		var b := QuadMesh.new()
		b.size = Vector2(1.5, 0.28)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.1, 0.02, 0.02)
		mat.emission_enabled = true
		b.material = mat
		l.mesh = b
		l.position = c + Vector3(lado * 2.28, 2.3, 0.25)
		arriba.add_child(l)
		_luces_tablero.append(mat)
	for i in 3:
		var q := c + Vector3(-2.6 + i * 2.6, 0, 1.55)
		Piezas.poner("pupitre", arriba, q, 0)
		recinto.choque(q + Vector3(0, 0.5, 0), Vector3(2.3, 1.0, 0.7))
	var luz := OmniLight3D.new()
	luz.name = "LuzTablero"
	luz.position = c + Vector3(0, 1.9, 1.5)
	luz.omni_range = 6.0
	luz.light_energy = 0.7
	arriba.add_child(luz)
	_usable(arriba, c + Vector3(0, 0, 2.1), func() -> String:
		if llave_puesta:
			return ""
		if not encendido:
			return "Control console: dead. No power"
		return "Turn the Director's key: release the winch" if _tengo("llave_director") > 0 else "Control console: needs the Director's key",
		_usar_consola, 0.6)
	# la puerta y la manivela
	_usable(d, Vector3(18.6, 0.05, 1.0), func() -> String:
		return "" if encendido else "Reactor door: electric, and there is no power", func(): _negar(), 1.5)
	var man := _usable(d, Recinto.MANIVELA + Vector3(0, 0.05, 0.9), func() -> String:
		if ganada or progreso >= 1.0:
			return ""
		if not llave_puesta:
			return "Winch: locked from the control room"
		return "" if girando else ("Hold: turn the winch" if progreso <= 0.0 else "Hold: keep turning  (%d%%)" % int(progreso * 100)),
		_agarrar, 0.4)
	man.name = "Manivela"


func _hoja(padre: Node3D, pos: Vector3) -> void:
	var m := Recinto.Malla.new()
	m.caja("liso", Vector3.ZERO, Vector3(0.3, 0.42, 0.012), Recinto.c(Recinto.CREMA))
	m.caja("liso", Vector3(0, 0.14, 0.008), Vector3(0.22, 0.05, 0.004), Recinto.c(Recinto.ROJO))
	for i in 5:
		m.caja("liso", Vector3(-0.01 * (i % 2), 0.06 - i * 0.05, 0.008), Vector3(0.22 - 0.02 * (i % 3), 0.012, 0.004), Recinto.c(Color("4a443c")))
	recinto.colgar(m, padre, "Hoja").position = pos


## Letreros en la carretera: uno a la salida del barrio y otro en el desvío de la planta.
func _poner_rumores() -> void:
	var mg: Node3D = mundo.mundo_grande
	var cerca := INF
	var cz := 0.0
	for q in mg.carreteras_x:
		if absf(q - mg.centro.z) < cerca:
			cerca = absf(q - mg.centro.z)
			cz = q
	var hacia := signf(sitio.x - mg.centro.x)
	for p in [Vector3(mg.centro.x + hacia * 46.0, 0, cz - 5.2), Vector3(sitio.x - 13.0, 0, sitio.z + 66.0)]:
		p.y = mg.altura(p.x, p.z)
		var n := Node3D.new()
		add_child(n)
		n.position = p
		var m := Recinto.Malla.new()
		for x in [-0.8, 0.8]:
			m.caja("oxido", Vector3(x, 0.8, -0.05), Vector3(0.08, 1.7, 0.08), Recinto.c(Recinto.OSCURO), true)
		recinto.colgar(m, n, "Postes")
		recinto.letrero(n, Vector3(0, 1.75, 0), 0, "АЭС %s" % ("→" if p.x < sitio.x and p.x < sitio.x - 60 else ("←" if p.x > sitio.x + 60 else "↑")),
			"POWER PLANT %s\nROAD CLOSED" % ("AHEAD" if p.distance_to(sitio) < 200 else Datos.rumbo(mg.centro, sitio).to_upper()))
		_nota("rumor", n, Vector3(0, 0, 0.4), "Read the newspaper pinned to the sign", 0.8)
		_hoja(n, Vector3(0.7, 1.05, 0.02))


# ------------------------------------------------------------------ los pasos

func _tengo(tipo: String) -> int:
	if tipo == "llave_director":  # va colgada del cuello: no ocupa mochila ni se puede perder
		return 1 if registrado.has("llave") and not llave_puesta else 0
	return mundo.mochila.cantidad(mundo.OBJETOS[tipo]["nombre"])


func _negar() -> void:
	SonidoVivo.emitir("planta/negado", mundo.jugador.global_position + Vector3.UP, &"Cuerpo", -6.0, 1.0, 14.0)


## Alguien de aquí da un paso: se lo pide al anfitrión o, si lo es (o juega solo), lo hace ya.
func _hacer(que: String, clave := "") -> void:
	if Red.es_cliente():
		Red.extra.planta.pedir(que, clave)
	else:
		respuesta(que, clave, atender(que, clave))


## (anfitrión o partida sola) Apunta un paso, lo haya dado quien lo haya dado. false = no tocaba, o alguien llegó antes.
func atender(que: String, clave := "") -> bool:
	if ganada:
		return false
	var guarda := false
	match que:
		"fusible":
			if encendido or fusibles >= Datos.FUSIBLES:
				return false
			fusibles += 1
		"gasolina":
			if gasolina or encendido:
				return false
			gasolina = true
		"arranque":
			if encendido or not gasolina or fusibles < Datos.FUSIBLES:
				return false
			encender()
			return true
		"cajon":
			if not Datos.BOTIN.has(clave) or registrado.has(clave):
				return false
			registrado[clave] = true
		"llave":
			if registrado.has("llave"):
				return false
			registrado["llave"] = true
		"consola":
			if not encendido or llave_puesta or not registrado.has("llave"):
				return false
			llave_puesta = true
			_se_suelta()
			guarda = true
		"agarrar":
			if not llave_puesta:
				return false
			if not ataque:
				_autoguardar()
				_empezar_ataque()
		_:
			return false
	_al_dia()
	Red.extra.planta.repartir()
	if guarda:
		_autoguardar()
	return true


## Lo que nota quien dio el paso: el gesto, el botín, o que le devuelvan lo que había puesto.
func respuesta(que: String, clave: String, bien: bool) -> void:
	var j: Node3D = mundo.jugador
	match que:
		"fusible":
			if bien:
				j.gesto_mano = 0.5
				SonidoVivo.emitir("planta/fusible_%d" % randi_range(1, 3), recinto.cuadro.global_position + Vector3.UP, &"Cuerpo", 0.0, 1.0, 20.0)
				mundo.mostrar_mensaje("Fuse fitted  (%d/%d)" % [fusibles, Datos.FUSIBLES], 1.8)
			else:
				_devolver("fusible")
		"gasolina":
			if bien:
				_dar("o")
				mundo.mostrar_mensaje("The tank is full. The gauge says: patriotic.", 2.5)
			else:
				_devolver("n")
		"cajon":
			if bien:
				_cobrar_cajon(clave)
			else:
				mundo.mostrar_mensaje("Empty. A comrade was faster.", 2.0)
		"llave":
			if bien:
				SonidoVivo.emitir("planta/palanca", j.global_position + Vector3.UP, &"Cuerpo", -6.0, 1.3, 14.0)
				j.gesto_mano = 0.5
				mundo.mostrar_mensaje("Director's key. It says: NOT FOR USE.", 3.0, "bien")
		"consola":
			if bien:
				j.gesto_mano = 0.6
			else:
				_negar()
		"agarrar":
			if bien:
				girando = true
			else:
				_negar()


func _dar(tipo: String) -> void:
	if mundo.recoger(tipo, 1) < 1:
		mundo.soltar_en_suelo(tipo, 1)
	else:
		mundo.mostrar_mensaje("+1 %s" % mundo.OBJETOS[tipo]["nombre"], 2.0, "botin")


func _devolver(tipo: String) -> void:
	_dar(tipo)
	_negar()


func _poner_fusible() -> void:
	if _tengo("fusible") < 1:
		_negar()
		return
	mundo.mochila.quitar(mundo.OBJETOS["fusible"]["nombre"], 1)
	_hacer("fusible")


func _usar_generador() -> void:
	if not gasolina:
		if _tengo("n") < 1:
			_negar()
			return
		mundo.empezar_tarea(_cerca_de(Vector3(-17, 0.05, -4.2)), "Pouring fuel...", 2.5, func():
			if _tengo("n") < 1 or gasolina:
				return
			mundo.mochila.quitar(mundo.OBJETOS["n"]["nombre"], 1)
			_hacer("gasolina"))
		mundo.tarea["gesto"] = func(): mundo.jugador.gesto_mano = 0.6
		return
	if fusibles < Datos.FUSIBLES:
		_negar()
		return
	mundo.empezar_tarea(_cerca_de(Vector3(-17, 0.05, -4.2)), "Cranking the engine...", 3.0, _hacer.bind("arranque"))
	var toses := [0]
	mundo.tarea["gesto"] = func():
		mundo.jugador.gesto_mano = 0.6
		if toses[0] == 0:
			SonidoVivo.emitir("planta/arranque", recinto.generador.global_position + Vector3.UP, &"Cuerpo", 4.0, 1.0, 60.0)
		toses[0] += 1


## El usable que está en ese punto (para que la tarea sepa dónde mirar).
func _cerca_de(p: Vector3) -> Node3D:
	for n in recinto.detalle.get_children():
		if n.get_script() == Usable and n.position.is_equal_approx(p):
			return n
	return recinto.generador


func encender() -> void:
	encendido = true
	_se_enciende()
	mundo.energia_mundo.ruido(recinto.generador.global_position, 60.0)
	_al_dia()
	Red.extra.planta.repartir()
	_autoguardar()


## Vuelve la luz y se abre la puerta (se ve igual en todas las pantallas).
func _se_enciende() -> void:
	recinto.poner_corriente(true)
	recinto.abrir_puerta()
	zona.puerta_abierta = true
	SonidoVivo.emitir("planta/alarma", recinto.puerta.global_position + Vector3(0, 4, 0), &"Suspenso", 2.0, 1.0, 90.0)
	SonidoVivo.emitir("planta/eje_1", recinto.puerta.global_position + Vector3(0, 2, 0), &"Suspenso", 4.0, 0.7, 60.0)
	if _estoy_cerca():
		_rotulo("POWER", "The reactor door is opening. Everyone heard it.", 3.5)
		_callar = _t + 5.0
		mundo.camara_arriba.sacudir(0.25)
	elif Red.activa():
		mundo.mostrar_mensaje("The plant has power again. Officially it always did.", 3.5)


func _usar_consola() -> void:
	if not encendido or _tengo("llave_director") < 1:
		_negar()
		return
	_hacer("consola")


func _se_suelta() -> void:
	SonidoVivo.emitir("planta/palanca", arriba.get_node("Tablero").global_position + Vector3.UP, &"Cuerpo", 2.0, 1.0, 25.0)
	mundo.mostrar_mensaje("WINCH RELEASED. The panel adds: THERE IS NO WINCH.", 3.5, "bien")


func _agarrar() -> void:
	if not llave_puesta:
		_negar()
		return
	_hacer("agarrar")


func _empezar_ataque() -> void:
	ataque = true
	_espera_oleada = 4.0
	_espera_voz = 1.5
	_mentira = 0
	if _estoy_cerca():
		_s_sirena.play()
		_rotulo("LOWER THE LID", "Hold on. They are all coming.", 3.0)
		_callar = _t + 5.0
	else:
		mundo.mostrar_mensaje("Someone is lowering the lid at the plant. The siren calls you.", 4.0)


func _estoy_cerca() -> bool:
	return not Red.activa() or mundo.jugador.global_position.distance_to(sitio) < 160.0


# ------------------------------------------------------------------ en compañía

## (anfitrión) Cómo está todo, para los demás.
func estado_red() -> Dictionary:
	return {"registrado": registrado.duplicate(), "fusibles": fusibles, "gasolina": gasolina, "encendido": encendido,
		"llave": llave_puesta, "progreso": progreso, "ganada": ganada, "gano_en": gano_en, "ataque": ataque, "de_antes": _de_antes}


## (invitado) Lo que dice el anfitrión. "de_golpe": al entrar, sin rótulos ni sonidos por lo que ya pasó.
func poner_estado(d: Dictionary, de_golpe: bool) -> void:
	var luz: bool = d["encendido"] and not encendido
	var suelta: bool = d["llave"] and not llave_puesta
	registrado = d["registrado"].duplicate()
	fusibles = d["fusibles"]
	gasolina = d["gasolina"]
	encendido = d["encendido"]
	llave_puesta = d["llave"]
	progreso = d["progreso"]
	ganada = d["ganada"]
	gano_en = d.get("gano_en", -1.0)
	_de_antes = d.get("de_antes", false)
	if luz and de_golpe:
		_encendida_ya()
	elif luz:
		_se_enciende()
	if suelta and not de_golpe:
		_se_suelta()
	if d["ataque"] and not ataque:
		_empezar_ataque()
	elif ataque and not d["ataque"]:
		_parar_ataque()
	if final == null:
		recinto.poner_tapa(1.0 if ganada else progreso)
	_al_dia()


## (invitado) Por dónde va la tapa. Entre aviso y aviso sigue bajando sola a ese ritmo.
func poner_avance(p: float, ritmo: float, gente: int) -> void:
	if ataque and final == null:
		progreso = p
		_ritmo = ritmo
		_gente = maxi(0, gente - (1 if girando else 0))


func junto_a_la_manivela(p: Vector3, de_mas := 0.0) -> bool:
	var man: Vector3 = sitio + Recinto.MANIVELA + Vector3(0, 0, 0.9)
	return Vector2(p.x - man.x, p.z - man.z).length() <= ALCANCE_MANIVELA + de_mas


## Quién sigue de pie: tú y, si hay compañía, los demás.
func _vivos() -> Array:
	if Red.activa():
		return Red.objetivos()
	return [] if mundo.supervivencia.esta_muerto else [mundo.jugador]


func _autoguardar() -> void:
	if autoguardado and not Red.es_cliente():
		mundo.guardar_partida()


## Rótulo grande que no pisa los iconos de arriba.
func _rotulo(grande: String, pequeno: String, segundos: float) -> void:
	mundo.hud.rotulo(grande, pequeno, segundos, false)
	var r: Node = mundo.hud.get_child(-1)
	if r.is_in_group("rotulos"):  # que baje desde su sitio y no pise el ojo de arriba
		r.get_child(1).grow_vertical = Control.GROW_DIRECTION_END


## Lo pregunta el mundo al morir: a partir del arranque, morir aquí te devuelve a la última partida guardada.
func protege_partida() -> bool:
	if recinto == null or not encendido or ganada or not _dentro(mundo.jugador.global_position):
		return false
	Ajustes.cargar_partida = true  # "empezar de nuevo" sigue la partida guardada
	_vuelve_de_morir = true
	return true


## Al volver de morir aquí: la partida se guardó justo al agarrar la manivela, quizá medio muerto y quemándote.
## Sin este respiro, volvías a morir a los segundos una y otra vez.
func _respiro() -> void:
	if not _vuelve_de_morir:
		return
	_vuelve_de_morir = false
	var s: Node = mundo.supervivencia
	s.salud = maxf(s.salud, 70.0)
	s.radiacion = minf(s.radiacion, 25.0)
	_yodo = maxf(_yodo, 150.0)


func _dentro(p: Vector3) -> bool:
	return absf(p.x - sitio.x) < 80.0 and absf(p.z - sitio.z) < 62.0


func ayudantes() -> int:
	var n := 0
	var m: Vector3 = sitio + Recinto.MANIVELA
	for s in get_tree().get_nodes_in_group("supervivientes"):
		if s.get("aliado") and not s.get("muerto") and s.global_position.distance_to(m) < 12.0:
			n += 1
	return n


func _seguir_ataque(delta: float) -> void:
	var j: Node3D = mundo.jugador
	var man: Vector3 = sitio + Recinto.MANIVELA + Vector3(0, 0, 0.9)
	var manda := not Red.es_cliente()
	if girando and (not Input.is_action_pressed("interactuar") or not junto_a_la_manivela(j.global_position) or j.muerto):
		girando = false
		mundo.hud.poner_construccion("")
	var ritmo := _ritmo
	if manda:
		var manos: int = Red.extra.planta.manos() + (1 if girando else 0)  # la primera mano gira; las demás ayudan
		var gente := ayudantes()
		_gente = gente + manos - (1 if girando else 0)
		ritmo = maxf(1.0 if manos > 0 else 0.0, Datos.BAJA_SOLA) + (gente + maxi(0, manos - 1)) * Datos.AYUDA_COMPANERO
		Red.extra.planta.avance(delta, progreso, ritmo, gente + manos)
	else:
		Red.extra.planta.girar(girando, delta)
	# (el invitado no la cierra por su cuenta: espera a que lo diga el anfitrión)
	progreso = minf(1.0 if manda else maxf(progreso, 0.995), progreso + ritmo * delta / Datos.SEGUNDOS_MANIVELA)
	recinto.poner_tapa(progreso)
	var rueda := Piezas.parte(recinto.malacate, "Rueda")
	if rueda:
		rueda.rotation.x += delta * (3.4 if girando else 0.9) * (1.0 + 0.4 * sin(_t * 4.0))
	_diente -= delta * ritmo
	if _diente <= 0.0:
		_diente = 0.34
		SonidoVivo.emitir("planta/trinquete_%d" % randi_range(1, 5), man + Vector3.UP, &"Cuerpo", 0.0 if girando else -8.0, randf_range(0.94, 1.06), 40.0)
	if girando:
		var hacia: Vector3 = sitio + Recinto.MANIVELA - j.global_position
		j.mirando = atan2(-hacia.x, -hacia.z)
		j.gesto_mano = 0.3
		if fmod(_t, 0.7) < delta:
			mundo.camara_arriba.sacudir(0.06)
	if not _s_cadena.playing:
		_s_cadena.play()
	if not manda:
		return
	_espera_ruido -= delta
	if _espera_ruido <= 0.0:
		_espera_ruido = 2.0
		mundo.energia_mundo.ruido(man, 70.0)
	_espera_voz -= delta
	if _espera_voz <= 0.0:
		_espera_voz = 9.0
		_mentir()
	_espera_oleada -= delta
	if _espera_oleada <= 0.0:
		_espera_oleada = Datos.CADA_OLEADA
		_oleada()
	if progreso >= 1.0:
		_ganar()


func _mentir() -> void:
	Red.extra.planta.voz(_mentira)
	decir_mentira(_mentira)
	_mentira += 1


func decir_mentira(i: int) -> void:
	if not _estoy_cerca():
		return
	SonidoVivo.emitir("planta/carillon", sitio + Vector3(30, 9, 10), &"Radio", 0.0, 1.0, 120.0)
	var texto: String = Datos.MENTIRAS[posmod(i, Datos.MENTIRAS.size())]
	var p: Node = mundo.modulo("propaganda")
	if p and p.get("emisora"):
		p.emisora.subtitulo_calle(texto, 5.0)
	else:
		mundo.mostrar_mensaje("LOUDSPEAKER: " + texto, 5.0)


func _oleada() -> void:
	var n := mini(_azar.randi_range(2, 4), Datos.tope_ataque(mundo.reloj.dia) - _bichos.size() - _pendientes)
	for i in n:
		# trepan por la esquina rota o entran por la puerta de la sala de turbinas
		var p := Vector3(48.0, 0.2, 6.5) if _azar.randf() < 0.6 else Vector3(15.5, 0.2, 1.0)
		_nacer(p + Vector3(_azar.randf_range(-1.6, 1.6), 0, _azar.randf_range(-1.6, 1.6)), true)


func _nacer(local: Vector3, furioso := false) -> void:
	_pendientes += 1
	Reparto.encargar(func():
		_pendientes -= 1
		if _vivos().is_empty() or ganada:
			return
		var e: Node3D = mundo.crear_enemigo(sitio + local, true)
		e.set_meta("de_zona", true)
		e.set_meta("de_planta", true)
		_bichos.append(e)
		if furioso:
			mundo.energia_mundo.ruido(sitio + Recinto.MANIVELA, 40.0))


# ------------------------------------------------------------------ los que viven ahí

const NIDOS := [Vector3(-14, 0, 1.5), Vector3(-6, 0, 1.8), Vector3(8, 0, 1.8), Vector3(15, 0, 3), Vector3(-19, 0, 8), Vector3(12, 0, 10.6),
	Vector3(-33, 0, 32), Vector3(-10, 0, 27), Vector3(10, 0, 33), Vector3(26, 0, 30), Vector3(48, 0, 32), Vector3(-50, 0, 40), Vector3(-34, 0, 6),
	Vector3(26, 0, -14), Vector3(28, 0, 6), Vector3(46, 0, -14), Vector3(-34, 0, 18), Vector3(60, 0, 42), Vector3(18, 0, 45)]


func _vivientes(d: float) -> void:
	if Red.es_cliente():
		return  # los pone el anfitrión, también alrededor de los invitados
	var gente := _vivos()
	for g in gente:
		d = minf(d, g.global_position.distance_to(sitio))
	var quedan: Array = []
	for b in _bichos:
		if is_instance_valid(b) and not b.get("muriendo"):
			quedan.append(b)
		else:
			_muertos += 1
	_bichos = quedan
	if d > 190.0:
		for b in _bichos:
			Reparto.borrar(b)
		_bichos.clear()
		return
	if ataque or ganada or d > 110.0 or mundo.intro_activa:
		return
	var quiero := maxi(0, Datos.infectados(mundo.reloj.dia) - _muertos)
	if _bichos.size() + _pendientes >= quiero:
		return
	for intento in 5:
		var p: Vector3 = NIDOS[_azar.randi() % NIDOS.size()] + Vector3(_azar.randf_range(-1, 1), 0.1, _azar.randf_range(-1, 1))
		if gente.all(func(g): return (sitio + p).distance_to(g.global_position) > 24.0):
			_nacer(p)
			return


func al_nuevo_dia(n: int) -> void:
	_dia = n
	_muertos = 0
	if ganada and final == null and Fisica.on("radiacion_baja") and gano_en >= 0.0:
		var k := limpieza()
		var antes := (_minuto() - gano_en - 1440.0) / (DIAS_LIMPIAR * 1440.0)
		if k < 1.0:
			mundo.mostrar_mensaje("The air is getting cleaner. Radiation down %d%%. The Party takes credit." % roundi(k * 100.0), 5.0)
		elif antes < 1.0:
			mundo.mostrar_mensaje("The meter is quiet. Officially, it was never loud.", 5.0)
	_reponer_fusible()


## Los fusibles solo salen de aquí (hay cuatro y hacen falta tres). Si alguien los perdió, cada mañana aparece
## otro en el camión: sin esto la partida se quedaba sin final.
func _reponer_fusible() -> void:
	if recinto == null or encendido or Red.es_cliente() or not registrado.has("camion"):
		return
	var hay := fusibles + _tengo("fusible")
	for clave in Datos.BOTIN:
		if not registrado.has(clave):
			for q in Datos.BOTIN[clave][1]:
				hay += int(q[1]) if q[0] == "fusible" else 0
	if hay >= Datos.FUSIBLES:
		return
	registrado.erase("camion")
	_al_dia()
	Red.extra.planta.repartir()
	var p: Node = mundo.modulo("propaganda")
	if p and p.get("emisora"):
		p.emisora.subtitulo_calle(Datos.FUSIBLE_NUEVO, 7.0)


# ------------------------------------------------------------------ protección y objetos

func _llevo(tipo: String) -> bool:
	var frio: Node = mundo.modulo("frio")
	if frio and frio.get("ropero"):
		var lugar: String = mundo.OBJETOS[tipo]["prenda"][0]
		return frio.ropero._puesto.get(lugar, {}).get("tipo", "") == tipo
	return _puesto.get(tipo, false) and _tengo(tipo) > 0


## ¿Hace falta el traje completo para aguantar dentro de la alambrada?
func pide_traje() -> bool:
	return traje != null and Traje.prendido() and not ganada and final == null and not _de_antes


## Por cuánto se multiplica la radiación que te llega (lo pregunta el mundo en _actualizar_radiacion).
func proteccion() -> float:
	var k := 1.0
	for tipo in ["traje_plomo", "mascara_gas"]:
		if _llevo(tipo):
			k *= Datos.PROTEGE[tipo]
	if _yodo > 0.0:
		k *= Datos.PROTEGE["yodo"]
	if traje and Traje.prendido() and traje.completo():
		k *= DatosTraje.PROTEGE
	elif pide_traje() and _dentro(mundo.jugador.global_position):
		k *= DatosTraje.SIN_TRAJE
	if final:
		k = 0.0
	return k


func usar_objeto(tipo: String, datos: Dictionary) -> bool:
	match tipo:
		"traje_plomo", "mascara_gas":
			SonidoVivo.emitir("planta/traje", mundo.jugador.global_position + Vector3.UP, &"Cuerpo", -4.0, 1.0, 10.0)
			var frio: Node = mundo.modulo("frio")
			if frio and frio.get("ropero"):
				frio.ropero.usar(tipo, datos)
			else:
				_puesto[tipo] = not _puesto.get(tipo, false)
				mundo.mostrar_mensaje(("Wearing: " if _puesto[tipo] else "Took off: ") + datos["nombre"], 2.0)
			return false
		"contador":
			var n: float = mundo.nivel_radiacion
			mundo.mostrar_mensaje("Dosimeter: %.1f per second%s" % [n, "   (official reading: 0.0)" if n > 0.05 else ""], 3.0)
			return false
		"pastillas_yodo":
			_yodo = Datos.SEGUNDOS_YODO
			mundo.mostrar_mensaje("Iodine: radiation gets in at half speed for 7 minutes", 3.0, "bien")
			return true
		"suero":
			mundo.supervivencia.sumar("radiacion", -70.0)
			mundo.supervivencia.sumar("salud", 35.0)
			mundo.mostrar_mensaje("Serum No. 5. Nobody asks about 1 to 4.", 3.0, "bien")
			return true
	return false


# ------------------------------------------------------------------ pantalla

func _interfaz() -> void:
	_capa = CanvasLayer.new()
	_capa.layer = 1
	add_child(_capa)
	_vaho = ColorRect.new()
	_vaho.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vaho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := Shader.new()
	s.code = """
shader_type canvas_item;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, 2.1);
	float d = length(pow(abs(p), vec2(2.6)));
	float v = smoothstep(0.62, 1.12, d);
	COLOR = vec4(0.02, 0.03, 0.02, v * 0.86);
}
"""
	var m := ShaderMaterial.new()
	m.shader = s
	_vaho.material = m
	_vaho.visible = false
	_capa.add_child(_vaho)
	_letra = Label.new()
	_letra.add_theme_font_override("font", load("res://assets/fuentes/PTSans-Bold.ttf"))
	_letra.add_theme_font_size_override("font_size", 17)
	_letra.add_theme_color_override("font_color", Color("e6d9b8"))
	_letra.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_letra.add_theme_constant_override("outline_size", 6)
	_letra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_letra.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_letra.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_letra.position.y = 60
	_capa.add_child(_letra)


## Lo que toca hacer ahora ("" = nada que decir).
func objetivo() -> String:
	if recinto == null or ganada or final or not conocida():
		_callar = _t + 5.5  # deja leer primero el rótulo grande del lugar
		return ""
	var j: Vector3 = mundo.jugador.global_position
	if not _dentro(j) and j.distance_to(sitio) > 160.0:
		_callar = _t + 5.5
		return ""
	if _t < _callar:
		return ""
	if ataque:
		var barra := "█".repeat(int(progreso * 20.0)).rpad(20, "░")
		var ayuda := "" if _gente == 0 else "\n%d comrade%s pushing with you" % [_gente, "" if _gente == 1 else "s"]
		return "LID %s %d%%\nhold the winch, or fight and let it sink slowly%s" % [barra, int(progreso * 100), ayuda]
	if pide_traje() and not traje.completo():
		var f: Array = traje.faltan()
		if f.is_empty():
			return "YOU HAVE THE WHOLE PLANT SUIT. WEAR IT\nput on: " + Traje.nombres(traje.sin_poner())
		return "NOT DRESSED FOR WORK  ·  PLANT SUIT %d/%d\nstill missing: %s\ngo in like this and the air kills you" % [traje.cuantas(), traje.total(), Traje.nombres(f)]
	if not encendido:
		var falta: Array[String] = ["fuses %d/%d" % [mini(fusibles + _tengo("fusible"), Datos.FUSIBLES), Datos.FUSIBLES],
			"fuel " + ("ok" if gasolina or _tengo("n") > 0 else "missing"), "key " + ("ok" if _tengo("llave_director") > 0 else "missing")]
		if not Traje.prendido() and not _llevo("traje_plomo") and not registrado.has("vestuario"):
			falta.push_front("find a suit (offices)")
		return "RESTART THE GENERATOR IN THE TURBINE HALL\n" + "  ·  ".join(falta)
	if not llave_puesta:
		return "RELEASE THE WINCH FROM THE CONTROL ROOM\n" + ("offices, upper floor" if _tengo("llave_director") > 0 else "the Director's key is in the Director's office, upper floor")
	return "LOWER THE LID BY HAND\nreactor hall  ·  suit on, iodine first, guns loaded"


func pistas() -> Array:
	if girando:
		return [{"accion": "interactuar", "texto": "Keep holding"}]
	return []


# ------------------------------------------------------------------ sonido

func _bucle(nombre: String, pos: Vector3, alcance: float, db: float) -> AudioStreamPlayer3D:
	var p: AudioStreamPlayer3D = SonidoVivo.crear_emisor(recinto, &"Suspenso", alcance)
	p.stream = SonidoVivo.en_bucle(SonidoVivo.uno("planta/" + nombre))
	p.volume_db = db
	p.position = pos
	return p


func _sonidos() -> void:
	_s_reactor = _bucle("reactor", Recinto.POZO + Vector3(0, 2, 0), 70.0, 0.0)
	_s_motor = _bucle("generador", Vector3(-17, 1, -5.2), 55.0, 0.0)
	_s_sirena = _bucle("sirena", Vector3(20, 14, 12), 220.0, 2.0)
	_s_cadena = _bucle("cadena", Recinto.POZO + Vector3(0, 8, 0), 40.0, -4.0)


# ------------------------------------------------------------------ cada fotograma

## Pone el sitio como dicen las variables (al empezar, al cargar y en cada paso).
func _al_dia() -> void:
	if recinto == null or recinto.cuadro == null:
		return
	for i in Datos.FUSIBLES:
		var f := Piezas.parte(recinto.cuadro, "Fusible%d" % (i + 1))
		if f and i < fusibles and f.get_child_count() == 0:
			Piezas.poner("fusible", f, Vector3.ZERO, 0)
	if arriba and arriba.has_node("Llave"):
		arriba.get_node("Llave").visible = not registrado.has("llave")
	if _pantalla:
		_pantalla.text = "" if not encendido else ("CORE\nCOVERED\n(IT ALWAYS WAS)" if ganada else ("CORE: OPEN\nOFFICIAL: SHUT\n3.6" if not llave_puesta else "WINCH: FREE\nLID: UP\n3.6"))
		_pantalla.modulate = Color(0.5, 1.3, 0.6) if ganada else Color(1.6, 0.75, 0.3)
		arriba.get_node("LuzTablero").light_color = Color(0.6, 1.0, 0.65) if ganada else (Color(1.0, 0.72, 0.4) if encendido else Color(1.0, 0.2, 0.1))
		arriba.get_node("LuzTablero").light_energy = 1.6 if encendido else 0.6
	zona.sellada = ganada


const DIAS_LIMPIAR := 3.0  # días de juego hasta que el aire queda limpio
const AIRE_RESTO := 0.05  # lo que no se va nunca
const CUERPO_LIMPIA := [6.0, 9.0]  # cuántas veces más rápido suelta el cuerpo la dosis (al ganar, al final)


## Con la tapa cerrada la radiación de todo el mapa baja de a poco (interruptor "radiacion_baja").
## 0 = como siempre, 1 = ya pasaron los tres días. Sale de la hora del juego, así que se guarda sola.
func limpieza() -> float:
	if gano_en < 0.0 or not ganada or not Fisica.on("radiacion_baja"):
		return 0.0
	return clampf((_minuto() - gano_en) / (DIAS_LIMPIAR * 1440.0), 0.0, 1.0)


## Por cuánto se multiplica la radiación de las zonas y la lluvia (lo pregunta el mundo).
func aire() -> float:
	return lerpf(1.0, AIRE_RESTO, limpieza())


func _minuto() -> float:
	return mundo.reloj.dia * 1440.0 + mundo.reloj.minutos


## Cada medio segundo: el cuerpo se limpia más rápido y las zonas verdes se van apagando.
func _limpiar_mundo() -> void:
	if ganada and gano_en < 0.0:
		gano_en = _minuto()  # (acaba de ganar, o es una partida ganada antes de que esto existiera)
	var k := limpieza()
	var limpia := ganada and Fisica.on("radiacion_baja")
	mundo.supervivencia.limpia_radiacion = lerpf(CUERPO_LIMPIA[0], CUERPO_LIMPIA[1], k) if limpia else 1.0
	for z in get_tree().get_nodes_in_group("zonas_radiactivas"):
		if z.has_method("apagar"):
			z.apagar(1.0 - k)


func _process(delta: float) -> void:
	if recinto == null or mundo.jugador == null or _capa == null:
		return
	_t += delta
	_yodo = maxf(0.0, _yodo - delta)
	var j: Vector3 = mundo.jugador.global_position
	var d := j.distance_to(sitio)
	recinto.actualizar(delta, 0.0 if final else d)  # (el final se ve entero aunque estés en otra parte)
	if ataque and not final:
		_seguir_ataque(delta)
		if ataque and not Red.es_cliente() and _vivos().is_empty():
			_parar_ataque()
			Red.extra.planta.repartir()
	if fmod(_t, 0.5) < delta:
		_cada_medio(d)
	var enm: bool = _llevo("mascara_gas") and not mundo.supervivencia.esta_muerto and final == null
	_vaho.visible = enm and (mundo.primera_persona or _dentro(j))
	if enm:
		_espera_respira -= delta
		if _espera_respira <= 0.0:
			_espera_respira = 3.6
			SonidoVivo.emitir("planta/respira_%d" % randi_range(1, 2), j + Vector3(0, 1.6, 0), &"Cuerpo", -13.0, randf_range(0.96, 1.04), 6.0)
	if d < 90.0 and not mundo.supervivencia.esta_muerto and recinto.fuego_a(j) < 0.9:
		mundo.supervivencia.salud = maxf(0.0, mundo.supervivencia.salud - 12.0 * delta)
		if mundo.supervivencia.salud <= 0.0:
			mundo.supervivencia.sumar("salud", 0.0)
	if mundo.nivel_radiacion > Datos.QUEMA_DESDE and not mundo.supervivencia.esta_muerto and _dentro(j):
		mundo.supervivencia.salud = maxf(0.0, mundo.supervivencia.salud - 3.0 * delta)
		if mundo.supervivencia.salud <= 0.0:
			mundo.supervivencia.sumar("salud", 0.0)


func _cada_medio(d: float) -> void:
	_letra.text = objetivo()
	_letra.visible = mundo.hud.visible
	_limpiar_mundo()
	if fmod(_t, 1.0) < 0.55:
		_vivientes(d)
		# luces del tablero: parpadean con corriente
		for i in _luces_tablero.size():
			var on := encendido and (ganada or (int(_t) + i) % 2 == 0)
			_luces_tablero[i].emission = Color(0.2, 1.0, 0.35) if ganada else Color(1.0, 0.25, 0.1)
			_luces_tablero[i].emission_energy_multiplier = 2.5 if on else 0.0
	_sonar_si(_s_reactor, d < 110.0 and not ganada)
	_sonar_si(_s_motor, d < 110.0 and encendido)
	_sonar_si(_s_sirena, d < 260.0 and ataque and not ganada)
	if not ataque and _s_cadena.playing:
		_s_cadena.stop()
	if edificio and arriba:
		var y: float = mundo.jugador.global_position.y - sitio.y
		var dentro: bool = edificio.dentro(mundo.jugador.global_position)
		arriba.visible = not dentro or y > 1.9 or mundo.primera_persona
	if not _rumor_radio and mundo.reloj.dia >= 3 and not conocida():
		var p: Node = mundo.modulo("propaganda")
		if p and p.get("emisora"):
			_rumor_radio = true
			p.emisora.subtitulo_calle(Datos.RUMORES_RADIO[0] % Datos.rumbo(mundo.mundo_grande.centro, sitio), 7.0)
			descubrir()


func _sonar_si(p: AudioStreamPlayer3D, si: bool) -> void:
	if si != p.playing:
		if si:
			p.play()
		else:
			p.stop()


func _parar_ataque() -> void:
	ataque = false
	girando = false
	mundo.hud.poner_construccion("")


# ------------------------------------------------------------------ ganar

func _ganar() -> void:
	var d := resumen()
	d["decreto"] = Decreto.activo()
	var nombres := {}
	for id in Red.jugadores:
		nombres[id] = String(Red.jugadores[id].get("nombre", "Someone"))
	d["jugadores"] = nombres
	Red.extra.planta.ganar(d)
	ganar_de_red(d)
	Red.extra.planta.repartir()


## Empieza el final con la hoja del anfitrión. En la de cada uno, los otros jugadores son los camaradas.
func ganar_de_red(d: Dictionary) -> void:
	if final:
		return
	d = d.duplicate(true)
	var otros: Array = []
	for id in d["jugadores"]:
		if id != Red.mi_id():
			otros.append(d["jugadores"][id])
	d["companeros"] = otros + d["companeros"]
	d.erase("jugadores")
	_parar_ataque()
	ganada = true
	final = Node3D.new()
	final.set_script(Final)
	final.planta = self
	final.mundo = mundo
	final.datos = d
	add_child(final)


## (invitado) El anfitrión cerró la partida en pleno final: se acaba de ver, y después solo queda el menú.
func sin_anfitrion() -> void:
	de_otro = true
	final.sin_anfitrion()


## Lo que se cuenta en la pantalla final (y lo que recibe el módulo "campana").
func resumen() -> Dictionary:
	var companeros: Array = []
	for s in get_tree().get_nodes_in_group("supervivientes"):
		if s.get("aliado") and not s.get("muerto"):
			companeros.append(str(s.get("nombre")))
	var mascotas: Array = []
	var m: Node = mundo.modulo("mascota")
	for q in ["perro", "loro"]:
		if m and is_instance_valid(m.get(q)):
			var n = m.get(q).get("nombre")
			mascotas.append(str(n) if n is String and n != "" else ("the dog" if q == "perro" else "the parrot"))
	for d in Red.extra.animales.ajenos.values():  # los perros de los otros jugadores
		for a in d.values():
			if is_instance_valid(a) and a.es_mascota and a.estado != "muerto":
				mascotas.append(a.nombre if a.nombre != "" else "the dog")
	return {"dias": mundo.reloj.dia, "monedas": monedas_dadas, "companeros": companeros, "mascotas": mascotas, "semilla": mundo.semilla_mapa}


## (scripts/modulos/limosna.gd) Cada moneda que tiras a los infectados.
func moneda_dada() -> void:
	if not Red.es_cliente():  # (las de los invitados las cuenta el anfitrión)
		monedas_dadas += 1


## La cámara es del final mientras dura (la pregunta el mundo en _colocar_camara).
func camara_propia(camara: Camera3D, delta: float) -> bool:
	return final != null and final.colocar_camara(camara, delta)


func acabar_final() -> void:
	if final:
		final.queue_free()
		final = null
	_al_dia()
	_autoguardar()


# ------------------------------------------------------------------ guardar

func guardar() -> Dictionary:
	return {"registrado": registrado.duplicate(), "fusibles": fusibles, "gasolina": gasolina, "encendido": encendido, "llave": llave_puesta,
		"progreso": progreso, "ganada": ganada, "gano_en": gano_en, "monedas": monedas_dadas, "yodo": _yodo, "muertos": _muertos, "radio": _rumor_radio, "puesto": _puesto.duplicate(),
		"traje": traje.vistas.duplicate() if traje else {}, "de_antes": _de_antes}


func cargar(d: Dictionary) -> void:
	registrado = d.get("registrado", {}).duplicate()
	fusibles = d.get("fusibles", 0)
	gasolina = d.get("gasolina", false)
	encendido = d.get("encendido", false)
	llave_puesta = d.get("llave", false)
	progreso = d.get("progreso", 0.0)
	ganada = d.get("ganada", false)
	gano_en = d.get("gano_en", -1.0)
	monedas_dadas = d.get("monedas", 0)
	_yodo = d.get("yodo", 0.0)
	_muertos = d.get("muertos", 0)
	_rumor_radio = d.get("radio", false)
	_puesto = d.get("puesto", {}).duplicate()
	_crear_traje()
	traje.vistas = d.get("traje", {}).duplicate()
	_de_antes = d.get("de_antes", not d.has("traje") and not registrado.is_empty())
	_respiro()
	if recinto == null:
		return
	if encendido:
		_encendida_ya()
	recinto.poner_tapa(1.0 if ganada else progreso)
	_al_dia()


## Con luz y la puerta abierta desde antes (al cargar o al entrar con la partida empezada).
func _encendida_ya() -> void:
	recinto.poner_corriente(true)
	recinto.abrir_puerta(true)
	zona.puerta_abierta = true
