class_name RedMalla
extends RefCounted
## CÓMO SE DIBUJAN LOS CAMINOS (CA-01). RedCaminos dice por dónde van; aquí salen, parcela por parcela:
## - la tira de asfalto o de tierra, pegada al terreno (los senderos no llevan malla: son suelo pisado);
## - los túneles: bóveda de hormigón, portales y la "tapa" (el trozo de montaña que va por encima);
## - quitamiedos donde hay barranco y postes blancos y negros en las curvas;
## - y los choques de todo eso.
## Las cuentas (calcular, choques) valen para un hilo aparte: solo leen la red ya hecha.

const ALTO_PARED := 3.0  # la parte recta de la bóveda
const ALTO_ARCO := 2.7
const MEDIA_TAPA := 13.0  # cubre todo el hueco que asentar() abre bajo el monte
const FONDO_PORTAL := 1.3  # metros que sobresale el portal por delante de la boca

var mg: Node
var red: RedCaminos
var mats: Array[Material] = []  # por nivel (0 no se usa)
var mat_obra: ShaderMaterial
var tapas: Array[MeshInstance3D] = []  # las de las parcelas cargadas (se esconden cuando vas por dentro)
var semaforos: Array = []  # [punto, giro]: los de los pueblos y los de algunos cruces de carretera
var techo: Node3D  # lo mira cobijos.gd: en los túneles no llueve ni nieva
var _ocultas := false


func _init(p_mg: Node, p_red: RedCaminos) -> void:
	mg = p_mg
	red = p_red
	var principal: ShaderMaterial = mg._mat_carretera
	var segunda: ShaderMaterial = principal.duplicate()
	segunda.set_shader_parameter("medio", RedCaminos.MEDIO[RedCaminos.SECUNDARIA])
	var tierra := ShaderMaterial.new()
	tierra.shader = load("res://shaders/camino_via.gdshader")
	tierra.set_shader_parameter("capas_color", load("res://assets/mundo/suelo/suelo_color.jpg"))
	tierra.set_shader_parameter("capas_relieve", load("res://assets/mundo/suelo/suelo_relieve.jpg"))
	tierra.set_shader_parameter("ruido", principal.get_shader_parameter("ruido"))
	tierra.set_shader_parameter("medio", RedCaminos.MEDIO[RedCaminos.TIERRA])
	mats = [null, principal, segunda, tierra]
	mat_obra = ShaderMaterial.new()
	mat_obra.shader = load("res://shaders/obra_via.gdshader")
	mat_obra.set_shader_parameter("ruido", principal.get_shader_parameter("ruido"))
	techo = preload("res://scripts/3d/techo_tunel.gd").new()
	techo.name = "TechoTunel"
	techo.red = red
	mg.add_child(techo)
	_repartir_semaforos()


## Los que se mojan con la lluvia y se preparan en la pantalla de carga.
func materiales() -> Array:
	return [mats[2], mats[3], mat_obra]


# ---------------------------------------------------------------- piezas sueltas

## Una bolsa de triángulos con color (rojo, verde, azul y brillo propio en el alfa).
class Bolsa:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()  # x: 1 = a la intemperie (se nieva); y: 1 = la luz parpadea despacio (ámbar)
	var pulso := 0.0

	## Cuatro esquinas; "hacia" dice para qué lado tiene que mirar.
	func cara(a: Vector3, b: Vector3, d: Vector3, e: Vector3, hacia: Vector3, color: Color, fuera := 1.0) -> void:
		var normal := (d - a).cross(b - a).normalized()
		var orden := [a, b, d, a, d, e]
		if normal.dot(hacia) < 0.0:
			normal = -normal
			orden = [a, d, b, a, e, d]
		for p: Vector3 in orden:
			v.append(p)
			n.append(normal)
			c.append(color)
			uv.append(Vector2(fuera, pulso))

	func caja(t: Transform3D, medida: Vector3, color: Color, fuera := 1.0) -> void:
		var m := medida * 0.5
		for eje in 3:
			for lado: float in [-1.0, 1.0]:
				var u := Vector3.ZERO
				var w := Vector3.ZERO
				var o := Vector3.ZERO
				o[eje] = m[eje] * lado
				u[(eje + 1) % 3] = m[(eje + 1) % 3]
				w[(eje + 2) % 3] = m[(eje + 2) % 3]
				cara(t * (o - u - w), t * (o + u - w), t * (o + u + w), t * (o - u + w), t.basis * o, color, fuera)


