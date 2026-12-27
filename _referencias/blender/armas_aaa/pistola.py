"""Pistola de servicio inspirada en la Makarov PM (161 x 127 x 30,5 mm; cañón 93,5). 8 balas 9x18.
Medidas en mm con el cero en la trasera de la corredera y el eje del cañón en y=0. Se exporta con el origen en la palma.
Uso: Blender -b -t 4 --python pistola.py -- [rapido|final] [carpeta de fotos]"""
import math, os, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller_pbr as T
from taller_pbr import V, caja, cilindro, extruir, revolucion, barrido, bezier, tubo, restar, sumar, cruzar, biselar, pieza, vacio
A = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["rapido"]
MODO = A[0]; FOTOS = A[1] if len(A) > 1 else T.TEMP
PALMA = (22, -58, 0)
T.nuevo()
subprocess.run(["python3", os.path.join(T.AQUI, "grabados_pistola.py"), T.TEMP], check=True)
for l in ("der", "izq", "sup", "tras"): T.lienzo(l, "%s/pistola_%s.npy" % (T.TEMP, l), 10.5 if l == "sup" else None)
AC, CL, OS, BQ = "acero_pavonado", "acero_mecanizado", "acero_oscuro", "baquelita_oscura"
T.variante("baquelita_oscura", "baquelita", color=(.088, .0165, .0095), rug=.31, desgaste=.65, veta=.34)      # rojo oscuro, casi liso
T.RECETAS["acero_pavonado"]["desgaste"] = .85
# donde se toca o frota de verdad: boca, cantos de la corredera (funda), estrías, seguro, frente de la empuñadura, talón, martillo, gatillo
for z in ((152, 0, 0, 7, 15, 13, 1), (132, -13, 0, 12, 5, 13, .7), (90, 11, 9, 70, 3.5, 4, .6), (90, 11, -9, 70, 3.5, 4, .6), (18, 0, 11, 17, 12, 4, .6), (18, 0, -11, 17, 12, 4, .5), (23, 5, -13.5, 9, 7, 4, 1),
          (49, -62, 0, 7, 36, 9, .8), (143, 16, 0, 6, 3, 4, .9), (12, 15, 0, 7, 4, 10, .8), (51, -17, -13, 9, 5, 4, .9), (-5, 6, 0, 6, 6, 5, .9), (83, -36, 0, 6, 14, 5, .7), (48, -107, 0, 9, 5, 11, .8),
          (110, -34, 0, 5, 18, 7, .5), (84, -48.5, 0, 28, 3, 6, .5), (28, -45, 14.5, 18, 14, 4, .45), (28, -45, -14.5, 18, 14, 4, .45), (-4, -14, 0, 7, 4, 11, .7)): T.roce(*z)
INC = .205                                            # inclinación de la empuñadura (avance por mm de altura)
def cen(y): return 41 + (y + 12) * INC                # centro del cargador a cada altura

# ---------------------------------------------------------------- corredera
def sec(w, abajo, arriba, r): return [(-w, abajo, .6), (-w, 4.5, 7), (-6.2, arriba - 1.1, 3), (-4.2, arriba, .5), (4.2, arriba, .5), (6.2, arriba - 1.1, 3), (w, 4.5, 7), (w, abajo, .6)]
co = extruir(sec(11, -11.5, 12.4, 0), 0, 152, AC, 0, seg=6, eje="f")
perfil = extruir([(0, -11.5, .8), (127.5, -11.5, .4), (129, -16.2, 2.2), (140, -15.0, 5), (152, -7.5, 4), (152, 9.6, 3), (149, 12.4, 3), (3, 12.4, 2.5), (0, 9, 2)], -20, 20, AC, 0, seg=5)
nariz = extruir([(-11, -17, 5.5), (-11, 0), (11, 0), (11, -17, 5.5)], 128.6, 152, AC, 0, seg=6, eje="f")
co = cruzar(sumar(co, nariz), perfil)
restar(co, caja((-1, 62), (-14, -6.3), (-7.8, 7.8), CL, 0),                    # canal bajo el bloque de cierre
       caja((61.9, 128.4), (-14, -1), (-8.6, 8.6), CL, 0),
       revolucion([(0, 62), (9.0, 62), (9.0, 146), (7.4, 147), (7.4, 154), (0, 154)], 0, 0, CL, 28),
       caja((-1, 9), (-14, 7.5), (-3.9, 3.9), CL, 0))                          # ranura del martillo
