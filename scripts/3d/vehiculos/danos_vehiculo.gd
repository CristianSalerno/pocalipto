extends FisicaVehiculo
## Todo lo que se le rompe a un vehículo: chapa, vidrios, repuestos, humo, fuego y explosión.
## Lo decide quien lo maneja (`mio()`); a los demás les llega el estado ya decidido (red.gd).

const Averias := preload("res://scripts/3d/vehiculos/averias_vehiculo.gd")
const TIEMPO_FUEGO := 10.0  # segundos para salir corriendo
const LEJOS_FUEGO := 60.0

var mundo: Node
var semilla := 0
var fraccion_inicial := 1.0
var energia := 0.0
var energia_max := 0.0
var partes := {}  # repuesto → está o no
var motor_encendido := false
var luces_on := false
var ardiendo := false
var inapagable := false
var explotado := false
var golpes_vidrio := {}  # vidrio → golpes recibidos
var ruedas: Array[Node3D] = []
var faros: Array[SpotLight3D] = []
var ocupantes := {}  # asiento → jugador (1 si no hay red)
var dueno := 1

var _t_fuego := 0.0
var _humo: Node3D
var _clase_humo := ""
var _rueda_falta := ""
var _avisar := false


func mio() -> bool:
	return not Red.activa() or dueno == Red.mi_id()


## Si el vehículo lo lleva otro, se le pide a él. Devuelve true si ya está pedido.
func _delego(metodo: String, args: Array) -> bool:
	if mio():
		return false
	Red.vehiculo_pedir(String(name), metodo, args)
	return true


func avisar() -> void:
	_avisar = true
	despertar()


func despertar() -> void:
	if is_inside_tree() and not is_physics_processing():
		set_physics_process(true)


# --- Repuestos ---------------------------------------------------------------

func le_falta(parte: String) -> bool:
	return partes.has(parte) and not partes[parte]


func _repasar_averia() -> void:
	averia = ""
	for p in ["bateria", "motor", "rueda", "radiador"]:
		if le_falta(p):
			averia = p
			break
	if dibujo == null:
		return
	if partes.has("rueda"):
		if _rueda_falta == "":
			_rueda_falta = "rueda_ti" if dibujo.piezas.has("rueda_ti") else "rueda_t"
		if le_falta("rueda"):
			dibujo.quitar(_rueda_falta)
			_ladeo_averia = 0.035 * (-1.0 if _rueda_falta.ends_with("d") else 1.0)
		else:
			dibujo.devolver(_rueda_falta)
			_ladeo_averia = 0.0


func sacar_parte(parte: String) -> void:
	if _delego("sacar_parte", [parte]):
		partes[parte] = false
		_repasar_averia()
		return
	partes[parte] = false
	if parte in ["bateria", "motor"]:
		motor_encendido = false
	_repasar_averia()
	_actualizar_estado()
	avisar()


func poner_parte(parte: String) -> void:
	if _delego("poner_parte", [parte]):
		partes[parte] = true
		_repasar_averia()
		return
	partes[parte] = true
	if parte == "motor":
		salud = maxf(salud, vida_max * 0.3)
	_repasar_averia()
	_actualizar_estado()
	avisar()


## El kit de mecánico: endereza la chapa y repone vidrios, luces y puertas.
func arreglar_chapa() -> void:
	if explotado:
		return
	if _delego("arreglar_chapa", []):
		return
	salud = vida_max
	Averias.reparar(self)
	dibujo.desabollar()
	for n in dibujo.perdidas.keys():
		if not (n == _rueda_falta and le_falta("rueda")):
			dibujo.devolver(n)
	golpes_vidrio.clear()
	for v in dibujo.vidrios():
		dibujo.rajar(v, 0.0)
	for n in dibujo.piezas:
		if String(n).begins_with("puerta_") or n in ["capo", "baul"]:
			dibujo.abrir(n, 0.0)
	_actualizar_estado()
	avisar()


func necesita_chapa() -> bool:
	if explotado:
		return false
	return salud < vida_max * 0.97 or dibujo.perdidas.size() > (1 if le_falta("rueda") else 0) or Averias.hay(self)


# --- Nafta y batería ---------------------------------------------------------

func tipo_energia() -> String:
	return datos.get("energia", "")


func cargar_energia(cuanto: float) -> float:
	if explotado or energia_max <= 0.0:
		return 0.0
	var entra := clampf(cuanto, 0.0, energia_max - energia)
	if entra <= 0.0:
		return 0.0
	energia += entra
	if not _delego("cargar_energia", [entra]):
		avisar()
	return entra


# --- Golpes ------------------------------------------------------------------

