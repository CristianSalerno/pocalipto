# COCINA: muebles y cacharros. Uso: Blender --background --python cocina.py -- <repo>
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller_muebles import *

empezar("cocina")
ESM = "dfe0d6"      # esmalte blanco


def hornalla(pz, x, y, z, r=0.09):
    rev(pz, (x, y, z), "y", [(r * 0.55, 0), (r * 0.5, 0.012), (r * 0.3, 0.016), (0, 0.016)], "metal", "4a4844", 12)
    for k in range(4):
        with mover(x, y, z, ry=45 + 90 * k):
            caja(pz, (r * 0.75, 0.026, 0), (r * 1.1, 0.008, 0.01), "oxido", "57504a", 0)


def cocina_gas(col, puerta_col):
    p = P()
    w, d, h = 0.5, 0.56, 0.85
    hueco(0, 0.06, 0.27, w, h - 0.08, d, col, "pintura", 0.02)
    caja(p, (0, 0.03, -0.02), (w - 0.04, 0.06, d - 0.08), "metal", "3a3834", 0)
    caja(p, (0, h - 0.012, 0), (w + 0.01, 0.028, d + 0.02), "pintura", col, 0.008)
    caja(p, (0, h + 0.003, -0.01), (w - 0.05, 0.006, d - 0.07), "metal", "5a5852", 0)
    for sx in (-1, 1):
        for sz in (-1, 1):
            hornalla(p, sx * 0.115, h + 0.004, sz * 0.115 - 0.01, 0.092 if sx * sz > 0 else 0.075)
    caja(p, (0, h - 0.075, 0.275), (w, 0.1, 0.03), "pintura", col, 0.008)
    cartel(p, (0, h - 0.052, 0.2912), 0.34, 0.045, "perillas_cocina")
    for k in range(5):
        perilla(p, -0.16 + k * 0.08, h - 0.095, 0.29, 0.017, ROJO if k == 4 else NEGRO)
    caja(p, (0, 0.45, 0.02), (w - 0.05, 0.006, d - 0.1), "metal", "6a6660", 0)
    caja(p, (0, 0.225, 0.02), (w - 0.04, 0.012, d - 0.06), "pintura", col, 0)
    b = parte("botin", (0, 0.45, 0))
    rev(b, (0.0, 0.455, 0.02), "y", [(0, 0), (0.13, 0), (0.16, 0.05), (0.155, 0.05), (0.12, 0.008), (0, 0.008)], "metal", "4a4844", 14)
    q = parte("pa1", (0, 0.24, 0.27))
    caja(q, (0, 0.46, 0.285), (w - 0.01, 0.43, 0.03), "pintura", puerta_col, 0.01)
    caja(q, (0, 0.47, 0.302), (w - 0.14, 0.2, 0.004), "loza", "14120f", 0)
    for s in (-1, 1):
        caja(q, (s * 0.19, 0.63, 0.315), (0.014, 0.014, 0.03), "metal", "b8b4a8", 0)
    tubo(q, [(-0.21, 0.63, 0.332), (0.21, 0.63, 0.332)], 0.009, "metal", "b8b4a8", 8)
    cajon(1, 0, 0.075, 0.27, w - 0.01, 0.15, 0.45, puerta_col, "pintura", "barra", 0.02, "b8b4a8")
    tubo(p, codo([(0.2, 0.7, -0.28), (0.2, 0.7, -0.33), (0.2, 1.2, -0.33)], 0.04), 0.011, "pintura", OCRE, 8)
    ta = parte("ta1", (0, h + 0.004, -0.27))
    caja(ta, (0, h + 0.2, -0.285), (w, 0.38, 0.016), "pintura", col, 0.006)


mueble("cocina_gas")(lambda: cocina_gas(ESM, ESM))
mueble("cocina_gas_ocre")(lambda: cocina_gas("cdbb92", "8a5a34"))


@mueble("cocina_dos_hornallas")
def _():
    p = P()
    patas(0.5, 0.36, 0.72, 0.02, "9a8f78", 0.02, "madera")
    caja(p, (0, 0.735, 0), (0.62, 0.03, 0.46), "madera", "b9ab8c", 0.004)
    caja(p, (0, 0.3, 0), (0.52, 0.02, 0.38), "madera", "a89a7c", 0)
    caja(p, (0, 0.80, 0), (0.54, 0.07, 0.34), "pintura", "9db3ad", 0.012)
    for s in (-1, 1):
        hornalla(p, s * 0.13, 0.835, -0.02, 0.085)
        perilla(p, s * 0.13, 0.8, 0.17)
    rev(p, (0.0, 0.312, 0), "y", [(0.13, 0), (0.15, 0.03), (0.15, 0.24), (0.11, 0.31), (0.04, 0.33), (0.04, 0.37), (0, 0.37)], "pintura", ROJO, 14)


