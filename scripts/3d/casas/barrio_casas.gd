extends Node3D
## UN BARRIO NUEVO: calles, plaza, vallas, huertas y monumentos según el plano de datos/barrios.gd.
## Todo lo repetido va en MultiMesh, y las calles en una sola malla.

const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")
const Malla = preload("res://scripts/3d/casas/malla_casa.gd")
const Obra = preload("res://scripts/3d/casas/obra_casa.gd")
const CAPA_SOLO_JUGADOR := 4
## Lo que choca de cada pieza: [centro, tamaño]
const CHOQUES := {
	"farola": [[Vector3(0, 2, 0), Vector3(0.24, 4, 0.24)]], "banco": [[Vector3(0, 0.25, 0), Vector3(1.8, 0.5, 0.5)]],
	"buzones": [[Vector3(0, 0.7, 0), Vector3(1.5, 1.4, 0.3)]], "tablon": [[Vector3(0, 1.0, 0), Vector3(1.9, 2.0, 0.2)]],
	"bomba": [[Vector3(0, 0.6, 0), Vector3(0.6, 1.2, 0.6)]], "letrina": [[Vector3(0, 1.1, 0), Vector3(1.2, 2.2, 1.2)]],
	"estatua": [[Vector3(0, 1.0, 0), Vector3(3.4, 2.0, 3.4)], [Vector3(0, 4, 0), Vector3(1.4, 5, 1.2)]],
	"cohete": [[Vector3(0, 0.6, 0), Vector3(5.0, 1.2, 5.0)], [Vector3(0, 5, 0), Vector3(1.8, 9, 1.8)]],
	"tractor": [[Vector3(0, 0.9, 0), Vector3(3.0, 1.8, 4.6)], [Vector3(0, 2.6, 0), Vector3(1.8, 1.8, 3.4)]],
	"busto": [[Vector3(0, 1.2, 0), Vector3(1.0, 2.4, 1.0)]],
	"fuente": [[Vector3(0, 0.3, 0), Vector3(6.2, 0.6, 2.6)], [Vector3(0, 0.3, 0), Vector3(2.6, 0.6, 6.2)], [Vector3(0, 0.3, 0), Vector3(4.8, 0.6, 4.8)], [Vector3(0, 1.4, 0), Vector3(1.0, 2.8, 1.0)]],
	"mosaico": [[Vector3(0, 2.0, 0), Vector3(8.2, 4.0, 0.5)]],
	"arco": [[Vector3(-3.6, 2.5, 0), Vector3(0.9, 5, 0.9)], [Vector3(3.6, 2.5, 0), Vector3(0.9, 5, 0.9)]],
	"tendedero": [[Vector3(-2, 1, 0), Vector3(0.14, 2, 0.14)], [Vector3(2, 1, 0), Vector3(0.14, 2, 0.14)]],
	"alfombrero": [[Vector3(0, 0.9, 0), Vector3(2.2, 1.8, 0.14)]], "columpio": [[Vector3(-1.5, 1, 0), Vector3(0.14, 2, 1.4)], [Vector3(1.5, 1, 0), Vector3(0.14, 2, 1.4)]],
	"cohete_juego": [[Vector3(0, 1.5, 0), Vector3(1.4, 3, 1.4)]], "pacas": [[Vector3(0, 0.6, 0), Vector3(2.2, 1.2, 1.6)]], "lena": [[Vector3(0, 0.5, 0), Vector3(2.0, 1.0, 0.5)]],
}
const Vestidor = preload("res://scripts/3d/pueblos/vestir_barrio.gd")
const DatosPueblos = preload("res://datos/pueblos.gd")
const DatosLugares = preload("res://datos/barrios_lugares.gd")
const LEJOS := ["estatua", "cohete", "tractor", "arco", "mosaico"]  # se ven desde muy lejos

