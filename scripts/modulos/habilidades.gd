extends Node3D
## HABILIDADES (HA-01, interruptor "habilidades" en F2). El plan está en PLAN_HABILIDADES.md y los números en
## datos/habilidades.gd. Este módulo mira lo que hacés (correr, tirar, pegar, cargar, esconderte, que te peguen,
## comer) y da la experiencia; lleva los efectos de un rato (vodka, cigarrillo, café...) y arma la frase de cómo estás.

const Habilidades = preload("res://datos/habilidades.gd")

const CADA := 0.25
const DURA_CAFE := 90.0
const DURA_LLENO := 60.0
const OYEN_A := 14.0  # metros: agacharse solo enseña si hay alguien de quien esconderse
const PESA := 0.6  # parte del peso máximo desde la que se aprende a cargar

var mundo: Node3D
var cafe := 0.0  # segundos que quedan (se guarda)
var lleno := 0.0  # la modorra de comer sin hambre (se guarda)
var _espera := 0.0
var _antes := Vector3.INF
var _nado: Node
var _cerca := false
var _espera_cerca := 0.0


func empezar(_nueva: bool) -> void:
	Habilidades.limpiar()
	Habilidades.recalcular()
	mundo.jugador.golpe_acertado.connect(func(): ganar("boxeo", 1.0))
	mundo.disparos.disparado.connect(func(): ganar("punteria", 1.0))
	mundo.disparos.acertado.connect(func(zona: String, murio: bool):
		ganar("punteria", 3.0 + (3.0 if zona == "cabeza" else 0.0) + (2.0 if murio else 0.0)))


func _exit_tree() -> void:
	Habilidades.limpiar()  # los números son de todos los guiones: que no pasen a la próxima partida


func guardar() -> Dictionary:
	return {"niveles": Habilidades.niveles.duplicate(), "puntos": Habilidades.puntos.duplicate(), "panza": Habilidades.panza,
		"cafe": cafe, "lleno": lleno}


func cargar(d: Dictionary) -> void:
	for h in Habilidades.LISTA:
		Habilidades.niveles[h] = clampi(int(d.get("niveles", {}).get(h, 0)), 0, Habilidades.TOPE)
		Habilidades.puntos[h] = maxf(0.0, float(d.get("puntos", {}).get(h, 0.0)))
	Habilidades.panza = clampf(float(d.get("panza", 0.0)), 0.0, 1.0)
	cafe = float(d.get("cafe", 0.0))
	lleno = float(d.get("lleno", 0.0))
	Habilidades.recalcular()


## Suma experiencia y avisa si subió de nivel.
func ganar(cual: String, cuanto: float) -> void:
	if not Fisica.on("habilidades") or mundo.supervivencia.esta_muerto:
		return
	if Habilidades.sumar(cual, cuanto) > 0:
		var h: Dictionary = Habilidades.LISTA[cual]
		mundo.mostrar_mensaje("%s %d. %s" % [h["nombre"], Habilidades.nivel(cual), h["sube"]], 4.5, "bien")


func al_herir(dano: float) -> void:
	ganar("cuero", dano)


func al_consumir(tipo: String, datos: Dictionary) -> void:
	if not Fisica.on("habilidades"):
		return
	if tipo == "cafe":
		cafe = DURA_CAFE
	var comido: float = datos.get("consumir", {}).get("hambre", 0.0)
	if comido <= 0.0:
		return
	var de_mas := clampf(mundo.supervivencia.hambre - Habilidades.LLENO, 0.0, comido)
	var antes: String = Habilidades.talle()
	_engordar(comido * Habilidades.PANZA_POR_HAMBRE + de_mas * Habilidades.PANZA_SIN_HAMBRE)
	if de_mas > 12.0:
		lleno = DURA_LLENO
	if Habilidades.talle() != antes:
		mundo.mostrar_mensaje("New size: %s. The belt has filed a complaint." % Habilidades.talle().to_lower(), 4.0)
	Habilidades.recalcular()


func _engordar(cuanto: float) -> void:
	Habilidades.panza = clampf(Habilidades.panza + cuanto, 0.0, 1.0)


func _process(delta: float) -> void:
	if mundo.jugador == null or not mundo.jugador.is_inside_tree():
		return
	_espera += delta
	if _espera < CADA:
		return
	var paso := _espera
	_espera = 0.0
	if not Fisica.on("habilidades"):
		return
	cafe = maxf(0.0, cafe - paso)
	lleno = maxf(0.0, lleno - paso)
	_moverse(paso)
	if mundo.supervivencia.hambre < 25.0:
		_engordar(-Habilidades.PANZA_CON_HAMBRE * paso * mundo.reloj.minutos_por_segundo / 60.0)
	_del_momento()


