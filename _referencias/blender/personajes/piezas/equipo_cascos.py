"""CASCOS (lugar "sombrero"): obrero, casco_acero, motociclista, olla, colador. Modelados una vez, rígidos (casi no siguen a la piel).
python3 equipo_cascos.py [nombre...]     La textura es a todo color (zona azul = no se tiñe)."""
from cabeza_invierno import *
import equipo_comun as E
from equipo_comun import Lienzo, texto, estrella as puntas, raya, rgb
M = E.M; PI = np.pi; Z_ = np.array([0, 0, 1.]); Y_ = np.array([0, 1., 0])


def craneo(az, k, aire):
    """radio liso (sin orejas ni bultos) a `aire` de la piel"""
    A, B = np.meshgrid(az, k, indexing="ij"); d = direcciones(A, B); r = rayo_craneo(d, 0.); q = np.concatenate([r[:-1]] * 3); q = np.maximum(gaussian_filter(q, (2.2, 1.0), mode="nearest"), q - .004); n = len(az) - 1; r = np.concatenate([q[n:2 * n], q[n:n + 1]]); return A, B, d, r + aire


def cascara(az, X, uv, vs=None):
    """superficie cerrada alrededor: X [az, k] de abajo (borde) hacia arriba. La textura se lee derecha desde afuera"""
    n = X.shape[1]; vs = np.linspace(1, 0, n) if vs is None else np.asarray(vs, float); U = np.stack(np.broadcast_arrays((.5 - az / (2 * PI))[:, None], vs[None]), -1); return Te.malla(X, M.al_rect(U, uv), True, False, MEDIO + [0, .02, 0])


def anillo(az, C, r, uv, na=7):
    m = E.tubo(C, r, uv, na, False); return m


def barbijo(uv, metal, ancho=.0075, z=-.055, sale=.0035, hebilla=True):
    """correa que nadie abrocha: una punta colgando a cada lado, por delante de la oreja"""
    ps = []
    for m, baja in ((1, 1.600), (-1, 1.622)):
        d = np.array([m, 0., 0.]); r = max(float(np.ravel(rayo_de(np.array([0, y, z]), d[None], sale))[0]) for y in (1.700, 1.675, 1.650)); t = np.linspace(0, 1, 12)
        C = np.stack([m * (r + .003 + .004 * np.sin(t * 2.6)), 1.715 + (baja - 1.715) * t, z - .010 * t ** 2 + .003 * np.sin(t * 5)], -1); N = np.tile(d, (12, 1)); ps.append(M.cinta(C, N, ancho, uv, .0022))
        if hebilla: q = C[-1] if m > 0 else C[-3]; ps.append(M.bloque(q + d * .001, (np.array([0, 0, -float(m)]), np.array([0, 1., 0]), d), np.array([.0100, .008, .0030]), uv=metal))
    return ps

def fin(nombre, partes, correa=(), propio=.12):
    """el casco va tieso; la correa de la pera sigue a la piel de cada cara (papadas incluidas)"""
    p = K.juntar(*partes, *correa); n = sum(len(q["v"]) for q in partes); t = np.full((len(p["v"]), 1), propio); t[n:] = .35; i, w = K.anclas_rectas(p["v"], MANDAN); j, q = P.anclar(p["v"], 6, .05, K.FUERA); s = K.H["v"][K.FUERA]
    p["ancla"] = np.concatenate([i, j], 1); p["ancla_peso"] = np.concatenate([w * (1 - t), q * t], 1); print(nombre, "triángulos", len(p["tri"]), "mm:", [f"{cu} {1000 * d[:n].min():.0f}/{1000 * d[n:].min() if n < len(d) else 0:.0f}" for cu, ca in K.PARES for d in [K.dist(cu, ca)(K.acomodar(p, cu, ca))]]); P.guardar_pieza("sombrero_" + nombre, {"tela": p}, {"colores": ["#ffffff", "#ffffff"], "pelo": "aplastado"})
