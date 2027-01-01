class_name Nevada
extends Node3D
## LA NIEVE (MS-06). No crea mallas: mueve unos valores globales y cada superficie se blanquea sola
## (shaders/nieve.gdshaderinc). Lo que hace este archivo:
##   · junta la nieve de la nevada de a poco (nunca de golpe) y la derrite cuando para o llueve
##   · las ZONAS NEVADAS del mundo grande: siempre las mismas para cada partida (salen de la semilla)
##   · dónde hay techo (debajo no nieva), las huellas de personas y las rodadas de ruedas
##   · los copos, y la segunda pasada de los materiales comunes (tejados, veredas, casas)
## La crea y la apaga scripts/modulos/frio.gd (interruptor "frio").

const SE_JUNTA := 1.0 / 150.0  # (por segundo) 2 minutos y medio de nevada fuerte lo tapan todo
const SE_DERRITE := 1.0 / 480.0
const LADO_MAPA := 512
const MUNDO_M := 10240.0
const HUELLAS := 1024  # píxeles; cada uno 5 cm
const PIXEL := 0.05
const TRAMO := 51.2
const ALCANCE := 24.0
const Cobijos = preload("res://scripts/3d/cobijos.gd")  # dónde hay techo: ahí no llueve
const COBIJOS := Cobijos.TAM
const DE_FUERA := ["tierra", "hormigon", "asfalto", "acera", "tejado", "ladrillo", "hierba", "chapa_oxidada", "metal_pintado"]

static var actual: Nevada
static var _negra: ImageTexture
static var _lejos: ImageTexture

var mundo: Node3D
var con := true
var junta := 0.0  # la nieve de la nevada (0..1)
var cayendo := 0.0  # cuánto nieva ahora mismo donde está el jugador (0..1)

var _mapa: Image
var _tex_mapa: ImageTexture
var _esquina := Vector2.ZERO
var _techos: Image
var _tex_techos: ImageTexture
var _cuantos_techos := -1
var _cobijos: Node  # scripts/3d/cobijos.gd: dónde hay techo (el mismo mapa que usa la lluvia)
var _huellas: Image
var _tex_huellas: ImageTexture
var _huellas_sucias := false
var _celda := Vector2i(999999, 999999)
var _fila := 0
var _espera_tex := 0.0
var _pasos := {}  # id → [última posición, lado]
var _ruedas := {}  # id → posición de la última marca
var _espera_techos := 0.0
var _espera_mat := 0.0
var _encima: ShaderMaterial
var _con_nieve := {}  # materiales con la segunda pasada puesta
var _copos: GPUParticles3D
var _mat_copos: ShaderMaterial
var _nieve_vista := -1.0
var _deshielo := Vector4.ZERO


## Los valores globales de los sombreadores (lo llama MundoVivo al arrancar, antes de cargar nada).
static func registrar() -> void:
	var img := Image.create(4, 4, false, Image.FORMAT_R8)
	_negra = ImageTexture.create_from_image(img)
	var l := Image.create(COBIJOS, COBIJOS, false, Image.FORMAT_RF)
	l.fill(Color(-1000, 0, 0))
	_lejos = ImageTexture.create_from_image(l)
	var rs := RenderingServer
	rs.global_shader_parameter_add("nieve", rs.GLOBAL_VAR_TYPE_FLOAT, 0.0)
	rs.global_shader_parameter_add("nieve_mapa", rs.GLOBAL_VAR_TYPE_SAMPLER2D, _negra)
	rs.global_shader_parameter_add("nieve_mapa_caja", rs.GLOBAL_VAR_TYPE_VEC4, Vector4(0, 0, 0.0001, 0))
	rs.global_shader_parameter_add("nieve_techos", rs.GLOBAL_VAR_TYPE_SAMPLER2D, _negra)
	rs.global_shader_parameter_add("nieve_techos_tam", rs.GLOBAL_VAR_TYPE_VEC2, Vector2.ZERO)
	rs.global_shader_parameter_add("nieve_cobijos", rs.GLOBAL_VAR_TYPE_SAMPLER2D, _lejos)
	rs.global_shader_parameter_add("nieve_huellas", rs.GLOBAL_VAR_TYPE_SAMPLER2D, _negra)
	rs.global_shader_parameter_add("nieve_huellas_en", rs.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO)
	rs.global_shader_parameter_add("nieve_deshielo", rs.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO)


