"""Ayudas propias de los vehículos chicos y tontos (golf, cortadora, chocador, salchicha, inodoro)."""
from taller import *
import nucleo, bmesh


def tono(material, hexa):
    """Color de muestra de un material de la lista (pintura…), solo para este vehículo: el juego pone el suyo."""
    i = IDX[material]; t = nucleo.TABLA[i]; nucleo.TABLA[i] = (t[0], hexa) + t[2:]


def orientar():
    """Da vuelta los trozos cerrados que quedaron con las caras mirando hacia adentro."""
    vueltas = 0
    for pz in PIEZAS.values():
        ll = [tuple(round(c, 5) for c in p) for p in pz.v]; ids = {}; k = [ids.setdefault(q, len(ids)) for q in ll]
        padre = list(range(len(ids)))
        def raiz(a):
            while padre[a] != a: padre[a] = padre[padre[a]]; a = padre[a]
            return a
        for f in pz.f:
            for i in f[1:]: padre[raiz(k[i])] = raiz(k[f[0]])
        gr = {}
        for n, f in enumerate(pz.f): gr.setdefault(raiz(k[f[0]]), []).append(n)
        for caras in gr.values():
            ar = {}
            for n in caras:
                f = [k[i] for i in pz.f[n]]
                for a, b in zip(f, f[1:] + f[:1]):
                    if a != b: ar[(a, b)] = ar.get((a, b), 0) + 1
            if any(ar.get((b, a), 0) != c for (a, b), c in ar.items()): continue
            o = pz.v[pz.f[caras[0]][0]]; vol = 0
            for n in caras:
                f = pz.f[n]
                for i in range(1, len(f) - 1): vol += (pz.v[f[0]] - o).dot((pz.v[f[i]] - o).cross(pz.v[f[i + 1]] - o))
            if vol < 0:
                vueltas += 1
                for n in caras:
                    pz.f[n] = tuple(reversed(pz.f[n]))
                    if n in pz.n: pz.n[n] = list(reversed(pz.n[n]))
    print("== trozos dados vuelta:", vueltas)


def fin(clave, **k):
    orientar()
    import foto
    if not hasattr(foto, "_hoja"):
        foto._hoja = foto.hoja
        def hoja(*a, **q):                                  # en la foto, las caras al revés se ven como agujeros (como en el juego)
            bpy.data.materials["vehiculo"].use_backface_culling = True
            foto._hoja(*a, **q)
        foto.hoja = hoja
    terminar(clave, **k)
    ps = [p for q in PIEZAS.values() for p in q.v]
    print("== medidas  largo %.2f  ancho %.2f  alto %.2f  (piso %.3f)" % (max(p.z for p in ps) - min(p.z for p in ps), max(p.x for p in ps) - min(p.x for p in ps), max(p.y for p in ps), min(p.y for p in ps)))


def estrella(r, puntas=5, dentro=.45, gira=0):
    return [((r if i % 2 == 0 else r * dentro) * math.sin(math.pi * i / puntas + gira), (r if i % 2 == 0 else r * dentro) * math.cos(math.pi * i / puntas + gira)) for i in range(puntas * 2)][::-1]


def calco(pz, sup, prisma, mat, sale=.002, fuera=()):
    """Calcomanía: sigue la chapa, apenas despegada."""
    sup.panel(pz, mat, [prisma], list(fuera), corrido=sale, espesor=sale)


def espejar(pz, dibujar):
    """Dibuja algo del lado derecho y lo copia al izquierdo."""
    v, f = pz.marca(); dibujar(); pz.copia_espejo(v, f)


def tornillos(pz, puntos, normal, r=.007, mat="cromo"):
    n = Vector(normal).normalized()
    for p in puntos: revolucion(pz, Vector(p), n, [(r, -.001), (r * .9, r * .4), (r * .4, r * .6), (0, r * .62)], mat, 7)


def resorte(pz, a, b, r, vueltas, grosor, mat="cromo", seg=5, por_vuelta=10):
    a, b = Vector(a), Vector(b); t = (b - a).normalized(); u, w = marco_perp(t); n = int(vueltas * por_vuelta)
    barrido(pz, [a.lerp(b, i / n) + (u * math.cos(2 * math.pi * i / por_vuelta) + w * math.sin(2 * math.pi * i / por_vuelta)) * r for i in range(n + 1)], grosor, mat, seg)


