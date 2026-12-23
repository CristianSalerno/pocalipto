extends Node3D
## VIDA DEL MAR: gaviotas que se posan y se espantan, peces que saltan, basura que flota y el sonido
## de las olas. Todo se calcula solo cerca del jugador.

const Piezas = preload("res://scripts/3d/mar/piezas_mar.gd")
const Modulos = preload("res://scripts/modulos/modulos.gd")
const GAVIOTAS := 11
const BASURAS := 44

var mundo: Node3D
var costa: RefCounted
var posaderos: Array[Vector3] = []
var _aves: Array[Dictionary] = []
var _basura: Array[Dictionary] = []
var _pez: Node3D
var _t_pez := 4.0
var _pez_en := {}
var _olas: AudioStreamPlayer3D
var _dentro: AudioStreamPlayer
var _casco: AudioStreamPlayer
var _t_grito := 3.0
var _t_orilla := 0.0


func _ready() -> void:
	var r := Modulos.azar(mundo.semilla_mapa, "vida_mar")
	posaderos.shuffle()
	for i in mini(GAVIOTAS, posaderos.size()):
		var n := Piezas.modelo("gaviota_jefa" if i == 0 else "gaviota")
		add_child(n)
		n.position = posaderos[i]
		n.rotation.y = randf() * TAU
		_aves.append({"n": n, "ad": n.find_child("ala_d*", true, false), "ai": n.find_child("ala_i*", true, false),
			"sitio": i, "vuela": false, "k": 0.0, "dura": 1.0, "de": posaderos[i], "a": posaderos[i], "alto": 6.0, "espera": randf_range(5.0, 50.0), "fase": randf() * TAU})
		_plegar(_aves[-1], 0.0)
	# Basura que flota: por el puerto y río arriba
	var puesta := 0
	for intento in 600:
		if puesta >= BASURAS:
			break
		var p := Vector2(r.randf_range(costa.cx - 60, costa.cx + 110), r.randf_range(costa.z_costa - 90, costa.z_costa - 10))
		if puesta % 2 == 1:
			var z: float = r.randf_range(costa.z_costa + 40, costa.z_darsena)
			p = Vector2(costa.rio(z).x + r.randf_range(-9, 9), z)
		if costa.agua(p.x, p.y) < 2.0 or costa.tablero(p.x, p.y) > -INF:
			continue
		var m := Piezas.poner(self, "basura_%d" % (puesta % 3), Vector3(p.x, 0.03, p.y), r.randf() * TAU, 75.0)
		_basura.append({"n": m, "x": p.x, "z": p.y, "f": r.randf() * TAU})
		puesta += 1
	_pez = Piezas.modelo("pez")
	_pez.visible = false
	add_child(_pez)
	_olas = SonidoVivo.crear_emisor(self, &"Ambiente" if AudioServer.get_bus_index(&"Ambiente") >= 0 else &"Pasos", 95.0)
	_olas.stream = SonidoVivo.en_bucle(SonidoVivo.uno("mar/rompiente"))
	_dentro = _fondo("mar/mar_adentro")
	_casco = _fondo("mar/casco")


func _fondo(nombre: String) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	a.bus = _olas.bus
	a.stream = SonidoVivo.en_bucle(SonidoVivo.uno(nombre))
	a.volume_db = -60.0
	add_child(a)
	return a


func _process(delta: float) -> void:
	var p: Vector3 = mundo.jugador.global_position
	if is_instance_valid(mundo.coche_actual):
		p = mundo.coche_actual.global_position
	var agua: Node = mundo.jugador.agua_comp.agua
	var t: float = agua.t if agua else 0.0
	_sonar(p, delta)
	_aves_todas(p, delta, t)
	for b in _basura:
		var n: Node3D = b["n"]
		if absf(b["x"] - p.x) < 70.0 and absf(b["z"] - p.z) < 70.0:
			n.position = Vector3(b["x"] + sin(t * 0.13 + b["f"]) * 1.2, 0.03 + costa.ola(b["x"], b["z"], t), b["z"] + cos(t * 0.1 + b["f"]) * 1.0)
			n.rotation = Vector3(sin(t * 1.1 + b["f"]) * 0.09, b["f"] + t * 0.04, cos(t * 0.9 + b["f"]) * 0.09)
	_peces(p, delta, agua, t)


func _sonar(p: Vector3, delta: float) -> void:
	_t_orilla -= delta
	if _t_orilla > 0.0:
		return
	_t_orilla = 0.2
	var d: float = costa.mar(p.x, p.z)
	var cerca := d > -150.0
	if cerca != _olas.playing:
		_olas.playing = cerca
	if cerca:
		_olas.global_position = Vector3(p.x, 0.5, p.z + d)
	_volumen(_dentro, smoothstep(10.0, 90.0, d) * 0.55)
	var v: Node3D = mundo.coche_actual if is_instance_valid(mundo.coche_actual) else null
	_volumen(_casco, clampf(Vector2(v.vel.x, v.vel.z).length() / 9.0, 0.12, 0.8) if v and v.datos.agua and v.hondo_agua > 0.3 else 0.0)


func _volumen(a: AudioStreamPlayer, k: float) -> void:
	var db := linear_to_db(maxf(k, 0.001))
	a.volume_db = lerpf(a.volume_db, db, 0.25)
	if (a.volume_db > -45.0) != a.playing:
		a.playing = a.volume_db > -45.0