## Cuánta nieve hay en un punto (0..1). Bajo techo, nada. Sirve para los pasos, el hielo y el frío.
static func en(p: Vector3) -> float:
	if actual == null or not is_instance_valid(actual) or not actual.con:
		return 0.0
	var k := maxf(actual.junta, actual.zona(p))
	if k > 0.0 and actual._techado(p):
		return 0.0
	var h: Vector4 = actual._deshielo
	if k > 0.0 and h.z > 0.1:
		k *= smoothstep(h.z - h.w, h.z + h.w, Vector2(p.x - h.x, p.z - h.y).length())
	return k


## Hielo para las ruedas: 1 = agarre normal; menos = resbala.
static func agarre(p: Vector3) -> float:
	return lerpf(1.0, 0.24, smoothstep(0.15, 0.85, en(p)))


func preparar(p_mundo: Node3D) -> void:
	mundo = p_mundo
	actual = self
	_hacer_mapa()
	_huellas = Image.create(HUELLAS, HUELLAS, false, Image.FORMAT_R8)
	_tex_huellas = ImageTexture.create_from_image(_huellas)
	_cobijos = Cobijos.de(mundo)
	_encima = ShaderMaterial.new()
	_encima.shader = load("res://shaders/nieve_encima.gdshader")
	_mirar_techos()
	_crear_copos()
	var rs := RenderingServer
	rs.global_shader_parameter_set("nieve_huellas", _tex_huellas)
	rs.global_shader_parameter_set("nieve_cobijos", _cobijos.textura)
	poner(con)


func poner(si: bool) -> void:
	con = si
	var rs := RenderingServer
	rs.global_shader_parameter_set("nieve_mapa", _tex_mapa if si else _negra)
	rs.global_shader_parameter_set("nieve_mapa_caja", Vector4(_esquina.x, _esquina.y, 1.0 / MUNDO_M, 0))
	_nieve_vista = -1.0
	if not si:
		rs.global_shader_parameter_set("nieve", 0.0)
		rs.global_shader_parameter_set("nieve_huellas_en", Vector4.ZERO)
		_copos.emitting = false
		_quitar_encima()


func _exit_tree() -> void:
	if actual == self:
		actual = null
	_quitar_encima()
	var rs := RenderingServer
	rs.global_shader_parameter_set("nieve", 0.0)
	rs.global_shader_parameter_set("nieve_mapa", _negra)
	rs.global_shader_parameter_set("nieve_techos", _negra)
	rs.global_shader_parameter_set("nieve_techos_tam", Vector2.ZERO)
	rs.global_shader_parameter_set("nieve_cobijos", _lejos)
	rs.global_shader_parameter_set("nieve_deshielo", Vector4.ZERO)
	rs.global_shader_parameter_set("nieve_huellas", _negra)
	rs.global_shader_parameter_set("nieve_huellas_en", Vector4.ZERO)


# ---------------------------------------------------------------- zonas nevadas

