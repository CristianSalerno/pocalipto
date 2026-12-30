"""Fuego amigo con armas de mano (2 copias): los dos se pegan, cada uno decide su vida, y los golpes a zombis llegan al anfitrión."""
from piloto import Partida, claro

QUIETOS = "for e in arbol.get_nodes_in_group('enemigos'):\n\te.queue_free()\n"
PEGA = "m.supervivencia.energia = 100.0\nm.jugador.espera_golpe = 0.0\nm.arsenal._golpear()"
SALUD = "return m.supervivencia.salud"

with Partida("mele", ["host", "ana"]) as p:
    for r in ("host", "ana"):
        p.en(r, "return 1", 180)   # con la máquina cargada, tardan en asentarse después de entrar
    x, z = claro(p)
    donde = "m.refugio + Vector3(%s, 0.3, %s)" % (x, z)
    for r in ("host", "ana"):
        p.en(r, "m.depuracion.inmortal = true\nm.mochila.contenido[m.arsenal._nombre_objeto('hachuela')] = 1\nm.arsenal.equipar('hachuela')")
    p.host(QUIETOS + "m.jugador.global_position = %s\nm.jugador.mirando = 0.0" % donde)
    p.ana("m.jugador.global_position = %s + Vector3(0, 0, -1.2)\nm.jugador.mirando = PI" % donde)
    p.pronto("host", "for r in arbol.get_nodes_in_group('jugadores_remotos'):\n\treturn r.global_position.distance_to(m.jugador.global_position)", "están cara a cara", lambda v: v is not None and v < 1.7, 25)
    print("se pegan")
    # recién ahora pueden perder vida: antes los zombis los muerden mientras la prueba se prepara
    p.host(QUIETOS)
    for r in ("host", "ana"):
        p.en(r, "m.supervivencia.salud = 100.0\nm.depuracion.inmortal = false")
    p.ok(not p.ana("return m.jugador.muerto") and not p.host("return m.jugador.muerto"), "los dos empiezan vivos")
    a = p.ana(SALUD)
    p.host("m.jugador.mirando = 0.0\n" + PEGA)
    p.pronto("ana", SALUD, "el anfitrión le pega al invitado (tenía %.0f)" % a, lambda v: v < a - 5, 20)
    p.pronto("ana", "return m.golpes_vista.golpes.size()", "y al invitado le sale el arco", lambda v: v >= 1, 1)
    h = p.host(SALUD)
    p.ana("m.jugador.global_position = %s + Vector3(0, 0, -1.2)\nm.jugador.mirando = PI\n" % donde + PEGA)
    p.pronto("host", SALUD, "el invitado le pega al anfitrión (tenía %.0f)" % h, lambda v: v < h - 5, 20)
    print("de espaldas no llega")
    p.ana("m.jugador.global_position = %s + Vector3(0, 0, -1.2)" % donde)
    p.host("for i in 60:\n\tawait arbol.process_frame\nm.jugador.mirando = PI\nm.set_meta('dio', red.extra.fuego_amigo(m.jugador.global_position, Vector3(0, 0, 1), 2.0, 90.0, 'hachuela', 1))")
    p.ok(p.host("return m.get_meta('dio')") == 0, "mirando para el otro lado no le da")
    print("zombi")
    p.host("m.depuracion.inmortal = true\nvar e = m.crear_enemigo(%s + Vector3(0, 0, -5))\ne.salud = 500.0\nm.set_meta('zombi', e)" % donde)
    p.ana("m.depuracion.inmortal = true")
    p.pronto("ana", "return arbol.get_nodes_in_group('enemigos').filter(func(e): return e.remoto).size()", "el invitado lo ve", lambda v: v > 0, 15)
    p.ana("for e in arbol.get_nodes_in_group('enemigos'):\n\tif e.remoto:\n\t\te.recibir_golpe_arma(40.0, e.global_position + Vector3(0, 0, 1), 'maza')")
    p.pronto("host", "return m.get_meta('zombi').salud", "el golpe del invitado llega al anfitrión con su arma", lambda v: abs(v - 460) < 0.5, 20)