def heladera(col, w=0.6, h=1.32, marca_="СТАНДАРТ"):
    p = P()
    d = 0.6
    con = redondeo(w, h - 0.08, 0.1, 5, 0, 0.08 + (h - 0.08) / 2)
    # caja hueca: cuatro lados gordos + fondo
    for s in (-1, 1):
        caja(p, (s * (w / 2 - 0.03), 0.09 + (h - 0.1) / 2, -0.03), (0.06, h - 0.2, d - 0.12), "pintura", col, 0.02)
    extruir(p, redondeo(w, 0.1, 0.045, 5, 0, h - 0.045), -0.27, 0.21, "pintura", col, 0.02, 2)
    extruir(p, redondeo(w, 0.1, 0.04, 4, 0, 0.12), -0.27, 0.21, "pintura", col, 0.02, 2)
    extruir(p, con, -0.29, -0.25, "pintura", col, 0.015)
    caja(p, (0, 0.035, -0.02), (w - 0.08, 0.07, d - 0.16), "metal", "2e2c29", 0)
    lib = w - 0.12
    caja(p, (0, h - 0.24, -0.06), (lib, 0.17, 0.3), "metal", "c9cdd0", 0.01)
    for y in (0.36, 0.6, 0.84):
        for k in range(7):
            tubo(p, [(-lib / 2 + lib * (k + 0.5) / 7, y, -0.24), (-lib / 2 + lib * (k + 0.5) / 7, y, 0.16)], 0.003, "metal", "b8b4a8", 4, False)
        for z in (-0.22, 0.15):
            tubo(p, [(-lib / 2, y, z), (lib / 2, y, z)], 0.004, "metal", "b8b4a8", 4, False)
    b = parte("botin", (0, 0.6, 0))
    frasco(b, -0.12, 0.605, 0.02, 0.16, 0.045, "et_pepinos")
    frasco(b, 0.02, 0.365, -0.02, 0.15, 0.045, None, "metal", "6a1f33")
    lata(b, 0.14, 0.845, 0.0, 0.1, 0.038, "lata_a")
    botella(b, 0.12, 0.605, 0.06, 0.24, 0.036, "e9e6dc", "et_leche", "loza")
    q = parte("pd1", (w / 2 - 0.01, 0.08 + (h - 0.08) / 2, 0.21))
    extruir(q, con, 0.212, 0.30, "pintura", col, 0.035, 3)
    extruir(q, redondeo(w - 0.1, h - 0.2, 0.05, 3, 0, 0.08 + (h - 0.08) / 2), 0.198, 0.214, "loza", "cfd3cc", 0.006)
    for y in (0.45, 0.8):
        caja(q, (0, y, 0.175), (w - 0.16, 0.05, 0.045), "loza", "dfe0d6", 0.006)
    # manija de palanca y rótulo
    caja(q, (-w / 2 + 0.075, h * 0.62, 0.315), (0.04, 0.19, 0.03), "metal", "c4c2ba", 0.01)
    tubo(q, codo([(-w / 2 + 0.075, h * 0.62 + 0.06, 0.32), (-w / 2 + 0.075, h * 0.62 + 0.06, 0.355), (-w / 2 + 0.075, h * 0.62 - 0.15, 0.36)], 0.03), 0.011, "metal", "d0cec6", 8)
    cartel(q, (0.03, h - 0.2, 0.3015), 0.2, 0.095, "lata_a")


mueble("heladera")(lambda: heladera(ESM))
mueble("heladera_verde")(lambda: heladera("9fb3a0", 0.56, 1.2))
mueble("heladera_crema")(lambda: heladera("d9c89c", 0.62, 1.42))


def canilla(p, x, y, z, alto=0.2, largo=0.17):
    tubo(p, codo([(x, y, z), (x, y + alto, z), (x, y + alto, z + largo), (x, y + alto - 0.05, z + largo)], 0.05), 0.011, "metal", "c9c7be", 8)
    for s, t in ((-1, ROJO), (1, "3f6a8a")):
        tubo(p, [(x, y + 0.04, z), (x + s * 0.055, y + 0.05, z)], 0.008, "metal", "c9c7be", 6)
        rev(p, (x + s * 0.06, y + 0.045, z), "y", [(0.007, 0), (0.007, 0.02), (0.022, 0.026), (0.022, 0.034), (0, 0.036)], "loza", t, 8)