var modulo: Node3D
var clave := ""
var plano: Dictionary
var azar: RandomNumberGenerator
var vallas := {}  # casillas del mundo con valla (los infectados trepan)
var fuentes: Array[Vector3] = []
var lamparas: Array[Vector3] = []
var _sitios := {}  # pieza -> [Transform3D]
var _choques: Array = []
var _choques_valla: Array = []
var _manto := Manto.new()  # todo el suelo del barrio
var _tierra: Array = []  # tramos anchos (calles)
var _sendas: Array = []
var _huecos: Array = []  # tramos de x sin valla en la calle: entradas de los garages [[x0, x1]]
var vestidor: RefCounted  # scripts/3d/pueblos/vestir_barrio.gd: garages y trastos


func poner(pieza: String, x: float, z: float, giro := 0.0, y := 0.0, esc := 1.0) -> void:
	var t := Transform3D(Basis(Vector3.UP, deg_to_rad(giro)).scaled(Vector3.ONE * esc), Vector3(x, y, z))
	if not _sitios.has(pieza):
		_sitios[pieza] = []
	_sitios[pieza].append(t)
	for c in CHOQUES.get(pieza, DatosPueblos.CHOQUES.get(pieza, DatosLugares.CHOQUES.get(pieza, []))):
		_choques.append([t * Transform3D(Basis(), c[0]), c[1]])
	if pieza == "fuente":
		fuentes.append(Vector3(x, 0, z))
	if pieza == "farola":
		lamparas.append(t * Vector3(0, 4.3, 0.9))


## Valla de tablas de a hasta b (en línea recta sobre x o z). Faltan algunos trozos.
func valla(a: Vector2, b: Vector2, faltan := 0.07) -> void:
	var largo := a.distance_to(b)
	if largo < 0.5:
		return
	var n := maxi(1, roundi(largo / 2.0))
	var d := (b - a) / n
	var giro := rad_to_deg(atan2(-d.y, d.x))
	for i in n:
		if azar.randf() < faltan:
			continue
		var p := "valla" if azar.randf() < 0.75 else "valla_rota"
		var de := a + d * i
		var hasta := a + d * (i + 1)
		if a.y == b.y:  # la entrada del garage corta la valla de la calle
			for h in _huecos:
				if de.x < h[1] and hasta.x > h[0]:
					if h[0] - de.x > hasta.x - h[1]:
						hasta.x = h[0]
					else:
						de.x = h[1]
		if hasta.x - de.x < 0.35 and a.y == b.y:
			continue
		var tramo := hasta - de
		var c := (de + hasta) / 2.0
		var t := Transform3D(Basis(Vector3.UP, deg_to_rad(giro)).scaled_local(Vector3(tramo.length() / 2.0, 1, 1)), Vector3(c.x, 0, c.y))
		if not _sitios.has(p):
			_sitios[p] = []
		_sitios[p].append(t)
		_choques_valla.append([Transform3D(Basis(Vector3.UP, deg_to_rad(giro)), Vector3(c.x, 0.55, c.y)), Vector3(tramo.length(), 1.1, 0.12)])
		for k in 3:
			var q := de + tramo * (k / 2.0)
			vallas[Vector2i(floori(position.x + q.x), floori(position.z + q.y))] = true


