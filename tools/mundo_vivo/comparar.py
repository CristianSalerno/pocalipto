"""Arma una imagen de comparación ANTES / AHORA con las capturas de tools/mundo_vivo/captura.gd.
Cada fila es un sitio y una vista (arriba u ojos); a la izquierda antes, a la derecha ahora.
uso: python3 tools/mundo_vivo/comparar.py ANTES AHORA SALIDA.jpg sitio_vista [sitio_vista ...]
  ej: python3 tools/mundo_vivo/comparar.py antes12 lote2 _capturas_mundo/comparacion_lotes1y2.jpg pradera_ojos bosque_arriba
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

CARPETA = Path(__file__).resolve().parents[2] / "_capturas_mundo"
ANCHO, ALTO = 800, 450


def letra(tam):
    for f in ["/System/Library/Fonts/Supplemental/Arial Bold.ttf", "/System/Library/Fonts/Helvetica.ttc"]:
        try:
            return ImageFont.truetype(f, tam)
        except OSError:
            pass
    return ImageFont.load_default()


if __name__ == "__main__":
    antes, ahora, salida, vistas = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4:]
    hoja = Image.new("RGB", (ANCHO * 2, ALTO * len(vistas)), "black")
    d = ImageDraw.Draw(hoja)
    f = letra(26)
    for fila, vista in enumerate(vistas):
        for col, nombre in enumerate([antes, ahora]):
            ruta = CARPETA / f"{nombre}_{vista}.png"
            if ruta.exists():
                hoja.paste(Image.open(ruta).convert("RGB").resize((ANCHO, ALTO), Image.LANCZOS), (col * ANCHO, fila * ALTO))
            texto = ("ANTES  " if col == 0 else "AHORA  ") + vista.replace("_", " · ")
            d.rectangle([col * ANCHO + 8, fila * ALTO + ALTO - 46, col * ANCHO + 18 + d.textlength(texto, font=f), fila * ALTO + ALTO - 10], fill=(0, 0, 0))
            d.text((col * ANCHO + 13, fila * ALTO + ALTO - 44), texto, font=f, fill=(255, 230, 120) if col else (230, 230, 230))
    hoja.save(salida, quality=82)
    print("comparación:", salida)
