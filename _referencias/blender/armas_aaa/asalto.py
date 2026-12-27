"""Fusil de asalto inspirado en el AK-74 (943 mm, cañón de 415, freno de boca de 81, cargador de baquelita de 30).
Medidas en mm con el cero en la palma derecha; eje del cañón en y=80. Uso: Blender -b -t 4 --python asalto.py -- [rapido|final] [fotos]"""
import math, os, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller_pbr as T
from taller_pbr import V, caja, cilindro, extruir, revolucion, barrido, bezier, tubo, restar, sumar, cruzar, biselar, pieza, vacio, remache
A = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["rapido"]
MODO = A[0]; FOTOS = A[1] if len(A) > 1 else T.TEMP; SOLO = A[2].split(",") if len(A) > 2 else None
T.nuevo()
subprocess.run(["python3", os.path.join(T.AQUI, "grabados_asalto.py"), T.TEMP], check=True)
for l in ("der", "izq", "sup", "tras"): T.lienzo(l, "%s/asalto_%s.npy" % (T.TEMP, l))
AC, AP, CL, OS, MD, BQ, BG = "acero_pavonado", "acero_pintado", "acero_mecanizado", "acero_oscuro", "madera_laminada", "baquelita", "baquelita_oscura"
T.RECETAS[AP]["desgaste"] = .7; T.RECETAS[AC]["desgaste"] = .75
# donde se toca de verdad: selector, tapa, brocal del cargador, boca, guion, culata, pistolete y guardamanos
for z in ((40, 60, 17, 60, 9, 3, .8), (92, 58, 16, 12, 9, 4, .9), (20, 105, 0, 75, 5, 12, .55), (114, 41, 16, 34, 5, 6, .8), (114, 41, -16, 34, 5, 6, .8), (636, 80, 0, 9, 16, 16, 1), (519, 115, 0, 14, 9, 12, .9),
          (430, 70, 0, 20, 10, 14, .6), (110, 92, 20, 22, 9, 16, .8), (-300, 20, 0, 12, 60, 24, .9), (-90, 80, 0, 40, 8, 14, .7), (290, 48, 0, 70, 12, 24, .8), (290, 66, 24, 60, 16, 5, .5), (290, 66, -24, 60, 16, 5, .5),
          (300, 123, 0, 60, 4, 14, .6), (-10, -10, 0, 9, 40, 18, .7), (166, 122, 0, 8, 6, 9, .9), (115, -90, 0, 9, 50, 20, .4), (-20, 40, 0, 40, 4, 17, .6)): T.roce(*z)
T.variante("baquelita", "baquelita", color=(.128, .028, .0125), rug=.31, desgaste=.6, veta=.7)
T.variante("baquelita_oscura", "baquelita", color=(.085, .021, .011), rug=.35, desgaste=.6, veta=.6)
T.variante("acero_tapa", AP, desgaste=.6); TP = "acero_tapa"
BY = 80; GY = 105                                       # eje del cañón y del tubo de gas
def medio(o_perfil, x, *r, **k): return extruir(o_perfil, -x, x, *r, **k)

# ---------------------------------------------------------------- cajón de chapa estampada (hueco)
caj = medio([(-62, 46, 5), (-62, 84), (206, 84), (206, 47, 3), (190, 40, 6), (-54, 40, 5)], 15.6, AP, .9, bseg=2)
restar(caj, caja((-52, 150), (43, 90), (-13.6, 13.6), OS, 0), caja((83, 147), (30, 60), (-13.4, 13.4), OS, 0), caja((22, 66), (30, 60), (-5, 5), OS, 0))
for s in (-1, 1):                                       # hundido estampado encima del cargador
    restar(caj, extruir([(98, 52, 4), (132, 52, 4), (132, 61, 4), (98, 61, 4)], s * 14.75, s * 18, AP, 0, seg=3))
