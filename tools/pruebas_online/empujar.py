"""Empujar entre dos: un sedan sin batería no lo arranca uno solo; entre dos jugadores de dos copias, sí."""
from piloto import Partida, claro

V = "var v = m.vehiculo_llamado('sedan_prueba')\n"
A = "var A = load('res://scripts/3d/vehiculos/averias_vehiculo.gd')\n"
MIRA = V + "return [v.motor_encendido, v.global_position.x, v.global_position.z, v.empujan.size(), v.t_empuje]"


def espera(p, r, s): p.en(r, "await arbol.create_timer(%f).timeout\nreturn 1" % s, s + 5)


def detras(p, r, x):
    """Se pone detrás del coche, a un lado del paragolpes, y elige "Push"."""
    p.en(r, V + "m.jugador.global_position = v.to_global(Vector3(%f, 0.1, v.medio_largo + 0.5))\nm.jugador.velocity = Vector3.ZERO" % x)
    espera(p, r, 0.5)
    return p.en(r, A + V + "var t = A.texto_empujar(v, false)\nA.alternar_empuje(v)\nInput.action_press('mover_arriba')\nreturn t")


def suelta(p, r): p.en(r, "Input.action_release('mover_arriba')\nm.jugador.empuja_a = null")


def anda(a, b): return ((a[1] - b[1]) ** 2 + (a[2] - b[2]) ** 2) ** 0.5


with Partida("empujar", ["host", "ana"]) as p:
    X, Z = claro(p)
    AQUI = "m.refugio + Vector3(%f, 0.1, %f)" % (X, Z)
    p.host("""var v = m.crear_coche(""" + AQUI + """, 0.0, Vector2i(950, 900), true, 'sedan_prueba', 'sedan', {'estado': 'abandonado', 'salud': 1.0, 'energia': 1.0, 'faltan': [], 'roto': 0.0})
for k in v.partes: v.partes[k] = k != 'bateria'
v.extra.clear()
v.salud = v.vida_max
v.energia = v.energia_max
v._repasar_averia()
v._actualizar_estado()
v.despertar()
red.vehiculo_creado(v)
v.avisar()""")
    p.ana("m.jugador.global_position = " + AQUI + " + Vector3(-4, 0.5, 4)")
    p.pronto("ana", V + "return v != null and v.le_falta('bateria') and not v.motor_encendido", "el sedan sin batería en las dos", espera=10)
    espera(p, "ana", 2.0)
    for r in ("ana", "host"):
        print("solo " + r)
        antes = p.host(MIRA)
        p.ok(detras(p, r, 0.35) == "Push", "se le ofrece empujar")
        p.pronto("host", V + "return v.empujan.size()", "cuenta uno empujando", lambda x: x == 1)
        espera(p, r, 5.0)
        h = p.host(MIRA)
        suelta(p, r)
        p.ok(not h[0] and h[3] == 1 and anda(antes, h) < 2.0, "en 5 s no arranca y casi no se mueve (%.1f m)" % anda(antes, h))
        p.pronto("host", V + "return v.empujan.is_empty()", "al soltar deja de contar")
    print("los dos")
    antes = p.host(MIRA)
    p.ok(detras(p, "ana", 0.5) == "Push" and detras(p, "host", -0.5) == "Push", "se ponen los dos")
    p.pronto("host", V + "return v.empujan.size()", "cuenta dos empujando", lambda x: x == 2, 4)
    p.pronto("host", V + "return v.motor_encendido", "arranca", espera=10)
    p.pronto("ana", V + "return v.motor_encendido", "también para el invitado")
    p.pronto("ana", "return m.jugador.empuja_a == null", "y el invitado deja de empujar solo")
    for r in ("ana", "host"): suelta(p, r)
    espera(p, "ana", 1.5)
    h, a = p.host(MIRA), p.ana(MIRA)
    p.ok(anda(antes, h) > 1.0, "se movió (%.1f m)" % anda(antes, h))
    p.ok(anda(a, h) < 0.7, "en el mismo sitio en las dos (a %.2f m)" % anda(a, h))
    print("y se conduce sin batería")
    p.ana(V + "m.jugador.global_position = v.global_transform * v.sitio(1).origin\nm.subir_al_coche(v)")
    p.pronto("ana", V + "return v.conduzco and v.motor_encendido", "el invitado al volante con el motor andando", espera=8)
