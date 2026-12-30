"""Los seis pelos. Cada uno = casquete pegado a la piel (raíces y línea de nacimiento) + mechones encima.
   python3 cabeza_pelo.py [rulos corto ...]"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cabeza_comun as K
from cabeza_comun import P, suave, mezcla, uni, nacimiento, polares

D = K.dist()
DATOS = {"textura": "mechones", "corte": .5}
ABAJO = np.array([0, -1., 0])


def desde_coronilla(p):
    """hacia dónde peina el remolino: se aleja de la coronilla, pegado a la piel"""
    n = D.normal(p); d = p - K.CORONILLA; return uni(d - n * (d * n).sum(-1, keepdims=True))


def pegar(p, e, holgura=.006):
    """tira hacia la cabeza lo que se despegó más de la cuenta"""
    return -D.normal(p) * np.clip((D(p) - e - holgura) * 70, 0, 1.2)[:, None]


def tupido(v, **k): return mezcla(.70, 1, suave(.0, .012, nacimiento(v, **k)))


def tangente(d, p, n=None):
    n = D.normal(p) if n is None else n; return uni(d - n * (d * n).sum(-1, keepdims=True))


def raices(zona, r, semilla, maximo=9999):
    v, n = K.piel_densa(); o = (np.abs(v[:, 0]) > .083) & (v[:, 1] < 1.672)   # orejas no
    c = zona(v) & ~o; v, n = v[c], n[c]; i = K.poisson(v, r(v) if callable(r) else r, semilla, maximo); i = i[np.argsort(-v[i, 1])]; return v[i], n[i]


def despegar(m, solo=None, radio=.02, piso=.0015, tope=.014):
    """levanta los mechones que en alguna de las seis cabezas se meterían en la piel (nuca gorda, cuello corto)"""
    v0 = m["v"].copy(); libre = suave(.0005, .002, D(v0)); n = D.normal(v0); K.anclar_a(m, radio, solo, None)
    for _ in range(4):
        falta = np.max([np.maximum(piso - K.dist(cu, ca)(K.acomodar(m, cu, ca)), 0) for cu, ca in K.PARES], 0) * libre
        m["v"] = m["v"] + n * falta[:, None]; m["v"] = v0 + n * np.clip(((m["v"] - v0) * n).sum(-1), 0, tope)[:, None]
    print("   despegado: máximo %.1f mm" % (1000 * np.abs(m["v"] - v0).max())); return m


def cerrar(nombre, cap, mech, base, radio=.012, solo=None, W=None, extra=None, aplastado=None):
    """junta casquete y mechones, calcula el aplastado, revisa y guarda"""
    partes = [cap] if cap else []
    for m, b in zip(mech, base): m = K.anclar_a(m, radio, solo, b); partes.append(m)
    p = K.juntar(*partes) if len(partes) > 1 else partes[0]; p["formas"] = {"aplastado": K.aplastar(p["v"])}
    if aplastado: p["formas"]["aplastado"] = aplastado(p["v"], p["formas"]["aplastado"])
    if W: p["W"] = W(p["v"])
    K.revisar("pelo_" + nombre, p); P.guardar_pieza("pelo_" + nombre, {"pelo": p}, dict(DATOS, **(extra or {})))


def cubre(margen=.004, **k): return lambda p: suave(-margen, margen * 1.6, nacimiento(p, **k))


def rulo(raiz, n, g, largo, ancho, radio, vueltas, dir0, campo, piso, seg=8, alto=.32, tono=None, sombra=.4, afuera=.6, pelos=None, lados=2, techo=None):
    """un mechón enroscado: camino que cae + hélice que crece hacia la punta"""
    M = len(raiz); C = K.crecer(raiz - n * .001, dir0, largo, seg, campo, piso, .55, D, techo); t = np.linspace(0, 1, seg + 1)[None]; T = uni(np.gradient(C, axis=1)); N = D.normal(C); N = uni(N - T * (N * T).sum(-1, keepdims=True)); B = np.cross(T, N)
    f = g.random(M)[:, None] * 2 * np.pi + np.where(g.random(M) < .5, -1, 1)[:, None] * vueltas[:, None] * 2 * np.pi * t; r = radio[:, None] * suave(0, .45, t); s = np.sin(f)[..., None]; c = np.cos(f)[..., None]; X = C + (B * c + N * (s * .8 + .8)) * r[..., None]
    X[:, 1:] = D.a_nivel(X[:, 1:], np.broadcast_to(.002 + .003 * t[:, 1:], X[:, 1:].shape[:2]), None, 2); NN = uni(N * afuera + (B * c + N * s) * (1 - afuera))
    w = ancho[:, None] * np.interp(t[0], [0, .15, .6, 1], [.65, 1, .95, .5])[None]
    return K.tiras(X, NN, w, alto, g.integers(0, 8, M), tono, sombra, lados, pelos=pelos)


# ---------------------------------------------------------------- rulos
def rulos():
    g = np.random.default_rng(4); zona = lambda v: nacimiento(v, frente=1.733, nuca=1.560) > .005
    cap = K.casquete(cubre(frente=1.733, nuca=1.556), .0015, tono=.6, nivel=1); mech = []; base = []
    for capa, (r, M) in enumerate([(.0195, 999), (.0190, 999)]):
        v, n = raices(zona, r, 7 + capa); M = len(v); arriba = suave(1.67, 1.75, v[:, 1]); largo = mezcla(.036, .060, arriba) * g.uniform(.75, 1.25, M) * (1 if capa else .85)
        borde = suave(.0, .03, nacimiento(v, frente=1.733, nuca=1.56)); r0 = desde_coronilla(v); lado = np.cross(n, r0); d0 = uni(n * (.9 if capa else .35) + r0 * .7 + lado * g.normal(0, .5, M)[:, None])
        giro = g.normal(0, .5, M)[:, None]
        def campo(p, t, giro=giro, M=M): q = desde_coronilla(p); return q + np.cross(D.normal(p), q) * giro + ABAJO * .35 + D.normal(p) * (.25 - t * .3)
        e = (.004 + .013 * capa * mezcla(.35, 1, borde)) * g.uniform(.7, 1.3, M); piso = lambda t, e=e: e * min(1, t * 2.5) + .001
        mech.append(rulo(v, n, g, largo, g.uniform(.018, .027, M), g.uniform(.005, .0095, M), g.uniform(.6, 1.2, M), d0, campo, piso, 6, .38, g.uniform(.72, 1.12, M) * (1 if capa else .75), pelos=tupido(v, frente=1.733, nuca=1.560), lados=1 + capa)); base.append(None)
    cerrar("rulos", cap, mech, base, .016)


# ---------------------------------------------------------------- corto
def corto():
    """de peluquería barata: abajo una base de pelito ralo; costados y nuca acostados y puntiagudos; arriba más largo, disparejo, con remolino"""
    g = np.random.default_rng(9); k = dict(frente=1.732, nuca=1.560); zona = lambda v: nacimiento(v, **k)
    cap = K.casquete(lambda p: mezcla(0, 1, suave(-.013, .012, zona(p))), .0010, tono=.85, nivel=1); mech = []
    lado = np.array([.55, 0, -.25])
    def grupo(donde, r, semilla, largo, ancho, e, saca, seg, lados, alto, caos, pelos, forma):
        v, n = raices(donde, r, semilla); M = len(v); L = largo(v) * g.uniform(.75, 1.25, M); remolino = np.exp(-(np.linalg.norm(v - K.CORONILLA, axis=1) / .022) ** 2); r0 = desde_coronilla(v); torcido = g.normal(0, caos, (M, 3)); ee = e(v) * g.uniform(.5, 1.5, M)
        def campo(p, t): a = suave(1.70, 1.75, p[:, 1])[:, None]; return desde_coronilla(p) + lado * a * .7 + torcido + ABAJO * .25
        C = K.crecer(v - n * .0008, uni(r0 + n * (saca + .35 * remolino)[:, None] + torcido * .6), L, seg, campo, lambda t: ee * min(1, t * 1.8) + .0009, .5, D, lambda t, p: ee * 1.3 + .0016 + .006 * remolino * t)
        w = ancho(v) * g.uniform(.8, 1.25, M); mech.append(K.tiras(C, D.normal(C), w[:, None] * np.interp(np.linspace(0, 1, seg + 1), [0, .35, .7, 1], forma), alto, g.integers(0, 8, M), g.uniform(.8, 1.12, M), .85, lados, v0=.52, raiz_a=.80, pelos=pelos(v)))
    arriba = lambda v: suave(1.70, 1.745, v[:, 1])
    # costados, nuca y todo el borde: finos, tumbados, terminados en punta
    grupo(lambda v: (zona(v) > .001) & (arriba(v) < .75), lambda v: mezcla(.0050, .0098, suave(.002, .016, zona(v))), 3, lambda v: mezcla(.015, .025, suave(0, .02, zona(v))), lambda v: mezcla(.0034, .0100, suave(0, .020, zona(v))), lambda v: mezcla(.0004, .0016, suave(0, .02, zona(v))), .22, 2, 1, .10, .16, lambda v: mezcla(.92, .97, suave(0, .012, zona(v))), [.9, 1, .7, .10])
    # arriba
    grupo(lambda v: (zona(v) > .002) & (arriba(v) >= .35), lambda v: mezcla(.0072, .0140, suave(.002, .018, zona(v))), 4, lambda v: mezcla(.026, .036, arriba(v)), lambda v: mezcla(.0048, .0165, suave(.003, .024, zona(v))), lambda v: .0065 * arriba(v) + .0015, .5, 3, 2, .20, .24, lambda v: mezcla(.92, 1, suave(.003, .015, zona(v))), [.8, 1, .75, .14])
    cerrar("corto", cap, mech, [None] * 2, .010)


# ---------------------------------------------------------------- rapado
def rapado():
    k = dict(frente=1.735, nuca=1.557); c = cubre(.006, **k); capas = []
    for i, (alto, resta, tono) in enumerate([(.0006, .06, .9), (.0016, .36, 1.05), (.0026, .62, 1.2)]):
        q = K.casquete(lambda p: c(p) * (1 - resta), alto, tono=tono, nivel=1); q["uv"] = q["uv"] * [2.5, 5.]; capas.append(q)
    p = K.juntar(*capas); p["formas"] = {"aplastado": p["v"].copy()}; K.revisar("pelo_rapado", p); P.guardar_pieza("pelo_rapado", {"pelo": p}, {"textura": "rapado", "corte": .5})


# ---------------------------------------------------------------- melena
def melena(nombre="melena", bajo=0., inflado=0., separar=None):
    """larga y grasosa: raya al medio (corrida), mechones pesados pegados a la cabeza que caen hasta la base del cuello"""
    g = np.random.default_rng(21); k = dict(frente=1.742, nuca=1.565, patilla=1.668); raya = .006
    cap = K.casquete(lambda p: np.maximum(cubre(**k)(p), .62 * suave(-.004, .016, nacimiento(p, frente=1.735, nuca=1.560, patilla=1.640))), .0012, tono=.7, nivel=1); mech = []; base = []
    def peinado(p):
        s = np.where(p[..., 0] >= raya, 1., -1.); z = p[..., 2]; f = suave(-.10, -.17, z); a = suave(1.70, 1.76, p[..., 1]); sien = suave(1.755, 1.690, p[..., 1]) * suave(-.045, -.085, z)
        return np.stack([s * mezcla(.12, 1., a), -mezcla(1., .35, a) * (1 - .55 * sien), mezcla(.10, .55, f) + .25 * suave(1.60, 1.70, p[..., 1]) + .75 * sien], -1)
    def oreja(p):
        """(cuánto molesta la oreja acá, hacia dónde rodearla: por arriba y para atrás)"""
        y, z = (p[:, 1] - 1.643) / .040, (p[:, 2] + .074) / .034; r = np.hypot(y, z); s = suave(1.75, 1.15, r) * suave(.050, .062, np.abs(p[:, 0])) * suave(1.25, .8, z) * suave(-.9, -.3, y + z)
        return s[:, None], np.stack([y * 0, -z / .034 * .034 + y * .9 * (r < 1.2), y + z * .9 * (r < 1.2)], -1) / np.maximum(r, .3)[:, None]
    def rodear(p, q): s, d = oreja(p); return uni(q) * (1 - s) + tangente(d, p) * s * 1.6
    for capa, (r, gr) in enumerate([(.0235, .002), (.0205, .0045)]):
        v, n = raices(lambda v: (nacimiento(v, **k) > .002) & ((v[:, 1] > 1.684) | (v[:, 2] > -.040)) & ((v[:, 1] > (1.60 if capa == 0 else 1.69))), r, 31 + capa); M = len(v); s = np.where(v[:, 0] >= raya, 1., -1.)
        fin = g.normal(1.475 - bajo, .022, M) + .02 * capa + .035 * suave(-.09, -.13, v[:, 2]); largo = np.clip(v[:, 1] - fin + np.abs(.085 - np.abs(v[:, 0])) * .55, .05, .34 + bajo)
        d0 = uni(tangente(peinado(v), v, n) + n * .15); onda = g.normal(0, .10, (M, 3)); fase = g.random(M) * 6
        def campo(p, t, onda=onda, fase=fase, e=gr): q = peinado(p); libre = suave(1.665, 1.62, p[:, 1])[:, None]; w = np.sin(t * 7 + fase)[:, None] * .10; return (tangente(rodear(p, q), p) + pegar(p, e, .004)) * (1 - libre) + (ABAJO + onda + np.stack([w[:, 0], w[:, 0] * 0, w[:, 0]], -1) - D.normal(p) * [.45, 0, .45]) * libre
        e = (gr + inflado) * g.uniform(.6, 1.4, M); C = K.crecer(v - n * .001, d0, largo, 10, campo, lambda t: e * min(1, t * 4) + .0025, .30, D, lambda t, p: e + mezcla(.05, .0065, suave(1.655, 1.69, p[:, 1]))); t = np.linspace(0, 1, 11)
        mech.append(K.tiras(C, D.normal(C), g.uniform(.027, .038, M)[:, None] * np.interp(t, [0, .12, .6, 1], [.7, 1, .85, .4]), .20, g.integers(0, 8, M), g.uniform(.7, 1.15, M) * (.8 if capa == 0 else 1), .85, 1 + capa, raiz_a=.72)); base.append(None)
    mech = [(separar or despegar)(m) for m in mech]
    cerrar(nombre, cap, mech, base, .02)


# ---------------------------------------------------------------- coleta
def coleta():
    g = np.random.default_rng(13); k = dict(frente=1.740, nuca=1.560, patilla=1.645); nudo = np.array([0, 1.690, .030]); mech = []; base = []
    cap = K.casquete(cubre(.007, **k), .0015, tono=.7, nivel=1)
    v, n = raices(lambda v: nacimiento(v, **k) > .002, lambda v: np.where(nacimiento(v, **k) < .016, .0125, .0205), 5); M = len(v); L = np.linalg.norm(v - nudo, axis=1) * 1.13
    def campo(p, t): return tangente(nudo - p, p)
    e = g.uniform(.0016, .0045, M); C = K.crecer(v - n * .001, tangente(nudo - v, v, n) + n * .22, L, 6, campo, lambda t: e * min(1, t * 4) + .0012, .25, D, lambda t, p: e + .0025)
    t = np.linspace(0, 1, 7)[None, :, None]; C = C + (nudo + g.normal(0, .005, (M, 1, 3)) - C[:, -1:]) * suave(.55, 1, t); C[:, 1:] = D.a_nivel(C[:, 1:], np.full((M, 6), .0022), e[:, None] + np.array([[.002, .002, .002, .003, .006, .03]]), 3)
    mech.append(K.tiras(C, D.normal(C), g.uniform(.015, .022, M)[:, None] * np.interp(t[0, :, 0], [0, .15, .6, 1], [.8, 1, .8, .45]), .16, g.integers(0, 8, M), g.uniform(.78, 1.12, M), .65, v1=.86, raiz_a=.9)); base.append(None)
    # la cola: sale del nudo, sube apenas y cae
    M = 34; a = g.random(M) * 2 * np.pi; r = np.sqrt(g.random(M)) * .011; ra = nudo + np.stack([np.cos(a) * r, np.sin(a) * r, np.full(M, .002)], -1); S = 8; T = np.linspace(0, 1, S + 1)[None]
    largo = g.uniform(.10, .165, M)[:, None]; ab = np.interp(T[0], [0, .25, .6, 1], [1, 1.7, 1.6, .7])[None]; X = np.stack([ra[:, :1] * ab + g.normal(0, .006, (M, 1)) * T ** 2 + .006 * T ** 2, nudo[1] + (ra[:, 1:2] - nudo[1]) * ab * (1 - T * .6) + largo * (.16 * T - 1.08 * T ** 2 + .1 * T ** 3), nudo[2] + largo * (.52 * T ** .7 - .33 * T ** 2) + np.sin(a)[:, None] * r[:, None] * ab * .7], -1)
    X[:, 1:] = D.a_nivel(X[:, 1:], np.full((M, S), .004), None, 2); eje = X.mean(0, keepdims=True); N = uni(X - eje + np.array([0, .002, .004])); cola = K.tiras(X, N, g.uniform(.012, .019, M)[:, None] * np.interp(T[0], [0, .2, .7, 1], [.55, 1, .9, .35]), .22, g.integers(0, 8, M), g.uniform(.7, 1.15, M), .5)
    mech.append(cola); base.append(np.tile(np.array([0, 1.690, .02]), (len(cola["v"]), 1)))
    # la gomita
    na, nb = 16, 6; A, Bb = np.meshgrid(np.arange(na + 1) / na * 2 * np.pi, np.arange(nb + 1) / nb * 2 * np.pi, indexing="ij"); eje2 = uni(np.array([0, .25, 1.])); u = np.array([1., 0, 0]); w = np.cross(eje2, u); R = .0125; q = .0042
    ce = nudo + eje2 * .006; ra = u * np.cos(A)[..., None] + w * np.sin(A)[..., None]; nn = ra * np.cos(Bb)[..., None] + eje2 * np.sin(Bb)[..., None]; pv = ce + ra * R + nn * q; i = np.arange((na + 1) * (nb + 1)).reshape(na + 1, nb + 1); tr = np.concatenate([np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:]], -1).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 3)])
    go = K.al_derecho(dict(v=pv.reshape(-1, 3), n=nn.reshape(-1, 3), uv=np.stack([A * 2, Bb / 40 + .1], -1).reshape(-1, 2), col=np.tile([.3, .3, .3, 1.], (pv.size // 3, 1)), tri=tr)); mech.append(go); base.append(np.tile(np.array([0, 1.690, .02]), (len(go["v"]), 1)))
    # pelitos sueltos: frente, sienes y nuca
    v, n = raices(lambda v: (np.abs(nacimiento(v, **k)) < .004) & (v[:, 2] > -.145) & ~((np.abs(v[:, 0]) > .06) & (v[:, 2] > -.115) & (v[:, 2] < -.03) & (v[:, 1] < 1.72)), .0165, 8); M = len(v); C = K.crecer(v - n * .0008, uni(n * .22 + tangente(nudo - v, v, n) * .8 + g.normal(0, .25, (M, 3))), g.uniform(.020, .040, M), 5, lambda p, t: ABAJO * .9 + D.normal(p) * .12 + desde_coronilla(p) * .3, lambda t: .0010 + .0025 * t, .6, D)
    mech.append(K.tiras(C, D.normal(C), g.uniform(.0028, .0050, M)[:, None] * np.array([.9, 1, .9, .7, .45, .12]), .1, g.integers(0, 8, M), None, .8, 1, v0=.52, pelos=np.full(M, .95))); base.append(None)
    # debajo de un gorro la cola no se aplasta: baja entera, con la gomita, y sale por debajo del borde
    antes = len(cap["v"]) + len(mech[0]["v"]); cuantos = len(mech[1]["v"]) + len(mech[2]["v"]); q = nudo + np.array([0, -.036, 0])
    for _ in range(4): q = q + D.normal(q[None])[0] * (.001 - D(q[None])[0])
    def aplastado(v, a): a = a.copy(); a[antes:antes + cuantos] = v[antes:antes + cuantos] + (q - nudo); return a
    cerrar("coleta", cap, mech, base, .012, aplastado=aplastado)


# ---------------------------------------------------------------- costados
def costados():
    """pelado arriba: corona de pelo descuidado a los lados y atrás, y cuatro pelos locos arriba"""
    g = np.random.default_rng(17); k = dict(frente=1.80, nuca=1.560)
    def borde(p): z = p[..., 2]; return np.interp(z, [-.13, -.11, -.05, .0, .03], [1.690, 1.712, 1.722, 1.722, 1.715]) + .0055 * np.sin(z * 115 + 1) + .0035 * np.sin(z * 260) + .0055 * np.sin(p[..., 0] * 95 + .6) + .003 * np.sin(p[..., 0] * 210) - p[..., 1]
    d = lambda p: np.minimum(np.where(p[..., 2] > -.119, 1, -1) * .02 + (p[..., 2] + .117 + .004 * np.sin(p[..., 1] * 330)) * .6, np.minimum(borde(p), nacimiento(p, **k)))
    sobre_oreja = lambda v: (np.abs(v[:, 0]) > .06) & (v[:, 1] < 1.694) & (v[:, 2] > -.125) & (v[:, 2] < -.036)   # ahí solo pelo fino: uno grueso se treparía a la oreja
    cap = K.casquete(lambda p: suave(-.016, .024, d(p)) * suave(-.004, .008, nacimiento(p, **k)), .0012, tono=.8, nivel=1); v, n = raices(lambda v: (d(v) > .008) & ~sobre_oreja(v), lambda v: mezcla(.0105, .0138, suave(.008, .024, d(v))), 5); M = len(v); hondo = suave(.004, .028, d(v)); alt = suave(1.60, 1.70, v[:, 1])
    atras = np.array([0, -.75, .55]); gi = g.normal(0, .35, (M, 3)); campo = lambda p, t: tangente(atras + gi, p) + D.normal(p) * .15 + ABAJO * .15
    largo = mezcla(.020, .036, alt) * g.uniform(.75, 1.3, M); e = mezcla(.002, .0105, hondo * alt) * g.uniform(.6, 1.4, M)
    mech = [rulo(v, n, g, largo, g.uniform(.8, 1.25, M) * mezcla(.0065, .0150, hondo), g.uniform(.001, .004, M), g.uniform(.3, .8, M), uni(n * .25 + tangente(atras, v, n) + g.normal(0, .2, (M, 3))), campo, lambda t: e * min(1, t * 2) + .001, 5, .26, g.uniform(.75, 1.15, M), .55, .8, pelos=mezcla(.86, 1, hondo), techo=lambda t, p: e * 1.2 + .002)]
    # los pocos que quedan arriba: largos, finitos, peinados de costado contra la calva
    v, n = raices(lambda v: (v[:, 1] > 1.752) & (v[:, 0] > .012) & (v[:, 2] > -.13) & (v[:, 2] < .0), .0095, 3, 15); M = len(v); gi3 = g.normal(0, .22, (M, 3)); C = K.crecer(v - n * .0006, tangente(np.array([-1., .2, .3]) + gi3, v, n), g.uniform(.045, .085, M), 7, lambda p, t: tangente(np.array([-1., 0, .35]) + gi3 * (1 + t), p), lambda t: .0007 + .0012 * t * g.random(M), .6, D, lambda t, p: np.full(M, .0024))
    mech.append(K.tiras(C, D.normal(C), g.uniform(.0016, .0026, M)[:, None] * np.array([.8, 1, 1, 1, .9, .7, .5, .2]), .1, g.integers(0, 8, M), None, .9, 1, v0=.52, v1=.85, pelos=np.full(M, 1.3)))
    # la frontera con la calva: pelitos finos sueltos, cada vez menos, que se abren hacia arriba y atrás
    v, n = raices(lambda v: (d(v) > -.013) & ((d(v) < .012) | sobre_oreja(v)) & (nacimiento(v, **k) > .003) & (v[:, 1] > np.where((np.abs(v[:, 0]) > .06) & (v[:, 2] < -.02), 1.688, 1.668)), lambda v: mezcla(.0110, .0044, suave(-.012, .006, d(v))), 9); M = len(v); gi2 = g.normal(0, .45, (M, 3)); C = K.crecer(v - n * .0008, uni(n * .35 + tangente(np.array([0, -.1, .8]) + gi2, v, n)), g.uniform(.014, .032, M) * mezcla(1, .6, sobre_oreja(v) * 1.), 4, lambda p, t: tangente(np.array([0, -.35, .7]) + gi2, p), lambda t: .0008 + .003 * t * g.random(M), .6, D, lambda t, p: np.full(M, .0045))
    mech.append(K.tiras(C, D.normal(C), g.uniform(.0022, .0044, M)[:, None] * np.array([.9, 1, .8, .5, .12]) * mezcla(1, 1.7, sobre_oreja(v) * 1.)[:, None], .1, g.integers(0, 8, M), g.uniform(.85, 1.1, M), .95, 1, v0=.52, raiz_a=.85, pelos=mezcla(.85, .95, suave(-.012, .008, d(v))))); cerrar("costados", cap, mech, [None] * 3, .012)


TODOS = dict(rulos=rulos, corto=corto, rapado=rapado, melena=melena, coleta=coleta, costados=costados)
if __name__ == "__main__":
    for q in sys.argv[1:] or TODOS: TODOS[q]()
