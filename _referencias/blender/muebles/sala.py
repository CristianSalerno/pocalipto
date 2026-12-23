# SALA: el mueble-pared, la tele, el sofá, alfombras (también en la pared), libros todos iguales.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller_muebles import *

empezar("sala")


def copa(pz, x, y, z, h=0.13):
    rev(pz, (x, y, z), "y", [(0.026, 0), (0.005, 0.006), (0.004, h * 0.5), (0.026, h * 0.65), (0.03, h)], "vidrio", None, 8)


def vajilla(b, x0, x1, y, z, k=0):
    x = x0 + 0.06
    while x < x1 - 0.04:
        t = k % 5
        if t == 0:
            for i in range(3):
                copa(b, x, y, z + 0.06 - i * 0.06); x += 0.035
        elif t == 1:
            with mover(x + 0.05, y + 0.1, z - 0.1, rx=78):
                plato(b, 0, 0, 0, 0.095, "e6d9b8", 14)
                rev(b, (0, 0.0085, 0), "y", [(0.075, 0.004), (0.06, 0)], "loza", ROJO, 14)
            x += 0.09
        elif t == 2:
            rev(b, (x, y, z), "y", [(0, 0), (0.025, 0), (0.04, 0.05), (0.018, 0.11), (0.026, 0.15), (0.022, 0.15), (0.012, 0.11)], "loza", "3f6a8a", 10)
        elif t == 3:
            taza(b, x, y, z + 0.04, 0.034, 0.06, "e6d9b8"); taza(b, x, y, z - 0.05, 0.034, 0.06, "e6d9b8")
        else:   # pez de vidrio: había uno en cada casa
            rev(b, (x, y + 0.05, z), "x", [(0, -0.05), (0.03, -0.02), (0.034, 0.01), (0.01, 0.05), (0.035, 0.09)], "loza", "4f8f86", 8)
            caja(b, (x, y + 0.008, z), (0.05, 0.016, 0.03), "loza", "4f8f86", 0.004)
            x += 0.05
        x += 0.075
        k += 1


def modulo_alto(x, w, tipo, n, c, b):
    """Un cuerpo del mueble-pared (2,1 m de alto)."""
    z = 0.2
    hueco(x, 0.05, z, w, 0.62, 0.42, c, baldas=(0.3,))
    hueco(x, 0.67, z - 0.08, w, 1.43, 0.34, c, baldas=(0.36, 0.72, 1.08))
    d = z - 0.08
    if tipo == "vitrina":
        for (y, k) in ((1.05, n), (1.41, n + 2)):
            vajilla(b, x - w / 2, x + w / 2, y, d - 0.16, k)
        for s in (-1, 1):
            puerta(n * 2 + (0 if s < 0 else 1) + 10, x + s * w / 4, 1.03, d, w / 2, 0.72, "i" if s < 0 else "d", c, tir=None, vidrio=True, g=0.012)
        puerta(n + 30, x, 1.755, d, w - 0.01, 0.34, "i", c)
        libros(P(), x, 0.692, d - 0.03, w - 0.06, 0.24, 0.16, "lomos_iguales")
    elif tipo == "libros":
        for (y, cl) in ((0.692, "lomos_iguales"), (1.045, "lomos_iguales"), (1.405, "lomos_varios"), (1.765, "lomos_iguales")):
            ww = w - 0.05 if cl == "lomos_iguales" else w * 0.6
            libros(P(), x - (w - 0.05 - ww) / 2, y, d - 0.04, ww, 0.23, 0.15, cl)
        vajilla(P(), x + w * 0.12, x + w / 2, 1.405, d - 0.12, 2)
    elif tipo == "ropero":
        for s in (-1, 1):
            puerta(n * 2 + (0 if s < 0 else 1) + 10, x + s * w / 4, 0.68, d, w / 2, 1.41, "i" if s < 0 else "d", c, tir="vertical", tir_y=0.4)
        for k in range(5):
            caja(b, (x - w * 0.3 + k * w * 0.15, 1.3, d - 0.17), (0.05, 0.62, 0.26), "tela", ("5b3b30", "3f4a52", "7c6a3a", "a8261c", "4b4a42")[k], 0.02)
    # abajo: dos puertas o cajones
    if tipo == "libros":
        for k in range(3):
            cajon(n * 3 + k, x, 0.06 + k * 0.2, z, w - 0.01, 0.2, 0.36, c, tir="barra")
    else:
        for s in (-1, 1):
            puerta(n * 2 + (0 if s < 0 else 1) + 50, x + s * w / 4, 0.06, z, w / 2, 0.6, "i" if s < 0 else "d", c, tir_y=0.75)


@mueble("mueble_pared")
def _():
    c = "8a4a26"
    b = parte("botin", (0, 1, 0))
    caja(P(), (0, 0.025, -0.03), (2.66, 0.05, 0.34), "chapa", tono(c, 0.4), 0)
    modulo_alto(-0.9, 0.9, "ropero", 1, c, b)
    modulo_alto(0.0, 0.9, "vitrina", 2, c, b)
    modulo_alto(0.9, 0.9, "libros", 3, c, b)
    caja(P(), (0, 2.12, -0.04), (2.74, 0.03, 0.4), "chapa", c, 0.006)
    libro(P(), -0.6, 2.135, 0, 0.3, 0.1, 0.3, "5b3b30")
    rev(P(), (0.5, 2.135, -0.03), "y", [(0, 0), (0.05, 0), (0.09, 0.1), (0.04, 0.22), (0.055, 0.28), (0.048, 0.28), (0.03, 0.22)], "loza", "7a4426", 14)


@mueble("mueble_pared_chico")
def _():
    c = "a9743c"
    b = parte("botin", (0, 1, 0))
    caja(P(), (0, 0.025, -0.03), (1.76, 0.05, 0.34), "chapa", tono(c, 0.4), 0)
    modulo_alto(-0.45, 0.9, "vitrina", 1, c, b)
    modulo_alto(0.45, 0.9, "libros", 2, c, b)
    caja(P(), (0, 2.12, -0.04), (1.84, 0.03, 0.4), "chapa", c, 0.006)


