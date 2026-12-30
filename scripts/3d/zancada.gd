extends RefCounted
## ZANCADA: piernas que pisan de verdad (el pie apoyado se queda quieto en el suelo, sin patinar
## ni flotar). Sirve para Guido (el nuevo y el de caricatura, con cualquier altura o complexión),
## los supervivientes, el otro jugador online y los infectados: todos usan las mismas articulaciones
## (Cadera, Muslo y Rodilla de guido_caricatura.gd).
##
## Cómo funciona, en sencillo:
##   1. Al empezar MIDE la pierna: lo que va de la cadera a la rodilla (muslo) y de la rodilla a la
##      suela (pantorrilla). Por eso vale aunque el muñeco sea más alto, más bajo o el modelo nuevo.
##   2. Cada pie hace un CICLO: un rato apoyado en el suelo y otro rato en el aire volviendo adelante.
##      Mientras está apoyado, se mueve hacia atrás (respecto al cuerpo) EXACTAMENTE lo que el cuerpo
##      avanza: así, visto desde fuera, el pie no se mueve. El ciclo avanza con los metros recorridos,
##      no con el tiempo: si vas más rápido, das los pasos más rápido.
##   3. Con dónde tiene que estar el pie, calcula los ángulos del muslo y la rodilla para llegar ahí
##      (un triángulo: muslo, pantorrilla y la línea cadera-pie; "cinemática inversa").
##   4. La cadera baja lo justo para que la pierna llegue al suelo (al abrir las piernas el cuerpo
##      baja un poco y al pasar una pierna junto a la otra sube: el vaivén de andar sale solo).
##
## Las medidas de cada forma de andar van en "largos de pierna" (así un Guido alto da pasos más largos).

## Cada forma de andar:
##   media:  medio paso: cuánto se adelanta (y se atrasa) el pie apoyado respecto a la cadera
##   apoyo:  parte del ciclo con el pie en el suelo. Andando más de la mitad (hay un momento con los
##           dos pies en el suelo); corriendo menos (hay un momento con los dos en el aire)
##   alzada: cuánto sube el pie al llevarlo hacia delante
##   altura: altura de la cadera (1 = pierna estirada)
##   huella: (andar natural) cómo de separados pisan los pies: 1 = como estando de pie, 0 = en una línea
const FORMAS := {
	"parado":   {"media": 0.30, "apoyo": 0.60, "alzada": 0.00, "altura": 0.99, "huella": 0.82},
	"andar":    {"media": 0.46, "apoyo": 0.58, "alzada": 0.07, "altura": 0.975, "huella": 0.50},
	"correr":   {"media": 0.50, "apoyo": 0.36, "alzada": 0.24, "altura": 0.95, "huella": 0.40},
	"agachado": {"media": 0.36, "apoyo": 0.66, "alzada": 0.09, "altura": 0.63, "huella": 0.90},
	"zombi":    {"media": 0.42, "apoyo": 0.62, "alzada": 0.05, "altura": 0.98, "huella": 1.0},
}
const ANDAR_BAJA := 0.05  # (andar suave) cuánto baja la cadera al andar, en largos de pierna
const REDONDEO := 0.09  # (andar suave) cuánto se redondea el paso de un pie al otro
const JUNTAR_PIERNAS := 0.05  # (andar suave) radianes que se cierra cada muslo hacia el centro
# Andar natural (interruptor "andar_natural"): al andar de verdad los pies pisan casi en línea, y la cadera
# gira con la pierna que se adelanta, cae un poco del lado de la que va en el aire y se va hacia la que apoya
const CADERA_GIRA := 0.07  # radianes (4 grados)
const CADERA_CAE := 0.045
const CADERA_VA := 0.014  # metros
const HUELLA_MINIMA := 0.075  # metros del centro a cada pie: menos, y los zapatos se pisan
const CADERA_REPOSO := 0.95  # altura de la cadera de pie en los muñecos que no dicen la suya (rig "altura_cadera")

var ciclo := 0.0  # pasos dados (1 = una zancada entera: un paso de cada pie). El izquierdo pisa en 0, el derecho en 0.5
var amplitud := 0.0  # 0 = parado (pies juntos), 1 = andando del todo

## (infectados) una pierna mala que va arrastrando: cuál (0 izquierda, 1 derecha, -1 ninguna) y cuánto renguea (0..1)
var arrastra := -1
var renguea := 0.0

