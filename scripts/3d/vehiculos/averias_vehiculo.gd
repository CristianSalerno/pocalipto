extends RefCounted
## AVERÍAS DE LOS VEHÍCULOS (VH-08): frenos gastados, pérdida de nafta y empujar entre dos.
## Funciones sueltas que reciben el vehículo, como especial_vehiculo.gd. Las averías viven en `v.extra`
## ("frenos", "fuga", "empujado"): así se guardan y viajan en línea solas. Se arreglan con la tecla R
## y un kit de mecánico (danos_vehiculo.arreglar_chapa). Interruptores (F2): frenos, fuga y empujar.
##
## EMPUJAR: quien empuja llama `v.empujar_con(quién, sentido)` seguido (cada cuadro o cada décima; caduca
## solo a los 0,4 s). El dueño del vehículo cuenta cuántos hay y lo mueve con `v.empujar_entre(...)`.

const EfectosFisica := preload("res://scripts/3d/efectos_fisica.gd")
const PIERDE := 1.0 / 240.0    # parte del tanque por segundo
const CADA_CHARCO := 1.3       # metros entre charco y charco al andar
const ARRANCA_A := 1.35        # m/s para que arranque empujado
const CADUCA := 0.4            # segundos que vale cada empujón


# --- Averías -------------------------------------------------------------------

static func frenos_gastados(v: Node3D) -> bool:
	return Fisica.on("frenos") and v.extra.get("frenos", false) and not v.explotado


static func pierde(v: Node3D) -> bool:
	return Fisica.on("fuga") and v.extra.get("fuga", false) and not v.explotado and v.energia > 0.0


static func hay(v: Node3D) -> bool:
	return frenos_gastados(v) or Fisica.on("fuga") and v.extra.get("fuga", false) and not v.explotado


## Con qué viene de la calle. Azar propio (semilla del vehículo): no mueve el de los golpes.
static func sortear(v: Node3D, estado: String) -> void:
	if v.explotado or v.datos.energia == "" or v.datos.agua or v.datos.vuela:
		return
	var azar := RandomNumberGenerator.new()
	azar.seed = v.semilla + 4099
	var gastados := azar.randf() < (0.18 if estado == "golpeado" else 0.05)
	var fuga := azar.randf() < 0.12
	if gastados and v.masa > 200.0:
		v.extra["frenos"] = true
	if fuga and v.datos.energia == "nafta":
		v.extra["fuga"] = true


## Un golpe fuerte puede dejar una avería (lo decide el dueño del vehículo).
static func por_golpe(v: Node3D, cantidad: float) -> void:
	if v.explotado or v.datos.agua or v.datos.vuela:
		return
	if cantidad >= 14.0 and v.datos.energia == "nafta" and not v.ardiendo and Fisica.on("fuga") \
			and not v.extra.get("fuga", false) and randf() < clampf(cantidad / 60.0, 0.2, 0.6):
		v.extra["fuga"] = true
		_decir(v, "Something's dripping: it's leaking fuel")
	if cantidad >= 20.0 and v.datos.energia != "" and v.masa > 200.0 and Fisica.on("frenos") and randf() < 0.15:
		v.extra["frenos"] = true


static func reparar(v: Node3D) -> void:
	v.extra.erase("frenos")
	v.extra.erase("fuga")
	for m in ["gotea", "aviso_fuga", "aviso_frenos", "charco_puesto"]:
		v.remove_meta(m)


## Para el cartelito de la tecla R.
static func que_arreglar(v: Node3D) -> String:
	if v.salud < v.vida_max * 0.97:
		return "Fix bodywork"
	if v.extra.get("fuga", false) and Fisica.on("fuga"):
		return "Plug the fuel leak"
	return "Fix the brakes" if frenos_gastados(v) else "Fix bodywork"


static func _decir(v: Node3D, texto: String) -> void:
	if v._viaja_alguien_de_aca():
		v.mundo.mostrar_mensaje(texto, 3.0)


static func despierto(v: Node3D) -> bool:
	return not v.empujan.is_empty() or v.mundo != null and v.mundo.jugador.empuja_a == v or pierde(v) and v.has_meta("gotea")


static func paso(v: Node3D, delta: float) -> void:
	if v.mundo == null:
		return
	_paso_empuje(v, delta)
	_paso_frenos(v, delta)
	_paso_fuga(v, delta)