def mesada(w, puertas=2, pileta=False, col="c9bd9c", cajones=0, tapa="8a8f88"):
    p = P()
    d = 0.56
    hueco(0, 0.08, 0.27, w, 0.74, d - 0.02, col, "pintura", 0.018, (0.38,) if not pileta else ())
    caja(p, (0, 0.04, -0.03), (w - 0.04, 0.08, d - 0.12), "madera", "5a5248", 0)
    if pileta:
        # borde de chapa con el hueco de la pileta
        cx, pw, pd = -w / 2 + 0.26, 0.38, 0.36
        x0, x1 = cx - pw / 2, cx + pw / 2
        for (c, t) in (((-w / 2 + (x0 + w / 2) / 2, 0.835, 0), (x0 + w / 2, 0.03, d)), (((x1 + w / 2) / 2, 0.835, 0), (w / 2 - x1, 0.03, d)),
                       ((cx, 0.835, pd / 2 + (d / 2 - pd / 2) / 2), (pw, 0.03, d / 2 - pd / 2)), ((cx, 0.835, -pd / 2 - (d / 2 - pd / 2) / 2), (pw, 0.03, d / 2 - pd / 2))):
            caja(p, c, t, "metal", "c2c4c0", 0.004)
        for (c, t) in (((x0, 0.75, 0), (0.008, 0.16, pd)), ((x1, 0.75, 0), (0.008, 0.16, pd)), ((cx, 0.75, pd / 2), (pw, 0.16, 0.008)), ((cx, 0.75, -pd / 2), (pw, 0.16, 0.008)), ((cx, 0.672, 0), (pw, 0.008, pd))):
            caja(p, c, t, "metal", "a9aba6", 0)
        rev(p, (cx, 0.677, 0), "y", [(0.03, 0), (0.028, 0.003), (0, 0.001)], "metal", "3a3834", 10)
        canilla(p, cx, 0.85, -0.225)
        for k in range(7):
            caja(p, (x1 + 0.07 + k * 0.045, 0.853, 0), (0.012, 0.006, 0.4), "metal", "a9aba6", 0)
        caja(p, (0, 0.89, -d / 2 + 0.012), (w, 0.09, 0.02), "metal", "c2c4c0", 0.004)
    else:
        caja(p, (0, 0.835, 0), (w + 0.01, 0.03, d + 0.01), "loza", tapa, 0.006)
        caja(p, (0, 0.89, -d / 2 + 0.01), (w, 0.08, 0.016), "loza", tapa, 0.004)
    y0 = 0.085
    alto = 0.73
    if cajones:
        cw = (w - 0.01) / puertas
        for k in range(puertas):
            cajon(k + 1, -w / 2 + 0.005 + cw * (k + 0.5), y0 + alto - 0.17, 0.27, cw, 0.17, 0.4, col, "pintura", "copa", 0.018, "b8b4a8")
        alto -= 0.175
    cw = (w - 0.01) / puertas
    for k in range(puertas):
        puerta(k + 1, -w / 2 + 0.005 + cw * (k + 0.5), y0, 0.27, cw, alto, "i" if k % 2 == 0 else "d", col, "pintura", "vertical", False, 0.018, False, "b8b4a8", tir_y=0.8)
    b = parte("botin", (0, 0.4, 0))
    if pileta:
        rev(b, (0.15, 0.1, 0), "y", [(0, 0), (0.1, 0), (0.12, 0.2), (0.115, 0.2), (0.095, 0.01), (0, 0.01)], "metal", "9aa0a0", 12)
        botella(b, -0.1, 0.1, 0.05, 0.25, 0.04, "c9b04a", "et_peligro", "plastico")
    else:
        rev(b, (-0.12, 0.475, 0), "y", [(0, 0), (0.11, 0), (0.11, 0.13), (0.105, 0.13), (0.1, 0.01), (0, 0.01)], "metal", "8a9a98", 14)
        frasco(b, 0.12, 0.475, 0.02, 0.17, 0.045, "et_remolacha", "metal", "6a1f33")
        lata(b, 0.2, 0.1, 0.03)
        lata(b, 0.1, 0.1, 0.0, 0.11, 0.038, "lata_b")


mueble("mesada_pileta")(lambda: mesada(1.0, 2, True))
mueble("mesada")(lambda: mesada(0.8, 2, False, "c9bd9c", 1))
mueble("mesada_chica")(lambda: mesada(0.45, 1, False, "c9bd9c", 1))
mueble("mesada_celeste")(lambda: mesada(0.9, 2, False, "8fb0b5", 1, "b9ab8c"))
mueble("mesada_pileta_celeste")(lambda: mesada(1.1, 2, True, "8fb0b5"))


def alacena(w, col, vidrio, h=0.62, mat="pintura"):
    n = 2 if w > 0.5 else 1
    hueco(0, 0, 0.15, w, h, 0.3, col, mat, 0.016, (h * 0.35, h * 0.68))
    b = parte("botin", (0, 0.2, 0))
    g = h * 0.35 + 0.01
    k = 0
    for y in (0.018, g, h * 0.68 + 0.01):
        x = -w / 2 + 0.08
        while x < w / 2 - 0.06:
            t = (k * 5 + int(w * 10)) % 6
            if t == 0:
                frasco(b, x, y, rng.uniform(-.03, .03), 0.15, 0.04, "et_pepinos")
            elif t == 1:
                lata(b, x, y, 0, 0.1, 0.036, "lata_b")
            elif t == 2:
                for i in range(4):
                    plato(b, x + 0.03, y + i * 0.012, 0, 0.09, BLANCO, 12)
                x += 0.07
            elif t == 3:
                caja(b, (x, y + 0.06, 0), (0.075, 0.12, 0.05), "loza", "c9b88c", 0)
                cartel(b, (x, y + 0.06, 0.026), 0.072, 0.036, "et_te")
            elif t == 4:
                taza(b, x, y, 0.02)
            x += 0.115
            k += 1
    cw = (w - 0.006) / n
    for i in range(n):
        puerta(i + 1, -w / 2 + 0.003 + cw * (i + 0.5), 0.004, 0.15, cw, h - 0.008, "i" if i == 0 else "d", col, mat, "bola", not vidrio, 0.016, vidrio, tir_y=0.2)


mueble("alacena", False)(lambda: alacena(0.8, "c9bd9c", False))
mueble("alacena_chica", False)(lambda: alacena(0.42, "c9bd9c", False))
mueble("alacena_celeste", False)(lambda: alacena(0.9, "8fb0b5", False))
mueble("alacena_vidrio", False)(lambda: alacena(0.8, NOGAL, True, 0.7, "chapa"))


