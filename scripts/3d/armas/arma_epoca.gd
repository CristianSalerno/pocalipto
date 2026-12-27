## Las armas de época (MS-07): cargan balas sueltas de la mochila en vez de cargadores enteros, se ensucian,
## se traban, y las hay de tambor, de caños que se abren y de cerrojo. Los números, en datos/armas.gd.
class_name ArmaEpoca
extends ArmaEnMano

var suciedad := 0.0     # 0 limpia, 1 hecha un asco
var trabada := false
var gastadas := 0       # vainas vacías que siguen dentro (revólver y escopeta): caen al abrirla
var ciclo := 0.0        # 1 → 0: el cerrojo del fusil, ida y vuelta después de cada tiro
var girado := 0.0       # cuánto ha girado el tambor (en balas)
var destrabando := false
var _tiros := 0
var _suena_ciclo := 0   # 0 nada, 1 falta abrir, 2 falta cerrar


func _init(cual := "comisaria") -> void:
	super(cual)


func avanzar(delta: float) -> void:
	super(delta)
	girado = move_toward(girado, float(_tiros), delta * 9.0)
	if ciclo > 0.0:
		ciclo = maxf(0.0, ciclo - delta / float(d["espera"]))


## Los sonidos del cerrojo tras el tiro: devuelve "abre", "sacar", "corredera", "cierra" o "" (uno por fotograma).
func toca_ciclo() -> String:
	if _suena_ciclo == 0:
		return ""
	var pasos := ArmasAnimacion.eventos(clave, "ciclo") if viva() else [[0.28, "sacar"], [0.68, "corredera"]]
	if _suena_ciclo > pasos.size():
		_suena_ciclo = 0
		return ""
	var paso: Array = pasos[_suena_ciclo - 1]
	if 1.0 - ciclo <= float(paso[0]):
		return ""
	_suena_ciclo += 1
	return paso[1]


func gastar(una_mano: bool) -> void:
	super(una_mano)
	_tiros += 1
	if d["casquillo_al"] == "abrir":
		gastadas += 1
	if d["casquillo_al"] == "cerrojo":
		ciclo = 1.0
		_suena_ciclo = 1
	suciedad = minf(1.0, suciedad + float(d["ensucia"]))
	if balas > 0 and suciedad > 0.15 and randf() < float(d["atasco"]) * suciedad:
		trabada = true


func empezar_destrabe() -> void:
	destrabando = true
	recarga_total = 0.95
	recargando = recarga_total
	_pasos_recarga = [[0.35, "destraba"]]
	secuencia = ""
	if viva():
		var s := "destraba" if not ArmasAnimacion.secuencia(clave, "destraba").is_empty() else ""
		if s != "":
			secuencia = s
			_pasos_recarga = ArmasAnimacion.eventos(clave, s)


func animacion() -> Array:
	if recargando <= 0.0 and ciclo > 0.0 and viva():
		return ["ciclo", 1.0 - ciclo]
	return super()


## Se pone a recargar con el cerrojo todavía sin mover: la vaina que quedó dentro sale al abrirlo para cargar.
func _cortar_ciclo() -> void:
	if _suena_ciclo == 1 or (_suena_ciclo == 2 and viva()):   # (antes del paso "sacar")
		gastadas = 1
	_suena_ciclo = 0
	ciclo = 0.0


## `sueltas` = balas de esta clase en la mochila.
func empezar_con(sueltas: int, una_mano := false) -> void:
	destrabando = false
	var faltan := mini(int(d["cargador"]) - balas, sueltas)
	entran = faltan
	secuencia = ""
	_cortar_ciclo()
	if viva():
		if d["recarga_por"] == "suelta":
			secuencia = "dos" if faltan >= 2 else "una"
			recarga_total = float(d["recarga"]) + float(d["cada_bala"]) * faltan
		else:
			secuencia = "peine" if d["recarga_por"] == "peine" else ("vacia" if balas == 0 else "tactica")
			recarga_total = float(d["recarga_vacia"] if balas == 0 else d["recarga"])
		secuencia = ArmasEstilo.elegir(clave, secuencia, una_mano)
		recarga_total *= ArmasEstilo.dura(clave, secuencia) if ":" in secuencia else 1.0
		_pasos_recarga = ArmasAnimacion.eventos(clave, secuencia)
		recargando = recarga_total
		return
	if d["recarga_por"] == "suelta":
		var abre: float = float(d["recarga"]) * 0.5
		var cada: float = d["cada_bala"]
		recarga_total = abre * 2.0 + cada * faltan
		_pasos_recarga = [[abre * 0.5 / recarga_total, "sacar"]]
		for i in faltan:
			_pasos_recarga.append([(abre + cada * (i + 0.6)) / recarga_total, "bala"])
		_pasos_recarga.append([(abre * 1.5 + cada * faltan) / recarga_total, "corredera"])
	else:
		recarga_total = float(d["recarga_vacia"] if balas == 0 else d["recarga"])
		_pasos_recarga = [[0.14, "sacar"], [0.6, "meter"]]
		if balas == 0 or d["recarga_por"] == "peine":
			_pasos_recarga.append([0.85, "corredera"])
	recargando = recarga_total


## Lo que hace cada paso. Devuelve cuántas balas hay que quitar de la mochila.
func al_paso(paso: String, sueltas: int) -> int:
	match paso:
		"destraba":
			trabada = false
			balas = maxi(0, balas - 1)  # la que se había atravesado se pierde
			suciedad *= 0.35
		"bala":
			if sueltas > 0:
				balas += 1
				return 1
		"meter":
			var n := mini(int(d["cargador"]) - balas, sueltas)
			balas += n
			return n
		"lista":
			destrabando = false
	return 0


## ¿Se está metiendo bala a bala? (se puede cortar apretando el gatillo)
func se_puede_cortar() -> bool:
	return recargando > 0.0 and not destrabando and d["recarga_por"] == "suelta" and balas > 0 \
			and 1.0 - recargando / recarga_total > 0.2


func cancelar_recarga() -> void:
	super()
	destrabando = false


func repuesto(sueltas: int) -> int:
	return sueltas


func cambiar_cargador(_sueltas: int) -> bool:
	return false


func a_datos() -> Dictionary:
	return {"balas": balas, "sucia": suciedad, "trabada": trabada, "gastadas": gastadas}


## La primera vez que te haces con una viene a medio cargar.
func de_datos(g: Dictionary) -> void:
	balas = clampi(int(g.get("balas", ceili(float(d["cargador"]) * 0.4))), 0, int(d["cargador"]))
	suciedad = clampf(float(g.get("sucia", 0.3)), 0.0, 1.0)
	trabada = bool(g.get("trabada", false))
	gastadas = clampi(int(g.get("gastadas", 0)), 0, int(d["cargador"]))
