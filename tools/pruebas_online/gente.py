"""Supervivientes, aliados y refugios con 2 copias, un tercero a media partida y un corte brusco."""
from piloto import Partida, claro

GENTE = "var g = {}\nfor x in arbol.get_nodes_in_group('supervivientes'):\n\tg[x.nombre] = x\n"
S = GENTE + "var s = g.get('%s')\n"
REF = "var rs = arbol.get_nodes_in_group('refugios')\nrs.sort_custom(func(a, b): return a.dueno_nombre < b.dueno_nombre)\nvar r = rs[0]\n"
MAPA = "var d = []\nfor r in arbol.get_nodes_in_group('refugios'):\n\td.append([r.dueno_nombre, Vector2i(r.centro), r.piezas.filter(func(p): return is_instance_valid(p) and not p.is_queued_for_deletion()).size()])\nd.sort()\nreturn str(d)"
VENTANA = "var w = null\nfor h in m.get_children():\n\tif h.get('charla') != null and not h.get('cerrando'):\n\t\tw = h\n"

with Partida("gente", ["host", "ana"]) as p:
    print("refugios")
    a, b = p.host(MAPA), p.ana(MAPA)
    p.ok(a == b and "Vector2i" in str(a) or a == b and len(str(a)) > 10, "los mismos refugios con las mismas piezas")
    print("supervivientes")
    n = p.host("var l = arbol.get_nodes_in_group('supervivientes').filter(func(x): return x.refugio == null and x.caracter != 'hostil')\nl.sort_custom(func(a, b): return a.global_position.distance_to(m.jugador.global_position) < b.global_position.distance_to(m.jugador.global_position))\nreturn l[0].nombre")
    s = S % n
    print("  (con %s)" % n)
    # Si se acerca un infectado sale corriendo y corta la charla (así es el juego): aquí se los aparta
    p.host(s + """var t = Timer.new()
t.wait_time = 0.1
t.autostart = true
t.timeout.connect(func():
	if is_instance_valid(s):
		for e in arbol.get_nodes_in_group('enemigos'):
			if s._es_peligro(e) and e.global_position.distance_to(s.global_position) < 30.0:
				e.queue_free())
m.add_child(t)""")
    pos = p.host(s + "return [s.global_position.x, s.global_position.y, s.global_position.z]")
    p.ana("m.jugador.global_position = Vector3(%f, %f, %f)" % (pos[0] + 1.5, pos[1] + 0.3, pos[2]))
    p.pronto("ana", s + "return s != null and s.remoto", "el invitado lo ve", espera=15)
    p.pronto("host", s + "return s.jugador != m.jugador", "hace caso al que tiene más cerca")
    pos = p.host(s + "return [s.global_position.x, s.global_position.y, s.global_position.z]")
    p.pronto("ana", s + "return s.global_position.distance_to(Vector3(%f, %f, %f)) < 2.5" % tuple(pos), "en el mismo sitio")
    print("hablar")
    print("  (estado: %s)" % p.host(s + "return [s.estado, s.enfadado, s.ocupado_con, s.caracter, s.salud, s.confianza]"))
    p.ana(s + "m.jugador.global_position = s.global_position + Vector3(1.2, 0.2, 0)\ns.usar(m)")
    p.pronto("ana", VENTANA + "return w != null", "se abre la conversación del invitado")
    print("  (después: %s / %s)" % (p.host(s + "return [s.estado, s.enfadado, s.ocupado_con]"), p.ana(s + "return [s.estado, s.enfadado, s.ocupado_con, m.supervivencia.esta_muerto]")))
    p.ok(p.host(s + "return s.ocupado_con != 0 and s.estado == 'hablando'"), "el anfitrión le guarda el turno")
    p.host(s + "s.usar(m)")
    p.ok(p.host(VENTANA + "return w == null"), "el anfitrión no puede hablarle a la vez")
    c = p.host(s + "return s.confianza")
    p.ana(s + "s.conversacion.elegir('quien')\ns.charla_cambio()")
    p.pronto("host", s + "return s.confianza", "la confianza sube también en el anfitrión", lambda v: v == c + 5)
    p.ok(p.host(s + "return s.conversacion.se_ha_presentado"), "recuerda que ya se presentó")
    p.ana(s + "s.hacerse_aliado()")
    p.pronto("host", s + "return s.aliado and s.lider != 1", "se hace aliado del invitado")
    p.ana(VENTANA + "w.cerrar()")
    p.pronto("host", s + "return s.ocupado_con == 0", "al cerrar se suelta el turno")
    p.ana(s + "m.jugador.global_position += Vector3(9, 0.2, 0)")
    p.pronto("host", s + "return s.jugador != m.jugador and s.global_position.distance_to(s.jugador.global_position) < 5.0", "sigue al invitado", espera=20)
    p.ok(p.ana(s + "return s.aliado and 'with you' in s.etiqueta.text"), "el letrero del invitado dice que va con él")
    p.ok(p.host(s + "return 'comrade' in s.etiqueta.text"), "y el del anfitrión, que va con otro")
    p.host(s + "m.jugador.global_position = s.global_position + Vector3(1.2, 0.2, 0)\ns.usar(m)")
    p.ok(p.host(VENTANA + "return w != null"), "ahora habla el anfitrión")
    p.ana(s + "s.usar(m)")
    p.en("ana", "await arbol.create_timer(1.0).timeout\nreturn 1", 5)
    p.ok(p.ana(VENTANA + "return w == null"), "y el invitado espera")
    p.host(VENTANA + "w.cerrar()")
    print("el aliado del invitado le ayuda a empujar")
    V = "var v = m.vehiculo_llamado('sedan_aliado')\n"
    AQUI = "m.refugio + Vector3(%f, 0.1, %f)" % tuple(claro(p))
    p.host("var v = m.crear_coche(" + AQUI + """, 0.0, Vector2i(951, 900), true, 'sedan_aliado', 'sedan', {'estado': 'abandonado', 'salud': 1.0, 'energia': 1.0, 'faltan': [], 'roto': 0.0})
for k in v.partes: v.partes[k] = k != 'bateria'
v.extra.clear()
v.salud = v.vida_max
v.energia = v.energia_max
v._repasar_averia()
v._actualizar_estado()
v.despertar()
red.vehiculo_creado(v)
v.avisar()""")
    p.ana("m.jugador.global_position = " + AQUI + " + Vector3(-3, 0.5, 5)")
    p.host("m.jugador.global_position = " + AQUI + " + Vector3(-12, 0.5, 6)")
    p.pronto("ana", V + "return v != null and v.le_falta('bateria')", "el sedan sin batería", espera=10)
    p.host(s + "s.global_position = " + AQUI + " + Vector3(-3, 0.3, 6)")
    p.en("ana", V + "m.jugador.global_position = v.to_global(Vector3(0.5, 0.1, v.medio_largo + 0.5))\nm.jugador.velocity = Vector3.ZERO\nawait arbol.create_timer(0.5).timeout\nload('res://scripts/3d/vehiculos/averias_vehiculo.gd').alternar_empuje(v)\nInput.action_press('mover_arriba')", 5)
    p.pronto("host", V + "return v.empujan.size()", "cuentan los dos: el invitado y su aliado", lambda x: x == 2, 12)
    p.pronto("host", V + "return v.motor_encendido", "arranca", espera=12)
    p.ana("Input.action_release('mover_arriba')\nm.jugador.empuja_a = null")
    print("robar en un refugio")
    p.ana(REF + "m.jugador.global_position = r.global_position + Vector3(0, 0.3, 6)")
    p.pronto("host", REF + "return is_instance_valid(r.dueno)", "el dueño está en casa porque llega el invitado", espera=20)
    p.pronto("ana", REF + GENTE + "return g.has(r.dueno_nombre)", "y el invitado lo ve", espera=10)
    for r in ("host", "ana"):
        p.en(r, REF + "r.baul = {'l': 2}")
    antes = [p.en(r, "return m.mochila.cantidad(m.mochila.datos_de_tipo('l')['nombre'])") for r in ("host", "ana")]
    for r in ("host", "ana"): p.en(r, "arbol.multiplayer_poll = false")
    for r in ("host", "ana"): p.en(r, REF + "r.robar()")
    for r in ("host", "ana"): p.en(r, "arbol.multiplayer_poll = true")
    p.en("ana", "await arbol.create_timer(1.5).timeout\nreturn 1", 6)
    desp = [p.en(r, "return m.mochila.cantidad(m.mochila.datos_de_tipo('l')['nombre'])") for r in ("host", "ana")]
    p.ok(sum(desp) - sum(antes) == 2, "dos roban lo mismo a la vez: salen 2 en total (%s -> %s)" % (antes, desp))
    for r in ("host", "ana"): p.ok(p.en(r, REF + "return r.cosas_en_baul()") == 0, "baúl vacío en %s" % r)
    p.ana(REF + GENTE + "m.jugador.global_position = g[r.dueno_nombre].global_position + Vector3(1.0, 0.2, 0)\nm.depuracion.inmortal = false")
    p.en("ana", "await arbol.create_timer(0.6).timeout\nreturn 1", 5)
    for r in ("host", "ana"): p.en(r, REF + "r.baul = {'a': 5}")
    p.ana(REF + "r.robar()")
    p.pronto("host", REF + "return r.dueno.furia > 0.0 and r.dueno.jugador != m.jugador", "el dueño pilla al invitado robando")
    p.pronto("ana", "return m.supervivencia.salud < 100.0", "y le pega", espera=30)
    p.ana("m.depuracion.inmortal = true")
    print("desmontar una pieza de su refugio")
    h = p.host(REF + "return [r.hechas, r.robado_sin_saber]")
    p.ana(REF + "m.construccion.desmontar(r.piezas[-1])" )
    p.pronto("host", REF + "return [r.hechas, r.robado_sin_saber]", "el anfitrión sabe que falta una", lambda v: v[0] == h[0] - 1)
    p.ok(p.host(MAPA) == p.ana(MAPA), "quedan las mismas piezas")
    p.host(REF + "r.hechas = mini(r.hechas + 1, r.PLANOS[r.estilo].size())\nr._poner_pieza(r.hechas - 1)\nm.get_node('/root/Red').extra.gente.pieza_puesta(r, r.hechas - 1)")
    p.en("ana", "await arbol.create_timer(1.0).timeout\nreturn 1", 5)
    p.ok(p.host(MAPA) == p.ana(MAPA), "si el dueño construye otra, también sale")
    p.host(REF + "r.baul = {'a': 3}")
    print("tercero a media partida")
    p.abrir("beto")
    p.ok(p.host(MAPA) == p.en("beto", MAPA), "beto ve las mismas piezas")
    p.ok(p.en("beto", REF + "return r.baul.get('a', 0)") == 3, "y el mismo baúl")
    print("corte brusco del que hablaba")
    p.ana(s + "m.jugador.global_position = Vector3(%f, %f, %f)" % (pos[0] + 1.2, pos[1] + 0.3, pos[2]))
    p.pronto("host", s + "return s.global_position.distance_to(s.jugador.global_position) < 6.0", "el aliado llega con ana", espera=40)
    p.pronto("ana", s + "return s != null", "ana lo ve")
    p.ana(s + "s.usar(m)")
    p.pronto("host", s + "return s.ocupado_con > 1", "ana habla con él")
    p.matar("ana")
    p.pronto("host", s + "return s.ocupado_con == 0 and s.lider == 1 and s.orden == 'vigilar'", "se corta: queda libre y de guardia", espera=30)
    p.en("beto", "m.jugador.global_position = Vector3(%f, %f, %f)" % (pos[0] + 2, pos[1] + 0.3, pos[2]))
    p.pronto("beto", s + "return s != null", "beto lo ve", espera=15)
    print("dispararle a un aliado")
    p.host(s + "s.salud = 100.0\ns.confianza = 90\ns._tiros = 0\ns.aliado = true")
    BALA = "m.disparos._bala(s.global_position + Vector3(0, 1.1, 3), Vector3(0, 0, -1), load('res://datos/armas.gd').ARMAS['pistola'])\nreturn m.disparos.ultimo['pega']"
    p.ok(p.en("beto", s + BALA) == "persona", "la bala del invitado le da")
    p.pronto("host", s + "return s.salud < 60.0 and s.aliado", "el anfitrión le quita la salud, y la primera la perdona")
    p.host(s + "s.salud = 5.0")
    p.en("beto", s + BALA)
    p.pronto("host", s + "return s == null or s.muerto", "con otra más, muere")
    p.pronto("beto", s + "return s == null or s.muerto", "si muere, muere para todos")