## Un cuarto del mundo, más o menos, está siempre nevado. Alrededor del pueblo nunca (350 m), y hay una
## zona asegurada a menos de un kilómetro, para que se pueda ir a ver sin cruzar medio mapa.
func _hacer_mapa() -> void:
	var mg: Node = mundo.mundo_grande
	var c: Vector3 = mg.centro if mg else Vector3.ZERO
	_esquina = Vector2(c.x, c.z) - Vector2.ONE * MUNDO_M / 2.0
	var ruido := FastNoiseLite.new()
	ruido.seed = int(mundo.semilla_mapa) + 77
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = 1.0 / 2600.0
	ruido.fractal_octaves = 3
	var rnd := RandomNumberGenerator.new()
	rnd.seed = hash("nieve%d" % int(mundo.semilla_mapa))
	var angulo := rnd.randf() * TAU
	var fija := Vector2(cos(angulo), sin(angulo)) * 900.0
	_mapa = Image.create(LADO_MAPA, LADO_MAPA, false, Image.FORMAT_R8)
	var paso := MUNDO_M / LADO_MAPA
	for y in LADO_MAPA:
		for x in LADO_MAPA:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) * paso - Vector2.ONE * MUNDO_M / 2.0
			var n := ruido.get_noise_2d(p.x, p.y)
			var k := smoothstep(0.16, 0.34, n)
			k = maxf(k, 1.0 - smoothstep(330.0, 520.0, p.distance_to(fija) + n * 160.0))
			k *= smoothstep(330.0, 520.0, p.length())
			_mapa.set_pixel(x, y, Color(k, 0, 0))
	_tex_mapa = ImageTexture.create_from_image(_mapa)


## La zona asegurada (para el mapa, las pruebas y los encargos): su centro en el mundo.
func centro_nevado() -> Vector3:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = hash("nieve%d" % int(mundo.semilla_mapa))
	var a := rnd.randf() * TAU
	var c: Vector3 = mundo.mundo_grande.centro
	return c + Vector3(cos(a), 0, sin(a)) * 900.0


## Lo nevado que está siempre este sitio (0..1), sin contar la nevada de hoy.
func zona(p: Vector3) -> float:
	if _mapa == null:
		return 0.0
	var u := (Vector2(p.x, p.z) - _esquina) / MUNDO_M * LADO_MAPA - Vector2(0.5, 0.5)
	if u.x < 0.0 or u.y < 0.0 or u.x >= LADO_MAPA - 1 or u.y >= LADO_MAPA - 1:
		return 0.0
	var i := Vector2i(u)
	var f := u - Vector2(i)
	var arriba := lerpf(_mapa.get_pixel(i.x, i.y).r, _mapa.get_pixel(i.x + 1, i.y).r, f.x)
	var abajo := lerpf(_mapa.get_pixel(i.x, i.y + 1).r, _mapa.get_pixel(i.x + 1, i.y + 1).r, f.x)
	return lerpf(arriba, abajo, f.y)


# ---------------------------------------------------------------- techos

func _techado(p: Vector3) -> bool:
	var c := Vector2i(floori(p.x), floori(p.z))
	if _techos and c.x >= 0 and c.y >= 0 and c.x < _techos.get_width() and c.y < _techos.get_height():
		if p.y < 2.35 and _techos.get_pixel(c.x, c.y).r > 0.5:
			return true
	return p.y < _cobijos.alto(p)


func _mirar_techos() -> void:
	var cuantos := 0
	var lista := get_tree().get_nodes_in_group("techos")
	for t in lista:
		cuantos += t.casillas.size()
	if cuantos == _cuantos_techos:
		return
	_cuantos_techos = cuantos
	var tam: Vector2i = mundo.tamano_mapa
	tam = Vector2i(maxi(tam.x, 1), maxi(tam.y, 1))
	_techos = Image.create(tam.x, tam.y, false, Image.FORMAT_R8)
	for t in lista:
		for c in t.casillas:
			if c.x >= 0 and c.y >= 0 and c.x < tam.x and c.y < tam.y:
				_techos.set_pixel(c.x, c.y, Color.WHITE)
	_tex_techos = ImageTexture.create_from_image(_techos)
	RenderingServer.global_shader_parameter_set("nieve_techos", _tex_techos)
	RenderingServer.global_shader_parameter_set("nieve_techos_tam", Vector2(tam))
	if _copos:
		(_copos.process_material as ShaderMaterial).set_shader_parameter("techos", _tex_techos)


## Alrededor del pozo de la planta la nieve se derrite (MS-10).
func _mirar_planta(j: Vector3) -> void:
	var planta: Node = mundo.modulo("planta")
	if planta and planta.recinto and planta.sitio.distance_to(j) < 200.0:
		_poner_deshielo(planta.recinto.deshielo())
	else:
		_poner_deshielo(Vector4.ZERO)