## Los infectados no: ellos tienen su propia forma de andar (marcha_infectado.gd)
var persona := true
var pesado := 0.0  # 1 = de muslos gordos (la medida sale de medir): pisa más abierto y se bambolea más
var cierra_brazos := 0.0  # radianes que hay que cerrar los brazos para que cuelguen (los modelos los traen abiertos)

var panza := 0.0  # 1 = con barriga (Guido y los gordos): los brazos cuelgan por fuera, si no se le meten dentro

var _cadera: Node3D
var _muslos: Array[Node3D] = []
var _rodillas: Array[Node3D] = []
var _l1 := 0.45  # muslo (de perfil)
var _l2 := 0.5  # pantorrilla hasta la suela
var _a1 := 0.0  # ángulo del muslo en reposo (casi recto hacia abajo)
var _a2 := 0.0
var _largo := 0.95  # pierna entera estirada
var _ancho := 1.0  # complexión del muñeco de caricatura: el muslo va escalado de lado (deforma la rodilla)
var _muslo_v := Vector2(0, 0.45)  # muslo (adelante, abajo) en reposo
var _pantorrilla_v := Vector2(0, 0.5)
var _juntar := JUNTAR_PIERNAS  # los de muslos gordos no las pueden juntar
var _rodilla_x := 0.0  # la rodilla izquierda respecto a su cadera, de lado (la derecha, al revés)
var _abre := 0.1  # del centro del cuerpo a cada pie, en reposo
var _forma := {}  # la forma actual (se mezcla poco a poco con la nueva para no dar saltos)
var _ultimo_fotograma := -10
var _mezcla := 1.0  # 0 = acaba de venir de otra postura (bici, rodar...): entra suave


## Mide las piernas del muñeco recién hecho (llamar otra vez si se rehace el muñeco).
func medir(rig: Dictionary) -> void:
	_cadera = rig["cadera"]
	_muslos = [rig["muslo_izq"], rig["muslo_der"]]
	_rodillas = [rig["rodilla_izq"], rig["rodilla_der"]]
	var m: Node3D = _muslos[0]
	var muslo: Vector3 = m.scale * (_rodillas[0] as Node3D).position  # rodilla vista desde la cadera
	# La suela, en reposo, está en el suelo (altura 0 del muñeco) justo debajo de la rodilla
	var pantorrilla := Vector3(0, -(float(rig.get("altura_cadera", CADERA_REPOSO)) + m.position.y + muslo.y), 0)
	_juntar = float(rig.get("juntar_piernas", JUNTAR_PIERNAS))
	pesado = 1.0 if _juntar <= 0.0 else 0.0
	panza = 1.0 if pesado > 0.0 or rig.get("panza", false) else 0.0
	_rodilla_x = muslo.x
	_abre = absf(m.position.x + muslo.x)
	if rig.has("codo_der"):
		var brazo: Vector3 = (rig["codo_der"] as Node3D).position
		cierra_brazos = atan2(absf(brazo.x), absf(brazo.y)) * (0.0 if panza > 0.0 else 0.4)
	_l1 = Vector2(muslo.y, muslo.z).length()
	_a1 = atan2(-muslo.z, -muslo.y)
	_l2 = Vector2(pantorrilla.y, pantorrilla.z).length()
	_a2 = atan2(-pantorrilla.z, -pantorrilla.y)
	_largo = Vector2(muslo.y + pantorrilla.y, muslo.z + pantorrilla.z).length()
	_ancho = m.scale.z
	_muslo_v = Vector2(-muslo.z, -muslo.y)
	_pantorrilla_v = Vector2(-pantorrilla.z, -pantorrilla.y)
	if _forma.is_empty():
		_forma = FORMAS["parado"].duplicate()


## ¿Se está usando ahora mismo? (en bici, en coche o rodando, no)
func andando() -> bool:
	return Engine.get_physics_frames() - _ultimo_fotograma <= 2


## Largo de la pierna en metros de verdad (con la altura del muñeco).
func largo_pierna(raiz: Node3D) -> float:
	return _largo * raiz.scale.y


## Largo de una zancada entera (dos pasos), en metros del muñeco, con la forma y la rapidez de ahora.
func _zancada(r: float) -> float:
	var media: float = _forma["media"] * _largo
	return 2.0 * media / float(_forma["apoyo"]) * clampf(0.45 + 0.55 * r, 0.45, 1.15) * (1.0 - 0.25 * renguea)