static func _paso_frenos(v: Node3D, delta: float) -> void:
	var mal := frenos_gastados(v)
	v.frenos_flojos = mal
	var rapidez: float = absf(v.velocidad)
	var chilla: bool = mal and v.conducido and v.frenando_ahora and rapidez > 0.8
	if not mal and not v.has_meta("snd_frenos"):
		return
	if chilla and not v.has_meta("snd_frenos"):
		v.set_meta("snd_frenos", EfectosFisica.crear_bucle(v, "freno_gastado", 45.0))
	if chilla and v.conduzco and not v.has_meta("aviso_frenos"):
		v.set_meta("aviso_frenos", true)
		v.mundo.mostrar_mensaje("The brakes are worn: brake early!", 3.0)
	if v.has_meta("snd_frenos"):
		EfectosFisica.ajustar_bucle(v.get_meta("snd_frenos"), clampf(rapidez / 7.0, 0.35, 1.0) if chilla else 0.0,
			0.9 + 0.18 * clampf(rapidez / 12.0, 0.0, 1.0), delta)


# --- Pérdida de nafta ----------------------------------------------------------

## Dónde gotea: debajo del tanque.
static func gotera(v: Node3D) -> Vector3:
	var p: Vector3 = v.dibujo.marca("tanque", Vector3(0, 0.4, v.medio_largo * 0.55))
	return v.global_transform * Vector3(p.x * 0.5, 0.0, p.z)


static func _paso_fuga(v: Node3D, delta: float) -> void:
	if not pierde(v):
		if v.has_meta("snd_gotea"):
			EfectosFisica.ajustar_bucle(v.get_meta("snd_gotea"), 0.0, 1.0, delta)
		return
	if not v.has_meta("gotea"):  # los abandonados ya gotearon lo suyo: siguen cuando alguien los usa
		if not v.conducido and absf(v.velocidad) < 0.5:
			return
		v.set_meta("gotea", true)
		v.set_meta("ultima_gota", Vector3.INF)
	if not v.has_meta("snd_gotea"):
		v.set_meta("snd_gotea", EfectosFisica.crear_bucle(v, "nafta_gotea", 14.0))
	EfectosFisica.ajustar_bucle(v.get_meta("snd_gotea"), 0.7 if absf(v.velocidad) < 2.0 else 0.0, 1.0, delta)
	if v.conduzco and not v.has_meta("aviso_fuga"):
		v.set_meta("aviso_fuga", true)
		v.mundo.mostrar_mensaje("It's leaking fuel. Keep it away from fire", 3.5)
	if v.mio():
		v.energia = maxf(0.0, v.energia - v.energia_max * PIERDE * delta)
	var nafta: Node = v.mundo.modulo("nafta")
	if nafta == null:
		return
	var donde := gotera(v)
	var antes: Vector3 = v.get_meta("ultima_gota", Vector3.INF)
	if antes == Vector3.INF or antes.distance_to(donde) > CADA_CHARCO:
		v.set_meta("ultima_gota", donde)
		nafta.poner(donde, randf_range(0.3, 0.42))
	elif absf(v.velocidad) < 0.5:
		nafta.crecer(donde, delta * 0.03)


# --- Empujar -------------------------------------------------------------------

static func se_empuja(v: Node3D) -> bool:
	return Fisica.on("empujar") and not v.explotado and not v.volcado and not v.ardiendo and not v.datos.agua and not v.datos.vuela \
		and v.datos.energia != "" and v.masa > 200.0 and not v.conduzco


## Tecla G a pie, detrás o delante de un vehículo que no anda ("" = no se ofrece).
static func texto_empujar(v: Node3D, dentro: bool) -> String:
	if dentro or not se_empuja(v):
		return ""
	if v.mundo.jugador.empuja_a == v:
		return "Stop pushing"
	if v.motor_encendido or v.puede_arrancar() or v.extra.get("empujado", false) or lado(v, v.mundo.jugador.global_position) == 0.0:
		return ""
	return "Push"


## 1 = está detrás (empuja hacia delante), -1 = está delante, 0 = no está donde se empuja.
static func lado(v: Node3D, pos: Vector3) -> float:
	var p: Vector3 = v.to_local(pos)
	if absf(p.x) > v.medio_ancho + 0.35 or absf(p.y) > 1.5 or absf(p.z) < v.medio_largo * 0.75 or absf(p.z) > v.medio_largo + 1.6:
		return 0.0
	return signf(p.z)


static func alternar_empuje(v: Node3D) -> void:
	var j: Node3D = v.mundo.jugador
	if j.empuja_a == v:
		j.empuja_a = null
		return
	j.empuja_a = v
	v.despertar()
	var ayuda := false
	for s in v.get_tree().get_nodes_in_group("supervivientes"):
		ayuda = ayuda or s.has_method("ayuda_a_empujar") and s.ayuda_a_empujar()
	if ayuda:
		v.mundo.mostrar_mensaje("Walk into it to push. Your comrade is coming to help", 3.5)
	elif v.masa > 600.0:
		v.mundo.mostrar_mensaje("Walk into it to push. It's heavy: this is a job for two", 3.5)
	else:
		v.mundo.mostrar_mensaje("Walk into it to push", 2.5)