@mueble("aparador")
def _():
    p = P()
    c = "a98a5e"
    hueco(0, 0.1, 0.22, 1.1, 0.75, 0.44, c, "chapa", 0.02, (0.36,))
    patas(1.0, 0.34, 0.1, 0.025, c, 0.01)
    caja(p, (0, 0.865, 0.0), (1.14, 0.03, 0.47), "chapa", c, 0.008)
    hueco(0, 1.16, 0.08, 1.06, 0.82, 0.3, c, "chapa", 0.02, (0.27, 0.54))
    for s in (-1, 1):
        caja(p, (s * 0.52, 1.02, -0.06), (0.03, 0.28, 0.28), "chapa", c, 0.004)
    caja(p, (0, 1.02, -0.212), (1.03, 0.28, 0.01), "chapa", tono(c, 0.7), 0)
    extruir(p, [(-0.56, 1.98), (0.56, 1.98), (0.56, 2.02), (0.3, 2.04), (0.12, 2.1), (-0.12, 2.1), (-0.3, 2.04), (-0.56, 2.02)], -0.2, 0.11, "chapa", c, 0.006)
    b = parte("botin", (0, 0.4, 0))
    for y in (1.18, 1.44, 1.71):
        for k in range(6):
            x = -0.42 + k * 0.165
            if (k + int(y * 7)) % 3 == 0:
                for i in range(5):
                    plato(b, x, y + i * 0.012, -0.05, 0.075, BLANCO, 12)
            elif (k + int(y * 7)) % 3 == 1:
                taza(b, x, y, -0.05, 0.036, 0.065, BLANCO)
            else:
                rev(b, (x, y, -0.05), "y", [(0.026, 0), (0.006, 0.006), (0.005, 0.07), (0.028, 0.1), (0.03, 0.15)], "vidrio", None, 8)
    frasco(b, -0.2, 0.48, 0, 0.16, 0.045, "et_remolacha", "metal", "6a1f33")
    frasco(b, 0.1, 0.48, 0, 0.16, 0.045, "et_pepinos")
    for k in range(3):
        cajon(k + 1, -0.355 + k * 0.355, 0.68, 0.22, 0.35, 0.16, 0.36, c, "chapa", "copa")
    puerta(1, -0.265, 0.105, 0.22, 0.53, 0.57, "i", c, tir_y=0.7)
    puerta(2, 0.265, 0.105, 0.22, 0.53, 0.57, "d", c, tir_y=0.7)
    puerta(3, -0.265, 1.165, 0.08, 0.53, 0.81, "i", c, vidrio=True)
    puerta(4, 0.265, 1.165, 0.08, 0.53, 0.81, "d", c, vidrio=True)


def hule(p, w, d, y, clave, cae=0.16):
    """Mantel de hule: tapa y cuatro faldas que caen con ondas."""
    nx, nz = 6, 5
    asp = T.REG[clave][5]
    lam, u0, v0, u1, v1, _ = T.REG[clave]
    lu, lv = w + 2 * cae, d + 2 * cae
    k = min(1.0, 1.0)

    def uv(x, z):
        return (u0 + (u1 - u0) * (0.01 + 0.98 * (x / lu + 0.5)), 1 - (v0 + (v1 - v0) * (0.01 + 0.98 * (z / lv + 0.5))))
    g = [[p.vert((w * (i / nx - 0.5), y, d * (j / nz - 0.5))) for i in range(nx + 1)] for j in range(nz + 1)]
    for j in range(nz):
        for i in range(nx):
            f = [g[j][i], g[j + 1][i], g[j + 1][i + 1], g[j][i + 1]]
            p.cara(f, lam, [uv(p.v[q].x, p.v[q].z) for q in f])
    for (n, eje, s) in ((nx * 2, 0, 1), (nx * 2, 0, -1), (nz * 2, 1, 1), (nz * 2, 1, -1)):
        a, b = [], []
        for i in range(n + 1):
            t = i / n - 0.5
            onda = 0.018 + 0.014 * math.sin(i * 2.1 + s) * (1 if 0 < i < n else 0)
            if eje == 0:
                a.append((t * w, y, s * d / 2)); b.append((t * (w + 0.03), y - cae * (1 + 0.05 * math.sin(i * 1.3)), s * (d / 2 + onda)))
            else:
                a.append((s * w / 2, y, t * d)); b.append((s * (w / 2 + onda), y - cae * (1 + 0.05 * math.sin(i * 1.7)), t * (d + 0.03)))
        va, vb = [p.vert(q) for q in a], [p.vert(q) for q in b]
        for i in range(n):
            for doble in (0, 1):
                f = [va[i], vb[i], vb[i + 1], va[i + 1]]
                q = [(a[i], 0), (b[i], 1), (b[i + 1], 1), (a[i + 1], 0)]
                uvs = [uv(c[0] if eje == 0 else s * (w / 2 + cae * e), c[2] if eje == 1 else s * (d / 2 + cae * e)) for (c, e) in q]
                frente = (eje == 0) == (s > 0)
                if frente == bool(doble):
                    f.reverse(); uvs.reverse()
                p.cara(f, lam, uvs, (0.6, 0.6, 0.6) if doble else None)


