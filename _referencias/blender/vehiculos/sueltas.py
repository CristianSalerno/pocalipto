"""Ayudas para los vehículos sin carrocería (botes y tontos): from sueltas import *.
Pruebas:  CARAS=1 ./haz.sh clave  pinta de fucsia el revés de las caras (en el juego se vería a través).
          PERSONA=1 ./haz.sh clave pone muñecos de 1,75 m en los asientos (al final volver a correrlo sin nada)."""
from taller import *
import nucleo as N


def mallar_texto(pz, texto, centro, ea, eb, alto, mat, grosor=0.004, fuente="Bangers.ttf", ancho_max=None):
    """Como el de nucleo, pero las letras chicas (menos de 7 cm) o finitas van sin costado y con menos curvas: cuesta la tercera parte."""
    f0 = len(pz.f); cu = bpy.data.curves; nueva = cu.new; ea, eb = Vector(ea).normalized(), Vector(eb).normalized(); n = ea.cross(eb)
    N.mallar_texto(pz, texto, centro, ea, eb, alto, mat, grosor, fuente, ancho_max)
    if alto >= .07 and grosor > .003: return
    caras = [(pz.f[i], pz.m[i]) for i in range(f0, len(pz.f)) if (pz.v[pz.f[i][1]] - pz.v[pz.f[i][0]]).cross(pz.v[pz.f[i][2]] - pz.v[pz.f[i][0]]).normalized().dot(n) > .9]
    bm = bmesh.new(); vs = {}
    for q, m in caras:
        for k in q: vs.setdefault(k, bm.verts.new(pz.v[k]) if k not in vs else None)
        try: bm.faces.new([vs[k] for k in q])
        except ValueError: pass
    bmesh.ops.dissolve_limit(bm, angle_limit=.03, verts=bm.verts, edges=bm.edges); bmesh.ops.triangulate(bm, faces=bm.faces); mm = caras[0][1]
    for i in range(f0, len(pz.f)): pz.n.pop(i, None)
    del pz.f[f0:]; del pz.m[f0:]; g = pz.g[f0] if len(pz.g) > f0 else 0; del pz.g[f0:]
    bm.normal_update()
    for f in bm.faces: pz.cara([pz.vert(v.co) for v in (f.verts if f.normal.dot(n) > 0 else reversed(f.verts))], mat, [n] * len(f.verts))
    bm.free()


def pintar(uno=None, dos=None):
    """Color de fábrica de "pintura" y "pintura2" en este vehículo."""
    for i, c in ((1, uno), (2, dos)):
        if c: N.TABLA[i] = (N.TABLA[i][0], c) + N.TABLA[i][2:]


def derecho(pz, desde_f=0):
    """Da vuelta las caras que hayan quedado mirando para adentro en cuerpos cerrados."""
    bm = bmesh.new(); vs = {}; caras = {}
    def v(k):
        p = pz.v[k]; q = (round(p.x, 5), round(p.y, 5), round(p.z, 5))
        if q not in vs: vs[q] = bm.verts.new(q)
        return vs[q]
    for i in range(desde_f, len(pz.f)):
        l = []
        for k in pz.f[i]:
            w = v(k)
            if w not in l: l.append(w)
        if len(l) < 3: continue
        try: caras[i] = bm.faces.new(l)
        except ValueError: pass
    bm.normal_update(); antes = {i: f.normal.copy() for i, f in caras.items()}
    bmesh.ops.recalc_face_normals(bm, faces=list(caras.values()))
    for i, f in caras.items():
        if f.normal.dot(antes[i]) < 0:
            pz.f[i] = tuple(reversed(pz.f[i]))
            if i in pz.n: pz.n[i] = [-n for n in reversed(pz.n[i])]
    bm.free()