def televisor(w, h, d, c, patitas):
    p = P()
    y0 = 0.36 if patitas else 0.012
    if patitas:
        patas(w - 0.14, d - 0.14, 0.36, 0.018, c, 0.03)
    g = 0.02
    for s in (-1, 1):
        caja(p, (s * (w / 2 - g / 2), y0 + h / 2, 0), (g, h, d), "chapa", c, 0.006)
        caja(p, (0, y0 + h / 2 + s * (h / 2 - g / 2), 0), (w - 2 * g, g, d), "chapa", c, 0.004)
    caja(p, (0, y0 + h / 2, -d / 2 + 0.02), (w - 0.04, h - 0.04, 0.02), "plastico", "3a3632", 0)
    rev(p, (0, y0 + h * 0.5, -d / 2 + 0.02), "z", [(h * 0.3, 0), (h * 0.22, -0.06), (h * 0.1, -0.09), (0, -0.09)], "plastico", "2a2825", 12)
    pw = w * 0.7
    px = -w * 0.13
    caja(p, (0, y0 + h / 2, d / 2 - 0.03), (w - 0.04, h - 0.04, 0.02), "plastico", "2a2724", 0)
    # marco de la pantalla y vidrio abombado
    con = redondeo(pw, h - 0.07, 0.05, 4, px, y0 + h / 2)
    con2 = redondeo(pw - 0.05, h - 0.12, 0.05, 4, px, y0 + h / 2)
    n = len(con)
    a = [p.vert((q[0], q[1], d / 2 + 0.006)) for q in con]
    e = [p.vert((q[0], q[1], d / 2 - 0.02)) for q in con]
    i_ = [p.vert((q[0], q[1], d / 2 - 0.014)) for q in con2]
    for k in range(n):
        q = (k + 1) % n
        p.cara([a[k], a[q], i_[q], i_[k]], "plastico", [(0, 0), (.1, 0), (.1, .1), (0, .1)], T._t("b8ab8c"))
        p.cara([e[k], e[q], a[q], a[k]], "plastico", [(0, 0), (.1, 0), (.1, .1), (0, .1)], T._t("b8ab8c"))
    for (nombre, clave, z) in (("luz", "carta_ajuste", 0.0),):
        s = parte(nombre, (px, y0 + h / 2, d / 2))
        lam, u0, v0, u1, v1, _ = T.REG[clave]
        W, H = pw - 0.05, h - 0.12
        N, M_ = 8, 6
        g_ = []
        for j in range(M_ + 1):
            f = []
            for i in range(N + 1):
                u, v = i / N * 2 - 1, j / M_ * 2 - 1
                f.append(s.vert((px + W / 2 * u, y0 + h / 2 + H / 2 * v, d / 2 - 0.012 + 0.022 * (1 - u * u) * (1 - v * v) ** 0.5 * 1.0)))
            g_.append(f)
        for j in range(M_):
            for i in range(N):
                s.cara([g_[j][i], g_[j][i + 1], g_[j + 1][i + 1], g_[j + 1][i]], lam,
                       [(u0 + (u1 - u0) * a_ / N, v_) for (a_, v_) in ((i, 1 - v1 + (v1 - v0) * j / M_), (i + 1, 1 - v1 + (v1 - v0) * j / M_), (i + 1, 1 - v1 + (v1 - v0) * (j + 1) / M_), (i, 1 - v1 + (v1 - v0) * (j + 1) / M_))], (0.3, 0.32, 0.3))
    x = w * 0.36
    caja(p, (x, y0 + h / 2, d / 2 - 0.012), (w * 0.2, h - 0.07, 0.018), "metal", "b0a890", 0.004)
    perilla(p, x, y0 + h * 0.75, d / 2 - 0.003, 0.03, "2a2724", l=0.028)
    perilla(p, x, y0 + h * 0.56, d / 2 - 0.003, 0.022, "2a2724", l=0.024)
    for k in range(6):
        caja(p, (x, y0 + h * (0.12 + 0.045 * k), d / 2), (w * 0.15, 0.007, 0.006), "plastico", "1c1a18", 0)
    return y0 + h


@mueble("televisor")
def _():
    p = P()
    t = televisor(0.72, 0.5, 0.42, "8a4a26", False)
    for s in (-1, 1):
        tubo(p, [(s * 0.02, t, 0), (s * 0.2, t + 0.36, -0.05)], 0.0035, "metal", "c9c7be", 5)
    disco(p, (0, t + 0.012, 0), "y", 0.045, 0.024, "plastico", "2a2724", 12)
    rev(p, (0.24, t, 0.05), "y", [(0, 0), (0.04, 0), (0.045, 0.004), (0, 0.004)], "tela", "e6d9b8", 12)


@mueble("televisor_patas")
def _():
    televisor(0.64, 0.46, 0.4, "a9743c", True)


@mueble("televisor_chico")
def _():
    p = P()
    t = televisor(0.44, 0.33, 0.3, ROJO, False)
    tubo(p, codo([(-0.12, t, 0), (-0.12, t + 0.05, 0), (0.12, t + 0.05, 0), (0.12, t, 0)], 0.03, 3), 0.007, "metal", "c9c7be", 6)
    tubo(p, [(0.15, t, -0.1), (0.24, t + 0.3, -0.14)], 0.003, "metal", "c9c7be", 5)


@mueble("mesa_tele")
def _():
    c = "7a4a2a"
    patas(0.72, 0.3, 0.2, 0.02, c)
    hueco(0, 0.2, 0.2, 0.86, 0.34, 0.42, c, div=(0.0,))
    puerta(1, 0.212, 0.205, 0.2, 0.42, 0.33, "d", c)
    b = parte("botin", (0.2, 0.3, 0))
    libros(b, 0.2, 0.22, 0.14, 0.34, 0.23, 0.16, "lomos_varios")
    libros(P(), -0.24, 0.22, 0.14, 0.24, 0.2, 0.16, "lomos_varios2")
    libro(P(), -0.08, 0.22, 0.03, 0.15, 0.03, 0.21, "31452f")