## Punto donde se pone el que ayuda: del mismo lado que el jugador, en la otra punta del paragolpes.
static func puesto_de_ayuda(v: Node3D, lider: Vector3) -> Vector3:
	var p: Vector3 = v.to_local(lider)
	var s := 1.0 if p.z >= 0.0 else -1.0
	var x: float = v.medio_ancho * (-0.55 if p.x > 0.0 else 0.55)
	return v.to_global(Vector3(x, 0.0, s * (v.medio_largo + 0.5)))


static func _paso_empuje(v: Node3D, delta: float) -> void:
	v.empujado = maxf(0.0, v.empujado - delta)
	var j: Node3D = v.mundo.jugador
	if j.empuja_a == v and not v.mio() and v.motor_encendido:  # (en línea) la cuenta la lleva otro: aquí solo me entero
		j.empuja_a = null
		v.mundo.mostrar_mensaje("It caught! Get in before it stalls", 3.5)
	if j.empuja_a == v:
		var s := lado(v, j.global_position)
		if s == 0.0 or not se_empuja(v) or v.mundo.coche_actual != null or not j.puede_moverse or j.muerto:
			j.empuja_a = null
		else:
			var hacia: Vector3 = -v.global_basis.z * s
			if j.quiere_ir.dot(hacia) > 0.4:
				v.empujar_con(Red.mi_id(), s)
	if v.mio() and not v.empujan.is_empty():
		var suma := 0.0
		for q in v.empujan.keys():
			v.empujan[q][0] -= delta
			if v.empujan[q][0] <= 0.0:
				v.empujan.erase(q)
			else:
				suma += v.empujan[q][1]
		if suma != 0.0 and se_empuja(v):
			v.empujar_entre(roundi(absf(suma)), signf(suma), delta)
	if v.empujado <= 0.0:
		v.t_empuje = 0.0
	if v.empujado > 0.0 and absf(v.velocidad) > 0.15 and not v.has_meta("snd_empuje"):
		v.set_meta("snd_empuje", EfectosFisica.crear_bucle(v, "empujar_auto", 25.0))
	if v.has_meta("snd_empuje"):
		EfectosFisica.ajustar_bucle(v.get_meta("snd_empuje"), clampf(absf(v.velocidad) / 1.5, 0.0, 1.0) if v.empujado > 0.0 else 0.0, 1.0, delta)


## Hasta qué velocidad lo llevan entre `quienes` (m/s).
static func tope_empuje(masa: float, quienes: int) -> float:
	if quienes <= 1:
		return clampf(remap(masa, 300.0, 800.0, 1.6, 0.2), 0.2, 1.6)
	var toca := masa / quienes
	return 0.1 if toca > 1800.0 else clampf(remap(toca, 500.0, 1500.0, 1.9, 1.5), 1.5, 1.9)


## Un paso de empuje. Con bastante velocidad y hacia delante, el motor arranca aunque no haya batería.
static func empujar_entre(v: Node3D, quienes: int, sentido: float, delta: float) -> void:
	v.empujado = 0.25
	var adelante: Vector3 = -v.global_basis.z
	var va: float = v.vel.dot(adelante)
	var tope := tope_empuje(v.masa, quienes)
	if va * sentido < tope:
		var nueva := move_toward(va, tope * sentido, 1.9 * delta)
		v.vel += adelante * (nueva - va)
	if sentido < 0.0 or v.datos.energia == "electrica" or v.motor_encendido or va < ARRANCA_A:
		v.t_empuje = 0.0
		return
	v.t_empuje += delta
	if v.t_empuje < 0.7:
		return
	v.t_empuje = 0.0
	var antes: bool = v.extra.get("empujado", false)
	v.extra["empujado"] = true
	var falla: String = v.porque_no_arranca()
	if falla != "":
		if not antes:
			v.extra.erase("empujado")
		if v.mundo.jugador.empuja_a == v:
			v.mundo.mostrar_mensaje(falla, 3.0)
			v.mundo.jugador.empuja_a = null
		return
	v.motor_encendido = true
	v.tomado = true
	v._sonar("arranque_falla", 0.6)
	v._crear_sonidos()
	v._actualizar_estado()
	v.avisar()
	if v.mundo.jugador.empuja_a == v:
		v.mundo.jugador.empuja_a = null
		v.mundo.mostrar_mensaje("It caught! Get in before it stalls", 3.5)
