extends Node
## EL JUGADOR Y EL AGUA (va colgado del jugador: scripts/3d/jugador_3d.gd).
##
## Dentro del agua:
##   - Te hundes según lo honda que es (el muñeco baja hasta el fondo) y vas más lento.
##   - Con más de 0,45 m no puedes correr ni rodar. Al andar chapoteas: haces más ruido.
##   - Los infectados no entran: si te alejas un poco de la orilla, no te alcanzan.
##   - Si el agua llega a la mochila (0,95 m) se estropea lo que no aguanta el agua
##     (ver "al_mojarse" en datos/objetos.gd). Antes te avisa.
## Al salir vas MOJADO (de 0 a 1, en supervivencia.mojado):
##   - Gotea, la ropa se ve oscura hasta donde te llegó el agua y los pasos suenan más.
##   - La energía se recupera más despacio.
##   - De noche, mojado y a la intemperie, pasas frío: pierdes salud poco a poco.
##   - Se seca solo con el tiempo: rápido bajo techo, lento de noche. La lluvia también moja.

const Agua = preload("res://scripts/3d/agua.gd")

const SECADO_DIA := 1.0 / 90.0  # por minuto del juego: seco en hora y media
const SECADO_NOCHE := 1.0 / 220.0
const SECADO_TECHO := 1.0 / 45.0  # dentro de una casa
const MOJA_LLUVIA := 1.0 / 25.0  # la lluvia te moja (sin techo), hasta MAX_LLUVIA
const MAX_LLUVIA := 0.7
const FRIO_POR_HORA := 4.0  # salud por hora de juego, empapado y de noche
const TIEMPO_MOCHILA := 1.2  # segundos con el agua en la mochila antes de que se moje

var jugador: Node3D
var agua: Node  # scripts/3d/agua.gd
var hondo := 0.0  # metros de agua donde estás
var fondo := 0.0  # altura del fondo que pisas
var empapado: Node = null  # scripts/modulos/empapado.gd, si "mojado_pesa" está prendido
var _hundido := 0.0  # lo que baja el muñeco (suave)
var _antes_hondo := 0.0
var _t_mochila := 0.0
var _mochila_mojada := false  # ya se mojó en esta zambullida
var _avisado_mochila := false
var _avisado_frio := false
var _t_quieto := 0.0
var _minutos_antes := -1.0
var _gotas: CPUParticles3D
var _mat_mojado: ShaderMaterial
var _piezas_mojadas := false


const FLOTA := 1.32  # con más agua que esto, flotas


func _ready() -> void:
	jugador = get_parent()
	_mat_mojado = ShaderMaterial.new()
	_mat_mojado.shader = load("res://shaders/mojado.gdshader")
	_crear_gotas.call_deferred()


func _mundo() -> Node:
	return jugador.get_parent() if jugador else null


func _supervivencia() -> Node:
	return jugador.supervivencia


func mojado() -> float:
	var s := _supervivencia()
	return s.mojado if s else 0.0


# ---------------------------------------------------------------- cada fotograma