def cadena(pz, a, b, paso=.018, grosor=.0022, ancho=.006, mat="metal"):
    """Cadena de eslabones ovalados, alternados."""
    a, b = Vector(a), Vector(b); t = (b - a).normalized(); u, w = marco_perp(t); n = max(1, int((b - a).length / paso))
    for i in range(n):
        c = a.lerp(b, (i + .5) / n); e = u if i % 2 else w; h = (b - a).length / n * .62
        barrido(pz, [c + e * ancho * math.cos(q) + t * h * math.sin(q) for q in [2 * math.pi * j / 8 for j in range(8)]], grosor, mat, 4, cerrado=True)


def mallar_texto(pz, texto, centro, ea, eb, alto, mat, grosor=.004, fuente="Bangers.ttf", ancho_max=None):
    """Como la de nucleo pero barata: curvas con menos puntos en letra chica, sin espalda, y sin canto si tiene 2 mm o menos."""
    cu = bpy.data.curves.new("t", "FONT"); cu.body = texto
    cu.font = bpy.data.fonts.load(os.path.join(REPO, "assets", "fuentes", fuente), check_existing=True)
    cu.extrude, cu.resolution_u, cu.align_x, cu.align_y = .5, (1 if alto < .12 else 2), "CENTER", "CENTER"
    ob = bpy.data.objects.new("t", cu); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.004)
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(9), verts=bm.verts, edges=bm.edges); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    ys = [v.co.y for v in bm.verts]; xs = [v.co.x for v in bm.verts]
    esc = alto / (max(ys) - min(ys)); cy = (max(ys) + min(ys)) / 2; cx = (max(xs) + min(xs)) / 2; ex = esc if ancho_max is None else min(esc, ancho_max / (max(xs) - min(xs)))
    ea, eb = Vector(ea).normalized(), Vector(eb).normalized(); n = ea.cross(eb); bm.normal_update(); bm.verts.index_update(); ids = {}
    for f in bm.faces:
        if f.normal.z < (.5 if grosor <= .002 else -.5): continue
        for v in f.verts:
            if v.index not in ids: ids[v.index] = pz.vert(Vector(centro) + (v.co.x - cx) * ex * ea + (v.co.y - cy) * esc * eb + v.co.z * grosor * n)
        pz.cara([ids[v.index] for v in f.verts], mat)
    bm.free(); bpy.data.objects.remove(ob); bpy.data.curves.remove(cu); bpy.data.meshes.remove(me)


def barra(pz, c, medio, mat):
    """Caja lisa de 12 triángulos, para lo que no se mira de cerca."""
    x, y, z = medio; c = Vector(c); loft(pz, [[c + V(a, b, d) for a, b in ((-x, -y), (x, -y), (x, y), (-x, y))] for d in (z, -z)], mat)


def pasarruedas(pz, z, y, r, ancho_max, prof=.24, mat="interior_negro", seg=12):
    """Como el de partes, pero solo media vuelta: en carrocerías angostas abajo, el otro asoma."""
    for s in (-1, 1):
        a = [V(s * ancho_max, y + r * math.sin(math.pi * i / seg), z + r * math.cos(math.pi * i / seg)) for i in range(seg + 1)]; b = [V(s * (ancho_max - prof), p.y, p.z) for p in a]
        loft(pz, [a, b] if s > 0 else [b, a], mat, tapas=False, cerrado=False); i = [pz.vert(p) for p in b]; pz.cara(i if s < 0 else i[::-1], mat)


if os.environ.get("PERFIL"):                                 # PERFIL=1 ./haz.sh golf 40 → qué línea del script gasta más triángulos
    import collections, atexit
    _cuenta = collections.Counter(); _cara = nucleo.Pieza.cara
    def cara(self, idx, mat, normales=None):
        q = sys._getframe(1)
        while q and q.f_code.co_filename != sys.argv[sys.argv.index("--python") + 1] and not q.f_code.co_filename.endswith(os.path.basename(sys.argv[sys.argv.index("--python") + 1])): q = q.f_back
        idx = tuple(idx); _cuenta[q.f_lineno if q else 0] += max(0, len(idx) - 2); _cara(self, idx, mat, normales)
    nucleo.Pieza.cara = cara
    atexit.register(lambda: print("\n".join("== línea %d: %d" % c for c in _cuenta.most_common(25)), flush=True))