@mueble("radio_valvulas")
def _():
    p = P()
    with detalle(0.6):
        extruir(p, redondeo(0.54, 0.33, 0.05, 4, 0, 0.175), -0.12, 0.1, "chapa", "7a3d1e", 0.012, 2)
        caja(p, (0, 0.225, 0.103), (0.46, 0.17, 0.008), "tela", "b79a5c", 0.003)
        s = parte("luz", (0, 0.09, 0.1))
        cartel(s, (0, 0.105, 0.1015), 0.3, 0.055, "dial_radio")
        for k in (-1, 1):
            perilla(p, k * 0.2, 0.09, 0.1, 0.024, "e6d9b8")
            caja(p, (k * 0.2, 0.006, 0), (0.05, 0.012, 0.18), "goma", "2a2724", 0)
        for k in range(5):
            caja(p, (-0.08 + 0.04 * k, 0.055, 0.106), (0.03, 0.014, 0.014), "plastico", "e6d9b8", 0.003)
        caja(p, (0, 0.33, 0.104), (0.2, 0.006, 0.01), "metal", LATON, 0)


@mueble("radio_punto")
def _():
    # la radio de cable: un solo canal y no se apaga del todo
    p = P()
    with detalle(0.5):
        extruir(p, redondeo(0.26, 0.18, 0.03, 3, 0, 0.095), -0.04, 0.05, "plastico", "d8cba8", 0.01, 2)
        for k in range(9):
            caja(p, (-0.03, 0.05 + 0.012 * k, 0.051), (0.16, 0.005, 0.005), "plastico", "3a3632", 0)
        perilla(p, 0.09, 0.05, 0.05, 0.02, ROJO)
        s = parte("luz", (0.09, 0.13, 0.05))
        caja(s, (0.09, 0.13, 0.051), (0.02, 0.02, 0.006), "luz", "a8261c", 0)


@mueble("tocadiscos")
def _():
    p = P()
    with detalle(0.6):
        caja(p, (0, 0.07, 0), (0.4, 0.12, 0.34), "tela", "7c241b", 0.012)
        caja(p, (0, 0.131, 0), (0.38, 0.006, 0.32), "plastico", "d8cba8", 0)
        t = parte("ta1", (0, 0.135, -0.17))
        caja(t, (0, 0.30, -0.175), (0.4, 0.34, 0.03), "tela", "7c241b", 0.012)
        d = parte("disco", (-0.05, 0.138, 0.0))
        disco(d, (-0.05, 0.142, 0), "y", 0.14, 0.012, "goma", "1c1a18", 20)
        with mover(-0.05, 0.1495, 0, rx=-90):
            lam, u0, v0, u1, v1, _ = T.REG["disco_vinilo"]
            c = d.vert((0, 0, 0)); N = 20
            a = [d.vert((0.138 * math.cos(k * 2 * math.pi / N), 0.138 * math.sin(k * 2 * math.pi / N), 0)) for k in range(N)]
            uv = [((u0 + u1) / 2 + (u1 - u0) * .49 * math.cos(k * 2 * math.pi / N), 1 - (v0 + v1) / 2 + (v1 - v0) * .49 * math.sin(k * 2 * math.pi / N)) for k in range(N)]
            for k in range(N):
                d.cara([c, a[k], a[(k + 1) % N]], lam, [((u0 + u1) / 2, 1 - (v0 + v1) / 2), uv[k], uv[(k + 1) % N]], None)
        q = parte("aguja", (0.15, 0.15, -0.11))
        rev(q, (0.15, 0.134, -0.11), "y", [(0.02, 0), (0.02, 0.03), (0, 0.032)], "metal", "c9c7be", 10)
        tubo(q, [(0.15, 0.16, -0.11), (0.14, 0.16, 0.05), (0.1, 0.155, 0.09)], 0.005, "metal", "c9c7be", 6)
        caja(q, (0.095, 0.152, 0.095), (0.02, 0.012, 0.03), "plastico", "2a2724", 0)
        perilla(p, -0.12, 0.05, 0.168, 0.014, "e6d9b8")
        perilla(p, 0.12, 0.05, 0.168, 0.014, "e6d9b8")


def sofa(w, c, brazo="chapa", mantita=None, cam=NOGAL):
    p = P()
    d = 0.86
    caja(p, (0, 0.2, 0.02), (w - 0.1, 0.16, d - 0.14), "chapa", tono(cam, 0.6), 0.004)
    for sx in (-1, 1):
        for sz in (-0.3, 0.33):
            pata(sx * (w / 2 - 0.12), sz, 0.13, 0.024, cam, 0.02)
    n = 2 if w < 1.7 else 3 if w > 2.0 else 2
    cw = (w - 0.18) / n
    for k in range(n):
        x = -(w - 0.18) / 2 + cw * (k + 0.5)
        cojin(p, (x, 0.35, 0.1), (cw - 0.01, 0.16, 0.66), c)
        with mover(x, 0.62, -0.27, rx=-12):
            with mover(0, 0, 0, rx=90):
                cojin(p, (0, 0, 0), (cw - 0.01, 0.16, 0.5), tono(c, 0.92))
        for (bx, by) in ((-0.15, 0.1), (0.15, 0.1), (-0.15, -0.08), (0.15, -0.08)):
            pass
    for s in (-1, 1):
        if brazo == "chapa":
            caja(p, (s * (w / 2 - 0.045), 0.42, 0.04), (0.05, 0.36, d - 0.14), "chapa", cam, 0.01)
            caja(p, (s * (w / 2 - 0.045), 0.615, 0.04), (0.09, 0.03, d - 0.1), "chapa", cam, 0.01)
        else:
            with mover(s * (w / 2 - 0.09), 0, 0):
                cojin(p, (0, 0.4, 0.04), (0.17, 0.42, d - 0.12), c, inflado=0.9)
    caja(p, (0, 0.55, -0.4), (w - 0.1, 0.62, 0.03), "tela", tono(c, 0.7), 0.01)
    if mantita:
        with mover(-w * 0.2, 0, 0):
            z = [(0.435, 0.44), (0.45, 0.15), (0.46, -0.1), (0.7, -0.2), (0.905, -0.28), (0.9, -0.42), (0.6, -0.43)]
            a = []
            for (y, zz) in z:
                a.append([p.vert((-0.3, y + 0.012, zz)), p.vert((0.3, y + 0.012, zz + 0.01))])
            for i in range(len(z) - 1):
                v = [a[i][0], a[i][1], a[i + 1][1], a[i + 1][0]]
                lam, u0, v0, u1, v1, _ = T.REG[mantita]
                p.cara(v, lam, [(u0, 1 - v0 - (v1 - v0) * i / 6), (u1, 1 - v0 - (v1 - v0) * i / 6), (u1, 1 - v0 - (v1 - v0) * (i + 1) / 6), (u0, 1 - v0 - (v1 - v0) * (i + 1) / 6)], None)


