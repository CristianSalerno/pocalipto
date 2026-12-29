"""Cosas de la cabeza de la gente de las aldeas (AL-02): sombrero vaquero, vincha, moño, auriculares con micrófono y lentes de espejo.
Uso: python3 aldea_cabeza.py [vaquero vincha mono auriculares espejo]"""
import sys
import numpy as np
import cabeza_comun as K, cabeza_tela as Te, cabeza_sombrero as So, cabeza_lentes as Le
from cabeza_comun import P, suave, mezcla, uni

T = 512; MEDIO = So.MEDIO; D = So.D


def anillo(M): return np.linspace(-np.pi, np.pi, M + 1)


def caja_uv(X, r):
    """UV de una grilla dentro del rectángulo r = (u0, v0, u1, v1)"""
    a, b = np.meshgrid(np.linspace(0, 1, X.shape[0]), np.linspace(0, 1, X.shape[1]), indexing="ij"); return np.stack([mezcla(r[0], r[2], a), mezcla(r[1], r[3], b)], -1)


def esfera(c, r, uv, na=10, nb=6):
    a, b = np.meshgrid(np.linspace(0, 2 * np.pi, na + 1), np.linspace(0, np.pi, nb + 1), indexing="ij"); X = np.stack([np.cos(a) * np.sin(b), np.cos(b), np.sin(a) * np.sin(b)], -1) * np.asarray(r) + c
    return Te.malla(X, caja_uv(X, uv), True, False, np.asarray(c, float))


def rodete(c, eje, perfil, uv, na=18):
    """torno alrededor de un eje: perfil = [(radio, avance)...]"""
    eje = uni(np.asarray(eje, float)); u = uni(np.cross(eje, [0, 1., .01])); w = np.cross(eje, u); a = np.linspace(0, 2 * np.pi, na + 1); q = np.asarray(perfil, float)
    X = np.asarray(c) + (u * np.cos(a)[:, None] + w * np.sin(a)[:, None])[:, None] * q[None, :, :1] + eje * q[None, :, 1:]
    return Te.malla(X, caja_uv(X, uv), True, False, np.asarray(c) + eje * q[:, 1].mean())


def cano(C, r, uv, na=6):
    C = np.asarray(C, float); t = uni(np.gradient(C, axis=0)); N = np.tile([.13, .2, 1.], (len(C), 1)); N = uni(N - t * (N * t).sum(-1, keepdims=True)); a = np.linspace(0, 2 * np.pi, na + 1)[:-1]
    return Te.barrido(C, N, np.stack([np.cos(a), np.sin(a)], 1) * r, uv[:2], uv[2:])


def muestras(nombre, cuadros, extra=None):
    """textura chica con parches lisos: cuadros = [(u0,v0,u1,v1, claro, rug, metal, zona)] zona: 0 color1, 1 color2, 2 color3"""
    y, x = np.mgrid[0:T, 0:T] / T; fino = Te.ruido(5, 1.0); mu = Te.ruido(3, 8, 30, 70); C = np.full((T, T), .8); R = np.full((T, T), .8); M = np.zeros((T, T)); Z = np.zeros((T, T, 3)); alt = fino * .5
    for u0, v0, u1, v1, claro, rug, met, z in cuadros:
        q = (x >= u0) & (x < u1) & (y >= v0) & (y < v1); C[q] = (claro * (.93 + .10 * fino - .22 * (mu - .5)))[q]; R[q] = (rug + .15 * (mu - .5))[q]; M[q] = met
        if z: Z[..., z - 1][q] = 1
    if extra: C, alt, Z = extra(x, y, C, alt, Z, fino, mu)
    Te.guardar(nombre, C, alt, rug=R, metal=M, zonas=Z)


