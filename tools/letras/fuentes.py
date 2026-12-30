#!/usr/bin/env python3
"""LETRAS PROPIAS DE POCALIPTO: hace los .ttf del juego a partir de los trazos de letras.js (latín y ruso).
Uso: node tools/letras/esqueletos.js > /tmp/esqueletos.json && python3 tools/letras/fuentes.py /tmp/esqueletos.json
Pide shapely y fonttools. Son dibujos nuestros: no hay nada que anotar en CREDITOS.md."""
import json, os, re, sys
from shapely.geometry import LineString, Polygon, box
from shapely.ops import unary_union
from shapely import affinity
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/fuentes")
CAP = {"square": "square", "round": "round", "butt": "flat"}
JOIN = {"miter": "mitre", "round": "round", "bevel": "bevel"}


def lineas(d):
    out, pts = [], []
    for c, a in re.findall(r"([MLQHVZ])([^MLQHVZ]*)", d):
        v = [float(x) for x in re.findall(r"-?[\d.]+", a)]
        if c == "M":
            if pts: out.append((pts, False))
            pts = [(v[0], v[1])]
        elif c == "L": pts.append((v[0], v[1]))
        elif c == "H": pts.append((v[0], pts[-1][1]))
        elif c == "V": pts.append((pts[-1][0], v[0]))
        elif c == "Q":
            p0 = pts[-1]
            for i in range(1, 9):
                t = i / 8
                pts.append(tuple((1 - t) ** 2 * p0[k] + 2 * t * (1 - t) * v[k] + t * t * v[2 + k] for k in (0, 1)))
        elif c == "Z": out.append((pts, True)); pts = []
    if pts: out.append((pts, False))
    return out


def trazo(d, w, cap, join, punto=False):
    f = []
    for p, cierra in lineas(d):
        q = [p[0]] + [b for a, b in zip(p, p[1:]) if a != b]
        if len(q) == 1 or (len(q) == 2 and punto and abs(q[0][0] - q[1][0]) + abs(q[0][1] - q[1][1]) < .75):
            x, y = q[0]; f.append(box(x - w / 2, y - w / 2, x + w / 2, y + w / 2)); continue  # un punto
        if cierra:
            if q[0] == q[-1]: q = q[:-1]
            o = Polygon(q)
            # aro: engorda hacia afuera y hacia adentro
            f.append(o.buffer(w / 2, join_style=join, mitre_limit=4).difference(o.buffer(-w / 2, join_style=join, mitre_limit=4)))
        else:
            f.append(LineString(q).buffer(w / 2, cap_style=cap, join_style=join, mitre_limit=2.2))
    return unary_union(f)


def extras(e, w):
    """Lo que no está en letras.js: rayas, paréntesis, flechas, estrella..."""
    sy = e["sy"]; H = 4 * sy; m = H / 2; q = w * .55
    B = lambda x0, y0, x1, y1: box(min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1))
    import math
    def flecha(g):
        p = unary_union([B(0, m - q * .7, 3, m + q * .7), Polygon([(2, m - 1.5), (4.2, m), (2, m + 1.5)])])
        return affinity.rotate(p, g, origin=(2.1, m))
    est = Polygon([(2 + math.sin(i * math.pi / 5) * (2.1 if i % 2 == 0 else .85), m - math.cos(i * math.pi / 5) * (2.1 if i % 2 == 0 else .85)) for i in range(10)])
    par = lambda s: LineString([(.7 * s + (.0 if s > 0 else 1), -.2), ((0 if s > 0 else 1), sy), ((0 if s > 0 else 1), 3 * sy), (.7 * s + (0 if s > 0 else 1), H + .2)]).buffer(w * .38, cap_style="flat", join_style="round")
    coma = lambda x, y: B(x - q, y, x + q, y + w * 1.6)
    pu = lambda x, y: B(x - q, y - q, x + q, y + q)
    return {"·": pu(.3, m), "•": pu(.3, m), "—": B(0, m - q * .7, 3, m + q * .7), "–": B(0, m - q * .7, 2, m + q * .7), "_": B(0, H, 2, H + w * .6),
            "(": par(1), ")": par(-1), "→": flecha(0), "↑": flecha(-90), "←": flecha(180), "↓": flecha(90), "★": est,
            '"': unary_union([coma(0, -w / 2), coma(w * 1.7, -w / 2)]), "«": unary_union([coma(0, -w / 2), coma(w * 1.7, -w / 2)]), "»": unary_union([coma(0, -w / 2), coma(w * 1.7, -w / 2)]),
            "’": coma(0, -w / 2), "‘": coma(0, -w / 2), "%": unary_union([pu(.2, .5), pu(2.2, H - .5), LineString([(0, H), (2.4, 0)]).buffer(w * .32, cap_style="flat")]),
            ";": unary_union([pu(0, 1.3 * sy), coma(0, H - w / 2)]), "…": unary_union([pu(x * w * 2, H) for x in range(3)]), "=": unary_union([B(0, m - w, 2, m - w * .3), B(0, m + w * .3, 2, m + w)]),
            "×": unary_union([LineString(p).buffer(w * .42, cap_style="flat") for p in ([(0, m - 1), (2, m + 1)], [(2, m - 1), (0, m + 1)])]),
            "°": LineString([(1, .1), (1.7, .8), (1, 1.5), (.3, .8), (1, .1)]).buffer(w * .3), "*": unary_union([LineString(p).buffer(w * .3, cap_style="flat") for p in ([(1, 0), (1, 2)], [(.1, .5), (1.9, 1.5)], [(1.9, .5), (.1, 1.5)])]),
            "#": unary_union([B(.4, .3, .4 + w * .7, H - .3), B(2, .3, 2 + w * .7, H - .3), B(-.2, m - 1, 3, m - 1 + w * .7), B(-.2, m + .5, 3, m + .5 + w * .7)]),
            "$": unary_union([trazo("M2 .2H0V%g H2V%g H0" % (m, H - .2), w, "square", "mitre"), B(1 - w * .3, -w, 1 + w * .3, H + w)]),
            "[": trazo("M1 0H0V%g H1" % H, w * .7, "square", "mitre"), "]": trazo("M0 0H1V%g H0" % H, w * .7, "square", "mitre"),
            "●": pu(.3, m).centroid.buffer(1.1)}