func recibir_dano(cantidad: float, punto: Vector3) -> void:
	if cantidad <= 0.5 or explotado or volcado and cantidad < 1.0:
		return
	if _delego("recibir_dano", [cantidad, punto]):
		return
	despertar()
	if dibujo:
		dibujo.abollar(dibujo.to_local(punto), clampf(cantidad * 0.008, 0.02, 0.2))
	salud = maxf(salud - cantidad, 0.0)
	if salud <= 0.0:
		if partes.get("motor", false):
			partes["motor"] = false
			_repasar_averia()
		motor_encendido = false
		if not ardiendo and tipo_energia() != "" and energia > 0.5 and randf() < 0.55:
			encender_fuego(false)
	elif cantidad >= 14.0 and datos.desventaja == "bateria_fuego" and randf() < 0.25:
		encender_fuego(true)
	Averias.por_golpe(self, cantidad)
	_actualizar_estado()
	avisar()


## Un choque: se desprenden las piezas que estén cerca del golpe.
func romper_por_golpe(impacto: float, punto: Vector3) -> void:
	if explotado or dibujo == null:
		return
	if _delego("romper_por_golpe", [impacto, punto]):
		return
	var imp: float = impacto * datos.fragil / 1.35 * (0.6 if blindaje >= 1 else 1.0)
	if imp < 4.0:
		return
	var p := dibujo.to_local(punto)
	var cerca: Array = []
	for n in dibujo.piezas:
		if not dibujo.tiene(n) or _minimo(n) > imp:
			continue
		var d := _centro_de(n).distance_to(Vector3(p.x, clampf(p.y, 0.3, 1.3), p.z))
		if d < 1.1 + imp * 0.05:
			cerca.append([d, String(n)])
	cerca.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var empuje := (global_position - punto).normalized() * -minf(imp * 0.25, 4.0) + vel * 0.4
	var quedan := int(imp / 3.0) + 1
	for c in cerca:
		if quedan <= 0:
			break
		var n: String = c[1]
		if not dibujo.tiene(n):
			continue
		quedan -= 1
		if n.begins_with("vidrio_"):
			if imp >= 7.0 or golpes_vidrio.get(n, 0) > 0:
				romper_pieza(n, empuje)
			else:
				golpes_vidrio[n] = 1
				dibujo.rajar(n, 0.6)
		elif n == "capo" or n == "baul" or n.begins_with("puerta_"):
			if imp > 12.0:
				romper_pieza(n, empuje)
			else:
				dibujo.abrir(n, randf_range(0.12, 0.55))
		elif n.begins_with("rueda_"):
			if randf() < 0.5 and partes.get("rueda", false):
				_rueda_falta = n
				_soltar_pedazo(n, empuje)
				partes["rueda"] = false
				_repasar_averia()
		else:
			romper_pieza(n, empuje)
	_actualizar_estado()
	avisar()


## Desde qué golpe se rompe cada clase de pieza
func _minimo(n: String) -> float:
	if n.begins_with("lente_") or n.begins_with("espejo_"):
		return 4.0
	if n.begins_with("vidrio_"):
		return 5.0 if datos.golpes_vidrio > 0 else 1000.0
	if n.begins_with("paragolpes") or n in ["banderin", "sirena", "cartel_pare", "carga_techo", "portaequipajes"]:
		return 7.0
	if n in ["capo", "baul"] or n.begins_with("puerta_"):
		return 9.0
	if n == "salchicha":
		return 8.0
	if n.begins_with("rueda_"):
		return 11.0
	return 1000.0


func _centro_de(n: String) -> Vector3:
	var m: MeshInstance3D = dibujo.piezas[n]
	return dibujo.to_local(m.global_transform * m.get_aabb().get_center())


func romper_pieza(n: String, empuje: Vector3) -> void:
	if not dibujo.tiene(n):
		return
	_soltar_pedazo(n, empuje)
	dibujo.quitar(n)
	_avisar = true


func _soltar_pedazo(n: String, empuje: Vector3) -> void:
	var ef := EfectosVehiculo.de(self)
	if ef == null or not dibujo.tiene(n):
		return
	if n.begins_with("vidrio_") or n.begins_with("lente_"):
		var c := dibujo.to_global(_centro_de(n))
		ef.vidrio(c, empuje)
		if n.begins_with("vidrio_"):
			_sonar_uno("vidrio_roto", 3, c, 0.9)
	else:
		ef.pedazo(dibujo.copia_de(n), dibujo.piezas[n].global_transform, empuje)


func _sonar_uno(base: String, cuantos: int, donde: Vector3, volumen: float) -> void:
	var ef := EfectosFisica.de(self)
	if ef:
		ef.sonar_uno(base, cuantos, donde, volumen, randf_range(0.93, 1.07))


func _sonar(nombre: String, volumen: float, tono := 1.0) -> void:
	var ef := EfectosFisica.de(self)
	if ef:
		ef.sonar(nombre, global_position + Vector3.UP * 0.6, volumen, tono)


## El vidrio que tiene delante el colgado de ese hueco ("" si solo hay chapa).
func _vidrio_de(hueco: String) -> String:
	var donde := ancla_trepar(hueco)
	var cual := ""
	var mejor := 1.7
	for n in dibujo.piezas:
		if String(n).begins_with("vidrio_"):
			var d := _centro_de(n).distance_to(donde)
			if d < mejor:
				mejor = d
				cual = n
	return cual


