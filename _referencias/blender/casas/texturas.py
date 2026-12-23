# TEXTURAS DE LAS CASAS SOVIÉTICAS (23/12/2026): todas propias, hechas con ruido (nada de internet).
#   python3 _referencias/blender/casas/texturas.py <repo>
# Guarda assets/casas/texturas/<nombre>.jpg y <nombre>_relieve.jpg. Las de pintura van claras: el color lo pone el juego.
import importlib.util
import os
import sys

import numpy as np

REPO = sys.argv[1] if len(sys.argv) > 1 else os.getcwd()
sys.argv = [sys.argv[0], REPO]
e = importlib.util.spec_from_file_location("tx", os.path.join(REPO, "_referencias/blender/energia/texturas.py"))
tx = importlib.util.module_from_spec(e)
e.loader.exec_module(tx)
tx.SALIDA = os.path.join(REPO, "assets", "casas", "texturas")
os.makedirs(tx.SALIDA, exist_ok=True)
ruido, paso, mezcla, C, chorrear, relieve, guardar = tx.ruido, tx.paso, tx.mezcla, tx.C, tx.chorrear, tx.relieve, tx.guardar
N = 512
Y, X = np.mgrid[0:N, 0:N] / float(N)


def k(a):
    return a[..., None]


def fin(nombre, col, alto, fuerza):
    guardar(nombre + ".jpg", col, 88)
    guardar(nombre + "_relieve.jpg", relieve(alto, fuerza), 88)


def tabla():
    """Tablas horizontales pintadas: 8 por textura (2 m) -> 25 cm. La pintura salta y asoma madera gris."""
    n = 8
    f = (Y * n) % 1.0
    fila = np.floor(Y * n).astype(int)
    veta = ruido(N, 1.2, 3, ax=9, ay=0.5)
    g = ruido(N, 1.9, 5)
    fino = ruido(N, 0.8, 6, ax=4, ay=0.6)
    r = np.random.default_rng(7)
    tono = (r.random(n) * 0.12)[fila]
    junta = paso(0.0, 0.05, f) * (1 - paso(0.95, 1.0, f))
    corte = np.zeros((N, N))
    for i in range(n):
        x = r.random()
        corte = np.maximum(corte, ((np.abs(X - x) < 0.0035) & (fila == i)) * 1.0)
    pel = paso(0.70, 0.76, g * 0.55 + veta * 0.30 + (1 - junta) * 0.10 + fino * 0.12)
    pintura = np.ones((N, N, 3)) * 0.93 * k(0.86 + 0.13 * veta + tono - 0.06)
    pintura = mezcla(pintura, pintura * C("b8a184"), chorrear(1 - junta, 30, 0.93) * 0.35)
    madera = mezcla(C("6f6353"), C("9b8d78"), veta)
    col = mezcla(pintura, madera, pel)
    col = col * k(0.45 + 0.55 * junta) * k(1 - corte * 0.55)
    alto = (1 - (f - 0.1) * 0.35) * junta - pel * 0.10 + veta * 0.06 - corte * 0.5
    fin("tabla", col, alto, 2.2)


def tronco():
    """Troncos: 7 por textura (2 m)."""
    n = 7
    f = (Y * n) % 1.0
    fila = np.floor(Y * n).astype(int)
    veta = ruido(N, 1.4, 13, ax=8, ay=0.35)
    g = ruido(N, 1.8, 14)
    r = np.random.default_rng(3)
    tono = (r.random(n))[fila]
    perfil = np.sqrt(np.clip(1 - (2 * f - 1) ** 2, 0, 1))
    col = mezcla(C("4a3524"), C("8a6a48"), veta * 0.75 + tono * 0.25)
    col = mezcla(col, C("8d8478"), paso(0.5, 1.0, g) * 0.55)
    raja = paso(0.93, 0.98, ruido(N, 1.0, 15, ax=14, ay=0.3))
    col *= k((0.35 + 0.70 * perfil) * (1 - raja * 0.6))
    musgo = (1 - paso(0.0, 0.16, f)) + paso(0.88, 1, f)
    col = mezcla(col, C("5d5a3c"), np.clip(musgo, 0, 1) * 0.55 * ruido(N, 0.9, 16))
    fin("tronco", col, perfil * 1.5 + veta * 0.08 - raja * 0.2, 7.0)