mueble("sofa_cama")(lambda: sofa(1.9, "8a5a34", "chapa", "alfombra_verde"))
mueble("sofa_verde")(lambda: sofa(1.75, "4f6a52", "chapa"))
mueble("sofa_rojo")(lambda: sofa(2.1, "7c2a20", "tela"))
mueble("sillon")(lambda: sofa(0.82, "8a5a34", "chapa"))
mueble("sillon_verde")(lambda: sofa(0.82, "4f6a52", "chapa"))
mueble("sillon_rojo")(lambda: sofa(0.95, "7c2a20", "tela"))


@mueble("mecedora")
def _():
    p = P()
    c = "6a3f22"
    for s in (-1, 1):
        tubo(p, [(s * 0.24, 0.13 * (t * t), t * 0.42) for t in (-1, -.6, -.3, 0, .3, .6, 1)], 0.014, "chapa", c, 6)
        tubo(p, [(s * 0.24, 0.03, 0.2), (s * 0.24, 0.6, 0.22), ], 0.016, "chapa", c, 7)
        tubo(p, [(s * 0.24, 0.03, -0.18), (s * 0.22, 0.44, -0.2), (s * 0.21, 1.05, -0.36)], 0.016, "chapa", c, 7)
        tubo(p, [(s * 0.24, 0.62, 0.26), (s * 0.23, 0.6, 0), (s * 0.215, 0.62, -0.25)], 0.018, "chapa", c, 7)
    caja(p, (0, 0.41, 0), (0.46, 0.03, 0.44), "chapa", c, 0.008)
    cojin(p, (0, 0.45, 0.0), (0.42, 0.05, 0.4), "a8261c")
    for k in range(5):
        x = -0.14 + 0.07 * k
        tubo(p, [(x, 0.43, -0.2), (x, 1.0, -0.35)], 0.009, "chapa", c, 5)
    caja(p, (0, 1.02, -0.355), (0.5, 0.09, 0.02), "chapa", c, 0.006)


@mueble("mesa_ratona")
def _():
    patas(0.8, 0.36, 0.42, 0.02, "7a4a2a", 0.05)
    p = P()
    extruir_ = redondeo(1.05, 0.55, 0.12, 5)
    with mover(0, 0.42, 0, rx=-90):
        extruir(p, extruir_, 0, 0.025, "chapa", "8a4a26", 0.006)
    caja(p, (0, 0.25, 0), (0.72, 0.014, 0.34), "chapa", "7a4a2a", 0)
    papeles(p, 0.12, 0.257, 0, 0.02, "diario", 12, 0.25, 0.3)


@mueble("mesa_comedor")
def _():
    p = P()
    c = "7a3d1e"
    patas(1.15, 0.6, 0.72, 0.03, c, 0.04)
    caja(p, (0, 0.735, 0), (1.4, 0.03, 0.82), "chapa", c, 0.01)
    for s in (-1, 1):
        caja(p, (0, 0.68, s * 0.31), (1.12, 0.08, 0.02), "chapa", c, 0)
        caja(p, (s * 0.58, 0.68, 0), (0.02, 0.08, 0.6), "chapa", c, 0)
    # carpetita tejida
    with mover(0, 0.751, 0, rx=-90, rz=20):
        extruir(p, [(0.22 * (1 + 0.1 * (k % 2)) * math.cos(k * math.pi / 12), 0.22 * (1 + 0.1 * (k % 2)) * math.sin(k * math.pi / 12)) for k in range(24)], 0, 0.002, "tela", "e6d9b8", 0)


@mueble("mesa_redonda")
def _():
    p = P()
    c = "8a5a34"
    disco(p, (0, 0.735, 0), "y", 0.5, 0.03, "chapa", c, 26)
    rev(p, (0, 0, 0), "y", [(0.05, 0.08), (0.075, 0.12), (0.045, 0.2), (0.06, 0.45), (0.04, 0.62), (0.09, 0.72)], "chapa", c, 12)
    for k in range(4):
        with mover(ry=45 + 90 * k):
            tubo(p, [(0.03, 0.16, 0), (0.2, 0.12, 0), (0.34, 0.02, 0)], [0.03, 0.026, 0.02], "chapa", c, 7)
    # mantel tejido que cuelga en puntas
    with mover(0, 0.752, 0, ry=45):
        v = p.vert((0, 0.001, 0))
        N = 16
        a = []
        for k in range(N):
            an = k * 2 * math.pi / N
            r = 0.5 if k % 4 == 0 else 0.4
            a.append(p.vert((r * math.cos(an), 0.001, r * math.sin(an))))
        for k in range(N):
            p.cara([v, a[(k + 1) % N], a[k]], "tela", [(0, 0), (0.5 * math.cos(k * .39), 0.5 * math.sin(k * .39)), (0.5 * math.cos(k * .39 - .39), 0.5 * math.sin(k * .39 - .39))], T._t("e6d9b8"))