def mesa(w, d, clave, col=ROBLE, h=0.74):
    p = P()
    patas(w - 0.14, d - 0.14, h - 0.03, 0.028, col, 0.02, "madera")
    caja(p, (0, h - 0.015, 0), (w, 0.03, d), "madera", col, 0.005)
    for s in (-1, 1):
        caja(p, (0, h - 0.075, s * (d / 2 - 0.07)), (w - 0.16, 0.09, 0.02), "madera", col, 0)
        caja(p, (s * (w / 2 - 0.07), h - 0.075, 0), (0.02, 0.09, d - 0.16), "madera", col, 0)
    if clave:
        hule(p, w + 0.01, d + 0.01, h + 0.002, clave)


mueble("mesa_hule_rojo")(lambda: mesa(1.05, 0.7, "hule_rojo"))
mueble("mesa_hule_azul")(lambda: mesa(0.8, 0.7, "hule_azul"))
mueble("mesa_hule_flores")(lambda: mesa(1.2, 0.75, "hule_flores"))
mueble("mesa_madera")(lambda: mesa(1.1, 0.7, None, "a08a68"))


@mueble("mesa_plegable")
def _():
    p = P()
    caja(p, (0, 0.735, 0), (0.75, 0.024, 0.6), "loza", "b6a27c", 0.006)
    caja(p, (0, 0.735, 0), (0.765, 0.014, 0.615), "metal", "b0aea6", 0)
    for s in (-1, 1):
        tubo(p, [(s * 0.33, 0, -0.27), (s * 0.33, 0.72, 0.25)], 0.012, "metal", "b0aea6", 8)
        tubo(p, [(s * 0.31, 0, 0.27), (s * 0.31, 0.72, -0.25)], 0.012, "metal", "b0aea6", 8)
    for (z, y) in ((-0.22, 0.05), (0.22, 0.05)):
        tubo(p, [(-0.33, y, z), (0.33, y, z)], 0.01, "metal", "b0aea6", 6)


@mueble("taburete")
def _():
    patas(0.27, 0.27, 0.42, 0.02, "b0aea6", 0.02, "metal")
    caja(P(), (0, 0.435, 0), (0.33, 0.03, 0.33), "loza", "a9372a", 0.01)


@mueble("taburete_madera")
def _():
    patas(0.24, 0.24, 0.43, 0.022, ROBLE, 0.03, "madera")
    caja(P(), (0, 0.44, 0), (0.34, 0.03, 0.3), "madera", ROBLE, 0.008)
    for s in (-1, 1):
        tubo(P(), [(s * 0.13, 0.18, -0.13), (s * 0.13, 0.18, 0.13)], 0.01, "madera", ROBLE, 6)


def silla(col, tap=None, h=0.86):
    p = P()
    for s in (-1, 1):
        tubo(p, [(s * 0.175, 0, 0.19), (s * 0.165, 0.43, 0.165)], [0.014, 0.019], "chapa", col, 8)
        tubo(p, [(s * 0.17, 0, -0.21), (s * 0.165, 0.43, -0.17), (s * 0.165, h, -0.25)], [0.015, 0.02, 0.014], "chapa", col, 8)
        caja(p, (s * 0.165, 0.4, 0), (0.018, 0.05, 0.32), "chapa", col, 0)
        tubo(p, [(s * 0.17, 0.2, -0.19), (s * 0.17, 0.2, 0.18)], 0.009, "chapa", col, 6)
    for z in (0.165, -0.165):
        caja(p, (0, 0.4, z), (0.32, 0.05, 0.018), "chapa", col, 0)
    if tap:
        cojin(p, (0, 0.445, 0.0), (0.39, 0.045, 0.38), tap)
    else:
        caja(p, (0, 0.435, 0), (0.4, 0.022, 0.38), "chapa", col, 0.008)
    n = 5
    for (y, a) in ((h - 0.05, 0.09), (h - 0.22, 0.05)):   # travesaños curvos del respaldo
        z0 = -0.17 - 0.08 * (y - 0.43) / (h - 0.43)
        for k in range(n):
            x0, x1 = -0.165 + 0.33 * k / n, -0.165 + 0.33 * (k + 1) / n
            c0, c1 = -0.03 * math.sin(math.pi * k / n), -0.03 * math.sin(math.pi * (k + 1) / n)
            f = [(x0, y - a / 2, z0 + c0), (x1, y - a / 2, z0 + c1), (x1, y + a / 2, z0 + c1), (x0, y + a / 2, z0 + c0)]
            ini = len(p.f)
            for (dz, inv) in ((0.007, False), (-0.007, True)):
                v = [p.vert((q[0], q[1], q[2] + dz)) for q in f]
                uv = [(q[1] / 1.3, q[0] / 1.3) for q in f]
                p.cara(v[::-1] if inv else v, "chapa", uv[::-1] if inv else uv, T._t(col))
            for yy, inv in ((y + a / 2, False), (y - a / 2, True)):
                v = [p.vert(q) for q in ((x0, yy, z0 + c0 + 0.007), (x1, yy, z0 + c1 + 0.007), (x1, yy, z0 + c1 - 0.007), (x0, yy, z0 + c0 - 0.007))]
                p.cara(v[::-1] if inv else v, "chapa", [(0, 0), (0.1, 0), (0.1, 0.01), (0, 0.01)], T._t(col))


mueble("silla_cocina")(lambda: silla("c2a070"))
mueble("silla_roja")(lambda: silla("9a3a28"))
mueble("silla_tapizada")(lambda: silla(NOGAL, "8a7a3c", 0.9))