def hacer(nombre, dat):
    e = dat["e"]; w = e["w"]; H = 4 * e["sy"] + w; esc = 700 / H; gap = e["gap"] - w * .0
    cap, jn = CAP[e.get("cap", "square")], JOIN[e.get("jn", "miter")]
    f = {}
    for c, g in dat["g"].items():
        s = trazo(g["d"] + (g["slab"] if c.isalnum() or c == "№" else ""), w, cap, jn, c in ".:!?")
        if c in "XХMМNКKИЙ": s = s.intersection(box(-9, -9 if c == "Й" else -w / 2, 19, 4 * e["sy"] + w / 2))
        if e.get("corte") and c not in "ILГ1TТ.,!?:'-/Л+№&":  # puentes de plantilla
            s = s.difference(box(g["w"] / 2 - e["corte"] / 2, -9, g["w"] / 2 + e["corte"] / 2, 19))
        f[c] = (s, g["w"])
    # letras con dos puntos encima
    for c, b in (("Ё", "Е"),):
        s, a = f[b]; f[c] = (unary_union([s] + [box(a * k - w * .35, -w * .5 - w * 1.05, a * k + w * .35, -w * .5 - w * .35) for k in (.2, .8)]), a)
    for c, s in extras(e, w).items():
        f[c] = (s, s.bounds[2] - max(0, s.bounds[0]))
    orden = [".notdef", "space"]; cmap = {32: "space", 160: "space"}; gl = {}; met = {}
    p = TTGlyphPen(None); gl[".notdef"] = p.glyph(); met[".notdef"] = (400, 0)
    gl["space"] = TTGlyphPen(None).glyph(); met["space"] = (int((1.5 * e["sx"] + gap * .5) * esc), 0)
    for c, (s, a) in f.items():
        n = "u%04X" % ord(c); pen = TTGlyphPen(None); margen = gap / 2
        s = affinity.affine_transform(s.simplify(.004), [esc, 0, 0, -esc, margen * esc, (4 * e["sy"] + w / 2) * esc])
        for q in (s.geoms if hasattr(s, "geoms") else [s]):
            if q.is_empty or q.area < 3: continue
            for anillo, hora in [(q.exterior, True)] + [(i, False) for i in q.interiors]:
                pts = [(round(x), round(y)) for x, y in anillo.coords[:-1]]
                pts = [a_ for i, a_ in enumerate(pts) if a_ != pts[i - 1]]
                if len(pts) < 3: continue
                if anillo.is_ccw == hora: pts = pts[::-1]
                pen.moveTo(pts[0]); [pen.lineTo(t) for t in pts[1:]]; pen.closePath()
        g = pen.glyph(); orden.append(n); gl[n] = g; met[n] = (int((a + gap) * esc), 0)
        cmap[ord(c)] = n
        if c.lower() != c and len(c.lower()) == 1: cmap[ord(c.lower())] = n   # las minúsculas son las mismas
    fb = FontBuilder(1000, isTTF=True); fb.setupGlyphOrder(orden); fb.setupCharacterMap(cmap); fb.setupGlyf(gl)
    fb.setupHorizontalMetrics({n: (met[n][0], gl[n].xMin if hasattr(gl[n], "xMin") else 0) for n in orden})
    fb.setupHorizontalHeader(ascent=860, descent=-200)
    fb.setupNameTable({"familyName": "Pocalipto " + nombre, "styleName": "Regular", "uniqueFontIdentifier": "Pocalipto-" + nombre, "fullName": "Pocalipto " + nombre, "psName": "Pocalipto-" + nombre, "version": "Version 1.0"})
    fb.setupOS2(sTypoAscender=860, sTypoDescender=-200, usWinAscent=860, usWinDescent=200, sCapHeight=700, sxHeight=700); fb.setupPost()
    fb.save(os.path.join(SALIDA, "Pocalipto-%s.ttf" % nombre)); print(nombre, len(orden))


for n, d in json.load(open(sys.argv[1])).items(): hacer(n, d)