def estanteria(w, h, c, filas, estilo):
    n = len(filas)
    paso = (h - 0.12) / n
    hueco(0, 0.0, 0.15, w, h, 0.3, c, baldas=[0.08 + paso * k for k in range(n)])
    p, b = P(), None
    caja(p, (0, 0.04, 0.135), (w - 0.036, 0.08, 0.016), "chapa", tono(c, 0.7), 0)
    for k, f in enumerate(filas):
        y = 0.088 + paso * k
        hh = min(paso - 0.05, 0.26)
        if f == "i":
            libros(p, 0, y, 0.1, w - 0.045, hh, 0.17, "lomos_iguales")
        elif f == "v":
            ww = w * 0.62
            libros(p, -(w - 0.045 - ww) / 2, y, 0.1, ww, hh, 0.17, "lomos_varios")
            if b is None:
                b = parte("botin", (0, y, 0))
            for i in range(3):
                libro(b, w * 0.3, y + i * 0.032, 0.02, 0.15, 0.03, 0.21, ("31452f", "7c241b", "1f2c42")[i], 8 * i)
        elif f == "w":
            libros(p, w * 0.12, y, 0.1, w * 0.68, hh, 0.17, "lomos_varios2")
            vajilla(p, -w / 2, -w * 0.22, y, 0, 2)
        elif f == "c":
            if b is None:
                b = parte("botin", (0, y, 0))
            vajilla(b, -w / 2, w / 2, y, 0, k)
    caja(p, (0, h + 0.008, 0), (w + 0.02, 0.018, 0.32), "chapa", c, 0.004)


mueble("estanteria_tomos")(lambda: estanteria(0.9, 1.95, "7a4a2a", "iiviii", 0))
mueble("estanteria")(lambda: estanteria(0.85, 1.75, "a9743c", "vwcvw", 0))
mueble("estanteria_baja")(lambda: estanteria(1.1, 0.85, "8a5a34", "vi", 0))
mueble("estanteria_angosta")(lambda: estanteria(0.5, 1.9, "6a3f22", "vicvi", 0))


@mueble("vitrina_cristal")
def _():
    c = "6a3018"
    patas(0.72, 0.28, 0.14, 0.022, c, 0.02)
    hueco(0, 0.14, 0.18, 0.86, 1.4, 0.36, c, baldas=(0.38, 0.72, 1.06))
    b = parte("botin", (0, 1, 0))
    for (y, k) in ((0.53, 0), (0.87, 1), (1.21, 3)):
        vajilla(b, -0.42, 0.42, y, 0, k)
    puerta(1, -0.213, 0.525, 0.18, 0.425, 1.01, "i", c, vidrio=True)
    puerta(2, 0.213, 0.525, 0.18, 0.425, 1.01, "d", c, vidrio=True)
    cajon(1, 0, 0.145, 0.18, 0.85, 0.185, 0.3, c, tir="dos")
    cajon(2, 0, 0.33, 0.18, 0.85, 0.185, 0.3, c, tir="dos")
    caja(P(), (0, 1.555, 0), (0.92, 0.03, 0.42), "chapa", c, 0.008)


def pantalla_flecos(p, y, r0, r1, h, col, fl=0.07):
    n = 18
    for (rr0, rr1, inv) in ((r1, r0, 0),):
        rev(p, (0, y, 0), "y", [(rr0, 0), (rr0 * 0.86, h * 0.4), (rr1, h)], "tela", col, n)
        rev(p, (0, y, 0), "y", [(rr1 - 0.003, h), (rr0 * 0.86 - 0.003, h * 0.4), (rr0 - 0.003, 0)], "tela", tono(col, 1.4), n)
    for q in p.f[-n * 2:]:
        q[0].reverse(); q[2].reverse()
    N = 40
    for k in range(N):
        a = 2 * math.pi * k / N
        x, z = r1 * math.cos(a), r1 * math.sin(a)
        dx, dz = -0.006 * math.sin(a), 0.006 * math.cos(a)
        v = [p.vert(q) for q in ((x - dx, y, z - dz), (x + dx, y, z + dz), (x + dx * .7, y - fl, z + dz * .7), (x - dx * .7, y - fl, z - dz * .7))]
        p.cara(v, "hoja", [(0, 0)] * 4, T._t("d8b050"))


@mueble("lampara_pie")
def _():
    p = P()
    disco(p, (0, 0.02, 0), "y", 0.15, 0.04, "chapa", "5a3018", 20)
    rev(p, (0, 0.04, 0), "y", [(0.03, 0), (0.018, 0.06), (0.012, 0.3), (0.022, 0.5), (0.012, 0.55), (0.012, 1.25)], "chapa", "5a3018", 10)
    s = parte("luz", (0, 1.38, 0))
    bola(s, (0, 1.4, 0), 0.045, "luz", "e8dfc0", 10, 8, 1.2)
    pantalla_flecos(p, 1.3, 0.12, 0.24, 0.28, "b8452e")


@mueble("lampara_mesa")
def _():
    p = P()
    rev(p, (0, 0, 0), "y", [(0, 0), (0.07, 0), (0.075, 0.015), (0.03, 0.04), (0.045, 0.1), (0.05, 0.14), (0.02, 0.2), (0.01, 0.22), (0.01, 0.26)], "loza", "5f7a63", 14)
    s = parte("luz", (0, 0.3, 0))
    bola(s, (0, 0.31, 0), 0.03, "luz", "e8dfc0", 8, 6, 1.2)
    pantalla_flecos(p, 0.25, 0.07, 0.14, 0.16, "d0a24a", 0.035)


@mueble("lampara_techo", False)
def _():
    # cuelga: el origen es el techo
    p = P()
    disco(p, (0, -0.015, 0), "y", 0.05, 0.03, "metal", LATON, 12)
    tubo(p, [(0, -0.02, 0), (0, -0.4, 0)], 0.004, "goma", "2a2724", 5)
    s = parte("luz", (0, -0.47, 0))
    bola(s, (0, -0.49, 0), 0.04, "luz", "e8dfc0", 10, 8, 1.2)
    pantalla_flecos(p, -0.56, 0.05, 0.25, 0.17, "c9732e", 0.06)