def dos_lados(pz, desde_f):
    """Repite del revés las caras dibujadas desde ahí (telas y chapas sin espesor)."""
    for i in range(desde_f, len(pz.f)):
        q = [pz.v[k] for k in pz.f[i]]; n = (q[1] - q[0]).cross(q[-1] - q[0]) + (q[-2] - q[-1]).cross(q[-2] - q[1]); n = n.normalized() * .0015 if n.length > 1e-12 else V(0, 0, 0)
        pz.cara([pz.vert(p - n) for p in reversed(q)], pz.m[i])


def tabla(pz, a, b, ancho, grosor, mat, ancho_eje=X, bisel=.004):
    """Tabla de madera de a hasta b (centro), con su ancho hacia ancho_eje."""
    a, b = Vector(a), Vector(b); l = b - a; e = Vector(ancho_eje); e = (e - e.dot(l.normalized()) * l.normalized()).normalized()
    caja(pz.trozo(), (a + b) / 2, (ancho / 2, grosor / 2, l.length / 2), mat, bisel, (e, l.normalized().cross(e), l), 1)


def tornillo(pz, p, n, r=.007, mat="cromo"):
    revolucion(pz, p, n, [(r, -.002), (r, .002), (r * .6, .004), (0, .0045)], mat, 6)


def cuerda(pz, pts, r=.011, mat=None, seg=6):
    barrido(pz.trozo(), pts, r, mat or color("b59a63"), seg)


def rollo(pz, c, r=.12, vueltas=4, g=.012, mat=None):
    """Cuerda enrollada en el piso."""
    c = Vector(c); n = 18 * vueltas
    cuerda(pz, [c + V((r - .010 * (i % 36) / 36 * 2) * math.cos(i * math.tau / 18), g + g * 1.5 * i / 18, (r - .010 * (i % 36) / 36 * 2) * math.sin(i * math.tau / 18)) for i in range(n)], g, mat, 6)


def cinta(pz, a, b, r, mat=None, seg=10, vueltas=2):
    """Cinta gris enroscada (con capas desparejas) alrededor de un caño que va de a hacia b."""
    a, b = Vector(a), Vector(b); d = b - a; l = d.length; per = [(r * .9, 0)]
    for i in range(vueltas):
        k = 1 + .10 * (i % 2); per += [(r * k, l * i / vueltas + .0005), (r * (k + .05), l * (i + .92) / vueltas)]
    revolucion(pz.trozo(), a, d, per + [(r * .9, l)], mat or color("a9adb0"), seg)


def bombitas(pz, pts, cada=.09, cable="1f3a24", tonos=("ff4030", "ffc020", "40d050", "3890ff", "ff70c0"), r=.013, cae=.02):
    """Guirnalda: cable con lamparitas de color que cuelgan."""
    P = [Vector(p) for p in pts]; barrido(pz, P, .0032, color(cable), 4)
    falta = cada / 2; k = 0
    for a, b in zip(P, P[1:]):
        l = (b - a).length
        while falta <= l:
            q = a + (b - a) * falta / l; s = -Y * (r + .012) + V(random.uniform(-.006, .006), 0, random.uniform(-.006, .006))
            tubo(pz, q, q + s * .5, r * .55, color(cable), 5); bola(pz, q + s * 1.15, r, color(tonos[k % len(tonos)]), 7, 5, (1, 1.35, 1)); k += 1; falta += cada
        falta -= l