func _physics_process(delta: float) -> void:
	if agua == null or not is_instance_valid(agua):
		agua = Agua.de(jugador)
		if agua == null:
			return
	var activo: bool = agua.activa() and jugador.vehiculo == null and not jugador.muerto
	var r: Vector2 = agua.en(jugador.global_position) if activo else Vector2.ZERO
	hondo = r.x
	fondo = r.y
	jugador.en_agua = hondo
	var movimiento := Vector2(jugador.velocity.x, jugador.velocity.z).length()

	# El muñeco se hunde hasta el fondo (no durante el salto de una valla)
	var objetivo := 0.0
	if hondo > 0.0:
		objetivo = clampf(fondo, -(Agua.PROFUNDIDAD_MAX + 0.1), 0.0) - jugador.global_position.y
		if hondo > FLOTA:  # en una piscina honda no haces pie: flotas
			objetivo = fondo + hondo - FLOTA + 0.035 * sin(Time.get_ticks_msec() * 0.0021) - jugador.global_position.y
	elif fondo != 0.0:
		objetivo = fondo - jugador.global_position.y  # piscina vacía (abajo) o helada (arriba)
	_hundido = lerpf(_hundido, objetivo, 1.0 - exp(-9.0 * delta))
	if jugador.tiempo_saltando <= 0.0 and jugador.vehiculo == null:
		jugador.modelo.position.y = _hundido

	# Entrar al agua de golpe: salpica
	var sup: float = fondo + hondo
	if hondo > 0.05 and _antes_hondo <= 0.05:
		agua.salpicar(jugador.global_position, clampf(0.4 + movimiento * 0.12, 0.4, 1.3), sup)
	_antes_hondo = hondo

	# Estela y ondas mientras estás dentro
	if hondo > 0.0:
		agua.estela(0, jugador.global_position, clampf(movimiento / 3.0, 0.15, 1.0), 0.32)
		if movimiento < 0.3:
			_t_quieto -= delta
			if _t_quieto <= 0.0:
				_t_quieto = randf_range(1.2, 2.2)
				agua.onda(jugador.global_position, 0.25)
	else:
		agua.estela(0, Vector3.ZERO, 0.0)

	_mojarse(delta)
	_mochila(delta)
	_efectos_visuales(delta)


## Un paso dentro del agua (lo llama el jugador en vez del sonido de pisada).
func paso_en_agua() -> void:
	if agua == null:
		return
	var p: Vector3 = jugador.global_position
	var delante := Vector3(jugador.velocity.x, 0, jugador.velocity.z).normalized() * 0.25
	var fuerza := clampf(0.25 + (1.0 - hondo) * 0.25, 0.15, 0.55)
	agua.salpicar(p + delante, fuerza, fondo + hondo, false)  # las gotas se ven; el sonido va aparte, suave
	if SonidoVivo.raiz != null:
		var corre: bool = jugador.modo == "correr"
		if SonidoVivo.on("pasos_nuevos"):
			var pisadas: Node = SonidoVivo.parte("Pisadas")
			pisadas.sonar("agua", p, pisadas.VOLUMEN + (3.5 if corre else 0.0))
			return
		SonidoVivo.emitir("pasos/agua", p + Vector3(0, 0.05, 0), &"Pasos", linear_to_db(0.35 if corre else 0.22), randf_range(0.92, 1.08), 16.0)


## Ruido extra para los infectados: chapotear se oye; ir empapado hace "chof chof".
func ruido_extra() -> float:
	var anda: bool = Vector2(jugador.velocity.x, jugador.velocity.z).length() > 0.3
	if not anda:
		return 0.0
	if hondo > 0.0:
		return 0.8
	return empapado.ruido_pies() if empapado else mojado() * 0.3


# ---------------------------------------------------------------- mojarse y secarse

func _mojarse(delta: float) -> void:
	var s := _supervivencia()
	if s == null:
		return
	if hondo > 0.0:
		# Te moja el agua hasta donde te llega (algo más al moverte: salpica)
		var anda: bool = Vector2(jugador.velocity.x, jugador.velocity.z).length() > 0.3
		var nivel := hondo + (0.12 if anda else 0.03)
		s.altura_mojado = maxf(s.altura_mojado, nivel)
		var meta := clampf(0.35 + hondo * 0.55, 0.0, 1.0)
		if s.mojado < meta:
			s.mojado = minf(meta, s.mojado + delta * 1.5)
	_secarse()
	if s.mojado <= 0.001:
		s.altura_mojado = 0.0