func levantar(p_modulo: Node3D, p_clave: String, p_plano: Dictionary, p_azar: RandomNumberGenerator) -> void:
	modulo = p_modulo
	clave = p_clave
	plano = p_plano
	azar = p_azar
	name = "Barrio_" + clave
	if plano.has("recorte"):
		var c: Rect2 = plano["recorte"]
		_manto.recorte = Rect2(c.position + Vector2(position.x, position.z), c.size)
	var pueblos: Node = modulo.mundo.modulo("pueblos")
	if pueblos:
		vestidor = Vestidor.new(self, pueblos, clave)
	for c in plano["casas"]:
		modulo.levantar_casa(c[0], Vector2i(roundi(position.x + c[1]), roundi(position.z + c[2])), c[3])
	for q in plano["parcelas"]:
		_parcela(q)
	for q in plano["plazas"]:
		_plaza(Rect2(q[0], q[1], q[2], q[3]))
	for c in plano["calles"]:
		_calle(c)
	for v in plano.get("vias", []):  # [x0, x1, z]: vía de tren, de 10 en 10 m
		var x: float = v[0] + 5.0
		while x < v[1]:
			poner("via", x, v[2])
			x += 10.0
	if plano.has("muros"):
		_muros(plano["muros"])
	for p in plano["piezas"]:
		poner(p[0], p[1], p[2], p[3])
	if vestidor:
		vestidor.barrio(plano, plano.get("vestido", plano.get("pueblo", DatosPueblos.BARRIOS.get(clave, {}))))
	terminar()


## Calles, veredas, plazas y sendas van en una sola capa que se funde con el campo (scripts/3d/suelos/manto.gd).
func _calle(c: Array) -> void:
	var aqui := Vector2(position.x, position.z)
	var a := Vector2(c[1], c[2]) + aqui
	var b := Vector2(c[3], c[4]) + aqui
	if c[0] == "tierra":
		_manto.tramo(Manto.TIERRA, a, b, c[5] / 2.0)
	else:
		_manto.calle(a, b, c[5] / 2.0)


func _plaza(r: Rect2) -> void:
	# Un corazón firme y, alrededor, una orla que entra y sale: baldosas sueltas, nunca un borde recto
	var suelo := Rect2(r.position + Vector2(position.x, position.z), r.size)
	_manto.rect(Manto.BALDOSA, suelo.grow(-1.6), 4.0)
	_manto.orla(Manto.BALDOSA, suelo.grow(-1.4), 1.9)


## Un trozo de suelo pedido por su nombre, en metros del barrio ("asfalto", "baldosa", "hormigon" o "tierra").
func _losa(mat: String, r: Rect2, _y := 0.0, _color := Color.WHITE) -> void:
	var cual: int = {"asfalto": Manto.ASFALTO, "baldosa": Manto.BALDOSA, "hormigon": Manto.HORMIGON}.get(mat, Manto.TIERRA)
	_manto.rect(cual, Rect2(r.position + Vector2(position.x, position.z), r.size), 1.0)