def bidon(pz, c, medio=(.11, .15, .06), mat="b8281c", tapa="e8c020", girado=0, texto=None):
    """Bidón de nafta con manija y tapa."""
    v0 = len(pz.v); c = Vector(c); a, b, g = medio; pz.trozo()
    caja(pz, c, medio, color(mat), .025, pasos=3)
    for s in (-1, 1):
        extruir(pz, redondear([(-a * .72, -b * .68), (a * .72, -b * .68), (a * .72, b * .55), (-a * .72, b * .55)], .02, 3), c + Z * s * g, X * s, Y, .008, color(mat), .003)
    barrido(pz, codos([c + V(-a * .5, b * .95, 0), c + V(-a * .45, b * 1.28, 0), c + V(a * .35, b * 1.28, 0), c + V(a * .4, b * .95, 0)], .03), .011, color(mat), 8)
    tubo(pz, c + V(a * .72, b * .95, 0), c + V(a * .78, b * 1.18, 0), .022, color(tapa), 12)
    if texto: mallar_texto(pz, texto, c + Z * (g + .005), X, Y, b * .38, color("f0e8d8"), .001, ancho_max=a * 1.3)
    if girado: pz.mover(v0, giro(c, Y, girado))


def almohada(pz, c, medio, mat, ejes=(X, Y, Z), panza=1.0, seg=16):
    """Almohada mullida: gorda al medio, finita en los bordes, con vivo alrededor."""
    ex, ey, ez = [Vector(e).normalized() for e in ejes]; a, b, l = medio; c = Vector(c); pz.trozo(); f0 = len(pz.f)
    n = 10; g = [[None] * (n + 1) for _ in range(n + 1)]
    for s in (1, -1):
        for i in range(n + 1):
            for j in range(n + 1):
                u, w = -1 + 2 * i / n, -1 + 2 * j / n
                h = ((1 - u ** 4) * (1 - w ** 4)) ** .55 * (1 + .05 * math.sin(u * 5 + w * 3))
                k = 1 - .06 * (1 - abs(w)) * abs(u) ** 6; k2 = 1 - .06 * (1 - abs(u)) * abs(w) ** 6
                g[i][j] = pz.vert(c + ex * u * a * k + ez * w * l * k2 + ey * s * b * h * panza)
        for i in range(n):
            for j in range(n):
                q = [g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j]]; 
                p = [pz.v[k] for k in q]; d = (p[2] - p[0]).cross(p[3] - p[1]).dot(ey) * s; pz.cara(q if d > 0 else q[::-1], mat)


def motor_chico(pz, c, mat="c03020", mat2="metal_osc", esc=1.0, giro_y=0):
    """Motor de cortadora: cilindro con aletas, tapa con arranque a piolín, tanque, filtro y escape. c = base, al medio."""
    v0 = len(pz.v); c = Vector(c); k = esc; q = lambda x, y, z: c + V(x, y, z) * k; rojo = color(mat)
    caja(pz, q(0, .05, 0), (.13 * k, .05 * k, .12 * k), mat2, .02 * k)
    for i in range(7): caja(pz, q(0, .115 + .021 * i, -.03), (.088 * k, .0055 * k, .095 * k), "aluminio", .004 * k, pasos=1)
    caja(pz, q(0, .18, -.03), (.06 * k, .085 * k, .065 * k), mat2, .01); tubo(pz, q(0, .26, -.05), q(0, .31, -.06), .012 * k, "plastico_claro", 8); tubo(pz, q(0, .30, -.058), q(0, .33, -.065), .017 * k, "plastico", 8)
    barrido(pz, bezier(q(0, .325, -.065), q(.09, .37, -.03), q(.12, .16, .06), 8), .006 * k, "goma", 5)
    # tapa del volante con rejilla y piolín
    revolucion(pz.trozo(), q(0, .13, .07), Z, [(0, 0), (.135 * k, 0), (.138 * k, .03 * k), (.125 * k, .062 * k), (.085 * k, .074 * k), (0, .076 * k)], rojo, 26)
    for i in range(10):
        a = math.tau * i / 10; d = V(math.cos(a), math.sin(a), 0); extruir(pz, rect(-.02 * k, -.0045 * k, .02 * k, .0045 * k), q(0, .13, .1455) + d * .055 * k, d, Z.cross(d), .003, "interior_negro")
    disco(pz, q(0, .13, .147), Z, .024 * k, .01 * k, "cromo", 14, bisel=.002); caja(pz, q(.15, .20, .11), (.012 * k, .022 * k, .012 * k), "plastico", .005)
    # tanque
    caja(pz.trozo(), q(-.02, .30, .03), (.10 * k, .04 * k, .055 * k), rojo, .022 * k, pasos=3); tubo(pz, q(-.06, .335, .03), q(-.06, .362, .03), .024 * k, "plastico", 14)
    # filtro y escape
    revolucion(pz, q(-.10, .17, -.02), -X, [(.05 * k, 0), (.05 * k, .05 * k), (.04 * k, .058 * k), (0, .06 * k)], "plastico", 18)
    caja(pz, q(.125, .16, -.04), (.04 * k, .045 * k, .06 * k), "metal", .015 * k)
    for i in range(4): caja(pz, q(.166, .13 + .02 * i, -.04), (.002, .004 * k, .042 * k), "interior_negro", .001, pasos=1)
    if giro_y: pz.mover(v0, giro(c, Y, giro_y))


