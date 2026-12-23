"""Letras rusas para los vehículos. Las fuentes del juego no las traen: se usa Inter (OFL, viene con Blender), engordada.
Con importarlo alcanza: cualquier mallar_texto de los talleres que reciba letras rusas pasa por acá."""
import bpy, os, sys, glob
from mathutils import Vector
INTER = sorted(glob.glob(os.path.join(bpy.utils.resource_path("LOCAL"), "datafiles", "fonts", "Inter.woff2")))[0]


def rusas(t): return any("\u0400" <= c <= "\u04ff" for c in t)


def mallar_ruso(pz, texto, centro, ea, eb, alto, mat, grosor=.003, fuente=None, ancho_max=None):
    cu = bpy.data.curves.new("t", "FONT"); cu.body = texto; cu.font = bpy.data.fonts.load(INTER, check_existing=True)
    cu.offset, cu.resolution_u, cu.align_x, cu.align_y, cu.space_character, cu.space_line = .030, 1, "CENTER", "CENTER", 1.05, .85
    ob = bpy.data.objects.new("t", cu); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    q = [(v.co.x, v.co.y) for v in me.vertices]
    if "А" in texto or "а" in texto:                          # al engordar la letra, el travesaño de la A se aplasta: se vuelve a abrir
        r = list(q)
        for i, (a, b) in enumerate(q):
            if any(abs(a - u) < .004 and .001 < w - b < .006 for u, w in q): r[i] = (a, b - .028)
            elif any(abs(a - u) < .004 and .001 < b - w < .006 for u, w in q): r[i] = (a, b + .028)
        q = r
    x0, x1 = min(a for a, _ in q), max(a for a, _ in q); y0, y1 = min(b for _, b in q), max(b for _, b in q)
    esc = alto / (y1 - y0); ex = esc if ancho_max is None else min(esc, ancho_max / (x1 - x0))
    ea, eb = Vector(ea).normalized(), Vector(eb).normalized(); n = ea.cross(eb); c = Vector(centro) + n * max(.0015, grosor / 2)
    base = [pz.vert(c + ea * (a - (x0 + x1) / 2) * ex + eb * (b - (y0 + y1) / 2) * esc) for a, b in q]
    for f in me.polygons: pz.cara([base[i] for i in (f.vertices if f.normal.z > 0 else reversed(f.vertices))], mat)
    bpy.data.objects.remove(ob); bpy.data.curves.remove(cu); bpy.data.meshes.remove(me)


def _envolver(vieja):
    def nueva(pz, texto, *a, **k): return (mallar_ruso if rusas(texto) else vieja)(pz, texto, *a, **k)
    nueva.ruso = True; return nueva


def _envolver_letras(vieja):
    def nueva(pz, texto, centro, ea, eb, alto, mat, fuente="ancha", ancho_max=None):
        return mallar_ruso(pz, texto, centro, ea, eb, alto, mat, .003, None, ancho_max) if rusas(texto) else vieja(pz, texto, centro, ea, eb, alto, mat, fuente, ancho_max)
    nueva.ruso = True; return nueva


def instalar(*espacios):
    for g in [getattr(m, "__dict__", {}) for m in list(sys.modules.values())] + list(espacios):
        for n, envolver in (("mallar_texto", _envolver), ("letras", _envolver_letras)):
            f = g.get(n)
            if callable(f) and getattr(f, "__code__", None) and not hasattr(f, "ruso"): g[n] = envolver(f)