def sellar(l, nombre, f=1.8): Zo = np.zeros((T, T, 3)); Zo[..., 2] = 1; Te.guardar("sombrero_" + nombre, np.clip(l.C, 0, 1), l.alt, rug=np.clip(l.rug, .05, 1), metal=np.clip(l.met, 0, 1), zonas=Zo, f=f); E.Image.fromarray((np.clip(l.C, 0, 1) * 255).astype(np.uint8)).save(f"{K.TMP}/tex/_sombrero_{nombre}_ver.jpg")
def remache(p, n, r, uv): return E.torno(p, n, Y_ if abs(n[1]) < .9 else Z_, np.array([[r, -.001], [r, .0006], [r * .7, .0018], [.0005, .0024]]), uv, 9)
def en_cascara(X, az, a, j): i = int(np.argmin(np.abs(az - a))); p = X[i, j]; t = X[(i + 1) % (len(az) - 1), j] - X[i - 1, j]; v = X[i, j + 1] - X[i, j - 1]; n = uni(np.cross(t, v)); return p, n * np.sign(n @ (p - MEDIO))


# ---------------------------------------------------------------- OBRERO
def obrero():
    E.atlas(copa=(0, 0, 1, .62), ala=(0, .63, 1, .80), banda=(0, .82, .6, .90), correa=(.62, .82, 1, .87), metal=(.62, .89, .8, 1))
    az = np.linspace(-PI, PI, 57); k = np.array([-.02, .02, .10, .22, .36, .50, .64, .76, .87, .95, 1.]); A, B, d, r = craneo(az, k, .017); r = r + .010 * np.sin(np.clip(B, 0, 1) * PI) + .004
    lomo = np.exp(-(np.sin(A) * np.cos(B * PI / 2) / .13) ** 2) * suave(.12, .40, B); r = r + .0055 * lomo; l2 = sum(np.exp(-((np.sin(A) * np.cos(B * PI / 2) - s * .42) / .075) ** 2) for s in (1, -1)) * suave(.25, .5, B) * suave(1.0, .8, B); r = r + .0025 * l2; X = MEDIO + d * r[..., None]
    f = [cascara(az, X, "copa")]; b = X[:, 0]; h = uni(b - MEDIO); h[:, 1] = 0; h = uni(h); fr = np.clip(np.cos(az), 0, 1) ** 2.2; L = .013 + .036 * fr
    al = np.stack([b + [0, .001, 0], b + h * (L * .5)[:, None] + np.stack([0 * L, -.004 - .006 * fr, 0 * L], -1), b + h * L[:, None] + np.stack([0 * L, -.009 - .013 * fr, 0 * L], -1), b + h * (L + .0018)[:, None] + np.stack([0 * L, -.0115 - .013 * fr, 0 * L], -1), b + h * (L - .001)[:, None] + np.stack([0 * L, -.0135 - .013 * fr, 0 * L], -1), b + h * .000 + [0, -.004, 0], b - h * .012 + [0, .004, 0]], 1)
    f.append(cascara(az, al[:, ::-1], "ala")); q = b - h * .013; f.append(cascara(az, np.stack([q + [0, -.014, 0], q + h * .002 + [0, -.006, 0], q + h * .003 + [0, .008, 0]], 1), "banda")); fin("obrero", f, barbijo("correa", "metal"))


def obrero_t():
    l = Lienzo(101); l.metal("copa", "#d8d2bf", 0, .45, .0, "#d6701a", .16).metal("ala", "#d8d2bf", 0, .45, 0., "#cf6a18", .22).lona("banda", "#2f2b26").cuero("correa", "#3a2a1e").metal("metal", "#8d8a80", .3); l.C[l.r("ala")[0]] *= .97
    def em(d, w, h, im):
        x, y, q = w * .5, h * .60, h * .19; d.ellipse([x - q, y - q, x + q, y + q], fill="#e6d9b8", outline="#a8261c", width=int(q * .10)); d.polygon(puntas(x, y - q * .22, q * .42), fill="#a8261c"); texto(d, (x, y + q * .47), "СМЕНА 3", q * .34, "#26241f")
        texto(d, (w * .22, h * .70), "НЕ СПАТЬ", h * .13, "#26241f")
    l.dibujar("copa", em, .3, .6, 0.); l.mugre("copa", .35, .7, "#3a2a1c"); i, xx, yy, w, h = l.r("copa"); g = np.random.default_rng(3)
    for _ in range(16): x, y, a = g.uniform(0, w), g.uniform(.2, .95) * h, g.uniform(-1, 1); s = (xx - x) * np.cos(a) + (yy - y) * np.sin(a); t = -(xx - x) * np.sin(a) + (yy - y) * np.cos(a); q = np.exp(-(t / .9) ** 2) * (np.abs(s) < g.uniform(8, 26)); l.C[i] *= (1 - .35 * q)[..., None]; l.alt[i] -= 1.6 * q
    sellar(l, "obrero")


