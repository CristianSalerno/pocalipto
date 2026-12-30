extends Node3D
## EMPAPADO: estar mojado pesa, enfría y le hace cosas al equipo (interruptor "mojado_pesa").
## Cuánto te mojas y cuánto tardas en secarte lo sigue llevando scripts/3d/jugador_agua.gd (supervivencia.mojado, 0..1);
## el celular mojado, scripts/celular/celular.gd (humedad); el frío, scripts/modulos/frio.gd. Aquí está lo que faltaba:
##   - PESO: cada prenda tiene su propia agua (datos/mojado.gd). Suma en la mochila, y con los kilos corres menos y te
##     cansas más. Si te la sacas mojada sigue mojada: pesa en la mochila y se seca sola (rápido junto al fuego).
##   - FRÍO: factor_frio() dice cuánto enfría de verdad (ropa seca encima = la mitad; viento = un tercio más).
##   - EQUIPO: la pólvora húmeda hace "clic" de vez en cuando; el calzado empapado chapotea.
##   - Los chips del HUD ("mojado" y "equipo_mojado") y los números de la ficha del inventario.
## La cuenta se hace dos veces por segundo.

const Datos = preload("res://datos/mojado.gd")
const Objetos = preload("res://datos/objetos.gd")

const CADA := 0.5
## Por kilo de agua (con tope): lo que se pierde al andar, al correr y al recuperar el aliento, y lo que cansa de más.
const POR_KILO := {"vel": [0.012, 0.08], "correr": [0.02, 0.14], "recupera": [0.045, 0.3], "cansancio": [0.04, 0.3]}
const FALLA_TIRO := 0.12  # con la pólvora recién mojada
const POLVORA_SECA := 150.0  # minutos del juego en secarse al aire
const SUELTA_SECA := 300.0  # una prenda mojada dentro de la mochila
const PIEL_SECA := 0.45  # lo que enfría estar mojado con la ropa ya seca

var mundo: Node3D
var kilos := 0.0  # agua que llevas encima, todo junto
var polvora := 0.0  # 1 = la munición se acaba de mojar
var secando := false
var _agua := {}  # tipo de prenda -> 0..1 empapada
var _llevo := {}  # lugar -> tipo, en la última cuenta
var _con := false
var _sin_mirar := true  # la primera cuenta: partidas guardadas de antes, ya mojado
var _antes := 0.0
var _minutos := -1.0
var _espera := 0.0
var _avisados := 0.0  # kilos la última vez que se avisó a la mochila
var _fallo := false
var _escalon := 0.0


func empezar(_nueva: bool) -> void:
	_registrar_estados()
	Fisica.cambiada.connect(func(clave, valor): if clave == "mojado_pesa": _poner(valor))
	_poner(Fisica.on("mojado_pesa"))


func guardar() -> Dictionary:
	return {"agua": _agua.duplicate(), "polvora": polvora}


func cargar(d: Dictionary) -> void:
	polvora = clampf(float(d.get("polvora", 0.0)), 0.0, 1.0)
	_agua = {}
	for tipo in d.get("agua", {}):
		if Datos.CHUPA.has(tipo):
			_agua[tipo] = clampf(float(d["agua"][tipo]), 0.0, 1.0)
	_sin_mirar = not d.has("agua")
	_antes = mundo.supervivencia.mojado
	_llevo = puesto()


func _poner(si: bool) -> void:
	_con = si
	if mundo.jugador.agua_comp:
		mundo.jugador.agua_comp.empapado = self if si else null
	if si:
		_sin_mirar = _agua.is_empty()
		_antes = mundo.supervivencia.mojado
		return
	mundo.jugador.efectos.erase("mojado")
	mundo.supervivencia.recupera_mojado = -1.0
	mundo.mochila.agua = 0.0
	mundo.mochila.cambiada.emit()
	kilos = 0.0
	polvora = 0.0
	_agua.clear()


