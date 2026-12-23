# TALLER DEL MAR (23/12/2026): el taller de casas (mismos materiales) con salida en assets/mar.
# Correr: Blender --background --python piezas_puerto.py -- <repo> [nombres...]   (sin nombres, todas)
import glob, math, os, sys
sys.dont_write_bytecode = True
AQUI_MAR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI_MAR, "..", "casas"))
import taller_casas as C  # noqa: E402
from taller_casas import *  # noqa: E402,F401,F403
import bpy  # noqa: E402

T = C.T
T.MAT["asfalto"] = (4.0, None, None, None)
T.SALIDA = os.path.join(C.REPO, "assets", "mar")
RUSSO = os.path.join(C.REPO, "assets", "fuentes", "RussoOne-Regular.ttf")
SOLO = sys.argv[sys.argv.index("--") + 2:] if "--" in sys.argv else []
ALGA, MOJADO, SOGA, PLOMO = "3c4a34", "6f6c60", "b09a6c", "5c6468"


def letras(pz, frase, c, alto, mat, tinte, ry=0, grosor=.012, ancho=None):
    """Letras latinas con la fuente del juego (Russo One). Las rusas, con texto() (Inter). ancho: tope en metros."""
    rusa = any(ord(q) > 1000 for q in frase)
    cu = bpy.data.curves.new("t", "FONT")
    ruta = sorted(glob.glob(os.path.join(bpy.utils.resource_path("LOCAL"), "datafiles", "fonts", "Inter.woff2")))[0] if rusa else RUSSO
    cu.font = bpy.data.fonts.load(ruta, check_existing=True)
    cu.offset = alto * (.035 if rusa else 0)
    cu.body = frase
    cu.size = alto * 1.3
    cu.align_x, cu.align_y = "CENTER", "CENTER"
    cu.extrude = grosor / 2
    cu.resolution_u = 1
    ob = bpy.data.objects.new("t", cu)
    bpy.context.scene.collection.objects.link(ob)
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    w = max(v.co.x for v in me.vertices) - min(v.co.x for v in me.vertices)
    k = min(1.0, ancho / w) if ancho else 1.0
    m = Matrix.Translation(c) @ Matrix.Rotation(math.radians(ry), 4, "Y") @ Matrix.Scale(k, 4, (1, 0, 0))
    C.meter_malla(pz, me, m, mat, tinte)
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)


def soga(pz, puntos, r=.02, tinte=SOGA, seg=5):
    tubo(pz, puntos, r, "madera", tinte, seg)


def colgada(a, b, cae, n=8):
    a, b = Vector(a), Vector(b)
    return [a.lerp(b, i / n) - Vector((0, 4 * cae * (i / n) * (1 - i / n), 0)) for i in range(n + 1)]


def goma(pz, c, r=.36, g=.13, eje="z", tinte="2b2a28"):
    """Una rueda vieja (de defensa o flotando)."""
    e = [((r - g) + g * math.cos(a) * .95, g * .8 * math.sin(a)) for a in [math.radians(x) for x in range(-180, 181, 45)]]
    rev(pz, c, eje, e, "brea", tinte, 14)


def hacer(nombre, fn, suelo=True, **k):
    if SOLO and nombre not in SOLO:
        return
    T.reiniciar(sum(ord(q) * (i + 2) for i, q in enumerate(nombre)))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    fn(pieza(nombre))
    T.armar(nombre, suelo=suelo, **({"mugre": .0 if not suelo else .4, "rayos": 14, "alcance": 1.6} | k))
