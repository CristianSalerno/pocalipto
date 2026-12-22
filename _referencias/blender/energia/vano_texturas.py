# TEXTURAS DEL VANO DEL MOTOR (22/12/2026): propias, hechas con ruido y texto. Para mirar de muy cerca.
#   python3 _referencias/blender/energia/vano_texturas.py <repo>
# Guarda assets/energia/texturas/vano_*.jpg y vano_regiones.json (dónde está cada calco dentro de la lámina).
import json
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import texturas as X                       # solo usa sus funciones (sus texturas se generan bajo __main__)
from texturas import C, chorrear, color_oxido, guardar, mezcla, orm, paso, relieve, ruido

N = 1024


def rayones(n, cuantos, semilla, largo=(10, 80), giro=0.6):
    im = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(im)
    r = np.random.default_rng(semilla)
    for _ in range(cuantos):
        x, y, a, l, t = r.uniform(0, n), r.uniform(0, n), r.normal(0, giro), r.uniform(*largo), int(r.uniform(50, 200))
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                d.line([x + ox, y + oy, x + ox + l * np.cos(a), y + oy + l * np.sin(a)], fill=t)
    return np.asarray(im.filter(ImageFilter.GaussianBlur(0.5))) / 255.0


def chapas():
    """Chapa pintada del vano: pintura opaca, polvo, chorreado, grasa y óxido por saltaduras."""
    n = N
    g, m, f = ruido(n, 2.1, 301), ruido(n, 1.3, 302), ruido(n, 0.6, 303)
    v = ruido(n, 1.8, 305, ax=0.5, ay=6)
    campo = g * 0.55 + m * 0.33 + f * 0.12
    ox = paso(0.755, 0.775, campo)
    im = paso(0.725, 0.755, campo) * (1 - ox)                    # imprimación gris a la vista
    pic = paso(0.982, 0.990, ruido(n, 0.75, 308)) * paso(0.3, 0.8, g)
    ox = np.maximum(ox, pic)
    ch = chorrear(ox, 130, 0.975) * (1 - ox) * paso(0.35, 0.85, ruido(n, 1.2, 309, ax=0.4, ay=7))
    ray = rayones(n, 70, 310)
    grasa = paso(0.60, 0.88, ruido(n, 1.9, 311) * 0.75 + m * 0.25)
    oxc = color_oxido(n, 320)
    for nombre, base in (("vano_chapa.jpg", "4f7f7a"), ("vano_chapa_e.jpg", "b9b6aa")):
        b = C(base)
        col = np.ones((n, n, 3)) * b * (0.90 + 0.14 * f)[..., None]
        col = mezcla(col, b * 0.55 + 0.27, paso(0.4, 1, m) * 0.35)
        col = mezcla(col, C("8f7c60"), paso(0.40, 1.0, v) * 0.42 + paso(0.5, 1, g) * 0.15)   # polvo
        col = mezcla(col, C("c0bdb2"), ray * 0.45)
        col = mezcla(col, C("8d8a80"), im * 0.8)
        col = mezcla(col, C("241d16"), grasa * 0.62)
        col = mezcla(col, C("70401f"), ch * 0.65)
        col = mezcla(col, oxc, ox)
        guardar(nombre, col)
    rug = 0.46 + 0.14 * f + 0.20 * paso(0.4, 1, v) - 0.12 * grasa
    guardar("vano_chapa_orm.jpg", orm(np.maximum(rug, 0.93 * ox)))
    guardar("vano_chapa_relieve.jpg", relieve(-ox * 0.9 - im * 0.35 + f * 0.25 * ox + f * 0.05 + grasa * 0.12, 1.5))


