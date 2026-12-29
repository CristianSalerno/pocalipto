# LO QUE LLEVA LA GENTE DE VILLA CONSIGNA (AL-08): megáfono rosa y azul, café, teléfonos, pancarta, bombo con su mazo y el Tomo 4.
#   Blender -b --python _referencias/blender/aldeas/objetos_consigna.py -- <repo> [clave clave ...]
# Mismo taller que objetos.py. Coordenadas de Godot (Y arriba, el frente es -Z); el origen es la palma de la mano derecha.
# El bombo va en coordenadas del cuerpo gordo (se cuelga en "espalda", aunque vaya adelante).
import json
import math
import os
import struct
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "energia"))
import bpy  # noqa: E402
import taller_energia as T  # noqa: E402
from taller_energia import bola, caja, disco, mover, pieza, rev, tubo  # noqa: E402

T.SALIDA = os.path.join(T.REPO, "assets", "aldeas", "objetos")
for nombre, rugoso in (("liso", 0.42), ("mate", 0.95)):
    T.MAT[nombre] = (1.0, None, None, None)
    T.PLANOS[nombre] = ((1, 1, 1), rugoso)
ROSA, AZUL, CREMA, NEGRO, ORO, AMARILLO, VIOLETA, ROJO = "e86aa4", "2f5fc4", "f3eddd", "1c1c1e", "d9a83a", "f2c62f", "8a4fc0", "c8322b"
ARCO = ("d8322b", "ef8a34", "f6cf4a", "3fa35a", "2f6fd0", "8a4fc0")


def letras(pz, texto, c, alto, tinte, atras=True, fuente="RussoOne-Regular.ttf"):
    """Texto plano de verdad (triángulos), centrado en c. atras: mira a +Z; si no, a -Z."""
    cu = bpy.data.curves.new("t", "FONT")
    cu.body, cu.size, cu.align_x, cu.align_y, cu.resolution_u = texto, alto * 1.35, "CENTER", "CENTER", 2
    cu.font = bpy.data.fonts.load(os.path.join(T.REPO, "assets", "fuentes", fuente), check_existing=True)
    ob = bpy.data.objects.new("t", cu)
    bpy.context.collection.objects.link(ob)
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    s = 1 if atras else -1
    base = [pz.vert((c[0] + s * v.co.x, c[1] + v.co.y, c[2])) for v in me.vertices]
    for p in me.polygons:
        i = [base[k] for k in p.vertices]
        if p.normal.z < 0:
            i.reverse()
        pz.cara(i, "mate", [(0, 0)] * len(i), T.lin(tinte))
    bpy.data.objects.remove(ob)


def corazon(pz, c, r, tinte, atras=True):
    n, s = 26, (1 if atras else -1)
    p = []
    for k in range(n):
        a = 2 * math.pi * k / n
        x, y = math.sin(a) ** 3, (13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a)) / 16
        p.append(pz.vert((c[0] - s * r * x, c[1] + r * y, c[2])))
    m = pz.vert((c[0], c[1] + r * 0.1, c[2]))
    for k in range(n):
        pz.cara([m, p[k], p[(k + 1) % n]], "liso", [(0, 0)] * 3, T.lin(tinte))


def vc_megafono():
    pz = pieza("vc_megafono")
    with mover(0, 0.075, 0):
        rev(pz, (0, 0, 0), "z", [(0.0, 0.135), (0.024, 0.135), (0.030, 0.128), (0.030, 0.085), (0.026, 0.080)], "liso", AZUL, 18)
        rev(pz, (0, 0, 0), "z", [(0.026, 0.080), (0.030, 0.0), (0.040, -0.09), (0.060, -0.17), (0.092, -0.245)], "liso", ROSA, 24)
        rev(pz, (0, 0, 0), "z", [(0.092, -0.240), (0.104, -0.243), (0.108, -0.252), (0.102, -0.262), (0.090, -0.258)], "liso", AZUL, 24)
        rev(pz, (0, 0, 0), "z", [(0.0, -0.16), (0.05, -0.17), (0.090, -0.258)], "liso", "b03a76", 24)
        disco(pz, (0, 0, -0.165), "z", 0.022, 0.03, "liso", NEGRO, 14)
    tubo(pz, [(0, 0.05, 0.0), (0, 0.0, 0.004), (0, -0.055, 0.012)], [0.017, 0.016, 0.018], "liso", AZUL, 10, True, (1, 1.25))
    caja(pz, (0, 0.026, -0.022), (0.012, 0.022, 0.010), "liso", AMARILLO, 0.003)


