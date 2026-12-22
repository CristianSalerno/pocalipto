# Termina el icono del radiador igual que iconos.py (ese recorre su lista fija y no se puede importar).
# Antes: Blender ... fotos.py -- <repo> <carpeta> icono:radiador:radiador:<giro>:<alto>
# Uso: python3 vano_icono.py <repo> <carpeta con radiador.png> [<salida.png>]
import os
import sys

from PIL import Image, ImageChops, ImageEnhance, ImageFilter

REPO, CARPETA = sys.argv[1], sys.argv[2]
SALIDA = sys.argv[3] if len(sys.argv) > 3 else os.path.join(REPO, "assets", "objetos", "radiador.png")
CONTORNO = (24, 18, 20)

im = Image.open(os.path.join(CARPETA, "radiador.png")).convert("RGBA")
im = im.crop(im.getchannel("A").point(lambda a: 255 if a > 24 else 0).getbbox())
e = 452 / max(im.size)
im = im.resize((max(1, round(im.width * e)), max(1, round(im.height * e))), Image.LANCZOS)
lienzo = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
lienzo.paste(im, ((512 - im.width) // 2, (512 - im.height) // 2))
a = lienzo.getchannel("A")
rgb = lienzo.convert("RGB").point(lambda v: min(255, int(255 * (v / 255.0) ** 0.72)))
rgb = ImageEnhance.Contrast(ImageEnhance.Color(rgb).enhance(1.35)).enhance(1.12)
borde = a.point(lambda v: 255 if v > 60 else 0).filter(ImageFilter.MaxFilter(17)).filter(ImageFilter.GaussianBlur(2.2))
borde = borde.point(lambda v: max(0, min(255, (v - 90) * 4)))
sal = Image.new("RGBA", (512, 512), CONTORNO + (0,))
sal.putalpha(ImageChops.lighter(borde, a))
dib = rgb.convert("RGBA")
dib.putalpha(a)
sal.alpha_composite(dib)
sal.resize((256, 256), Image.LANCZOS).save(SALIDA)
print("icono radiador", SALIDA)