@mueble("bombita_techo", False)
def _():
    p = P()
    tubo(p, [(0, 0, 0), (0.01, -0.2, 0), (0, -0.38, 0)], 0.004, "goma", "2a2724", 5)
    rev(p, (0, -0.42, 0), "y", [(0.012, 0), (0.016, 0.01), (0.016, 0.045), (0, 0.05)], "loza", NEGRO, 8)
    s = parte("luz", (0, -0.46, 0))
    bola(s, (0, -0.46, 0), 0.032, "luz", "e8dfc0", 10, 8, 1.25)


def maceta(p, r, h, c="9a5a38"):
    rev(p, (0, 0, 0), "y", [(0, 0), (r * 0.7, 0), (r * 0.95, h * 0.85), (r * 1.05, h * 0.86), (r * 1.05, h), (r * 0.92, h), (r * 0.9, h * 0.88), (0, h * 0.88)], "loza", c, 14)
    rev(p, (0, h * 0.885, 0), "y", [(r * 0.9, 0), (0, 0.004)], "goma", "3a2c1e", 14)


def hoja(p, base, dir_, l, w, col, cae=0.3, n=3):
    base, d = Vector(base), Vector(dir_).normalized()
    lado = d.cross(Vector((0, 1, 0)))
    lado = lado.normalized() if lado.length > 0.01 else Vector((1, 0, 0))
    prev = None
    for i in range(n + 1):
        t = i / n
        c = base + d * l * t - Vector((0, 1, 0)) * cae * l * t * t
        an = w * math.sin(math.pi * min(0.97, 0.12 + 0.85 * t))
        a, b = p.vert(c - lado * an), p.vert(c + lado * an)
        if prev:
            p.cara([prev[0], prev[1], b, a], "hoja", [(0, 0)] * 4, tono(col, 0.7 + 0.5 * t))
        prev = (a, b)


@mueble("planta_ficus")
def _():
    p = P()
    maceta(p, 0.17, 0.28)
    for k in range(3):
        x, z = 0.03 * math.cos(k * 2.1), 0.03 * math.sin(k * 2.1)
        top = Vector((x * 5, 0.95 + 0.18 * k, z * 5))
        tubo(p, [(x, 0.24, z), (x * 2, 0.6, z * 2), top], [0.012, 0.009, 0.005], "madera", "6a5238", 5)
        for i in range(15):
            t = 0.25 + 0.75 * i / 14
            c = Vector((x, 0.24, z)).lerp(top, t)
            a = i * 2.4 + k
            hoja(p, c, (math.cos(a), 0.5, math.sin(a)), rng.uniform(.17, .25), 0.045, rng.choice(("35502a", "3f5f30", "57682f", "6a6a34")), 0.5)


@mueble("planta_cactus")
def _():
    p = P()
    maceta(p, 0.07, 0.1, "7f8a80")
    rev(p, (0, 0.085, 0), "y", [(0.028, 0), (0.036, 0.04), (0.035, 0.12), (0.02, 0.155), (0, 0.16)], "loza", "4a6a3a", 9)
    rev(p, (0.045, 0.14, 0.005), "y", [(0.01, 0), (0.017, 0.015), (0.016, 0.05), (0, 0.065)], "loza", "557542", 7)
    tubo(p, [(0.03, 0.14, 0), (0.047, 0.145, 0.005)], 0.01, "loza", "557542", 6)
    rev(p, (0, 0.245, 0), "y", [(0.006, 0), (0.018, 0.01), (0, 0.006)], "loza", ROJO, 6)


@mueble("planta_geranio")
def _():
    p = P()
    maceta(p, 0.08, 0.13)
    for i in range(16):
        a = i * 2.4
        hoja(p, (0, 0.115, 0), (math.cos(a), 0.9 + 0.8 * (i % 3), math.sin(a)), rng.uniform(.12, .2), 0.035, rng.choice(("3f5f30", "4a6a34", "7a6a34")), 0.4)
    for k in range(4):
        tubo(p, [(0, 0.115, 0), (0.03 * math.cos(k * 1.7), 0.22, 0.03 * math.sin(k * 1.7)), (0.06 * math.cos(k * 1.7), 0.285 + 0.02 * k, 0.06 * math.sin(k * 1.7))], 0.003, "hoja", "4a6a34", 4)
        with mover(0.06 * math.cos(k * 1.7), 0.29 + 0.02 * k, 0.06 * math.sin(k * 1.7)):
            bola(p, (0, 0, 0), 0.024, "tela", ROJO, 7, 5, 0.8)


@mueble("planta_muerta")
def _():
    p = P()
    maceta(p, 0.12, 0.2, "8a8f88")
    for k in range(5):
        a = k * 1.26
        tubo(p, [(0, 0.17, 0), (0.07 * math.cos(a), 0.4 + 0.05 * k, 0.07 * math.sin(a)), (0.2 * math.cos(a), 0.42 - 0.03 * k, 0.2 * math.sin(a))], [0.006, 0.004, 0.002], "madera", "7a6444", 4)
        hoja(p, (0.18 * math.cos(a), 0.43 - 0.03 * k, 0.18 * math.sin(a)), (math.cos(a), -0.8, math.sin(a)), 0.13, 0.02, "7a5a30", 0.6)
    with mover(0.05, 0.18, 0.09, rx=-15):
        caja(p, (0, 0.05, 0), (0.08, 0.05, 0.003), "impresos", None, 0) if False else cartel(p, (0, 0.07, 0), 0.14, 0.07, "letrero_almuerzo")
        caja(p, (0, 0.02, -0.004), (0.01, 0.1, 0.004), "madera", ROBLE, 0)