def panel():
    """Panel de hormigón de 3 x 3 m, con junta de brea en el borde y piedrita. Uno por textura."""
    g, m, f = ruido(N, 2.1, 21), ruido(N, 1.2, 22), ruido(N, 0.35, 23)
    b = np.minimum.reduce([X, 1 - X, Y, 1 - Y])
    junta = 1 - paso(0.004, 0.010, b + (m - 0.5) * 0.004)
    brea = 1 - paso(0.008, 0.024, b + (g - 0.5) * 0.014)
    col = np.ones((N, N, 3)) * C("d6d1c4") * k(0.80 + 0.14 * g + 0.12 * f)
    ch = chorrear((1 - paso(0.0, 0.03, Y)) * paso(0.55, 0.9, ruido(N, 1.3, 24, ax=6, ay=0.4)), 200, 0.988)
    col = mezcla(col, C("7d7466"), ch * 0.55)
    col = mezcla(col, C("857f73"), paso(0.72, 0.95, m * 0.5 + g * 0.5) * 0.5)
    raja = (np.abs(ruido(N, 2.3, 25) - 0.5) < 0.0045) * paso(0.55, 0.7, ruido(N, 2.4, 26))
    col = mezcla(col, C("3b3833"), np.maximum(brea * 0.8, raja * 0.8))
    col = mezcla(col, C("26241f"), junta)
    fin("panel", col, f * 0.16 - junta * 1.5 - raja * 0.4 + brea * 0.2, 1.6)


def revoque():
    """Revoque pintado que se cae y deja ver ladrillo."""
    g, m, f = ruido(N, 2.3, 31), ruido(N, 1.2, 32), ruido(N, 0.6, 33)
    caido = paso(0.90, 0.91, g * 0.86 + m * 0.14)
    borde = paso(0.88, 0.90, g * 0.86 + m * 0.14) * (1 - caido)
    nf, nc = 26, 8
    fi = np.floor(Y * nf)
    u = (X * nc + (fi % 2) * 0.5) % 1.0
    v = (Y * nf) % 1.0
    lad = paso(0, 0.06, u) * (1 - paso(0.94, 1, u)) * paso(0, 0.16, v) * (1 - paso(0.84, 1, v))
    ladr = mezcla(C("9c9384"), mezcla(C("76503f"), C("96674f"), m), lad)
    col = np.ones((N, N, 3)) * k(0.82 + 0.10 * g + 0.10 * f)
    ch = chorrear(caido, 70, 0.97) * (1 - caido)
    col = mezcla(col, col * C("9c8a6e"), ch * 0.6 + paso(0.5, 1, ruido(N, 1.8, 34, ax=5, ay=0.6)) * 0.35)
    col = mezcla(col, C("b9b1a1"), borde * 0.8)
    col = mezcla(col, ladr, caido)
    fin("revoque", col, -caido * 0.9 + lad * caido * 0.35 + f * 0.10, 2.0)


def pizarra():
    """Pizarra ondulada de fibrocemento (el tejado de todas las dachas): 2 m, 12 ondas, solapes cada 1 m."""
    n = 12
    onda = 0.5 + 0.5 * np.cos(X * n * 2 * np.pi)
    f = (Y * 2) % 1.0
    solape = 1 - paso(0.0, 0.03, f)
    g, m = ruido(N, 2.0, 41), ruido(N, 1.0, 42)
    col = mezcla(C("78766e"), C("a3a095"), g * 0.6 + m * 0.4) * k(0.68 + 0.36 * onda)
    col = mezcla(col, C("5c6136"), paso(0.60, 0.95, m * 0.4 + ruido(N, 1.7, 43) * 0.6) * (1 - onda * 0.6) * 0.75)
    col = mezcla(col, C("2f2d29"), solape * 0.6)
    fin("pizarra", col, onda * 1.6 + (1 - f) * 0.5 + m * 0.08, 3.0)


def chapa_techo():
    """Chapa pintada con junta de pie cada 50 cm y óxido."""
    n = 4
    u = (X * n) % 1.0
    pie = 1 - paso(0.015, 0.045, np.minimum(u, 1 - u))
    campo = ruido(N, 2.0, 51) * 0.6 + ruido(N, 1.1, 52) * 0.4
    ox = paso(0.74, 0.84, campo + pie * 0.06)
    ch = chorrear(ox, 60, 0.96) * (1 - ox)
    col = np.ones((N, N, 3)) * k(0.80 + 0.14 * ruido(N, 1.0, 53))
    col = mezcla(col, C("8a5a3a"), ch * 0.5)
    col = mezcla(col, tx.color_oxido(N, 54), ox)
    col *= k(1 - pie * 0.22)
    fin("chapa_techo", col, pie * 1.2 - ox * 0.12, 2.4)


