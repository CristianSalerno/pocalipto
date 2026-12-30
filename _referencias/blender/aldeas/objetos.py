# LO QUE LLEVA LA GENTE DE LAS ALDEAS (AL-02): megáfono, lanzallamas, manguera, cigarro, pajita, mira telescópica, y el mullet y el pañuelo de Duke.
#   Blender -b --python _referencias/blender/aldeas/objetos.py -- <repo> [clave clave ...]
# Mismo taller que la energía y los animales. Coordenadas de Godot (Y arriba, el frente es -Z).
# Armas: el origen es la palma de la mano derecha, el caño hacia -Z y la marca "mano_izq" donde va la otra.
# Lo de Duke se modela encima del perro en reposo (perro_mestizo): el juego lo cuelga del hueso.
import json
import math
import os
import random
import struct
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "energia"))
import taller_energia as T  # noqa: E402
from mathutils import Vector  # noqa: E402
from taller_energia import bola, caja, curva, disco, marca, mover, pieza, rev, tubo  # noqa: E402

T.SALIDA = os.path.join(T.REPO, "assets", "aldeas", "objetos")
for nombre, rugoso in (("liso", 0.42), ("mate", 0.95)):
    T.MAT[nombre] = (1.0, None, None, None)
    T.PLANOS[nombre] = ((1, 1, 1), rugoso)
ROJO, CREMA, NEGRO, DORADO, PELOS = "b3202a", "ece6d8", "1c1c1e", "c8962f", ("d9a441", "c48a2c", "e6bb5c", "b07a26")


def megafono():
    """La bocina mira a -Z; se agarra del mango de abajo."""
    pz = pieza("megafono")
    with mover(0, 0.075, 0):
        rev(pz, (0, 0, 0), "z", [(0.0, 0.135), (0.024, 0.135), (0.030, 0.128), (0.030, 0.085), (0.026, 0.080)], "liso", ROJO, 18)
        rev(pz, (0, 0, 0), "z", [(0.026, 0.080), (0.030, 0.0), (0.040, -0.09), (0.060, -0.17), (0.092, -0.245)], "liso", CREMA, 24)
        rev(pz, (0, 0, 0), "z", [(0.092, -0.240), (0.104, -0.243), (0.108, -0.252), (0.102, -0.262), (0.090, -0.258)], "liso", ROJO, 24)
        rev(pz, (0, 0, 0), "z", [(0.0, -0.16), (0.05, -0.17), (0.090, -0.258)], "liso", "7c141c", 24)
        disco(pz, (0, 0, -0.165), "z", 0.022, 0.03, "liso", NEGRO, 14)
    tubo(pz, [(0, 0.05, 0.0), (0, 0.0, 0.004), (0, -0.040, 0.010)], [0.017, 0.016, 0.018], "liso", NEGRO, 10, True, (1, 1.25))
    caja(pz, (0, 0.026, -0.022), (0.012, 0.022, 0.010), "liso", ROJO, 0.003)


def lanzallamas():
    """Casero: tubo de extintor, caño de bronce y boquilla de soplete."""
    pz = pieza("lanzallamas")
    y = 0.062
    rev(pz, (0, y, 0), "z", [(0, 0.115), (0.034, 0.115), (0.044, 0.105), (0.044, -0.335), (0.036, -0.347), (0, -0.347)], "liso", ROJO, 18)
    for z in (0.085, -0.315):
        disco(pz, (0, y, z), "z", 0.047, 0.014, "metal", "8d8f94", 18)
    disco(pz, (0, y, 0.125), "z", 0.018, 0.03, "metal", DORADO, 12)
    rev(pz, (0, y, 0), "z", [(0.018, -0.34), (0.018, -0.67)], "metal", DORADO, 12)
    disco(pz, (0, y, -0.40), "z", 0.024, 0.02, "metal", "8d8f94", 12)
    rev(pz, (0, y, 0), "z", [(0.0, -0.65), (0.026, -0.65), (0.030, -0.66), (0.044, -0.745), (0.044, -0.765), (0.034, -0.768), (0, -0.755)], "liso", NEGRO, 16)
    rev(pz, (0, y, 0), "z", [(0.022, -0.75), (0.026, -0.77), (0.0, -0.86)], "metal", DORADO, 12)
    tubo(pz, [(0, y - 0.03, 0.0), (0, 0.0, 0.008), (0, -0.075, 0.03)], [0.015, 0.016, 0.018], "goma", NEGRO, 10, True, (1, 1.2))
    tubo(pz, [(0, y - 0.03, -0.20), (0, -0.06, -0.21)], [0.014, 0.017], "goma", NEGRO, 10)
    tubo(pz, [(0, 0.022, -0.025), (0, -0.012, -0.045), (0, -0.026, -0.015)], 0.0045, "metal", "8d8f94", 6)
    tubo(pz, [(0.0, y - 0.05, -0.33), (0.0, y - 0.045, -0.5), (0.0, y - 0.03, -0.66)], 0.006, "metal", DORADO, 6)
    marca("mano_izq", (0, 0.03, -0.285))
    marca("boca", (0, y, -0.86))