func _poner_deshielo(d: Vector4) -> void:
	if not d.is_equal_approx(_deshielo):
		_deshielo = d
		RenderingServer.global_shader_parameter_set("nieve_deshielo", d)


# ---------------------------------------------------------------- cada fotograma

func _process(delta: float) -> void:
	if mundo == null or not con or mundo.clima == null or mundo.jugador == null:
		return
	var j: Vector3 = mundo.jugador.global_position
	var nevando: float = mundo.clima.valor("nieve")
	var lluvia: float = mundo.clima.valor("lluvia")
	if nevando > 0.02:
		junta = move_toward(junta, 1.0, delta * SE_JUNTA * nevando)
	else:
		junta = move_toward(junta, 0.0, delta * SE_DERRITE * (1.0 + lluvia * 3.0))
	junta = maxf(junta, Decreto.numero("nieve", 0.0))  # (Invierno Eterno)
	if absf(junta - _nieve_vista) > 0.002 or (junta == 0.0) != (_nieve_vista == 0.0):
		_nieve_vista = junta
		RenderingServer.global_shader_parameter_set("nieve", junta)
	_espera_techos -= delta
	if _espera_techos <= 0.0:
		_espera_techos = 5.0
		_mirar_techos()
	var zona_j := zona(j)
	var hay := maxf(junta, zona_j)
	if hay > 0.01 or nevando > 0.02:
		_cobijos.hace_falta = true
		_mirar_planta(j)
	# La segunda pasada de los materiales comunes, solo mientras se ve nieve por aquí
	var cerca_nevado := hay > 0.01
	if not cerca_nevado:
		# (31/12) Desde arriba no se ve ni a 60 m: la segunda pasada no se dibuja si la nieve está a más de 110
		# (y una vez puesta, no se quita hasta estar lejos de verdad: ponerla y sacarla es lo que cuesta)
		var m := 300.0 if mundo.primera_persona or mundo.coche_actual or not _con_nieve.is_empty() or not Ajustes.con_ahorro("mirar_por_turnos") else 110.0
		for d in [Vector3(m, 0, 0), Vector3(-m, 0, 0), Vector3(0, 0, m), Vector3(0, 0, -m)]:
			if zona(j + d) > 0.01:
				cerca_nevado = true
	_se_ve_nieve = cerca_nevado
	_espera_mat -= delta
	if _precalentando:
		pass
	elif cerca_nevado and _espera_mat <= 0.0:
		_espera_mat = 6.0
		_poner_encima()
	elif not cerca_nevado and not _con_nieve.is_empty():
		_quitar_encima()
	if not _por_cambiar.is_empty() and _pila_techos.is_empty() and _pila_campo.is_empty():
		_cambiar_todos()
	_mover_huellas(delta, j, hay, nevando)
	_mover_copos(j, maxf(nevando, zona_j * 0.16))


# ---------------------------------------------------------------- materiales comunes

var _se_ve_nieve := false

func _poner_encima() -> void:
	var Atrezo = load("res://scripts/3d/atrezo.gd")
	for clave: String in Atrezo._materiales:
		for nombre in DE_FUERA:
			if clave.begins_with(nombre + "_"):
				_encimar(Atrezo._materiales[clave])
	# (31/12: todo junto eran 45 ms de golpe cada 4 segundos; ahora va por pedacitos en Reparto)
	if not _pila_techos.is_empty() or not _pila_campo.is_empty():
		return  # todavía va por la vuelta anterior
	_pila_techos.assign(get_tree().get_nodes_in_group("techos"))  # los tejados del pueblo llevan su propia copia
	Reparto.encargar(_seguir_encimando, Reparto.NORMAL + 0.5)
	var mg: Node = mundo.mundo_grande
	if mg == null:
		return
	for v in ["_mat_suelo", "_mat_asfalto", "_mat_teja"]:
		_encimar(mg.get(v))
	_pila_campo.assign(mg.get_children())