restar(co, extruir([(62, -3.6, .8), (93, -3.6, 2), (93, 15, 0), (62, 15, 0)], 1.4, 16, CL, 0, seg=3))   # ventana
restar(co, caja((36, 62.5), (-1.4, 3.2), (9.9, 14), CL, 0))                    # cajera del extractor
restar(co, caja((8, 15.5), (11.0, 14), (-9, 9), CL, 0))
biselar(co, .32)
extr = extruir([(37, -.9, .6), (61.6, -1.1, .3), (61.6, 2.8, .3), (52, 2.8, 1), (50, 2.2, 1), (37, 2.4, .6)], 9.4, 11.35, CL, .3)
alza = extruir([(-8.6, 10.9), (-8.6, 13.2, .8), (-7, 16.3, .8), (-1.65, 16.3), (-1.65, 13.7), (1.65, 13.7), (1.65, 16.3), (7, 16.3, .8), (8.6, 13.2, .8), (8.6, 10.9)], 8.15, 15.35, AC, .3, eje="f")
guion = extruir([(133, 12), (134.5, 13.2, .5), (141.5, 16.3, .3), (143.5, 16.3, .6), (147, 12)], -1.4, 1.4, AC, .25)
perc = cilindro((61.4, 62.25), 0, 0, 1.6, OS, "f", 0, 12)
muelle = T.resorte(131, 146.6, 0, 0, 7.6, .6, 5, CL, 5, 12)
pieza("corredera", [co, extr, alza, guion, perc, muelle], (0, 0, 0), "arma", 1.25)
# seguro (izquierda de la corredera): eje y palanca con pulgar
sg = [cilindro(9.5, 0, (-13.0, -10.2), 5.0, AC, "x", .5, 22),
      extruir([(8, -3.4, 1.5), (18, 1.2, 1.5), (26.5, 4.0, 1.4), (27.5, 8.2, 1.2), (24, 8.4, 1), (15, 5.4, 2), (8, 4.6, 2)], -13.4, -11.25, AC, .45, seg=3),
      caja((20.0, 26.6), (4.6, 7.8), (-15.2, -13.0), AC, .5)]
for i in range(4): sg.append(caja((20.7 + i * 1.5, 21.4 + i * 1.5), (4.7, 7.7), (-15.75, -15.0), AC, .22))
pieza("seguro", sg, (9.5, 0, -11), "corredera", 1.2)

# ---------------------------------------------------------------- armazón
ar = extruir([(-8, -13.2, 1.2), (-5, -11.6, 1), (127, -11.6, .5), (127.4, -17.4, 2.5), (113, -21.8, 5), (64, -22.4, 3), (57.5, -28, 5), (42, -104, 1), (6, -104, 1), (15, -34, 4), (9, -23, 5), (-6, -17.0, 2)], -9.6, 9.6, AC, .5, seg=4)
hombros = extruir([(-6.5, -13.2, 1.5), (-4, -11.7, 1), (126.8, -11.7, .5), (127.2, -17.2, 2.5), (113, -21.6, 5), (64, -22.2, 3), (57.2, -26.9, 1.5), (7.6, -26.9, 1.2), (4.6, -21, 5), (-5, -16.4, 2)], -10.8, 10.8, AC, .6, seg=4)
ar = sumar(ar, hombros)
pozo = extruir([(cen(-8) - 17.3, -8), (cen(-8) + 17.3, -8), (cen(-106) + 17.3, -106), (cen(-106) - 17.3, -106)], -6.7, 6.7, CL, 0)
restar(ar, pozo, caja((62, 124), (-15.5, -8), (-7, 7), CL, 0), caja((66, 100), (-25, -10), (-4, 4), CL, 0), caja((-3, 26), (-24, -8), (-4.4, 4.4), CL, 0))
biselar(ar, .3)
# guías que asoman bajo la corredera y cañón fijo con su recámara
rieles = [caja((14, 124), (-12.2, -8.4), (s * 8.3 - .6, s * 8.3 + .6), CL, .2) for s in (-1, 1)]
bloque = extruir([(63, -13, 1), (63, -2), (92, -2), (90, -13, 2)], -6.2, 6.2, CL, .4)
canon = revolucion([(4.75, 88), (4.95, 63.4), (5.6, 62.3), (7.6, 62.3), (8.3, 63.0), (8.3, 94), (6.45, 96), (6.35, 152.2), (5.5, 153.4), (4.9, 153.4), (4.55, 152.6), (4.55, 118), (0, 118)], 0, 0, CL, 28)
rampa = extruir([(57.6, -10), (63.2, -4.6), (66, -4.6), (66, -13), (57.6, -13)], -4.4, 4.4, CL, .3)
estrias = [caja((119, 152.4), (-.45, .45), (3.95, 4.7), CL, 0) for _ in range(6)]
for i, e in enumerate(estrias): T.girar(e, i * 60, V(0, 0, 0), "f")
fondo_anima = cilindro((117.6, 118.4), 0, 0, 4.6, OS, "f", 0, 16)
# guardamonte
gm = barrido([V(111, -18.5), V(110.6, -24), V(110.4, -31)] + bezier(V(110, -36), V(109, -48.6), V(97, -48.9), n=6) + [V(88, -48.8), V(76, -48.2)] + bezier(V(68, -47.2), V(58, -46), V(53.2, -38), n=5), 1.0, AC, 14,
             ovalado=(4.7, 1.8), n=3.6)