# ---------------------------------------------------------------- CASCO DE ACERO
def casco_acero():
    E.atlas(copa=(0, 0, 1, .70), dentro=(0, .72, .55, .82), correa=(.57, .72, 1, .78), metal=(0, .85, .2, 1), canto=(.57, .80, 1, .84))
    az = np.linspace(-PI, PI, 57); k = np.array([-.10, -.04, .04, .14, .27, .40, .54, .68, .80, .90, .96, 1.]); A, B, d, r = craneo(az, k, .016); r = r + .012 * np.sin(np.clip(B, 0, 1) * PI) ** .8 + .003; lado = np.abs(np.sin(A)); X = MEDIO + d * r[..., None]
    baja = suave(.18, -.10, B); X[..., 1] -= baja * (.016 * lado ** 2 + .012 * (np.cos(A) < 0) * np.abs(np.cos(A))); h = uni(np.stack([np.sin(az), 0 * az, -np.cos(az)], -1))[:, None]; X = X + h * (suave(.16, -.10, B) ** 1.6 * (.014 + .012 * np.clip(np.cos(A), 0, 1)))[..., None]
    X -= d * (.006 * np.exp(-((A - .9) / .16) ** 2 - ((B - .52) / .11) ** 2))[..., None]; b = X[:, 0]; f = [cascara(az, X, "copa"), anillo(az, b, .0022, "canto", 6)]; q = b - h[:, 0] * .003; f.append(cascara(az, np.stack([q - h[:, 0] * .024 + [0, .026, 0], q - h[:, 0] * .012 + [0, .008, 0], q], 1), "dentro"))
    for a in (.62, -.62, 1.75, -1.75, 2.62, -2.62): p, n = en_cascara(X, az, a, 4); f.append(remache(p, n, .0052, "metal"))
    fin("casco_acero", f, barbijo("correa", "metal", .008))


def casco_acero_t():
    l = Lienzo(106); l.metal("copa", "#6d6c66", .20, .42, .85, "#4c5636", .30).lona("dentro", "#3a3226").cuero("correa", "#4a2e1c").metal("metal", "#77766e", .3, .4, .85).metal("canto", "#77766e", .3, .4, .85)
    def em(d, w, h, im): d.polygon(puntas(w * .5, h * .56, h * .19), fill="#a8261c"); d.polygon(puntas(w * .5, h * .56, h * .105), fill="#4c5636"); texto(d, (w * .20, h * .66), "ВЕРНУТЬ НА СКЛАД", h * .070, "#d8ccab")
    l.dibujar("copa", em, .42, .6, 0.).mugre("copa", .4, .75, "#3a2a1c"); i, xx, yy, w, h = l.r("copa"); g = np.random.default_rng(8)
    for _ in range(7): x, y, r = g.uniform(.1, .9) * w, g.uniform(.25, .8) * h, g.uniform(8, 18); q = np.exp(-(np.hypot(xx - x, yy - y) / r) ** 2); l.alt[i] -= 6 * q; l.C[i] *= (1 - .15 * q)[..., None]
    sellar(l, "casco_acero")