def pintura(nombre, base, sombra):
    """Pintura de brocha sobre madera: gastada, con saltones pequeños que dejan ver madera gris. Sin óxido."""
    veta = ruido(N, 1.1, 61, ax=.5, ay=9)
    fino = ruido(N, 0.8, 62, ax=.6, ay=5)
    g, m = ruido(N, 1.9, 63), ruido(N, 1.0, 64)
    salto = paso(0.69, 0.725, g * 0.42 + veta * 0.30 + fino * 0.18 + m * 0.10)
    borde = paso(0.665, 0.69, g * 0.42 + veta * 0.30 + fino * 0.18 + m * 0.10) * (1 - salto)
    col = np.ones((N, N, 3)) * C(base) * k(0.88 + 0.10 * fino + 0.06 * m)
    col = mezcla(col, C(sombra), paso(0.45, 1.0, ruido(N, 2.1, 65, ax=5, ay=.7)) * 0.45)
    col = mezcla(col, col * 0.75, borde * 0.7)
    col = mezcla(col, mezcla(C("63584a"), C("948672"), veta), salto)
    fin(nombre, col, -salto * 0.8 + fino * 0.10 + veta * 0.08, 1.8)


def papel(nombre, base, dib, tipo, s):
    """Papel pintado viejo: 1 m."""
    n = 8 if tipo != "rayas" else 10
    u, v = (X * n) % 1.0, (Y * n) % 1.0
    if tipo == "flor":
        im = (np.floor(X * n) + np.floor(Y * n)) % 2
        a = np.arctan2(v - 0.5, u - 0.5)
        r = np.hypot(u - 0.5, v - 0.5)
        d = (r < 0.17 + 0.09 * np.cos(5 * a)) * im
        d2 = (r < 0.07) * im + ((np.abs(u - 0.5 - 0.12 * np.sin(v * 6.28)) < 0.035) * (1 - im)) * 0.7
    elif tipo == "rayas":
        d = ((u > 0.35) & (u < 0.65)) * 0.8
        d2 = ((np.abs(u - 0.5) < 0.05) * 1.0) * ((np.sin(Y * 2 * np.pi * 20) > 0) * 1.0)
    else:
        q = np.abs(u - 0.5) + np.abs(v - 0.5)
        d = ((q > 0.36) & (q < 0.46)) * 1.0
        d2 = (q < 0.13) * 1.0
    col = np.ones((N, N, 3)) * C(base)
    col = mezcla(col, C(dib), d * 0.62)
    col = mezcla(col, C("e6d9b8") * 0.9, d2 * 0.7)
    g = ruido(N, 2.1, s)
    col = mezcla(col, C("8a7148"), paso(0.6, 1.0, g) * 0.40)
    junta = 1 - paso(0.0, 0.006, np.minimum((X * 2) % 1.0, 1 - (X * 2) % 1.0))
    roto = paso(0.945, 0.955, ruido(N, 2.0, s + 1))
    col = mezcla(col, C("b7ad97"), roto)
    col *= k(0.92 + 0.12 * ruido(N, 0.7, s + 2)) * k(1 - junta * 0.3)
    fin(nombre, col, -roto * 0.4 - junta * 0.2 + ruido(N, 0.7, s + 2) * 0.05, 1.2)


def azulejo():
    """Azulejo de cocina y baño: 1 m, 7 por lado; algunos rotos."""
    n = 7
    u, v = (X * n) % 1.0, (Y * n) % 1.0
    b = np.minimum.reduce([u, 1 - u, v, 1 - v])
    ll = 1 - paso(0.02, 0.05, b)
    r = np.random.default_rng(61)
    t = r.random((n, n))
    ix, iy = (X * n).astype(int), (Y * n).astype(int)
    tono = t[iy, ix]
    falta = (tono > 0.955) * 1.0
    col = np.ones((N, N, 3)) * k(0.84 + 0.12 * tono)
    raja = (np.abs(ruido(N, 2.0, 62) - 0.5) < 0.004) * ((tono < 0.3) * 1.0)
    col = mezcla(col, C("a8a08c"), falta)
    col = mezcla(col, C("6b6252"), np.maximum(ll * 0.75, raja * 0.8))
    col = mezcla(col, C("8a7a55"), paso(0.6, 1, ruido(N, 1.9, 63)) * 0.35)
    fin("azulejo", col, (1 - ll) * 0.7 - falta * 0.6 - raja * 0.2, 2.0)


