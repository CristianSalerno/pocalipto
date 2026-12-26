extends Node3D
## LA CAMPAÑA (MS-11, 23/12/2026). Interruptor: Fisica "campana" (apagado, todo como antes: la intro en bici).
##   - Partida nueva: apareces en una parada de autobús en mitad de la nada (scripts/3d/campana/parada_inicio.gd).
##   - Las cuotas: el objetivo a pasitos (scripts/3d/campana/cuotas.gd), tecla 0.
##   - Los decretos del Plan Quinquenal (dificultades): sus efectos están en scripts/3d/campana/decretos.gd.
##   - El mundo cambia con los días: más infectados cerca de la planta y un parte cada mañana.
##   - Al ganar (módulo "planta", señal partida_ganada) se abre el decreto siguiente.
## Números y textos: datos/campana.gd.

const Datos = preload("res://datos/campana.gd")
const Decretos = preload("res://scripts/3d/campana/decretos.gd")
const Parada = preload("res://scripts/3d/campana/parada_inicio.gd")
const Cuotas = preload("res://scripts/3d/campana/cuotas.gd")
const Humo = preload("res://scripts/3d/campana/humo_planta.gd")
const Intro = preload("res://scripts/3d/campana/intro_parada.gd")
const Aviso = preload("res://scripts/3d/campana/aviso_decreto.gd")
const LugarCasas = preload("res://scripts/3d/casas/lugar_casas.gd")
const Modulos = preload("res://scripts/modulos/modulos.gd")
const ZONA := Vector2(36, 18)     # metros reservados para la parada (sin árboles y llanos)
const A_LA_CARRETERA := 7.5       # de la parada al centro de la carretera
const BICI := Vector3(3.1, 0, 3.4)  # la bici tirada, vista desde la parada
const CERCA_MIN := 170.0          # la casa más cercana, ni pegada...
const CERCA_MAX := 330.0          # ...ni a más de unos 2 minutos a pie

var mundo: Node3D
var parada: Node3D = null
var sitio := Vector3.INF
var lugar: Node3D
var cuotas: CanvasLayer
var humo: MeshInstance3D
var intro: CanvasLayer = null
var _gente := Vector3.INF
var _lista := false


# ------------------------------------------------------------------ el sitio

func poner_lugares() -> void:
	if not Fisica.on("campana") or mundo.mundo_grande == null or mundo.en_patio():
		return
	if Red.es_cliente():
		sitio = Red.bienvenida.get("parada", Vector3.INF)
	elif not mundo.datos_cargados.is_empty():
		# Las partidas de antes no tienen parada: donde iría puede haber ya una casa hecha por el jugador
		sitio = mundo.datos_cargados.get("modulos", {}).get("campana", {}).get("sitio", Vector3.INF)
	else:
		sitio = _buscar_sitio()
		if sitio == Vector3.INF:
			push_warning("Campaña: no hay sitio para la parada en este mapa")
	if sitio == Vector3.INF:
		return
	mundo.mundo_grande.reservar(_zona(sitio))
	parada = Node3D.new()
	parada.name = "Parada"
	parada.set_script(Parada)
	add_child(parada)
	parada.position = sitio
	parada.construir(self)
	lugar = Node3D.new()
	lugar.set_script(LugarCasas)
	parada.add_child(lugar)
	lugar.configurar("parada_nada", "STOP: NOWHERE", "The end of route 5. Also the beginning.", 18.0)


func _zona(p: Vector3) -> Rect2:
	return Rect2(p.x - ZONA.x / 2.0, p.z + A_LA_CARRETERA - 3.5 - ZONA.y, ZONA.x, ZONA.y)


## Al norte de una carretera que va de oeste a este, lejos del barrio y con una casa a uno o dos minutos.
func _buscar_sitio() -> Vector3:
	var mg: Node3D = mundo.mundo_grande
	var r := Modulos.azar(mundo.semilla_mapa, "parada")
	var habitados := _habitados()
	var mejor := INF
	var elegido := Vector3.INF
	for cz: float in mg.carreteras_x:
		for i in 90:
			var p := Vector3(roundf(mg.centro.x + r.randf_range(-1500.0, 1500.0)), 0, cz - A_LA_CARRETERA)
			if not _libre(_zona(p)):
				continue
			var cerca := INF
			for h: Vector3 in habitados:
				cerca = minf(cerca, Vector2(h.x - p.x, h.z - p.z).length())
			var del_barrio := Vector2(p.x - mg.centro.x, p.z - mg.centro.z).length()
			var nota := absf(cerca - (CERCA_MIN + CERCA_MAX) / 2.0) * (3.0 if cerca < CERCA_MIN or cerca > CERCA_MAX else 0.3)
			nota += maxf(0.0, 420.0 - del_barrio) * 4.0
			nota += {"campo": 0.0, "pradera": 10.0, "secarral": 30.0, "bosque": 90.0}.get(mg.bioma(p.x, p.z - 10.0), 200.0)
			var a_planta := p.distance_to(donde_planta())
			nota += maxf(0.0, 650.0 - a_planta) * 2.0 + maxf(0.0, a_planta - 1500.0) * 0.1
			if nota < mejor:
				mejor = nota
				elegido = p
	return elegido