biselar(caj, .3)
nervio = [extruir([(150, 41, 1), (206, 48, 3), (206, 83.5, 1), (150, 83.5, 1)], s * 12.5, s * 16.3, AP, .4) for s in (-1, 1)]
rieles = [caja((-50, 152), (80.5, 83.6), (s * 11.4 - 2.4, s * 11.4 + 2.4), CL, .3) for s in (-1, 1)]
restar(rieles[1], caja((86, 160), (70, 90), (5, 20), CL, 0))      # del lado de la ventana el riel se corta: por ahí se ve la bala
rem = []
for s in (-1, 1):
    for f, y, r in ((160, 50, 2.6), (160, 76, 2.6), (196, 76, 2.6), (184, 66, 2.2)): rem.append(remache(f, y, s * 16.2, r, AP, 1.0, 9))
    for f, y, r in ((-52, 52, 2.6), (-40, 76, 2.6), (-30, 48, 2.6), (76, 72, 2.4)): rem.append(remache(f, y, s * 15.5, r, AP, 1.0, 9))
    rem += [T.cilindro(f, y, (s * 15.2, s * 16.3), 2.1, CL, "x", .4, 12) for f, y in ((40, 55), (54, 55))]
# muñón delantero con la recámara (se ve al abrir)
mun = medio([(151, 43), (205, 50), (205, 100, 2), (168, 101, 2), (163, 93, 2), (151, 90, 2)], 13.5, OS, .4)
restar(mun, revolucion([(0, 150), (10.4, 150), (10.4, 156), (5.2, 160), (5.0, 185), (0, 185)], BY, 0, CL, 20), extruir([(148, 60), (160, 76), (160, 84), (148, 84)], -6, 6, CL, 0))
restar(mun, caja((149, 178), (92, 104), (-9.5, 9.5), OS, 0))
tras = medio([(-62, 45, 3), (-62, 96, 5), (-54, 97, 3), (-50, 86), (-46, 45)], 13.6, AP, .6)

# ---------------------------------------------------------------- tapa con nervios, ventana y botón del muelle
def arco(r, e=0): return [(-r, 82.6), (-r, 92.5, 4), (-r * .74, 105.5 + e, 9), (r * .74, 105.5 + e, 9), (r, 92.5, 4), (r, 82.6)]
tapa = extruir(arco(16.2, 3.0), -57, 163, TP, 1.1, seg=7, eje="f", bseg=2)
restar(tapa, extruir([(-14.8, 78)] + [p[:2] + ((p[2] - 1,) if len(p) > 2 else ()) for p in [(-14.8, 92.5, 4), (-11.2, 107.2, 8), (11.2, 107.2, 8), (14.8, 92.5, 4)]] + [(14.8, 78)], -55, 170, OS, 0, seg=4, eje="f"))
restar(tapa, extruir([(80, 78), (80, 97.5, 4), (150, 97.5, 4), (155, 88), (155, 78)], 5, 20, OS, 0, seg=4), extruir([(4, 78), (4, 91.6, 3), (84, 91.6), (84, 78)], 5, 20, OS, 0, seg=3))
biselar(tapa, .25)
ner = []
for f, d in ((-42, 3.0), (-22, 3.0), (-2, 3.0), (18, 3.0), (38, 3.0), (58, 3.0)):      # nervios estampados, de lado a lado
    n_ = barrido([V(f, 92.6, -16.1), V(f, 98.5, -15.3)] + bezier(V(f, 101.5, -14.3), V(f, 107.6, -11.6), V(f, 108.4, -6), n=4) + bezier(V(f, 108.4, 6), V(f, 107.6, 11.6), V(f, 101.5, 14.3), n=4) + [V(f, 98.5, 15.3), V(f, 92.8, 16.1)],
                 1.0, TP, 8, ovalado=(d, 1.0), ref=V(1, 0, 0), n=2.0); ner.append(n_)