def linoleo():
    """Linóleo a cuadros gastado: 2 m, 8 cuadros."""
    n = 8
    d = (np.floor(X * n) + np.floor(Y * n)) % 2
    g, m = ruido(N, 2.1, 71), ruido(N, 1.0, 72)
    col = mezcla(C("8c5a41"), C("cbb890"), d) * k(0.82 + 0.2 * m)
    gast = paso(0.62, 0.9, g)
    col = mezcla(col, C("8d8069"), gast * 0.6)
    roto = paso(0.955, 0.962, ruido(N, 1.9, 73))
    col = mezcla(col, C("4b4438"), roto)
    fin("linoleo", col, -roto * 0.4 + m * 0.05, 1.2)


def parque():
    """Parqué en espiga: 1,6 m."""
    n = 8
    a, b = X * n, Y * n
    r = np.random.default_rng(81)
    t = r.random((n * 2, n * 2))
    cx, cy = np.floor(a).astype(int), np.floor(b).astype(int)
    h = (cx + cy) % 2
    q = np.where(h == 0, (b % 1.0) * 3, (a % 1.0) * 3)
    idx = np.floor(q).astype(int)
    tono = t[(cy * 3 + idx) % (n * 2), (cx * 5 + idx) % (n * 2)]
    ll = 1 - paso(0.02, 0.09, np.minimum(q % 1.0, 1 - q % 1.0))
    borde = np.where(h == 0, np.minimum(a % 1.0, 1 - a % 1.0), np.minimum(b % 1.0, 1 - b % 1.0))
    ll = np.maximum(ll, 1 - paso(0.006, 0.03, borde))
    vh, vv = ruido(N, 1.2, 82, ax=8, ay=0.5), ruido(N, 1.2, 83, ax=0.5, ay=8)
    veta = np.where(h == 0, vh, vv)
    col = mezcla(C("6a4326"), C("a87a48"), veta * 0.5 + tono * 0.5)
    col = mezcla(col, C("8d8069"), paso(0.6, 0.95, ruido(N, 2.0, 84)) * 0.5)
    col *= k(1 - ll * 0.55)
    fin("parque", col, -ll * 0.5 + veta * 0.05, 1.4)


def baldosa():
    """Vereda / plaza de baldosas de hormigón: 2 m, 4 por lado."""
    n = 4
    u, v = (X * n) % 1.0, (Y * n) % 1.0
    b = np.minimum.reduce([u, 1 - u, v, 1 - v])
    ll = 1 - paso(0.012, 0.03, b)
    r = np.random.default_rng(91)
    t = r.random((n, n))[(Y * n).astype(int), (X * n).astype(int)]
    g, m = ruido(N, 1.9, 92), ruido(N, 0.8, 93)
    col = mezcla(C("77736a"), C("a39e92"), t * 0.4 + g * 0.3 + m * 0.3)
    col = mezcla(col, C("4d5330"), ll * paso(0.3, 0.7, g) * 0.9)
    raja = (np.abs(ruido(N, 2.0, 94) - 0.5) < 0.005) * ((t > 0.6) * 1.0)
    col = mezcla(col, C("38352e"), np.maximum(ll * 0.5, raja * 0.8))
    fin("baldosa", col, -ll * 0.8 - raja * 0.4 + t * 0.15 + m * 0.08, 1.8)


tabla(); tronco(); panel(); revoque(); pizarra(); chapa_techo()
papel("papel_flor", "a89a6a", "7a3d2c", "flor", 100)
papel("papel_rayas", "8f9c82", "5f7a63", "rayas", 110)
papel("papel_rombo", "b08e58", "7d5a34", "rombo", 120)
pintura("pintura", "f2eee4", "b9ab90"); pintura("pintura_roja", "a8261c", "6f1a14")
azulejo(); linoleo(); parque(); baldosa()
