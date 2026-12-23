extends Node3D
## ANIMALES DEL MUNDO: los salvajes según el lugar y la hora, los de la ciudad, los infectados y la granja colectiva.
## Aparecen lejos y sin que los veas, de a uno por fotograma (Reparto), y se quitan cuando te alejas.
## Cómo se porta cada uno está en scripts/3d/animales/animal_3d.gd. Online: los lleva solo el anfitrión (pendiente).

const Animal := preload("res://scripts/3d/animales/animal_3d.gd")
const Koljos := preload("res://scripts/3d/animales/koljos.gd")
const Fogon := preload("res://scripts/3d/animales/fogon.gd")

const MAX_SALVAJES := 14
const MAX_CIUDAD := 4
const CERCA := 55.0
const LEJOS := 90.0
const FUERA := 135.0
## especie: [peso de día, peso de noche, mínimo, máximo por grupo]
const HABITAT := {
	"bosque": {"ciervo": [3.0, 1.0, 2, 4], "jabali": [2.0, 1.5, 1, 3], "lobo": [0.25, 3.5, 3, 5], "oso": [0.2, 0.25, 1, 1], "zorro": [1.2, 2.0, 1, 1], "liebre": [2.0, 1.0, 1, 2], "cuervo": [1.6, 0.0, 4, 7]},
	"pradera": {"ciervo": [2.0, 0.8, 2, 3], "liebre": [3.0, 1.0, 1, 3], "zorro": [1.0, 1.6, 1, 1], "lobo": [0.0, 1.8, 3, 4], "cuervo": [2.0, 0.0, 4, 7], "vaca": [0.3, 0.3, 1, 1]},
	"campo": {"cuervo": [3.0, 0.0, 5, 7], "liebre": [2.0, 1.0, 1, 2], "jabali": [1.3, 1.6, 1, 3], "zorro": [0.8, 1.4, 1, 1], "vaca": [0.5, 0.5, 1, 1], "perro_mestizo": [0.4, 0.8, 1, 2], "lobo": [0.0, 1.0, 2, 4]},
	"secarral": {"cuervo": [2.4, 0.0, 4, 7], "liebre": [1.0, 0.8, 1, 2], "zorro": [0.8, 1.2, 1, 1], "lobo": [0.1, 1.4, 2, 4], "perro_mestizo": [0.8, 1.2, 1, 3]},
	"ciudad": {"rata": [1.0, 3.0, 1, 3], "gato": [2.0, 2.0, 1, 1], "cuervo": [1.3, 0.0, 3, 5], "perro_mestizo": [0.12, 0.5, 1, 1]},
}
const FIEROS := ["lobo", "oso", "jabali"]
const INFECTABLES := {"lobo": 0.16, "jabali": 0.14, "oso": 0.2, "vaca": 1.0, "perro_mestizo": 1.0}  # sueltos por ahí, las vacas y perros ya están perdidos
const COLORES := {"perro_mestizo": 5, "vaca": 1, "gato": 1, "liebre": 1}

var mundo: Node3D
var salvajes: Array = []
var koljos: Node3D
var _empezo := false
var _on := true
var _t := 3.0
var _en_camino := 0
var _numero := 0


func poner_lugares() -> void:
	var sitio := _sitio_koljos()
	if sitio == Vector3.INF:
		return
	mundo.mundo_grande.reservar(Rect2(sitio.x - 25, sitio.z - 22, 50, 44))
	koljos = Koljos.new()
	koljos.name = "Koljos"
	koljos.mundo = mundo
	koljos.modulo = self
	add_child(koljos)
	koljos.global_position = Vector3(sitio.x, 0, sitio.z)
	koljos.construir()


## El primer sitio llano junto a una carretera, no muy lejos del barrio: que se encuentre el primer día.
func _sitio_koljos() -> Vector3:
	var mg = mundo.mundo_grande
	if mg == null:
		return Vector3.INF
	var azar: RandomNumberGenerator = mundo.modulos.azar(mundo.semilla_mapa, "koljos")
	var giro := azar.randf() * TAU
	for vuelta in 2:
		for r in range(150, 900, 25):
			for a in 16:
				var ang := giro + a * TAU / 16.0
				var x: float = roundf(mg.centro.x + cos(ang) * r)
				var z: float = roundf(mg.centro.z + sin(ang) * r)
				if vuelta == 0 and not mg.en_carretera(x, z, 48.0) or _ocupado(mg, x, z):
					continue
				return Vector3(x, 0, z)
	return Vector3.INF


func _ocupado(mg, x: float, z: float) -> bool:
	if mg.barrio.grow(45).has_point(Vector2(x, z)):
		return true
	for i in range(-28, 29, 14):
		for k in range(-24, 25, 12):
			var px := x + i
			var pz := z + k
			if mg.en_carretera(px, pz, 4.0) or mg._reservado(px, pz, 6.0) or mg.hondura_lago(px, pz) > -0.05 and mg.bioma(px, pz) == "lago" or mg.bioma(px, pz) == "bosque" or mg._en_camino(px, pz, 5.0):
				return true
	return false