## Coloca las piernas y la cadera. Llamar en cada paso de física.
##   avance: metros recorridos hacia donde mira el muñeco desde la última vez (negativo = hacia atrás)
##   rapidez: metros por segundo; r: rapidez / rapidez normal de esa forma (para alargar el paso)
##   forma: "parado", "andar", "correr", "agachado" o "zombi"
##   raiz: el nodo que gira y escala el muñeco (su escala es la altura; su inclinación se compensa)
## Devuelve el seno de la fase (1 = pierna izquierda delante) para mover brazos y tronco a juego.
func animar(delta: float, avance: float, rapidez: float, r: float, forma: String, raiz: Node3D) -> float:
	var frame := Engine.get_physics_frames()
	if frame - _ultimo_fotograma > 2:
		_mezcla = 0.0  # venía de otra postura
	_ultimo_fotograma = frame
	_mezcla = move_toward(_mezcla, 1.0, delta * 5.0)
	# La forma cambia poco a poco (de andar a correr no hay saltos en las piernas)
	var objetivo: Dictionary = FORMAS.get(forma, FORMAS["andar"])
	var kf := 1.0 - exp(-7.0 * delta)
	for clave in objetivo:
		_forma[clave] = lerpf(_forma[clave], objetivo[clave], kf)
	amplitud = move_toward(amplitud, clampf(rapidez / 0.5, 0.0, 1.0) if forma != "parado" else 0.0, delta * 5.0)
	var escala := maxf(raiz.scale.y, 0.01)
	ciclo += (avance / escala) / maxf(_zancada(r), 0.05)

	# Dónde va cada pie (adelante +, arriba +), en el suelo del muñeco
	var zancada := _zancada(r)
	var apoyo: float = _forma["apoyo"]
	var pies: Array[Vector2] = []
	for lado in 2:
		pies.append(_pie(ciclo + 0.5 * lado, zancada * apoyo, apoyo, float(_forma["alzada"]) * _largo))
	if arrastra >= 0:
		# La mala no se levanta, queda siempre un poco atrás (siempre lo mismo: así no patina) y al pisarla se hunde
		pies[arrastra].y *= 1.0 - renguea
		pies[arrastra].x -= renguea * 0.16 * zancada * apoyo * amplitud
	var natural := persona and arrastra < 0 and is_equal_approx(_ancho, 1.0) and Fisica.on("andar_natural")
	if natural:
		_animar_natural(delta, pies, raiz.rotation.x)
		return cos(TAU * ciclo) * amplitud
	# La cadera: la que pide la forma, pero sin pasarse de lo que llegan las piernas
	var cadera_m := _muslos[0].position  # articulación de la cadera, vista desde la pelvis
	var alto: float = _forma["altura"] * _largo
	var alcance := _largo * 0.998
	if arrastra >= 0:
		alto -= renguea * 0.045 * _largo * amplitud * maxf(0.0, sin(TAU * (ciclo + 0.5 * arrastra) + 0.4))
	if Fisica.on("andar_suave"):
		# Andar suave: la cadera va un poco más baja (rodillas algo flojas, como al andar de verdad),
		# así sube y baja menos con cada paso; y el cambio de un pie al otro se redondea en vez de
		# hacer un pico (ese pico era el "saltito" de la cabeza y la espalda). Correr queda igual.
		var anda := _cuanto_anda()
		alto -= ANDAR_BAJA * _largo * anda
		var radio := REDONDEO * _largo * anda
		for p in pies:
			var llega := sqrt(maxf(alcance * alcance - p.x * p.x, 0.0)) + p.y
			alto = _min_suave(alto, llega, radio) if radio > 0.001 else minf(alto, llega)
	else:
		for p in pies:
			alto = minf(alto, sqrt(maxf(alcance * alcance - p.x * p.x, 0.0)) + p.y)
	var inclinacion := raiz.rotation.x  # el cuerpo entero inclinado: se compensa para que el pie siga en el suelo
	var k := 1.0 if _mezcla >= 1.0 else 1.0 - exp(-16.0 * delta)
	_cadera.position.y = lerpf(_cadera.position.y, alto - cadera_m.y, k)
	for lado in 2:
		var p: Vector2 = pies[lado]
		var adelante := p.x + cadera_m.z  # (frente = -Z)
		var abajo := alto - p.y
		var angulos := _ik(adelante, abajo, inclinacion)
		var m: Node3D = _muslos[lado]
		var rd: Node3D = _rodillas[lado]
		# Piernas un poco más juntas: el muslo se cierra hacia el centro (no tan abiertas al andar)
		var juntar := -signf(m.position.x) * _juntar if Fisica.on("andar_suave") else 0.0
		var afuera := -signf(m.position.x) * 0.35 * renguea if lado == arrastra else 0.0  # el pie malo mira hacia fuera
		m.rotation = m.rotation.lerp(Vector3(angulos.x, afuera, juntar), k)
		rd.rotation = rd.rotation.lerp(Vector3(angulos.y, 0.0, 0.0), k)
	return cos(TAU * ciclo) * amplitud