# ---------------------------------------------------------------- MOTOCICLISTA
def motociclista():
    E.atlas(copa=(0, 0, 1, .66), forro=(0, .68, .5, .78), correa=(.52, .68, 1, .73), goma=(.52, .75, .8, .82), vidrio=(.52, .84, .78, 1), metal=(.8, .84, 1, 1), elastico=(0, .80, .5, .86), visera=(0, .88, .5, 1))
    az = np.linspace(-PI, PI, 65); ca = np.cos(az); s = np.linspace(0, 1, 13); cara = suave(-.05, .45, ca); lo = 1.612 + .086 * cara; A, S = np.meshgrid(az, s, indexing="ij")
    # de la coronilla al borde: el borde sube en la cara y baja en orejas y nuca
    k = mezcla(-.02, 1., np.clip((S - .34) / .66, 0, 1)); d = direcciones(A, k); r0 = rayo_craneo(d, 0.); q = np.concatenate([r0[:-1]] * 3); r0 = np.concatenate([np.maximum(gaussian_filter(q, (2.5, 1.), mode="nearest"), q - .004)[len(az) - 1:2 * len(az) - 2]] * 1); r0 = np.concatenate([r0, r0[:1]]); r = r0 + .023 + .010 * np.sin(np.clip(k, 0, 1) * PI); X = MEDIO + d * r[..., None]
    b = X[:, np.searchsorted(s, .34)].copy(); H = np.stack([np.sin(az), 0 * az, -np.cos(az)], -1)
    for j in np.where(s < .34)[0]: t = 1 - s[j] / .34; X[:, j] = b + H * (-.010 * t ** 2)[..., None] if False else b - H * (.010 * t ** 2); X[:, j, 1] = b[:, 1] + (np.minimum(lo, b[:, 1] - .004) - b[:, 1]) * t
    O = np.array([0, 0, -.083])
    f = [cascara(az, X, "copa")]; e = X[:, 0]; f.append(anillo(az, e, .0050, "goma", 7)); f.append(cascara(az, np.stack([e - H * .016 + [0, .026, 0], e - H * .010 + [0, .006, 0], e - H * .002], 1), "forro"))
    # visera corta
    a = np.linspace(-1.0, 1.0, 17); i = np.array([int(np.argmin(np.abs(az - x))) for x in a]); p0 = np.stack([np.interp(a, az, X[:, 4, j]) for j in range(3)], -1); L = .036 * np.cos(a * PI / 2 / 1.02) ** .6; hh = np.stack([np.sin(a) * .5, 0 * a, -np.cos(a)], -1); t = np.linspace(0, 1, 5)
    sup = np.stack([p0 + hh * (L * q + .001)[:, None] + np.array([0, -.010 * q ** 1.5 + .002, 0]) for q in t], 1); inf = sup - [0, .0034, 0]; U = np.stack(np.meshgrid(np.linspace(0, 1, 17), t, indexing="ij"), -1); m = sup.mean((0, 1)); f += [Te.malla(sup, M.al_rect(U, "visera"), ref=m - Y_), Te.malla(inf, M.al_rect(U, "visera"), ref=m + Y_), Te.malla(np.stack([sup[:, -1], inf[:, -1]], 1), M.al_rect(U[:, :2], "visera"), ref=np.array([0, m[1], -.08]))]
    # antiparras subidas: dos vidrios con aro de goma y elástico alrededor
    j0 = 8
    def sobre(x, kk, sale): dd = direcciones(np.array([x]), np.array([kk])); y_ = np.array([np.interp(kk, k[0, 4:], X[np.argmin(np.abs(az - x)), 4:, q]) for q in range(3)]); return y_ + dd[0] * sale, dd[0]
    for l in (1, -1):
        p, n = sobre(l * .34, .36, .004); u = uni(np.cross(Y_, n)); v = np.cross(n, u); th = np.linspace(0, 2 * PI, 25); an = lambda R, z: p + (u * (np.cos(th) * R * 1.18)[:, None] + v * (np.sin(th) * R * .86)[:, None]) + n * z
        f.append(anillo(th, an(.030, .006), .0062, "goma", 7)); f.append(anillo(th, an(.0265, .013), .0032, "metal", 6)); o = an(.0265, .0135)[:-1]; f.append(Te.tapa(o, M.al_rect(np.stack([.5 + .5 * np.cos(th[:-1]), .5 - .5 * np.sin(th[:-1])], -1), "vidrio"), n))
    p, n = sobre(0., .36, .010); f.append(M.bloque(p, (np.array([1., 0, 0]), np.cross(n, [1., 0, 0]), n), np.array([.010, .005, .003]), uv="metal"))
    a = np.concatenate([np.linspace(.62, 2 * PI - .62, 41)]); a = (a + PI) % (2 * PI) - PI; C = []; N = []
    for x in a: p, n = sobre(x, .36 - .06 * (1 - np.cos(x)) / 2, .0030); C.append(p); N.append(n)
    f.append(M.cinta(np.array(C), np.array(N), .0095, "elastico", .002)); fin("motociclista", f, barbijo("correa", "metal", .0085, sale=.004))


