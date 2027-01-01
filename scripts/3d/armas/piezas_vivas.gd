## Un modelo de arma con sus PIEZAS EN MOVIMIENTO (interruptor "armas_vivas"): corredera, cerrojo, martillo,
## gatillo, cargador, caños, cartuchos y peine. Lo usan la primera persona (manejo_arma.gd), el muñeco
## (arsenal.gd) y los otros jugadores (jugador_remoto.gd). Los movimientos, en datos/armas_animacion.gd.
## Si al modelo le falta una pieza, en su lugar va un nodo vacío: la mano la sigue igual y nada se rompe.
class_name PiezasVivas
extends RefCounted

const ModeloArma := preload("res://scripts/3d/armas/modelo_arma.gd")
const SUELTA := 0.16      # segundos en volver a su sitio si se corta la recarga
## Dónde estaría la pieza que el modelo no trae (espacio del arma) y de cuál cuelga
const FALTAN := {
	"pistola": {"cargador": Vector3(0, -0.03, 0.015), "corredera": Vector3(0, 0.054, -0.05)},
	"asalto": {"cargador": Vector3(0, 0.044, -0.105), "cerrojo": Vector3(0, 0.092, -0.09)},
	"doscanos": {"canos": Vector3(0, 0.04, -0.128), "cartucho_1": Vector3(-0.0125, 0.066, -0.13), "cartucho_2": Vector3(0.0125, 0.066, -0.13)},
	"cerrojo": {"cerrojo": Vector3(0, 0.048, -0.125), "peine": Vector3(0, 0.11, -0.10)},
}
const CARTUCHOS := ["cartucho_1", "cartucho_2"]

var clave := ""
var datos: Dictionary
var nodo: Node3D
var boca: Node3D
var pieza := {}           # nombre -> Node3D
var reposo := {}          # nombre -> Transform3D en su padre
var en_arma := {}         # nombre -> Transform3D en reposo, en el espacio del arma
var secuencia := ""       # la que se está viendo
var k := 0.0
var mezcla := 1.0         # 0 → 1 al cambiar de secuencia
var cambio := false       # justo ahora cambió (las manos también parten de donde estaban)
var vuelo := Transform3D.IDENTITY   # el arma respecto a la mano: solo se aparta en las recargas con estilo
var alto := 1.0           # cuánto se exagera el arco (el muñeco se ve de lejos)
var _vuelo_antes := Transform3D.IDENTITY
var _balas := []          # balas que asoman del cargador
var _del_peine := []
var _ahora := {}          # nombre -> [mover, giro (Quaternion)]
var _antes := {}
var _amartillado := false
var _tiros := 0
var _entran := 5


func _init(cual: String, capa: int, sombra: bool) -> void:
	clave = cual
	datos = ArmasAnimacion.ARMAS[cual]
	nodo = ModeloArma.crear(cual, capa, sombra)
	boca = nodo.find_child("boca", true, false)
	var faltan: Dictionary = FALTAN[cual]
	for n in ["corredera", "cerrojo", "martillo", "gatillo", "cargador", "canos", "cartucho_1", "cartucho_2", "peine"]:
		var p := nodo.find_child(n, true, false) as Node3D
		if p == null and faltan.has(n):
			p = Node3D.new()
			p.name = n
			nodo.add_child(p)
			p.position = faltan[n]
		if p:
			pieza[n] = p
	# los cartuchos viajan dentro de los caños al abrirla
	if pieza.has("canos"):
		for n in CARTUCHOS:
			var c: Node3D = pieza[n]
			if not (pieza["canos"] as Node3D).is_ancestor_of(c):
				var t := _hasta(c)
				c.get_parent().remove_child(c)
				(pieza["canos"] as Node3D).add_child(c)
				c.transform = _hasta(pieza["canos"]).affine_inverse() * t
	for i in range(1, 6):
		var b := nodo.find_child("peine_bala_%d" % i, true, false) as Node3D
		if b:
			_del_peine.append([b, b.transform])
	for n in pieza:
		reposo[n] = (pieza[n] as Node3D).transform
		en_arma[n] = _hasta(pieza[n])
		_ahora[n] = [Vector3.ZERO, Quaternion.IDENTITY]
		_antes[n] = _ahora[n]
	if pieza.has("cargador"):
		for h in (pieza["cargador"] as Node3D).find_children("bala_*", "", true, false):
			_balas.append(h)
	if pieza.has("peine"):
		(pieza["peine"] as Node3D).visible = false


func _hasta(n: Node3D) -> Transform3D:
	var t := Transform3D()
	while n != nodo:
		t = n.transform * t
		n = n.get_parent() as Node3D
	return t


## Dónde está ahora una pieza (vista desde la mano que lleva el arma). "" = el sitio del arma, vuele o no.
func donde(nombre: String) -> Transform3D:
	return vuelo * _hasta(pieza[nombre]) if pieza.has(nombre) else Transform3D()


## Un punto de agarre del modelo, si lo trae (mano_cargador, mira_atras...), en reposo. null si no.
func marca(nombre: String) -> Variant:
	var n := nodo.find_child(nombre, true, false) as Node3D
	return _hasta(n).origin if n else null


