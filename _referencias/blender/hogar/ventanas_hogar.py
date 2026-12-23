"""VENTANAS POR LAS QUE SE ENTRA (MS hogar): los cuatro marcos de siempre sin las varillas del medio, la hoja que se
abre, los vidrios que quedan clavados en el marco y las varillas partidas.
Uso: Blender --background --python _referencias/blender/hogar/ventanas_hogar.py   -> assets/casas/*.glb"""
import os, sys, math
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "casas"))
import piezas_edificio as pe
from piezas_edificio import *

T.MAT["vidrio_roto"] = (1.0, None, None, None)
_caja = pe.caja


def _sin_varillas(p, c, t, *a, **k):
    """Deja pasar todo menos lo que cruza el hueco (varillas, travesaño, ventanita y tirador)."""
    if abs(c[0]) < .44 and .1 < c[1] < 1.3 and abs(c[2]) < .1:
        return None
    return _caja(p, c, t, *a, **k)


def hoja_ventana():
    """Media ventana: bisagra en x=0, va hasta x=.43. 1,24 de alto (el hueco empieza en y=.06)."""
    p = pieza("hoja_ventana")
    a, y0, y1 = .43, .065, 1.285
    for x in (.024, a - .024):
        _caja(p, (x, (y0 + y1) / 2, 0), (.048, y1 - y0, .045), "pintura", BLANCO, .006, .5)
    for y in (y0 + .026, .92, y1 - .026):
        _caja(p, (a / 2, y, 0), (a - .096, .052 if y != .92 else .036, .04), "pintura", BLANCO, .005, .5)
    for (b, c) in ((y0 + .05, .904), (.936, y1 - .05)):
        _caja(p, (a / 2, (b + c) / 2, 0), (a - .09, c - b, .004), "vidrio", None, 0, 1)
    for y in (.25, 1.1):
        tubo(p, [(0, y - .035, .026), (0, y + .035, .026)], .008, "metal", GRIS, 8)
    # la manija, en el borde que cierra
    with mover(a - .024, .66, -.03):
        _caja(p, (0, 0, 0), (.022, .1, .012), "metal", BRONCE, .003)
        _caja(p, (-.03, 0, -.022), (.085, .016, .014), "metal", BRONCE, .004)


def _diente(p, x, y, giro, largo, base, mat="vidrio_roto", g=.006, tinte=None):
    """Un pedazo con punta que sale del marco."""
    pun = rng.uniform(-.35, .35) * base
    con = [(-base / 2, -.012), (base / 2, -.012), (base * rng.uniform(.1, .42), largo * rng.uniform(.3, .62)), (pun, largo),
           (-base * rng.uniform(.3, .46), largo * rng.uniform(.25, .6))]
    with mover(x, y, rng.uniform(-.006, .006), rz=giro, rx=rng.uniform(-5, 5)):
        extruir(p, con, -g / 2, g / 2, mat, tinte, .001)


def vidrios_marco():
    """Los dientes de vidrio que quedan alrededor del hueco de 1 x 1,35."""
    p = pieza("vidrios_marco")
    x = -.4
    while x < .42:                                     # abajo: los que cortan
        b = rng.uniform(.09, .2)
        _diente(p, x + b / 2, .06, rng.uniform(-8, 8), rng.uniform(.07, .24), b)
        x += b * rng.uniform(.85, 1.25)
    x = -.4
    while x < .4:                                      # arriba: cuelgan
        b = rng.uniform(.1, .24)
        if rng.random() < .8:
            _diente(p, x + b / 2, 1.29, 180 + rng.uniform(-8, 8), rng.uniform(.06, .3), b)
        x += b
    for s in (-1, 1):
        y = .16
        while y < 1.18:
            b = rng.uniform(.1, .26)
            if rng.random() < .82:
                _diente(p, s * .44, y + b / 2, s * 90 + rng.uniform(-8, 8), rng.uniform(.05, .2), b)
            y += b
    for s in (-1, 1):                                  # las esquinas guardan los pedazos grandes
        with mover(s * .44, .06, 0):
            extruir(p, [(0, 0), (-s * .24, 0), (-s * .13, .1), (-s * .09, .27), (0, .36)], -.003, .003, "vidrio_roto", None, .001)


def astillas_marco():
    """Lo que queda de las varillas al romper la ventana a golpes."""
    p = pieza("astillas_marco")
    def cabo(x, y, giro, largo, an, g):
        con = [(-an / 2, 0), (an / 2, 0), (an / 2, largo * .72), (an * .28, largo), (an * .12, largo * .74), (-an * .12, largo * 1.12), (-an * .3, largo * .68), (-an / 2, largo * .85)]
        with mover(x, y, 0, rz=giro):
            extruir(p, con, -g / 2, g / 2, "madera", varia("d8bd92", .1), .003)
            _caja(p, (0, largo * .3, 0), (an * 1.02, largo * .62, g * 1.04), "pintura", BLANCO, .003, .5)
    cabo(0, .05, 3, .13, .055, .07)
    cabo(0, 1.3, 177, .19, .055, .07)
    cabo(-.45, .92, -92, .12, .045, .06)
    cabo(.45, .92, 88, .2, .045, .06)


if __name__ == "__main__":
    for f in (ventana_simple, ventana_tallada, ventana_moldura, ventana_panel):
        reiniciar(7)
        T.ECONOMIA[0] = True
        pe.caja = _sin_varillas
        f()
        pe.caja = _caja
        armar(f.__name__ + "_hueco", alcance=.8, mugre=0, fuerza=.6, rayos=14, suelo=False)
    for f in (hoja_ventana, vidrios_marco, astillas_marco):
        reiniciar(11)
        T.ECONOMIA[0] = False
        f()
        armar(f.__name__, alcance=.5, mugre=0, fuerza=.45, rayos=14, suelo=False)