def motociclista_t():
    l = Lienzo(111); l.metal("copa", "#b9b2a0", .06, .35, .1, "#e2d5b2", .14).lona("forro", "#3b2d25", 2).cuero("correa", "#3a2a1e").cuero("goma", "#201f20", .6).metal("metal", "#96948a", .2, .3, .9).lona("elastico", "#2c2a2a", 2).metal("visera", "#8d8a80", .05, .4, .1, "#a8261c", .15); i, xx, yy, w, h = l.r("copa"); u = (xx / w) % 1
    luz = (.82 + .3 * l.mu[i])[..., None]; sa = l.m3[i] * .75 + l.mu[i] * .45 < .92
    for c0 in (.5, 0., 1.): q = (np.abs(u - c0) < .040) & sa; l.C[i] = np.where(q[..., None], rgb("#a8261c") * luz, l.C[i]); q = (np.abs(np.abs(u - c0) - .052) < .005) & sa; l.C[i] = np.where(q[..., None], rgb("#2b3a4a") * luz, l.C[i])
    def em(d, w, h, im):
        for x in (.25, .75): r = h * .15; d.ellipse([w * x - r, h * .60 - r, w * x + r, h * .60 + r], fill="#26241f"); r *= .86; d.ellipse([w * x - r, h * .60 - r, w * x + r, h * .60 + r], fill="#e6d9b8"); texto(d, (w * x, h * .60), "13", h * .19, "#a8261c")
    l.dibujar("copa", em, .25, .45, 0.).mugre("copa", .35, .7); l.metal("vidrio", "#3c4a44", 0, .10, .0); i, xx, yy, w, h = l.r("vidrio"); l.C[i] = l.C[i] * .6 + .30 * raya((xx + yy) - w * .8, 14)[..., None] + .18 * raya((xx + yy) - w * 1.15, 6)[..., None]; l.rug[i] = .12; l.alt[i] = 0
    sellar(l, "motociclista")


# ---------------------------------------------------------------- OLLA DE SOPA
def eje_(ex, ez): G = E.giro(ex, 0, ez); return G


def olla():
    E.atlas(pared=(0, 0, 1, .42), fondo=(0, .44, .42, .86), dentro=(.44, .44, 1, .60), mango=(.44, .62, .60, .86), canto=(.62, .62, 1, .68), alambre=(.62, .70, .75, .86), fideo=(.78, .70, .9, .86))
    G = eje_(-.07, .055); c = np.array([0, 1.715, -.083]); az = np.linspace(-PI, PI, 49); R = .121; H = .098; pf = np.array([[R, 0], [R, .03], [R * .995, .06], [R * .99, .088], [R * .965, .098], [R * .92, .1035]]); s = np.stack([np.sin(az), 0 * az, -np.cos(az)], -1)
    def anil(r, y): a_ = .0025 * np.exp(-((az - 1.9) / .25) ** 2) * (y > .02) * 2; return c + (s * (r - a_)[:, None] + Y_ * y) @ G.T
    X = np.stack([anil(np.full(49, r), y) for r, y in pf], 1); f = [cascara(az, X, "pared", [1, .70, .40, .12, .04, 0])]; tp = np.stack([anil(np.full(49, r), y) for r, y in ((.111, .1035), (.108, .1015), (.05, .1005), (.0005, .1003))], 1); rr = np.array([1., .97, .45, 0]); U = np.stack([.5 - .5 * np.sin(az)[:, None] * rr, .5 + .5 * np.cos(az)[:, None] * rr], -1); f.append(Te.malla(tp, M.al_rect(U, "fondo"), True, False, c)); f.append(anillo(az, anil(np.full(49, R + .001), .0), .0034, "canto", 7))
    ins = np.stack([anil(np.full(49, R - .004), .045), anil(np.full(49, R - .003), .01), anil(np.full(49, R - .002), .0)], 1); m = cascara(az, ins, "dentro"); m["n"] = -m["n"]; f.append(K.al_derecho(m))
    for l in (1, -1):  # asas
        t = np.linspace(0, PI, 13); C = c + (np.stack([l * (R - .004 + .032 * np.sin(t) ** .7), .058 + 0 * t + .004 * np.sin(t), .036 * np.cos(t)], -1)) @ G.T; f.append(E.tubo(C, .0058, "mango", 8))
        for e in (0, -1): n = G @ np.array([l * 1., 0, 0]); f.append(E.caja(C[e] + n * .001, np.array([.0022, .011, .011]), "mango", G, .4))
    # fideo que quedó colgando
    t = np.linspace(0, 1, 14); p = c + (np.stack([R * np.sin(-.62) + 0 * t, .004 - .050 * t, -R * np.cos(-.62) - .006 * np.sin(t * PI) - .001 + 0 * t], -1)) @ G.T; p = np.concatenate([p[:1] + [[-.0, .010, .010]], p]); p[:, 0] += .004 * np.sin(np.arange(15) * .8); f.append(E.tubo(p, .0026, "fideo", 6))
    fin("olla", f, barbijo("alambre", "canto", .0022, sale=.0042, hebilla=False), .05)