## Los datos de una vía en el punto i: posición, lado (hacia la derecha, ya con la esquina repartida).
func _lado(v: Dictionary, i: int) -> Vector2:
	var p: PackedVector2Array = v.pts
	var a := (p[i] - p[i - 1]).normalized() if i > 0 else Vector2.ZERO
	var b := (p[i + 1] - p[i]).normalized() if i < p.size() - 1 else Vector2.ZERO
	var u := (a + b).normalized()
	return Vector2(-u.y, u.x)


## Los tramos de una parcela juntados en rachas seguidas: [vía, primer tramo, último tramo].
func _rachas(c: Vector2i) -> Array:
	var ids := red.tramos_de(c)
	var lista := []
	for e in ids:
		var via: int = red._via[e]
		var i: int = e - int(red.vias[via].primero)
		if not lista.is_empty() and lista[-1][0] == via and lista[-1][2] == i - 1:
			lista[-1][2] = i
		else:
			lista.append([via, i, i])
	return lista


# ---------------------------------------------------------------- las cuentas de una parcela

func calcular(c: Vector2i) -> Dictionary:
	var d := {"tiras": [], "tapas": [], "carteles": []}
	var obra := Bolsa.new()
	for r in _rachas(c):
		var v: Dictionary = red.vias[r[0]]
		if v.nivel == RedCaminos.SENDERO:
			continue
		d.tiras.append([v.nivel, _tira(v, r[1], r[2])])
		if v.nivel < RedCaminos.TIERRA:
			_orillas(v, r[1], r[2], obra)
		_tunel(v, r[1], r[2], obra, d)
	for q in semaforos:
		if _es_de(q[0], c):
			_semaforo(_suelo(q[0]), q[1], obra)
	if not obra.v.is_empty():
		var arrays: Array = mg._arrays(obra.v, obra.n, obra.uv, obra.c)
		d["obra"] = arrays
	return d


func _tira(v: Dictionary, desde: int, hasta: int) -> Array:
	var medio: float = v.medio
	var nivel: int = v.nivel
	var lejos := medio + 1.4
	var cruza: Array[float] = [-lejos, -medio * 0.95, -medio * 0.5, 0.0, medio * 0.5, medio * 0.95, lejos]
	var ancho := cruza.size()
	var alza: float = mg.SUELO_Y + [0.0, 0.05, 0.04, 0.03][nivel]
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uvs2 := PackedVector2Array()
	var idx := PackedInt32Array()
	# Los cruces que comen pintura (los de tierra no) y si las puntas se juntan con otro camino
	var pintura: Array[float] = []
	var corta_a := true
	var corta_b := true
	for cr in v.cruces:
		if red.vias[cr[1]].nivel < RedCaminos.TIERRA:
			pintura.append(cr[0])
		if cr[0] < 6.0:
			corta_a = false
		if cr[0] > v.largo - 6.0:
			corta_b = false
	for i in range(desde, hasta + 1):
		var a: Vector2 = v.pts[i]
		var b: Vector2 = v.pts[i + 1]
		var la := _lado(v, i)
		var lb := _lado(v, i + 1)
		var pasos := maxi(1, ceili(a.distance_to(b) / 2.0))
		for k in range(0 if i == desde else 1, pasos + 1):
			var t := float(k) / pasos
			var o := a.lerp(b, t)
			var l := la.lerp(lb, t).normalized()
			var s := lerpf(v.s[i], v.s[i + 1], t)
			var punta := minf(s if corta_a else 99.0, v.largo - s if corta_b else 99.0)
			var cruce := 99.0
			for cs in pintura:
				cruce = minf(cruce, absf(cs - s))
			for w in cruza:
				var q := o + l * w
				vs.append(Vector3(q.x, mg.relieve.pisable(q.x, q.y) + alza, q.y))
				ns.append(mg.relieve.normal(q.x, q.y, 1.0))
				uvs.append(Vector2(w, s))
				uvs2.append(Vector2(punta, cruce))
	for k in vs.size() / ancho - 1:
		for j in ancho - 1:
			var e := k * ancho + j
			idx.append_array([e, e + ancho, e + 1, e + 1, e + ancho, e + ancho + 1])
	var arrays: Array = mg._arrays(vs, ns, uvs, null, idx)
	arrays[Mesh.ARRAY_TEX_UV2] = uvs2
	return arrays


