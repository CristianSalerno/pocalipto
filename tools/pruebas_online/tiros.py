"""Tiros en línea con 2 copias: el invitado dispara; la zona y el daño los valida el anfitrión, el ruido atrae a
los infectados al sitio del tiro, y el anfitrión ve el arma, el fogonazo, la vaina y el impacto."""
from piloto import Partida, claro

H = "var H = load('res://scripts/3d/armas/heridas.gd')\n"
VER = "var e = red.zombis.get(int(m.get_meta('z', 0)))\n"

with Partida("tiros", ["host", "ana"]) as p:
    x, z = claro(p)
    for r in ("host", "ana"):
        p.en(r, "for e in arbol.get_nodes_in_group('supervivientes'):\n\te.queue_free()\nm.jugador.set_physics_process(false)")
    p.host("for e in arbol.get_nodes_in_group('enemigos'):\n\te.queue_free()\nm.jugador.global_position = m.refugio + Vector3(%d, 0, %d)" % (x + 1.5, z))
    p.ana("m.jugador.global_position = m.refugio + Vector3(%d, 0, %d)" % (x, z))

    def infectado(metros, quieto=True):
        i = p.host("var e = m.crear_enemigo(m.refugio + Vector3(%f, 0, %f))\nfor i in 10:\n\tawait arbol.physics_frame\n%sreturn e.red_id"
                   % (x, z - metros, "e.set_physics_process(false)\n" if quieto else ""))
        for r in ("host", "ana"): p.en(r, "m.set_meta('z', %d)" % i)
        p.pronto("ana", VER + "return e != null and is_instance_valid(e)", "el invitado ve al infectado", espera=15)
        p.ana("for i in 40:\n\tawait arbol.physics_frame")
        return i

    def arma(clave):
        p.ana("if '%s' == 'pistola':\n\tm.arsenal.guardar_arma(true)\n\tif not m.lleva_pistola:\n\t\tm.alternar_pistola()\nelse:\n\tm.arsenal.equipar('%s', true)\nfor i in 90:\n\tawait arbol.physics_frame" % (clave, clave))

    def tira(zona):
        return p.ana(H + VER + """if e == null or not is_instance_valid(e):
	return 'no está'
var a = H.centro_cabeza(e) if '%s' == 'cabeza' else (e.tronco.global_position if '%s' == 'cuerpo' else e.muslos[0].global_position.lerp(e.rodillas[0].global_position, 0.6))
var fp = m.primera_persona
m.primera_persona = true
m.camara.look_at_from_position(m.jugador.global_position + Vector3(0, 1.6, 0), a)
m.disparos.arma.espera = 0.0
m.disparos.arma.recargando = 0.0
m.disparos.arma.calor = 0.0
m.disparos.arma.balas = int(m.disparos.arma.d['cargador'])
m.disparos.arma.apuntando = 1.0   # sin el azar de la cadera: acá se mide la zona
m.disparos.grados = 0.0
var salio = m.disparos.gatillo()
m.primera_persona = fp
return [salio, m.disparos.ultimo.get('zona', '')]""" % (zona, zona))

    MUERTO = VER + "return e == null or not is_instance_valid(e) or e.muriendo or e.salud <= 0.0"
    for clave in ("pistola", "asalto", "doscanos", "cerrojo"):
        print(clave)
        arma(clave)
        p.pronto("host", "for r in red.remotos.values():\n\treturn r.armas.arma if r.armas else ''", "el anfitrión le ve el arma: %s" % clave, lambda v: v == clave)
        infectado(6)
        antes = p.host("return m.disparos.efectos.casquillos.cuantas()")
        p.host("m.set_meta('luz', false)\nvar f = func():\n\tif m.disparos.efectos._luz.visible:\n\t\tm.set_meta('luz', true)\narbol.process_frame.connect(f)")
        r = tira("cabeza")
        p.ok(r == [True, "cabeza"], "el invitado le da en la cabeza: %s" % r)
        p.pronto("host", MUERTO, "y el anfitrión lo mata de un tiro")
        p.pronto("host", "return m.get_meta('luz')", "el anfitrión ve el fogonazo")
        p.pronto("host", "return m.disparos.efectos.casquillos.cuantas()", "y la vaina", lambda v: v > antes, espera=5)
    print("apuntar y recargar")
    arma("asalto")
    VE = "for r in red.remotos.values():\n\treturn [r.armas.apuntando, r.armas.recarga > 0.0]"
    p.ana("m.jugador.apuntando_mira = true\nm.arsenal.muneco.forzar_mira = true\nm.arsenal.manejo.forzar_mira = true\nm.jugador.set_physics_process(true)")
    p.pronto("host", VE, "el anfitrión lo ve apuntar", lambda v: v == [True, False])
    p.ana("m.arsenal.muneco.forzar_mira = false\nm.arsenal.manejo.forzar_mira = false\nm.disparos.arma.balas = 3\nm.disparos.arma.espera = 0.0\nm.disparos.recargar()")
    p.pronto("host", VE, "y recargar", lambda v: v == [False, True])
    p.pronto("host", VE, "y terminar", lambda v: v == [False, False], espera=12)
    p.ana("m.jugador.set_physics_process(false)")
    print("cuerpo")
    arma("pistola")
    infectado(6)
    tira("cuerpo")
    p.pronto("host", VER + "return e.salud", "un tiro al cuerpo lo hiere y no lo mata", lambda v: 0 < v < 100)
    print("tramposo")
    s = p.host(VER + "return e.salud")
    p.ana(VER + "red.tiro_a_zombis('cerrojo', m.jugador.global_position + Vector3(0, 0, 60), [[int(m.get_meta('z')), 'cabeza', e.global_position, 1]])")
    p.ana("for i in 30:\n\tawait arbol.physics_frame")
    p.ok(p.host(VER + "return e.salud") == s, "un tiro desde donde no está no cuenta")
    p.host(VER + "e.queue_free()")
    print("ruido")
    p.host("m.jugador.global_position = m.refugio + Vector3(%f, 0, %f)" % (x + 90, z))
    infectado(14)
    p.host(VER + "e.estado = 'deambular'\ne.rotation.y = 0.0\ne.set_physics_process(true)")
    d0 = p.host(VER + "return e.global_position.distance_to(m.refugio + Vector3(%f, 0, %f))" % (x, z))
    p.ana("m.primera_persona = true\nm.camara.look_at_from_position(m.jugador.global_position + Vector3(0, 1.6, 0), m.jugador.global_position + Vector3(0, 9, 5))\nm.disparos.arma.espera = 0.0\nm.disparos.gatillo()\nm.primera_persona = false")
    p.pronto("host", VER + "return e.estado", "el tiro del invitado lo alerta", lambda v: v in ("investigar", "perseguir", "buscar"))
    p.pronto("host", VER + "return e.global_position.distance_to(m.refugio + Vector3(%f, 0, %f))" % (x, z), "y viene hacia el tiro (estaba a %.1f m)" % d0, lambda v: v < d0 - 2.0, espera=15)