# ---------------------------------------------------------------- sombrero vaquero
def vaquero():
    a = anillo(32); M = len(a); d0 = So.direcciones(a, np.zeros(M)); R = MEDIO + d0 * So.rayo(d0, .0105)[:, None]; c = R.mean(0); costado = np.abs(np.sin(a)); frente = np.cos(a)
    plano = (R - c) * [1, 0, 1]; ym = R[:, 1:2]
    def altura(q): return ym + (1.842 - ym + (.010 * np.maximum(-frente, 0) - .012 * np.maximum(frente, 0))[:, None]) * q
    # copa: paredes, hombro redondeado y techo hundido
    filas = [(0., 1.0), (.20, 1.0), (.45, .975), (.68, .93), (.85, .86), (.96, .77), (1., .66)]
    X = []
    for q, k in filas:
        pellizco = 1 - .20 * suave(.45, .95, q) * np.exp(-((np.abs(a) - .62) / .30) ** 2)   # los dos dedos de adelante
        p = c * [1, 0, 1] + plano * (k * pellizco)[:, None]; p[:, 1:2] = altura(q); X.append(p)
    X = np.stack(X, 1); borde = X[:, -1]; cen = borde.mean(0)
    techo = []
    for q in (.72, .42, .0):
        p = cen + (borde - cen) * q; p[:, 1] = mezcla(cen[1], borde[:, 1], q) - .030 * np.exp(-(p[:, 0] / .020) ** 2) * suave(1.05, .55, q) - .004; techo.append(p)
    X = np.concatenate([X, np.stack(techo, 1)], 1)
    vv = np.array([.44, .36, .27, .19, .13, .09, .07, .04, .02, .005]); U = np.stack(np.broadcast_arrays((a / (2 * np.pi) + .5)[:, None], vv[None]), -1)
    partes = [Te.malla(X, U, True, False, np.array([0, 1.76, c[2]]))]
    # ala: ancha, levantada a los costados, apenas caída adelante y atrás
    q = np.array([0, .25, .5, .75, .92, 1.]); radial = uni(plano); an = .066 + .016 * np.abs(frente) ** 1.5 - .004 * costado
    def ala(y): return np.stack([R + radial * (an * t * (1 - .30 * costado ** 3 * t))[:, None] + np.stack([a * 0, .066 * costado ** 2.6 * t ** 1.7 - .012 * np.maximum(frente, 0) ** 2 * t - .006 * np.maximum(-frente, 0) ** 2 * t + y, a * 0], -1) for t in q], 1)
    uu = np.broadcast_to((a / (2 * np.pi) + .5)[:, None], (M, 6)); s, i = ala(.0018), ala(-.0018); m = s.mean((0, 1))
    dent = R - radial * .009 + [0, .006, 0]; i = np.concatenate([dent[:, None], i], 1)
    partes += [Te.malla(s, np.stack([uu, .48 + .20 * q[None].repeat(M, 0)], -1), True, False, m - [0, 1, 0]), Te.malla(i, np.stack([np.broadcast_to(uu[:, :1], (M, 7)), np.r_[.69, .70 + .18 * q][None].repeat(M, 0)], -1), True, False, m + [0, 1, 0])]
    canto = np.stack([s[:, -1], (s[:, -1] + i[:, -1]) / 2 + radial * .0018, i[:, -1]], 1); partes.append(Te.malla(canto, np.stack([uu[:, :3], np.full((M, 3), .675)], -1), True, False, m))
    # cinta roja y hebilla dorada
    F = np.stack([R + radial * e + [0, h, 0] for e, h in ((.0005, .0015), (.0030, .0025), (.0034, .0120), (.0026, .0205), (-.0020, .0215))], 1); partes.append(Te.malla(F, np.stack([uu[:, :5] * 3, np.linspace(.905, .955, 5)[None].repeat(M, 0)], -1), True, False, c + [0, .01, 0]))
    f = R[M // 2] + [0, .0115, -.0045]; W, H_ = .0150, .0105
    for w, h, z in ((W, H_, 0.), (W * .62, H_ * .55, -.0016)):
        t = np.linspace(0, 2 * np.pi, 13); o = np.stack([np.sign(np.cos(t)) * np.abs(np.cos(t)) ** .6 * w, np.sign(np.sin(t)) * np.abs(np.sin(t)) ** .6 * h], -1)
        G = np.stack([f + np.concatenate([o * k, np.full((13, 1), z + e)], 1) for k, e in ((1, .0035), (1, -.0004), (.88, -.0018), (0, -.0024))], 1); partes.append(Te.malla(G, caja_uv(G, (.05, .965, .30, .995)), True, False, f + [0, 0, .01]))
    So.cerrar("vaquero", partes, {"colores": ["#e6dfcd", "#a3231c", "#c79a3a"], "pelo": "aplastado"})
    def detalle(x, y, C, alt, Z, fino, mu):
        fieltro = y < .90; suciedad = suave(.52, .80, Te.ruido(17, 12, 40)); C = np.where(fieltro, C * (1 - .20 * suciedad), C); sudor = np.exp(-((y - .40) / .030) ** 2) * (.5 + mu); C = np.where(fieltro, C * (1 - .28 * np.clip(sudor, 0, 1)), C)
        cinta = (y > .90) & (y < .96); alt = np.where(cinta, .8 * np.sin(x * T * .9) + 1.2 * np.sin(y * T * .8), alt); Z[..., 1][cinta & ((np.abs(y - .912) < .003) | (np.abs(y - .948) < .003))] = 1; return C, alt, Z
    muestras("sombrero_vaquero", [(0, 0, 1, .90, .96, .92, 0, 0), (0, .90, 1, .96, .95, .75, 0, 1), (0, .96, 1, 1, 1., .30, .9, 2)], detalle)


# ---------------------------------------------------------------- vincha
def vincha():
    a = anillo(36); M = len(a); filas = []
    for k, e in ((-.030, .0035), (-.030, .0085), (.05, .0100), (.13, .0098), (.205, .0080), (.205, .0030)):
        d = So.direcciones(a, np.full(M, k)); filas.append(MEDIO + d * So.rayo(d, e + .0012 * np.sin(a * 5 + k * 20) * (e > .005))[:, None])
    X = np.stack(filas, 1); partes = [Te.malla(X, np.stack(np.broadcast_arrays((a / (2 * np.pi) + .5)[:, None] * 1, np.linspace(.02, .48, 6)[None]), -1), True, False, MEDIO)]
    nudo = X[0, 2] + [0, 0, .006]; partes.append(esfera(nudo, (.013, .012, .009), (.1, .55, .4, .75)))
    g = np.random.default_rng(4)
    for s, L in ((1, .115), (-1, .090)):   # las dos puntas del nudo
        t = np.linspace(0, 1, 7); C = nudo + np.stack([s * (.004 + .024 * t), -L * t ** 1.15, .010 + .018 * np.sin(t * 2.4)], -1); pf = Te.biselado(.011, .0012, .0008)
        partes.append(Te.barrido(C, np.tile([s * .35, .15, 1.], (7, 1)), pf, (.05, .78), (.55, .98), ancho=np.interp(t, [0, .3, 1], [.45, 1, 1.1])))
    So.cerrar("vincha", partes, {"colores": ["#b3271e"], "pelo": "aplastado"})
    def detalle(x, y, C, alt, Z, fino, mu): p = np.sin((x * 3 + y) * 60) * 1.1 + np.sin(y * 150) * .7; return C * (.95 + .05 * np.sin((x * 3 + y) * 60)), alt + p, Z
    muestras("sombrero_vincha", [(0, 0, 1, 1, .92, .9, 0, 0)], detalle)


# ---------------------------------------------------------------- moño
def mono():
    c = np.array([.006, 1.775, -.125]); c = D.a_nivel(c[None], .010, .010)[0]; n = D.normal(c[None])[0]; u = uni(np.array([1., -.10, -.04])); u = uni(u - n * (u @ n)); w = np.cross(n, u); partes = []
    for s in (1, -1):
        t = np.linspace(0, 1, 10); an = np.linspace(0, 2 * np.pi, 13)
        # cada oreja del moño: un globo de cinta, finito en el nudo y ancho en la punta
        r = np.interp(t, [0, .25, .6, .88, 1], [.25, .75, 1, .85, .0]); X = c + s * u * (.004 + .058 * t)[:, None, None] + w * (np.cos(an)[None] * r[:, None] * .030)[..., None] + n * (np.sin(an)[None] * (r[:, None] * .021) * (1 + .15 * np.cos(an * 3)[None]) + .010 * np.sin(t * np.pi * .8)[:, None])[..., None]
        partes.append(Te.malla(np.swapaxes(X, 0, 1), caja_uv(np.swapaxes(X, 0, 1), (.02, .02, .98, .60)), True, False, X.mean((0, 1))))
        t = np.linspace(0, 1, 6); C = c + s * u * (.004 + .030 * t)[:, None] - np.array([0, 1., 0]) * (.055 * t ** 1.2)[:, None]; C = D.a_nivel(C, .008, .013)
        partes.append(Te.barrido(C, D.normal(C), Te.biselado(.011, .0012, .0008), (.02, .65), (.60, .85), ancho=np.interp(t, [0, .3, 1], [.4, 1, 1.25])))
    partes.append(esfera(c + n * .006, (.011, .012, .011), (.7, .65, .95, .9)))
    for s in (1, -1):   # aros dorados, colgados del lóbulo
        an = np.linspace(0, 2 * np.pi, 19); o = np.array([s * .094, 1.588, -.078]); partes.append(cano(o + np.stack([s * .004 * np.cos(an), .024 * np.cos(an), .024 * np.sin(an)], -1), .0026, (.02, .90, .60, .98)))
    So.cerrar("mono", partes, {"colores": ["#e0508a", "#e0a92c"], "pelo": "entero"})
    def detalle(x, y, C, alt, Z, fino, mu): return C, alt + 1.4 * np.sin(x * 70 + 2 * np.sin(y * 9)) * (y < .62), Z
    muestras("sombrero_mono", [(0, 0, 1, .88, .95, .5, 0, 0), (0, .88, 1, 1, 1., .3, .85, 1)], detalle)


# ---------------------------------------------------------------- auriculares de radio
def auriculares():
    NEGRO, ROJO, METAL = (.02, .02, .46, .46), (.52, .02, .98, .46), (.02, .52, .46, .96); partes = []; z = -.070
    an = np.linspace(-1.38, 1.38, 17); d = np.stack([np.sin(an), np.cos(an), an * 0 + .06], -1); o = np.array([0, 1.665, z]); r = np.full(17, .16)
    for _ in range(40): r -= (D(o + d * r[:, None]) - .0205) * .7
    r = np.maximum(r, .098); C = o + d * r[:, None]; partes.append(Te.barrido(C, d, Te.biselado(.0125, .0042, .0025), NEGRO[:2], NEGRO[2:]))
    for s in (1, -1):
        p = np.array([s * .083, 1.645, z]); e = np.array([s * 1., .06, .02])
        partes.append(rodete(p, e, [(.020, .001), (.037, .000), (.041, .006), (.039, .014)], NEGRO))                                       # almohadilla
        partes.append(rodete(p, e, [(.036, .013), (.037, .022), (.031, .030), (.018, .032), (.017, .030), (0, .030)], ROJO))               # tapa roja
        t = p + e * .022; partes.append(cano([C[-1 if s > 0 else 0], t + [0, .034, 0], t + [0, .012, .001]], .0045, METAL))
    # micrófono: del lado izquierdo hasta delante de la boca
    b = np.array([-.106, 1.632, z - .012]); f = np.array([-.026, 1.583, -.196]); t = np.linspace(0, 1, 9)[:, None]; C = b * (1 - t) ** 2 + 2 * t * (1 - t) * np.array([-.108, 1.570, -.172]) + f * t ** 2; C = D.a_nivel(C, .012); partes.append(cano(C, .0026, METAL)); partes.append(esfera(C[-1], (.0135, .0105, .0105), NEGRO))
    # antena: del lado derecho para arriba, medio torcida
    b = np.array([.112, 1.668, z]); partes.append(cano([b, b + [.004, .05, .004], b + [.012, .10, .012], b + [.026, .150, .022]], .0019, METAL, 5)); partes.append(esfera(b + [.026, .152, .022], (.0052,) * 3, ROJO, 8, 5))
    So.cerrar("auriculares", partes, {"colores": ["#26262a", "#b02a20", "#9a9a98"], "pelo": "entero"})
    muestras("sombrero_auriculares", [(0, 0, .5, .5, .95, .65, 0, 0), (.5, 0, 1, .5, 1., .35, 0, 1), (0, .5, .5, 1, 1., .3, .85, 2)])


# ---------------------------------------------------------------- lentes de espejo
def espejo():
    """como los redondos pero más grandes, de aviador; el vidrio va en la misma malla con UV de 2 para arriba (así lo reconoce el material barato)"""
    salida = {}; guardar = P.guardar_pieza
    def agarrar(nombre, partes, datos): salida.update(partes=partes)
    P.guardar_pieza = Le.P.guardar_pieza = agarrar
    try: Le.lentes("espejo", .0335, 1.6365, .0272, .0240, .92, -.2010, .012, -.10, Te.biselado(.0012, .0011, .0005), 24, (.0009, .0013), .10, ["#c9a24a", "#69b9d6"], 1.6475)
    finally: P.guardar_pieza = Le.P.guardar_pieza = guardar
    arm, vid = salida["partes"]["armazon"], salida["partes"]["vidrio"]; arm["uv"] = np.clip(arm["uv"], 0, 1) * .45; x, y = np.abs(vid["v"][:, 0]), vid["v"][:, 1]
    vid["uv"] = np.stack([2.55 + .40 * np.clip((x - .006) / .056, 0, 1), .05 + .90 * np.clip((1.6605 - y) / .048, 0, 1)], -1); vid["n"] = uni(vid["n"] + np.stack([vid["v"][:, 0] * 0, (y - 1.6365) * 14, y * 0], -1))
    P.guardar_pieza("lentes_espejo", {"armazon": K.juntar(arm, vid)}, {"colores": ["#c9a24a", "#69b9d6"]})
    yy, xx = np.mgrid[0:T, 0:T] / T; v = xx > .5; q = yy + .10 * np.sin(xx * 11); C = np.full((T, T), .92); C = np.where(v, 1.0 - .35 * np.exp(-((q - .56) / .05) ** 2) + .25 * np.exp(-((q - .25) / .10) ** 2), C); Z = np.zeros((T, T, 3)); Z[..., 0] = v * suave(.62, .22, q); Z[..., 2] = v * .30 * np.exp(-((q - .25) / .10) ** 2)
    Te.guardar("lentes_espejo", C, np.zeros((T, T)), ao=np.ones((T, T)), rug=np.where(v, .12, .35), metal=np.where(v, .35, .8), zonas=Z)


TODOS = dict(vaquero=vaquero, vincha=vincha, mono=mono, auriculares=auriculares, espejo=espejo)
if __name__ == "__main__":
    for q in sys.argv[1:] or TODOS: TODOS[q]()