# ---------------------------------------------------------------- quitamiedos y postes

const GRIS := Color(0.36, 0.36, 0.34, 0.0)
const OXIDO := Color(0.3, 0.17, 0.1, 0.0)
const BLANCO := Color(0.62, 0.61, 0.56, 0.0)
const NEGRO := Color(0.05, 0.05, 0.05, 0.0)

## Qué hay a ese lado del punto i: 0 nada, 1 quitamiedos (barranco), 2 postes (curva).
func _que_orilla(v: Dictionary, i: int, signo: float) -> int:
	if v.tun[mini(i, v.tun.size() - 1)] or v.tun[maxi(i - 1, 0)]:
		return 0
	for cr in v.cruces:
		if absf(cr[0] - v.s[i]) < 14.0:
			return 0
	var l := _lado(v, i) * signo
	var p: Vector2 = v.pts[i]
	var abajo: Vector2 = p + l * (v.medio + 9.0)
	if red.cerca(p.x + l.x * (v.medio + 1.4), p.y + l.y * (v.medio + 1.4), 1, 3).x > 0.5 and mg.relieve.altura(abajo.x, abajo.y) < v.h[i] - 2.6:
		return 1
	if i > 0 and i < v.pts.size() - 1:
		var giro: float = (v.pts[i] - v.pts[i - 1]).angle_to(v.pts[i + 1] - v.pts[i])
		if absf(giro) > 0.13 and signf(giro) == -signo:
			return 2
	return 0


func _suelo(q: Vector2) -> Vector3:
	return Vector3(q.x, mg.relieve.pisable(q.x, q.y) + mg.SUELO_Y, q.y)


func _orillas(v: Dictionary, desde: int, hasta: int, b: Bolsa) -> void:
	for signo: float in [-1.0, 1.0]:
		for i in range(desde, hasta + 1):
			var que := _que_orilla(v, i, signo)
			if que == 0:
				continue
			var fuera: float = signo * (v.medio + 1.15)
			var p := _suelo(v.pts[i] + _lado(v, i) * fuera)
			var r: Vector2 = (v.pts[i + 1] - v.pts[i]).normalized()
			var base := Basis(Vector3.UP, atan2(r.x, r.y))
			if que == 1:
				var q := _suelo(v.pts[i + 1] + _lado(v, i + 1) * fuera)
				_quitamiedo(p, q, base, signo, b, posmod(hash(Vector2i(roundi(p.x), roundi(p.z))), 13))
			else:
				_poste(p, base, b)
				_poste(_suelo(v.pts[i].lerp(v.pts[i + 1], 0.5) + _lado(v, i) * fuera), base, b)


func _poste(p: Vector3, base: Basis, b: Bolsa) -> void:
	for k in 4:
		b.caja(Transform3D(base, p + Vector3(0, 0.1 + k * 0.22, 0)), Vector3(0.17, 0.22, 0.17), BLANCO if k % 2 == 0 else NEGRO)


## Un vano de 8 m: tres postes y dos bandas. Algunos están rotos (alguien no frenó).
func _quitamiedo(p: Vector3, q: Vector3, base: Basis, signo: float, b: Bolsa, suerte: int) -> void:
	for t: float in [0.0, 0.5]:
		b.caja(Transform3D(base, p.lerp(q, t) + Vector3(0, 0.35, 0)), Vector3(0.14, 0.95, 0.14), GRIS)
	var u := (q - p).normalized()
	var derecha := u.cross(Vector3.UP).normalized()
	var arriba := derecha.cross(u)
	var t := Basis(derecha, arriba, -u)
	var largo := p.distance_to(q)
	if suerte == 0:  # arrancado: un pedazo colgando hacia el barranco
		var caido := t * Basis(Vector3.RIGHT, 0.35)
		b.caja(Transform3D(caido, p + u * largo * 0.25 + Vector3(0, 0.3, 0)), Vector3(0.06, 0.3, largo * 0.5), OXIDO)
		return
	var tono := GRIS.lerp(OXIDO, 0.25 + 0.1 * (suerte % 6))
	b.caja(Transform3D(t, p.lerp(q, 0.5) + Vector3(0, 0.68, 0) - derecha * 0.0), Vector3(0.07, 0.15, largo + 0.1), tono)
	b.caja(Transform3D(t, p.lerp(q, 0.5) + Vector3(0, 0.46, 0)), Vector3(0.07, 0.15, largo + 0.1), tono)


