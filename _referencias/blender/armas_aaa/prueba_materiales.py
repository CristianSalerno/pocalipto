"""Muestrario: una barra de cada material, horneada, y una foto. Blender -b -t 4 --python prueba_materiales.py"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller_pbr as T
T.nuevo()
T.TEX = T.TEMP
nombres = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [k for k in T.RECETAS]
for i, k in enumerate(nombres):
    c = i % 4; f = i // 4
    o = T.extruir([(c * 50, -f * 30, 4), (c * 50 + 44, -f * 30, 4), (c * 50 + 44, -f * 30 + 24, 4), (c * 50, -f * 30 + 24, 4)], -8, 8, k, 1.2, bseg=2)
    T.restar(o, T.cilindro(c * 50 + 34, -f * 30 + 12, (2, 20), 6, k, "x", 0), T.caja((c * 50 + 5, c * 50 + 22), (-f * 30 + 5, -f * 30 + 8), (6, 20), k, 0))
    r = T.remache(c * 50 + 12, -f * 30 + 17, 8, 3, k, 1.2)
    T.pieza("m%d" % i, [o, r])
T.preparar(); T.desplegar(); T.hornear("muestrario"); T.material_horneado("muestrario")
T.foto(os.path.join(T.TEMP, "muestrario.jpg"), (60, 60, 520), (97, -35, 0), fov=26, tam=(1600, 1000))