## Lo mismo, pero con la cadera viva y los pies pisando más juntos. Aquí la cuenta es en 3D: la cadera se
## mueve y gira, y aun así cada suela llega a su sitio en el suelo.
func _animar_natural(delta: float, pies: Array[Vector2], inclinacion: float) -> void:
	var s := cos(TAU * ciclo) * amplitud  # 1 = pierna izquierda delante
	var apoya := sin(TAU * ciclo) * amplitud  # 1 = el peso en la izquierda
	var viva := clampf((float(_forma["altura"]) - 0.63) / 0.3, 0.3, 1.0)  # agachado se mueve menos
	var k := 1.0 if _mezcla >= 1.0 else 1.0 - exp(-16.0 * delta)
	_cadera.rotation.y = lerpf(_cadera.rotation.y, -CADERA_GIRA * s * viva, k)
	_cadera.rotation.z = lerpf(_cadera.rotation.z, -CADERA_CAE * apoya * viva * (1.0 + 0.3 * pesado), k)
	_cadera.position.x = lerpf(_cadera.position.x, -CADERA_VA * apoya * viva * (1.0 + 0.6 * pesado), k)
	var base := Basis.from_euler(Vector3(0.0, _cadera.rotation.y, _cadera.rotation.z))
	var huella: float = maxf(_abre * lerpf(_forma["huella"], 1.0, 0.45 * pesado), minf(HUELLA_MINIMA, _abre))

	var anda := _cuanto_anda()
	var alto: float = (float(_forma["altura"]) - ANDAR_BAJA * anda) * _largo - _muslos[0].position.y
	var alcance := _largo * 0.998
	var radio := REDONDEO * _largo * anda
	var metas: Array[Vector3] = []
	for lado in 2:
		var signo := -1.0 if lado == 0 else 1.0
		var p := pies[lado]
		# De la articulación de la cadera a la suela (sin contar la altura de la pelvis, que sale ahora)
		var meta := Vector3(signo * huella - _cadera.position.x, p.y, -p.x) - base * _muslos[lado].position
		metas.append(meta)
		var llega := meta.y + sqrt(maxf(alcance * alcance + _rodilla_x * _rodilla_x - meta.x * meta.x - meta.z * meta.z, 0.0))
		alto = _min_suave(alto, llega, radio) if radio > 0.001 else minf(alto, llega)
	_cadera.position.y = lerpf(_cadera.position.y, alto, k)

	var al_cuerpo := base.inverse() * Basis(Vector3.RIGHT, -inclinacion)
	for lado in 2:
		var meta := al_cuerpo * (metas[lado] - Vector3(0, alto, 0))
		var rodilla := Vector3(_rodilla_x if lado == 0 else -_rodilla_x, -_muslo_v.y, -_muslo_v.x)
		# La rodilla: lo que hay que doblarla para que la pierna mida justo esa distancia
		var d := clampf(sqrt(maxf(meta.length_squared() - rodilla.x * rodilla.x, 0.0)), absf(_l1 - _l2) + 0.01, (_l1 + _l2) * 0.9999)
		var en_cadera := acos(clampf((_l1 * _l1 + d * d - _l2 * _l2) / (2.0 * _l1 * d), -1.0, 1.0))
		var en_pie := acos(clampf((_l2 * _l2 + d * d - _l1 * _l1) / (2.0 * _l2 * d), -1.0, 1.0))
		var dobla := _a1 - _a2 - en_cadera - en_pie
		# El muslo: primero de lado (que el pie caiga en su huella) y luego adelante o atrás
		var v := rodilla + Basis(Vector3.RIGHT, dobla) * Vector3(0, -_pantorrilla_v.y, -_pantorrilla_v.x)
		var de_lado := asin(clampf(meta.x / maxf(Vector2(v.x, v.y).length(), 0.01), -1.0, 1.0)) - atan2(v.x, -v.y)
		var y := v.x * sin(de_lado) + v.y * cos(de_lado)
		var adelante := wrapf(atan2(meta.z, meta.y) - atan2(v.z, y), -PI, PI)
		_muslos[lado].rotation = _muslos[lado].rotation.lerp(Vector3(adelante, 0.0, de_lado), k)
		_rodillas[lado].rotation = _rodillas[lado].rotation.lerp(Vector3(dobla, 0.0, 0.0), k)


