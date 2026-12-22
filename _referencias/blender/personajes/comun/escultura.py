"""Pinceles de escultura con numpy. La malla se trabaja subdividida (unos 53 mil vértices)."""
import numpy as np
from malla_base import suavizar, normales, rot


def escalon(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Barro:
    def __init__(s, v, caras, M, zonas):
        s.v = v; s.c = caras; s.M = M; s.z = zonas  # zonas: peso por hueso de cada vértice

    def zona(s, *huesos):
        return np.clip(sum(s.z[h] for h in huesos), 0, 1)

    def n(s):
        return normales(s.v, s.c)

    def suave(s, veces, mascara=None, k=.5):
        s.v = suavizar(s.M, s.v, veces, mascara, k)

    def alisar_mascara(s, m, veces=6):
        for _ in range(veces): m = s.M @ m
        return m

    def globo(s, centro, radio, mascara=None, k=.02, giro=None, dos=False, fuerza=1.0):
        """Volumen redondo de grasa: lo que queda adentro del elipsoide sale hasta su superficie,
        con unión blanda de radio k (metros)."""
        c = np.array(centro, float); r = np.array(radio, float)
        d = s.v - c
        R = np.eye(3) if giro is None else giro
        u = d @ R
        l = np.linalg.norm(u, axis=1) + 1e-9
        dirl = u / l[:, None]
        re = 1 / np.linalg.norm(dirl / r, axis=1)
        h = np.clip(.5 + .5 * (l - re) / k, 0, 1)
        nl = re * (1 - h) + l * h + k * h * (1 - h)
        nl = np.where(l > re + k, l, nl)
        f = (nl - l) * fuerza
        if mascara is not None: f = f * mascara
        s.v = s.v + d / l[:, None] * f[:, None]
        if dos:
            s.globo((-c[0], c[1], c[2]), radio, mascara, k,
                    None if giro is None else np.diag([-1, 1, 1]) @ giro @ np.diag([-1, 1, 1]), False, fuerza)

    def bulto(s, centro, radio, alto, dirr=None, mascara=None, dos=False):
        """Sube (o hunde si alto<0) la superficie con una campana."""
        c = np.array(centro, float)
        g = np.exp(-(((s.v - c) / np.array(radio)) ** 2).sum(1))
        if mascara is not None: g = g * mascara
        D = s.n() if dirr is None else np.array(dirr, float)[None]
        s.v = s.v + D * (g * alto)[:, None]
        if dos:
            s.bulto((-c[0], c[1], c[2]), radio, alto,
                    None if dirr is None else (-dirr[0], dirr[1], dirr[2]), mascara, False)

    def pegar(s, puntos, mascara=None):
        """Lleva cada punto de una línea al vértice más cercano de la superficie."""
        sel = np.arange(len(s.v)) if mascara is None else np.where(mascara > .4)[0]
        return np.array([s.v[sel[np.argmin(((s.v[sel] - p) ** 2).sum(1))]] for p in np.array(puntos, float)])

    def linea(s, puntos, sub=14):
        p = np.array(puntos, float); r = []
        P = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
        for i in range(1, len(P) - 2):
            for t in np.linspace(0, 1, sub, endpoint=False):
                a, b, c, d = P[i - 1:i + 3]
                r.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
        r.append(p[-1]); return np.array(r)

    def _dist(s, puntos, radio):
        q = s.linea(puntos)
        cerca = np.where(((s.v[:, None] - q[None, ::6]) ** 2).sum(2).min(1) < (radio * 1.5) ** 2)[0]
        d = np.full(len(s.v), 9.); t = np.zeros(len(s.v))
        D = np.linalg.norm(s.v[cerca][:, None] - q[None], axis=2)
        d[cerca] = D.min(1); t[cerca] = D.argmin(1) / (len(q) - 1)
        return d, t

    def pliegue(s, puntos, hondo=.006, ancho=.006, labio=.004, mascara=None, dos=False, puntas=.15, pegar=True):
        """Arruga de piel: surco angosto con los dos lados apenas hinchados. Se afina en las puntas."""
        for esp in ((1, -1) if dos else (1,)):
            p = np.array(puntos, float) * [esp, 1, 1]
            if pegar: p = s.pegar(p, mascara)
            d, t = s._dist(p, ancho * 5)
            punta = escalon(t, 0, puntas) * escalon(1 - t, 0, puntas) if puntas > 0 else 1
            f = (-hondo * np.exp(-(d / ancho) ** 2) + labio * np.exp(-((d - ancho * 2.1) / (ancho * 1.3)) ** 2)) * punta
            if mascara is not None: f = f * mascara
            s.v = s.v + s.n() * f[:, None]

    def cordon(s, puntos, alto=.004, ancho=.008, mascara=None, dos=False, puntas=.2, pegar=True):
        """Relieve alargado: huesos, tendones, venas."""
        for esp in ((1, -1) if dos else (1,)):
            p = np.array(puntos, float) * [esp, 1, 1]
            if pegar: p = s.pegar(p, mascara)
            d, t = s._dist(p, ancho * 3)
            punta = escalon(t, 0, puntas) * escalon(1 - t, 0, puntas) if puntas > 0 else 1
            f = alto * np.exp(-(d / ancho) ** 2) * punta
            if mascara is not None: f = f * mascara
            s.v = s.v + s.n() * f[:, None]

    def grosor(s, a, b, perfil, mascara, prof=1.0):
        """Escala alrededor del eje a-b. perfil: [(t, factor), ...] a lo largo del eje."""
        a, b = np.array(a, float), np.array(b, float)
        e = b - a; L = np.linalg.norm(e); e = e / L
        t = ((s.v - a) @ e) / L
        ts, fs = zip(*perfil)
        f = 1 + (np.interp(t, ts, fs) - 1) * mascara
        cen = a + np.outer(t * L, e)
        s.v = cen + (s.v - cen) * f[:, None]

    def doblar(s, art, y0, y1, grados, z=0.0, solo=None):
        """Encorva: gira hacia adelante, de a poco, lo que está entre y0 e y1; lo de arriba acompaña.
        También mueve las articulaciones."""
        pasos = 24; ys = np.linspace(y0, y1, pasos)
        ang = np.radians(grados) / pasos
        def f(p):
            p = p.copy(); y_orig = p[:, 1].copy()
            c = np.array([0, y0, z]); 
            R = np.eye(3); cen = np.array([0, y0, z]); acum = []
            for i in range(pasos):
                acum.append((R.copy(), cen.copy()))
                cen = cen + R @ np.array([0, (y1 - y0) / pasos, 0]); R = rot((1, 0, 0), -ang) @ R
            acum.append((R, cen))
            i = np.clip(((y_orig - y0) / (y1 - y0)) * pasos, 0, pasos); fr = i - np.floor(i)
            q = p.copy(); b0 = np.floor(i).astype(int)
            for k in np.unique(b0):
                for kk, w in ((k, 1 - fr), (min(k + 1, pasos), fr)):
                    sel = b0 == k; R, cn = acum[kk]; yb = y0 + (y1 - y0) * kk / pasos
                    x = (cn + (p[sel] - [0, yb, z]) @ R.T) * w[sel][:, None]
                    q[sel] = x if kk == k and w is not fr else q[sel] + x
            q[y_orig <= y0] = p[y_orig <= y0]; p = q
            return p
        s.v = f(s.v)
        if hasattr(s, 'ayudas'): s.ayudas = f(s.ayudas)
        ks = list(art); q = f(np.array([art[k] for k in ks]))
        for k, x in zip(ks, q): art[k] = x

    def ancho(s, alturas, mascara, eje=0, centro=0.0):
        """Escala el ancho (eje 0) o el fondo (eje 2) según la altura, con curva suave."""
        ys, fs = zip(*sorted(alturas)); from scipy.interpolate import PchipInterpolator as I
        f = I(ys, fs)(np.clip(s.v[:, 1], ys[0], ys[-1]))
        s.v[:, eje] = centro + (s.v[:, eje] - centro) * (1 + (f - 1) * mascara)

    def contorno(s, medidas, mascara, eje=0, lado=0, fuerza=1.0):
        """Lleva la silueta a medidas dadas: [(altura, medio ancho en metros)]. Mide la malla y corrige.
        eje 0 = ancho; eje 2 con lado -1 = adelante, +1 = atrás."""
        from scipy.interpolate import PchipInterpolator as I
        from scipy.ndimage import gaussian_filter1d as G
        ys, ms = zip(*sorted(medidas)); g = np.linspace(ys[0], ys[-1], 60); dy = (g[1] - g[0]) * 1.2
        ok = mascara > .6; x = s.v[:, eje] if lado else np.abs(s.v[:, 0])
        x = x * (lado or 1)
        real = np.array([x[ok & (np.abs(s.v[:, 1] - h) < dy)].max() for h in g])
        f = G(I(ys, ms)(g) / np.maximum(real, .02), 1.5)
        f = np.interp(s.v[:, 1], g, f)
        borde = escalon(s.v[:, 1], ys[0], ys[0] + .05) * (1 - escalon(s.v[:, 1], ys[-1] - .05, ys[-1]))
        w = mascara * borde * fuerza
        if lado: w = w * escalon(s.v[:, eje] * lado, 0, .03)
        s.v[:, eje] *= 1 + (f - 1) * w
