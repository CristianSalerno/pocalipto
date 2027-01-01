extends Node3D
## MÓDULO CASAS (MS-01): pueblos, bloques y casas sueltas, de uno y dos pisos, que se recorren enteras.
## Las plantas están en datos/plantas_casas.gd, los barrios en datos/barrios.gd y el constructor en scripts/3d/casas/.
## Interruptor "casas_nuevas" del menú F2 (al apagarlo hay que empezar partida: ese terreno queda como campo).

const Plantas = preload("res://datos/plantas_casas.gd")
const Barrios = preload("res://datos/barrios.gd")
const Edificio = preload("res://scripts/3d/casas/edificio.gd")
const BarrioCasas = preload("res://scripts/3d/casas/barrio_casas.gd")
const PueblosNuevos = preload("res://scripts/3d/pueblos/pueblos_nuevos.gd")
const Ciudades = preload("res://scripts/3d/pueblos/ciudades.gd")
const CampoPoblado = preload("res://scripts/3d/pueblos/campo_poblado.gd")
const LugarCasas = preload("res://scripts/3d/casas/lugar_casas.gd")
const MueblesBasicos = preload("res://scripts/3d/casas/muebles_basicos.gd")
const DatosLugares = preload("res://datos/barrios_lugares.gd")
const Malla = preload("res://scripts/3d/casas/malla_casa.gd")
const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")

var mundo: Node3D
var edificios: Array = []
var barrios: Array = []
var de_casilla := {}  # Vector2i del mundo -> edificio
var bajo_tierra := {}  # lo mismo para el metro y los túneles, a 12 m de profundidad
var vallas := {}
var tocadas := {}  # edificios con algo cambiado por el jugador
var ajenos := {}  # puertas y luces que tocó otro jugador en casas que aquí aún no tienen interior (apuntar())
var visitadas := {}
var casillas := {}  # (grupo "techos")
var interior := {}
var activo := false
var _guardado := {}
var _nueva := false
var _luces_calle: Array = []
var _chorros: Array = []
var _cuenta := 0
# (mundo lleno) lo que estrenan las casas que se levanten ahora: en una ciudad hay muchas juntas y se arman más tarde
var montar_ahora := 110.0
var desmontar_ahora := 170.0  # más lejos que esto el interior se quita (lo cambiado se recuerda)
var vista_ahora := 430.0
var mantos_en_hilos := false  # (mundo lleno) el suelo de los barrios se pinta en varios hilos
var _candidatas: Array = []   # las casas que se miran en cada fotograma (_a_mano)
var _candidatas_faltan := 0
var _candidatas_de := -1
var _candidatas_en := Vector3.INF
var _descansa := {}  # edificio lejano -> fotogramas que faltan para volver a mirarlo
var _escondidos: Array = []
var _escalon := 0.0  # altura del último peldaño que crujió


func _ready() -> void:
	MundoVivo.casas = self


func _exit_tree() -> void:
	if MundoVivo.casas == self:
		MundoVivo.casas = null


# ---------------------------------------------------------------- levantar el mundo

func poner_lugares() -> void:
	if not Fisica.on("casas_nuevas"):
		return
	activo = true
	add_to_group("techos")
	var r: RandomNumberGenerator = mundo.modulos.azar(mundo.semilla_mapa, "casas")
	for k in Barrios.BARRIOS:
		_poner_barrio(k, r)
	_poner_salvajes(r)
	if Fisica.on("tiendas") and mundo.modulo("tiendas"):
		mundo.modulo("tiendas").levantar_en(self)
	if mundo.calles_nuevas:  # pueblos con traza propia, unidos por la red de caminos (CA-01)
		mantos_en_hilos = mundo.mundo_lleno
		if mundo.mundo_lleno:
			mundo.mundo_grande.preparar_vida()
			# (primero las ciudades: son las que más sitio piden)
			Ciudades.new(self, mundo.modulos.azar(mundo.semilla_mapa, "ciudades")).poner()
		PueblosNuevos.new(self, mundo.modulos.azar(mundo.semilla_mapa, "pueblos_nuevos")).poner()
		if mundo.mundo_lleno:
			CampoPoblado.new(self, mundo.modulos.azar(mundo.semilla_mapa, "campo_poblado")).poner()
			Manto.terminar_pendientes()
		mantos_en_hilos = false
	_precalentar()


func tamano(planta: String) -> Vector2i:
	var p: Array = Edificio.Obra.plano_de(planta)["pisos"][0]["plano"]
	return Vector2i(String(p[0]).length(), p.size())