@mueble("piano")
def _():
    p = P()
    c = "2e1c14"
    caja(p, (0, 0.62, -0.13), (1.46, 1.24, 0.32), "chapa", c, 0.012, sub=0.6)
    caja(p, (0, 1.255, -0.12), (1.52, 0.03, 0.38), "chapa", c, 0.008)
    caja(p, (0, 0.64, 0.14), (1.46, 0.07, 0.3), "chapa", c, 0.006)
    for s in (-1, 1):
        caja(p, (s * 0.71, 0.72, 0.13), (0.05, 0.13, 0.32), "chapa", c, 0.01)
        tubo(p, [(s * 0.68, 0, 0.25), (s * 0.68, 0.3, 0.22), (s * 0.68, 0.61, 0.24)], [0.03, 0.022, 0.034], "chapa", c, 8)
    n = 36
    for k in range(n):
        x = -0.665 + 1.33 * (k + 0.5) / n
        if k not in (9, 21, 22):
            caja(p, (x, 0.688, 0.19), (1.33 / n - 0.002, 0.024, 0.14), "loza", "e0d6b8", 0)
        if k % 7 not in (2, 6) and k < n - 1:
            caja(p, (x + 0.665 / n, 0.705, 0.155), (0.018, 0.024, 0.085), "loza", "14120f", 0)
    caja(p, (0, 0.93, 0.045), (0.7, 0.24, 0.012), "chapa", "4a2a1c", 0.003)
    papeles(p, 0.0, 0.0, 0.0, 0.0, "carta") if False else cartel(p, (0.1, 0.93, 0.053), 0.2, 0.22, "carta")
    for k in (-0.06, 0.06):
        caja(p, (k, 0.06, 0.09), (0.03, 0.012, 0.12), "metal", LATON, 0.003)


@mueble("reloj_pie")
def _():
    c = "5a3018"
    p = P()
    caja(p, (0, 0.17, 0), (0.42, 0.34, 0.28), "chapa", c, 0.01)
    hueco(0, 0.34, 0.11, 0.32, 0.95, 0.22, c)
    caja(p, (0, 1.49, 0), (0.42, 0.42, 0.28), "chapa", c, 0.01)
    extruir(p, [(-0.23, 1.7), (0.23, 1.7), (0.23, 1.73), (0.1, 1.79), (0, 1.82), (-0.1, 1.79), (-0.23, 1.73)], -0.14, 0.15, "chapa", c, 0.006)
    cartel(p, (0, 1.49, 0.1415), 0.34, 0.34, "reloj_pared")
    q = parte("pendulo", (0, 1.25, 0.02))
    tubo(q, [(0, 1.25, 0.02), (0, 0.62, 0.02)], 0.004, "metal", LATON, 5)
    disco(q, (0, 0.6, 0.02), "z", 0.065, 0.016, "metal", LATON, 16)
    puerta(1, 0, 0.35, 0.11, 0.31, 0.93, "d", c, vidrio=True)


@mueble("acordeon")
def _():
    p = P()
    with detalle(0.5):
        for s in (-1, 1):
            caja(p, (s * 0.17, 0.15, 0), (0.1, 0.3, 0.17), "plastico", ROJO, 0.015)
            for k in range(4):
                caja(p, (s * 0.17, 0.05 + 0.065 * k, 0.087), (0.05, 0.02, 0.004), "metal", "c9c7be", 0)
        for k in range(8):
            caja(p, (-0.112 + 0.032 * k, 0.15, 0), (0.024, 0.28, 0.16), "tela", "2a2724" if k % 2 else "6a2018", 0.006)
        for k in range(12):
            caja(p, (0.226, 0.03 + 0.022 * k, 0.02), (0.012, 0.018, 0.08), "loza", BLANCO, 0)


@mueble("guitarra")
def _():
    # apoyada contra la pared
    p = P()
    with mover(0, 0.0, 0.06, rx=-9):
        con = [(0, 0.0)] + [(0.19 * math.sin(a) * (1 - 0.0), 0.2 - 0.2 * math.cos(a)) for a in [k * math.pi / 9 for k in range(1, 6)]] + [(0.115, 0.33), (0.135, 0.42), (0.1, 0.49), (0.03, 0.505)]
        con = con + [(-x, y) for (x, y) in reversed(con[1:])]
        extruir(p, con, -0.045, 0.045, "chapa", "c07a34", 0.006)
        disco(p, (0, 0.33, 0.0455), "z", 0.045, 0.002, "loza", "1c1410", 14)
        caja(p, (0, 0.7, 0.05), (0.05, 0.5, 0.016), "chapa", "3a2418", 0.003)
        caja(p, (0, 0.98, 0.04), (0.075, 0.13, 0.014), "chapa", "3a2418", 0.004)
        caja(p, (0, 0.17, 0.05), (0.1, 0.018, 0.01), "chapa", "3a2418", 0)
        for k in range(5):      # eran siete cuerdas; quedan cinco
            caja(p, (-0.016 + 0.008 * k, 0.56, 0.061), (0.001, 0.78, 0.001), "metal", "d8d6ce", 0)


@mueble("ajedrez")
def _():
    p = P()
    with detalle(0.4):
        caja(p, (0, 0.012, 0), (0.36, 0.024, 0.36), "chapa", "7a4a2a", 0.004)
        with mover(0, 0.0248, 0, rx=-90):
            cartel(p, (0, 0, 0), 0.34, 0.34, "tablero")
        for (i, j, t) in ((0, 0, 3), (4, 0, 5), (7, 0, 3), (1, 1, 1), (3, 2, 1), (5, 1, 1), (6, 3, 1), (2, 4, 2), (4, 7, 5), (0, 6, 1), (1, 5, 1), (5, 5, 1), (6, 6, 1), (3, 7, 4)):
            c = "d8c090" if j < 4 else "3a2014"
            x, z = -0.133 + 0.038 * i, -0.133 + 0.038 * j
            h = 0.03 + 0.009 * t
            rev(p, (x, 0.025, z), "y", [(0.013, 0), (0.012, 0.006), (0.006, 0.012), (0.005, h * 0.7), (0.009, h * 0.75), (0.008, h * 0.9), (0, h)], "loza", c, 7)