def manguera():
    """De las garrafas al lanzallamas, por el costado derecho (en coordenadas del cuerpo)."""
    pz = pieza("manguera")
    tubo(pz, curva((0.06, 1.47, 0.36), (0.28, 1.60, 0.24), (0.55, 1.36, -0.15), (0.29, 1.137, -0.39), 18), 0.013, "goma", NEGRO, 8)


def cigarro():
    pz = pieza("cigarro")
    rev(pz, (0, 0, 0), "z", [(0, 0.012), (0.0065, 0.010), (0.0085, -0.02), (0.0088, -0.075)], "mate", "5a3318", 10)
    rev(pz, (0, 0, 0), "z", [(0.0089, -0.022), (0.0094, -0.023), (0.0094, -0.034), (0.0089, -0.035)], "liso", DORADO, 10)
    rev(pz, (0, 0, 0), "z", [(0.0088, -0.075), (0.0086, -0.079)], "mate", "e0571c", 10)
    rev(pz, (0, 0, 0), "z", [(0.0086, -0.079), (0.0072, -0.092), (0, -0.095)], "mate", "8b8883", 10)


def pajita():
    pz = pieza("pajita")
    p = curva((0, 0, 0.012), (0, 0.004, -0.05), (0, 0.004, -0.11), (0, -0.018, -0.165), 8)
    tubo(pz, p, 0.0022, "mate", "cfae5e", 6)
    fin, d = Vector(p[-1]), (Vector(p[-1]) - Vector(p[-2])).normalized()
    for k in range(5):
        for s in (-1, 1):
            c = fin + d * (k * 0.007 - 0.018)
            tubo(pz, [c, c + d * 0.009 + Vector((s * 0.005, 0, 0)), c + d * 0.020 + Vector((s * 0.004, 0, 0))], [0.001, 0.0034, 0.0005], "mate", "d9b765", 5)


def mira():
    """Mira telescópica: el origen es donde se atornilla."""
    pz = pieza("mira")
    y = 0.040
    rev(pz, (0, y, 0), "z", [(0.0, 0.150), (0.017, 0.152), (0.021, 0.156), (0.022, 0.095), (0.0135, 0.075), (0.0135, -0.075), (0.025, -0.105), (0.026, -0.175), (0.022, -0.176), (0.0, -0.168)], "liso", NEGRO, 16)
    disco(pz, (0, y, -0.1735), "z", 0.021, 0.003, "liso", "35506a", 14)
    disco(pz, (0, y + 0.018, 0), "y", 0.010, 0.016, "liso", "2a2a2d", 10)
    disco(pz, (0.018, y, 0), "x", 0.010, 0.016, "liso", "2a2a2d", 10)
    for z in (0.05, -0.05):
        disco(pz, (0, y, z), "z", 0.018, 0.016, "metal", "4a4b50", 14)
        caja(pz, (0, 0.012, z), (0.016, 0.026, 0.016), "metal", "4a4b50", 0.002)


# ------------------------------------------------------------------ Duke
LOMO = [(-.38, .623), (-.36, .648), (-.34, .663), (-.32, .669), (-.30, .669), (-.28, .663), (-.26, .650), (-.24, .629), (-.22, .603), (-.20, .587), (-.18, .572), (-.16, .555), (-.14, .532), (-.12, .513), (-.10, .504), (-.08, .496), (-.04, .488), (0.05, .485)]


def lomo(z):
    for (a, ya), (b, yb) in zip(LOMO, LOMO[1:]):
        if a <= z <= b:
            return ya + (yb - ya) * (z - a) / (b - a)
    return LOMO[0][1] if z < LOMO[0][0] else LOMO[-1][1]


