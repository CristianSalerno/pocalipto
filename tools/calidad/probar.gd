extends SceneTree
## Prueba de los tres escalones de calidad y de la calidad automática.
##   godot --headless --path . -s res://tools/calidad/probar.gd
## No guarda nada en los ajustes de verdad (los devuelve al terminar).

var fallos := 0


func _initialize() -> void:
	_probar.call_deferred()


func _bien(que: String, si: bool) -> void:
	print(("ok   " if si else "MAL  ") + que)
	if not si:
		fallos += 1


func _probar() -> void:
	var aj := root.get_node("Ajustes")
	var antes: int = aj.calidad()
	aj.intro = false
	aj.poner_calidad(0)
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	for i in 90:
		await process_frame
	var m := current_scene
	var grande = m.mundo_grande
	_bien("alta: niebla con volumen, brillo y 9 × 9 parcelas", m.entorno.volumetric_fog_enabled and m.entorno.glow_enabled and grande.radio() == 4)
	var lejos_alta: float = m.camara.far
	aj.poner_calidad(2)
	for i in 90:
		await process_frame
	_bien("muy baja: sin niebla con volumen, SSAO ni brillo", not m.entorno.volumetric_fog_enabled and not m.entorno.ssao_enabled and not m.entorno.glow_enabled)
	_bien("muy baja: mundo más corto (%d m → %d m)" % [lejos_alta, m.camara.far], m.camara.far <= 200.0 and grande.radio() == 3)
	_bien("muy baja: parcelas de más borradas (%d)" % grande.parcelas.size(), grande.parcelas.size() <= 81)
	_bien("muy baja: sombra del sol de un trozo", m.sol.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL)
	aj.poner_calidad(0)
	for i in 60:
		await process_frame
	_bien("vuelta a alta: todo como antes", m.entorno.volumetric_fog_enabled and m.entorno.glow_enabled and grande.radio() == 4 and m.sol.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)
	# Calidad automática, con tramos de mentira
	var sola: Node = m.get_node("CalidadSola")
	_bien("automática: no actúa sola en las pruebas", not sola.is_processing())
	sola.guardar = false
	sola.tramo(60.0); sola.tramo(20.0); sola.tramo(60.0); sola.tramo(20.0)
	_bien("automática: un tramo lento suelto no baja", aj.calidad() == 0)
	sola.tramo(20.0)
	_bien("automática: dos seguidos bajan un escalón", aj.calidad() == 1)
	for i in 6:
		sola.tramo(10.0)
	_bien("automática: llega a muy baja y ahí se queda", aj.calidad() == 2)
	aj.poner_calidad(antes)
	print("%d fallos" % fallos)
	quit(1 if fallos else 0)