@mueble("estante_conservas")
def _():
    p = P()
    for s in (-1, 1):
        for z in (-0.13, 0.13):
            caja(p, (s * 0.43, 0.85, z), (0.04, 1.7, 0.04), "madera", "9a8a6c", 0)
    b = parte("botin", (0, 0.8, 0))
    for k, y in enumerate((0.15, 0.55, 0.95, 1.33, 1.66)):
        caja(p, (0, y, 0), (0.92, 0.024, 0.32), "madera", "a8987a", 0.003)
        if k < 4:
            for i in range(7):
                if rng.random() < 0.85:
                    t = rng.random()
                    x = -0.35 + i * 0.117
                    dst = b if (i + k) % 2 else p
                    if t < 0.35:
                        frasco(dst, x, y + 0.012, rng.uniform(-.06, .06), 0.2, 0.05, "et_pepinos")
                    elif t < 0.6:
                        frasco(dst, x, y + 0.012, rng.uniform(-.06, .06), 0.18, 0.05, "et_remolacha", "metal", "6a1f33")
                    elif t < 0.8:
                        frasco(dst, x, y + 0.012, rng.uniform(-.06, .06), 0.16, 0.045, None, "metal", "b8772e")
                    else:
                        frasco(dst, x, y + 0.012, 0, 0.16, 0.045, "et_vacio", "metal", "000000", False)


@mueble("calefon", False)
def _():
    p = P()
    extruir(p, redondeo(0.34, 0.66, 0.05, 4, 0, 0.33), 0, 0.2, "pintura", ESM, 0.02, 2)
    rev(p, (0, 0.62, 0.1), "y", [(0.07, 0), (0.07, 0.1), (0.05, 0.13), (0.05, 0.3)], "metal", "a9aba6", 12)
    caja(p, (0, 0.24, 0.2), (0.1, 0.06, 0.006), "loza", "14120f", 0)
    cartel(p, (0, 0.47, 0.2015), 0.2, 0.1, "et_peligro")
    perilla(p, 0, 0.12, 0.2, 0.026, ROJO)
    for s in (-1, 1):
        tubo(p, [(s * 0.09, 0.02, 0.09), (s * 0.09, -0.35, 0.09)], 0.009, "metal", "b8906a", 6)


@mueble("barrica")
def _():
    p = P()
    for k in range(14):
        with mover(ry=k * 360 / 14):
            n = 6
            for i in range(n):
                y0, y1 = 0.7 * i / n, 0.7 * (i + 1) / n
                r0, r1 = 0.21 + 0.045 * math.sin(math.pi * i / n), 0.21 + 0.045 * math.sin(math.pi * (i + 1) / n)
                a = math.tan(math.pi / 14) * 0.98
                v = [p.vert(q) for q in ((-r0 * a, y0, r0), (r0 * a, y0, r0), (r1 * a, y1, r1), (-r1 * a, y1, r1))]
                p.cara(v, "madera", [(k / 8.0 + 0.0, y0), (k / 8.0 + 0.08, y0), (k / 8.0 + 0.08, y1), (k / 8.0, y1)], tono("a08258", 0.8 + 0.3 * ((k * 5) % 7) / 7))
    for (y, r) in ((0.08, 0.232), (0.24, 0.252), (0.46, 0.252), (0.62, 0.232)):
        rev(p, (0, y, 0), "y", [(r, -0.018), (r + 0.004, -0.018), (r + 0.004, 0.018), (r, 0.018)], "oxido", "6a5a4a", 14)
    t = parte("ta1", (0, 0.69, -0.2))
    disco(t, (0, 0.695, 0), "y", 0.205, 0.024, "madera", "b09468", 14)
    caja(t, (0, 0.72, 0), (0.3, 0.025, 0.05), "madera", "8a7450", 0.004)
    rev(p, (0, 0.6, 0), "y", [(0.2, 0), (0, 0)], "loza", "6f7a3a", 14)


@mueble("tacho_cocina")
def _():
    p = P()
    rev(p, (0, 0, 0), "y", [(0, 0), (0.11, 0), (0.14, 0.3), (0.146, 0.305), (0.135, 0.305), (0.105, 0.012), (0, 0.012)], "pintura", "7f9a88", 16)
    for k in range(4):
        with mover(rng.uniform(-.05, .05), 0.24 + 0.03 * k, rng.uniform(-.05, .05), ry=rng.uniform(0, 360), rx=rng.uniform(-30, 30)):
            caja(p, (0, 0, 0), (0.1, 0.04, 0.09), "loza", rng.choice(("b9ab8c", "8a7a5a", "a8261c", "d8cfb8")), 0.01)


