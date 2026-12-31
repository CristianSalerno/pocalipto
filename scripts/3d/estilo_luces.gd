extends RefCounted
## ESTILO DE LAS LUCES: dos versiones de la iluminación, para comparar.
##   - Luces nuevas (de fábrica): noche de terror, al estilo Silent Hill. Muy poca luz ambiente
##     (lo lejano se pierde en negro), una bruma densa que solo se ve donde le da una luz
##     (los conos de la linterna, las farolas y los faros), linterna con sombras duras y un
##     anillo en el haz, halo del personaje sutil, luna azulada que casi no alumbra la bruma.
##   - Luces de antes: como estaba el juego hasta el 19/12/2026.
## La opción vive en Ajustes.luces_nuevas (las de antes solo se usan para sacar capturas de
## comparación: POCALIPTO_LUCES_VIEJAS=1, ver tools/capturas_luz/). Cada luz se configura al
## crearla con estas funciones; aplicar_a_todo() las vuelve a aplicar a todas si cambia la opción.
## Los valores que cambian con la hora (ambiente, niebla, luna...) están en mundo_3d.gd,
## en _actualizar_dia_y_noche(), que mira la misma opción.


static func nuevas() -> bool:
	return Ajustes.luces_nuevas


## Farola de la calle (SpotLight3D que apunta hacia abajo). La enciende el mundo de noche.
static func farola(l: SpotLight3D) -> void:
	if nuevas():
		l.spot_range = 16.0
		l.spot_angle = 61.0  # (Pablo, barras de luces 21/12)
		l.spot_angle_attenuation = 1.1  # borde entre luz y oscuridad bien suave
		l.light_color = Color(1.0, 0.85, 0.69)  # cálida pero casi blanca
		l.light_volumetric_fog_energy = 0.2  # poca luz en el aire (más hacía una nube que tapaba); el cono es una malla (atrezo.gd)
		l.light_size = 0.0  # sombras duras
	else:
		l.spot_range = 7.0
		l.spot_angle = 55.0
		l.spot_angle_attenuation = 1.0
		l.light_color = Color(1.0, 0.78, 0.5)
		l.light_volumetric_fog_energy = 1.0
		l.light_size = 0.0


## Faro de un coche. Solo se enciende en el coche que conduces.
static func faro_coche(l: SpotLight3D) -> void:
	if nuevas():
		# (22/12) Antes alumbraban la bruma justo delante de la cámara y desde dentro se veía menos
		# que apagados. Como la linterna: nada de luz en la bruma, y mucha más en el camino.
		l.spot_range = 42.0
		l.spot_angle = 34.0
		l.spot_attenuation = 0.85
		l.spot_angle_attenuation = 0.85
		l.light_energy = 60.0
		l.light_volumetric_fog_energy = 0.0
		l.shadow_enabled = Ajustes.calidad_alta
	else:
		l.spot_range = 16.0
		l.spot_angle = 28.0
		l.spot_angle_attenuation = 1.0
		l.light_energy = 6.0
		l.light_volumetric_fog_energy = 1.0
		l.shadow_enabled = false


## Faro de la bici eléctrica.
static func faro_bici(l: SpotLight3D) -> void:
	if nuevas():
		# (21/12) Antes alumbraba la bruma justo delante de la cámara (una nube rara en el aire) y
		# poco la calle. Ahora: nada de luz en la bruma (como la linterna del celular) y un haz
		# más fuerte, más largo y un poco más ancho que sí ilumina el camino.
		l.spot_range = 24.0
		l.spot_angle = 32.0
		l.spot_attenuation = 0.9  # llega lejos antes de apagarse
		l.spot_angle_attenuation = 0.85  # centro lleno, borde suave
		l.light_energy = 14.0
		l.light_volumetric_fog_energy = 0.0
	else:
		l.spot_range = 14.0
		l.spot_angle = 26.0
		l.light_energy = 3.5
		l.light_volumetric_fog_energy = 1.0


## El haz de la linterna de mano (tecla L).
static func linterna(l: SpotLight3D) -> void:
	l.spot_angle = 24.0
	if nuevas():
		# Haz estrecho y fuerte: alumbra lo que apuntas y nada más. Fuera del haz, oscuridad.
		l.spot_angle = 21.0
		l.spot_range = 22.0
		l.spot_attenuation = 1.0  # se apaga con la distancia: no llega al horizonte
		l.spot_angle_attenuation = 0.9
		l.light_energy = 18.0
		l.light_volumetric_fog_energy = 0.4  # el haz se ve donde hay bruma, sin hacer una bola de brillo
		l.light_size = 0.0  # sombras duras
		l.shadow_blur = 0.15
		l.shadow_bias = 0.03
		l.shadow_normal_bias = 0.6
		l.light_projector = _textura_haz()  # centro caliente y un anillo, como una linterna de verdad
	else:
		l.spot_range = 20.0
		l.spot_angle_attenuation = 0.8
		l.light_energy = 5.0
		l.light_volumetric_fog_energy = 1.0
		l.light_size = 0.0