func levantar_casa(planta: String, esquina: Vector2i, giro: int) -> Node3D:
	var e := Node3D.new()
	e.set_script(Edificio)
	e.configurar(self, planta, esquina, giro, hash("%d_%d_%d" % [mundo.semilla_mapa, esquina.x, esquina.y]) & 0xffffff, edificios.size())
	e.montar_a = montar_ahora
	e.desmontar_a = desmontar_ahora
	e.vista = vista_ahora
	add_child(e)
	edificios.append(e)
	for x in range(esquina.x, esquina.x + int(e.rect.size.x)):
		for z in range(esquina.y, esquina.y + int(e.rect.size.y)):
			if e.dentro(Vector3(x + 0.5, 0, z + 0.5)):
				(bajo_tierra if e.bajo_tierra else de_casilla)[Vector2i(x, z)] = e
	return e


## Sitio junto a una carretera que va de oeste a este: el barrio queda al norte y sale a ella.
func _poner_barrio(clave: String, r: RandomNumberGenerator) -> void:
	poner_barrio(clave, Barrios.BARRIOS[clave], r)


func poner_barrio(clave: String, plano: Dictionary, r: RandomNumberGenerator) -> void:
	var mg: Node3D = mundo.mundo_grande
	var tam: Vector2 = plano["tam"]
	var mejor := INF
	var sitio := Vector2.ZERO
	var carretera := 0.0
	if mg.costa and mg.costa.ciudad.has(clave):  # (el sitio que le guardó la costa, a la orilla del canal)
		sitio = mg.costa.ciudad[clave].position
		carretera = mg.carreteras_x.max()
		mejor = 0.0
	for cz in mg.carreteras_x if mejor == INF else []:
		for lado in [-1, 1]:
			for paso in 70:
				var x: float = roundf(mg.centro.x + lado * (60.0 + paso * 20.0) - tam.x / 2)
				var z: float = roundf(cz - 16.0 - tam.y)
				var zona := Rect2(x, z, tam.x, tam.y + 12.0)
				var d := zona.get_center().distance_to(Vector2(mg.centro.x, mg.centro.z))
				var nota := absf(d - float(plano["lejos"]))
				if nota < mejor and _zona_libre(zona):
					mejor = nota
					sitio = Vector2(x, z)
					carretera = cz
	if mejor == INF:
		push_warning("Casas: no hay sitio para el barrio " + clave)
		return
	levantar_barrio(clave, plano, r, sitio, carretera - 3.2)


## Con el sitio ya elegido: "hasta" es la z del mundo donde termina su calle de entrada.
func levantar_barrio(clave: String, plano: Dictionary, r: RandomNumberGenerator, sitio: Vector2, hasta: float) -> void:
	var mg: Node3D = mundo.mundo_grande
	var tam: Vector2 = plano["tam"]
	if mg.costa: mg.costa.secos.append(Rect2(sitio, tam))
	mg.reservar(Rect2(sitio, Vector2(tam.x, hasta + 0.2 - sitio.y)).grow_individual(5, 5, 5, 0))
	var p := plano.duplicate(true)
	var tipo: String = "asfalto" if clave in ["microdistrito", "avenida"] else plano.get("suelo", "tierra")
	p["calles"].append([tipo, plano["salida"], tam.y, plano["salida"], hasta - sitio.y, 6.0])
	levantar_planeado(clave, p, sitio, r)


## Un barrio ya planeado del todo, con su esquina en "sitio": casas, calles, vallas y su nombre en el mapa.
func levantar_planeado(clave: String, plano: Dictionary, sitio: Vector2, r: RandomNumberGenerator) -> void:
	var tam: Vector2 = plano["tam"]
	var b := Node3D.new()
	b.set_script(BarrioCasas)
	b.position = Vector3(sitio.x, 0, sitio.y)
	add_child(b)
	b.levantar(self, clave, plano, r)
	barrios.append(b)
	vallas.merge(b.vallas)
	if plano.get("sin_nombre", false):  # (un distrito: el nombre lo pone la ciudad)
		return
	var l := Node3D.new()
	l.set_script(LugarCasas)
	b.add_child(l)
	l.position = Vector3(tam.x / 2, 0, tam.y / 2)
	l.configurar(clave, plano["nombre"], plano["frase"], maxf(tam.x, tam.y) * 0.55)