def vc_cafe():
    """Vaso grande con faja, tapa y un corazón."""
    pz = pieza("vc_cafe")
    rev(pz, (0, 0, 0), "y", [(0, -0.075), (0.029, -0.075), (0.031, -0.072), (0.041, 0.075), (0, 0.075)], "liso", CREMA, 22)
    rev(pz, (0, 0, 0), "y", [(0.0325, -0.042), (0.0352, -0.042), (0.0405, 0.036), (0.038, 0.036)], "mate", ROSA, 22)
    rev(pz, (0, 0, 0), "y", [(0.040, 0.070), (0.045, 0.070), (0.045, 0.080), (0.041, 0.084), (0.039, 0.096), (0.033, 0.098), (0.032, 0.092), (0, 0.092)], "liso", "e9e4da", 22)
    corazon(pz, (0, 0.0, -0.0405), 0.017, ROJO, False)


def _telefono(clave, funda, dibujo):
    pz = pieza(clave)
    caja(pz, (0, 0.035, 0), (0.078, 0.160, 0.011), "liso", funda, 0.004)
    caja(pz, (0, 0.035, 0.0062), (0.070, 0.150, 0.002), "liso", "20242c", 0.001)
    caja(pz, (0, 0.035, 0.0070), (0.064, 0.140, 0.0014), "lampara", "9fd8ea", 0.0004)
    caja(pz, (0.021, 0.092, -0.0065), (0.028, 0.030, 0.005), "liso", NEGRO, 0.002)
    for y in (0.099, 0.085):
        disco(pz, (0.021, y, -0.0095), "z", 0.0055, 0.003, "liso", "5a6070", 12)
    corazon(pz, (0, 0.025, -0.0060), 0.017, dibujo, False)


def vc_telefono_amarillo():
    _telefono("vc_telefono_amarillo", AMARILLO, ROJO)


def vc_telefono_violeta():
    _telefono("vc_telefono_violeta", VIOLETA, "6fe0c8")


def vc_pancarta():
    """Palo a la derecha del cuerpo, cartel por encima de la cabeza, escrito de los dos lados."""
    pz = pieza("vc_pancarta")
    tubo(pz, [(0, -0.42, 0), (0, 1.12, 0)], 0.015, "madera", "d9b98a", 8)
    y0, w, h = 0.93, 0.92, 0.60
    caja(pz, (0, y0, -0.022), (w, h, 0.014), "liso", CREMA, 0.004)
    for k, co in enumerate(ARCO):
        caja(pz, (0, y0 - h / 2 + 0.105 - 0.0155 * k, -0.022), (w - 0.03, 0.0156, 0.019), "liso", co, 0.0005)
    for atras, z in ((False, -0.0305), (True, -0.0135)):
        letras(pz, "FEWER BULLETS", (0, y0 + 0.165, z), 0.074, "1f2a5c", atras)
        letras(pz, "MORE GLITTER", (0, y0 + 0.005, z), 0.084, "d6397f", atras)
        for x, y in ((-0.40, 0.25), (0.41, 0.09), (0.36, 0.26), (-0.42, -0.08)):
            disco(pz, (x, y0 + y, z), "z", 0.013, 0.003, "liso", AMARILLO, 8)


