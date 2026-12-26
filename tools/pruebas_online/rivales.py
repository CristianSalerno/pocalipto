"""Grupos rivales con 2 copias (y un tercero que entra a media partida): avisos, enfado, golpes, bajas, asalto y derrota."""
from piloto import Partida

T = "var t = null\nfor x in arbol.get_nodes_in_group('territorios'):\n\tif x.id == 'cuervos':\n\t\tt = x\n"
VIVOS = "var v = arbol.get_nodes_in_group('rivales').filter(func(r): return is_instance_valid(r) and not r.get('muriendo'))\n"
SITIOS = "var d = {}\nfor x in arbol.get_nodes_in_group('territorios'):\n\td[x.id] = [snappedf(x.global_position.x, 0.1), snappedf(x.global_position.z, 0.1), x.efectivos]\nreturn str(d)"

with Partida("rivales", ["host", "ana"]) as p:
    print("campamentos")
    a, b = p.host(SITIOS), p.ana(SITIOS)
    p.ok(a == b and "cuervos" in a, "los mismos campamentos en el mismo sitio")
    print("visita del invitado (el anfitrión se queda en casa)")
    p.ana(T + "m.jugador.global_position = t.global_position + Vector3(0, 0.3, 14)")
    p.pronto("host", T + "return t.guardias.size()", "salen los guardias porque llega el invitado", lambda v: v >= 2, 15)
    p.pronto("ana", VIVOS + "return v.size()", "el invitado los ve", lambda v: v >= 2, 15)
    p.pronto("host", T + "return t._alerta >= 0.0 or t.hostil", "le avisan", espera=15)
    p.pronto("ana", T + "return t.hostil", "si no se va, el grupo se enfada (lo sabe el invitado)", espera=20)
    p.ana(VIVOS + "m.depuracion.inmortal = false\nm.jugador.global_position = v[0].global_position + Vector3(1.0, 0.3, 0)")
    p.pronto("ana", "return m.supervivencia.salud < 100.0", "le pegan al invitado", espera=30)
    p.ana("m.depuracion.inmortal = true")
    dist = T + VIVOS + "var n = 0\nfor r in v:\n\tif r.global_position.distance_to(t.global_position) < 90.0:\n\t\tn += 1\nreturn n"
    print("baja")
    n = p.host(T + "return t.efectivos")
    p.ana(VIVOS + "v[0].recibir_golpe(500.0, m.jugador.global_position)")
    p.pronto("host", T + "return t.efectivos", "el invitado mata a uno: hay uno menos en el anfitrión", lambda v: v == n - 1)
    p.pronto("ana", T + "return t.efectivos", "y en el invitado", lambda v: v == n - 1)
    p.ana("m.jugador.global_position = m.refugio + Vector3(0, 0.3, 3)")
    p.pronto("ana", T + "return not t.hostil", "si se va lejos, se calman", espera=15)
    print("tercero a media partida")
    p.abrir("beto")
    p.pronto("beto", T + "return t.efectivos", "el que entra sabe cuántos quedan", lambda v: v == n - 1)
    print("asalto")
    p.host(T + "t.lanzar_asalto()")
    c = p.host(T + "return t.asaltantes.size()")
    p.ok(c > 0, "salen %s asaltantes" % c)
    for r in ("ana", "beto"):
        p.en(r, "m.jugador.global_position = m.refugio + Vector3(0, 0.3, 3)")
        p.pronto(r, "return arbol.get_nodes_in_group('rivales').filter(func(x): return x.asaltante).size()", "%s ve asaltantes" % r, lambda v: v > 0, 20)
    print("derrota")
    p.host(T + "for r in t.guardias + t.asaltantes:\n\tr.recibir_golpe(500.0, r.global_position + Vector3(1, 0, 0))\nt.efectivos = 1\nt.baja(m)")
    for r in ("host", "ana", "beto"):
        p.pronto(r, T + "return t.derrotado and t.efectivos == 0", "derrotado en %s" % r)