# ---------------------------------------------------------------- semáforos

## Los de los pueblos ya vienen puestos. En la carretera, uno de cada dos cruces de asfalto tiene el suyo.
func _repartir_semaforos() -> void:
	semaforos = mg.semaforos.duplicate()
	for q in red.cruces:
		if q.nivel > RedCaminos.SECUNDARIA or posmod(hash(Vector2i(q.pos.round())), 2) == 0:
			continue
		for k in 8:  # la primera esquina que quede fuera de los dos caminos
			var p: Vector2 = q.pos + Vector2.from_angle(-PI * 0.75 + k * PI / 4.0) * 7.5
			if red.cerca(p.x, p.y, 1, 3).x > 1.0 and red.cerca(p.x, p.y, 1, 3).x < 6.0:
				semaforos.append([p, 0.0])
				break


func _es_de(p: Vector2, c: Vector2i) -> bool:
	return Vector2i((p / mg.TAM).floor()) == c


const VERDE_CAJA := Color(0.07, 0.1, 0.08, 0.0)

## Poste, brazo y dos cabezas. El plan mandaba tres colores: lo normal es que quede el ámbar, parpadeando.
func _semaforo(p: Vector3, giro: float, b: Bolsa) -> void:
	var t := Transform3D(Basis(Vector3.UP, giro), p)
	for k in 3:
		b.caja(t * Transform3D(Basis(), Vector3(0, 0.2 + k * 0.4, 0)), Vector3(0.17, 0.4, 0.17), BLANCO if k % 2 else NEGRO)
	b.caja(t * Transform3D(Basis(), Vector3(0, 2.4, 0)), Vector3(0.12, 2.5, 0.12), GRIS)
	var suerte := posmod(hash(Vector2i(roundi(p.x), roundi(p.z))), 5)
	for cabeza: float in [0.0, PI / 2.0]:
		var h := t * Transform3D(Basis(Vector3.UP, cabeza), Vector3(0, 3.2, 0)) * Transform3D(Basis(), Vector3(0, 0, 0.2))
		b.caja(h, Vector3(0.36, 1.05, 0.26), VERDE_CAJA)
		for k in 3:
			var viva := (k == 1 and suerte < 3) or (k == 0 and suerte == 3)  # (el que falta está muerto)
			var tono: Color = [Color(0.9, 0.06, 0.03), Color(1.0, 0.5, 0.05), Color(0.05, 0.7, 0.2)][k]
			b.pulso = 1.0 if viva and k == 1 else 0.0
			var luz := Color(tono, 1.0) if viva else Color(tono * 0.22, 0.0)
			b.caja(h * Transform3D(Basis(), Vector3(0, 0.33 - k * 0.33, 0.14)), Vector3(0.22, 0.22, 0.04), luz, 0.0)
			b.pulso = 0.0
			b.caja(h * Transform3D(Basis(), Vector3(0, 0.46 - k * 0.33, 0.21)), Vector3(0.27, 0.03, 0.18), VERDE_CAJA)


# ---------------------------------------------------------------- túneles

const HORMIGON := Color(0.3, 0.295, 0.275, 0.0)

## El perfil de la bóveda, de un lado al otro: [desplazamiento, altura].
func _perfil_boveda(medio: float) -> Array[Vector2]:
	var w := medio + 1.1
	var r: Array[Vector2] = [Vector2(-w, -0.4), Vector2(-w, 1.2), Vector2(-w, ALTO_PARED)]
	for k in range(1, 8):
		var g := PI * k / 8.0
		r.append(Vector2(-cos(g) * w, ALTO_PARED + sin(g) * ALTO_ARCO))
	r.append_array([Vector2(w, ALTO_PARED), Vector2(w, 1.2), Vector2(w, -0.4)])
	return r


