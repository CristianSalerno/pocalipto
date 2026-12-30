"""Los objetos legendarios (LEG) con 2 copias y una tercera que entra tarde: mismos lugares, un cofre para uno solo,
aparatos que se ven, lo que hace cada uno sobre los infectados del anfitrión, y cortes bruscos."""
from piloto import Partida, claro

L = "var L = m.modulo('legendarios')\n"
Z = "var e = red.zombis.get(int(m.get_meta('z', 0)))\n"
VIVE = Z + "return e != null and is_instance_valid(e) and not e.muriendo and e.salud > 0.0"
MUERTO = Z + "return e == null or not is_instance_valid(e) or e.muriendo or e.salud <= 0.0"
AJENOS = L + "var l = []\nfor a in L.ajenos.values():\n\tl.append(a.clave)\nl.sort()\nreturn l"


def suelo(tipo):
    return ("var n = 0\nfor o in arbol.get_nodes_in_group('interactuables'):\n\tif o.get('tipo') is String and o.tipo == '%s'"
            " and not o.is_queued_for_deletion():\n\t\tn += o.cantidad\nreturn n" % tipo)


def lleva(tipo):
    return "return m.mochila.cantidad(load('res://datos/objetos.gd').OBJETOS['%s']['nombre'])" % tipo