func _zona_libre(z: Rect2) -> bool:
	var mg: Node3D = mundo.mundo_grande
	if mg.barrio.grow(25).intersects(z):
		return false
	for r in mg.reservas:
		if r.grow(18).intersects(z):
			return false
	for x in mg.carreteras_z:
		if x > z.position.x - 14 and x < z.end.x + 14:
			return false
	for cz in mg.carreteras_x:
		if cz > z.position.y - 8 and cz < z.end.y:
			return false
	var nx := maxi(4, ceili(z.size.x / 9.0))  # (una muestra cada 9 m: el río es angosto y cabía entre dos)
	var nz := maxi(4, ceili(z.size.y / 9.0))
	for i in nx + 1:
		for j in nz + 1:
			if mg.bioma(z.position.x + z.size.x * i / nx, z.position.y + z.size.y * j / nz) == "lago":
				return false
	return true


func _poner_salvajes(r: RandomNumberGenerator) -> void:
	var mg: Node3D = mundo.mundo_grande
	var galpones: Array[Rect2] = []  # (se reservan al final, para no mover el sitio de las demás casas)
	for i in Barrios.SALVAJES.size():
		var q: Array = Barrios.SALVAJES[i]
		var tam := tamano(q[0])
		for intento in 40:
			var giro := r.randi() % 4
			var t := Vector2(tam) if giro % 2 == 0 else Vector2(tam.y, tam.x)
			var a := r.randf() * TAU
			var d: float = q[1] * r.randf_range(0.9, 1.15) + 40.0
			var e := (Vector2(mg.centro.x, mg.centro.z) + Vector2(cos(a), sin(a)) * d).round()
			var zona := Rect2(e, t).grow(9)
			if not _zona_libre(zona) or mg.en_carretera(e.x, e.y, 24.0):
				continue
			mg.reservar(Rect2(e, t).grow(6))
			var b := Node3D.new()
			b.set_script(BarrioCasas)
			b.position = Vector3(e.x, 0, e.y)
			add_child(b)
			b.modulo = self
			b.azar = r
			b.name = "Salvaje%d" % i
			var c := levantar_casa(q[0], Vector2i(e), giro)
			_trastos(b, c, r)
			if mundo.modulo("pueblos"):  # garage y patio (scripts/3d/pueblos/vestir_barrio.gd, con su propia tirada)
				var clase: String = ["chapa", "", "casa", "", "galpon", "chapa", "", "galpon", "casa", "", "chapa", "casa", "galpon", ""][i % 14]
				if clase == "galpon":
					galpones.append(Rect2(e, t).grow(9))
				var al := func(x: float, z: float) -> Vector2:
					var g: Vector3 = c.transform * Vector3(x, 0, z) - b.position
					return Vector2(g.x, g.z)
				BarrioCasas.Vestidor.new(b, mundo.modulo("pueblos"), "salvaje%d" % i).salvaje(c.obra, al, rad_to_deg(c.rotation.y), clase)
			b.terminar()
			vallas.merge(b.vallas)
			barrios.append(b)
			break
	for g in galpones:
		mg.reservar(g)


## Lo que rodea a una casa perdida en el campo: leña, letrina, banco y restos de valla.
func _trastos(b: Node3D, c: Node3D, r: RandomNumberGenerator) -> void:
	var o: RefCounted = c.obra
	var al := func(x: float, z: float) -> Vector2:
		var g: Vector3 = c.transform * Vector3(x, 0, z) - b.position
		return Vector2(g.x, g.z)
	var gr := rad_to_deg(c.rotation.y)
	var p: Vector2 = al.call(-0.6, o.fondo * 0.5)
	if Fisica.on("techos"):  # (ese lado es el de la escalera del ático)
		p = al.call(_sin_tapar(o, o.ancho * 0.3, 0.0, 1.0), -0.6)
	b.poner("lena", p.x, p.y, gr + (0.0 if Fisica.on("techos") else 90.0))
	p = al.call(o.ancho - 1.5, -4.0)
	b.poner("letrina", p.x, p.y, gr + r.randf_range(-20, 20))
	p = al.call(_sin_tapar(o, o.ancho - 1.2, o.fondo, 1.0), o.fondo + 0.7)
	b.poner("banco", p.x, p.y, gr)
	if r.randf() < 0.6:
		p = al.call(-3.5, 2.0)
		b.poner("tendedero", p.x, p.y, gr + 90)
	if r.randf() < 0.5:
		p = al.call(o.ancho + 3.0, o.fondo - 1.0)
		b.poner("bomba", p.x, p.y, gr)
	var entrada: float = entrada_de(o)
	b.valla(al.call(-4.0, o.fondo + 5.0), al.call(entrada - 2.0, o.fondo + 5.0), 0.35)
	b.valla(al.call(entrada + 2.0, o.fondo + 5.0), al.call(o.ancho + 4.0, o.fondo + 5.0), 0.35)
	b.valla(al.call(-4.0, o.fondo + 5.0), al.call(-4.0, 0.0), 0.45)