def duke_mullet():
    """Mechones gruesos: corto y parado arriba, largo por la nuca."""
    pz = pieza("duke_mullet")
    rng = random.Random(4)

    def sobre(fi, z, alza):
        return (math.sin(fi) * (0.058 + alza), lomo(z) - 0.066 + math.cos(fi) * (0.066 + alza), z)

    for k in range(34):  # la melena
        fi = math.radians(-74 + 148 * (k + 0.5) / 34 + rng.uniform(-3, 3))
        z0 = -0.335 + 0.055 * (abs(fi) / 1.3) + rng.uniform(-0.012, 0.012)
        z1 = -0.085 + 0.05 * math.cos(fi) + rng.uniform(-0.03, 0.02)
        pts, rs = [], []
        for i in range(8):
            t = i / 7
            alza = 0.004 + 0.016 * math.sin(math.pi * min(1, t * 1.1)) + 0.020 * max(0, t - 0.75) * 4 * rng.uniform(0.5, 1.2)
            pts.append(sobre(fi * (0.8 + 0.35 * t), z0 + (z1 - z0) * t, alza))
            rs.append(0.0125 * (0.55 + 0.45 * math.sin(math.pi * min(1, t + 0.25))) * (1 - 0.86 * max(0, t - 0.6) / 0.4))
        tubo(pz, pts, rs, "mate", PELOS[k % 4], 6, True, (1, 0.7))
    for k in range(13):  # el copete
        x = (k % 5 - 2) * 0.013 + rng.uniform(-0.003, 0.003)
        z = -0.345 + (k // 5) * 0.022
        y = lomo(z) - 7 * x * x - 0.006
        al = rng.uniform(0.030, 0.044)
        tubo(pz, [(x, y, z), (x * 1.2, y + al * 0.7, z - 0.006), (x * 1.5, y + al, z + 0.020), (x * 1.7, y + al * 0.8, z + 0.045)], [0.010, 0.011, 0.008, 0.002], "mate", PELOS[(k * 3) % 4], 6, True, (1, 0.8))


def duke_panuelo():
    pz = pieza("duke_panuelo")
    c, d, ancho, largo = Vector((0, .480, -.212)), Vector((0, -.0625, -.061)).normalized(), 0.084, 0.098

    def aro(a, extra=0.0):
        return c + d * (math.cos(a) * (largo + extra)) + Vector((math.sin(a) * (ancho + extra), 0, 0))
    tubo(pz, [aro(2 * math.pi * k / 24) for k in range(25)], 0.0115, "mate", ROJO, 7, False)
    nu, nv, punta = 12, 8, Vector((0, .295, -.232))
    ini, capas = len(pz.f), []
    for g in (0.0, 0.005):
        filas = []
        for j in range(nv + 1):
            v = j / nv
            fila = []
            for i in range(nu + 1):
                u = 2 * i / nu - 1
                p = aro(math.radians(78) * u, 0.010 + g).lerp(punta + Vector((0.004 * u, 0, -g)), v)
                p.z -= 0.050 * math.sin(math.pi * v ** 0.7) * (1 - 0.35 * abs(u)) + 0.014 * (1 - v) * (1 - u * u) - 0.004 * math.sin(u * 9) * (1 - v)
                fila.append(pz.vert(p))
            filas.append(fila)
        capas.append(filas)

    def cara(idx):
        pz.cara(idx, "mate", [(0, 0)] * 4, T._t(ROJO))
    for g, filas in enumerate(capas):
        for j in range(nv):
            for i in range(nu):
                q = [filas[j][i], filas[j][i + 1], filas[j + 1][i + 1], filas[j + 1][i]]
                cara(q if g else q[::-1])
    a, b = capas
    borde = [(0, i) for i in range(nu + 1)] + [(j, nu) for j in range(1, nv + 1)] + [(nv, i) for i in range(nu - 1, -1, -1)] + [(j, 0) for j in range(nv - 1, -1, -1)]
    for (j, i), (k, l) in zip(borde, borde[1:]):
        cara([a[j][i], a[k][l], b[k][l], b[j][i]])
    pz.orientar(ini)
    f = aro(0, 0.012)
    disco(pz, (0, f.y - 0.020, f.z - 0.013), (0, 0.25, 1), 0.016, 0.005, "metal", "d8a93a", 14)
    n = aro(math.pi, 0.008)  # el nudo, atrás
    bola(pz, n, 0.018, "mate", ROJO, 10, 6)
    for s in (-1, 1):
        tubo(pz, [n, n + Vector((s * 0.030, 0.012, 0.022)), n + Vector((s * 0.058, -0.004, 0.040))], [0.007, 0.015, 0.003], "mate", ROJO, 6, True, (1, 0.45))


TODO = {n: globals()[n] for n in "megafono lanzallamas manguera cigarro pajita mira duke_mullet duke_panuelo".split()}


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


for clave in [a for a in (sys.argv[sys.argv.index("--") + 2:] if "--" in sys.argv else [])] or list(TODO):
    T.reiniciar(11)
    TODO[clave]()
    T.armar(clave, alcance=0.05, mugre=0.1, fuerza=0.6, rayos=14, suelo=False)
    rutas(clave)
    print("#", clave, flush=True)
