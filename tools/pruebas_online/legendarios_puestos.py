"""Lo legendario que llevan los demás (LEG-3): exoesqueleto, cohete con llama y Laika-2 vistos en los dos sentidos,
por quien entra tarde, y que desaparezcan al sacárselos y en un corte brusco."""
from piloto import Partida, claro

L = "var L = m.modulo('legendarios')\n"

with Partida("legendarios_puestos", ["host", "ana"]) as p:
    x, z = claro(p)
    AMBOS = ("host", "ana")
    for r, dx in (("host", 1.5), ("ana", 0.0)):
        p.en(r, "for e in arbol.get_nodes_in_group('supervivientes'):\n\te.queue_free()\nm.jugador.set_physics_process(false)\n"
             "m.jugador.global_position = m.refugio + Vector3(%f, 0, %f)" % (x + dx, z))
    p.host("for e in arbol.get_nodes_in_group('enemigos'):\n\te.queue_free()")

    print("lo que llevan puesto los demás")
    MIO = {r: p.en(r, "return red.multiplayer.get_unique_id()") for r in AMBOS}

    def ve(quien):
        """[lo que lleva dibujado y colgado del muñeco, echa fuego, tiene perra, a cuántos metros de su sitio]"""
        return ("var r = red.remotos.get(%d)\nif r == null:\n\treturn 'no está'\nvar a = r.legendario\nif a == null:\n\treturn ['', false, false]\n"
                "var bien = is_instance_valid(a.modelo) and a.modelo.get_parent() == r.modelo\n"
                "return [a._clave if bien else '', a.llama != null and a.llama.emitting, a.laika != null]" % MIO[quien])

    for uno, otro in (("ana", "host"), ("host", "ana")):
        p.en(uno, L + "L.ponerse('leg_exo', 200.0)")
        p.pronto(otro, ve(uno), "%s ve el exoesqueleto de %s" % (otro, uno), lambda v: v == ["leg_exo", False, False])
        p.en(otro, "var r = red.remotos[%d]\nr.vestir(r.eleccion)" % MIO[uno])
        p.pronto(otro, ve(uno), "y lo sigue viendo si se cambia de ropa", lambda v: v == ["leg_exo", False, False])
        p.en(uno, L + "L.ponerse('leg_cohete', 40.0)")
        p.pronto(otro, ve(uno), "se lo cambia por el cohete, apagado", lambda v: v == ["leg_cohete", False, False])
        p.en(uno, L + "L.puesto._empuja = true\nm.jugador.global_position.y += 5.0")
        p.pronto(otro, ve(uno), "vuela y se ve la llama", lambda v: v == ["leg_cohete", True, False])
        y = p.en(uno, "return m.jugador.global_position.y")
        p.pronto(otro, "return red.remotos[%d].global_position.y" % MIO[uno], "a la altura de verdad (%.2f)" % y, lambda v: abs(v - y) < 0.3)
        print("         ahora: %.2f en %s, %.2f en %s" % (p.en(uno, "return m.jugador.global_position.y"), uno, p.en(otro, "return red.remotos[%d].global_position.y" % MIO[uno]), otro))
        p.en(uno, L + "L.puesto._empuja = false\nm.jugador.global_position.y -= 5.0")
        p.pronto(otro, ve(uno), "aterriza y se apaga", lambda v: v == ["leg_cohete", False, False])
        p.en(uno, L + "L.quitarse()")
        p.pronto(otro, ve(uno), "se lo saca y no queda nada", lambda v: v == ["", False, False])
        p.en(uno, L + "L.despertar_laika(300.0)")
        p.pronto(otro, ve(uno), "%s ve la Laika-2 de %s" % (otro, uno), lambda v: v == ["", False, True])
        p.en(uno, "m.jugador.global_position.x += 7.0")
        SITIO = "return [%s.x, %s.z]"
        p.ana("for i in 150:\n\tawait arbol.process_frame")
        a = p.en(uno, L + SITIO % (("L.laika.global_position",) * 2))
        p.pronto(otro, SITIO % (("red.remotos[%d].legendario.laika.global_position" % MIO[uno],) * 2), "que camina al mismo sitio",
                 lambda v: abs(v[0] - a[0]) < 0.6 and abs(v[1] - a[1]) < 0.6)
        p.ok(p.en(otro, "return red.remotos[%d].legendario.laika.is_in_group('interactuables')" % MIO[uno]) is False, "y no puede doblarla")
        p.en(uno, "m.jugador.global_position.x -= 7.0\n" + L + "L.dormir_laika(false)")
        p.pronto(otro, ve(uno), "la dobla y desaparece", lambda v: v == ["", False, False])
        p.en(uno, L + "for a in L.aparatos.duplicate():\n\tif a.clave == 'leg_laika':\n\t\tL.recoger(a)")

    p.ana(L + "L.ponerse('leg_cohete', 40.0)\nL.despertar_laika(300.0)")

    print("entrar tarde y cortes")
    p.abrir("beto")
    p.pronto("beto", ve("ana"), "quien entra tarde ve el cohete y la Laika-2 que ya llevaba la invitada", lambda v: v == ["leg_cohete", False, True], espera=15)
    p.matar("ana")
    for r in ("host", "beto"):
        p.pronto(r, ve("ana"), "si se le corta, no queda ni su cohete ni su perra (%s)" % r, lambda v: v == "no está", espera=60)