## Pasa el tiempo del juego: secarse, la lluvia y el frío.
func _secarse() -> void:
	var mundo := _mundo()
	var s := _supervivencia()
	if mundo == null or mundo.get("reloj") == null:
		return
	var reloj: Node = mundo.reloj
	var ahora: float = (reloj.dia - 1) * 1440.0 + reloj.minutos
	if _minutos_antes < 0.0 or ahora < _minutos_antes or ahora - _minutos_antes > 120.0:
		_minutos_antes = ahora  # (al empezar, al cargar o al dormir)
		return
	var minutos := ahora - _minutos_antes
	_minutos_antes = ahora
	if minutos <= 0.0:
		return
	var techo := _bajo_techo()
	var noche: bool = reloj.luz_del_dia() < 0.25
	var llueve: float = mundo.clima.valor("lluvia") if mundo.get("clima") else 0.0
	if hondo <= 0.0:
		var ritmo := SECADO_TECHO if techo else (SECADO_NOCHE if noche else SECADO_DIA)
		if llueve > 0.3 and not techo:
			ritmo = 0.0
			var pasa: float = empapado.deja_pasar_lluvia() if empapado else 1.0
			if s.mojado < MAX_LLUVIA * pasa:
				s.mojado = minf(MAX_LLUVIA * pasa, s.mojado + MOJA_LLUVIA * pasa * llueve * minutos)
				s.altura_mojado = maxf(s.altura_mojado, 1.8)  # la lluvia moja de arriba abajo
		if empapado:
			ritmo *= empapado.factor_secado()
		s.mojado = maxf(0.0, s.mojado - ritmo * minutos)
	# Frío: empapado, de noche y sin techo
	if s.mojado > 0.4 and noche and not techo and not Fisica.on("frio"):  # (con "frio", lo lleva scripts/modulos/frio.gd)
		s.sumar("salud", -FRIO_POR_HORA * Personajes.rasgo("frio") * s.mojado * minutos / 60.0)
		if not _avisado_frio:
			_avisado_frio = true
			_mensaje("You're soaked and freezing — get under a roof to dry off", 3.5)
	elif s.mojado < 0.2:
		_avisado_frio = false


func _bajo_techo() -> bool:
	var mundo := _mundo()
	if mundo == null or not mundo.has_method("_letra"):
		return false
	var p: Vector3 = jugador.global_position
	return mundo._letra(floori(p.x), floori(p.z)) in mundo.INTERIOR


# ---------------------------------------------------------------- la mochila

func _mochila(delta: float) -> void:
	if hondo >= Agua.PROFUNDIDAD_MOCHILA:
		_t_mochila += delta
		if _t_mochila >= TIEMPO_MOCHILA and not _mochila_mojada:
			_mochila_mojada = true
			mojar_mochila()
	else:
		_t_mochila = 0.0
		if hondo < Agua.PROFUNDIDAD_MOCHILA - 0.15:
			_mochila_mojada = false
	# Aviso antes de que llegue a la mochila
	if hondo > Agua.PROFUNDIDAD_MOCHILA - 0.18 and hondo < Agua.PROFUNDIDAD_MOCHILA and not _avisado_mochila:
		_avisado_mochila = true
		if _hay_cosas_delicadas():
			_mensaje("Careful: any deeper and your backpack gets wet", 2.5)
	elif hondo < Agua.PROFUNDIDAD_MOCHILA - 0.35:
		_avisado_mochila = false


func _hay_cosas_delicadas() -> bool:
	var mundo := _mundo()
	if mundo == null or mundo.get("mochila") == null:
		return false
	for nombre in mundo.mochila.contenido:
		if mundo.mochila.datos_de(nombre).has("al_mojarse"):
			return true
	return false


## El agua llega a la mochila: lo que no aguanta el agua se estropea o cambia
## ("al_mojarse" en datos/objetos.gd: la letra en la que se convierte, o "" si se pierde).
func mojar_mochila() -> void:
	var mundo := _mundo()
	if mundo == null or mundo.get("mochila") == null:
		return
	if empapado:
		empapado.al_hundir_mochila()
	var mochila: Node = mundo.mochila
	if mochila.infinito:
		return
	var partes := []
	for nombre in mochila.contenido.keys():
		var datos: Dictionary = mochila.datos_de(nombre)
		if not datos.has("al_mojarse"):
			continue
		var cuantos: int = mochila.cantidad(nombre)
		if cuantos <= 0:
			continue
		mochila.quitar(nombre, cuantos)
		var en: String = datos["al_mojarse"]
		if en == "":
			partes.append("%d %s ruined" % [cuantos, nombre])
		else:
			var nuevo: String = mochila.datos_de_tipo(en)["nombre"]
			mochila.anadir(en, cuantos)
			partes.append("%d %s → %s" % [cuantos, nombre, nuevo])
	if partes.is_empty():
		_mensaje("Your backpack got soaked (nothing was ruined)", 2.5)
	else:
		_mensaje("Your backpack got soaked: " + ", ".join(partes), 4.5)