## 1 andando, 0 corriendo o en otra forma (sale de cuánto se parece la forma actual a "andar").
func _cuanto_anda() -> float:
	var apoyo_andar: float = FORMAS["andar"]["apoyo"]
	var apoyo_correr: float = FORMAS["correr"]["apoyo"]
	return clampf((float(_forma["apoyo"]) - apoyo_correr) / (apoyo_andar - apoyo_correr), 0.0, 1.0) * amplitud


## El menor de dos números, pero sin esquina cuando se cruzan (nunca da más que el menor de verdad:
## la pierna siempre llega al suelo).
func _min_suave(a: float, b: float, radio: float) -> float:
	var h := maxf(radio - absf(a - b), 0.0) / radio
	return minf(a, b) - h * h * radio * 0.25


## Posición de un pie en un momento del ciclo: x = adelante, y = cuánto se levanta.
func _pie(c: float, recorrido: float, apoyo: float, alzada: float) -> Vector2:
	var u := fposmod(c, 1.0)
	var x := 0.0
	var y := 0.0
	if u < apoyo:
		# Apoyado: va de delante a atrás a la misma velocidad que avanza el cuerpo
		x = recorrido * (0.5 - u / apoyo)
	else:
		# En el aire: vuelve adelante. Empieza y acaba a la velocidad del pie apoyado (curva de Hermite),
		# así no hay tirones al despegar ni al pisar
		var t := (u - apoyo) / (1.0 - apoyo)
		var tangente := -recorrido * (1.0 - apoyo) / apoyo
		var t2 := t * t
		var t3 := t2 * t
		x = (2.0 * t3 - 3.0 * t2 + 1.0) * (-0.5 * recorrido) + (t3 - 2.0 * t2 + t) * tangente \
			+ (-2.0 * t3 + 3.0 * t2) * (0.5 * recorrido) + (t3 - t2) * tangente
		y = sin(PI * t) * alzada
	return Vector2(x * amplitud, y * amplitud)


## Ángulos de muslo y rodilla para que la suela llegue a (adelante, abajo) desde la cadera.
func _ik(adelante: float, abajo: float, inclinacion: float) -> Vector2:
	var objetivo := _girar2(Vector2(adelante, abajo), -inclinacion)  # visto desde el cuerpo inclinado
	var d := clampf(objetivo.length(), absf(_l1 - _l2) + 0.01, (_l1 + _l2) * 0.9999)
	var hacia := atan2(objetivo.x, objetivo.y)  # ángulo de la línea cadera-pie (0 = recto abajo)
	var en_cadera := acos(clampf((_l1 * _l1 + d * d - _l2 * _l2) / (2.0 * _l1 * d), -1.0, 1.0))
	var en_pie := acos(clampf((_l2 * _l2 + d * d - _l1 * _l1) / (2.0 * _l2 * d), -1.0, 1.0))
	var muslo := hacia + en_cadera  # la rodilla va por delante
	var pantorrilla := hacia - en_pie
	var giro_muslo := muslo - _a1
	var r := Vector2(giro_muslo, pantorrilla - _a2 - giro_muslo)
	if is_equal_approx(_ancho, 1.0):
		return r
	# Muñeco más ancho o más estrecho: el muslo escalado de lado "aplasta" la pantorrilla al doblar la
	# rodilla. Se corrige con unos pocos tanteos (método de Newton) a partir de la solución de arriba.
	objetivo = objetivo.normalized() * d
	for i in 4:
		var f := _suela(r)
		var falta := objetivo - f
		if falta.length() < 0.0005:
			break
		var e := 0.001
		var da := (_suela(r + Vector2(e, 0)) - f) / e
		var db := (_suela(r + Vector2(0, e)) - f) / e
		var det := da.x * db.y - da.y * db.x
		if absf(det) < 1e-6:
			break
		r += Vector2((falta.x * db.y - falta.y * db.x) / det, (da.x * falta.y - da.y * falta.x) / det)
	return r


## Dónde queda la suela (adelante, abajo) desde la cadera con estos giros de muslo y rodilla.
func _suela(giros: Vector2) -> Vector2:
	var p := _girar2(_pantorrilla_v, giros.y)
	p.x *= _ancho  # la escala del muslo afecta a todo lo que cuelga de él
	return _girar2(_muslo_v + p, giros.x)


## Gira un vector (adelante, abajo) hacia delante.
func _girar2(v: Vector2, t: float) -> Vector2:
	return Vector2(v.x * cos(t) + v.y * sin(t), -v.x * sin(t) + v.y * cos(t))