func empezar(nueva: bool) -> void:
	_empezo = true
	if nueva and not mundo.en_patio():
		_regalo_de_bienvenida.call_deferred()


## Una bolsa de comida para perros tirada cerca del inicio: el primer amigo no puede depender de la suerte.
func _regalo_de_bienvenida() -> void:
	for i in 60:
		var a := randf() * TAU
		var r := randf_range(9.0, 22.0)
		var p: Vector3 = mundo.jugador.global_position + Vector3(cos(a) * r, 0, sin(a) * r)
		if mundo._letra(int(floor(p.x)), int(floor(p.z))) in ["_", "=", ","] and mundo._hay_sitio(p):
			mundo._crear_objeto("alimento_perros", p, 2)
			return


func vale() -> bool:
	return _empezo and Fisica.on("animales") and not Red.es_cliente() and not mundo.en_patio()


static var _modelos: Array = []  # los .glb de los animales, ya leídos del disco


## Con la pantalla de carga: lee los modelos de todas las especies (el primero de cada una, a mitad
## de partida, costaba más de 20 ms). No añade materiales a la muestra.
func materiales_para_precalentar() -> Array:
	if _modelos.is_empty():
		for especie in Animal.DATOS.LISTA:
			var ruta := "res://assets/animales/%s.glb" % Animal.DATOS.LISTA[especie].modelo
			if ResourceLoader.exists(ruta):
				_modelos.append(load(ruta))
	return []


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or not _empezo:
		return
	_t = 1.6
	var on := vale()
	if on != _on:
		_on = on
		if not on:
			for a in salvajes:
				if is_instance_valid(a):
					a.queue_free()
			salvajes.clear()
		if koljos:
			koljos.encender(on)
	if not on:
		return
	var j: Vector3 = mundo.jugador.global_position
	_limpiar(j)
	if koljos:
		koljos.revisar(_cerca_de(koljos.global_position) if Red.activa() else j)
	if Red.activa():   # en compañía: también alrededor de los invitados que andan lejos
		for r in Red.extra.animales.lejanos(j, 90.0):
			_poblar(r.global_position)
	if mundo.get("intro_activa") == true or j.y < -1.5:
		return
	_poblar(j)


func _limpiar(j: Vector3) -> void:
	for i in range(salvajes.size() - 1, -1, -1):
		var a = salvajes[i]
		if not is_instance_valid(a):
			salvajes.remove_at(i)
			continue
		var d: float = a.global_position.distance_to(_cerca_de(a.global_position) if Red.activa() else j)
		if d > FUERA or a.estado == "muerto" and d > 60.0:
			salvajes.remove_at(i)
			Reparto.borrar(a)


## El jugador más cercano a un punto (con invitados, no siempre es el de aquí).
func _cerca_de(p: Vector3) -> Vector3:
	var mejor: Vector3 = mundo.jugador.global_position
	for id in Red.remotos:
		var r = Red.remotos[id]
		if is_instance_valid(r) and r.global_position.distance_squared_to(p) < mejor.distance_squared_to(p):
			mejor = r.global_position
	return mejor


func _vivos(alrededor := Vector3.INF) -> int:
	var n := _en_camino
	for a in salvajes:
		if is_instance_valid(a) and a.esta_vivo() and (not Red.activa() or a.global_position.distance_to(alrededor) < FUERA):
			n += 1
	return n


# ---------------------------------------------------------------- repartir

func _poblar(j: Vector3) -> void:
	var mg = mundo.mundo_grande
	var ciudad: bool = mg == null or mg.barrio.grow(8).has_point(Vector2(j.x, j.z))
	var tope := MAX_CIUDAD if ciudad else MAX_SALVAJES
	if _vivos(j) >= tope or randf() > 0.5:
		return
	var cam := get_viewport().get_camera_3d()
	for intento in 6:
		var a := randf() * TAU
		var r := randf_range(CERCA, LEJOS) if not ciudad else randf_range(26.0, 55.0)
		var p := j + Vector3(cos(a) * r, 0, sin(a) * r)
		var sitio := bioma_en(p)
		if sitio == "" or sitio == "lago":
			continue
		p.y = MundoVivo.altura(p)
		if cam and r < 80.0 and cam.is_position_in_frustum(p + Vector3.UP):
			continue
		var especie := _elegir(sitio)
		if especie == "" or especie in FIEROS and (mundo.reloj.dia < 2 and mg and mg.barrio.grow(130).has_point(Vector2(p.x, p.z))):
			continue
		if especie in FIEROS and _hay(especie):
			continue
		soltar_grupo(especie, p)
		return


func bioma_en(p: Vector3) -> String:
	var mg = mundo.mundo_grande
	if mg == null or mg.barrio.grow(4).has_point(Vector2(p.x, p.z)):
		return "ciudad" if mundo._letra(int(floor(p.x)), int(floor(p.z))) in ["_", "=", ",", " "] else ""
	if mg._reservado(p.x, p.z, 3.0) or mg.en_carretera(p.x, p.z, 2.0):
		return ""
	return mg.bioma(p.x, p.z)