# retenida de la corredera (izquierda), pasadores, uñeta del cargador, anilla
rt = [extruir([(47, -20.2, 1.2), (56, -20.4, 1.2), (58, -16.6, 1.5), (78, -14.6, 1.2), (78, -12.4, .8), (56, -13.6, 1), (47, -14.2, 1)], -12.5, -10.6, AC, .35, seg=3),
      caja((47.6, 55.4), (-19.8, -14.6), (-14.2, -12.2), AC, .6)]
pas = [T.remache(f, y, s * 10.75, r, CL, .35, 14) for f, y, r in ((86, -16.4, 2.1), (4.5, -15.6, 1.9)) for s in (-1, 1)]
un = [extruir([(-6.5, -99.5, 1), (4.2, -99.5, 1), (4.2, -108.4, 1), (0, -110.2, 1), (-7.2, -109.4, 1.2)], -4.2, 4.2, AC, .5)]
un += [caja((-7.7, -6.6), (-108.4 + i * 1.7, -107.6 + i * 1.7), (-3.8, 3.8), AC, .2) for i in range(4)]
an = [barrido([V(-1.5, -98, -13.4)] + bezier(V(-1.5, -98, -16.5), V(-1.6, -100, -18.6), V(-2, -103, -18.6), n=3) + [V(-2.4, -106, -18.3)] + bezier(V(-2.6, -109, -17), V(-2.6, -109.6, -14.5), V(-2.4, -106.5, -12.6), n=4), 1.15, AC, 8, ref=V(1, 0, 0))]
# cachas de una sola pieza que abrazan el lomo
est = []
for y, f0, f1, w, n in ((-26.93, 7.9, 53.6, 12.6, 3.6), (-28.1, 7.0, 54.2, 13.5, 3.5), (-32, 5.6, 53.4, 13.9, 3.2), (-42, 3.4, 51.6, 14.6, 3.1), (-55, 1.6, 49.2, 15.2, 3.1), (-70, -.8, 46.2, 15.25, 3.1), (-85, -3.8, 43.2, 15.0, 3.2),
                        (-96, -6.2, 40.8, 14.7, 3.3), (-101.6, -7.2, 39.8, 14.4, 3.4), (-103.4, -6.6, 39.0, 13.6, 3.4)):
    est.append((y, (f0 + f1) / 2, w, (f1 - f0) / 2, n))
ch = T.cuerpo(est, BQ, 40, "y")
restar(ch, extruir([(16, -20), (75, -20), (75, -34), (42.4, -106), (4.6, -106)], -9.7, 9.7, BQ, 0), caja((-20, 5), (-107, -98.8), (-4.8, 4.8), BQ, 0))
tc = [T.girar(T.tornillo(0, 0, 0.01, 3.6, CL, .7, .4), -90, V(0, 0, 0), "y")]
T.mover(tc[0], 1.6, -58, 0)
pieza("arma", [ar, bloque, canon, rampa, fondo_anima, gm, ch] + rieles + estrias + rt + pas + un + an + tc, (0, 0, 0), None, 1.0)

# ---------------------------------------------------------------- gatillo y martillo
g = extruir([(83.6, -13.5, 1), (90.2, -13.5, 1), (90.6, -21, 6), (89.6, -29, 8), (86.6, -37, 8), (84.9, -42.5, 5), (85.8, -46.4, 1), (83.0, -46.9, 1.2), (80.8, -42.5, 5), (81.6, -36, 8), (84.2, -29, 8), (84.9, -21, 5)], -3.1, 3.1, AC, .9, seg=4, bseg=2)
pieza("gatillo", [g], (86, -16.4, 0), "arma")
mt = extruir([(9.5, -19, 3), (9.5, -9, 1.5), (3.2, -2, 2), (1.4, 4.6, .8), (-1.2, 7.8, 1.5), (-6.6, 8.6, 1.8), (-7.6, 5.4, 1.6), (-4.6, 2.2, 2), (-3.4, -5, 3), (0, -13, 3), (1.5, -19, 3)], -3.3, 3.3, AC, .5, seg=4)
restar(mt, cilindro(-3.3, 4.6, (-6, 6), 1.5, CL, "x", 0, 12))
mt_r = [T.girar(caja((-8.2, -6.6), (5.0 + i * .95, 5.45 + i * .95), (-3.0, 3.0), AC, .15), 0, V(0, 0, 0)) for i in range(4)]
pieza("martillo", [mt] + mt_r, (4.5, -15.6, 0), "arma")

