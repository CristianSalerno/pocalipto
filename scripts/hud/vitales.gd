extends Control
## VITALES (HUD nuevo, abajo a la izquierda): salud, hambre, sed y energía como iconos con una
## mini barra debajo, sin números.
##   - La salud se ve siempre (tenue si está llena).
##   - Hambre, sed y energía solo cuando importan: por debajo de MOSTRAR_BAJO, cuando cambian rápido
##     (la energía al correr o rodar, la comida al comer) y unos segundos después.
##   - Por debajo del 20 % parpadean en rojo.
## Aparecen y se van con fundido, y los que quedan se corren suave (sin saltos de sitio).

const Estilo = preload("res://scripts/hud/estilo_papel.gd")
const Iconos = preload("res://scripts/hud/iconos_tinta.gd")

const VITALES := [
	# [variable, icono, color]
	["salud", "svg:salud", Estilo.SALUD],
	["hambre", "svg:hambre", Estilo.HAMBRE],
	["sed", "svg:sed", Estilo.SED],
	["energia", "svg:energia", Estilo.ENERGIA],
]
const PASO := 36.0  # ancho de cada hueco
const ICONO := 22.0
const MOSTRAR_BAJO := 60.0  # por debajo de esto se ve siempre
const RAPIDO := 1.2  # puntos por segundo: si cambia más rápido, se ve
const SEGUIR := 2.5  # segundos que sigue viéndose después de cambiar

var supervivencia: Node
var _piezas := {}  # variable -> {alfa, x, antes, ritmo, hasta}
var _fondo: StyleBoxFlat
var _ancho_fondo := 0.0
var _tiempo := 0.0
var _firma := -1.0  # resumen de lo dibujado: si no cambia, no se redibuja


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondo = Estilo.caja_mancha(12, 0)
	size = Vector2(PASO * VITALES.size() + 12.0, ICONO + 16.0)
	for v in VITALES:
		_piezas[v[0]] = {"alfa": 0.0, "x": 0.0, "antes": -1.0, "ritmo": 0.0, "hasta": 0.0}


func _valor(variable: String) -> float:
	if supervivencia == null:
		return 100.0
	return 100.0 * float(supervivencia.get(variable)) / supervivencia.tope(variable)


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	_tiempo += delta
	var x := 6.0
	var visibles := 0
	for v in VITALES:
		var p: Dictionary = _piezas[v[0]]
		var valor := _valor(v[0])
		if p["antes"] < 0.0:
			p["antes"] = valor
		var ritmo: float = (valor - p["antes"]) / delta
		p["antes"] = valor
		p["ritmo"] = lerpf(p["ritmo"], ritmo, 1.0 - exp(-6.0 * delta))
		if absf(p["ritmo"]) > RAPIDO or absf(ritmo) > 5.0:  # (un salto de golpe también cuenta)
			p["hasta"] = _tiempo + SEGUIR
		var meta := 0.0
		if v[0] == "salud":
			meta = 1.0 if (valor < 99.5 or _tiempo < p["hasta"]) else 0.45
		elif valor < MOSTRAR_BAJO or _tiempo < p["hasta"]:
			meta = 1.0
		var vel := 1.0 / (Estilo.SEGUNDOS_APARECER if meta > p["alfa"] else Estilo.SEGUNDOS_IRSE)
		p["alfa"] = move_toward(p["alfa"], meta, delta * vel)
		# Los que se ven se colocan seguidos; el resto se queda donde iba (se va con fundido)
		if meta > 0.0:
			p["x"] = lerpf(p["x"], x, 1.0 - exp(-10.0 * delta)) if p["alfa"] > 0.05 else x
			x += PASO
			visibles += 1
	_ancho_fondo = lerpf(_ancho_fondo, PASO * visibles + 6.0, 1.0 - exp(-10.0 * delta))
	# Redibujar solo si algo cambió o parpadea
	var firma := _ancho_fondo
	var parpadea := false
	for v in VITALES:
		var p: Dictionary = _piezas[v[0]]
		var valor := _valor(v[0])
		firma += p["alfa"] * 1000.0 + p["x"] * 7.0 + snappedf(valor, 0.2) * 13.0
		parpadea = parpadea or (p["alfa"] > 0.01 and valor <= 20.0)
	if parpadea or absf(firma - _firma) > 0.01:
		_firma = firma
		queue_redraw()


func _draw() -> void:
	if _ancho_fondo > 8.0:
		draw_style_box(_fondo, Rect2(0, 0, _ancho_fondo, size.y))
	var parpadeo := 0.5 + 0.5 * sin(_tiempo * 7.0)
	for v in VITALES:
		var p: Dictionary = _piezas[v[0]]
		var alfa: float = p["alfa"]
		if alfa <= 0.01:
			continue
		var valor := clampf(_valor(v[0]) / 100.0, 0.0, 1.0)
		var color: Color = v[2]
		var bajo := valor <= 0.2
		if bajo:
			color = color.lerp(Estilo.PELIGRO, parpadeo)
		var cx: float = p["x"] + PASO * 0.5 - 3.0
		var c := Vector2(cx, 6.0 + ICONO * 0.5)
		var icono_col := Color(1, 1, 1, alfa)
		if bajo:
			icono_col = Color(1, 1, 1, alfa * (0.55 + 0.45 * parpadeo))
		Iconos.dibujar(self, v[1], c, ICONO, icono_col)
		if bajo:  # tinte rojo encima del icono
			draw_circle(c, ICONO * 0.5, Color(Estilo.PELIGRO, 0.25 * parpadeo * alfa))
		var barra := Rect2(cx - 12.0, 6.0 + ICONO + 4.0, 24.0, 3.0)
		draw_rect(barra, Color(1, 1, 1, 0.16 * alfa))
		if valor > 0.0:
			draw_rect(Rect2(barra.position, Vector2(maxf(2.0, barra.size.x * valor), barra.size.y)), Color(color, alfa))