def olla_t():
    l = Lienzo(116); l.metal("pared", "#3b3a3a", .25, .45, .5, "#4f7f8c", .20).metal("fondo", "#33302e", .35, .55, .5, "#4f7f8c", .42).metal("dentro", "#3b3a3a", .2, .4, .3, "#e6dfc8", .15).metal("mango", "#3b3a3a", .2, .4, .5, "#2b4650", .2).metal("canto", "#2a2928", .2, .35, .5).metal("alambre", "#8d8a80", .3).lona("fideo", "#e3cd86", .1); l.rug[l.r("pared")[0]] *= .6; l.rug[l.r("fideo")[0]] = .35
    def flor(d, x, y, r):
        for a in np.linspace(0, 2 * PI, 7)[:-1]: q = r * .52; X_, Y0 = x + np.cos(a) * r * .62, y + np.sin(a) * r * .62; d.ellipse([X_ - q, Y0 - q, X_ + q, Y0 + q], fill="#a8261c")
        d.ellipse([x - r * .34, y - r * .34, x + r * .34, y + r * .34], fill="#d9a23a")
    def em(d, w, h, im):
        d.rectangle([0, h * .86, w, h * .90], fill="#e6d9b8"); texto(d, (w * .5, h * .47), "СТОЛОВАЯ №4", h * .23, "#e6d9b8")
        for x in (.0, .125, .875, 1.): d.arc([w * x - h * .30, h * .30, w * x + h * .30, h * .85], 200, 340, fill="#33502e", width=int(h * .035)); flor(d, w * x, h * .48, h * .13); flor(d, w * x - h * .27, h * .62, h * .08); flor(d, w * x + h * .27, h * .62, h * .08)
    l.dibujar("pared", em, .25, .3, 0.); i, xx, yy, w, h = l.r("pared"); g = np.random.default_rng(12)
    for _ in range(9):  # esmalte saltado: negro con aro de óxido
        x, y, r = g.uniform(0, w), g.choice([g.uniform(.0, .18), g.uniform(.75, 1), g.uniform(.2, .8)]) * h, g.uniform(4, 11); d = np.hypot(xx - x, (yy - y)) + 5 * (l.m3[i] - .5) * 2; q = suave(r + 2.5, r + .5, d)[..., None]; l.C[i] = l.C[i] * (1 - q) + rgb("#7a4426") * q; q = suave(r, r - 2, d)[..., None]; l.C[i] = l.C[i] * (1 - q) + .07 * q; l.alt[i] -= 3 * q[..., 0]; l.rug[i] = np.maximum(l.rug[i], q[..., 0] * .8)
    i, xx, yy, w, h = l.r("fondo"); d = np.hypot(xx - w / 2, yy - h / 2) / (w / 2); q = (.75 * suave(1.0, .5, d + (l.mu[i] - .5) * .5))[..., None]; l.C[i] = l.C[i] * (1 - q) + .045 * q; l.alt[i] += 1.2 * np.sin(d * 60); sellar(l, "olla")


