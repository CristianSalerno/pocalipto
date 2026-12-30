extends "res://tools/capturas_luz/capturar.gd"
## PRUEBA DEL TRATAMIENTO "CHERNÓBIL" (scripts/3d/tratamiento.gd): en una sola carga saca fotos con y
## sin él, de día, de noche, con lluvia y en primera persona, y comprueba que al apagarlo todo vuelve
## a quedar como antes. Se corre invisible (añadir "baja" para probar la calidad gráfica baja):
##   tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 -s res://tools/capturas_luz/tratamiento.gd -- CARPETA [baja]

## nombre, hora, clima, primera persona, con tratamiento
const FOTOS := [
	["dia_antes", 13.0, "despejado", false, false], ["dia", 13.0, "despejado", false, true],
	["dia_apagado", 13.0, "despejado", false, false],
	["noche_antes", 23.0, "despejado", false, false], ["noche", 23.0, "despejado", false, true],
	["fp_noche_antes", 23.0, "despejado", true, false], ["fp_noche", 23.0, "despejado", true, true],
	["fp_dia_antes", 13.0, "despejado", true, false], ["fp_dia", 13.0, "despejado", true, true],
	["fp_lluvia_antes", 13.0, "lluvia", true, false], ["fp_lluvia", 13.0, "lluvia", true, true],
]
const ESPERA := 45  # fotogramas entre foto y foto
const MIRAR := ["ssao_radius", "ssao_intensity", "ssao_power", "ssao_light_affect", "ssao_detail", "glow_intensity",
	"glow_hdr_threshold", "glow_levels/2", "glow_levels/3", "glow_levels/4", "glow_levels/5",
	"adjustment_color_correction", "adjustment_contrast", "adjustment_saturation", "ambient_light_energy"]

var carpeta := ""
var cual := -1
var en_fp := false
var fallos := 0
var estados := {}


func _initialize() -> void:
	super()
	carpeta = OS.get_cmdline_user_args()[0]
	situacion = "dia"
	var ajustes = root.get_node("Ajustes")
	ajustes.hora_inicio = 13
	ajustes.tratamiento_visual = false
	ajustes.calidad_alta = not OS.get_cmdline_user_args().has("baja")
	DirAccess.make_dir_recursive_absolute(carpeta)


func _process(_delta: float) -> bool:
	n += 1
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	if n == 2:
		_preparar()
	if n > 2:
		_cada_fotograma()
	if n < 60:
		return false
	var paso := (n - 60) % ESPERA
	if paso == 0:
		cual += 1
		if cual >= FOTOS.size():
			print("FIN: %d fallos" % fallos)
			quit(1 if fallos > 0 else 0)
			return true
		_poner(FOTOS[cual])
	elif paso == ESPERA - 2:
		_comprobar(FOTOS[cual])
		RenderingServer.frame_post_draw.connect(_foto.bind(FOTOS[cual][0]), CONNECT_ONE_SHOT)
	return false


func _poner(f: Array) -> void:
	mundo.reloj.minutos = f[1] * 60.0
	mundo.clima.poner(f[2], 300)
	root.get_node("Ajustes").tratamiento_visual = f[4]
	if f[3] and not en_fp:
		en_fp = true
		mundo.lleva_linterna = true
		_primera_persona_sin_raton(mundo)


func _comprobar(f: Array) -> void:
	var e := {"bordes": root.screen_space_aa, "vineta": mundo.aire.vineta.visible, "capa": mundo.tratamiento.visible}
	for p in MIRAR:
		e[p] = mundo.entorno.get(p)
	estados[f[0]] = e
	if e.capa != f[4]:
		_fallo("%s: la capa no está como debe" % f[0])
	if f[0] == "dia_apagado":
		for p in e:
			var antes = estados["dia_antes"][p]
			if not (is_equal_approx(e[p], antes) if e[p] is float else e[p] == antes):
				_fallo("al apagar, %s quedó en %s y era %s" % [p, e[p], antes])


func _fallo(texto: String) -> void:
	fallos += 1
	print("FALLO: ", texto)


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png(carpeta.path_join(nombre + ".png"))
	print("foto: ", nombre)