func _mensaje(texto: String, segundos: float) -> void:
	var mundo := _mundo()
	if mundo and mundo.get("hud") and mundo.hud.has_method("mostrar_mensaje"):
		mundo.hud.mostrar_mensaje(texto, segundos)


# ---------------------------------------------------------------- cómo se ve

func _crear_gotas() -> void:
	_gotas = CPUParticles3D.new()
	_gotas.amount = 24
	_gotas.lifetime = 0.7
	_gotas.local_coords = false
	_gotas.emitting = false
	_gotas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_gotas.emission_box_extents = Vector3(0.22, 0.35, 0.15)
	_gotas.direction = Vector3.DOWN
	_gotas.spread = 10.0
	_gotas.initial_velocity_min = 0.0
	_gotas.initial_velocity_max = 0.3
	_gotas.gravity = Vector3(0, -9.8, 0)
	_gotas.scale_amount_min = 0.6
	_gotas.scale_amount_max = 1.0
	var malla := QuadMesh.new()
	malla.size = Vector2(0.018, 0.045)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.82, 0.9, 1.0, 0.6)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.roughness = 0.05
	malla.material = m
	_gotas.mesh = malla
	_gotas.position.y = 0.7
	jugador.modelo.add_child(_gotas)


func _efectos_visuales(delta: float) -> void:
	var m := mojado()
	var s := _supervivencia()
	if _gotas:
		_gotas.emitting = m > 0.12 and jugador.vehiculo == null and jugador.visible
		var alto: float = minf(s.altura_mojado if s else 0.0, 1.5)
		_gotas.position.y = clampf(alto * 0.5, 0.15, 0.9)
		_gotas.emission_box_extents.y = clampf(alto * 0.45, 0.08, 0.6)
	# Ropa oscura hasta la altura del agua
	if m > 0.01 and not _piezas_mojadas:
		_poner_capa_mojada(true)
	elif m <= 0.01 and _piezas_mojadas:
		_poner_capa_mojada(false)
	if _piezas_mojadas:
		_mat_mojado.set_shader_parameter("pies_y", jugador.global_position.y + jugador.modelo.position.y)
		_mat_mojado.set_shader_parameter("altura", s.altura_mojado if s else 0.0)
		_mat_mojado.set_shader_parameter("cuanto", clampf(m * 1.4, 0.0, 1.0))


## Pone (o quita) la capa de "ropa mojada" en todas las piezas del muñeco.
## Si la pieza ya tenía una capa (la silueta que se ve a través de las paredes), la mojada
## va delante y la otra detrás (next_pass), así siguen las dos.
func _poner_capa_mojada(poner: bool) -> void:
	_piezas_mojadas = poner
	for n in jugador.modelo.find_children("*", "GeometryInstance3D", true, false):
		if n == _gotas or n is GPUParticles3D or n is CPUParticles3D:
			continue
		var g: GeometryInstance3D = n
		if poner:
			if g.material_overlay == _mat_mojado or g.has_meta("capa_antes_de_mojar"):
				continue
			g.set_meta("capa_antes_de_mojar", g.material_overlay)
			if g.material_overlay != null:
				# Una copia de la capa mojada que lleva detrás la que ya había
				var copia: ShaderMaterial = _mat_mojado
				if _mat_mojado.next_pass == null:
					_mat_mojado.next_pass = g.material_overlay
				elif _mat_mojado.next_pass != g.material_overlay:
					copia = _mat_mojado  # (todas las piezas comparten la misma silueta)
				g.material_overlay = copia
			else:
				g.material_overlay = _mat_mojado
		elif g.has_meta("capa_antes_de_mojar"):
			g.material_overlay = g.get_meta("capa_antes_de_mojar")
			g.remove_meta("capa_antes_de_mojar")
