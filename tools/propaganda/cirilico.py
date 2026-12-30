"""Cirílico para los carteles. Nuestra copia de Russo One solo trae letras latinas, así que las rusas
se arman con ellas: unas son iguales, otras van en espejo y el resto se dibuja con barras del mismo grueso."""
from PIL import Image, ImageDraw, ImageFont, ImageOps

IGUALES = dict(zip("АВЕКМНОРСТХЗ—«»", "ABEKMHOPCTX3-«»"))


def _letra(c, f):
    m = Image.new("L", (400, 340), 0)
    ImageDraw.Draw(m).text((60, 60), c, font=f, fill=255)
    return m


def _recorta(m):
    x0, _, x1, _ = m.getbbox() or (0, 0, 60, 0)
    return m.crop((x0, 0, x1, m.height))


def _rusa(c, f):
    """Devuelve el glifo (ancho justo, alto 340) o None si la fuente ya lo tiene."""
    o = _letra("H", f).getbbox()
    a, b, g = o[1], o[3], 36           # techo, suelo y grueso de los palos
    h = b - a
    esp = lambda l: ImageOps.mirror(_recorta(_letra(l, f)))

    def lona(w):
        m = Image.new("L", (w, 340), 0)
        return m, ImageDraw.Draw(m)
    r = lambda d, x0, y0, x1, y1: d.rectangle([x0, y0, x1 - 1, y1 - 1], fill=255)
    if c in "ИЙ":
        m = esp("N")
        if c == "Й":
            ImageDraw.Draw(m).rectangle([m.width // 2 - 26, a - 30, m.width // 2 + 26, a - 12], fill=255)
        return m
    if c == "Я":
        return esp("R")
    if c == "Э":
        m = esp("C")
        r(ImageDraw.Draw(m), 34, a + h // 2 - 14, m.width - 10, a + h // 2 + 14)
        return m
    if c == "Ё":
        m = _recorta(_letra("E", f)); d = ImageDraw.Draw(m)
        r(d, 14, a - 32, 42, a - 10); r(d, m.width - 46, a - 32, m.width - 18, a - 10)
        return m
    if c == "У":
        return _recorta(_letra("Y", f))
    if c == "Г":
        m, d = lona(112); r(d, 0, a, g, b); r(d, 0, a, 112, a + 30); return m
    if c == "П":
        m, d = lona(136); r(d, 0, a, g, b); r(d, 100, a, 136, b); r(d, 0, a, 136, a + 30); return m
    if c in "ЛД":
        m, d = lona(156)
        d.polygon([(30, a), (66, a), (44, b), (6, b)], fill=255); r(d, 104, a, 140, b); r(d, 34, a, 140, a + 30)
        if c == "Д":
            r(d, 0, b - 28, 156, b); r(d, 0, b - 28, 26, b + 26); r(d, 130, b - 28, 156, b + 26)
        return m
    if c in "ШЩ":
        m, d = lona(204 if c == "Ш" else 226)
        for x in (0, 84, 168):
            r(d, x, a, x + g, b)
        r(d, 0, b - 30, 204, b)
        if c == "Щ":
            r(d, 190, b - 30, 226, b + 26)
        return m
    if c == "Ц":
        m, d = lona(162); r(d, 0, a, g, b); r(d, 100, a, 136, b); r(d, 0, b - 30, 162, b); r(d, 132, b - 30, 162, b + 26); return m
    if c == "Ч":
        m, d = lona(134); r(d, 0, a, g, a + 88); r(d, 98, a, 134, b); r(d, 0, a + 62, 134, a + 92); return m
    if c == "Ж":
        k = _recorta(_letra("K", f)); w = k.width
        m = Image.new("L", (w * 2 - g, 340), 0)
        m.paste(255, (0, 0), ImageOps.mirror(k).crop((0, 0, w, 340))); m.paste(255, (w - g, 0), k); return m
    if c == "Ф":
        k = _recorta(_letra("O", f)).resize((190, 340)); m = Image.new("L", (190, 340), 0); m.paste(k)
        r(ImageDraw.Draw(m), 78, a - 12, 112, b + 12); return m
    if c in "БЬЫЪ":
        m, d = lona(136 + (54 if c == "Ы" else 26 if c == "Ъ" else 0)); x = 26 if c == "Ъ" else 0
        r(d, x, a, x + g, b)
        t = a + h * 2 // 5
        d.rounded_rectangle([x, t, x + 131, b - 1], 26, fill=255); r(d, x, t, x + 50, b)
        d.rounded_rectangle([x + g, t + 28, x + 96, b - 29], 8, fill=0)
        if c == "Б":
            r(d, 0, a, 122, a + 30)
        if c == "Ы":
            r(d, 152, a, 188, b)
        if c == "Ъ":
            r(d, 0, a, x + g, a + 30)
        return m
    if c == "Ю":
        k = _recorta(_letra("O", f)); m = Image.new("L", (k.width + 62, 340), 0); m.paste(k, (62, 0))
        d = ImageDraw.Draw(m); r(d, 0, a, g, b); r(d, 0, a + h // 2 - 14, 70, a + h // 2 + 14); return m
    return None


def mascara(texto, ruta):
    """La máscara recortada del texto entero, con letras latinas o rusas."""
    f = ImageFont.truetype(ruta, 200)
    if "Pocalipto-" in ruta or all(ord(c) < 0x400 for c in texto):   # nuestras letras ya traen las rusas
        x0, y0, x1, y1 = f.getbbox(texto)
        m = Image.new("L", (x1 - x0 + 8, y1 - y0 + 8), 0)
        ImageDraw.Draw(m).text((4 - x0, 4 - y0), texto, font=f, fill=255)
        return m
    trozos = []
    for c in texto:
        if c == " ":
            trozos.append(Image.new("L", (46, 340), 0)); continue
        m = _rusa(c, f)
        trozos.append(m if m is not None else _recorta(_letra(IGUALES.get(c, c), f)))
    hueco = 14
    tira = Image.new("L", (sum(t.width + hueco for t in trozos), 340), 0)
    x = 0
    for t in trozos:
        tira.paste(t, (x, 0)); x += t.width + hueco
    return tira.crop(tira.getbbox())