boton = [caja((-66, -56), (92, 100.5), (-4.6, 4.6), AC, .8, 2), caja((-60, -52), (87, 92), (-8, 8), AC, .5)]
guia = [cilindro((-54, 128), 93, 0, 2.2, CL, "f", .4, 10), T.resorte(-54, 14, 93, 0, 5.0, .75, 13, CL, 4, 7)]

# ---------------------------------------------------------------- alza de tablilla
al = medio([(160, 99, 1), (160, 113, 2), (176, 116.5, 2), (196, 114.5, 4), (222, 116, 3), (230, 112, 3), (230, 95), (205, 92), (165, 92)], 13.0, AC, .8, bseg=2)
restar(al, caja((158, 232), (111.5, 130), (-7.4, 7.4), AC, 0)); restar(al, cilindro((224, 240), GY, 0, 10.4, OS, "f", 0, 24)); biselar(al, .3)
tab = [medio([(166, 119.4, .8), (228, 113.2, 1), (228, 116, 1), (166, 122.6, .8)], 6.4, AC, .35),
       extruir([(-7.0, 119), (-7.0, 126.6, 1.0), (-1.1, 126.6, .2), (-1.1, 123.6, .8), (1.1, 123.6, .8), (1.1, 126.6, .2), (7.0, 126.6, 1.0), (7.0, 119)], 164.0, 168.6, AC, .3, eje="f"),
       caja((186, 194), (116.0, 121.2), (-9.6, 9.6), AC, .7, 2), cilindro(225, 114.4, (-13.6, 13.6), 2.0, CL, "x", .3, 12)]

# ---------------------------------------------------------------- cañón, gases, guion y freno de boca
can = revolucion([(0, 205), (13.5, 205), (13.5, 212), (10.2, 215), (9.6, 380), (7.9, 392), (7.4, 540), (7.0, 562), (0, 562)], BY, 0, AC, 24)
gas = [medio([(396, 69, 2), (396, 93, 2), (403, 115, 3), (424, 115, 4), (430, 105, 3), (430, 88, 3), (440, 86, 2), (440, 70, 2)], 9.6, AC, 1.6, bseg=2),
       cilindro((390, 446), BY, 0, 10.6, AC, "f", .8, 24), cilindro((422, 433), GY, 0, 7.4, AC, "f", .8, 18),
       medio([(404, 72), (404, 60, 1), (432, 60, 1), (432, 72)], 4.6, AC, .6), cilindro(410, 74.5, (-10.4, 10.4), 1.6, CL, "x", .3, 10), cilindro(434, 74.5, (-10.4, 10.4), 1.6, CL, "x", .3, 10)]
tub = [cilindro((226, 400), GY, 0, 8.6, AC, "f", .6, 24), cilindro((380, 392), GY, 0, 10.2, AC, "f", .7, 24), cilindro((229, 237), GY, 0, 11.4, AC, "f", .6, 24)]
gui = [medio([(502, 68, 2), (502, 91, 3), (509, 108, 4), (509.5, 117, 1), (529, 117, 1), (532, 104, 5), (540, 92, 3), (540, 68, 2)], 8.6, AC, 1.2, bseg=2),
       cilindro((497, 545), BY, 0, 11.2, AC, "f", .8, 24), cilindro(519, 111.5, (-10.6, 10.6), 4.4, AC, "x", .5, 18)]