# ------------------------------------------------------------------ cacharros sueltos (se empujan)
@mueble("samovar")
def _():
    p = P()
    with detalle(0.4):
        c = "d8aa48"
        for k in range(4):
            with mover(ry=45 + 90 * k):
                bola(p, (0.085, 0.012, 0), 0.014, "metal", c, 6, 5)
        caja(p, (0, 0.03, 0), (0.17, 0.022, 0.17), "metal", c, 0.006)
        rev(p, (0, 0.04, 0), "y", [(0.05, 0), (0.045, 0.03), (0.075, 0.06), (0.105, 0.12), (0.118, 0.2), (0.12, 0.25), (0.126, 0.26), (0.12, 0.275), (0.075, 0.3), (0.05, 0.31), (0.05, 0.34), (0.062, 0.345), (0.062, 0.355), (0, 0.355)], "metal", c, 20)
        for s in (-1, 1):
            tubo(p, codo([(s * 0.11, 0.2, 0), (s * 0.175, 0.22, 0), (s * 0.17, 0.29, 0), (s * 0.115, 0.275, 0)], 0.03, 3), 0.008, "madera", "4a2f1c", 6)
        tubo(p, [(0, 0.1, 0.09), (0, 0.095, 0.165), (0, 0.075, 0.175)], 0.009, "metal", c, 8)
        caja(p, (0, 0.125, 0.14), (0.05, 0.012, 0.008), "metal", c, 0.003)
        rev(p, (0, 0.395, 0), "y", [(0.03, 0), (0.06, 0.02), (0.068, 0.055), (0.05, 0.085), (0.02, 0.095), (0.012, 0.115), (0, 0.12)], "loza", BLANCO, 14)
        tubo(p, [(0.055, 0.42, 0), (0.095, 0.45, 0), (0.11, 0.48, 0)], [0.012, 0.009, 0.007], "loza", BLANCO, 6)
        tubo(p, codo([(-0.055, 0.47, 0), (-0.11, 0.47, 0), (-0.1, 0.42, 0), (-0.055, 0.42, 0)], 0.02, 2), 0.005, "loza", BLANCO, 5)


def tetera(col):
    p = P()
    with detalle(0.5):
        rev(p, (0, 0, 0), "y", [(0, 0), (0.085, 0), (0.098, 0.015), (0.095, 0.08), (0.06, 0.125), (0.055, 0.128), (0.05, 0.14), (0.012, 0.15), (0.008, 0.16), (0.016, 0.17), (0, 0.18)], "pintura", col, 18)
        tubo(p, [(0.08, 0.05, 0), (0.125, 0.085, 0), (0.145, 0.13, 0)], [0.022, 0.015, 0.011], "pintura", col, 8)
        tubo(p, curva((-0.07, 0.11, 0), (-0.09, 0.26, 0), (0.09, 0.26, 0), (0.07, 0.11, 0), 9), 0.007, "madera", "3a2a1c", 6)


mueble("tetera")(lambda: tetera("5f7a63"))
mueble("tetera_roja")(lambda: tetera(ROJO))


def olla(r, h, col, tapa=True):
    p = P()
    with detalle(0.5):
        rev(p, (0, 0, 0), "y", [(0, 0), (r - 0.008, 0), (r, 0.01), (r, h), (r + 0.004, h + 0.003), (r - 0.004, h + 0.003), (r - 0.006, 0.01), (0, 0.008)], "pintura", col, 18)
        for s in (-1, 1):
            tubo(p, codo([(s * r, h * 0.8, -0.03), (s * (r + 0.03), h * 0.8, -0.03), (s * (r + 0.03), h * 0.8, 0.03), (s * r, h * 0.8, 0.03)], 0.012, 2), 0.005, "metal", "3a3834", 5)
        if tapa:
            rev(p, (0, h, 0), "y", [(r + 0.005, 0.002), (r + 0.005, 0.007), (r * 0.6, 0.02), (0.008, 0.024), (0.008, 0.034), (0.018, 0.038), (0.014, 0.05), (0, 0.05)], "pintura", col, 18)


mueble("olla_grande")(lambda: olla(0.145, 0.2, "9db3ad"))
mueble("olla")(lambda: olla(0.1, 0.12, "c9b45a"))
mueble("cacerola")(lambda: olla(0.12, 0.08, "a8483a", False))


@mueble("sarten")
def _():
    p = P()
    rev(p, (0, 0, 0), "y", [(0, 0), (0.095, 0), (0.12, 0.035), (0.115, 0.035), (0.09, 0.006), (0, 0.006)], "metal", "38352f", 16)
    tubo(p, [(0.11, 0.028, 0), (0.18, 0.045, 0), (0.29, 0.05, 0)], [0.008, 0.007, 0.012], "madera", "3a2a1c", 6)


mueble("frasco_pepinos")(lambda: frasco(P(), 0, 0, 0, 0.19, 0.05, "et_pepinos"))
mueble("frasco_remolacha")(lambda: frasco(P(), 0, 0, 0, 0.17, 0.048, "et_remolacha", "metal", "6a1f33"))
mueble("frasco_nada")(lambda: frasco(P(), 0, 0, 0, 0.16, 0.046, "et_vacio", "metal", "000000", False))
mueble("botella_verde")(lambda: botella(P(), 0, 0, 0, 0.28, 0.037, "2f4a2a", "et_nafta"))
mueble("botella_clara")(lambda: botella(P(), 0, 0, 0, 0.26, 0.035, "cfe0da", None))
mueble("botella_leche")(lambda: botella(P(), 0, 0, 0, 0.23, 0.042, "e9e6dc", "et_leche", "loza"))
mueble("lata_roja")(lambda: lata(P(), 0, 0, 0))
mueble("lata_azul")(lambda: lata(P(), 0, 0, 0, 0.08, 0.05, "lata_b"))
mueble("taza")(lambda: taza(P(), 0, 0, 0, 0.04, 0.075, "d9d2bd"))