def fundido():
    """Aluminio de fundición: grano de arena, aceite quemado, polvo pegado."""
    n = N
    g, m, f, p = ruido(n, 2.0, 331), ruido(n, 1.2, 332), ruido(n, 0.45, 333), ruido(n, 0.9, 334)
    v = ruido(n, 1.7, 335, ax=0.5, ay=5)
    col = mezcla(C("7d7c78"), C("a8a6a0"), m) * (0.82 + 0.30 * f)[..., None]
    ac = paso(0.52, 0.80, g * 0.6 + v * 0.25 + p * 0.15)                       # aceite
    col = mezcla(col, C("2b2119"), ac * 0.78)
    pol = paso(0.55, 0.95, ruido(n, 1.5, 336)) * (1 - ac * 0.4)
    col = mezcla(col, C("8a7452"), pol * 0.48)
    blan = paso(0.86, 0.95, ruido(n, 1.3, 337))                                 # flor blanca de la corrosión
    col = mezcla(col, C("c9cabf"), blan * 0.45)
    ox = paso(0.88, 0.93, ruido(n, 1.7, 338) * 0.7 + p * 0.3)
    col = mezcla(col, color_oxido(n, 340), ox * 0.85)
    guardar("vano_fundido.jpg", col)
    guardar("vano_fundido_orm.jpg", np.stack([np.ones((n, n)), 0.52 + 0.14 * f - 0.20 * ac + 0.25 * pol,
                                             0.55 * (1 - ox) * (1 - pol * 0.7) * (1 - ac * 0.6)], -1))
    poros = paso(0.93, 0.98, ruido(n, 0.8, 342))
    guardar("vano_fundido_relieve.jpg", relieve(f * 0.30 + p * 0.30 - poros * 0.5 + blan * 0.2, 1.7))


def negro():
    """Plástico negro y goma: descolorido, con polvo pegado y rayones claros."""
    n = N
    g, m, f = ruido(n, 1.9, 351), ruido(n, 1.2, 352), ruido(n, 0.5, 353)
    v = ruido(n, 1.7, 355, ax=0.5, ay=5)
    col = mezcla(C("1b1a19"), C("33312e"), m * 0.7 + f * 0.3)
    pol = np.clip(paso(0.48, 0.98, g * 0.5 + m * 0.35 + f * 0.15) * 0.62 + paso(0.6, 1, v) * 0.28, 0, 1)
    col = mezcla(col, C("85745a"), pol * 0.72)
    col = mezcla(col, C("77726a"), rayones(n, 110, 356, (6, 60), 1.5) * 0.45)
    ac = paso(0.80, 0.90, ruido(n, 1.9, 357))
    col = mezcla(col, C("0d0b09"), ac * 0.8)
    guardar("vano_negro.jpg", col)
    guardar("vano_negro_orm.jpg", orm(np.clip(0.50 + 0.12 * f + 0.34 * pol - 0.26 * ac, 0, 1)))
    guardar("vano_negro_relieve.jpg", relieve(f * 0.34 + pol * 0.25, 1.1))


# ------------------------------------------------------------------ lámina de calcos
REG = {}
S = 2
NEG, CRE, ROJ, AMA, NAR = (28, 26, 25), (226, 218, 196), (170, 40, 28), (226, 172, 34), (222, 98, 22)


def F(k, t):
    return X.fuente(k, t * S)


