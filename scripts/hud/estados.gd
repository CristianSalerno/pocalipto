extends Control
## COLUMNA DE ESTADOS (HUD nuevo, a la derecha, debajo del reloj).
## Cada "estado" es algo que le pasa a la persona y que cambia cómo juega: mojado, frío, radiación,
## herido, hambriento... Se ve como un chip: un icono sobre una mancha oscura y un aro de color que
## dice CUÁNTO (0..1). Aparece con una animación corta cuando empieza y se va solo cuando acaba.
## Al aparecer (o al empeorar), unos segundos sale al lado en chiquito su nombre y su efecto
## ("Wet · slower energy recovery"); después queda solo el icono.
## Arriba van los más graves (gravedad 4 = crítico, 1 = leve). Con gravedad 4 el icono late en rojo.
##
## CÓMO AÑADIR UN ESTADO NUEVO (por ejemplo "sangrando" o "envenenado"):
##   1. Si el juego ya lo calcula en algún sitio: añade una entrada a _definir() con una función
##      "intensidad" que lo lea (devuelve 0 si no está activo, o de 0.01 a 1 si sí).
##   2. Si es un efecto que pone otro código (un golpe, una comida mala...): defínelo con
##      "manual": true y desde fuera llama  hud.estados.poner("sangrando", 0.7)  y  quitar("sangrando").
##   3. Desde otro script también se puede registrar uno entero:  hud.estados.registrar({...}).
## Campos de una definición:
##   id, nombre (inglés), efecto (inglés; texto o Callable que lo devuelve), color, icono (ver
##   scripts/hud/iconos_tinta.gd; "svg:hambre" usa el dibujo SVG), intensidad (Callable -> 0..1),
##   gravedad (número o Callable -> 1..4), late (opcional: Callable -> latidos por segundo),
##   aro (opcional: Callable -> 0..1 si el aro debe mostrar otra cosa que la intensidad),
##   nombre_dinamico (opcional: Callable -> nombre según lo grave que esté),
##   aviso (opcional: Callable -> texto; el nombre y el efecto vuelven a salir cuando este cambia, y no con cada
##   cambio del efecto: para efectos con números que se mueven todo el rato). "icono" también puede ser Callable.
## Aquí solo se MUESTRA lo que el juego ya calcula: los efectos de verdad están en
## scripts/supervivencia.gd, scripts/3d/jugador_agua.gd y scripts/3d/mundo_3d.gd.

const Estilo = preload("res://scripts/hud/estilo_papel.gd")
const Iconos = preload("res://scripts/hud/iconos_tinta.gd")

const ALTO := 34.0  # alto de cada fila
const RADIO := 14.0  # radio del chip
const SEGUNDOS_TEXTO := 3.5  # lo que se ve el nombre y el efecto al aparecer
const CADA := 0.2  # cada cuánto se miran los estados (no hace falta cada fotograma)

var hud: Node  # el HUD (de ahí saca la supervivencia, el mundo y el geiger)
var definiciones: Array[Dictionary] = []
var _por_id := {}
var _manuales := {}  # id -> intensidad (los estados que pone otro código)
var _chips: Array[Dictionary] = []  # los que se ven: {def, alfa, y, intensidad, aro, gravedad, texto_t, efecto, saliendo, pop}
var _espera := 0.0
var _tiempo := 0.0
var _firma := -1.0
var _fuente: Font
var _fondo: StyleBoxFlat


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fuente = Estilo.fuente(Estilo.FUENTE_HUD)
	_fondo = Estilo.caja_mancha(100, 0)
	custom_minimum_size = Vector2(320, 0)
	_definir()


# ------------------------------------------------------------------ definiciones