func _tunel(v: Dictionary, desde: int, hasta: int, b: Bolsa, d: Dictionary) -> void:
	var perfil := _perfil_boveda(v.medio)
	var ultimo: int = v.tun.size() - 1
	for i in range(desde, hasta + 1):
		if not v.tun[i]:
			continue
		var pa: Vector2 = v.pts[i]
		var pb: Vector2 = v.pts[i + 1]
		var r := (pb - pa).normalized()
		var la := _lado(v, i)
		var lb := _lado(v, i + 1)
		var ha: float = v.h[i] + mg.SUELO_Y
		var hb: float = v.h[i + 1] + mg.SUELO_Y
		var boca_a: bool = i == 0 or not v.tun[i - 1]
		var boca_b: bool = i == ultimo or not v.tun[i + 1]
		if boca_a:
			_portal(pa - r * FONDO_PORTAL, r, la, ha, v, perfil, b, d)
		if boca_b:
			_portal(pb + r * FONDO_PORTAL, -r, -lb, hb, v, perfil, b, d)
		# La bóveda (llega hasta la cara del portal)
		var ea := pa - r * (FONDO_PORTAL if boca_a else 0.0)
		var eb := pb + r * (FONDO_PORTAL if boca_b else 0.0)
		var centro := (ea + eb) * 0.5
		var eje := Vector3(centro.x, (ha + hb) * 0.5 + 2.0, centro.y)
		for k in perfil.size() - 1:
			var x := perfil[k]
			var y := perfil[k + 1]
			var a1 := _en(ea, la, x, ha)
			var a2 := _en(ea, la, y, ha)
			var b1 := _en(eb, lb, x, hb)
			var b2 := _en(eb, lb, y, hb)
			# (el zócalo, pintado como en los túneles de verdad)
			var tono := Color(0.13, 0.2, 0.17, 0.0) if k in [0, 1, perfil.size() - 2, perfil.size() - 3] and maxf(x.y, y.y) < 1.3 else HORMIGON
			b.cara(a1, a2, b2, b1, eje - (a1 + b2) * 0.5, tono, 0.0)
		# Un tubo de luz por tramo: la mayoría murió, algunos siguen cumpliendo el plan
		var suerte := posmod(hash(Vector2i(roundi(centro.x), roundi(centro.y))), 5)
		var brillo: float = [0.0, 0.0, 0.0, 1.0, 0.55][suerte]
		b.caja(Transform3D(Basis(Vector3.UP, atan2(r.x, r.y)), Vector3(centro.x, eje.y - 2.0 + ALTO_PARED + ALTO_ARCO - 0.12, centro.y)),
			Vector3(0.28, 0.12, 1.5), Color(0.85, 0.8, 0.62, brillo) if brillo > 0.0 else Color(0.12, 0.12, 0.11, 0.0), 0.0)
	# La tapa: el monte que pasa por encima
	var i := desde
	while i <= hasta:
		if not v.tun[i]:
			i += 1
			continue
		var f := i
		while f < hasta and v.tun[f + 1]:
			f += 1
		d.tapas.append(_tapa(v, i, f))
		i = f + 1


func _en(p: Vector2, l: Vector2, x: Vector2, h: float) -> Vector3:
	return Vector3(p.x + l.x * x.x, h + x.y, p.y + l.y * x.x)