@mueble("vaso_podstakan")
def _():
    p = P()
    with detalle(0.3):
        rev(p, (0, 0.004, 0), "y", [(0, 0), (0.03, 0), (0.034, 0.1), (0.032, 0.1), (0.028, 0.004)], "vidrio", None, 12)
        rev(p, (0, 0.004, 0), "y", [(0, 0.004), (0.028, 0.004), (0.031, 0.07), (0, 0.07)], "loza", "6a2f12", 10)
        rev(p, (0, 0, 0), "y", [(0.02, 0), (0.036, 0.002), (0.034, 0.012), (0.037, 0.05), (0.037, 0.06), (0.035, 0.06)], "metal", "b8b4a8", 14)
        tubo(p, codo([(0.036, 0.055, 0), (0.068, 0.055, 0), (0.06, 0.012, 0), (0.035, 0.012, 0)], 0.015, 3), 0.004, "metal", "b8b4a8", 5)


@mueble("plato")
def _():
    plato(P(), 0, 0, 0, 0.115)


@mueble("pila_platos")
def _():
    for k in range(7):
        plato(P(), rng.uniform(-.004, .004), k * 0.012, rng.uniform(-.004, .004), 0.11, (BLANCO, "d9d2bd", "b9cdd0")[k % 3], 14)
    taza(P(), 0.01, 0.092, 0, 0.038, 0.06)


@mueble("tabla_cortar")
def _():
    p = P()
    caja(p, (0, 0.01, 0), (0.34, 0.02, 0.2), "madera", "c2a878", 0.005, veta="x")
    with mover(0.03, 0.022, 0.03, ry=20):
        extruir_plano = [(-0.09, 0), (0.09, 0), (0.09, 0.02), (0.06, 0.036), (-0.09, 0.036)]
        with mover(0, 0, 0, rx=-90):
            extruir(p, extruir_plano, 0, 0.003, "metal", "c9c9c4", 0)
        caja(p, (-0.14, 0.006, -0.02), (0.1, 0.014, 0.022), "madera", "3a2a1c", 0.004)


@mueble("picadora")
def _():
    p = P()
    with detalle(0.4):
        m = "a9aba6"
        caja(p, (0, 0.02, 0), (0.07, 0.04, 0.05), "metal", m, 0.006)
        tubo(p, [(0, 0.03, 0), (0, 0.14, 0)], [0.02, 0.024], "metal", m, 8)
        rev(p, (0, 0.16, -0.05), "z", [(0, 0), (0.032, 0), (0.034, 0.1), (0.042, 0.1), (0.042, 0.125), (0.034, 0.125), (0, 0.12)], "metal", m, 14)
        rev(p, (0, 0.18, -0.02), "y", [(0.024, 0), (0.026, 0.05), (0.06, 0.09), (0.057, 0.09), (0.022, 0.05)], "metal", m, 14)
        tubo(p, codo([(0, 0.16, -0.05), (0, 0.16, -0.09), (0.1, 0.1, -0.1)], 0.01, 2), 0.008, "metal", m, 6)
        tubo(p, [(0.1, 0.1, -0.1), (0.1, 0.1, -0.17)], [0.01, 0.014], "madera", "6a4426", 6)


@mueble("balde")
def _():
    p = P()
    rev(p, (0, 0, 0), "y", [(0, 0.01), (0.1, 0.01), (0.1, 0), (0.14, 0.26), (0.146, 0.265), (0.136, 0.265), (0.098, 0.02), (0, 0.02)], "metal", "9aa0a0", 18)
    tubo(p, curva((-0.142, 0.25, 0), (-0.17, 0.36, 0.1), (0.17, 0.36, 0.1), (0.142, 0.25, 0), 10), 0.004, "metal", "8a8f88", 5)


@mueble("bolsa_papas")
def _():
    p = P()
    con = redondeo(0.42, 0.3, 0.1, 3)
    e = 0.8
    aros = []
    for (y, k) in ((0, 0.85), (0.06, 1.04), (0.22, 1.06), (0.38, 0.92), (0.5, 0.72), (0.56, 0.8), (0.57, 0.74), (0.5, 0.62)):
        aros.append([p.vert((q[0] * k * (1 + 0.05 * math.sin(i * 2.3 + y * 20)), y + 0.015 * math.sin(i * 1.7), q[1] * k * (1 + 0.06 * math.cos(i * 1.9 + y * 15)))) for i, q in enumerate(con)])
    ini = len(p.f)
    N = len(con)
    for i in range(len(aros) - 1):
        for k in range(N):
            f = [aros[i][k], aros[i][(k + 1) % N], aros[i + 1][(k + 1) % N], aros[i + 1][k]]
            p.cara(f, "tela", [(k_ / N * 2, i_ * 0.15) for (k_, i_) in ((k, i), (k + 1, i), (k + 1, i + 1), (k, i + 1))], T._t("a88f62"))
    for f in p.f[ini:]:
        f[0].reverse(); f[2].reverse()
    for k in range(9):
        a = k * 2.4
        with mover(0.09 * math.cos(a) * (k > 0), 0.5 + 0.02 * (k % 3), 0.06 * math.sin(a) * (k > 0), ry=k * 50, rz=k * 40):
            bola(p, (0, 0, 0), 0.042, "loza", rng.choice(("8a6a42", "7a5c38", "96784c")), 8, 6, 0.75)


terminar()