func _definir() -> void:
	registrar({"id": "lluvia_acida", "nombre": "Acid rain", "efecto": "burns you · find a roof or a car",
		"color": Estilo.RADIACION, "icono": "lluvia_acida", "gravedad": 4,
		"intensidad": func(): return 1.0 if _geiger("acido") else 0.0})
	registrar({"id": "radiacion", "nombre": "Radiation", "efecto": _efecto_radiacion,
		"nombre_dinamico": func(): return "Radiation sickness" if _sup("radiacion") > 75.0 else "Radiation",
		"color": Estilo.RADIACION, "icono": "trebol", "gravedad": _gravedad_radiacion,
		"intensidad": _intensidad_radiacion, "aro": func(): return _sup("radiacion") / 100.0,
		"late": func(): return 0.8 + clampf(float(_geiger("nivel")), 0.0, 2.0) * 3.0})
	registrar({"id": "frio", "nombre": "Cold", "efecto": "wet, at night and outdoors · losing health",
		"color": Estilo.FRIO, "icono": "copo", "gravedad": 3, "intensidad": _intensidad_frio})
	registrar({"id": "herido", "nombre": "Hurt", "efecto": _efecto_herido,
		"nombre_dinamico": func(): return "Badly hurt" if _sup("salud") < 20.0 else "Hurt",
		"color": Estilo.SALUD, "icono": "venda",
		"gravedad": func(): return 4 if _sup("salud") < 20.0 else 2,
		"intensidad": func(): return clampf(1.0 - _sup("salud") / 50.0, 0.0, 1.0) if _sup("salud") < 50.0 else 0.0})
	registrar({"id": "sediento", "nombre": "Thirsty", "efecto": func(): return "losing health · drink something" if _sup("sed") <= 0.0 else "energy recovers at half",
		"nombre_dinamico": func(): return "Dehydrated" if _sup("sed") <= 0.0 else "Thirsty",
		"color": Estilo.SED, "icono": "svg:sed",
		"gravedad": func(): return 4 if _sup("sed") <= 0.0 else 2,
		"intensidad": func(): return clampf(1.0 - _sup("sed") / 25.0, 0.05, 1.0) if _sup("sed") < 25.0 else 0.0})
	registrar({"id": "hambriento", "nombre": "Hungry", "efecto": func(): return "losing health · eat something" if _sup("hambre") <= 0.0 else "energy recovers at half",
		"nombre_dinamico": func(): return "Starving" if _sup("hambre") <= 0.0 else "Hungry",
		"color": Estilo.HAMBRE, "icono": "svg:hambre",
		"gravedad": func(): return 4 if _sup("hambre") <= 0.0 else 2,
		"intensidad": func(): return clampf(1.0 - _sup("hambre") / 25.0, 0.05, 1.0) if _sup("hambre") < 25.0 else 0.0})
	registrar({"id": "mojado", "nombre": "Wet", "efecto": "slower energy recovery · noisier steps",
		"nombre_dinamico": func(): return "Soaked" if _sup("mojado") > 0.6 else "Wet",
		"color": Estilo.MOJADO, "icono": "gota", "gravedad": 1,
		"intensidad": func(): return _sup("mojado") if _sup("mojado") > 0.03 else 0.0})
	registrar({"id": "agotado", "nombre": "Exhausted", "efecto": "can't run until you catch your breath",
		"color": Estilo.ENERGIA, "icono": "agotado", "gravedad": 1,
		"intensidad": func(): return 1.0 if _jugador_dice("agotado") else 0.0,
		"aro": func(): return _sup("energia") / (hud._superviv.tope("energia") if hud and hud._superviv else 100.0)})


## Añade (o cambia) un tipo de estado. Ver los campos arriba.
func registrar(def: Dictionary) -> void:
	if not def.has("id"):
		return
	if _por_id.has(def["id"]):
		definiciones.erase(_por_id[def["id"]])
	definiciones.append(def)
	_por_id[def["id"]] = def


## Para estados "manual": los pone otro código. intensidad de 0.01 a 1 (0 lo quita).
func poner(id: String, intensidad := 1.0) -> void:
	_manuales[id] = intensidad
	_espera = 0.0


func quitar(id: String) -> void:
	_manuales.erase(id)
	_espera = 0.0


## Ids de los estados que se ven ahora (para pruebas u otros scripts).
func activos() -> Array:
	var lista := []
	for c in _chips:
		if not c["saliendo"]:
			lista.append(c["def"]["id"])
	return lista


# ------------------------------------------------------------------ lecturas del juego

func _sup(variable: String) -> float:
	var s: Node = hud._superviv if hud else null
	if s == null:
		return 100.0 if variable in ["salud", "hambre", "sed", "energia"] else 0.0
	var v = s.get(variable)
	return float(v) if v != null else 0.0


func _geiger(variable: String):
	var g = hud.geiger if hud else null
	return g.get(variable) if g else 0.0


func _jugador_dice(variable: String) -> bool:
	var m: Node = hud.mundo if hud else null
	var j = m.get("jugador") if m else null
	return j != null and bool(j.get(variable))


func _intensidad_radiacion() -> float:
	var dosis := _sup("radiacion")
	var nivel := float(_geiger("nivel"))
	if dosis < 1.0 and nivel < 0.005:
		return 0.0
	return maxf(0.05, maxf(dosis / 100.0, clampf(nivel, 0.0, 1.0)))