## El portal: un muro de hormigón con el hueco del arco, tan alto como el monte que sujeta.
func _portal(o: Vector2, dentro: Vector2, l: Vector2, h: float, v: Dictionary, perfil: Array[Vector2], b: Bolsa, d: Dictionary) -> void:
	var w: float = v.medio + 1.1
	var lados: Array[Vector2] = [Vector2(-w - 8.5, -0.4), Vector2(-w - 5.5, -0.4), Vector2(-w - 2.5, -0.4), Vector2(-w, -0.4)]
	for k in range(2, perfil.size() - 2):
		lados.append(perfil[k])
	lados.append_array([Vector2(w, -0.4), Vector2(w + 2.5, -0.4), Vector2(w + 5.5, -0.4), Vector2(w + 8.5, -0.4)])
	var fuera := Vector3(-dentro.x, 0, -dentro.y)
	var grueso := FONDO_PORTAL * 2.0
	var techos := PackedFloat32Array()
	for x in lados:
		var q := o + l * x.x + dentro * grueso
		techos.append(maxf(maxf(mg.relieve.natural(q.x, q.y), mg.relieve.natural(q.x + dentro.x * 2.0, q.y + dentro.y * 2.0)) + mg.SUELO_Y + 0.5, h + 7.2 - absf(x.x) * 0.12))
	for k in lados.size() - 1:
		var x := lados[k]
		var y := lados[k + 1]
		if absf(x.x - y.x) < 0.01:
			continue
		var a := _en(o, l, x, h)
		var c := _en(o, l, y, h)
		var ta := Vector3(a.x, techos[k], a.z)
		var tc := Vector3(c.x, techos[k + 1], c.z)
		b.cara(a, c, tc, ta, fuera, HORMIGON)
		var atras := Vector3(dentro.x, 0, dentro.y) * grueso
		b.cara(ta, tc, tc + atras, ta + atras, Vector3.UP, HORMIGON)
		# (cornisa)
		var alero := fuera * 0.25
		b.cara(ta + alero + Vector3(0, -0.5, 0), tc + alero + Vector3(0, -0.5, 0), tc + alero, ta + alero, fuera, HORMIGON * 1.25)
		b.cara(ta + alero, tc + alero, tc, ta, Vector3.UP, HORMIGON * 1.25)
		b.cara(ta + alero + Vector3(0, -0.5, 0), tc + alero + Vector3(0, -0.5, 0), tc + Vector3(0, -0.5, 0), ta + Vector3(0, -0.5, 0), Vector3.DOWN, HORMIGON * 0.7)
	# Franjas de aviso a los lados de la boca
	var giro := Basis(Vector3.UP, atan2(fuera.x, fuera.z))
	for signo: float in [-1.0, 1.0]:
		for k in 6:
			var p := _en(o, l, Vector2(signo * (w + 0.35), 0.25 + k * 0.45), h) + fuera * 0.04
			b.caja(Transform3D(giro, p), Vector3(0.5, 0.45, 0.08), BLANCO if k % 2 else NEGRO)
	d.carteles.append(Transform3D(giro, _en(o, l, Vector2(0, ALTO_PARED + ALTO_ARCO + 0.8), h) + fuera * 0.1))


## El suelo natural por encima del túnel, con el mismo material que el campo.
func _tapa(v: Dictionary, desde: int, hasta: int) -> Array:
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var ex := PackedFloat32Array()
	var idx := PackedInt32Array()
	var ancho := 13
	for i in range(desde, hasta + 1):
		var la := _lado(v, i)
		var lb := _lado(v, i + 1)
		for k in range(0 if i == desde else 1, 5):
			var t := k / 4.0
			var o: Vector2 = v.pts[i].lerp(v.pts[i + 1], t)
			var l := la.lerp(lb, t).normalized()
			for j in ancho:
				var q := o + l * lerpf(-MEDIA_TAPA, MEDIA_TAPA, j / 12.0)
				var y: float = mg.relieve.natural(q.x, q.y)
				vs.append(Vector3(q.x, y + mg.SUELO_Y + (0.06 if j > 0 and j < 12 else -0.25), q.y))
				ns.append(Vector3(mg.relieve.natural(q.x - 1.0, q.y) - mg.relieve.natural(q.x + 1.0, q.y), 2.0,
					mg.relieve.natural(q.x, q.y - 1.0) - mg.relieve.natural(q.x, q.y + 1.0)).normalized())
				var m: PackedFloat32Array = mg.relieve.mezcla(q.x, q.y)
				cs.append(Color(m[0], m[1], m[2], m[3]))
				ex.append_array([m[4], m[5], m[6], 0.0])
	for k in vs.size() / ancho - 1:
		for j in ancho - 1:
			var e := k * ancho + j
			idx.append_array([e, e + ancho, e + 1, e + 1, e + ancho, e + ancho + 1])
	var arrays: Array = mg._arrays(vs, ns, null, cs, idx)
	arrays[Mesh.ARRAY_CUSTOM0] = ex
	return arrays


# ---------------------------------------------------------------- choques

