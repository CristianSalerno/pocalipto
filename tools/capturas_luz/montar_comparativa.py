"""Junta las capturas de antes y después en imágenes lado a lado.

Uso: python3 tools/capturas_luz/montar_comparativa.py _capturas_luz
Lee CARPETA/antes/*.png y CARPETA/despues/*.png y escribe:
  - CARPETA/lado_a_lado/SITUACION.png  (una por situación, a tamaño completo)
  - CARPETA/comparativa_todas.png      (todas juntas en una sola imagen, más pequeñas)
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

SITUACIONES = [
    ("calle_noche", "Calle de noche con farolas · 23:00"),
    ("linterna_fp", "Linterna en primera persona · 23:00"),
    ("coche_faros", "Coche con faros · 23:00"),
    ("casa_lampara", "Dentro de casa, lámpara encendida · 23:00"),
    ("campo_luna", "Campo abierto, solo luna · 01:00"),
    ("noche_niebla", "Noche con niebla · 23:00"),
    ("atardecer", "Atardecer · 19:45 (control)"),
    ("dia", "Día · 13:00 (control)"),
]
FUENTES = Path(__file__).resolve().parents[2] / "assets" / "fuentes"
FONDO = (13, 15, 20)
TEXTO = (232, 228, 218)
NARANJA = (208, 116, 44)


def fuente(tam, negrita=True):
    nombre = "ChakraPetch-Bold.ttf" if negrita else "ChakraPetch-Regular.ttf"
    return ImageFont.truetype(str(FUENTES / nombre), tam)


def pareja(antes, despues, titulo, ancho):
    """Una fila: título arriba y antes | después debajo, cada imagen de 'ancho' píxeles."""
    alto = round(antes.height * ancho / antes.width)
    a = antes.resize((ancho, alto), Image.LANCZOS)
    d = despues.resize((ancho, alto), Image.LANCZOS)
    margen = max(6, ancho // 120)
    cab = max(34, ancho // 18)
    img = Image.new("RGB", (ancho * 2 + margen * 3, alto + cab + margen), FONDO)
    dib = ImageDraw.Draw(img)
    dib.text((margen, cab // 2), titulo, font=fuente(round(cab * 0.55)), fill=TEXTO, anchor="lm")
    img.paste(a, (margen, cab))
    img.paste(d, (margen * 2 + ancho, cab))
    etq = fuente(round(cab * 0.42))
    for x, texto, color in [(margen, "ANTES", TEXTO), (margen * 2 + ancho, "DESPUÉS", NARANJA)]:
        caja = dib.textbbox((0, 0), texto, font=etq)
        w, h = caja[2] - caja[0] + 16, caja[3] - caja[1] + 12
        dib.rectangle([x + 10, cab + 10, x + 10 + w, cab + 10 + h], fill=(0, 0, 0))
        dib.text((x + 18, cab + 10 + h // 2), texto, font=etq, fill=color, anchor="lm")
    return img


def main():
    carpeta = Path(sys.argv[1] if len(sys.argv) > 1 else "_capturas_luz")
    (carpeta / "lado_a_lado").mkdir(parents=True, exist_ok=True)
    filas = []
    for clave, titulo in SITUACIONES:
        pa, pd = carpeta / "antes" / f"{clave}.png", carpeta / "despues" / f"{clave}.png"
        if not (pa.exists() and pd.exists()):
            print("falta", clave)
            continue
        antes, despues = Image.open(pa).convert("RGB"), Image.open(pd).convert("RGB")
        pareja(antes, despues, titulo, antes.width).save(carpeta / "lado_a_lado" / f"{clave}.png")
        filas.append(pareja(antes, despues, titulo, 800))
    if not filas:
        return
    cab = 70
    total = Image.new("RGB", (filas[0].width, cab + sum(f.height for f in filas)), FONDO)
    dib = ImageDraw.Draw(total)
    dib.text((12, cab // 2), "Pocalipto · iluminación antes / después", font=fuente(34), fill=NARANJA, anchor="lm")
    y = cab
    for f in filas:
        total.paste(f, (0, y))
        y += f.height
    total.save(carpeta / "comparativa_todas.png")
    print("hecho:", len(filas), "situaciones")


if __name__ == "__main__":
    main()