func _gravedad_radiacion() -> int:
	var dosis := _sup("radiacion")
	if dosis > 75.0:
		return 4
	if dosis > 40.0:
		return 3
	return 2 if float(_geiger("nivel")) > 0.005 else 1


func _efecto_radiacion() -> String:
	var dosis := _sup("radiacion")
	if dosis > 75.0:
		return "losing health fast, energy recovers at half · take anti-radiation pills"
	if dosis > 40.0:
		return "no natural healing, losing health · take anti-radiation pills"
	if float(_geiger("nivel")) > 0.005:
		return "you're soaking it up · get out of here"
	return "harmless for now · it fades slowly"


func _efecto_herido() -> String:
	if _sup("radiacion") > 40.0:
		return "radiation stops you from healing"
	if _sup("hambre") <= 50.0 or _sup("sed") <= 50.0:
		return "you only heal when fed and watered"
	return "healing slowly"


## Frío: lo mismo que mira scripts/3d/jugador_agua.gd (mojado, de noche y sin techo).
func _intensidad_frio() -> float:
	var mojado := _sup("mojado")
	if mojado <= 0.4:
		return 0.0
	var m: Node = hud.mundo if hud else null
	if m == null or m.get("reloj") == null or m.get("jugador") == null:
		return 0.0
	if m.reloj.luz_del_dia() >= 0.25:
		return 0.0
	var agua = m.jugador.get("agua_comp")
	if agua and agua.has_method("_bajo_techo") and agua._bajo_techo():
		return 0.0
	return mojado


# ------------------------------------------------------------------ cada fotograma

static func _valor(def: Dictionary, campo: String, si_no = 0.0):
	var v = def.get(campo, si_no)
	return v.call() if v is Callable else v


func _revisar() -> void:
	for def in definiciones:
		var intensidad: float
		if def.get("manual", false):
			intensidad = float(_manuales.get(def["id"], 0.0))
		else:
			intensidad = float(_valor(def, "intensidad"))
		var chip := _chip_de(def["id"])
		if intensidad > 0.0:
			var efecto := str(_valor(def, "efecto", ""))
			var nombre := str(_valor(def, "nombre_dinamico", def.get("nombre", "")))
			var gravedad := int(_valor(def, "gravedad", 1))
			var aviso := str(_valor(def, "aviso", efecto))
			if chip.is_empty():
				chip = {"def": def, "alfa": 0.0, "y": _chips.size() * ALTO, "texto_t": SEGUNDOS_TEXTO,
					"efecto": efecto, "aviso": aviso, "nombre": nombre, "gravedad": gravedad, "saliendo": false, "pop": 1.0, "aro": 0.0}
				_chips.append(chip)
			elif chip["saliendo"]:
				chip["saliendo"] = false
			if aviso != chip["aviso"] or gravedad > int(chip["gravedad"]):
				chip["texto_t"] = SEGUNDOS_TEXTO  # empeoró o cambió: se vuelve a explicar
				chip["pop"] = 1.0
			chip["efecto"] = efecto
			chip["aviso"] = aviso
			chip["nombre"] = nombre
			chip["gravedad"] = gravedad
			chip["intensidad"] = intensidad
			chip["aro"] = clampf(float(_valor(def, "aro", intensidad)), 0.0, 1.0)
		elif not chip.is_empty():
			chip["saliendo"] = true
	# Los más graves arriba (a igual gravedad, el que llegó antes)
	_chips.sort_custom(func(a, b): return int(a["gravedad"]) > int(b["gravedad"]))
	var n := 0
	for c in _chips:
		if not c["saliendo"]:
			n += 1
	custom_minimum_size.y = maxf(n, 0) * ALTO


func _chip_de(id: String) -> Dictionary:
	for c in _chips:
		if c["def"]["id"] == id:
			return c
	return {}


