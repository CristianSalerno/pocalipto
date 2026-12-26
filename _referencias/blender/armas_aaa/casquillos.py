"""Casquillos vacíos que saltan al disparar: 9x18 (pistola), 5.45x39 (asalto), 7.62x54R (cerrojo) y calibre 12 (doscanos).
Medidas reales en mm, centrados, largo a lo largo de Z (la boca mira a -Z, como el caño). Menos de 200 triángulos cada uno, una textura para los cuatro.
Uso: Blender -b -t 2 --python casquillos.py"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import taller_pbr as T
T.nuevo()
T.variante("laton_usado", "laton", desgaste=.35, suciedad=.7, color=(.60, .37, .135))
T.variante("lacada", "vaina_lacada", desgaste=.5, suciedad=.6)
T.variante("carton", "goma", color=(.33, .022, .014), rug=.46, desgaste=.4, suciedad=.5)
# (f, radio): fulminante, culote, garganta, cuerpo, gollete, borde y el interior hueco
CASOS = {
    "vaina_9x18": (18.1, 12, [("laton_usado", [(.25, 0), (0, 2.5), (0, 4.45), (1.0, 4.95), (1.5, 4.25), (2.6, 4.95), (18.1, 4.95), (18.1, 4.6), (3.5, 4.2), (3.5, 0)])]),
    "vaina_545": (39.5, 10, [("lacada", [(.25, 0), (0, 2.6), (0, 4.6), (1.2, 5.0), (2.4, 4.3), (3.4, 5.0), (30.4, 4.65), (33.4, 3.15), (39.5, 3.12), (39.5, 2.82), (6, 0)])]),
    "vaina_762r": (53.7, 10, [("laton_usado", [(.3, 0), (0, 3.2), (0, 6.8), (1.4, 7.2), (1.7, 6.25), (38, 5.75), (43.5, 4.3), (53.7, 4.25), (53.7, 3.9), (10, 3.6), (10, 0)])]),
    "vaina_12": (69.5, 11, [("laton_usado", [(.3, 0), (0, 3.4), (0, 10.9), (1.6, 11.2), (2.0, 10.35), (16, 10.3)]), ("carton", [(16, 10.12), (69.5, 10.15), (69.5, 9.4), (12, 9.2), (12, 0)])]),
}
for i, (n, (largo, seg, partes)) in enumerate(CASOS.items()):
    T.pieza(n, [T.revolucion([(r, f) for f, r in p], 0, i * 60, m, seg) for m, p in partes], (largo / 2, 0, i * 60))
T.preparar(quitar=False)
T.desplegar(tam=1024); T.hornear("casquillos", tam=1024, muestras=64); T.material_horneado("casquillos")
todas = dict(T.PIEZAS)
for n, o in todas.items():
    T.PIEZAS.clear(); T.PIEZAS[n] = o; sitio = o.location.copy(); o.location = (0, 0, 0); T.exportar(n); o.location = sitio