## ¿Está roto el vidrio de ese hueco? (Entonces el colgado mete los brazos.)
func ventana_rota(hueco: String) -> bool:
	if datos.abierto:
		return false
	var cual := _vidrio_de(hueco)
	return cual != "" and not dibujo.tiene(cual)


## Un infectado colgado golpea: primero raja el vidrio, después lo rompe y al final te alcanza a ti.
func golpe_de_infectado(hueco: String) -> void:
	if _delego("golpe_de_infectado", [hueco]) or explotado:
		return
	var donde := ancla_trepar(hueco)
	var cual := _vidrio_de(hueco)
	if not datos.abierto and cual == "":
		return  # solo hay chapa: hace ruido y nada más
	if datos.abierto or not dibujo.tiene(cual):
		_herir_cerca(donde)
		return
	if datos.golpes_vidrio <= 0:
		return
	var hacen_falta: int = datos.golpes_vidrio * (2 if blindaje >= 1 else 1)
	golpes_vidrio[cual] = golpes_vidrio.get(cual, 0) + 1
	if golpes_vidrio[cual] >= hacen_falta:
		romper_pieza(cual, Vector3.UP)
	else:
		dibujo.rajar(cual, float(golpes_vidrio[cual]) / hacen_falta)
	avisar()


func _herir_cerca(donde: Vector3) -> void:
	var elegido := -1
	var mejor := 2.2
	for a in ocupantes:
		var d: float = call("sitio", a).origin.distance_to(donde)
		if d < mejor:
			mejor = d
			elegido = a
	if elegido > 0:
		herir_ocupante(elegido, randf_range(3.0, 6.0))  # (pegan casi una vez por segundo cada uno: con más, morías en 4 s)


func herir_ocupante(asiento: int, dano: float) -> void:
	var quien: int = ocupantes.get(asiento, -1)
	if quien < 0:
		return
	if not Red.activa() or quien == Red.mi_id():
		if mundo:
			mundo.herir_en_vehiculo(dano)
	else:
		Red.vehiculo_herir(quien, dano)


# --- Humo, fuego y explosión -------------------------------------------------

func encender_fuego(sin_remedio := false) -> void:
	if ardiendo or explotado:
		return
	ardiendo = true
	inapagable = sin_remedio
	_t_fuego = TIEMPO_FUEGO
	motor_encendido = false
	_sonar("luz_chispazo_1", 0.8, 0.7)
	_actualizar_estado()
	avisar()
	if mundo and _viaja_alguien_de_aca():
		mundo.mostrar_mensaje("IT'S ON FIRE! Get out!", 4.0)


func apagar() -> void:
	if _delego("apagar", []) or not ardiendo or explotado:
		return
	ardiendo = false
	salud = maxf(salud, vida_max * 0.05)
	_sonar("agua_chapoteo_1", 0.9, 0.8)
	_actualizar_estado()
	avisar()


func _paso_fuego(delta: float) -> void:
	if not ardiendo or explotado:
		return
	_t_fuego -= delta
	if _t_fuego <= 0.0:
		explotar()


func explotar() -> void:
	if explotado:
		return
	_reventar(true)
	avisar()


## Lo que se ve y duele. `origina`: solo quien lo decide avisa a los infectados y daña alrededor.
func _reventar(origina: bool) -> void:
	explotado = true
	ardiendo = true
	motor_encendido = false
	salud = 0.0
	energia = 0.0
	for p in partes:
		partes[p] = false
	averia = "motor"
	for n in ["capo", "puerta_1i", "puerta_1d", "baul", "paragolpes_del", "salchicha"]:
		if dibujo.tiene(n):
			_soltar_pedazo(n, Vector3(randf_range(-4, 4), randf_range(4, 8), randf_range(-4, 4)))
			dibujo.quitar(n)
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	dibujo.quemar(azar)
	soltar_trepados()
	if mundo:
		var voy := _viaja_alguien_de_aca()
		if mundo.energia_mundo:
			mundo.energia_mundo.explotar(global_position, origina)
		if voy:
			mundo.herir_en_vehiculo(70.0)
			mundo.bajar_del_coche(true)
	_actualizar_estado()


func _actualizar_humo() -> void:
	var quiere := ""
	if ardiendo:
		quiere = "fuego"
	elif motor_encendido and not explotado:
		if salud < vida_max * 0.25:
			quiere = "negro"
		elif salud < vida_max * 0.55 or le_falta("radiador"):
			quiere = "blanco"
	if quiere == _clase_humo or not is_inside_tree():
		return
	_clase_humo = quiere
	if is_instance_valid(_humo):
		EfectosVehiculo.parar(_humo)
	_humo = null
	if quiere != "":
		_humo = EfectosVehiculo.columna(cuerpo, dibujo.marca("humo_motor", Vector3(0, 0.9, -medio_largo * 0.7)), quiere)
		for h in _humo.find_children("*", "GeometryInstance3D", true, false):
			h.visibility_range_end = LEJOS_FUEGO if explotado else 110.0


func _actualizar_estado() -> void:
	_actualizar_humo()
