extends SceneTree
## PRUEBA DEL AGUA (sin ventana): mete al jugador en la fuente y en un lago y comprueba las reglas.
##   godot --headless --path . -s res://tools/pruebas_agua/prueba_agua.gd
## Mira: que te hundes y te mojas, que un infectado no entra en la fuente, que la mochila se moja
## en lo hondo y que en un lago también funciona. Al final escribe "TODO BIEN" o los fallos.

var n := 0
var mundo: Node
var fuente: Node3D
var enemigo: Node3D
var fallos := []
var fase := 0
var t_fase := 0


func _initialize() -> void:
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = true
	ajustes.intro = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _comprobar(cond: bool, que: String) -> void:
	print(("  ok    " if cond else "  FALLO ") + que)
	if not cond:
		fallos.append(que)


func _physics_process(_delta: float) -> bool:
	n += 1
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	var j = mundo.jugador
	t_fase += 1
	match fase:
		0:
			if n < 10:
				return false
			mundo.reloj.minutos_por_segundo = 0.0
			mundo.reloj.minutos = 13 * 60.0
			for x in get_nodes_in_group("enemigos"):
				x.queue_free()
			for x in get_nodes_in_group("supervivientes"):
				x.queue_free()
			var fuentes := get_nodes_in_group("fuentes")
			_comprobar(fuentes.size() == 1, "hay una fuente en el barrio (%d)" % fuentes.size())
			if fuentes.is_empty():
				return _fin()
			fuente = fuentes[0]
			var a = mundo.agua
			_comprobar(a.en(fuente.global_position + Vector3(3.0, 0, 0)).x > 0.5, "junto al borde hay ~0,6 m de agua")
			_comprobar(a.en(fuente.global_position + Vector3(1.1, 0, 0)).x > 1.1, "junto al pedestal hay ~1,2 m")
			_comprobar(a.en(fuente.global_position + Vector3(6.0, 0, 0)).x == 0.0, "fuera de la fuente no hay agua")
			_comprobar(a.en(fuente.global_position + Vector3(3.8, 0, 0)).x == 0.0, "sobre el borde de piedra no hay agua")
			_comprobar(a.en(fuente.global_position + Vector3(0, 0, 4.2)).x > 0.0, "en la escalinata ya hay algo de agua")
			j.global_position = fuente.global_position + Vector3(-2.6, 0, 0)
			j.velocity = Vector3.ZERO
			fase = 1
			t_fase = 0
		1:
			if t_fase == 60:
				_comprobar(j.en_agua > 0.6 and j.en_agua < 0.95, "el jugador está en el agua (%.2f m)" % j.en_agua)
				_comprobar(j.modelo.position.y < -0.5, "el muñeco se hunde (%.2f)" % j.modelo.position.y)
				_comprobar(mundo.supervivencia.mojado > 0.5, "se moja (%.2f)" % mundo.supervivencia.mojado)
				_comprobar(j.nivel_ruido() >= 0.0, "el ruido funciona")
				enemigo = mundo.crear_enemigo(fuente.global_position + Vector3(-7.0, 0, 0.5))
				enemigo.estado = "perseguir"
				enemigo.tiempo_sin_ver = 0.0
				fase = 2
				t_fase = 0
		2:
			# El infectado te persigue 6 segundos: no debe entrar en la fuente
			if enemigo and is_instance_valid(enemigo):
				enemigo.estado = "perseguir"
				enemigo.tiempo_sin_ver = 0.0
				var r := Vector2(enemigo.global_position.x - fuente.global_position.x, enemigo.global_position.z - fuente.global_position.z).length()
				if r < 4.4:
					_comprobar(false, "el infectado se ha metido en la fuente (r=%.2f)" % r)
					enemigo = null
			if t_fase == 360:
				if enemigo and is_instance_valid(enemigo):
					var r := Vector2(enemigo.global_position.x - fuente.global_position.x, enemigo.global_position.z - fuente.global_position.z).length()
					_comprobar(r >= 4.4, "el infectado se queda fuera (r=%.2f m del centro)" % r)
					_comprobar(mundo.supervivencia.salud > 99.0, "dentro no te ha alcanzado (salud %.0f)" % mundo.supervivencia.salud)
					enemigo.queue_free()
				# Mochila: vendas y cemento, y al fondo
				mundo.mochila.anadir("v", 3)
				mundo.mochila.anadir("e", 2)
				mundo.mochila.anadir("m", 2)
				j.global_position = fuente.global_position + Vector3(1.15, 0, 0.3)
				fase = 3
				t_fase = 0
		3:
			if t_fase == 150:
				var mo = mundo.mochila
				_comprobar(j.en_agua > 0.95, "junto al pedestal el agua llega a la mochila (%.2f m)" % j.en_agua)
				_comprobar(mo.cantidad("Stickov Bandage") == 0 and mo.cantidad("Ragski") >= 3, "las vendas mojadas son trapos")
				_comprobar(mo.cantidad("Cementski") == 0, "el cemento mojado se pierde")
				_comprobar(mo.cantidad("Woodski") == 2, "la madera aguanta")
				# A secarse al sol: 2 horas de juego
				j.global_position = fuente.global_position + Vector3(0, 0, 7.0)
				fase = 4
				t_fase = 0
		4:
			if t_fase == 30:
				mundo.reloj.minutos += 60.0
			if t_fase == 60:
				mundo.reloj.minutos += 60.0
			if t_fase == 90:
				_comprobar(mundo.supervivencia.mojado < 0.05, "al sol se seca en ~1,5 h (%.2f)" % mundo.supervivencia.mojado)
				# Un lago: buscar un punto de orilla con ~0,5 m
				var mg = mundo.mundo_grande
				var sitio := Vector3.INF
				if mg:
					for radio in range(150, 2500, 25):
						for k in 48:
							var a := TAU * k / 48.0
							var p: Vector3 = mg.centro + Vector3(cos(a), 0, sin(a)) * radio
							var h: float = mg.agua_en(p.x, p.z).x
							if h > 0.4 and h < 0.7:
								sitio = p
								break
						if sitio != Vector3.INF:
							break
				_comprobar(sitio != Vector3.INF, "hay un lago con orilla poco honda")
				if sitio == Vector3.INF:
					return _fin()
				print("  lago en ", sitio)
				j.global_position = sitio
				fase = 5
				t_fase = 0
		5:
			if t_fase == 120:
				_comprobar(j.en_agua > 0.3, "en la orilla del lago te metes (%.2f m)" % j.en_agua)
				_comprobar(j.modelo.position.y < -0.3, "y te hundes (%.2f)" % j.modelo.position.y)
				# Interruptor apagado: como antes (el agua es un muro y no te hundes)
				root.get_node("Fisica").poner("agua", false)
				fase = 6
				t_fase = 0
		6:
			if t_fase == 30:
				_comprobar(j.en_agua == 0.0, "con el agua apagada no cuenta como agua")
				_comprobar(absf(j.modelo.position.y) < 0.05, "y el muñeco vuelve arriba")
				root.get_node("Fisica").poner("agua", true)
				return _fin()
	return false


func _fin() -> bool:
	print("TODO BIEN" if fallos.is_empty() else "FALLOS: %d" % fallos.size())
	quit(0 if fallos.is_empty() else 1)
	return true