## Terreno de una casa: valla con portillo, caminito a la puerta, huerta detrás y sus trastos.
func _parcela(q: Array) -> void:
	var r := Rect2(q[1], q[2], q[3], q[4])
	var norte: bool = q[5] == "n"
	var tam: Vector2i = modulo.tamano(q[0])
	var hx := roundi(r.position.x + (r.size.x - tam.x) / 2.0 + azar.randi_range(-1, 1))
	var hz := roundi(r.end.y - 7 - tam.y) if norte else roundi(r.position.y + 7)
	var casa: Node3D = modulo.levantar_casa(q[0], Vector2i(roundi(position.x) + hx, roundi(position.z) + hz), 0 if norte else 2)
	var frente := r.end.y if norte else r.position.y
	var fondo := r.position.y if norte else r.end.y
	var hacia := 1.0 if norte else -1.0  # de la casa a la calle
	var porton := []
	for p in casa.obra.puertas:
		if p["fuera"] and p["lado"] == "s":
			var g: Vector3 = casa.transform * p["pos"] - position
			porton.append(g.x)
			_sendas.append([Vector2(g.x + position.x, g.z + position.z + hacia * 1.2), Vector2(g.x + position.x, frente + position.z + hacia * 1.6)])
	porton.sort()
	var rc := Rect2(hx, hz, tam.x, tam.y)
	_huecos = vestidor.garage_de(r, rc, frente, hacia) if vestidor else []
	var garage_este: bool = not _huecos.is_empty() and _huecos[0][0] > rc.get_center().x
	var x := r.position.x
	for g in porton:
		valla(Vector2(x, frente), Vector2(g - 0.8, frente))
		x = g + 0.8
	valla(Vector2(x, frente), Vector2(r.end.x, frente))
	_huecos = []
	valla(Vector2(r.position.x, frente), Vector2(r.position.x, fondo))
	valla(Vector2(r.end.x, frente), Vector2(r.end.x, fondo))
	valla(Vector2(r.position.x, fondo), Vector2(r.end.x, fondo), 0.2)
	# huerta
	var atras := hz if norte else hz + tam.y
	var libre := absf(atras - fondo)
	var filas := clampi(floori((libre - 4.0) / 1.2), 0, 5)
	for i in filas:
		var z := fondo + hacia * (1.8 + i * 1.2)
		var gx := r.position.x + 3.0
		while gx < r.position.x + r.size.x * 0.62:
			var fila := "huerta" if azar.randf() < 0.6 else "huerta_seca"
			var vuelta := 0.0 if azar.randf() < 0.5 else 180.0
			if vestidor == null or vestidor.cabe(Rect2(gx - 1.0, z - 0.6, 2.0, 1.2)):
				poner(fila, gx, z, vuelta)
				if vestidor:
					vestidor.ocupar(Rect2(gx - 1.0, z - 0.6, 2.0, 1.2))
			gx += 2.0
	if filas > 0:  # la tierra removida de la huerta
		var h0 := fondo + hacia * 1.0
		_losa("tierra", Rect2(r.position.x + 1.8, minf(h0, h0 + hacia * filas * 1.2), r.size.x * 0.62, filas * 1.2 + 0.6))
	poner("letrina", r.end.x - 2.0, fondo + hacia * 2.2, 0.0 if norte else 180.0)
	poner("lena", hx + tam.x + 0.5 if hx + tam.x + 2.0 < r.end.x and not garage_este else hx - 0.6, hz + tam.y / 2.0, 90)
	if azar.randf() < 0.6:
		poner("tendedero", r.end.x - 4.5, fondo + hacia * 5.5, azar.randf_range(-15, 15))
	poner("banco", porton[0] + 2.4, frente + hacia * 0.8, 0.0 if norte else 180.0)
	if azar.randf() < 0.5:
		var bx := r.position.x + 1.6
		if vestidor and not vestidor.cabe(Rect2(bx - 0.5, frente - hacia * 2.5 - 0.5, 1, 1)):
			bx = r.end.x - 1.6
		poner("bomba", bx, frente - hacia * 2.5, azar.randf_range(0, 360))
		if vestidor:
			vestidor.ocupar(Rect2(bx - 0.6, frente - hacia * 2.5 - 0.6, 1.2, 1.2))
	if vestidor:
		vestidor.ocupar(Rect2(r.end.x - 2.8, fondo + hacia * 2.2 - 1.2, 1.6, 2.4))  # letrina
		vestidor.ocupar(Rect2(r.end.x - 6.8, fondo + hacia * 5.5 - 0.9, 4.6, 1.8))  # tendedero
		vestidor.ocupar(Rect2(hx + tam.x if not garage_este else hx - 1.1, hz + tam.y / 2.0 - 1.1, 1.1, 2.2))  # leña
		vestidor.ocupar(Rect2(porton[0] + 1.4, frente + hacia * 0.8 - 0.4, 2.0, 0.8))  # banco
		var todas: Array = []
		for p in casa.obra.puertas:
			if p["fuera"]:
				var g: Vector3 = casa.transform * p["pos"] - position
				todas.append(Vector2(g.x, g.z))
		vestidor.parcela(r, rc, frente, hacia, porton, todas)