import bpy
gui.append(revolucion([(0, 112), (2.6, 112), (2.6, 117.5), (1.05, 118.5), (1.0, 125.8), (0, 126)], 0, 0, AC, 10, "y", f=519))
gui += [barrido([V(519, 121.5 + 10.2 * math.sin(w), s * 10.2 * math.cos(w)) for w in [math.radians(-50 + i * 13) for i in range(10)]], 1.0, AC, 8, ovalado=(8.4, 1.3), ref=V(1, 0, 0), n=4) for s in (-1, 1)]
fr = revolucion([(6.9, 555), (12.0, 555), (12.8, 556.2), (12.8, 582), (11.6, 584), (11.6, 590), (12.8, 592), (12.8, 634), (11.6, 636.4), (5.2, 636.4), (4.6, 635.6), (4.6, 627), (9.6, 626), (9.6, 602), (4.6, 601), (4.6, 570), (0, 570)], BY, 0, AC, 24)
restar(fr, extruir([(603, 72.4, 3), (624, 72.4, 3), (624, 87.6, 3), (603, 87.6, 3)], -20, 20, OS, 0, seg=3), caja((629.5, 632.8), (72, 88), (-20, -7), OS, 0), caja((629.5, 632.8), (72, 88), (7, 20), OS, 0))
restar(fr, *[cilindro(f, (84, 100), x, 1.5, OS, "y", 0, 8) for f, x in ((594.5, 3), (598.5, 3), (596.5, -4))])
biselar(fr, .25)
baq = [cilindro((226, 588), 62.5, 0, 2.6, CL, "f", .5, 10), revolucion([(2.6, 566), (4.2, 568), (4.2, 582), (3.2, 586), (0, 586)], 62.5, 0, CL, 12),
       medio([(507, 70), (507, 58.6, 2), (516, 58.6, 2), (516, 70)], 4.4, AC, .6)]

# ---------------------------------------------------------------- madera: guardamanos y culata
gm_i = T.cuerpo([(208, 70, 18.6, 17.5, 3.4), (212, 69.5, 20.2, 19.5, 3.4), (224, 68.5, 21.6, 21.5, 3.2), (250, 67, 24.0, 23.8, 2.9), (285, 66.5, 25.0, 24.6, 2.8), (320, 67.5, 23.8, 22.9, 2.9), (350, 69, 21.4, 20.4, 3.1), (368, 69.8, 19.6, 18.8, 3.3), (372, 70, 18.4, 17.6, 3.4)], MD, 36)
restar(gm_i, caja((200, 380), (92.0, 120), (-40, 40), OS, 0), caja((200, 380), (BY, 120), (-13.4, 13.4), OS, 0))
biselar(gm_i, .7, 2)
teja = caja((226, 372), (86, 97.5), (-12.6, 12.6), OS, .4)      # chapa que cuida la madera del calor: tapa la luz entre los dos guardamanos
gm_s = T.cuerpo([(238, 107, 15.6, 13, 2.7), (241, 107.5, 17.2, 14.6, 2.7), (262, 108, 18.4, 15.4, 2.6), (300, 108, 18.8, 15.7, 2.6), (350, 107.4, 17.6, 14.8, 2.6), (376, 107, 16.2, 13.6, 2.7), (379, 107, 15, 12.6, 2.7)], MD, 36)
restar(gm_s, caja((230, 385), (60, 95.0), (-40, 40), OS, 0), caja((230, 385), (60, GY), (-8.4, 8.4), OS, 0))
biselar(gm_s, .7, 2)
ret = [T.cuerpo([(369, 70, 20.4, 19.4, 3.4), (370, 70, 21.2, 20.2, 3.4), (380, 70.4, 20.4, 19.2, 3.4), (384, 71.6, 15.5, 14.5, 3.0), (386, 72, 12.5, 12.5, 2.4)], AC, 32), cilindro(377, 74, (-23.2, 21.0), 3.0, AC, "x", .6, 14),
       extruir([(371, 71.5, 1), (383, 71.5, 1), (384, 76.5, 1), (371, 76.5, 1)], -23.6, -20.8, AC, .5), T.cuerpo([(204, 70, 18.4, 18.6, 3.6), (205, 70, 19.6, 19.8, 3.6), (209.5, 70, 19.6, 19.8, 3.6), (210.5, 70, 18.6, 18.8, 3.6)], AC, 32)]