var _pila_techos := []  # nodos que falta mirar (piezas sueltas de los techos y casas)
var _pila_campo := []  # lo mismo en el campo (solo piezas repetidas)

## Sigue poniendo nieve donde quedó la vuelta anterior, hasta 0,7 ms por fotograma.
func _seguir_encimando() -> void:
	var t0 := Time.get_ticks_usec()
	while not _pila_techos.is_empty() or not _pila_campo.is_empty():
		if not _se_ve_nieve:
			_pila_techos.clear()
			_pila_campo.clear()
			return
		var de_techos := not _pila_techos.is_empty()
		var pila := _pila_techos if de_techos else _pila_campo
		var n = pila.pop_back()
		if not is_instance_valid(n):
			continue
		pila.append_array(n.get_children())
		if de_techos and n is MeshInstance3D:
			_encimar(n.material_override)
			if n.mesh:
				for i in n.mesh.get_surface_count():
					_encimar(n.get_active_material(i))
		elif not de_techos and n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
			for i in n.multimesh.mesh.get_surface_count():
				_encimar(n.multimesh.mesh.surface_get_material(i))
		if Time.get_ticks_usec() - t0 > 700 and Reparto.activo() and not _precalentando:
			Reparto.encargar(_seguir_encimando, Reparto.NORMAL + 0.5)
			return


var _precalentando := false

## Con la pantalla de carga delante, todos los materiales con su nieve puesta: así la tarjeta prepara cada
## combinación. Antes se preparaban al llegar a la primera nieve: 70-100 ms de tirón, dos o tres veces.
func precalentar(si: bool) -> void:
	_precalentando = si
	if not con or _encima == null:
		return
	if si:
		_se_ve_nieve = true
		_poner_encima()
		_seguir_encimando()
	# (al terminar no se quita aquí: si no hay nieve cerca la saca _process en el primer fotograma, todavía tapado)


func _encimar(m) -> void:
	if not (m is StandardMaterial3D) or m.has_meta("es_pelado") or _con_nieve.has(m) or m.next_pass != null:
		return
	if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or m.emission_enabled:
		return
	_con_nieve[m] = true
	if _precalentando or not Reparto.activo():
		m.next_pass = _encima
	else:
		_por_cambiar.append(m)


## (31/12) Al cambiarle algo a un material, Godot rehace TODAS las piezas del mundo que lo usan: con los
## compartidos son 30-90 ms. De a uno por fotograma sale peor (cada pieza se rehace varias veces: probado), así
## que se juntan mientras se recorre el mundo y se cambian todos en un solo fotograma, al terminar la vuelta.
var _por_cambiar := []

func _cambiar_todos() -> void:
	for m: Material in _por_cambiar:
		if _con_nieve.has(m) and m.next_pass == null:
			m.next_pass = _encima
	_por_cambiar.clear()


func _quitar_encima() -> void:
	_por_cambiar.clear()
	for m in _con_nieve:
		if m.next_pass == _encima:
			m.next_pass = null
	_con_nieve.clear()


# ---------------------------------------------------------------- huellas y rodadas