## La linterna del celular (su LED): la misma luz que la linterna de mano, con sombras y el mismo
## dibujo del haz, pero más ancha, más corta y más floja. Alrededor, oscuridad.
static func linterna_celular(l: SpotLight3D) -> void:
	linterna(l)
	l.light_color = Color(0.9, 0.95, 1.0)  # LED, más fría
	if nuevas():
		l.spot_angle = 27.0  # (Pablo, barras de luces 21/12)
		l.spot_range = 14.0
		l.spot_attenuation = 1.3  # fuerte de cerca y se va apagando a lo lejos (sin llegar al horizonte)
		l.spot_angle_attenuation = 0.85  # centro bien lleno de luz, el borde se apaga
		l.light_energy = 96.0
		l.light_volumetric_fog_energy = 0.0  # la luz sale de los ojos: si alumbra la bruma, se ve todo blanco (una nube)
		l.shadow_blur = 0.6   # sombras un poco más blandas que la linterna de verdad (el LED es más ancho)
	else:
		l.spot_angle = 40.0
		l.spot_range = 10.0
		l.light_energy = 3.5
	l.shadow_enabled = true
	# Ni los brazos de primera persona (capa 19) ni el cuerpo de Guido (capa 2) tapan su luz
	l.light_cull_mask = 0xFFFFF & ~(1 << 18)
	l.shadow_caster_mask = 0xFFFFF & ~(1 << 18) & ~(1 << 1)


static var _haz: Texture2D


## Dibujo del haz de la linterna (lo que "proyecta" la luz): centro brillante, un anillo
## un poco más fuerte y el borde que se apaga. Se hace una vez con un degradado redondo.
static func _textura_haz() -> Texture2D:
	if _haz == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.18, 0.42, 0.55, 0.62, 0.8, 1.0])
		g.colors = PackedColorArray([
			Color(1, 1, 1), Color(0.92, 0.92, 0.92), Color(0.55, 0.55, 0.55),
			Color(0.7, 0.7, 0.7), Color(0.38, 0.38, 0.38), Color(0.12, 0.12, 0.12), Color(0, 0, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 256
		t.height = 256
		_haz = t
	return _haz


## El halo de luz alrededor del personaje y su luz de relleno. Con luces nuevas es sutil:
## un poco de luz a tus pies para que veas dónde pisas, no una lámpara.
static func halo_jugador(halo: OmniLight3D, relleno: OmniLight3D) -> void:
	halo.omni_range = 5.5 if nuevas() else 7.0
	# (31/12) Va siempre con el jugador, así que su sombra se rehace en cada fotograma: 2 caras y no las 6 del cubo
	halo.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID if Ajustes.con_ahorro("luz_justa") else OmniLight3D.SHADOW_CUBE
	halo.omni_attenuation = 1.8 if nuevas() else 1.2
	halo.light_volumetric_fog_energy = 0.0 if nuevas() else 1.0  # sin bola de bruma brillante alrededor
	halo.set_meta("energia", 1.5 if nuevas() else 3.2)
	relleno.light_volumetric_fog_energy = 0.0 if nuevas() else 1.0
	relleno.set_meta("energia", 0.3 if nuevas() else 0.7)


## La luna: con luces nuevas, sombras suaves y no del todo negras, y algo de luz en la niebla.
static func luna(l: DirectionalLight3D) -> void:
	l.shadow_opacity = 1.0
	l.shadow_blur = 0.5 if nuevas() else 1.0  # sombras marcadas
	l.light_angular_distance = 0.2 if nuevas() else 0.0
	# Casi no alumbra la bruma: si no, toda la niebla brilla y se ve una pared blanca al fondo
	l.light_volumetric_fog_energy = 0.04 if nuevas() else 1.0


## Lo fijo del ambiente (lo que cambia con la hora está en mundo_3d.gd).
static func entorno(e: Environment) -> void:
	if nuevas():
		e.volumetric_fog_length = 40.0
		# Sin luz ambiente dentro de la niebla: la bruma es negra y solo se ve donde le da una luz
		e.volumetric_fog_ambient_inject = 0.0
		# La luz se esparce sobre todo hacia delante: los conos brillan más cuando miras hacia la luz
		e.volumetric_fog_anisotropy = 0.45
		e.volumetric_fog_detail_spread = 1.2  # más detalle cerca de la cámara (haces nítidos)
		e.volumetric_fog_temporal_reprojection_amount = 0.85
		# Poco brillo alrededor de las luces: solo lo muy fuerte (bombillas) hace halo. La linterna
		# ilumina lo que toca en vez de hacer una mancha de brillo.
		e.glow_intensity = 0.3
		e.glow_hdr_threshold = 1.6
		e.glow_bloom = 0.0
		# La bruma también tapa el cielo: así no queda una raya recta en el horizonte
		e.volumetric_fog_sky_affect = 1.0
	else:
		e.volumetric_fog_length = 40.0
		e.volumetric_fog_ambient_inject = 0.15
		e.volumetric_fog_anisotropy = 0.2
		e.volumetric_fog_detail_spread = 2.0
		e.volumetric_fog_sky_affect = 1.0


## Vuelve a aplicar el estilo a todas las luces que ya existen (al cambiar la opción).
static func aplicar_a_todo(mundo: Node) -> void:
	entorno(mundo.entorno)
	luna(mundo.luna)
	linterna(mundo.foco)
	if mundo.get("movil") and mundo.movil.get("luz"):
		linterna_celular(mundo.movil.luz)
	halo_jugador(mundo.jugador.linterna, mundo.jugador.relleno)
	for f in mundo.get_tree().get_nodes_in_group("farolas"):
		farola(f)
	for coche in mundo.get_tree().get_nodes_in_group("vehiculos"):
		for f in coche.faros:
			faro_coche(f)
	for b in mundo.get_tree().get_nodes_in_group("bicis"):
		if b.faro:
			faro_bici(b.faro)