restar(ret[3], caja((190, 226), (89, 120), (-40, 40), AC, 0))
cu = T.cuerpo([(-58, 63, 13.6, 17.5, 3.8), (-62.6, 62.5, 15.8, 20.5, 3.6), (-68, 62, 16.8, 21.6, 3.3), (-90, 58.5, 17.4, 21.4, 2.8), (-120, 53, 17.8, 23.6, 2.7), (-165, 44.5, 18.8, 30, 2.8), (-215, 34.5, 19.8, 38.5, 2.9), (-262, 25.2, 20.4, 46.5, 3.1), (-296, 18.8, 20.6, 52, 3.3), (-299.5, 18.2, 20.2, 52, 3.3)], MD, 36)
for s in (-1, 1):                                       # rebaje largo de los costados, la seña del 74
    p0, p1 = V(-112, 50, s * 19.6), V(-262, 24, s * 22.0); cam = [p0.lerp(p1, i / 9) for i in range(10)]
    restar(cu, barrido(cam, [2.0, 7.0, 8.4, 9.0, 9.3, 9.6, 9.8, 9.6, 8.0, 2.0], MD, 16, ovalado=(.62, 1.0)))
biselar(cu, .5, 1, 40)
cant = [T.cuerpo([(-299, 18.2, 21.0, 52.8, 3.4), (-300, 18.2, 21.6, 53.4, 3.4), (-305, 17.6, 21.6, 53.4, 3.4), (-306.4, 17.4, 20.6, 52.4, 3.4)], AC, 36)]
for y in (58, -24): cant.append(T.girar(T.tornillo(-306.3, y, .01, 4, CL, .7, .5), -90, V(-306.3, y, 0), "y"))
cant.append(revolucion([(9.5, -306.2), (9.5, -307.2), (8.6, -307.6), (0, -307.6)], 20, 0, AC, 22))
rabo = [medio([(-48, 82.4, 1), (-62, 84.6, 1), (-92, 81.6, 2), (-104, 77.8, 2), (-104, 73), (-48, 73)], 6.0, AC, .6)]
for f, y in ((-76, 83.0), (-95, 80.4)): rabo.append(T.girar(T.tornillo(0, 0, .01, 3.4, CL, .5, .4), 90, V(0, 0, 0), "f")); T.mover(rabo[-1], f, y, 0)
arg = [T.barrido([V(-232, 23, -20.0), V(-232, 23, -23.6)] + bezier(V(-226, 23, -25), V(-206, 28, -25.4), V(-200, 30, -25), n=4) + [V(-196, 30.6, -23.6), V(-196, 30.6, -20.0)], 1.7, AC, 8, ref=V(0, 1, .01)),
       caja((-238, -192), (24, 30.6), (-21.0, -18.6), AC, .7)]
T.girar(arg[1], 9.5, V(-215, 27, -20), "x")
arg.append(barrido([V(436, 70, -9)] + bezier(V(436, 68, -14), V(437, 60, -21), V(437, 50, -20), n=4) + bezier(V(437, 44, -18), V(437, 43, -10), V(436, 50, -8), n=4) + [V(436, 60, -8)], 1.6, AC, 8, ref=V(1, 0, 0)))

# ---------------------------------------------------------------- pistolete, guardamonte y retén
def gx(y): return 6 + (y - 38) * .36
pis = T.cuerpo([(41, gx(41), 14.2, 20, 3.2), (36, gx(36) + 1, 15.2, 20.5, 3.0), (28, gx(28) + .5, 14.8, 19.5, 2.8), (14, gx(14) + .5, 14.4, 18.2, 2.7), (-6, gx(-6), 14.8, 17.8, 2.7), (-28, gx(-28), 15.4, 18.4, 2.7), (-50, gx(-50), 15.6, 19.2, 2.8), (-60, gx(-60) - .3, 15.2, 19.2, 2.9), (-62.8, gx(-62) - .5, 14.0, 17.8, 2.9)], BG, 32, "y")
gmt = [barrido([V(18, 39), V(24, 38), V(25.5, 30)] + bezier(V(26, 20), V(27, 8.5), V(38, 7.6), n=5) + [V(52, 7.8), V(64, 9.5)] + bezier(V(72, 11), V(80.5, 13), V(80.6, 26), n=5) + [V(80.6, 39)], 1.0, AP, 12, ovalado=(6.6, 1.25), n=3.4),
       caja((16, 82), (37.6, 40.4), (-9.0, 9.0), AP, .5)]