func _mover_huellas(delta: float, j: Vector3, hay: float, nevando: float) -> void:
	if hay < 0.08 or mundo.jugador.suelo_y < -1.0:
		RenderingServer.global_shader_parameter_set("nieve_huellas_en", Vector4.ZERO)
		return
	RenderingServer.global_shader_parameter_set("nieve_huellas_en", Vector4(j.x, j.z, ALCANCE, 1.0))
	_limpiar_lo_nuevo(j)
	# Personas
	_pisar(mundo.jugador, j)
	for grupo in ["enemigos", "supervivientes", "jugadores_remotos"]:
		for e in get_tree().get_nodes_in_group(grupo):
			if e is Node3D and (e as Node3D).visible:
				_pisar(e, j)
	# Ruedas
	for v in get_tree().get_nodes_in_group("vehiculos"):
		var medio: float = v.get("medio_ancho") if v.get("medio_ancho") != null else 0.8
		var bat: float = (v.get("batalla") if v.get("batalla") != null else 2.5) / 2.0
		if v.get("datos") is Dictionary and v.datos.get("agua", false):
			continue
		_rodar(v, j, [Vector2(-medio + 0.14, -bat), Vector2(medio - 0.14, -bat), Vector2(-medio + 0.14, bat), Vector2(medio - 0.14, bat)], 2)
	for b in get_tree().get_nodes_in_group("bicis"):
		_rodar(b, j, [Vector2(0, -0.52), Vector2(0, 0.52)], 1)
	# Mientras nieva, las huellas se van tapando (unas filas por fotograma)
	if nevando > 0.05:
		for n in 3:
			_fila = (_fila + 1) % HUELLAS
			for x in HUELLAS:
				var c := _huellas.get_pixel(x, _fila).r
				if c > 0.0:
					_huellas.set_pixel(x, _fila, Color(maxf(c - 0.03 * nevando, 0.0), 0, 0))
					_huellas_sucias = true
	_espera_tex -= delta
	if _huellas_sucias and _espera_tex <= 0.0:
		_espera_tex = 0.12
		_huellas_sucias = false
		_tex_huellas.update(_huellas)
	if _pasos.size() > 200:
		_pasos.clear()
	if _ruedas.size() > 60:
		_ruedas.clear()


## La imagen se repite cada 51,2 m: lo que entra por un borde al caminar se limpia antes de usarse.
func _limpiar_lo_nuevo(j: Vector3) -> void:
	var c := Vector2i(floori(j.x / 1.6), floori(j.z / 1.6))  # (de a 32 píxeles)
	if c == _celda:
		return
	var salto := c - _celda
	if maxi(absi(salto.x), absi(salto.y)) > 12:
		_huellas.fill(Color.BLACK)
	else:
		for i in absi(salto.x):
			var x := (c.x + (16 - i if salto.x > 0 else i - 16))
			_huellas.fill_rect(Rect2i(posmod(x, 32) * 32, 0, 32, HUELLAS), Color.BLACK)
		for i in absi(salto.y):
			var y := (c.y + (16 - i if salto.y > 0 else i - 16))
			_huellas.fill_rect(Rect2i(0, posmod(y, 32) * 32, HUELLAS, 32), Color.BLACK)
	_celda = c
	_huellas_sucias = true


func _cerca(p: Vector3, j: Vector3) -> bool:
	return absf(p.x - j.x) < ALCANCE - 1.0 and absf(p.z - j.z) < ALCANCE - 1.0


func _pisar(quien: Node3D, j: Vector3) -> void:
	var p := quien.global_position
	if not _cerca(p, j) or quien.get("vehiculo") != null and quien.get("vehiculo") is Node:
		return
	var id := quien.get_instance_id()
	if not _pasos.has(id):
		_pasos[id] = [p, 1.0]
		return
	var d: Array = _pasos[id]
	var va := p - (d[0] as Vector3)
	va.y = 0.0
	if va.length() > 3.0:
		d[0] = p
		return
	if va.length() < 0.62:
		return
	d[0] = p
	d[1] = -d[1]
	if en(p) < 0.12:
		return
	var dir := Vector2(va.x, va.z).normalized()
	var lado := Vector2(-dir.y, dir.x) * 0.11 * float(d[1])
	_marca_pie(Vector2(p.x, p.z) + lado, dir)


func _marca_pie(c: Vector2, dir: Vector2) -> void:
	var otro := Vector2(-dir.y, dir.x)
	for a in range(-3, 4):
		var ancho := 1.0 if a == -3 or a == 3 or a == 0 else 1.5
		for b in range(-1, 2):
			if absf(b) <= ancho:
				_hundir(c + dir * a * 0.045 + otro * b * 0.045, 0.6 if a == 0 else 0.95)