def calcos():
    n = N
    im = Image.new("RGB", (n * S, n * S), (120, 116, 108))
    alt = Image.new("L", (n * S, n * S), 128)

    def region(clave, x, y, w, h, fondo):
        REG[clave] = ["vano_calco", x / n, y / n, (x + w) / n, (y + h) / n, w / h]
        s = Image.new("RGB", (w * S, h * S), fondo)
        return s, ImageDraw.Draw(s), (x * S, y * S)

    def T_(d, xy, t, f, c, ancla="mm"):
        d.text((xy[0] * S, xy[1] * S), t, font=f, fill=c, anchor=ancla)

    def R(d, a, **k):
        d.rectangle([q * S for q in a], **k)

    # panal del radiador: tubos verticales con aleta en zigzag entre medio
    s, d, p = region("panal", 0, 0, 640, 448, (22, 21, 20))
    hs = Image.new("L", s.size, 40)
    dh = ImageDraw.Draw(hs)
    r = np.random.default_rng(9)
    paso_x = 20
    for i in range(32):
        x = i * paso_x
        dob = 0
        for j in range(112):
            y = j * 4
            c = int(r.uniform(92, 138))
            if r.random() < 0.02:
                dob = int(r.uniform(3, 9))                      # aletas dobladas en racimos
            k = -1 if j % 2 else 1
            off = r.uniform(-1, 1) if dob else 0
            q = [(x + 5) * S, (y + 2 - 1.6 * k + off) * S, (x + paso_x) * S, (y + 2 + 1.6 * k + off) * S]
            d.line(q, fill=(c, c, int(c * 0.95)) if not dob else (c + 40, c + 38, c + 30), width=3)
            dh.line(q, fill=150, width=3)
            dob = max(0, dob - 1)
        for w, c in ((5, 96), (3, 150), (1, 186)):
            d.rectangle([(x + 2.5 - w / 2) * S, 0, (x + 2.5 + w / 2) * S, 448 * S], fill=(c, c, int(c * 0.96)))
        dh.rectangle([x * S, 0, (x + 5) * S, 448 * S], fill=235)
    im.paste(s, p)
    alt.paste(hs, p)

    # chapa del motor
    s, d, p = region("placa_motor", 640, 0, 384, 96, (122, 26, 20))
    R(d, (5, 5, 379, 91), outline=(205, 196, 180), width=6)
    T_(d, (192, 40), "V6-ISH", F("bang", 62), (222, 214, 198))
    T_(d, (192, 79), "MADE ON A MONDAY", F("ruso", 15), (222, 214, 198))
    im.paste(s, p)
    # aviso de correa
    s, d, p = region("aviso_correa", 640, 96, 192, 144, AMA)
    R(d, (4, 4, 188, 140), outline=NEG, width=5)
    R(d, (4, 4, 188, 38), fill=NEG)
    T_(d, (96, 22), "KEEP FINGERS", F("bang", 27), AMA)
    for (x, y, q) in ((50, 72, 17), (142, 70, 14), (96, 112, 20)):
        d.ellipse([(x - q) * S, (y - q) * S, (x + q) * S, (y + q) * S], outline=NEG, width=8)
    d.line([50 * S, 55 * S, 142 * S, 56 * S], fill=NEG, width=7)
    d.line([34 * S, 78 * S, 77 * S, 118 * S], fill=NEG, width=7)
    d.line([155 * S, 76 * S, 115 * S, 118 * S], fill=NEG, width=7)
    T_(d, (30, 126), "(yours)", F("mano", 17), NEG)
    im.paste(s, p)
    # aviso de calor
    s, d, p = region("aviso_calor", 832, 96, 192, 72, ROJ)
    R(d, (4, 4, 188, 68), outline=CRE, width=4)
    T_(d, (96, 27), "HOT!", F("bang", 36), CRE)
    T_(d, (96, 54), "do not lick", F("mano", 20), CRE)
    im.paste(s, p)
    # líquido de frenos / refrigerante / lavaparabrisas
    for k, (clave, fondo, a, b) in enumerate((("frenos", (196, 150, 30), "BRAKES", "optional"), ("refri", (54, 118, 66), "COOLANT", "not soup"),
                                              ("lava", (40, 88, 140), "WASHER", "bug juice"))):
        s, d, p = region(clave, 832 + 0, 168 + k * 56, 128, 56, fondo)
        R(d, (3, 3, 125, 53), outline=CRE, width=3)
        T_(d, (64, 20), a, F("bang", 25), CRE)
        T_(d, (64, 41), b, F("mano", 18), CRE)
        im.paste(s, p)
    # filtro de aire
    s, d, p = region("aire", 640, 240, 192, 96, CRE)
    R(d, (0, 0, 192, 40), fill=(30, 74, 120))
    T_(d, (96, 21), "AIR-ISH", F("bang", 36), CRE)
    T_(d, (96, 58), "FILTERS MOST THINGS", F("ruso", 13), NEG)
    T_(d, (96, 80), "replace: yes", F("mano", 19), NEG)
    im.paste(s, p)
    # tapa de fusibles
    s, d, p = region("fusibles", 640, 336, 192, 112, (206, 200, 184))
    T_(d, (96, 13), "FUSES (GOOD LUCK)", F("ruso", 14), NEG)
    t = ("WIPE", "HORN", "???", "RADIO", "BOOM", "LAMP", "FAN", "NOPE", "HEAT", "ABS-ISH", "SEAT", "MOM")
    for i in range(12):
        x, y = 6 + (i % 4) * 46, 26 + (i // 4) * 28
        R(d, (x, y, x + 42, y + 24), outline=NEG, width=2, fill=[(196, 74, 52), (70, 110, 160), (214, 178, 66), (90, 140, 90)][(i * 7) % 4])
        T_(d, (x + 21, y + 12), t[i], F("ruso", 9), CRE)
    im.paste(s, p)
    # alta tensión
    s, d, p = region("tension", 0, 448, 256, 128, AMA)
    R(d, (5, 5, 251, 123), outline=NEG, width=7)
    d.polygon([(18 * S, 108 * S), (62 * S, 20 * S), (106 * S, 108 * S)], fill=NEG)
    d.polygon([(66 * S, 40 * S), (48 * S, 76 * S), (61 * S, 76 * S), (55 * S, 100 * S), (77 * S, 67 * S), (63 * S, 67 * S)], fill=AMA)
    T_(d, (178, 34), "400 V", F("bang", 46), NEG)
    T_(d, (178, 72), "OF REGRET", F("ruso", 21), NEG)
    T_(d, (178, 101), "touch it. we dare you", F("mano", 17), NEG)
    im.paste(s, p)
    # inversor
    s, d, p = region("inversor", 256, 448, 320, 96, (36, 36, 37))
    T_(d, (160, 40), "VOLTZILLA", F("bang", 58), (232, 138, 32))
    T_(d, (160, 80), "INVERTER 3000 (IT INVERTS)", F("ruso", 15), CRE)
    im.paste(s, p)
    # calco naranja de cable de alta tensión
    s, d, p = region("no_cortar", 256, 544, 320, 32, NAR)
    T_(d, (160, 16), "HIGH VOLTAGE  -  NOT SPAGHETTI", F("ruso", 15), NEG)
    im.paste(s, p)
    # chapa de datos
    s, d, p = region("datos", 576, 448, 256, 128, (168, 166, 158))
    R(d, (5, 5, 251, 123), outline=(60, 58, 54), width=3)
    T_(d, (128, 20), "LEMON MOTORS CO.", F("ruso", 19), (50, 48, 44))
    for i, q in enumerate(("MODEL: SAD-AN", "PAINT: MOSTLY", "VIN: 0H-N0-4GA1N", "DOORS: PROBABLY 4")):
        T_(d, (14, 46 + i * 20), q, F("tec", 16), (50, 48, 44), "lm")
    im.paste(s, p)
    # motorcito
    s, d, p = region("motorcito", 832, 336, 192, 112, (24, 62, 46))
    T_(d, (96, 40), "PUTT-PUTT", F("bang", 43), (236, 190, 50))
    T_(d, (96, 76), "ONE CYLINDER", F("ruso", 17), CRE)
    T_(d, (96, 97), "zero shame", F("mano", 18), CRE)
    im.paste(s, p)
    # vidrio de faro (surcos)
    s, d, p = region("faro", 832, 448, 128, 128, (150, 156, 152))
    for i in range(0, 128, 8):
        R(d, (i, 0, i + 3, 128), fill=(196, 201, 194))
        R(d, (i + 5, 0, i + 6, 128), fill=(96, 100, 98))
    d.ellipse([34 * S, 34 * S, 94 * S, 94 * S], outline=(110, 114, 110), width=8)
    im.paste(s, p)
    # papel del filtro (plisado)
    s, d, p = region("plisado", 0, 576, 256, 64, (176, 150, 96))
    for i in range(0, 256, 6):
        R(d, (i, 0, i + 2, 64), fill=(92, 72, 42))
    im.paste(s, p)

    a = np.asarray(im.resize((n, n), Image.LANCZOS)) / 255.0
    m, f, g = ruido(n, 1.4, 371), ruido(n, 0.6, 372), ruido(n, 2.0, 373)
    v = ruido(n, 1.7, 374, ax=0.5, ay=5)
    suc = paso(0.42, 1, m) * 0.45 + paso(0.55, 1, v) * 0.35
    suc[:448, :640] *= 0.75
    a = a * (0.90 + 0.14 * f)[..., None]
    a = mezcla(a, C("77664a"), np.clip(suc, 0, 0.75))
    sal = paso(0.90, 0.915, ruido(n, 1.1, 375) * 0.7 + m * 0.3)               # papel saltado
    sal[:448, :640] = 0
    a = mezcla(a, C("8f887a"), sal * 0.9)
    a = mezcla(a, C("1c1611"), paso(0.80, 0.95, g) * 0.6)
    guardar("vano_calco.jpg", a, 92)
    guardar("vano_calco_orm.jpg", orm(0.52 + 0.4 * suc))
    h = np.asarray(alt.resize((n, n), Image.LANCZOS)) / 255.0
    guardar("vano_calco_relieve.jpg", relieve(h * 1.0 + f * 0.05 - sal * 0.1, 1.4))
    json.dump(REG, open(os.path.join(X.AQUI, "vano_regiones.json"), "w"), indent=0)


if __name__ == "__main__":
    chapas()
    fundido()
    negro()
    calcos()
    print("texturas del vano listas")