gmt += [remache(f, 0, 0, 2.2, AP, 1.0, 10) for f in ()]
rtc = [medio([(76.6, 44), (81.4, 44), (81.4, 30, 1), (78.4, 14, 2), (74.8, 13.2, 1), (75.4, 30, 1)], 5.2, AC, .6), cilindro(78, 38, (-10, 10), 2.0, CL, "x", .3, 10)]
if "cuenta" in A:
    dg = bpy.context.evaluated_depsgraph_get()
    for k_, v_ in list(globals().items()):
        l_ = v_ if isinstance(v_, list) else [v_]
        if l_ and all(isinstance(x_, bpy.types.Object) for x_ in l_): print("  cuenta", k_, sum(len(p.vertices) - 2 for x_ in l_ for p in x_.data.polygons))
pieza("arma", [caj, mun, tras, tapa, al, can, fr, gm_i, gm_s, teja, cu, pis] + nervio + rieles + rem + ner + boton + guia + tab + gas + tub + gui + baq + ret + cant + rabo + arg + gmt + rtc, (0, 0, 0), None, 1.0)

# ---------------------------------------------------------------- portacierre con manija, cerrojo giratorio y extractor
pc = medio([(12, 85.0, 1), (12, 100, 4), (30, 102, 3), (148, 102, 2), (150, 97, 1), (150, 90.6), (118, 90.6), (112, 85.0)], 10.4, CL, .9, bseg=2)
restar(pc, extruir([(20, 96), (72, 96), (72, 106), (20, 106)], 6.4, 14, CL, 0), cilindro((8, 60), 93, 0, 6.2, OS, "f", 0, 16)); biselar(pc, .3)
man = [caja((102, 124), (86.0, 95.6), (9.4, 14.6), CL, .8, 2),
       barrido([V(113, 90.6, 12.5), V(113.2, 90.8, 18), V(113, 91.4, 23), V(111.5, 92.4, 28), V(109.4, 93.6, 32.4), V(108.6, 94, 34.2)], [4.8, 4.2, 4.0, 4.4, 4.9, 3.4], CL, 14, ovalado=(1, 1.12), ref=V(0, 1, 0), n=2.3)]
cj = [revolucion([(0, 96), (7.2, 96), (7.6, 97), (7.6, 136), (9.6, 137), (9.6, 148.4), (8.4, 149.6), (5.4, 149.6), (5.4, 148.2), (0, 148.2)], BY + .6, 0, CL, 22), caja((137.4, 146), (BY - 3.2, BY + 4), (-12.4, 12.4), CL, .8),
      extruir([(126, 84, .5), (149, 82.6, .5), (149, 86.6, .8), (126, 88, .8)], 5.6, 9.4, AC, .4)]
pist = [cilindro((148, 230), GY - 4.2, 0, 4.6, CL, "f", .5, 14)]
pieza("cerrojo", [pc] + man + cj + pist, (113, 91, 0), "arma", 1.1)