# ---------------------------------------------------------------- COLADOR
def colador():
    E.atlas(copa=(0, 0, 1, .60), mango=(0, .62, .5, .80), canto=(.52, .62, 1, .70), pie=(.52, .72, .75, .9))
    G = eje_(-.05, -.07); c = np.array([0, 1.712, -.083]); az = np.linspace(-PI, PI, 49); s = np.stack([np.sin(az), 0 * az, -np.cos(az)], -1); an = np.array([0, .10, .22, .36, .50, .64, .78, .90, 1.]) * PI / 2; R, H = .121, .100
    X = np.stack([c + (s * (R * np.cos(a) ** .82) + Y_ * (H * np.sin(a) ** 1.05 + .004)) @ G.T for a in an], 1); X[:, -1] = X[:, -1].mean(0); f = [cascara(az, X, "copa")]
    b = lambda r, y: c + (s * r + Y_ * y) @ G.T; f.append(cascara(az, np.stack([b(R + .010, .0012), b(R + .010, .0036), b(R - .002, .0048)], 1), "canto")); m = cascara(az, np.stack([b(R - .004, .012), b(R - .004, .002), b(R + .010, .0012)], 1), "canto"); m["n"] = -m["n"] * 0 + [0, -1., 0]; f.append(K.al_derecho(m)); f.append(anillo(az, b(R + .010, .0024), .0020, "canto", 6))
    # pie (queda arriba)
    q = az; r1 = c + (s * .040 + Y_ * (H + .010)) @ G.T; f.append(anillo(az, r1, .0026, "pie", 6))
    for a in (.5, .5 + 2.094, .5 - 2.094): v = np.array([np.sin(a), 0, -np.cos(a)]); f.append(E.tubo(np.stack([c + G @ (v * .046 + Y_ * (H * .90)), c + G @ (v * .040 + Y_ * (H + .010))]), .0032, "pie", 6))
    # mango largo, a un costado y para atrás; gancho enfrente
    v = uni(np.array([.82, .10, .57])); l_ = uni(np.cross(Y_, v)); u = np.cross(v, l_); t = np.linspace(0, 1, 9); C = c + (v * (R + .004 + .125 * t)[:, None] + Y_ * (.004 + .006 * np.sin(t * PI))[:, None]) @ G.T; w = np.interp(t, [0, .2, .7, 1], [.012, .008, .0115, .010]); N = np.tile(G @ u, (9, 1))
    f.append(K.juntar(*[E.caja((C[i] + C[i + 1]) / 2, np.array([(w[i] + w[i + 1]) / 2, .0026, np.linalg.norm(C[i + 1] - C[i]) / 2 * 1.03]), "mango", np.stack([G @ l_, G @ u, uni(C[i + 1] - C[i])], 1), .4) for i in range(8)]))
    v = -v; v[1] = 0; v = uni(v); t = np.linspace(-1, 1, 9); f.append(E.tubo(c + (v * (R + .008 + .016 * (1 - t ** 2))[:, None] + uni(np.cross(Y_, v)) * (.014 * t)[:, None] + Y_ * .003) @ G.T, .0022, "canto", 6)); fin("colador", f, (), .05)


def colador_t():
    l = Lienzo(121); l.metal("copa", "#b4b3ad", .10, .34, .9).metal("mango", "#a5a49d", .12, .36, .9).metal("canto", "#b4b3ad", .1, .34, .9).metal("pie", "#a5a49d", .1); i, xx, yy, w, h = l.r("copa"); v = yy / h
    filas = 9
    for f_ in range(filas):  # agujeros en anillos: menos cuanto más arriba, para que no se amontonen
        y0 = (.18 + .085 * f_) * h; n = max(10, int(46 * np.sin(np.clip((.18 + .085 * f_) * 1.0, 0, 1) * PI / 2))); paso = w / n; dx = ((xx + (f_ % 2) * paso / 2) % paso) - paso / 2; rx = 3.6 * min(2.2, 1 / max(.45, np.sin((.18 + .085 * f_) * PI / 2))) * .8; d = np.hypot(dx / rx, (yy - y0) / 3.8); q = suave(1.15, .85, d)[..., None]; l.C[i] = l.C[i] * (1 - q) + .02 * q; l.met[i] *= 1 - q[..., 0]; l.rug[i] = np.maximum(l.rug[i], q[..., 0]); l.alt[i] += 2.2 * raya(d - 1.35, .25) - 4 * q[..., 0]
    l.mugre("copa", .25, .8); sellar(l, "colador")


PIEZAS = {"obrero": (obrero, obrero_t), "casco_acero": (casco_acero, casco_acero_t), "motociclista": (motociclista, motociclista_t), "olla": (olla, olla_t), "colador": (colador, colador_t)}
if __name__ == "__main__":
    for q in ([x for x in sys.argv[1:] if x in PIEZAS] or PIEZAS): PIEZAS[q][0](); PIEZAS[q][1]()