func _libre(z: Rect2) -> bool:
	var mg: Node3D = mundo.mundo_grande
	if mg.barrio.grow(60).intersects(z):
		return false
	for r in mg.reservas:
		if r.grow(20).intersects(z):
			return false
	for x in mg.carreteras_z:
		if x > z.position.x - 20 and x < z.end.x + 20:
			return false
	for cz in mg.carreteras_x:
		if cz > z.position.y - 8 and cz < z.end.y:
			return false
	for i in 5:
		for j in 5:
			if mg.bioma(z.position.x + z.size.x * i / 4.0, z.position.y + z.size.y * j / 4.0) == "lago":
				return false
	return true


func _habitados() -> Array:
	var lista := []
	for l in get_tree().get_nodes_in_group("lugares"):
		if l != lugar:
			lista.append(l.global_position)
	var casas: Node = mundo.modulo("casas")
	if casas and casas.get("barrios") != null:
		for b in casas.barrios:
			lista.append(b.global_position)
	lista.append(mundo.mundo_grande.centro)
	return lista


## Dónde está la planta (si su módulo no está, la fábrica).
func donde_planta() -> Vector3:
	var planta: Node = mundo.modulo("planta")
	if planta and planta.get("sitio") is Vector3 and planta.sitio != Vector3.INF:
		return planta.sitio
	if mundo.fabrica:
		return mundo.fabrica.global_position
	return Vector3(mundo.mundo_grande.centro.x + 900.0, 0, mundo.mundo_grande.centro.z)


## El sitio habitado más cercano a la parada.
func donde_gente() -> Vector3:
	if _gente == Vector3.INF:
		var mejor := INF
		for h: Vector3 in _habitados():
			if h.distance_to(sitio) < mejor:
				mejor = h.distance_to(sitio)
				_gente = h
	return _gente


## "1.2 km to the north-east"
func rumbo(desde: Vector3, a: Vector3) -> String:
	var v := a - desde
	var nombre: String = Datos.RUMBOS[posmod(roundi(atan2(v.z, v.x) / (TAU / 8.0)), 8)]
	var m := Vector2(v.x, v.z).length()
	return ("%.1f km to the %s" % [m / 1000.0, nombre]) if m > 950.0 else ("%d m to the %s" % [roundi(m / 50.0) * 50, nombre])


func carta() -> Array:
	return [Datos.CARTA[0], Datos.CARTA[1] % rumbo(sitio, donde_planta())]


# ------------------------------------------------------------------ empezar

## ¿Esta partida nueva empieza en la parada? (Ajustes.intro lo apagan las pruebas automáticas.)
func empieza_lejos() -> bool:
	return parada != null and mundo.datos_cargados.is_empty() and Ajustes.intro and not Red.es_cliente()


func empezar(nueva: bool) -> void:
	if not Fisica.on("campana") or mundo.en_patio():
		return
	_lista = true
	cuotas = CanvasLayer.new()
	cuotas.set_script(Cuotas)
	cuotas.mundo = mundo
	cuotas.modulo = self
	add_child(cuotas)
	_despejar_vallas()
	humo = MeshInstance3D.new()
	humo.set_script(Humo)
	humo.mundo = mundo
	humo.modulo = self
	add_child(humo)
	Fisica.cambiada.connect(func(clave: String, _v): if clave == "campana": _segun_interruptor())
	var planta: Node = mundo.modulo("planta")
	if planta and planta.has_signal("partida_ganada"):
		planta.connect("partida_ganada", al_ganar)
	if nueva:
		cuotas.de_serie = mundo.mochila.contenido.keys()
	if nueva and Decretos.invierno() and not Red.es_cliente():
		mundo.clima.poner("nevada", 200.0)
	if nueva and empieza_lejos():
		_aparecer()
	if intro == null:  # (en línea o al cargar no hay intro que enseñe la cuota)
		get_tree().create_timer(6.0).timeout.connect(cuotas.avisar)


## La propaganda de las carreteras se reparte antes que la parada: aquí no hace falta más.
func _despejar_vallas() -> void:
	var propaganda: Node = mundo.modulo("propaganda")
	if parada and propaganda and propaganda.get("_sitios") is Array:
		var z := _zona(sitio).grow(5.0)
		propaganda._sitios = propaganda._sitios.filter(func(s): return not z.has_point(Vector2(s.pos.x, s.pos.z)))