# ---------------------------------------------------------------- cargador con ventanas, muelle y balas
def pm(y, df, x=0): return (cen(y) + df, y)
cg = extruir([pm(-11.6, -16.4), pm(-13.4, 11), pm(-15.5, 16.4), pm(-104, 16.4), pm(-104, -16.4)], -6.1, 6.1, CL, .5)
restar(cg, extruir([pm(-6, -15.4), pm(-6, 15.4), pm(-103, 15.4), pm(-103, -15.4)], -5.2, 5.2, OS, 0))
restar(cg, extruir([pm(-34, -10.5) + (2,), pm(-34, 10.5) + (2,), pm(-88, 10.5) + (2,), pm(-88, -10.5) + (2,)], -9, 9, CL, 0, seg=3))
biselar(cg, .22)
labios = [T.girar(caja((25, 47), (-12.4, -11.6), (s * 4.7 - 1.5, s * 4.7 + 1.5), CL, .25), -s * 28, V(36, -12, s * 5.8), "f") for s in (-1, 1)]
base = extruir([(4.6, -104, .8), (40, -104, .5), (46, -103.4, 1.5), (52.5, -104.6, 1.8), (53.5, -108, 1.6), (47, -109.4, 4), (38, -110.6, 3), (4.6, -110.4, 1.5)], -9.6, 9.6, AC, .8, seg=4)
base_l = [caja((12, 32), (-111.2, -110.2), (-5, 5), AC, .3)]
elev = extruir([pm(-88, -9.6), pm(-88, 9.6), pm(-91, 9.6), pm(-91, -9.6)], -4.8, 4.8, AC, .3)
zig = []
def bala(i): 
    y = -16.2 - i * 8.6 + (0 if i else .6); f = cen(y) - 14.0
    o = T.cartucho(None, 18.1, 4.95, 4.6, 25, f, y, .9 * (1 if i % 2 else -1) if i else 0, "laton", "cobre", seg=16 if i == 0 else 6)
    for p in o: T.girar(p, 4 if i else 5, V(f + 12, y), "x")
    return o
balas = []
for i in range(1, 8): balas += bala(i)
pieza("cargador", [cg, base, elev] + labios + base_l, (cen(-12), -12, 0), "arma", .9)
pieza("bala_1", bala(0), (cen(-16), -15.6, 0), "cargador", 1.1)
pieza("bala_2", balas, (cen(-20), -20, 0), "cargador", .6)

# ---------------------------------------------------------------- vacíos
vacio("boca", (154, 0, 0), "arma"); vacio("expulsion", (77, 5, 10), "arma")
vacio("mira_atras", (11.5, 16.3, 0), "corredera"); vacio("mira_delante", (142, 16.3, 0), "corredera")
vacio("agarre_der", PALMA, "arma"); vacio("agarre_izq", (44, -66, -14), "arma")
vacio("mano_cargador", (26, -106, 0), "cargador"); vacio("mano_cerrojo", (17, 2, 0), "corredera")

# ---------------------------------------------------------------- salida
T.preparar()
def vistas(pref, ms):
    f = lambda n: os.path.join(FOTOS, pref + n + ".jpg")
    AB = {"corredera": ((-36, 0, 0), 0), "martillo": ((0, 0, 0), 52)}
    T.foto(f("lado_izq"), (73, -47, -900), (73, -47, 0), orto=205, muestras=ms, tam=(1300, 900))
    T.foto(f("lado_der"), (73, -47, 900), (73, -47, 0), orto=205, muestras=ms, tam=(1300, 900))
    T.foto(f("tres_cuartos"), (330, 120, 300), (66, -42, 0), fov=26, muestras=ms, tam=(1300, 900))
    T.foto(f("fp"), (-330, 72, -70), (110, -10, 0), fov=34, muestras=ms, tam=(1300, 900))
    T.foto(f("mira"), (-300, 16.9, 0), (140, 16.3, 0), fov=22, muestras=ms, tam=(1000, 700))
    T.foto(f("abierta"), (-40, 190, 250), (66, -8, 0), fov=30, muestras=ms, tam=(1300, 900), mover_piezas=AB)
if MODO == "rapido":
    T.armar_materiales(); vistas("p_", 20)
else:
    T.desplegar(tam=4096, escala_mat={"acero_oscuro": .5}); T.hornear("pistola", tam=4096, muestras=24); T.material_horneado("pistola")
    T.exportar("pistola", origen=PALMA); T.exportar("pistola_lejos", tope=2600, origen=PALMA)
    import bpy; bpy.ops.wm.save_as_mainfile(filepath=os.path.join(T.TEMP, "pistola.blend"))