## Coloca todas las piezas. `arma` = ArmaEnMano; `una_mano` = la otra lleva el celular alumbrando.
func mover(delta: float, arma: ArmaEnMano, una_mano := false) -> void:
	var anim := arma.animacion()
	var cual: String = anim[0]
	k = anim[1]
	if una_mano and cual != "":
		if not ArmasAnimacion.secuencia(clave, "una_" + cual).is_empty():
			cual = "una_" + cual
		elif ":" in cual:   # sacó el celular en mitad de una de dos manos: sigue con la normal de una
			k = minf(1.0, k * ArmasEstilo.dura(clave, cual))
			cual = ArmasAnimacion.base(cual)
			if not ArmasAnimacion.secuencia(clave, "una_" + cual).is_empty():   # (el peine ya se mete con la derecha sola)
				cual = "una_" + cual
	var normal := ArmasAnimacion.base(cual)
	cambio = cual != secuencia
	if cambio:
		secuencia = cual
		_antes = _ahora.duplicate()
		_vuelo_antes = vuelo
		mezcla = 0.0
	mezcla = minf(1.0, mezcla + delta / SUELTA)
	if normal == "peine":
		_entran = arma.entran
	var sec := ArmasAnimacion.secuencia(clave, cual)
	var pistas: Dictionary = sec.get("piezas", {})
	var ve: Dictionary = sec.get("ve", {})
	var trabada: bool = arma.get("trabada") == true
	if cual == "" and trabada:   # trabada: el cierre se queda a medio camino
		pistas = ArmasAnimacion.secuencia(clave, "destraba").get("piezas", {})
		k = 0.0
	var suave := smoothstep(0.0, 1.0, mezcla)
	vuelo = ArmasAnimacion.vuelo(sec, k, en_arma["gatillo"].origin if en_arma.has("gatillo") else Vector3(0, 0.03, -0.04), alto)
	if mezcla < 1.0 and _vuelo_antes != Transform3D.IDENTITY:   # cortada en el aire: vuelve a la mano por lo corto
		vuelo = _vuelo_antes.interpolate_with(vuelo, suave)
	# El cierre: atrás de golpe y vuelve con el muelle
	var t: float = arma.desde_tiro / float(datos["tiempo_corredera"])
	var atras := 0.0
	if t < 1.0:
		atras = 1.0 - pow(1.0 - t / 0.35, 2.0) if t < 0.35 else 1.0 - pow((t - 0.35) / 0.65, 1.6)
	if datos["se_queda_abierta"] and arma.balas <= 0 and t >= 0.35 and arma.tiros > 0:
		atras = 1.0
	if arma.tiros != _tiros:
		_tiros = arma.tiros
		_amartillado = true
	if normal == "vacia":
		_amartillado = true
	if arma.desde_seco < 0.3:
		_amartillado = false
	for n in pieza:
		var mueve := Vector3.ZERO
		var gira := Quaternion.IDENTITY
		if pistas.has(n):
			var v := ArmasAnimacion.valor(pistas[n], k)
			mueve = v[0]
			gira = _q(v[1])
		elif datos["recorre"].has(n):
			mueve = Vector3(0, 0, float(datos["recorre"][n]) * atras)
		elif n == "gatillo":
			gira = _q(Vector3(-float(datos["gatillo"]) * _aprieta(arma), 0, 0))
		elif n == "martillo":
			var a := 1.0 if _amartillado and (arma.desde_tiro > 0.012 or atras > 0.2) else 0.0
			if arma.desde_seco < 0.1:   # doble acción: sube y cae
				a = 0.7 * (1.0 - absf(arma.desde_seco / 0.05 - 1.0))
			gira = _q(Vector3(float(datos["martillo"]) * a, 0, 0))
		if mezcla < 1.0 and (cual != "" or not datos["recorre"].has(n) or t >= 1.0):
			mueve = (_antes[n][0] as Vector3).lerp(mueve, suave)
			gira = (_antes[n][1] as Quaternion).slerp(gira, suave)
		_ahora[n] = [mueve, gira]
		var r: Transform3D = reposo[n]
		var nd: Node3D = pieza[n]
		nd.transform = Transform3D(Basis(gira) * r.basis, r.origin + mueve)
		if ve.has(n):
			nd.visible = ArmasAnimacion.se_ve(ve[n], k)
		elif n == "peine":
			nd.visible = false
		elif n in CARTUCHOS:
			nd.visible = arma.balas + int(arma.get("gastadas")) > CARTUCHOS.find(n) if arma.get("gastadas") != null else true
		else:
			nd.visible = true
	# las balas que asoman del cargador (al traer uno nuevo, lleno)
	var lleno := cual != "" and k > ArmasAnimacion.momento(clave, cual.trim_prefix("una_"), "sacar") + 0.12
	for i in _balas.size():
		(_balas[i] as Node3D).visible = lleno or arma.balas > i
	if normal == "peine":
		var baja: Vector3 = ArmasAnimacion.valor(pistas["balas_del_peine"], k)[0]
		var ve_b := ArmasAnimacion.se_ve(ve["balas_del_peine"], k)
		for i in _del_peine.size():
			var b: Node3D = _del_peine[i][0]
			var r2: Transform3D = _del_peine[i][1]
			b.transform = Transform3D(r2.basis, r2.origin + baja)
			b.visible = ve_b and i < _entran


static func _q(grados: Vector3) -> Quaternion:
	return Quaternion.from_euler(grados * (PI / 180.0))


func _aprieta(arma: ArmaEnMano) -> float:
	return maxf(1.0 - smoothstep(0.05, 0.16, arma.desde_tiro), 1.0 - smoothstep(0.06, 0.2, arma.desde_seco))
