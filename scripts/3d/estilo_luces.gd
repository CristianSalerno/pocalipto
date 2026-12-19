extends RefCounted
## ESTILO DE LAS LUCES: dos versiones de la iluminación, para comparar.
##   - Luces nuevas (de fábrica): noche más real, con conos de luz en la bruma (niebla volumétrica),
##     farolas anaranjadas que dejan un charco de luz, faros y linterna con el haz visible,
##     luna azulada y colores apagados de noche. Idea sacada de la noche de Freedom Fleet.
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
		l.spot_range = 11.0
		l.spot_angle = 62.0
		l.spot_angle_attenuation = 0.6  # el charco de luz se difumina hacia el borde
		l.light_color = Color(1.0, 0.72, 0.42)  # vapor de sodio, anaranjada
		l.light_volumetric_fog_energy = 3.0  # se ve el cono de luz en la bruma
		l.light_size = 0.15  # sombras con el borde suave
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
		l.spot_range = 24.0
		l.spot_angle = 30.0
		l.spot_angle_attenuation = 0.8
		l.light_energy = 9.0
		l.light_volumetric_fog_energy = 2.5  # se ven los haces de los faros en la bruma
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
	l.light_energy = 5.0 if nuevas() else 3.5
	l.light_volumetric_fog_energy = 2.0 if nuevas() else 1.0


## El haz de la linterna de mano (tecla L).
static func linterna(l: SpotLight3D) -> void:
	l.spot_angle = 24.0
	if nuevas():
		l.spot_range = 24.0
		l.spot_angle_attenuation = 0.7  # el borde del haz se apaga poco a poco
		l.light_energy = 9.0
		l.light_volumetric_fog_energy = 2.0  # se ve el haz en la bruma
		l.light_size = 0.03
	else:
		l.spot_range = 20.0
		l.spot_angle_attenuation = 0.8
		l.light_energy = 5.0
		l.light_volumetric_fog_energy = 1.0
		l.light_size = 0.0


## El halo de luz alrededor del personaje y su luz de relleno.
static func halo_jugador(halo: OmniLight3D, relleno: OmniLight3D) -> void:
	halo.light_volumetric_fog_energy = 0.3 if nuevas() else 1.0  # sin bola de bruma brillante alrededor
	relleno.light_volumetric_fog_energy = 0.0 if nuevas() else 1.0


## La luna: con luces nuevas, sombras suaves y no del todo negras, y algo de luz en la niebla.
static func luna(l: DirectionalLight3D) -> void:
	l.shadow_opacity = 0.8 if nuevas() else 1.0
	l.shadow_blur = 2.0 if nuevas() else 1.0
	l.light_angular_distance = 1.0 if nuevas() else 0.0
	l.light_volumetric_fog_energy = 1.2 if nuevas() else 1.0


## Lo fijo del ambiente (lo que cambia con la hora está en mundo_3d.gd).
static func entorno(e: Environment) -> void:
	if nuevas():
		e.volumetric_fog_length = 48.0
		# Poca luz ambiente dentro de la niebla: si no, toda la bruma se ve gris y los conos no destacan
		e.volumetric_fog_ambient_inject = 0.04
		# La luz se esparce sobre todo hacia delante: los conos brillan más cuando miras hacia la luz
		e.volumetric_fog_anisotropy = 0.55
		e.volumetric_fog_detail_spread = 1.5
		e.volumetric_fog_sky_affect = 0.0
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
	halo_jugador(mundo.jugador.linterna, mundo.jugador.relleno)
	for f in mundo.get_tree().get_nodes_in_group("farolas"):
		farola(f)
	for coche in mundo.get_tree().get_nodes_in_group("vehiculos"):
		for f in coche.faros:
			faro_coche(f)
	for b in mundo.get_tree().get_nodes_in_group("bicis"):
		if b.faro:
			faro_bici(b.faro)