@mueble("matrioshkas")
def _():
    p = P()
    with detalle(0.3):
        for k, (x, e) in enumerate(((-0.1, 1.0), (0.0, 0.78), (0.075, 0.58), (0.13, 0.4))):
            c = (ROJO, "3f6a8a", OCRE, VERDE)[k]
            rev(p, (x, 0, 0.0), "y", [(0, 0), (0.035 * e, 0), (0.05 * e, 0.045 * e), (0.044 * e, 0.09 * e), (0.028 * e, 0.112 * e), (0.034 * e, 0.135 * e), (0.028 * e, 0.16 * e), (0, 0.172 * e)], "loza", c, 12)
            with mover(x, 0.136 * e, 0.02 * e):
                bola(p, (0, 0, 0), 0.0185 * e, "loza", "e8cfa8", 8, 6)
            with mover(x, 0.05 * e, 0.028 * e):
                bola(p, (0, 0, 0), 0.026 * e, "loza", "e6d9b8", 8, 6, 1.1)


# alfombras: suelo y pared
def alfombra(w, d, clave, pared=False):
    p = P()
    lam, u0, v0, u1, v1, _ = T.REG[clave]
    nx, nz = 8, 6
    N = []
    for j in range(nz + 1):
        f = []
        for i in range(nx + 1):
            x, z = w * (i / nx - 0.5), d * (j / nz - 0.5)
            y = 0.012 + (0.004 * math.sin(i * 1.9 + j) if not pared else 0)
            if pared:
                f.append(p.vert((x, d / 2 - z - 0.012 * math.sin(math.pi * i / nx * 3) * (z < 0) , 0.012 + 0.012 * abs(math.sin(i * 1.7)) * (j / nz))))
            else:
                f.append(p.vert((x, y, z)))
        N.append(f)
    for j in range(nz):
        for i in range(nx):
            f = [N[j][i], N[j + 1][i], N[j + 1][i + 1], N[j][i + 1]]
            p.cara(f, lam, [(u0 + (u1 - u0) * a / nx, 1 - v0 - (v1 - v0) * b / nz) for (a, b) in ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j))])
    n = int(d / 0.035)
    for s in (-1, 1):       # flecos en los lados cortos
        for k in range(n):
            t = -d / 2 + d * (k + 0.5) / n
            a = s * w / 2
            q = [(a, 0.01, t - 0.009), (a, 0.01, t + 0.009), (a + s * 0.05, 0.004, t + 0.012), (a + s * 0.05, 0.004, t - 0.005)]
            if pared:
                q = [(x, d / 2 - z, y + 0.004) for (x, y, z) in q]
            p.cara([p.vert(o) for o in (q if s > 0 else q[::-1])], "hoja", [(0, 0)] * 4, T._t("cdb98a"))


for c in ("roja", "verde", "azul"):
    mueble("alfombra_" + c, True, 0.3, 0.1)(lambda: alfombra(2.1, 1.4, "alfombra_" + c))
    mueble("alfombra_pared_" + c, False, 0.3, 0.0)(lambda: alfombra(1.9, 1.25, "alfombra_" + c, True))
mueble("alfombra_pared_osos", False, 0.3, 0.0)(lambda: alfombra(1.8, 1.2, "alfombra_osos", True))
mueble("alfombra_camino", True, 0.3, 0.1)(lambda: alfombra(2.4, 0.75, "alfombra_roja"))

for (k, cl, w, h, t) in (("cuadro_lago", "cuadro_lago", 0.62, 0.46, "8a5a34"), ("cuadro_tractor", "cuadro_tractor", 0.7, 0.52, LATON), ("foto_familia", "foto_familia", 0.3, 0.38, "5a3018"),
                         ("retrato_lider", "retrato", 0.42, 0.54, "7a1f18"), ("diploma", "diploma", 0.3, 0.3, "8a5a34")):
    mueble(k, False)(lambda: marco_cuadro(P(), w, h, cl, t))


@mueble("reloj_pared", False)
def _():
    p = P()
    disco(p, (0, 0.16, 0.02), "z", 0.16, 0.04, "plastico", "a8261c", 24, 0.01)
    lam, u0, v0, u1, v1, _ = T.REG["reloj_pared"]
    N = 24
    c = p.vert((0, 0.16, 0.0405))
    a = [p.vert((0.145 * math.cos(k * 2 * math.pi / N), 0.16 + 0.145 * math.sin(k * 2 * math.pi / N), 0.0405)) for k in range(N)]
    uv = [((u0 + u1) / 2 + (u1 - u0) * .49 * math.cos(k * 2 * math.pi / N), 1 - (v0 + v1) / 2 + (v1 - v0) * .49 * math.sin(k * 2 * math.pi / N)) for k in range(N)]
    for k in range(N):
        p.cara([c, a[k], a[(k + 1) % N]], lam, [((u0 + u1) / 2, 1 - (v0 + v1) / 2), uv[k], uv[(k + 1) % N]])


def papel_pared(clave, w, h):
    """Cartel clavado directamente a la pared, con las puntas levantadas."""
    p = P()
    lam, u0, v0, u1, v1, _ = T.REG[clave]
    n, m = 4, 5
    g = []
    for j in range(m + 1):
        g.append([p.vert((w * (i / n - .5), h * j / m, 0.004 + 0.02 * (abs(i / n - .5) * 2) ** 3 * (abs(j / m - .5) * 2) ** 3)) for i in range(n + 1)])
    for j in range(m):
        for i in range(n):
            p.cara([g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]], lam, [(u0 + (u1 - u0) * a / n, 1 - v1 + (v1 - v0) * b / m) for (a, b) in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))])


for c in ("cola", "formulario", "calla", "planta", "papa", "moneda", "dientes", "escuela"):
    mueble("cartel_" + c, False)(lambda: papel_pared("cartel_" + c, 0.5, 0.7))
mueble("calendario", False)(lambda: papel_pared("calendario", 0.26, 0.36))

terminar()