## x (en la casa) de la puerta de delante; si no hay, el medio de la fachada.
static func entrada_de(o: RefCounted) -> float:
	for d in o.puertas:
		if d["fuera"] and d["piso"] == 0 and absf(d["pos"].z - o.fondo) < 0.6:
			return d["pos"].x
	return o.ancho * 0.5


## Corre algo de `medio` metros de medio ancho, apoyado en la pared z, para que no tape ninguna puerta de esa pared.
func _sin_tapar(o: RefCounted, x: float, z: float, medio: float) -> float:
	for d in o.puertas:
		if not d["fuera"] or d["piso"] != 0 or absf(d["pos"].z - z) > 0.6 or absf(d["pos"].x - x) > medio + 0.9:
			continue
		var otro: float = d["pos"].x + (medio + 0.9) * (1.0 if x >= d["pos"].x else -1.0)
		if otro < medio or otro > o.ancho - medio:
			otro = d["pos"].x - (otro - d["pos"].x)
		return clampf(otro, medio, o.ancho - medio)
	return x


func empezar(nueva: bool) -> void:
	if activo:
		_vestir_barrio()
	if not activo:
		return
	_nueva = nueva
	_poner_calle_viva()
	# lo que está al lado, ya montado al empezar
	for e in edificios:
		if _lejos_de(e, mundo.jugador.global_position) < 45.0:
			e.montar(0)


## Agua de las fuentes y farolas encendidas (pocas: la red está como está).
func _poner_calle_viva() -> void:
	var agua := StandardMaterial3D.new()
	agua.albedo_color = Color(0.16, 0.24, 0.2, 0.82)
	agua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	agua.roughness = 0.06
	agua.metallic = 0.25
	var gota := StandardMaterial3D.new()
	gota.albedo_color = Color(0.75, 0.85, 0.88, 0.5)
	gota.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gota.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	gota.roughness = 0.1
	for b in barrios:
		for f in b.fuentes:
			var d := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = 2.75
			c.bottom_radius = 2.75
			c.height = 0.04
			c.radial_segments = 16
			c.material = agua
			d.mesh = c
			d.position = f + Vector3(0, 0.42, 0)
			d.visibility_range_end = 160.0
			b.add_child(d)
			var ch := GPUParticles3D.new()
			ch.amount = 90
			ch.lifetime = 0.95
			var pm := ParticleProcessMaterial.new()
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			pm.emission_sphere_radius = 0.05
			pm.direction = Vector3.UP
			pm.spread = 16.0
			pm.initial_velocity_min = 2.4
			pm.initial_velocity_max = 3.4
			pm.scale_min = 0.5
			pm.scale_max = 1.2
			ch.process_material = pm
			var q := QuadMesh.new()
			q.size = Vector2(0.05, 0.09)
			q.material = gota
			ch.draw_pass_1 = q
			ch.position = f + Vector3(0, 2.75, 0)
			ch.visibility_range_end = 60.0
			ch.emitting = false
			b.add_child(ch)
			var s := AudioStreamPlayer3D.new()
			s.stream = SonidoVivo.en_bucle(SonidoVivo.uno("casas/fuente")) if SonidoVivo.uno("casas/fuente") != null else null
			s.bus = &"Suspenso"
			s.unit_size = 3.0
			s.max_distance = 32.0
			s.volume_db = -8.0
			s.position = f + Vector3(0, 0.6, 0)
			b.add_child(s)
			_chorros.append([ch, s])
		for i in b.lamparas.size():
			if i % 2 == 1:
				continue
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.72, 0.4)
			l.light_energy = 1.7
			l.omni_range = 11.0
			l.position = b.lamparas[i]
			l.distance_fade_enabled = true
			l.distance_fade_begin = 70.0
			l.distance_fade_length = 20.0
			l.visible = false
			b.add_child(l)
			_luces_calle.append(l)


# ---------------------------------------------------------------- lo que llaman los edificios

func amueblar(h: Dictionary) -> void:
	var m: Node = mundo.modulo("muebles")
	if m != null and m.has_method("amueblar"):
		m.amueblar(h)
	else:
		MueblesBasicos.amueblar(mundo, h)


