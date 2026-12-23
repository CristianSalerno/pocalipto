# IMPRESOS DE LOS VICIOS (23/12/2026): etiqueta de Vodka Pueblo, cajetilla de cigarrillos Trud y faja del cuello.
#   python3 _referencias/blender/vicios/impresos.py <repo>      -> assets/vicios/impresos.jpg (1024 x 1024)
import math
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

REPO = sys.argv[1]
F = REPO + "/assets/fuentes/RussoOne-Regular.ttf"
ROJO, CREMA, OCRE, NEGRO, VERDE = (168, 38, 28), (230, 217, 184), (201, 143, 43), (40, 34, 30), (95, 122, 99)
im = Image.new("RGB", (1024, 1024), CREMA)
d = ImageDraw.Draw(im)
random.seed(4)


def texto(x, y, t, alto, color, ancho=None):
    f = ImageFont.truetype(F, alto)
    a = d.textlength(t, font=f)
    while ancho and a > ancho:
        alto -= 2
        f = ImageFont.truetype(F, alto)
        a = d.textlength(t, font=f)
    d.text((x, y), t, font=f, fill=color, anchor="mm")


def ruso(x, y, t, alto, color):
    """Rótulo en ruso: la fuente no trae cirílico, así que Д, У y Л se dibujan a mano y el resto son letras gemelas."""
    gem = dict(zip("ВОКАТРНЕС", "BOKATPHEC"))
    f = ImageFont.truetype(F, alto)
    c = d.textbbox((0, 0), "H", font=f, anchor="ls")
    h, g = -c[1], alto * 0.155                           # alto de mayúscula y grueso del trazo
    ancho = {"Д": h * 1.12, "У": h * 1.0, "Л": h * 1.0, " ": h * 0.4}
    sep = alto * 0.045
    ws = [ancho[k] if k in ancho else d.textlength(gem[k], font=f) for k in t]
    px, b = x - (sum(ws) + sep * (len(t) - 1)) / 2, y + h / 2
    for k, w in zip(t, ws):
        if k in gem:
            d.text((px, b), gem[k], font=f, fill=color, anchor="ls")
        elif k in "ДЛ":
            i, dd = (g * 0.75, w - g * 0.75) if k == "Д" else (0, w)
            pie = b - g if k == "Д" else b
            d.polygon([(px + i, pie), (px + i + h * 0.20, b - h), (px + dd, b - h), (px + dd, pie), (px + dd - g * 1.15, pie),
                       (px + dd - g * 1.15, b - h + g), (px + i + h * 0.20 + g * 0.95, b - h + g), (px + i + g * 1.15, pie)], fill=color)
            if k == "Д":
                d.polygon([(px, b + g * 0.75), (px, b - g), (px + w, b - g), (px + w, b + g * 0.75), (px + w - g, b + g * 0.75),
                           (px + w - g, b), (px + g, b), (px + g, b + g * 0.75)], fill=color)
        elif k == "У":
            d.polygon([(px, b - h), (px + g * 1.2, b - h), (px + w * 0.52, b - h * 0.42), (px + w - g * 1.2, b - h), (px + w, b - h),
                       (px + w * 0.56, b), (px + w * 0.16, b), (px + w * 0.16, b - g), (px + w * 0.42, b - g), (px + w * 0.46, b - h * 0.2)], fill=color)
        px += w + sep


def estrella(x, y, r, color):
    p = []
    for i in range(10):
        q, a = (r if i % 2 == 0 else r * 0.4), math.radians(-90 + i * 36)
        p.append((x + math.cos(a) * q, y + math.sin(a) * q))
    d.polygon(p, fill=color)


# 1) Vodka: 0..640 x 0..560
d.rectangle((0, 0, 640, 560), fill=CREMA)
d.rectangle((14, 14, 625, 545), outline=ROJO, width=8)
d.rectangle((28, 28, 611, 531), outline=OCRE, width=3)
for k in range(28):                                     # rayos detrás de la estrella
    a = 2 * math.pi * k / 28
    if k % 2 == 0:
        b = a + math.pi / 28
        a -= math.pi / 28
        d.polygon([(320, 128), (320 + 112 * math.cos(a), 128 + 92 * math.sin(a)), (320 + 112 * math.cos(b), 128 + 92 * math.sin(b))], fill=(226, 190, 128))
estrella(320, 128, 62, ROJO)
d.rectangle((32, 218, 608, 334), fill=ROJO)
ruso(320, 272, "ВОДКА", 112, CREMA)
texto(320, 380, "VODKA PUEBLO", 66, NEGRO, 540)
texto(320, 438, "40% ALCOHOL · 60% PATRIOTISM", 32, ROJO, 540)
texto(320, 488, "0,5 L  ·  PROPERTY OF EVERYONE", 26, NEGRO, 540)
# 2) Faja del cuello: 0..640 x 576..640
d.rectangle((0, 576, 640, 640), fill=ROJO)
for x in range(40, 640, 80):
    estrella(x, 608, 20, OCRE)