func _rodar(v: Node3D, j: Vector3, puntos: Array, gordo: int) -> void:
	if not _cerca(v.global_position, j):
		return
	var id := v.get_instance_id()
	var antes = _ruedas.get(id)
	var ahora := v.global_transform
	if antes == null or (antes as Transform3D).origin.distance_to(ahora.origin) > 4.0:
		_ruedas[id] = ahora
		return
	var largo := (antes as Transform3D).origin.distance_to(ahora.origin)
	if largo < 0.05:
		return
	_ruedas[id] = ahora
	if en(ahora.origin + Vector3.UP * 0.1) < 0.12:
		return
	var tramos := ceili(largo / 0.045)
	var lado := Vector2(ahora.basis.x.x, ahora.basis.x.z).normalized()
	for q: Vector2 in puntos:
		var a: Vector3 = (antes as Transform3D) * Vector3(q.x, 0, q.y)
		var b: Vector3 = ahora * Vector3(q.x, 0, q.y)
		for i in tramos:
			var p := a.lerp(b, float(i) / tramos)
			for g in range(-gordo, gordo + 1):
				_hundir(Vector2(p.x, p.z) + lado * g * 0.045, 0.85 if absi(g) < gordo or gordo == 1 and g == 0 else 0.45)


func _hundir(p: Vector2, cuanto: float) -> void:
	var x := posmod(floori(p.x / PIXEL), HUELLAS)
	var y := posmod(floori(p.y / PIXEL), HUELLAS)
	if _huellas.get_pixel(x, y).r < cuanto:
		_huellas.set_pixel(x, y, Color(cuanto, 0, 0))
		_huellas_sucias = true


# ---------------------------------------------------------------- copos

func _crear_copos() -> void:
	_copos = GPUParticles3D.new()
	_copos.amount = 15000 if Ajustes.calidad_alta else 5000
	_copos.lifetime = 4.5
	_copos.preprocess = 0.0
	_copos.visibility_aabb = AABB(Vector3(-24, -14, -24), Vector3(48, 24, 48))
	_copos.local_coords = false
	_copos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var proceso := ShaderMaterial.new()
	proceso.shader = load("res://shaders/copos.gdshader")
	proceso.set_shader_parameter("tam_mapa", Vector2(mundo.tamano_mapa))
	proceso.set_shader_parameter("cobijos", _cobijos.textura)
	if _tex_techos:
		proceso.set_shader_parameter("techos", _tex_techos)
	_copos.process_material = proceso
	_mat_copos = ShaderMaterial.new()
	_mat_copos.shader = load("res://shaders/copo.gdshader")
	var copo := QuadMesh.new()
	copo.size = Vector2(0.065, 0.065)
	copo.material = _mat_copos
	_copos.draw_pass_1 = copo
	_copos.emitting = false
	add_child(_copos)


func _mover_copos(j: Vector3, cuanto: float) -> void:
	cayendo = cuanto
	_copos.emitting = cuanto > 0.02 and mundo.jugador.suelo_y > -1.0
	if not _copos.emitting:
		return
	_copos.amount_ratio = clampf(cuanto, 0.03, 1.0)
	var fuerza: float = mundo.clima.valor("viento")
	var giro := Time.get_ticks_msec() / 1000.0 * 0.01
	var soplo := Vector3(cos(giro) + 0.3, 0.0, sin(giro) * 0.6 + 0.4).normalized() * lerpf(0.4, 8.0, fuerza * fuerza)
	var proceso := _copos.process_material as ShaderMaterial
	proceso.set_shader_parameter("viento", soplo)
	proceso.set_shader_parameter("piso", j.y)
	var v := Vector3.ZERO
	var coche = mundo.coche_actual
	if coche and "vel" in coche:
		v = coche.vel
	_copos.global_position = j + Vector3(0, 5.0, 0) + v * 1.2
	var dia: float = clampf(mundo.reloj.luz_del_dia(), 0.0, 1.0)
	_mat_copos.set_shader_parameter("base", lerpf(0.012, 0.62, dia) + mundo.clima.destello * 0.6)