func casa_montada(e: Node3D) -> void:
	for l in e.luces:
		if l.clave.y == 99990 and l.global_position.y < 2.0:
			var i: int = l.clave.x - 100000 - e.indice * 100
			var r: Rect2 = e.cuartos[i]["rect"]
			for x in range(floori(r.position.x), ceili(r.end.x)):
				for z in range(floori(r.position.y), ceili(r.end.y)):
					var g: Vector3 = e.transform * Vector3(x + 0.5, 0, z + 0.5)
					mundo.luz_de_casilla[Vector2i(floori(g.x), floori(g.z))] = l
	if mundo.modulo("tiendas"):
		mundo.modulo("tiendas").casa_montada(e)
	if mundo.modulo("lugares"):
		mundo.modulo("lugares").casa_montada(e)
	if e.rotura != null and mundo.modulo("destruccion"):
		mundo.modulo("destruccion").casa_montada(e)
	# inquilinos (una sola vez por partida; en red los pone el anfitrión)
	if visitadas.has(e.indice) or (Red.activa() and not Red.es_anfitrion()):
		return
	visitadas[e.indice] = true
	if e.obra.planta.get("cuidada", false):
		return
	if DatosLugares.INFECTADOS.has(e.obra.nombre_planta):
		_poblar_lugar(e, DatosLugares.INFECTADOS[e.obra.nombre_planta])
		return
	var r2: RandomNumberGenerator = mundo.modulos.azar(e.semilla, "inquilinos")
	var j: Vector3 = mundo.jugador.global_position
	var ciudad: bool = e.montar_a < 100.0  # (en las manzanas hay muchas casas juntas: menos por casa)
	for n in ([0, 0, 1, 1, 2][r2.randi() % 5] / (2 if ciudad else 1) + (1 if e.obra.pisos > 1 and r2.randf() < 0.5 else 0)):
		var c: Dictionary = e.cuartos[r2.randi() % e.cuartos.size()]
		if c["tipo"] in ["bano", "escalera"] or c["huecos"].size() > (1 if c.has("trampilla") else 0):
			continue
		var p: Vector2 = c["rect"].get_center()
		var g: Vector3 = e.transform * Vector3(p.x, c["y"] + 0.05, p.y)
		if g.distance_to(j) > 14.0:
			Reparto.encargar(mundo.crear_enemigo.bind(g))  # (cada uno en su fotograma)


## Los de un lugar grande: repartidos por todos sus pisos, donde se pueda estar de pie.
func _poblar_lugar(e: Node3D, cuantos: Array) -> void:
	var r: RandomNumberGenerator = mundo.modulos.azar(e.semilla, "inquilinos")
	var j: Vector3 = mundo.jugador.global_position
	for i in r.randi_range(cuantos[0], cuantos[1]):
		for prueba in 8:
			var s: Dictionary = e.obra.superficies[r.randi() % e.obra.superficies.size()]
			var tipo: String = e.obra.tipo_de(s["piso"], e.obra.letra(s["piso"], s["c"].x, s["c"].y))
			var g: Vector3 = e.transform * Vector3(s["c"].x + 0.5, s["h0"] + 0.05, s["c"].y + 0.5)
			if not s["rampa"] and tipo != Edificio.Obra.MACIZO and g.distance_to(j) > 14.0:
				Reparto.encargar(mundo.crear_enemigo.bind(g))
				break


func casa_desmontada(e: Node3D) -> void:
	if mundo.modulo("tiendas"):
		mundo.modulo("tiendas").casa_desmontada(e)
	for c in mundo.luz_de_casilla.keys():
		if mundo.luz_de_casilla[c] in e.luces:
			mundo.luz_de_casilla.erase(c)


## Deja hechas al cargar las piezas que comparten todas las casas (marcos y hojas de puerta).
func _precalentar() -> void:
	# Todas las piezas, leídas y copiadas a memoria ya: leerlas jugando para la tarjeta gráfica (ver Malla.copia)
	for carpeta in ["casas", "pueblos"]:
		for archivo in ResourceLoader.list_directory("res://assets/%s" % carpeta):
			if archivo.get_extension() == "glb":
				var p := Mat.pieza(archivo.get_basename())
				if p != null:
					Malla.copia(p)
	for n in ["puerta_interior", "puerta_portal", "puerta_dermatina", "puerta_madera"]:
		Mat.pieza(n)
	for n in Edificio.Huecos.PUERTAS.values():
		Edificio.PuertaCasa._malla_hoja(n["modelo"], Edificio.Obra.col("7a8a78") if n["modelo"] == "puerta_hierro" else Color.WHITE)
	for t in ["5f7a63", "8c3a2c", "6d8fa8", "b98b4a"]:
		Edificio.VentanaCasa._malla_postigo(Edificio.Obra.col(t))
	var hechas := {}
	for e in edificios:
		for d in e.obra.puertas:  # (el tinte cambia de una casa a otra)
			var h: Array = e.hoja_de(d)
			Edificio.PuertaCasa._malla_hoja(h[0], h[1])
		if hechas.has(e.obra):
			continue
		hechas[e.obra] = true
		for d in e.obra.ventanas:
			var v := Edificio.VentanaCasa.new()
			v.modelo_marco = d["modelo"]
			v.tinte = e.obra.tinte_marco
			v.ancho = d["ancho"]
			v.bajo = d["bajo"]
			v.alto = d["alto"]
			v._malla_marco()
			v._malla_marco("rota")  # (que romper el primer cristal no dé un tirón)
			v.free()