## Lo que no se atraviesa, con el formato de mundo_grande._calcular_choques: [medida, dónde].
func choques(c: Vector2i) -> Array:
	var lista := []
	for r in _rachas(c):
		var v: Dictionary = red.vias[r[0]]
		if v.nivel == RedCaminos.SENDERO:
			continue
		var w: float = v.medio + 1.1
		for i in range(r[1], r[2] + 1):
			var a: Vector2 = v.pts[i]
			var b: Vector2 = v.pts[i + 1]
			var u := (b - a).normalized()
			var l := Vector2(-u.y, u.x)
			var giro := Basis(Vector3.UP, atan2(u.x, u.y))
			var m := (a + b) * 0.5
			var h: float = (v.h[i] + v.h[i + 1]) * 0.5
			var largo := a.distance_to(b)
			if v.tun[i]:
				for signo: float in [-1.0, 1.0]:
					var q := m + l * signo * (w + 0.4)
					lista.append([Vector3(0.8, 5.0, largo + 0.6), Transform3D(giro, Vector3(q.x, h + 2.0, q.y))])
				for boca in [[i == 0 or not v.tun[i - 1], a - u * FONDO_PORTAL * 0.5, v.h[i]], [i == v.tun.size() - 1 or not v.tun[i + 1], b + u * FONDO_PORTAL * 0.5, v.h[i + 1]]]:
					if boca[0]:
						for signo: float in [-1.0, 1.0]:
							var q: Vector2 = boca[1] + l * signo * (w + 4.4)
							lista.append([Vector3(8.6, 6.0, FONDO_PORTAL), Transform3D(giro, Vector3(q.x, boca[2] + 2.6, q.y))])
			elif v.nivel < RedCaminos.TIERRA:
				for signo: float in [-1.0, 1.0]:
					if _que_orilla(v, i, signo) == 1:
						var p: Vector2 = v.pts[i] + _lado(v, i) * signo * (v.medio + 1.15)
						if posmod(hash(Vector2i(roundi(p.x), roundi(p.y))), 13) == 0:
							continue  # (el vano roto: por ahí se cae uno)
						var q: Vector2 = m + l * signo * (v.medio + 1.15)
						lista.append([Vector3(0.2, 1.1, largo), Transform3D(giro, _suelo(q) + Vector3(0, 0.4, 0))])
	for q in semaforos:
		if _es_de(q[0], c):
			lista.append([Vector3(0.2, 3.6, 0.2), Transform3D(Basis(), _suelo(q[0]) + Vector3(0, 1.8, 0))])
	return lista


# ---------------------------------------------------------------- nodos (hilo principal)

func pasos(nodo: Node3D, d: Dictionary) -> Array[Callable]:
	var lista: Array[Callable] = []
	for t in d.tiras:
		lista.append(mg._poner_malla.bind(nodo, t[1], mats[t[0]]))
	if d.has("obra"):
		lista.append(_poner_obra.bind(nodo, d.obra))
	for t in d.tapas:
		lista.append(_poner_tapa.bind(nodo, t))
	for t in d.carteles:
		lista.append(_poner_cartel.bind(nodo, t))
	return lista


func _poner_obra(nodo: Node3D, arrays: Array) -> void:
	var mi: MeshInstance3D = mg._poner_malla(nodo, arrays, mat_obra)
	mi.visibility_range_end = 260.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED  # (si no, el sol atraviesa la bóveda)


func _poner_tapa(nodo: Node3D, arrays: Array) -> void:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mg.relieve.material
	mi.cast_shadow = _sombra()
	nodo.add_child(mi)
	tapas.append(mi)
	mi.tree_exiting.connect(func(): tapas.erase(mi))


const LEMAS := ["ТОННЕЛЬ\nDUG BY VOLUNTEERS. THEY WERE TOLD SO.", "ТОННЕЛЬ\nLIGHT AT THE END: PLANNED FOR 1991", "ТОННЕЛЬ\nTHE MOUNTAIN HAS JOINED THE PARTY",
	"ТОННЕЛЬ\nHONK FOR THE COMRADES IN THE WALL"]

func _poner_cartel(nodo: Node3D, t: Transform3D) -> void:
	var r := Label3D.new()
	r.text = LEMAS[posmod(hash(Vector2i(roundi(t.origin.x), roundi(t.origin.z))), LEMAS.size())]
	r.font_size = 64
	r.pixel_size = 0.0062
	r.outline_size = 0
	r.modulate = Color(0.5, 0.08, 0.05)
	r.shaded = true
	r.double_sided = false
	r.visibility_range_end = 120.0
	r.transform = t
	nodo.add_child(r)


func _sombra() -> int:
	return GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if _ocultas else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## ¿Va por dentro de un túnel? (cada fotograma, para esconder el monte de encima)
func seguir(p: Vector3) -> void:
	var dentro: bool = techo.dentro(p)
	if dentro or _ocultas:  # la ladera de delante se agacha para que la cámara te vea
		mg.relieve.material.set_shader_parameter("excavar", Vector4(p.x, p.y, p.z, 1.0 if dentro else 0.0))
	if dentro == _ocultas:
		return
	_ocultas = dentro
	for t in tapas:
		t.cast_shadow = _sombra()
