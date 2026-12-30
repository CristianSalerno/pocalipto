"""Villa Consigna con 2 copias (AL-06 y AL-07): el invitado ve la aldea, la marcha, los cantos y la Marchomóvil,
y recibe la excusa al ofrecer casa."""
import os
import time
os.environ.setdefault("POCALIPTO_ALDEA", "villa_consigna")
from piloto import Partida

A = "var a = m.modulo('aldeas').aldeas.get('villa_consigna')\n"
M = A + "var c = a.get_meta('marcha')\n"
GENTE = "var g = {}\nfor x in arbol.get_nodes_in_group('supervivientes'):\n\tg[x.nombre] = x\n"
SIETE = ["Luna", "Sol", "Río", "Teo", "Bruno", "Ernesto", "Kiki"]
MARCHAN = GENTE + "return %s.filter(func(n): return g.has(n) and g[n].estado == 'marchar').size()" % SIETE

with Partida("consigna", ["host", "ana"]) as p:
    sitio = A + "return [Vector3i(a.global_position), a.datos['id']]"
    p.ok(p.host(sitio) == p.ana(sitio), "la aldea está en el mismo sitio")
    for r in ("host", "ana"):
        p.en(r, A + "m.depuracion.inmortal = true\nm.reloj.minutos = 13 * 60.0\nm.jugador.global_position = a.to_global(Vector3(%d, 0.3, 24))" % (12 if r == "host" else -12))
    p.pronto("ana", GENTE + "return %s.filter(func(n): return g.has(n) and g[n].remoto).size()" % SIETE, "el invitado ve a los siete", lambda v: v == 7, 25)
    p.host(M + "c._t = 0.0")
    p.pronto("host", MARCHAN, "marchan los siete", lambda v: v == 7, 15)
    p.pronto("ana", MARCHAN, "y el invitado los ve marchar", lambda v: v == 7, 10)
    f = p.ana(M + "return c.furgon_s")
    p.pronto("ana", M + "return c.furgon_s", "la Marchomóvil los sigue también en su pantalla", lambda v: abs(v - f) > 3.0, 30)
    p.pronto("ana", GENTE + "return %s.filter(func(n): return g[n].burbuja.visible and '!' in g[n].burbuja.text).size()" % SIETE, "y los oye cantar", lambda v: v > 0, 15)
    print("excusa")
    s = GENTE + "var s = g['Kiki']\n"
    # la marcha sigue andando mientras viaja el pedido: si se alejó, se vuelve a tocar (como haría un jugador)
    habla, intentos = False, 0
    while not habla and intentos < 3:
        intentos += 1
        p.ana(s + "m.jugador.global_position = s.global_position + Vector3(1.0, 0.2, 0)\ns.usar(m)")
        for _ in range(10):
            time.sleep(0.5)
            if p.host(s + "return s.estado == 'hablando'"):
                habla = True
                break
    p.ok(habla, "Kiki sale de la fila para hablar con el invitado (intentos: %d)" % intentos)
    time.sleep(3)
    p.ok(p.host(s + "return s.estado == 'hablando'"), "y sigue ahí mientras charlan")
    p.ok("megs" in str(p.ana(s + "return s.conversacion.elegir('casa')['texto']")), "y le contesta con su excusa")