# ---------------------------------------------------------------- selector, gatillo, martillo
sel = extruir([(-7, 62, 6), (-3, 70.5, 6), (8, 70, 4), (20, 65.6, 6), (84, 60.2, 1.5), (89, 62.6, 2), (92, 60, 2), (92, 54.4, 2), (84, 54.6, 2), (20, 56.6, 6), (4, 53, 7), (-6, 55, 5)], 16.5, 17.9, AC, .4, seg=3)
sel_n = extruir([(14, 60.2, 1.2), (78, 56.6, 1.2), (78, 58.4, 1.2), (14, 63.0, 1.2)], 17.7, 18.5, AC, .4)
pieza("selector", [sel, sel_n, cilindro(0, 62, (17.0, 19.4), 4.6, AC, "x", .6, 18), caja((86.4, 91.6), (54.8, 61.6), (17.4, 22.6), AC, .7, 2)] , (0, 62, 17), "arma", 1.0)
gt = extruir([(35, 47, 1), (47, 47, 1), (47.4, 38, 4), (45.6, 30, 8), (43.2, 23, 6), (43.8, 17.2, 3), (47.2, 13.0, 1), (45.6, 11.4, 1), (40.6, 14.2, 4), (37.4, 21, 7), (38.4, 30, 8), (38.8, 38, 4)], -3.8, 3.8, AC, 1.0, seg=4, bseg=2)
pieza("gatillo", [gt], (40, 55, 0), "arma")
mt = [medio([(52, 50, 3), (58, 50, 3), (57, 62, 4), (44, 76, 3), (40, 83.4, 2), (31, 78, 2), (36, 70, 3), (48, 60, 4)], 5.4, CL, .7), cilindro(55, 55, (-7.4, 7.4), 4.6, CL, "x", .5, 16)]
pieza("martillo", mt, (54, 55, 0), "arma", .8)

# ---------------------------------------------------------------- cargador curvo de baquelita y balas
R = 420; CF = 114.5 + R
def arcoc(w, dr=0):                                      # punto a lo largo del arco (w en grados), dr = hacia delante (+)
    w = math.radians(w); return CF - (R - dr) * math.cos(w), 40 - (R - dr) * math.sin(w)
def anillo(w, x, prof, n=5.2, seg=36, dr=0):
    f, y = arcoc(w, dr); t = math.radians(w); return T.ovalo(V(f, y), V(math.cos(t), math.sin(t)), V(0, 0, 1), prof, x, n, seg)
FIN = 25.5
cg = T.loft([anillo(w, x, p) for w, x, p in [(-5.2, 12.4, 30.6), (-.6, 12.4, 30.6), (-.35, 13.2, 31.4), (0, 14.0, 32.4)] + [(w, 14.0, 32.4) for w in (3.6, 7.2, 10.8, 14.4, 18, 21.6)] + [(FIN, 14.0, 32.4)]], BQ)
restar(cg, T.loft([anillo(w, 10.6, 28.6) for w in (-6.5, -3.6, 0, 4.4, 8.7)], OS))
def nerv(dr, w0, w1, x, gr, alto): return [barrido([V(*arcoc(w0 + (w1 - w0) * i / 6, dr), s * x) for i in range(7)], [gr * .4] + [gr] * 5 + [gr * .4], BQ, 8, ovalado=(alto, 1), ref=V(0, 0, 1)) for s in (-1, 1)]
nv = nerv(-14, 3.6, 23.2, 13.7, 2.6, .5) + nerv(6, 3.6, 23.2, 13.9, 2.6, .5)
lomo = [barrido([V(*arcoc(1.0 + 24.3 * i / 6, d)) for i in range(7)], 1.0, BQ, 8, ovalado=(6.4, 2.0), n=3) for d in (32.0, -32.0)]
f, y = arcoc(FIN + .5); suela = [T.loft([anillo(w, x, p, 5) for w, x, p in ((FIN - .3, 14.4, 33.4), (FIN - .15, 15.4, 34.6), (FIN + .6, 15.4, 34.6), (FIN + .8, 14.6, 33.8))], AC),
                               T.loft([anillo(w, 7, 9, 3) for w in (FIN + .65, FIN + 1.1)], AC)]