## Correr, nadar, trepar, cargar y esconderse: cuenta lo que se avanza de verdad, no apretar la tecla contra una pared.
func _moverse(paso: float) -> void:
	var j: Node3D = mundo.jugador
	var rapidez := j.global_position.distance_to(_antes) / paso if _antes != Vector3.INF else 0.0
	_antes = j.global_position
	if j.vehiculo != null or rapidez > 25.0:
		return
	if _nado == null:
		for h in j.get_children():
			if "nadando" in h:
				_nado = h
	var nada: bool = _nado != null and _nado.nadando
	if rapidez > 0.4 and (nada or j.trepando != null or j.modo == "correr" and rapidez > 2.0):
		ganar("aguante", paso)
		_engordar(-Habilidades.PANZA_CORRIENDO * paso)
	if nada or rapidez < 0.4:
		return
	var m: Node = mundo.mochila
	if not m.infinito and m.peso_total() > m.peso_maximo() * PESA:
		ganar("carga", paso)
	if j.modo == "agachado":
		_espera_cerca -= paso
		if _espera_cerca <= 0.0:
			_espera_cerca = 0.5
			_cerca = false
			for e in get_tree().get_nodes_in_group("enemigos"):
				if e is Node3D and not e.get("muriendo") and e.global_position.distance_squared_to(j.global_position) < OYEN_A * OYEN_A:
					_cerca = true
					break
		if _cerca:
			ganar("sigilo", paso)


## Lo que cambia por un rato. El pulso, el miedo y el rumbo del vodka y del tabaco los lleva scripts/modulos/vicios.gd.
func _del_momento() -> void:
	var ebrio: float = snappedf(clampf(_vicios("ebrio"), 0.0, 1.0), 0.05)
	var m := {}
	if ebrio > 0.0:
		m["golpe"] = 1.0 + 0.25 * ebrio
		m["dano"] = 1.0 - 0.2 * ebrio
	if cafe > 0.0:
		m["recuperacion"] = 1.35
	if lleno > 0.0:
		m["correr"] = 0.92
	Habilidades.momento = m
	Habilidades.recalcular()


func _vicios(que: String) -> float:
	var v: Node = mundo.modulo("vicios")
	return float(v.get(que)) if v and Fisica.on("vicios") else 0.0


# ---------------------------------------------------------------- para la pantalla del personaje

## Lo que te cambia por un rato: lista de [nombre, qué hace, segundos que quedan, es bueno].
func momentaneos() -> Array:
	var l := []
	var ebrio := _vicios("ebrio")
	if ebrio > 0.08:
		l.append(["Vodka", "hit +%d%% · pain -%d%% · bad aim" % [roundi(25 * minf(ebrio, 1.0)), roundi(20 * minf(ebrio, 1.0))],
			ebrio / mundo.modulo("vicios").SE_PASA, true])
	if _vicios("cigarro") > 0.0:
		l.append(["Cigarette", "steady hands, less fear · easier to see", _vicios("cigarro"), true])
	if cafe > 0.0:
		l.append(["Coffee", "energy comes back 35% faster", cafe, true])
	if _vicios("desayunado") > 0.0:
		l.append(["Breakfast", "run +5% · less fear", _vicios("desayunado"), true])
	var cuerpo: Node = _cuerpo()
	if cuerpo:
		for f in [["adrenalina", "Adrenaline", "you run faster", true], ["analgesia", "Painkillers", "nothing hurts, for now", true], ["bajon", "Crash", "everything is slower", false]]:
			if cuerpo.tiene(f[0]):
				l.append([f[1], f[2], cuerpo.males[f[0]], f[3]])
	if lleno > 0.0:
		l.append(["Stuffed", "run -8%", lleno, false])
	return l


func _cuerpo() -> Node:
	var t: Node = mundo.modulo("tiendas")
	return t.get("cuerpo") if t and Fisica.on("tiendas") else null


## Cómo estás, en una línea: lo más grave primero y no más de cuatro cosas.
func frase() -> String:
	var s: Node = mundo.supervivencia
	var c := _cuerpo()
	var l := []
	if s.salud < 25.0:
		l.append("barely alive")
	if c and c.tiene("sangrado"):
		l.append("bleeding")
	if c and c.tiene("infeccion"):
		l.append("infected wound")
	if s.salud >= 25.0 and s.salud < 60.0:
		l.append("wounded")
	if s.radiacion > 40.0:
		l.append("glowing")
	var frio: Node = mundo.modulo("frio")
	if frio and frio.nivel() > 0:
		l.append(["", "cold", "freezing", "frozen"][frio.nivel()])
	if s.sed < 25.0:
		l.append("thirsty")
	if s.hambre < 25.0:
		l.append("starving")
	if c and c.tiene("esguince"):
		l.append("limping")
	if c and c.tiene("panza"):
		l.append("sick stomach")
	if s.mojado > 0.1:
		l.append("soaked" if s.mojado > 0.6 else "wet")
	var m: Node = mundo.mochila
	if not m.infinito and m.peso_total() > m.peso_maximo() * PESA:
		l.append("overloaded" if m.peso_total() > m.peso_maximo() * 0.9 else "heavy pack")
	if s.energia < s.tope("energia") * 0.3:
		l.append("out of breath")
	if _vicios("ebrio") > 0.08:
		l.append("very drunk" if _vicios("ebrio") > 0.7 else "tipsy")
	if lleno > 0.0:
		l.append("stuffed")
	elif Habilidades.panza >= 0.6:
		l.append("fat")
	if l.is_empty():
		return "Healthy, dry and fit for work. Suspicious."
	var texto := ", ".join(l.slice(0, 4))
	return texto.left(1).to_upper() + texto.substr(1) + "."