# 3) Contraetiqueta: 656..1016 x 0..300
d.rectangle((656, 0, 1016, 300), fill=(214, 200, 166))
ruso(836, 40, "НЕ ЛЕКАРСТВО", 36, ROJO)
for i, t in enumerate(["NOT A MEDICINE.", "THE RADIO DISAGREES.", "SHARE WITH COMRADES.", "DO NOT SHARE WITH POLICE."]):
    texto(836, 100 + i * 46, t, 26, NEGRO, 330)
# 4) Cajetilla, frente: 0..352 x 656..1016 ; dorso 368..720 ; canto 736..860
d.rectangle((0, 656, 352, 1016), fill=(143, 176, 181))
d.rectangle((0, 790, 352, 880), fill=ROJO)
ruso(176, 832, "ТРУД", 88, CREMA)
for r, c in ((60, CREMA), (46, ROJO), (26, CREMA)):      # engranaje
    d.ellipse((176 - r, 722 - r, 176 + r, 722 + r), fill=c)
for k in range(12):
    a = 2 * math.pi * k / 12
    d.ellipse((176 + 60 * math.cos(a) - 9, 722 + 60 * math.sin(a) - 9, 176 + 60 * math.cos(a) + 9, 722 + 60 * math.sin(a) + 9), fill=CREMA)
estrella(176, 722, 24, ROJO)
texto(176, 920, "TRUD  ·  20 CIGARETTES", 32, NEGRO, 310)
texto(176, 966, "STRONG AS THE STATE USED TO BE", 24, NEGRO, 310)
d.rectangle((368, 656, 720, 1016), fill=(143, 176, 181))
d.rectangle((388, 690, 700, 860), fill=CREMA)
texto(544, 730, "WARNING", 48, ROJO, 290)
texto(544, 782, "SMOKING KILLS.", 34, NEGRO, 290)
texto(544, 826, "TAKE A NUMBER.", 34, NEGRO, 290)
ruso(544, 930, "ТРУД", 60, ROJO)
d.rectangle((736, 656, 860, 1016), fill=(126, 158, 163))
d.rectangle((736, 790, 860, 880), fill=ROJO)
# 5) papel de cigarrillo (736..860 x 320..440), cartón (880..1010 x 320..440), tabaco (736..860 x 456..560)
d.rectangle((736, 320, 860, 440), fill=(236, 230, 214))
d.rectangle((880, 320, 1010, 440), fill=(196, 170, 122))
d.rectangle((736, 456, 860, 560), fill=(92, 60, 32))
for i in range(260):
    x, y = random.randint(738, 856), random.randint(458, 556)
    d.line((x, y, x + random.randint(-9, 9), y + random.randint(-6, 6)), fill=random.choice([(140, 96, 50), (60, 38, 20), (112, 74, 38)]), width=2)
d.rectangle((880, 456, 1010, 560), fill=(206, 208, 204))     # papel de plata
for i in range(60):
    x, y = random.randint(880, 1005), random.randint(456, 556)
    d.line((x, y, x + random.randint(-20, 20), y + random.randint(-14, 14)), fill=random.choice([(240, 240, 236), (160, 162, 160)]), width=2)

# Mugre y papel gastado (multiplica) y rozaduras que comen tinta
ruido = Image.effect_noise((256, 256), 60).resize((1024, 1024), Image.BICUBIC).filter(ImageFilter.GaussianBlur(5))
ruido = ruido.point(lambda v: max(0, min(255, int(232 + (v - 128) * 0.6))))
fino = Image.effect_noise((1024, 1024), 22).point(lambda v: max(0, min(255, v + 112)))
im = ImageChops.multiply(im, Image.merge("RGB", (ruido, ruido.point(lambda v: int(v * 0.985)), ruido.point(lambda v: int(v * 0.94)))))
im = ImageChops.multiply(im, Image.merge("RGB", (fino,) * 3))
masc = Image.new("L", (1024, 1024), 0)
dm = ImageDraw.Draw(masc)
for i in range(170):
    x, y = random.randint(0, 720), random.randint(0, 1016)
    a = random.uniform(0, 6.3)
    n = random.randint(4, 40)
    dm.line((x, y, x + n * math.cos(a), y + n * math.sin(a)), fill=random.randint(60, 170), width=random.choice([1, 1, 2]))
im.paste(Image.new("RGB", im.size, (212, 198, 168)), (0, 0), masc)
im.save(REPO + "/assets/vicios/impresos.jpg", quality=90)