lab = [T.girar(caja((88, 136), (76.4, 77.6), (s * 8.4 - 2.6, s * 8.4 + 2.6), CL, .4), -s * 30, V(110, 77.0, s * 9.5), "f") for s in (-1, 1)]
una = [medio([(143, 62, 1), (147.6, 62, 1), (148.4, 52, 1), (143, 50, 1)], 6.5, CL, .6), medio([(84.6, 52, 1), (80.4, 50, 1), (80.8, 44, 1), (84.6, 42, 1)], 6, CL, .6)]
elev = extruir([(92, 60, 1), (136, 60, 1), (136, 55), (92, 52)], -8.5, 8.5, AC, .4)
balas = []
def bala(i):
    w = (-5.05 if i == 0 else -4.75) + i * 1.18; f, y = arcoc(w); s = 1 if i % 2 == 0 else -1
    o = T.cartucho(None, 39.5, 5.0, 2.82, 57, f - 28.5, y, 4.4 * s if i else 3.6, "vaina_lacada", "cobre", hombro=(30.2, 33.2, 3.35), seg=14 if i == 0 else 6)
    for p in o: T.girar(p, w * .9 + 2, V(f, y), "x")
    return o
for i in range(1, 4): balas += bala(i)
b1 = bala(0)
pieza("cargador", [cg, elev] + nv + lomo + suela + lab + una, (113, 44, 0), "arma", 1.0)
pieza("bala_1", b1, (113, 74, 0), "cargador", 1.0)
pieza("bala_2", balas, (113, 68, 0), "cargador", .7)

# ---------------------------------------------------------------- vacíos
vacio("boca", (638, BY, 0), "arma"); vacio("expulsion", (118, 92, 17), "arma")
vacio("mira_atras", (164, 126, 0), "arma"); vacio("mira_delante", (519, 126, 0), "arma")
vacio("agarre_der", (0, 0, 0), "arma"); vacio("agarre_izq", (265, 46, 0), "arma"); vacio("mano_izq", (265, 46, 0), "arma")      # mano_izq: nombre viejo, lo usa la tercera persona
fz, yz = arcoc(12.5); vacio("mano_cargador", (fz, yz, 0), "cargador"); vacio("mano_cerrojo", (109, 93.6, 32), "cerrojo")

# ---------------------------------------------------------------- salida
T.preparar()
def vistas(pref, ms):
    AB = {"cerrojo": ((-92, 0, 0), 0)}; SC = {"cargador": ((-10, -130, 0), -14)}
    def h(n, *a, **k):
        if not SOLO or n in SOLO: T.foto(os.path.join(FOTOS, pref + n + ".jpg"), *a, muestras=ms, **k)
    h("lado_der", (166, 10, 1500), (166, 10, 0), orto=980, tam=(1800, 640))
    h("lado_izq", (166, 10, -1500), (166, 10, 0), orto=980, tam=(1800, 640))
    h("tres_cuartos", (900, 330, 760), (150, 30, 0), fov=36, tam=(1600, 900))
    h("fp", (-330, 215, -115), (330, 52, 0), fov=44, tam=(1600, 900))
    h("mira", (-190, 127, 0), (519, 126, 0), fov=20, tam=(1000, 700))
    h("cerca", (30, 210, 330), (90, 72, 0), fov=34, tam=(1600, 900))
    h("abierta", (190, 260, 230), (95, 78, 0), fov=34, tam=(1600, 900), mover_piezas=AB)
    h("frente", (760, 170, 300), (480, 88, 0), fov=30, tam=(1600, 900))
    h("culata", (-420, 200, 330), (-120, 40, 0), fov=36, tam=(1600, 900))
    h("cargador", (0, 210, 420), (110, -40, 0), fov=38, tam=(1400, 900), mover_piezas=SC)
if MODO == "rapido":
    T.armar_materiales(); vistas("a_", 14)
else:
    T.desplegar(tam=4096, escala_mat={"acero_oscuro": .45}); T.hornear("asalto", tam=4096, muestras=24); T.material_horneado("asalto")
    T.exportar("asalto"); T.exportar("asalto_lejos", tope=3600)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(T.TEMP, "asalto.blend"))