func _hay(especie: String) -> bool:
	for a in salvajes:
		if is_instance_valid(a) and a.especie == especie and a.esta_vivo():
			return true
	return false


func _elegir(sitio: String) -> String:
	var tabla: Dictionary = HABITAT.get(sitio, {})
	var noche := 1 if mundo.reloj.luz_del_dia() < 0.25 else 0
	var total := 0.0
	for e in tabla:
		total += tabla[e][noche]
	var x := randf() * total
	for e in tabla:
		x -= tabla[e][noche]
		if x <= 0.0 and tabla[e][noche] > 0.0:
			return e
	return ""


func soltar_grupo(especie: String, p: Vector3, cuantos := 0, infectado := -1) -> Array:
	var sitio := bioma_en(p)
	var fila: Array = HABITAT.get(sitio, {}).get(especie, [0, 0, 1, 1])
	if cuantos == 0:
		cuantos = randi_range(fila[2], fila[3])
	var enfermo: bool = randf() < float(INFECTABLES.get(especie, 0.0)) if infectado < 0 else infectado == 1
	var grupo: Array = []
	for i in cuantos:
		var q := p + (Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * (1.2 + cuantos * 0.7) if i > 0 else Vector3.ZERO)
		if i > 0 and (mundo.mundo_grande and mundo.mundo_grande.hondura_lago(q.x, q.z) > 0.0 or not mundo._hay_sitio(q)):
			continue
		_en_camino += 1
		_encargar(_nacer.bind(especie, q, enfermo, grupo), q)
	return grupo


func _encargar(que: Callable, p: Vector3) -> void:
	if Reparto.activo():
		Reparto.encargar(que, Reparto.por_distancia(Reparto.NORMAL, p, mundo.jugador))
	else:
		que.call()


func _nacer(especie: String, p: Vector3, enfermo: bool, grupo: Array) -> void:
	_en_camino -= 1
	if not vale():
		return
	_numero += 1
	var a := crear(especie, p, randf() * TAU, randi() % int(COLORES.get(especie, 3)), enfermo, _numero)
	a.manada = grupo
	grupo.append(a)
	salvajes.append(a)


func crear(especie: String, p: Vector3, giro: float, pelaje := 0, enfermo := false, semilla := 0) -> Node3D:
	var a := Animal.new()
	var lista: Array = Animal.DATOS.PELAJES.get(especie, [0])
	a.preparar(mundo, especie, pelaje % maxi(1, lista.size()), enfermo, semilla)
	mundo.add_child(a)
	a.colocar(p, giro)
	return a


# ---------------------------------------------------------------- objetos

func usar_objeto(tipo: String, _datos: Dictionary) -> bool:
	var j: Node3D = mundo.jugador
	match tipo:
		"carne_cruda":
			mundo.supervivencia.sumar("hambre", 12.0)
			mundo.supervivencia.sumar("salud", -8.0)
			j.gesto_abajo = false
			j.gesto_mano = 1.0
			SonidoVivo.emitir("animales/perro_comer", j.global_position + Vector3.UP * 1.5, &"Bichos", -6.0, 0.8, 8.0)
			mundo.mostrar_mensaje("Raw. The Ministry of Health looks away. Your stomach doesn't.", 3.0, "peligro")
			return true
		"fogon":
			var p: Vector3 = j.global_position + Vector3(-sin(j.mirando), 0, -cos(j.mirando)) * 1.2
			if mundo.a_cubierto() or j.global_position.y < -1.0:
				mundo.mostrar_mensaje("Not indoors. The building committee insists.", 2.4)
				return false
			if not mundo._hay_sitio(p) or mundo.mundo_grande and mundo.mundo_grande.hondura_lago(p.x, p.z) > 0.0:
				mundo.mostrar_mensaje("No room for a fire there", 2.0)
				return false
			poner_fogon(p)
			j.gesto_abajo = true
			j.gesto_mano = 1.4
			SonidoVivo.paso(p, 1.0, 0.8)
			return true
	return false


func poner_fogon(p: Vector3, segundos := 300.0) -> Node3D:
	var f := Fogon.new()
	mundo.add_child(f)
	p.y = MundoVivo.altura(p)
	f.global_position = p
	f.preparar(mundo, segundos)
	return f


func al_nuevo_dia(n: int) -> void:
	if koljos:
		koljos.al_nuevo_dia(n)


func guardar() -> Dictionary:
	var d := {"fogones": []}
	for f in get_tree().get_nodes_in_group("fogatas"):
		if f.get("queda") != null:
			d["fogones"].append([f.global_position.x, f.global_position.z, f.queda])
	if koljos:
		d["koljos"] = koljos.guardar()
	return d


func cargar(d: Dictionary) -> void:
	for f in d.get("fogones", []):
		poner_fogon(Vector3(f[0], 0, f[1]), f[2])
	if koljos and d.has("koljos"):
		koljos.cargar(d["koljos"])