func _aves_todas(p: Vector3, delta: float, t: float) -> void:
	if _aves.is_empty():
		return
	var lejos: bool = absf(p.x - costa.cx) > 260.0 or p.z > costa.z_costa + 220.0
	var noche: bool = SonidoVivo.luz() < 0.25
	_t_grito -= delta
	if _t_grito <= 0.0 and not lejos and not noche:
		_t_grito = randf_range(3.5, 11.0)
		SonidoVivo.emitir("mar/gaviota", _aves.pick_random()["n"].global_position, &"Bichos", -4.0, randf_range(0.92, 1.1), 75.0)
	if lejos:
		return
	for a in _aves:
		var n: Node3D = a["n"]
		if not a["vuela"]:
			a["espera"] -= delta * (0.15 if noche else 1.0)
			var d := n.position.distance_to(p)
			if d < 6.5 or a["espera"] <= 0.0:
				_despegar(a, p, d < 6.5)
			elif int(t * 0.5 + a["fase"]) % 4 == 0:
				n.rotation.y += sin(t * 3.0 + a["fase"]) * 0.4 * delta
			continue
		a["k"] = minf(a["k"] + delta / a["dura"], 1.0)
		var k: float = a["k"]
		var antes := n.position
		var recto: Vector3 = a["de"].lerp(a["a"], smoothstep(0.0, 1.0, k))
		var arco := sin(k * PI)
		var lado: Vector3 = (a["a"] - a["de"]).cross(Vector3.UP).normalized() * arco * a["rodeo"]
		n.position = recto + Vector3(0, arco * a["alto"], 0) + lado
		var dir := n.position - antes
		if Vector2(dir.x, dir.z).length() > 0.001:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-7.0 * delta))
		n.rotation.z = sin(t * 0.8 + a["fase"]) * 0.25 * arco
		var planea := smoothstep(0.25, 0.4, k) * (1.0 - smoothstep(0.75, 0.9, k))
		_plegar(a, 1.0, sin(t * 13.0 + a["fase"]) * lerpf(0.75, 0.08, planea))
		if k >= 1.0:
			a["vuela"] = false
			a["espera"] = randf_range(15.0, 70.0)
			n.rotation.z = 0.0
			_plegar(a, 0.0)


## Alas abiertas (1) o pegadas al cuerpo (0).
func _plegar(a: Dictionary, abiertas: float, bate := 0.0) -> void:
	if a["ad"]:
		a["ad"].rotation.z = -bate if abiertas > 0.5 else -1.35
		a["ad"].scale = Vector3.ONE * (1.0 if abiertas > 0.5 else 0.55)
	if a["ai"]:
		a["ai"].rotation.z = bate if abiertas > 0.5 else 1.35
		a["ai"].scale = Vector3.ONE * (1.0 if abiertas > 0.5 else 0.55)


func _despegar(a: Dictionary, p: Vector3, susto: bool) -> void:
	var ocupados := _aves.map(func(q): return q["sitio"])
	for i in 14:
		var s := randi() % posaderos.size()
		if s in ocupados or posaderos[s].distance_to(p) < 12.0:
			continue
		a["sitio"] = s
		a["de"] = a["n"].position
		a["a"] = posaderos[s]
		var d: float = a["de"].distance_to(a["a"])
		a["rodeo"] = randf_range(-1.0, 1.0) * clampf(d * 0.6 + 8.0, 8.0, 45.0)
		a["alto"] = randf_range(5.0, 16.0)
		a["dura"] = (d + absf(a["rodeo"]) * 1.2 + a["alto"]) / 8.5
		a["k"] = 0.0
		a["vuela"] = true
		SonidoVivo.emitir("mar/aleteo", a["de"], &"Bichos", -4.0 if susto else -10.0, randf_range(0.92, 1.1), 22.0)
		if susto:
			SonidoVivo.emitir("mar/gaviota", a["de"], &"Bichos", -2.0, randf_range(0.95, 1.15), 45.0)
		return
	a["espera"] = 4.0


func _peces(p: Vector3, delta: float, agua: Node, t: float) -> void:
	if not _pez_en.is_empty():
		var k: float = _pez_en["k"] + delta / 0.85
		_pez_en["k"] = k
		var dir: Vector3 = _pez_en["dir"]
		var y: float = _pez_en["y"]
		_pez.position = _pez_en["p"] + dir * 1.5 * k + Vector3(0, y - 0.15 + sin(k * PI) * 0.95, 0)
		_pez.look_at(_pez.position + dir * 1.5 + Vector3(0, cos(k * PI) * 2.9, 0))
		_pez.rotation.z = sin(t * 38.0) * 0.25
		if k >= 1.0:
			_pez.visible = false
			agua.salpicar(_pez.position, 0.75, y)
			_pez_en = {}
		return
	_t_pez -= delta
	if _t_pez > 0.0 or agua == null:
		return
	_t_pez = randf_range(4.0, 11.0)
	for i in 8:
		var q := p + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(6.0, 22.0)
		if costa.agua(q.x, q.z) > 5.0 and costa.tablero(q.x, q.z) == -INF:
			var y: float = 0.03 + costa.ola(q.x, q.z, t)
			_pez_en = {"p": Vector3(q.x, 0, q.z), "dir": Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU), "k": 0.0, "y": y}
			_pez.visible = true
			_pez.position = Vector3(q.x, y - 0.2, q.z)
			agua.salpicar(_pez.position, 0.6, y)
			return