def vc_bombo():
    """Bombo de marcha, de costado: un parche a cada lado, aros dorados y correas a los hombros."""
    pz = pieza("vc_bombo")
    c, r, m = (0.0, 0.99, -0.645), 0.265, 0.19
    with mover(*c, rz=5):
        rev(pz, (0, 0, 0), "x", [(r, -m), (r, m)], "liso", ROSA, 40)
        for s in (-1, 1):
            rev(pz, (0, 0, 0), "x", [(0, s * (m + 0.004)), (r * 0.6, s * (m + 0.004)), (r - 0.012, s * (m + 0.001)), (r, s * (m - 0.004))], "mate", CREMA, 40)
            rev(pz, (0, 0, 0), "x", [(r - 0.004, s * (m + 0.016)), (r + 0.016, s * (m + 0.016)), (r + 0.018, s * (m + 0.010)), (r + 0.018, s * (m - 0.022)), (r + 0.012, s * (m - 0.026)), (r - 0.004, s * (m - 0.024))], "liso", ORO, 40)
        for k in range(8):
            a = 2 * math.pi * (k + 0.5) / 8
            y, z = math.sin(a) * (r + 0.012), math.cos(a) * (r + 0.012)
            tubo(pz, [(-m, y, z), (m, y, z)], 0.0055, "liso", ORO, 6)
            for s in (-1, 1):
                bola(pz, (s * (m - 0.035), y, z), 0.013, "liso", ORO, 8, 5)
    for s in (-1, 1):   # correas: del aro al hombro y a la espalda
        x = s * 0.155
        p = [(x, 1.20, -0.52), (x, 1.32, -0.34), (x * 1.02, 1.43, -0.215), (x * 1.04, 1.512, -0.09), (x * 1.04, 1.527, 0.02), (x * 1.02, 1.46, 0.135), (x * 0.9, 1.30, 0.20)]
        tubo(pz, p, 0.026, "mate", AZUL, 8, True, (1, 0.30))


def vc_mazo():
    pz = pieza("vc_mazo")
    tubo(pz, [(0, 0, 0.09), (0, 0, -0.27)], 0.010, "madera", "d9b98a", 8)
    rev(pz, (0, 0, -0.29), "z", [(0, -0.045), (0.028, -0.042), (0.046, -0.022), (0.048, 0.012), (0.034, 0.036), (0, 0.040)], "mate", CREMA, 16)


def vc_tomo():
    """El Tomo 4: tapa roja, hojas crema. Se sostiene por el lomo de abajo, con la tapa al frente (-Z)."""
    pz = pieza("vc_tomo")
    w, h, g = 0.175, 0.245, 0.055
    caja(pz, (0, 0.045, 0), (w - 0.012, h - 0.014, g - 0.012), "mate", "efe5c8", 0.002)
    for z in (-g / 2, g / 2):
        caja(pz, (0, 0.045, z), (w, h, 0.007), "liso", ROJO, 0.002)
    caja(pz, (w / 2 - 0.002, 0.045, 0), (0.008, h, g + 0.004), "liso", "a5241f", 0.003)
    z = -g / 2 - 0.0042
    letras(pz, "VOLUME", (0, 0.125, z), 0.022, CREMA, False)
    letras(pz, "4", (0, 0.055, z), 0.085, AMARILLO, False)
    letras(pz, "OF 11", (0, -0.030, z), 0.022, CREMA, False)


TODO = {n: globals()[n] for n in "vc_megafono vc_cafe vc_telefono_amarillo vc_telefono_violeta vc_pancarta vc_bombo vc_mazo vc_tomo".split()}


def rutas(clave):
    """Las texturas son las de energía: se apuntan allí para no repetirlas."""
    r = os.path.join(T.SALIDA, clave + ".glb")
    d = open(r, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    for im in j.get("images", []):
        im["uri"] = im["uri"].replace("texturas/", "../../energia/texturas/")
    b = json.dumps(j, separators=(",", ":")).encode()
    b += b" " * (-len(b) % 4)
    resto = d[20 + n:]
    open(r, "wb").write(struct.pack("<4sII", b"glTF", 2, 20 + len(b) + len(resto)) + struct.pack("<I4s", len(b), b"JSON") + b + resto)


for clave in (sys.argv[sys.argv.index("--") + 2:] if "--" in sys.argv else []) or list(TODO):
    T.reiniciar(11)
    TODO[clave]()
    T.armar(clave, alcance=0.05, mugre=0.06, fuerza=0.5, rayos=14, suelo=False)
    rutas(clave)
    print("#", clave, flush=True)