func _process(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0 or not _con or mundo.supervivencia == null:
		return
	_espera = CADA
	_contar()


# ---------------------------------------------------------------- la cuenta

## Lo que llevas puesto: lugar -> tipo de prenda (también la ropa del creador, si no es un objeto).
func puesto() -> Dictionary:
	var frio: Node = mundo.modulo("frio")
	var r := {}
	if frio == null or frio.ropero == null:
		return r
	for lugar in Datos.ALTURA:
		var tipo: String = frio.ropero.puesto(lugar)
		if tipo == "":
			tipo = frio.ropero.PROPIA.get("%s_%s" % [lugar, Ajustes.personaje.get(lugar, "")], "")
			if lugar == "torso" and tipo == "camiseta" or lugar == "piernas" and tipo == "short":
				tipo = ""  # la ropa interior no cuenta
		if tipo != "":
			r[lugar] = tipo
	return r


func _contar() -> void:
	var s: Node = mundo.supervivencia
	var comp: Node = mundo.jugador.agua_comp
	var ahora: float = (mundo.reloj.dia - 1) * 1440.0 + mundo.reloj.minutos
	var pasaron := clampf(ahora - _minutos, 0.0, 720.0) if _minutos >= 0.0 else 0.0
	_minutos = ahora
	var llevo := puesto()
	var hondo: float = comp.hondo if comp else 0.0
	var fuego := _fuego()
	var seca := pasaron * (6.0 if fuego > 0.3 else (2.5 if mundo.a_cubierto() else 1.0))
	# Una prenda mojada recién puesta te moja a ti
	for lugar in llevo:
		var tipo: String = llevo[lugar]
		if _llevo.get(lugar, "") != tipo and not _sin_mirar:
			s.mojado = maxf(s.mojado, 0.6 * float(_agua.get(tipo, 0.0)) * float(Datos.ENFRIA.get(lugar, 0.0)))
			_antes = maxf(_antes, s.mojado)
	var mojado: float = s.mojado
	for lugar in llevo:
		var tipo: String = llevo[lugar]
		var tiene := float(_agua.get(tipo, 0.0))
		var parte: float = Datos.parte(lugar, s.altura_mojado)
		if hondo > 0.0 or _sin_mirar:
			tiene = maxf(tiene, mojado * parte)
		elif mojado > _antes:  # lluvia: poco a poco
			tiene = minf(1.0, tiene + (mojado - _antes) * parte)
		elif _antes > 0.001:
			tiene *= mojado / _antes
		_agua[tipo] = tiene
	# Lo que no llevas puesto se seca solo, despacio; lo que ya no tienes, se olvida
	var puestas := llevo.values()
	for tipo in _agua.keys():
		if tipo in puestas:
			if _agua[tipo] < 0.005 or (mojado <= 0.001 and hondo <= 0.0):
				_agua.erase(tipo)
			continue
		_agua[tipo] -= seca / SUELTA_SECA
		if _agua[tipo] <= 0.0 or mundo.mochila.cantidad(Objetos.OBJETOS[tipo]["nombre"]) <= 0:
			_agua.erase(tipo)
	if hondo <= 0.0:
		polvora = maxf(0.0, polvora - seca / POLVORA_SECA)
		if fuego > 0.3 and mundo.movil and mundo.movil.get("humedad") != null:  # el celular también se seca al fuego
			mundo.movil.humedad = maxf(0.0, mundo.movil.humedad - CADA / 45.0)
	secando = hondo <= 0.0 and (mojado < _antes - 0.00001 or (mojado <= 0.001 and seca > 0.0))
	_antes = mojado
	_llevo = llevo
	_sin_mirar = false
	kilos = 0.0
	for tipo in _agua:
		kilos += agua_de(tipo)
	_aplicar()


func _aplicar() -> void:
	mundo.mochila.agua = kilos
	if absf(kilos - _avisados) >= 0.5 or (kilos == 0.0 and _avisados > 0.0):
		_avisados = kilos
		mundo.mochila.cambiada.emit()
	mundo.supervivencia.recupera_mojado = 1.0 - _pierde("recupera")
	if kilos <= 0.0:
		mundo.jugador.efectos.erase("mojado")
	else:
		mundo.jugador.efectos["mojado"] = {"vel": 1.0 - _pierde("vel"), "correr": 1.0 - _pierde("correr"), "cansancio": 1.0 + _pierde("cansancio")}


func _pierde(cosa: String) -> float:
	return minf(kilos * POR_KILO[cosa][0], POR_KILO[cosa][1])


func _fuego() -> float:
	return mundo.modulo("frio").fuego if Fisica.on("frio") and mundo.modulo("frio") else 0.0


# ---------------------------------------------------------------- lo que preguntan los demás

## Kilos de agua que tiene ahora esa prenda.
func agua_de(tipo: String) -> float:
	return Datos.chupa(tipo) * float(_agua.get(tipo, 0.0)) if _con else 0.0


## Cómo de mojada está la ropa que da frío, comparada con el cuerpo (0 = te cambiaste, 1 = todo empapado).
func ropa_mojada() -> float:
	var mojado: float = mundo.supervivencia.mojado
	if mojado < 0.01:
		return 0.0
	var x := 0.0
	for lugar in Datos.ENFRIA:
		x += Datos.ENFRIA[lugar] * minf(1.0, float(_agua.get(_llevo.get(lugar, ""), 0.0)) / mojado)
	return x


## Multiplica los 12 grados que quita estar empapado (los cuenta frio.gd).
func factor_frio() -> float:
	var viento := 0.0 if mundo.a_cubierto() else clampf(float(mundo.clima.valor("viento")), 0.0, 1.0)
	return lerpf(PIEL_SECA, 1.0, ropa_mojada()) * (1.0 + 0.35 * viento)


## Multiplica lo rápido que te secas: al lado del fuego, y sin la ropa mojada encima.
func factor_secado() -> float:
	return (1.0 + 0.8 * (1.0 - ropa_mojada())) * (1.0 + 4.0 * _fuego())


## Parte de la lluvia que te llega.
func deja_pasar_lluvia() -> float:
	var x := 1.0
	for lugar in _llevo:
		x *= 1.0 - float(Datos.PARA_LLUVIA.get(_llevo[lugar], 0.0))
	return x


func ruido_pies() -> float:
	var tipo: String = _llevo.get("pies", "")
	if tipo == "":
		return Datos.DESCALZO * mundo.supervivencia.mojado
	return float(Datos.CHAPOTEA.get(tipo, 0.2)) * float(_agua.get(tipo, 0.0))


## El agua llegó a la mochila (jugador_agua.gd).
func al_hundir_mochila() -> void:
	polvora = 1.0


## ¿Este tiro hace "clic"? Nunca dos seguidos, y la bala no se pierde.
func falla_tiro() -> bool:
	_fallo = _con and not _fallo and polvora > 0.0 and randf() < FALLA_TIRO * polvora
	return _fallo


func hay_municion() -> bool:
	for tipo in mundo.mochila.MUNICION:
		if mundo.mochila.cantidad(Objetos.OBJETOS[tipo]["nombre"]) > 0:
			return true
	return mundo.lleva_pistola


# ---------------------------------------------------------------- HUD e inventario

func texto_efecto() -> String:
	var partes := []
	var frio: Node = mundo.modulo("frio")
	if frio and frio.frio_mojado >= 1.0 and frio.calor >= 70.0:  # con frío de verdad, lo dice el chip del frío
		partes.append("%d° colder" % roundi(frio.frio_mojado))
	if kilos >= 0.25:
		partes.append("run -%d%%" % roundi(_pierde("correr") * 100.0))
		partes.append("tires +%d%%" % roundi(_pierde("cansancio") * 100.0))
	elif partes.is_empty():
		partes.append("noisier steps")
	return " · ".join(partes)


func texto_equipo() -> String:
	var partes := []
	if _humedad() > 0.35:
		partes.append("phone light cuts out")
	if polvora > 0.05 and hay_municion():
		partes.append("%d%% of shots click" % maxi(1, roundi(FALLA_TIRO * polvora * 100.0)))
	return " · ".join(partes)


func _humedad() -> float:
	var h = mundo.movil.get("humedad") if mundo.movil else null
	return float(h) if h != null else 0.0


func _nombre() -> String:
	var mojado: float = mundo.supervivencia.mojado
	var n := "Drying" if secando else ("Soaked" if mojado > 0.6 else ("Wet" if mojado > 0.03 else "Wet load"))
	return n + (" · +%.1f kg water" % kilos if kilos >= 0.1 else "")


## El cartelito vuelve a salir si te mojas bastante más o si empiezas (o dejas) de secarte, no con cada gota.
func _aviso() -> String:
	if kilos > _escalon + 1.0 or kilos < 0.2:
		_escalon = kilos
	return "%.1f %s" % [_escalon, secando]


func _registrar_estados() -> void:
	var estados = mundo.hud.get("estados")
	if estados == null:
		return
	var de_antes: Dictionary = estados._por_id["mojado"].duplicate()
	var nuevo := de_antes.duplicate()
	nuevo["nombre_dinamico"] = func(): return _nombre() if _con else de_antes["nombre_dinamico"].call()
	nuevo["efecto"] = func(): return texto_efecto() if _con else de_antes["efecto"]
	nuevo["aviso"] = func(): return _aviso() if _con else ""
	nuevo["icono"] = func(): return "secando" if _con and secando else "gota"
	nuevo["intensidad"] = func(): return maxf(de_antes["intensidad"].call(), clampf(kilos / 6.0, 0.0, 1.0) if kilos > 0.25 else 0.0)
	estados.registrar(nuevo)
	estados.registrar({"id": "equipo_mojado", "nombre": "Wet gear", "efecto": texto_equipo, "color": de_antes["color"], "icono": "svg:linterna",
		"aviso": func(): return "%s %s" % [_humedad() > 0.35, polvora > 0.05], "gravedad": 1,
		"intensidad": func(): return maxf(_humedad(), polvora) if _con and texto_equipo() != "" else 0.0})


## Renglones para la lista de males del inventario: [[nombre, qué hace], ...]
func males() -> Array:
	var l := []
	if not _con:
		return l
	if kilos >= 0.25:
		l.append([_nombre(), texto_efecto()])
	if texto_equipo() != "":
		l.append(["Wet gear", texto_equipo()])
	return l