def cadena(pz, a, b, ra, rb, ancho=.007, mat="metal_osc"):
    """Cadena con su piñón y su corona en el plano YZ (eje X)."""
    a, b = Vector(a), Vector(b); d = (b - a).normalized(); n = X.cross(d)
    for c, r in ((a, ra), (b, rb)):
        disco(pz, c, X, r * .93, ancho, "metal", 20)
        for i in range(max(8, int(r * 260))):
            t = math.tau * i / max(8, int(r * 260)); u = V(0, math.cos(t), math.sin(t)); caja(pz, c + u * r * .96, (ancho * .4, r * .07 + .002, .004), "metal", .001, (X, u, X.cross(u)), 1)
    pts = [a - d * ra * math.sin(t) + n * ra * math.cos(t) for t in [math.pi * i / 8 for i in range(9)]][::-1] + [b + d * rb * math.sin(t) + n * rb * math.cos(t) for t in [math.pi * i / 10 for i in range(11)]]
    barrido(pz, pts, .0055, mat, 5, cerrado=True)


def superficie(filas, cerrado=False):
    """Superficie de chapa.py (para panel, cortar…) desde una grilla de puntos filas[i][j]. Mira hacia fuera sola."""
    n = len(filas[0]); v = [Vector(p) for f in filas for p in f]; f = []
    for i in range(len(filas) - 1):
        for j in range(n if cerrado else n - 1):
            j2 = (j + 1) % n; f.append((i * n + j, i * n + j2, (i + 1) * n + j2, (i + 1) * n + j))
    s = Superficie(v, f); m = max(range(len(v)), key=lambda i: v[i].x)
    return s if s.n[m].x >= 0 else Superficie(v, [tuple(reversed(q)) for q in f])


def persona(cadera, rodilla=None, pie=None, mira=-1, manos=None, tono="c98a5a"):
    """Muñeco de prueba (solo con PERSONA=1). rodilla y pie: corridos desde la cadera (z hacia adelante negativo)."""
    if not os.environ.get("PERSONA"): return
    pz = pieza("muneco"); h = Vector(cadera); m = color(tono); f = -mira
    g = lambda v, s: h + V(v[0] * s, v[1], v[2] * f)
    barrido(pz, [h, h + V(0, .25, .02 * f), h + V(0, .46, .0)], [.15, .15, .17], m, 10, ovalo=(1, .7), giro_ref=X); bola(pz, h + V(0, .68, -.03 * f), .11, m, 12, 8, (1, 1.2, 1.05))
    r = rodilla or (.12, .08, -.42); p = pie or (.13, -.36, -.46)
    for s in (-1, 1):
        barrido(pz, [g((.09, 0, 0), s), g(r, s), g(p, s)], [.08, .06, .045], m, 8); caja(pz, g(p, s) + V(0, -.03, -.07 * f), (.045, .04, .12), color("303030"), .02)
        e = g((.2, .46, 0), s); w = Vector(manos[0 if s < 0 else 1]) if manos else g((.2, .1, -.3), s)
        barrido(pz, [e, (e + w) / 2 + V(s * .06, -.10, 0), w], [.05, .042, .035], m, 7)