## Muro de placas de hormigón (cuartel, prisión): postes, placas algo torcidas, alambre de espino y musgo al pie.
func _muros(lista: Array) -> void:
	var m := Malla.new()
	for q in lista:
		var a := Vector2(q[0], q[1])
		var b := Vector2(q[2], q[3])
		var largo := a.distance_to(b)
		var n := maxi(1, roundi(largo / 3.0))
		var u := (b - a) / largo
		var base := Basis(Vector3.UP, -u.angle())
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			m.caja("hormigon", Vector3(p.x, 1.55, p.y), Vector3(0.24, 3.1, 0.24), Color(0.62, 0.6, 0.56), true, base)
			m.caja("oxido", Vector3(p.x, 3.35, p.y), Vector3(0.05, 0.6, 0.05), Color(0.4, 0.3, 0.25), true, base)
			if i == n:
				break
			var c := a.lerp(b, (i + 0.5) / n)
			var tono := azar.randf_range(0.62, 0.82)
			m.caja("hormigon", Vector3(c.x, 1.4 + azar.randf_range(-0.04, 0.04), c.y), Vector3(largo / n, 2.8, 0.14), Color(tono, tono * 0.98, tono * 0.92), true, base * Basis(Vector3.RIGHT, azar.randf_range(-0.02, 0.02)))
			if azar.randf() < 0.3:
				m.malla(Mat.pieza("musgo"), Transform3D(base, Vector3(c.x, 0, c.y) + base * Vector3(0, 0, 0.08)))
			if azar.randf() < 0.1:
				m.malla(Mat.pieza("pintada_%d" % azar.randi_range(1, 5)), Transform3D(base, Vector3(c.x, 0, c.y) + base * Vector3(0, 0, 0.09)))
		for k in 3:
			var medio := (a + b) / 2.0
			m.caja("oxido", Vector3(medio.x, 3.2 + k * 0.17, medio.y), Vector3(largo, 0.03, 0.03), Color(0.35, 0.28, 0.24), false, base)
		_choques.append([Transform3D(base, Vector3((a.x + b.x) / 2.0, 1.7, (a.y + b.y) / 2.0)), Vector3(largo, 3.4, 0.26)])
	var n := MeshInstance3D.new()
	n.name = "Muros"
	n.mesh = m.hacer()
	n.visibility_range_end = 420.0
	add_child(n)


## Junta todo en pocas mallas.
func terminar() -> void:
	for t in _tierra:
		_manto.tramo(Manto.TIERRA, t[0], t[1], 3.0)
	for t in _sendas:
		_manto.tramo(Manto.TIERRA, t[0], t[1], 0.75)
	_manto.parametros = {"rodada": 1.75}
	if modulo.mantos_en_hilos:
		_manto.tender_en_hilo(self, 0.02, Mat.mat("hormigon"))
	else:
		_manto.tender(self, 0.02)
		Manto.cordones(self, _manto.bordes_de_calles(), 0.02, Mat.mat("hormigon"))
	for p in _sitios:
		var malla := Mat.pieza(p)
		if malla == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = malla
		mm.instance_count = _sitios[p].size()
		for i in _sitios[p].size():
			mm.set_instance_transform(i, _sitios[p][i])
		var n := MultiMeshInstance3D.new()
		n.name = "P_" + p
		n.multimesh = mm
		n.visibility_range_end = 700.0 if p in LEJOS or p in DatosLugares.LEJOS else 190.0
		add_child(n)
	_cuerpo(_choques, 1, false)
	_cuerpo(_choques_valla, CAPA_SOLO_JUGADOR, true)
	_sitios = {}
	_manto = Manto.new()


func _cuerpo(l: Array, capa: int, es_valla: bool) -> void:
	if l.is_empty():
		return
	var c := StaticBody3D.new()
	c.collision_layer = capa
	if es_valla:
		c.add_to_group("valla")
	var formas := {}
	for q in l:
		if not formas.has(q[1]):
			var b := BoxShape3D.new()
			b.size = q[1]
			formas[q[1]] = b
		var f := CollisionShape3D.new()
		f.shape = formas[q[1]]
		f.transform = (q[0] as Transform3D).orthonormalized()
		c.add_child(f)
	add_child(c)
