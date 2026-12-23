"""22 · Patrullero: una Lata de la МИЛИЦИЯ. Amarillo reglamentario, franja azul y dos faroles azules. Alcanza a peatones."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lata_base import *
R, A = lata("patrullero", matr="МЛЦ 00-02", milicia=True); c, k, it, p = R.c, R.k, R.i, R.p
AZUL, BLANCO = "pintura2", color("ece6d4")
en_costado(R, A, [(-1.88, .625), (1.95, .625), (1.95, .765), (-1.88, .765)], AZUL, .003, .004)
for y in (.617, .773): linea(R, A, y, BLANCO, .008, .005, z0=-1.86, z1=1.93)
for s, l in LADOS:
    M.letrero(R.puertas["1" + l], c, "МИЛИЦИЯ", -.19, .695, s, .095, BLANCO, "ancha", .74, sale=.010)
    M.letrero(R.puertas["2" + l], c, "ВСЁ ВИЖУ", .60, .690, s, .045, BLANCO, "ancha", .50, sale=.010)
    M.letrero(R.puertas["1" + l], c, "TO OBSERVE AND REPORT YOU", -.19, .50, s, .032, color("22304e"), "ancha", .70)
    q = R.puertas["2" + l]; d = len(q.v); extruir(q, circulo(.60, .50, .055, 24), V(s * 2, 0, 0), Z, Y, .004, color("22304e")); M.pegar(q, c, d, s)
    d = len(q.v); extruir(q, estrella(.60, .50, .046, 5, .45) if "estrella" in globals() else M.estrella(.60, .50, .046, 5, .45), V(s * 2, 0, 0), Z, Y, .004, ROJO); M.pegar(q, c, d, s, sale=.0075)
M.letrero(R.capo, c, "МИЛИЦИЯ", 0, -1.32, 1, .17, color("22304e"), "ancha", 1.0, cara="arriba")
M.letrero(R.baul, c, "МИЛИЦИЯ", 0, .735, 1, .040, color("22304e"), "ancha", .40, cara="atras")
# ---- barra de techo: dos faroles azules de tarro y el altavoz de los consejos
z = .30; y = k.techo(z) + .010; pz = pieza("sirena", (0, y, z)); pz.trozo()
tubo(pz, V(-.50, y + .045, z), V(.50, y + .045, z), .014, "cromo", 10)
for s in (-1, 1):
    tubo(pz, V(s * .42, y + .045, z), V(s * .52, k.punto_arriba(s * .52, z)[0].y + .004, z), .011, "cromo", 8)
    revolucion(pz, V(s * .33, y + .045, z), Y, [(.0, 0), (.080, 0), (.086, .012), (.086, .026), (.078, .030)], "cromo", 24)
    revolucion(pz, V(s * .33, y + .075, z), Y, [(.074, 0), (.076, .030), (.072, .085), (.056, .115), (.030, .128), (.0, .131)], "sirena_azul", 24)
    for i in range(12):
        t = math.pi * i / 6; tubo(pz, V(s * .33 + .0762 * math.cos(t), y + .078, z + .0762 * math.sin(t)), V(s * .33 + .072 * math.cos(t), y + .158, z + .072 * math.sin(t)), .0032, "sirena_azul", 4)
revolucion(pz, V(0, y + .115, z + .11), V(0, 0, -1), [(.0, 0), (.030, .0), (.034, .05), (.030, .09), (.045, .15), (.078, .205), (.108, .235), (.112, .238), (.104, .234), (.030, .11), (.0, .10)], color("a9aca6"), 24)
tubo(pz, V(0, y + .045, z), V(0, y + .09, z), .014, "metal_osc", 8)
# ---- faro buscador del parante, antena larga y tablero con radio y multas
q, n = k.punto_costado(-.52, 1.02, -1); f = q + V(-.09, .05, -.05); tubo(p, q - n * .02, f + V(.02, -.02, .02), .008, "cromo", 8); faro_redondo(p, f, V(-.05, .02, -1), .058, "cromo", .05)
M.antena(p, c.punto_arriba(.55, 1.75)[0], .95, -.10) if hasattr(M, "antena") else antena(p, c.punto_arriba(.55, 1.75)[0], .95, -.10)
caja(it, V(0, .50, -.30), (.085, .085, .10), color("5b6a5c"), .012); disco(it, V(-.03, .545, -.198), Z, .026, .012, "cromo", 16); disco(it, V(.045, .545, -.198), Z, .012, .02, "plastico", 12)
for i in range(4): caja(it, V(.0, .455 + .012 * i, -.199), (.06, .003, .003), "interior_negro", .001, pasos=1)
barrido(it, bezier3(V(.06, .47, -.20), V(.16, .36, -.10), V(.13, .50, .02), V(.02, .60, -.24), 12), .005, "goma", 6)
yb = c.hombro(-.8) + .040; d = V(-.05, yb + .015, -.70); caja(it, d, (.085, .014, .055), color("d0c8b2"), .002, pasos=1); M.letras(it, "ШТРАФ", d + V(0, .0155, 0), X, V(0, 0, -1), .028, ROJO, "ancha", .13)
# gorra de plato olvidada en la repisa
g = V(.18, .915, 1.19); revolucion(it, g, Y, [(.085, 0), (.088, .035), (.125, .062), (.128, .070), (.10, .080), (.0, .084)], color("4c5a6b"), 26); revolucion(it, g + Y * .003, Y, [(.0875, 0), (.0895, .030)], ROJO, 26)
extruir(it, [(-.075, 0), (.075, 0), (.045, -.045), (-.045, -.045)], g + V(0, .004, .080), X, V(0, .3, -1).normalized(), .004, "interior_negro", .001); disco(it, g + V(0, .040, .100), V(0, .3, 1).normalized(), .016, .004, color("c9a227"), 14)
cerrar("patrullero")
