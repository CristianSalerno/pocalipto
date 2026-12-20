#!/usr/bin/env python3
"""Compara las fotos de antes y después (las que saca medir_recorrido.gd con FOTOS=1) para ver
que el juego se ve igual. Para cada caso dice cuánto cambian los píxeles y guarda una imagen con
las dos fotos lado a lado y, debajo, dónde cambian (en rojo).
   python3 tools/rendimiento/comparar_fotos.py CARPETA_ANTES CARPETA_DESPUES SALIDA
Ojo: hay cosas que se mueven solas (infectados que pasean, lluvia, luciérnagas, nubes): un poco
de diferencia es normal. Lo que importa es que no cambie el barrio, las luces ni los personajes."""
import glob, os, sys
import numpy as np
from PIL import Image

antes, despues, salida = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(salida, exist_ok=True)
print("| Caso | píxeles que cambian (>10 %) | diferencia media |")
print("|---|---|---|")
for fa in sorted(glob.glob(os.path.join(antes, "*_1.png"))):
    nombre = os.path.basename(fa)
    fb = os.path.join(despues, nombre)
    if not os.path.exists(fb):
        continue
    a = np.asarray(Image.open(fa).convert("RGB")).astype(np.int16)
    b = np.asarray(Image.open(fb).convert("RGB")).astype(np.int16)
    if a.shape != b.shape:
        print(f"| {nombre} | tamaños distintos | |")
        continue
    d = np.abs(a - b).max(axis=2)
    cambia = (d > 25).mean() * 100
    print(f"| {nombre[:-6]} | {cambia:.1f} % | {d.mean():.1f} |")
    # Lado a lado (a media resolución) y el mapa de diferencias
    w, h = a.shape[1] // 2, a.shape[0] // 2
    ia = Image.fromarray(a.astype(np.uint8)).resize((w, h))
    ib = Image.fromarray(b.astype(np.uint8)).resize((w, h))
    gris = (a.mean(axis=2) * 0.35).astype(np.uint8)
    mapa = np.stack([np.maximum(gris, (d > 25) * 255), gris, gris], axis=2).astype(np.uint8)
    im = Image.fromarray(mapa).resize((w, h))
    lienzo = Image.new("RGB", (w * 2, h * 2))
    lienzo.paste(ia, (0, 0))
    lienzo.paste(ib, (w, 0))
    lienzo.paste(im, (w // 2, h))
    lienzo.save(os.path.join(salida, nombre[:-6] + ".jpg"), quality=80)