func _aparecer() -> void:
	var j: Node3D = mundo.jugador
	j.global_position = parada.de_pie()
	if mundo.reloj.hora_inicio == 16.0:  # (si en Opciones se eligió otra hora, se respeta)
		mundo.reloj.minutos = 7.4 * 60.0
	mundo.mundo_grande.crear_todo_ya()
	_dejar_bici()
	mundo.vinetas_vistas.append("lugar_parada_nada")  # (que su cartel no pise el del primer día)
	if Red.activa():
		return
	parada.sentarse(true)
	intro = CanvasLayer.new()
	intro.set_script(Intro)
	intro.mundo = mundo
	intro.modulo = self
	add_child(intro)


## Alguien se cansó de esperar el autobús y dejó la bici tirada al lado: para no empezar a pie.
## Eléctrica, con algo más de media batería (unos 12 minutos; después se va a pierna). Se guarda como las demás.
func _dejar_bici() -> void:
	var pos: Vector3 = mundo.mundo_grande._en_el_suelo(parada.to_global(BICI))
	var b: Node3D = mundo.crear_bici(pos, parada.global_rotation.y + 1.2, "bici_parada", "ebike")
	b.bateria = 58.0
	b.tirar_quieta(1.0)


## (online) Quien entra aparece pegado al anfitrión; si es en la parada, en la parte libre de delante.
func sitio_invitado(p: Vector3) -> Vector3:
	if parada == null or p.distance_to(sitio) > 6.0:
		return p
	return parada.to_global(Vector3(randf_range(-1.5, 1.5), 0.2, randf_range(1.2, 2.2)))


func _segun_interruptor() -> void:
	var si := Fisica.on("campana")
	if intro and not si:
		intro.terminar()
	visible = si
	process_mode = Node.PROCESS_MODE_INHERIT if si else Node.PROCESS_MODE_DISABLED
	cuotas.visible = si


## Mientras dura la intro, la cámara la lleva ella (lo pregunta mundo_3d.gd en _colocar_camara).
func lleva_camara(camara: Camera3D, delta: float) -> bool:
	if intro == null:
		return false
	mundo.mundo_grande.vista_de_arriba(false)
	mundo.brazos_fp.visible = false
	mundo.movil.poner_en_3d(false)
	mundo.jugador.modelo.visible = true
	intro.colocar(camara, delta)
	return true


# ------------------------------------------------------------------ cuotas, días y victoria

func cumplir(id: String) -> void:
	if cuotas:
		cuotas.cumplir(id)


func al_consumir(_tipo: String, datos: Dictionary) -> void:
	if datos.get("consumir", {}).has("hambre") or datos.get("consumir", {}).has("sed"):
		cumplir("comer")


## Por cuánto se multiplica la probabilidad de infectados sueltos en este trozo de campo (mundo_grande.gd).
func densidad(p: Vector3) -> float:
	if not _lista or not Fisica.on("campana"):
		return 1.0
	var dia: int = mundo.reloj.dia
	if parada and dia <= Datos.CALMA_DIAS and p.distance_to(sitio) < Datos.CALMA_RADIO:
		return 0.0
	var campo := minf(1.0 + Datos.CAMPO_POR_DIA * (dia - 1), Datos.CAMPO_MAXIMO)
	var cerca := 1.0 - smoothstep(Datos.PLANTA_RADIO * 0.6, Datos.PLANTA_RADIO, Vector2(p.x - donde_planta().x, p.z - donde_planta().z).length())
	return lerpf(campo, minf(Datos.PLANTA_PRIMER_DIA + Datos.PLANTA_POR_DIA * (dia - 1), Datos.PLANTA_MAXIMO), cerca)


## A medianoche cambia el día; el parte sale por la mañana (cuotas.gd mira la hora y llama a parte()).
func al_nuevo_dia(_dia: int) -> void:
	if cuotas:
		cuotas.parte_pendiente = true


## Coches abandonados: ninguno a la vista de la parada (el primero hay que ganárselo andando).
func coche_permitido(coche: Array) -> bool:
	return parada == null or coche[0].distance_to(sitio) > Datos.SIN_COCHES


func parte() -> void:
	mundo.mostrar_mensaje("MORNING NEWS · " + Datos.parte(mundo.reloj.dia), 8.0, "voz")


func al_ganar(_resumen: Dictionary = {}) -> void:
	cumplir("sellar")
	var nuevo: Dictionary = Decretos.ganar(Decretos.activo())
	if nuevo.is_empty():
		return
	var a := CanvasLayer.new()
	a.set_script(Aviso)
	a.decreto = nuevo
	get_tree().root.add_child(a)  # (así sobrevive a la pantalla final y a volver al menú)


# ------------------------------------------------------------------ guardar

func guardar() -> Dictionary:
	var d := {"decreto": Ajustes.decreto}
	if parada:
		d["sitio"] = sitio
		d["parada"] = parada.guardar()
	if cuotas:
		d["cuotas"] = cuotas.guardar()
	return d


func cargar(d: Dictionary) -> void:
	if parada:
		parada.cargar(d.get("parada", {}))
	if cuotas:
		cuotas.cargar(d.get("cuotas", {}))
