extends Control
## INDICADOR DEL VEHÍCULO (HUD nuevo, abajo en el centro, justo encima de los hints de teclas).
##   - Bici eléctrica: una pila con su mini barra. Se ve fuerte unos segundos al subirte, al bajar
##     de 50 %, 25 % y 10 %, y cuando se vacía; el resto del tiempo queda muy tenue.
##   - Bici clásica: nada.
##   - Vehículo: la nafta o la carga; si tiene un problema (le falta algo, está muy golpeado),
##     un icono y dos palabras.

const Estilo = preload("res://scripts/hud/estilo_papel.gd")
const Iconos = preload("res://scripts/hud/iconos_tinta.gd")

const FUERTE := 3.5  # segundos que se ve fuerte después de algo importante
const TENUE := 0.25  # cómo se ve el resto del tiempo
const UMBRALES := [50.0, 25.0, 10.0]
const DatosVehiculos = preload("res://datos/vehiculos.gd")

var mundo: Node
var _bici: Node = null
var _coche: Node = null
var _bateria_antes := 100.0
var _fuerte_hasta := -1.0
var _alfa := 0.0
var _que := ""  # "bici", "coche" o ""
var _valor := 0.0  # 0..1 (batería o salud del coche)
var _texto := ""
var _tiempo := 0.0
var _fuente: Font
var _fondo: StyleBoxFlat
var _firma := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fuente = Estilo.fuente(Estilo.FUENTE_HUD)
	_fondo = Estilo.caja_mancha(12, 0)
	size = Vector2(240, 30)


func _process(delta: float) -> void:
	_tiempo += delta
	var meta := 0.0
	var que := ""
	var bici: Node = mundo.get("bici_actual") if mundo else null
	var coche: Node = mundo.get("coche_actual") if mundo else null
	if bici and bici.get("tipo") == "ebike":
		que = "bici"
		var bateria: float = bici.bateria
		if bici != _bici:
			_fuerte_hasta = _tiempo + FUERTE  # te acabas de subir
		else:
			for u in UMBRALES:
				if _bateria_antes > u and bateria <= u:
					_fuerte_hasta = _tiempo + FUERTE
			if _bateria_antes > 0.0 and bateria <= 0.0:
				_fuerte_hasta = _tiempo + FUERTE + 1.5
		_bateria_antes = bateria
		_valor = clampf(bateria / 100.0, 0.0, 1.0)
		_texto = "%d%%" % ceili(bateria) if bateria > 0.0 else "Empty"
		meta = 1.0 if _tiempo < _fuerte_hasta else TENUE
	elif coche:
		var salud: float = coche.salud
		var falta := ""
		for p in coche.partes:
			if coche.le_falta(p):
				falta = DatosVehiculos.PARTES[p].texto
		var falla: String = coche.porque_no_arranca()
		if coche.energia_max > 0.0:  # la aguja de la nafta o de la carga, como la de la bici
			var nivel: float = 100.0 * coche.energia / coche.energia_max
			if coche != _coche:
				_fuerte_hasta = _tiempo + FUERTE
			else:
				for u in UMBRALES:
					if _bateria_antes > u and nivel <= u:
						_fuerte_hasta = _tiempo + FUERTE
			_bateria_antes = nivel
			que = "bici"
			_valor = clampf(nivel / 100.0, 0.0, 1.0)
			_texto = ("%d%% charge" if coche.tipo_energia() == "electrica" else "%d%% fuel") % ceili(nivel)
			meta = 1.0 if _tiempo < _fuerte_hasta or nivel < 10.0 else 0.55
		if falla != "" or falta != "" or salud < coche.vida_max * 0.35:
			que = "coche"
			_texto = falla if falla != "" else (falta.capitalize() if falta != "" else "Badly damaged")
			_valor = clampf(salud / maxf(coche.vida_max, 1.0), 0.0, 1.0)
			meta = 1.0
	_coche = coche
	_bici = bici
	if que != "":
		_que = que
	_alfa = move_toward(_alfa, meta, delta / (Estilo.SEGUNDOS_APARECER if meta > _alfa else Estilo.SEGUNDOS_IRSE))
	if _alfa <= 0.0 and meta <= 0.0:
		_que = ""
	var firma := "%s|%.3f|%.2f|%s|%d" % [_que, _alfa, _valor, _texto, int(_tiempo * 2.5) if _parpadea() else 0]
	if firma != _firma:
		_firma = firma
		queue_redraw()


func _parpadea() -> bool:
	return _que == "bici" and _valor > 0.0 and _valor < 0.1


func _draw() -> void:
	if _alfa <= 0.01 or _que == "":
		return
	var color := Estilo.PELIGRO.lerp(Estilo.AVISO, clampf((_valor - 0.1) * 5.0, 0.0, 1.0))
	color = color.lerp(Estilo.BATERIA, clampf((_valor - 0.35) * 4.0, 0.0, 1.0))
	var icono := "pila"
	if _que == "coche":
		icono = "coche"
		color = Estilo.AVISO if _texto != "Badly damaged" else Estilo.PELIGRO
	elif _valor <= 0.0:
		color = Color(0.6, 0.6, 0.6)
	if _parpadea() and int(_tiempo * 2.5) % 2 == 0:
		color = color.darkened(0.5)
	var fuerte := _alfa > TENUE + 0.05
	var w_t := _fuente.get_string_size(_texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x if fuerte or _que == "coche" else 0.0
	var ancho := 26.0 + 6.0 + 44.0 + (8.0 + w_t if w_t > 0.0 else 0.0)
	var x0 := (size.x - ancho) * 0.5
	var cy := size.y * 0.5
	if fuerte:
		draw_style_box(_fondo, Rect2(x0 - 8.0, 0, ancho + 16.0, size.y))
	var c := Vector2(x0 + 13.0, cy)
	Iconos.dibujar(self, icono, c, 22.0, Color(Estilo.TINTA_CLARA if _que == "coche" else color, _alfa))
	if _que == "bici":
		if _valor > 0.0:  # la pila se llena por dentro
			draw_rect(Rect2(c + Vector2(-7.5, -3.5), Vector2(12.5 * _valor, 7)), Color(color, _alfa))
		else:
			Estilo.trazo(self, c + Vector2(-11, 7), c + Vector2(11, -7), Color(color, _alfa), 1.6, 0.5)
	else:
		Iconos.dibujar(self, "llave", c + Vector2(9, -7), 12.0, Color(color, _alfa))
	var barra := Rect2(x0 + 32.0, cy - 1.5, 44.0, 3.0)
	draw_rect(barra, Color(1, 1, 1, 0.16 * _alfa))
	if _valor > 0.0:
		draw_rect(Rect2(barra.position, Vector2(maxf(2.0, barra.size.x * _valor), barra.size.y)), Color(color, _alfa))
	if w_t > 0.0:
		var p := Vector2(x0 + 32.0 + 44.0 + 8.0, cy + 5.0)
		draw_string(_fuente, p + Vector2(1, 1), _texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0, 0, 0, 0.6 * _alfa))
		draw_string(_fuente, p, _texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Estilo.TINTA_CLARA, _alfa))