func _lejos_de(e: Node3D, p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	return q.distance_to(q.clamp(e.rect.position, e.rect.end))


const CELDA := 16.0
var _por_celda := {}  # Vector2i (celdas de 16 m) -> edificios a menos de 1,5 m de esa celda
var _en_celdas := 0  # cuántos edificios hay ya repartidos

## Los edificios que pueden estar a menos de 1,5 m de ese punto, en el orden de "edificios".
func _pegadas(p: Vector3) -> Array:
	while _en_celdas < edificios.size():
		var e: Node3D = edificios[_en_celdas]
		_en_celdas += 1
		var r: Rect2 = e.rect.grow(1.6)
		for x in range(floori(r.position.x / CELDA), floori(r.end.x / CELDA) + 1):
			for z in range(floori(r.position.y / CELDA), floori(r.end.y / CELDA) + 1):
				var c := Vector2i(x, z)
				if _por_celda.has(c):
					_por_celda[c].append(e)
				else:
					_por_celda[c] = [e]
	return _por_celda.get(Vector2i(floori(p.x / CELDA), floori(p.z / CELDA)), [])


## Edificio en ese punto (null si no hay).
func en(p: Vector3) -> Node3D:
	if p.y < -6.0:
		return bajo_tierra.get(Vector2i(floori(p.x), floori(p.z)))
	return de_casilla.get(Vector2i(floori(p.x), floori(p.z)))


## Altura del suelo de una casa en ese punto (p.y dice en qué piso estás). -INF = aquí no hay casa.
func altura(p: Vector3) -> float:
	var e: Node3D = en(p)
	if e == null:
		return -INF
	var l: Vector3 = e.a_local(p)
	if e.rotura != null:
		return e.rotura.altura(p, l)
	var i: int = e.obra.superficie(l.x, l.z, l.y)
	return e.global_position.y + e.obra.altura_en(e.obra.superficies[i], l.x, l.z) if i >= 0 else 0.0


## Camino que pasa por una casa (o la rodea). Vacío = que lo decida el juego de siempre.
func ruta(desde: Vector3, hasta: Vector3, romper: bool) -> PackedVector3Array:
	var nada := PackedVector3Array()
	if not activo:
		return nada
	var a := Vector2(desde.x, desde.z)
	var b := Vector2(hasta.x, hasta.z)
	var e: Node3D = en(desde)
	if e == null:
		e = en(hasta)
		if e != null and a.distance_to(b) > 70.0:
			return nada
	if e == null:
		var mejor := 40.0
		for q in edificios:
			if q.rutas == null or not q.rect.grow(mejor).has_point(a):  # (así de lejos ya no puede ganar)
				continue
			var d := _lejos_de(q, desde)
			if d < mejor and _cruza(q.rect.grow(0.25), a, b):
				mejor = d
				e = q
	if e == null or e.rutas == null:
		return nada
	return e.rutas.camino(desde, hasta, romper)


func _cruza(r: Rect2, a: Vector2, b: Vector2) -> bool:
	if r.has_point(a) and r.has_point(b):
		return false
	var t0 := 0.0
	var t1 := 1.0
	var d := b - a
	for k in 2:
		if absf(d[k]) < 0.001:
			if a[k] < r.position[k] or a[k] > r.end[k]:
				return false
			continue
		var u := (r.position[k] - a[k]) / d[k]
		var v := (r.end[k] - a[k]) / d[k]
		t0 = maxf(t0, minf(u, v))
		t1 = minf(t1, maxf(u, v))
	return t0 < t1


## Puerta cerrada o ventana entera que un infectado tiene justo delante en su camino (null si nada).
func obstaculo(pos: Vector3, siguiente: Vector3) -> Node3D:
	if Vector2(pos.x - siguiente.x, pos.z - siguiente.z).length() > 1.15:
		return null
	if mundo.modulo("techos"):
		var arriba: Node3D = mundo.modulo("techos").obstaculo(pos, siguiente)
		if arriba != null:
			return arriba
	for e in _pegadas(pos):
		if e.rutas == null or not e.rect.grow(1.5).has_point(Vector2(pos.x, pos.z)):
			continue
		for c in e.rutas.pasos.values():
			if c.rota or c.abierta:
				continue
			var g: Vector3 = c.global_position
			if absf(g.y - pos.y) < 1.6 and Vector2(g.x - siguiente.x, g.z - siguiente.z).length() < 0.3:
				return c
	return null


## ¿Está trepando por una ventana rota o una valla?
func trepando(p: Vector3) -> bool:
	if vallas.has(Vector2i(floori(p.x), floori(p.z))):
		return true
	var e: Node3D = null
	for q in _pegadas(p):
		if q.montada and q.rect.grow(0.6).has_point(Vector2(p.x, p.z)):
			e = q
			break
	if e == null or p.y > 1.0:
		return false
	for v in e.ventanas:
		if v.piso == 0 and v.pasable() and Vector2(v.global_position.x - p.x, v.global_position.z - p.z).length() < 0.55:
			return true
	return false


# --- (grupo "techos": para la lluvia, el sonido, la cámara y la radio basta con saber si hay casa encima)
func cubre(c: Vector2i) -> bool:
	if not de_casilla.has(c):
		return false
	var t: Node3D = mundo.modulo("techos")  # encima de la azotea llueve
	return t == null or not t.al_aire(en(mundo.jugador.global_position))


func poner_visto(_visto: bool, _suave := false) -> void:
	pass


func rectangulos() -> Array:
	return []


# ---------------------------------------------------------------- cada fotograma

func _process(delta: float) -> void:
	if not activo or mundo.jugador == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var j: Vector3 = mundo.jugador.global_position
	var cerca: Node3D = null
	var dc := 40.0
	var fino: bool = Ajustes.con_ahorro("calculo_fino")
	var otros: Array = []  # (anfitrión) sus infectados necesitan las paredes y puertas de las casas de los demás
	if Red.es_anfitrion():
		for r in Red.remotos.values():
			if is_instance_valid(r):
				otros.append(r.global_position)
	var justo: bool = fino and Ajustes.con_ahorro("guiones_justos")
	for e in (_a_mano(j, otros) if fino and mundo.mundo_lleno else edificios):
		if justo:
			var faltan: int = _descansa.get(e, 0)
			if faltan > 0:
				_descansa[e] = faltan - 1
				continue
		var d := _lejos_de(e, j)
		if justo and d > e.montar_a + 25.0:
			_descansa[e] = 6 if d < e.montar_a + 60.0 else 15
		if not e.pedida and (d < e.montar_a or otros.any(func(p): return _lejos_de(e, p) < e.montar_a)):
			e.montar(1)
		elif d > e.desmontar_a and e.montada and not Red.activa():
			e.desmontar()
		if d < dc:
			dc = d
			cerca = e
		# Lejos y ya dibujada con su versión simple: no hay nada que cambiarle
		if fino and d > 62.0 and e.lejos.visible and e._tarea < 0 and e.techo.get_meta("fundido", 0.0) <= 0.0:
			continue
		e.actualizar(j, cam.global_position, d, mundo.primera_persona, delta)
	if cerca != null and dc <= 0.0 and absf(j.y - _escalon) > 0.42:  # las escaleras viejas crujen
		_escalon = j.y
		if j.y > 0.1 and cerca.dentro(j) and not SonidoVivo.on("pasos_nuevos"):
			SonidoVivo.emitir("casas/escalon", j, &"Pasos", -4.0, randf_range(0.85, 1.15), 12.0)
	_cuenta += 1
	if _cuenta % 10 == 0:
		_cada_poco(j, cerca)


## Con el mundo lleno hay cientos de casas: en cada fotograma solo se miran las que están cerca de alguien o
## a medio cambiar. La lista se rehace cada poco y cuando el jugador se mueve un trecho.
func _a_mano(j: Vector3, otros: Array) -> Array:
	_candidatas_faltan -= 1
	if _candidatas_faltan > 0 and _candidatas_de == edificios.size() and _candidatas_en.distance_to(j) < 20.0:
		return _candidatas
	_candidatas_faltan = 20
	_candidatas_de = edificios.size()
	_candidatas_en = j
	_candidatas = edificios.filter(func(e):
		return e.montada or e.pedida or e._tarea >= 0 or not e.lejos.visible or e.techo.get_meta("fundido", 0.0) > 0.0 \
				or _lejos_de(e, j) < 210.0 or otros.any(func(p): return _lejos_de(e, p) < 150.0))
	return _candidatas


## ¿Ese punto está en un piso, ático o azotea que la cámara de arriba ahora no dibuja?
func _no_se_ve(p: Vector3) -> bool:
	if mundo.primera_persona or p.y <= 1.6:
		return false
	var e: Node3D = en(p)
	return e != null and (e.piso_oculto(floori((p.y + 0.45) / 3.0)) or (e.alto != null and e.alto.tapa_a(p)))


func _cada_poco(j: Vector3, cerca: Node3D) -> void:
	# infectados en un piso que ahora no se dibuja
	for q in get_tree().get_nodes_in_group("jugadores_remotos"):
		q.tapar(_no_se_ve(q.global_position), en(q.global_position) not in [null, en(j)])
	for q in get_tree().get_nodes_in_group("enemigos"):
		var esconder := false
		if not mundo.primera_persona and q.global_position.y > 1.6:
			var e: Node3D = en(q.global_position)
			esconder = e != null and e.piso_oculto(floori((q.global_position.y + 0.45) / 3.0))
			if e != null and e.alto != null:  # en el ático o en la azotea
				esconder = esconder or e.alto.tapa_a(q.global_position)
		if q in _escondidos and not esconder:
			q.modelo.visible = true
			_escondidos.erase(q)
		elif esconder and not q in _escondidos:
			q.modelo.visible = false
			_escondidos.append(q)
	_escondidos = _escondidos.filter(func(q): return is_instance_valid(q))
	var noche: bool = SonidoVivo.luz() < 0.35
	for l in _luces_calle:
		l.visible = noche and l.global_position.distance_to(j) < 90.0
	for c in _chorros:
		var d: float = c[0].global_position.distance_to(j)
		c[0].emitting = d < 60.0
		if c[1].stream != null and c[1].playing != (d < 36.0):
			c[1].playing = d < 36.0


# ---------------------------------------------------------------- guardar y cargar

func guardar() -> Dictionary:
	var d := {}
	for e in edificios:
		if tocadas.has(e.indice) or e.montada or not e.guardado.is_empty():
			var g: Dictionary = e.guardar()
			if not g.is_empty():
				d[e.indice] = g
	return {"casas": d, "visitadas": visitadas.keys(), "ajenos": ajenos.duplicate()} if activo else {}


## Otro jugador ha tocado una puerta ("abierta", "cerrada", "rota") o una luz (true, false) de una casa que aquí
## puede no tener interior todavía: se apunta y la casa lo pone al montarse (edificio.gd).
func apuntar(clave: Vector2i, valor) -> void:
	var i := floori((clave.x - 100000) / 100.0)
	if i >= 0 and i < edificios.size() and not edificios[i].poner_ajeno(clave, valor):
		ajenos[clave] = valor
		tocadas[i] = true


func cargar(d: Dictionary) -> void:
	for i in d.get("visitadas", []):
		visitadas[int(i)] = true
	var c: Dictionary = d.get("casas", {})
	for i in c:
		if int(i) < edificios.size():
			tocadas[int(i)] = true
			edificios[int(i)].aplicar(c[i])
	for k in d.get("ajenos", {}):
		if k is Vector2i:
			apuntar(k, d["ajenos"][k])


## Las casas del barrio inicial (mapa de texto) estrenan marcos tallados por fuera, un color por casa.
func _vestir_barrio() -> void:
	var pieza: Mesh = Mat.pieza("ventana_tallada")
	if pieza == null:
		return
	var colores := [Color("8fb0b5"), Color("e6d9b8"), Color("5f7a63"), Color("c98f2b"), Color("a8261c")]
	var mallas := []
	for c in colores:
		var m := Malla.new()
		m.malla(pieza, Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 0)), c)
		mallas.append(m.hacer())
	for v in mundo.ventanas.values():
		if v.lados_con_yeso.size() != 1:  # (las que dan a dos cuartos se quedan como estaban)
			continue
		var n := MeshInstance3D.new()
		n.mesh = mallas[absi(hash(Vector2i(v.casilla.x / 14, v.casilla.y / 14))) % mallas.size()]
		if v.lados_con_yeso[0] > 0:
			n.rotation.y = PI  # la talla mira a la calle
		v.dibujo.add_child(n)
		v.marco.visible = false
