"""Uso: Blender --background --python armar.py -- [ver|solo] especie...   (ver: hoja de fotos en $FOTOS; solo ver: sin exportar)"""
import sys, os, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import bpy
from nucleo import *
import cuadrupedo, especies, foto, aves; especies.E.update(aves.AVES)
ar = sys.argv[sys.argv.index("--") + 1:]; ver = "ver" in ar or "solo" in ar; solo = "solo" in ar
DEST = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "assets", "animales")
for n in [a for a in ar if a not in ("ver", "solo")]:
    t = time.time(); limpiar(); e = especies.E[n]; hacer = e.get("hacer", cuadrupedo.hacer); s = hacer(n, e)
    if not solo or "anim" in os.environ:
        import animar
        e.get("animar", animar.todas)(s)
        if not solo:
            exportar(s, os.path.join(DEST, n + ".glb")); import json
            r = os.path.join(DEST, "medidas.json"); d = json.load(open(r)) if os.path.exists(r) else {}; d[n] = s.medidas; json.dump(d, open(r, "w"), indent=1, sort_keys=True)
    print("# %s: %d vértices, %d caras, islas %s, %.0f s" % (n, len(s.ob.data.vertices), len(s.ob.data.polygons), s.islas[:4], time.time() - t))
    if ver:
        foto.materiales(*e.get("colores", ((.1, .06, .03), (.3, .2, .1), (.6, .5, .4)))); sc, cam = foto.escena(); h = e["alto"]
        c = V(0, 0, h * .62); f = s.C(0, .5, 0) if hasattr(s, "C") else V(0, .1, h * .8); l = getattr(s, "L", h * .4)
        poses = getattr(s, "ver_poses", None)
        if poses and os.environ.get("anim"):
            vis = []
            for nom, cu in poses(s):
                vis.append((c + V(2.6, 1.3, .5) * h * 1.6 + V(0, 0, -.1 * h), c + V(0, 0, -.1 * h), nom))
            G = s.C(0, .45, -.03)
            for o in (V(1.7, 2.6, .5), V(3, .6, .1)): vis.append((G + o * l, G, poses(s)[0][0]))
            if os.environ.get("anim") == "cara": vis = vis[-2:]
            vis = [(o, h_, x) for o, h_, x in vis]; foto.tomar(sc, cam, vis, os.path.join(os.environ["FOTOS"], "anim_b_%s_poses.jpg" % n), (330, 260) if len(vis) > 2 else (560, 440), 6 if len(vis) > 2 else 2)
        else:
            foto.tomar(sc, cam, [(c + V(3.2, 0, .3) * h * 1.3, c, 50), (c + V(1.9, 2.4, .6) * h * 1.25, c, 50), (c + V(-1.7, -2.4, 1.1) * h * 1.25, c, 50),
                (f + V(1.6, 2.6, .5) * l, f, 50), (f + V(0, 3, .25) * l, f, 50), (f + V(3, 0, .1) * l, f, 50)], os.path.join(os.environ["FOTOS"], "anim_b_%s.jpg" % n))