_vista = N._materiales_vista
def _con_reves():
    ms = _vista()
    if os.environ.get("CARAS"):
        for m in ms[:1]:
            nt = m.node_tree; out = nt.nodes["Material Output"]; g = nt.nodes.new("ShaderNodeNewGeometry"); e = nt.nodes.new("ShaderNodeEmission"); e.inputs[0].default_value = (1, 0, .8, 1)
            x = nt.nodes.new("ShaderNodeMixShader"); nt.links.new(g.outputs["Backfacing"], x.inputs[0]); nt.links.new(nt.nodes["Principled BSDF"].outputs[0], x.inputs[1]); nt.links.new(e.outputs[0], x.inputs[2]); nt.links.new(x.outputs[0], out.inputs[0])
    return ms
N._materiales_vista = _con_reves


import partes as _P
def reloj(pz, centro, eje, *a, **k):
    """Igual que partes.reloj, pero con las rayitas y la aguja mirando al conductor (allá quedan del revés)."""
    f0 = len(pz.f); _P.reloj(pz, centro, eje, *a, **k); e = Vector(eje)
    for i in range(f0, len(pz.f)):
        q = [pz.v[j] for j in pz.f[i]]
        if len(q) == 4 and i in pz.n and (q[1] - q[0]).cross(q[2] - q[0]).dot(e) < 0 and all(abs((p - q[0]).dot(e)) < 1e-6 for p in q) and Vector(pz.n[i][0]).dot(e) > .99:
            pz.f[i] = tuple(reversed(pz.f[i])); pz.n[i] = list(reversed(pz.n[i]))


def pluma(pz, a, b, ancho, grueso, n, mat, curva_=0.0, pasos=6, seg=7, punta=.12):
    """Pluma gordita de a hasta b; n = hacia donde mira la cara; curva_ la levanta hacia n."""
    a, b, n = Vector(a), Vector(b), Vector(n).normalized(); d = b - a; w = d.cross(n).normalized(); m = w.cross(d).normalized(); f = len(pz.f); s = []
    for i in range(pasos + 1):
        t = i / pasos; k = (.55 + .45 * math.sin(min(1, t * 1.6) * math.pi / 2)) * (1 if t < .75 else max(punta, math.sqrt(max(0, 1 - ((t - .75) / .253) ** 2))))
        s.append(superelipse(a + d * t + m * curva_ * t * t, w, m, ancho * k, grueso * (1 - .55 * t), 2.2, seg))
    loft(pz.trozo(), s, mat); derecho(pz, f)


def _contar():
    """Con CUENTA=1 imprime qué función gasta más triángulos."""
    import atexit, collections, sys as _s; t = collections.Counter(); prof = [0]; g = _s.modules["__main__"].__dict__
    for n in "barrido tubo revolucion disco bola caja loft extruir mallar_texto cojin pluma tornillo almohada motor_chico cadena bombitas cinta asiento banco volante rueda bidon columna reloj".split():
        def env(fn, n):
            def h(*a, **k):
                pzs = list(N.PIEZAS.values()) if hasattr(N, "PIEZAS") and isinstance(N.PIEZAS, dict) else [a[0]] if a and hasattr(a[0], "f") else []
                m = lambda: sum(len(f) - 2 for p in pzs for f in p.f); prof[0] += 1; x = m()
                try: return fn(*a, **k)
                finally:
                    prof[0] -= 1
                    if not prof[0]: t[n] += m() - x
            return h
        for mod in (g,): 
            if n in globals(): globals()[n] = env(globals()[n], n)
    atexit.register(lambda: print("==", t.most_common(12)))
if os.environ.get("CUENTA"): _contar()