with Partida("legendarios", ["host", "ana"]) as p:
    x, z = claro(p)
    AMBOS = ("host", "ana")
    LUGAR = "m.refugio + Vector3(%f, 0, %f)"

    def limpia():
        p.host("for e in arbol.get_nodes_in_group('enemigos'):\n\te.queue_free()")

    def infectado(dx, dz, quieto=True):
        limpia()
        i = p.host("var e = m.crear_enemigo(%s)\nfor i in 10:\n\tawait arbol.physics_frame\n%sreturn e.red_id"
                   % (LUGAR % (x + dx, z + dz), "e.set_physics_process(false)\n" if quieto else ""))
        for r in AMBOS:
            p.en(r, "m.set_meta('z', %d)" % i)
        p.pronto("ana", VIVE, "  (la invitada ve al infectado)", espera=15)

    def apoya(rol, clave, datos="{}"):
        """Lo pone en el suelo como al usarlo desde la mochila."""
        r = p.en(rol, L + "m.jugador.mirando = 0.0\nvar si = L.usar_objeto('%s', {})\nif si:\n\tL.estado_de('%s')['datos'] = %s\nreturn si" % (clave, clave, datos))
        p.ok(r is True, "%s apoya %s" % (rol, clave))

    def lanza(rol, clave):
        p.en(rol, L + "for a in L.aparatos.duplicate():\n\tif a.clave == '%s':\n\t\tL.lanzar(a)" % clave)

    def guarda(rol, clave):
        p.en(rol, L + "for a in L.aparatos.duplicate():\n\tif a.clave == '%s':\n\t\tL.recoger(a)" % clave)

    def rapido(v):
        for r in AMBOS:
            p.en(r, "Engine.time_scale = %f" % v)

    for r in AMBOS:
        p.en(r, "for e in arbol.get_nodes_in_group('supervivientes'):\n\te.queue_free()\nm.jugador.set_physics_process(false)")
    p.host("m.jugador.global_position = " + LUGAR % (x + 1.5, z))
    p.ana("m.jugador.global_position = " + LUGAR % (x, z))

    print("lugares y cofres")
    SITIOS = L + "var l = []\nfor s in L.sitios:\n\tl.append([s['clave'], s['tipo'], roundi(s['c'].x), roundi(s['c'].y), roundi(s['nodo'].position.y * 10)])\nreturn l"
    a, b = p.host(SITIOS), p.ana(SITIOS)
    p.ok(len(a) == 10 and a == b, "los mismos 10 lugares, a la misma altura (%d y %d)" % (len(a), len(b)))
    COFRE = L + "var s = L.sitios[%d]['nodo']\n"
    ARMA = COFRE + "s.set_process(false)\nif s.cofre == null:\n\ts._armar()\nreturn s.cofre != null"
    ROMPE = COFRE + "s.cofre._romper()"
    ABIERTO = COFRE + "return [L.abierto(%d), s.cofre.registrado]"
    for i in (0, 1, 2):
        for r in AMBOS:
            p.ok(p.en(r, ARMA % i), "%s tiene armado el lugar %d" % (r, i))
    p.ana(ROMPE % 0)
    p.pronto("ana", lleva(a[0][0]), "la invitada abre un cofre y recibe lo suyo", lambda v: v == 1)
    p.pronto("host", ABIERTO % (0, 0), "el anfitrión lo ve abierto y lo apunta para guardar", lambda v: v == [True, True])
    p.ok(p.host(lleva(a[0][0])) == 0, "y no recibe otro")
    p.host(ROMPE % 1)
    p.pronto("ana", ABIERTO % (1, 1), "el que abre el anfitrión queda abierto para la invitada", lambda v: v == [True, True])
    for r in AMBOS:
        p.en(r, "arbol.multiplayer_poll = false")
    for r in AMBOS:
        p.en(r, ROMPE % 2)
    for r in AMBOS:
        p.en(r, "arbol.multiplayer_poll = true")
    p.ana("for i in 60:\n\tawait arbol.process_frame")
    t = [p.en(r, lleva(a[2][0])) for r in AMBOS]
    p.ok(sum(t) == 1, "los dos abren el mismo cofre a la vez: sale uno solo %s" % t)
    for r in AMBOS:
        p.en(r, L + "for c in L.Fichas.CLAVES:\n\tm.mochila.quitar(load('res://datos/objetos.gd').OBJETOS[c]['nombre'], 9)")

    print("apoyar y guardar")
    for uno, otro in (("ana", "host"), ("host", "ana")):
        apoya(uno, "leg_samovar")
        p.pronto(otro, AJENOS, "%s lo ve" % otro, lambda v: v == ["leg_samovar"])
        guarda(uno, "leg_samovar")
        p.pronto(otro, AJENOS, "y deja de verlo al guardarlo", lambda v: v == [])
        p.ok(p.en(uno, lleva("leg_samovar")) == 1, "y vuelve a la mochila")

    print("usos gastados")
    apoya("ana", "leg_samovar")
    p.host("m.supervivencia.sed = 20.0\nm.supervivencia.radiacion = 30.0")
    lanza("ana", "leg_samovar")
    p.pronto("host", "return [m.supervivencia.sed > 95.0, m.supervivencia.radiacion < 1.0]", "el té de la invitada cura al anfitrión", lambda v: v == [True, True])
    guarda("ana", "leg_samovar")
    p.pronto("host", L + "return int(L.estado_de('leg_samovar')['cargas'])", "si se lo pasa, le quedan 4 usos y no 5", lambda v: v == 4)

    print("bobina")
    infectado(0, -6)
    apoya("ana", "leg_tesla")
    lanza("ana", "leg_tesla")
    p.pronto("host", MUERTO, "la bobina de la invitada mata al infectado del anfitrión", espera=12)
    p.pronto("ana", MUERTO, "y la invitada lo ve caer")
    guarda("ana", "leg_tesla")
    for r in AMBOS:
        p.en(r, L + "for t in L.efectos._teslas:\n\tt['resta'] = 0.0")

    print("baile")
    infectado(0, -8, quieto=False)
    apoya("ana", "leg_acordeon")
    lanza("ana", "leg_acordeon")
    BAILA = L + Z + "return L.efectos._bailan.has(e)"
    for r in AMBOS:
        p.pronto(r, BAILA, "%s lo ve bailar" % r)
    p.ok(p.host(Z + "return e.is_physics_processing()") is False, "mientras baila no persigue a nadie")
    p.host(Z + "e.recibir_golpe(5.0, m.jugador.global_position)")
    p.pronto("host", BAILA, "un golpe lo despierta", lambda v: v is False)
    p.pronto("ana", BAILA, "y la invitada también lo ve dejar de bailar", lambda v: v is False, espera=8)
    guarda("ana", "leg_acordeon")

    print("clima")
    apoya("ana", "leg_clima", "{'clima': 'tormenta'}")
    lanza("ana", "leg_clima")
    for r in AMBOS:
        p.pronto(r, "return m.clima.siguiente", "tormenta para %s" % r, lambda v: v == "tormenta", espera=15)
    guarda("ana", "leg_clima")

    print("laika")
    infectado(0, -5)
    p.ana(L + "L.despertar_laika(60.0)")
    p.pronto("host", MUERTO, "la Laika de la invitada muerde al infectado hasta matarlo", espera=15)
    p.ana(L + "L.dormir_laika(false)")
    guarda("ana", "leg_laika")

    print("fotocopiadora")
    antes = [p.en(r, suelo("leg_exo")) for r in AMBOS]
    p.ok(p.ana("m.mochila.contenido.clear()\nreturn m.mochila.anadir('leg_exo', 1)") == 1, "(la invitada lleva un exoesqueleto)")
    apoya("ana", "leg_copiadora", "{'objeto': 'leg_exo'}")
    lanza("ana", "leg_copiadora")
    for r, n in zip(AMBOS, antes):
        p.pronto(r, suelo("leg_exo"), "una sola copia en el suelo de %s" % r, lambda v: v == n + 1)
    chatarra = [p.en(r, suelo("h")) for r in AMBOS]
    p.ana(L + "L.estado_de('leg_copiadora')['cargas'] = 1\nL.estado_de('leg_copiadora')['datos'] = {'objeto': 'leg_exo'}")
    lanza("ana", "leg_copiadora")
    for r, n in zip(AMBOS, chatarra):
        p.pronto(r, suelo("h"), "gastada, deja 4 chatarras una sola vez en %s" % r, lambda v: v == n + 4)
    p.pronto("host", AJENOS, "y el anfitrión ya no la ve", lambda v: v == [])
    p.ok(p.host(L + "return int(L.estado_de('leg_copiadora')['cargas'])") == 3, "una copiadora nueva empezaría con 3 usos")

    print("satélite")
    infectado(0, -21.4)
    apoya("ana", "leg_sputnik", "{'lejos': 20.0}")
    rapido(4)
    lanza("ana", "leg_sputnik")
    p.pronto("host", MUERTO, "el golpe orbital de la invitada lo mata", espera=20)
    rapido(1)
    guarda("ana", "leg_sputnik")
    p.pronto("host", L + "return int(L.estado_de('leg_sputnik')['dia']) == int(m.reloj.dia)", "y el anfitrión no puede repetirlo hoy")

    print("valija")
    infectado(0, -10)
    apoya("ana", "leg_valija")
    rapido(6)
    lanza("ana", "leg_valija")
    for r in AMBOS:
        p.pronto(r, L + "return L.hongos.size()", "%s tiene la zona radiactiva" % r, lambda v: v == 1, espera=30)
    rapido(1)
    p.pronto("host", MUERTO, "la bomba de la invitada lo mata")

    print("entrar tarde y cortes")
    apoya("ana", "leg_acordeon")
    apoya("host", "leg_tesla")
    p.pronto("host", AJENOS, "(el acordeón está apoyado)", lambda v: v == ["leg_acordeon"])
    p.ok(p.host(L + "return L.guardar()['aparatos'].size()") == 2, "la partida guardada incluye lo que apoyó la invitada")
    p.abrir("beto")
    p.pronto("beto", AJENOS, "quien entra tarde ve los dos aparatos", lambda v: v == ["leg_acordeon", "leg_tesla"], espera=15)
    p.ok(p.beto(L + "return [L.hongos.size(), L.abierto(0), L.abierto(9)]") == [1, True, False], "y la zona radiactiva y los cofres abiertos")
    n = p.host(suelo("leg_acordeon"))
    p.matar("ana")
    for r in ("host", "beto"):
        p.pronto(r, suelo("leg_acordeon"), "a la invitada se le corta: su acordeón queda en el suelo de %s" % r, lambda v: v == n + 1, espera=60)
        p.pronto(r, AJENOS, "y ya no está apoyado (%s)" % r, lambda v: "leg_acordeon" not in v)