func _process(delta: float) -> void:
	_tiempo += delta
	_espera -= delta
	if _espera <= 0.0:
		_espera = CADA
		_revisar()
	if _chips.is_empty():
		return
	var fila := 0
	var quitar_chips := []
	for c in _chips:
		if c["saliendo"]:
			c["alfa"] = move_toward(c["alfa"], 0.0, delta / Estilo.SEGUNDOS_IRSE)
			if c["alfa"] <= 0.0:
				quitar_chips.append(c)
			continue
		c["alfa"] = move_toward(c["alfa"], 1.0, delta / Estilo.SEGUNDOS_APARECER)
		c["y"] = lerpf(c["y"], fila * ALTO, 1.0 - exp(-12.0 * delta))
		c["texto_t"] = maxf(0.0, c["texto_t"] - delta)
		c["pop"] = maxf(0.0, c["pop"] - delta * 4.0)
		fila += 1
	for c in quitar_chips:
		_chips.erase(c)
	# Redibujar solo si algo se mueve: entrando/saliendo, texto a la vista, latiendo o el aro cambia
	var firma := float(_chips.size())
	var anima := not quitar_chips.is_empty()
	for c in _chips:
		var quieto: bool = c["alfa"] >= 1.0 and c["pop"] <= 0.0 and c["texto_t"] <= 0.0 and absf(c["y"] - round(c["y"] / ALTO) * ALTO) < 0.3
		anima = anima or not quieto or c["saliendo"] or c["def"].has("late") or int(c["gravedad"]) >= 4
		firma += float(c["aro"]) * 997.0 + float(c["gravedad"]) * 13.0 + float(c["y"])
	if anima or absf(firma - _firma) > 0.001:
		_firma = firma
		queue_redraw()


func _draw() -> void:
	var x := size.x - RADIO - 2.0
	for c in _chips:
		var def: Dictionary = c["def"]
		var alfa: float = c["alfa"]
		if alfa <= 0.0:
			continue
		var centro := Vector2(x, c["y"] + ALTO * 0.5)
		var color: Color = def.get("color", Estilo.TINTA_CLARA)
		var grave := int(c["gravedad"]) >= 4
		# Latido: los que tienen "late" (radiación) y los críticos
		var pop: float = c["pop"]
		var escala := 1.0 + 0.25 * pop * pop
		if def.has("late"):
			var hz := float(_valor(def, "late", 1.0))
			escala += 0.07 * maxf(0.0, sin(_tiempo * TAU * hz))
		elif grave:
			escala += 0.05 * maxf(0.0, sin(_tiempo * 6.0))
		escala *= lerpf(0.6, 1.0, alfa)
		var r := RADIO * escala
		draw_style_box(_fondo, Rect2(centro - Vector2(r, r), Vector2(r, r) * 2.0))
		# Aro: fondo tenue y lo lleno en su color
		draw_arc(centro, r - 1.5, 0.0, TAU, 28, Color(1, 1, 1, 0.12 * alfa), 2.0, true)
		var aro: float = c["aro"]
		if aro > 0.01:
			draw_arc(centro, r - 1.5, -PI / 2.0, -PI / 2.0 + TAU * aro, maxi(6, int(28 * aro)), Color(color, alfa), 2.4, true)
		var tinta := Estilo.TINTA_CLARA
		if grave:
			tinta = tinta.lerp(Estilo.PELIGRO, 0.5 + 0.5 * sin(_tiempo * 6.0))
		elif def.get("id") == "radiacion" or def.get("id") == "lluvia_acida":
			tinta = color
		# Chasquido del geiger: el trébol se ilumina un instante
		if def.get("id") == "radiacion" and hud and hud.geiger and hud.geiger.has_method("chasquido_reciente") and hud.geiger.chasquido_reciente():
			draw_circle(centro, r - 3.0, Color(color, 0.25 * alfa))
		Iconos.dibujar(self, str(_valor(def, "icono", "")), centro, 17.0 * escala, Color(tinta, alfa))
		# Nombre y efecto, al lado, los primeros segundos
		var t: float = c["texto_t"]
		if t > 0.0 and not c["saliendo"]:
			var a := alfa * clampf(t / 0.6, 0.0, 1.0)
			var nombre: String = c["nombre"]
			var efecto: String = c["efecto"]
			var w_n := _fuente.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			var w_e := _fuente.get_string_size(" · " + efecto, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x if efecto != "" else 0.0
			var fin := x - RADIO - 10.0
			var base := centro.y + 5.0
			var izq := fin - w_n - w_e
			draw_style_box(_fondo, Rect2(izq - 8.0, centro.y - 11.0, w_n + w_e + 16.0, 22.0))
			_texto(Vector2(izq, base), nombre, 15, Color(Estilo.PELIGRO.lerp(Estilo.TINTA_CLARA, 0.3) if grave else Estilo.TINTA_CLARA, a))
			if efecto != "":
				_texto(Vector2(izq + w_n, base), " · " + efecto, 13, Color(Estilo.TINTA_CLARA, 0.7 * a))


func _texto(p: Vector2, s: String, tam: int, col: Color) -> void:
	draw_string(_fuente, p + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0, 0, 0, 0.6 * col.a))
	draw_string(_fuente, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, col)
