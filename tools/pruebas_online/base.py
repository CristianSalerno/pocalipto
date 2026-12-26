"""Almacén, objetos del suelo, huerto, lámparas, daños, obra y búnker con 2 copias; un tercero entra a media partida
y se corta de golpe. Los "dos a la vez" se fuerzan con multiplayer_poll apagado: ninguno ve lo del otro a tiempo."""
from piloto import Partida

NOMBRE = 'load("res://datos/objetos.gd").OBJETOS["%s"]["nombre"]'
def lleva(t): return "return m.mochila.cantidad(%s)" % (NOMBRE % t)
def vaciar(t): return "m.mochila.quitar(%s, 99)" % (NOMBRE % t)
SORDO, OYE = "arbol.multiplayer_poll = false", "arbol.multiplayer_poll = true"
PIEZA = "var p = m.construccion_en(Vector2i(%d, %d), %s)\n"

with Partida("base", ["host", "ana"]) as p:
    x, z = p.host("var c = m.jugador.global_position\nreturn [floori(c.x) + 4, floori(c.z) + 4]")
    def pieza(dx, n="0.0"): return PIEZA % (x + dx, z, n)
    def suma(t): return p.host(lleva(t)) + p.ana(lleva(t))
    def a_la_vez(antes_ana, antes_host):
        p.ana(SORDO); p.host(SORDO)
        p.ana(antes_ana); p.host(antes_host)
        p.ana(OYE); p.host(OYE)

    print("almacén")
    p.host("m.almacen_meter('c', 5)")
    p.pronto("ana", "return m.almacen_cuantos('c')", "lo que mete el anfitrión lo ve el invitado", lambda v: v == 5)
    p.ana("m.almacen_meter('t', 3)")
    p.pronto("host", "return m.almacen_cuantos('t')", "lo que mete el invitado lo ve el anfitrión", lambda v: v == 3)
    for r in ("host", "ana"): p.en(r, vaciar("c"))
    saca = "m.mochila.anadir('c', 5)\nreturn m.almacen_sacar('c', 5)"
    a_la_vez(saca, saca)
    p.pronto("ana", lleva("c"), "los dos sacan 5 latas a la vez: al invitado se le descuentan", lambda v: v == 0)
    p.ok(suma("c") == 5, "siguen siendo 5 latas en total")
    p.ok(p.host("return m.almacen_cuantos('c')") == 0 and p.ana("return m.almacen_cuantos('c')") == 0, "almacén vacío en los dos")

    print("suelo")
    for r in ("host", "ana"): p.en(r, vaciar("c"))
    O = "var o = red.extra.base._objeto_en('c', m.get_meta('sitio'))\n"
    for r in ("host", "ana"): p.en(r, "m.set_meta('sitio', Vector3(%d, 0.5, %d))" % (x, z + 6))
    p.host("m._crear_objeto('c', m.get_meta('sitio'), 3)\nm.set_meta('sitio', red.extra.base._objeto_en('c', m.get_meta('sitio')).global_position if red.extra.base._objeto_en('c', m.get_meta('sitio')) else m.get_meta('sitio'))")
    p.pronto("ana", O + "return o.cantidad if o else 0", "aparece lo que dejan en el suelo", lambda v: v == 3)
    coge = O + "o.usar(m)"
    a_la_vez(coge, coge)
    p.pronto("ana", lleva("c"), "los dos cogen el mismo montón: uno se queda sin él", lambda v: v == 0)
    p.ok(suma("c") == 3, "3 latas en total")
    p.ana("m._crear_objeto('c', m.get_meta('sitio'), 2)\nm._crear_objeto('c', m.get_meta('sitio'), 1)")
    cuenta = "var n = 0\nfor o in arbol.get_nodes_in_group('interactuables'):\n\tif o.get('tipo') is String and o.tipo == 'c' and o.global_position.distance_to(m.get_meta('sitio')) < 0.3:\n\t\tn += o.cantidad\nreturn n"
    p.pronto("host", cuenta, "dos montones en el mismo sitio no se pisan", lambda v: v == 3)

    print("huerto")
    for r in ("host", "ana"): p.en(r, vaciar("s") + "\n" + vaciar("g") + "\nm.mochila.anadir('s', 1)\nm.mochila.anadir('a', 1)")
    p.host("m.clima.set('intensidad', 0)\nm.crear_construccion('huerto', Vector2i(%d, %d), false, 0.0, 0.0, -1)" % (x, z))
    p.pronto("ana", pieza(0) + "return p != null", "el huerto se ve en los dos")
    a0 = suma("a")
    planta = pieza(0) + "p.usar(m)"
    a_la_vez(planta, planta)
    p.pronto("ana", lleva("s"), "los dos plantan a la vez: una semilla vuelve", lambda v: v == 1)
    p.ok(p.host(lleva("s")) == 0, "la otra quedó plantada")
    p.host(pieza(0) + "p.regado = false\np._dibujar_cultivo()\nred.extra.base.huerto_cambio(p)")
    p.pronto("ana", pieza(0) + "return p.plantado and not p.regado", "seco para los dos")
    p.ana(planta)
    p.pronto("host", pieza(0) + "return p.regado", "el invitado riega y el anfitrión lo ve")
    p.ok(suma("a") == a0 - 1, "se gastó un agua")
    p.host("for i in 6:\n\tvar q = m.construccion_en(Vector2i(%d, %d), 0.0)\n\tq.regado = true\n\tq.pasar_dia()" % (x, z))
    p.pronto("ana", pieza(0) + "return p.listo()", "crece en el anfitrión y se ve listo")
    a_la_vez(planta, planta)
    p.pronto("ana", pieza(0) + "return p.plantado", "cosechan los dos a la vez: queda vacío", lambda v: not v)
    g = p.host(lleva("g")); ga = p.ana(lleva("g"))
    p.ok(g > 0 and ga == 0, "cosecha una sola vez (anfitrión %s, invitado %s)" % (g, ga))
    p.host(pieza(0) + "p.plantar()\nfor i in 6:\n\tp.regado = true\n\tp.pasar_dia()")
    p.pronto("ana", pieza(0) + "return p.listo()", "otra cosecha lista")
    p.ana(planta)
    p.pronto("ana", lleva("g"), "la recoge el invitado")

    print("obra")
    p.ana("m.crear_construccion('lampara', Vector2i(%d, %d), false, 0.0, 0.0, -1)" % (x + 1, z))
    p.pronto("host", pieza(1) + "return p != null", "lámpara puesta por el invitado")
    antes = p.host(pieza(1) + "return p.abierta")
    p.ana(pieza(1) + "p.usar(m)")
    p.pronto("host", pieza(1) + "return p.abierta", "la lámpara cambia en los dos", lambda v: v != antes)
    p.host("m.crear_construccion('muro', Vector2i(%d, %d), false, 0.0, 0.0, -1)" % (x + 2, z))
    p.pronto("ana", pieza(2) + "return p != null", "muro")
    p.host(pieza(2) + "p.recibir_dano(10.0)")
    p.pronto("ana", pieza(2) + "return p.salud_max - p.salud", "el daño se ve en el invitado", lambda v: abs(v - 10) < 0.1)
    p.ana(pieza(2) + "p.reparar()")
    p.pronto("host", pieza(2) + "return p.danada()", "el invitado la repara", lambda v: not v)
    for r in ("host", "ana"): p.en(r, vaciar("m"))
    des = pieza(2) + "m.construccion.desmontar(p)"
    a_la_vez(des, des)
    coste = p.host("return load('res://datos/construcciones.gd').PIEZAS['muro']['coste']")
    p.pronto("ana", lleva("m"), "los dos desmontan la misma pared: una sola devolución", lambda v: v == 0)
    p.ok(suma("m") == coste.get("m", 0), "maderas en total: %s" % coste.get("m"))
    for r in ("host", "ana"): p.en(r, vaciar("m"))
    pone = "m.crear_construccion('%s', Vector2i(" + "%d, %d), false, 0.0, 0.0, -1)" % (x + 3, z)
    a_la_vez(pone % "muro", pone % "lampara")
    p.pronto("ana", pieza(3) + "return p.pieza", "los dos construyen en la misma casilla: queda la del anfitrión", lambda v: v == "lampara")
    p.ok(p.ana(lleva("m")) == coste.get("m", 0), "y el invitado recupera sus materiales")

    p.ana("m.crear_construccion('cama', Vector2i(%d, %d), true, 0.0, 0.0, -1)" % (x + 5, z + 3))
    CAMA = "var c = Vector2i(%d, %d)\nvar p = m.construccion_en(c)\nreturn -9 if p == null or p.pieza != 'cama' else p.pies" % (x + 5, z + 3)
    p.pronto("host", CAMA, "la cama del invitado, con los pies hacia el mismo lado", lambda v: v == p.ana(CAMA) and v != -9)

    print("búnker")
    p.ana("m.crear_construccion('escotilla', Vector2i(%d, %d), false, 0.0, 0.0, -1)" % (x - 6, z))
    CEL = "return m.bunker.excavadas.size()"
    p.pronto("host", CEL, "la trampilla del invitado cava la entrada en los dos", lambda v: v == 9)
    p.ana("m.bunker.cavar(Vector2i(%d, %d))" % (x - 4, z))
    p.host("m.bunker.cavar(Vector2i(%d, %d))" % (x - 6, z + 2))
    p.pronto("host", CEL, "cava el invitado", lambda v: v == 11)
    p.pronto("ana", CEL, "cava el anfitrión", lambda v: v == 11)
    p.host("m.bunker.revestir_varias([Vector2i(%d, %d)])" % (x - 6, z))
    p.pronto("ana", "return m.bunker.revestidas.size()", "hormigón", lambda v: v == 1)
    p.ana("m.crear_construccion('lampara', Vector2i(%d, %d), false, 0.0, m.bunker.PROFUNDIDAD, -1)" % (x - 6, z + 1))
    p.pronto("host", pieza(-6).replace(", %d)" % z, ", %d)" % (z + 1)).replace("0.0", "m.bunker.PROFUNDIDAD") + "return p != null", "lámpara dentro del búnker")
    p.ana("m.bunker.bajar(m.construccion_en(Vector2i(%d, %d), 0.0))" % (x - 6, z))
    p.pronto("host", "for id in red.remotos:\n\treturn red.remotos[id].global_position.y", "se ve al invitado abajo", lambda v: v is not None and v < -8, 12)

    print("entra un tercero a media partida")
    p.host("m.almacen_meter('c', 7)\n" + pieza(0) + "p.plantar()")
    p.abrir("beto", esperar=False)
    # Mientras carga: cambia el almacén y el búnker
    p.host("for i in 60 * 12:\n\tawait arbol.process_frame\nm.almacen_meter('t', 4)\nm.bunker.cavar(Vector2i(%d, %d))" % (x - 6, z + 3), 60)
    p._leer("beto", 0, 240)
    FOTO = """var k = m.bunker.excavadas.keys()
k.sort()
var ob = []
for c in arbol.get_nodes_in_group('construcciones'):
	ob.append(str([c.pieza, c.casilla, c.nivel, c.abierta, c.cultivo_guardar()]))
ob.sort()
var al = str(m.almacen.get('c', 0), '/', m.almacen.get('t', 0))
return [str(k).md5_text(), k.size(), ob, al]"""
    base = p.host(FOTO)
    p.pronto("beto", FOTO, "el que entra ve lo mismo: %d casillas de búnker, %d piezas, almacén %s" % (base[1], len(base[2]), base[3]), lambda v: v == base, 10)
    p.pronto("ana", FOTO, "y el que ya estaba también", lambda v: v == base)
    p.beto("m.almacen_sacar('c', 2)")
    p.pronto("ana", "return m.almacen_cuantos('c')", "de invitado a invitado", lambda v: v == int(base[3].split('/')[0]) - 2)
    p.matar("beto")
    p.pronto("host", "return red.jugadores.size()", "corte brusco: el anfitrión lo saca", lambda v: v == 2, 40)
    p.pronto("ana", "return red.jugadores.size()", "y el otro invitado también", lambda v: v == 2)
