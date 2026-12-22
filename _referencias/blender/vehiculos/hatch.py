"""1 · Hatch: el auto chico de todos los días, de los noventa."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller import *
empezar()
faro_ = redondear([(.40, .615), (.74, .60), (.80, .72), (.77, .755), (.44, .715)], .02)
giro_ = [(.69, .5), (.9, .5), (.9, .9), (.705, .9)]
tras_ = redondear([(.60, .66), (.90, .66), (.90, .97), (.655, .97)], .025)
R = auto(dict(
    cuerpo=dict(zf=-1.98, zr=1.88, ancho=.86, hombro=[(-1.98, .72), (-1.6, .83), (-.95, .93), (0, .95), (1.88, .99)], bajo=[(-1.98, .24), (1.88, .27)],
        perfil=[(0, .05), (.12, .015), (.5, 0), (.78, .012), (.92, .03), (1, .045)], frente=[(0, .06), (.25, .0), (.5, .02), (1, .14)], cola=[(0, .08), (.3, 0), (.6, .02), (1, .07)],
        ruedas=[(-1.26, .31, .36), (1.24, .31, .36)], aleta=.022, corona=.045, rf=(.42, .38), rr=(.3, .22), comba_f=.10,
        costilla=lambda z, y: .012 * math.exp(-((y - .80 - z * .02) / .02) ** 2) - .010 * math.exp(-((y - .50) / .06) ** 2),
        bulto=lambda x, z: .012 * math.exp(-((abs(x) - .42) / .05) ** 2) if z < -.9 else 0),
    cabina=dict(z_parabrisas=(-1.02, -.28), z_luneta=(1.78, 1.36), y_bajo=.90, techo=[(-.28, 1.43), (.3, 1.47), (1.36, 1.40)], ancho=(.79, .62)),
    rueda=dict(r=.305, ancho=.18, llanta="taza", rayos=5), trocha=.735,
    puertas=[(-.72, .33), (.33, 1.12)], ventana_fija=(1.05, 1.5),
    capo=(.735, -1.03, .70, .74), tapa_cola=(.56, .60, .52, .05), luneta=(.14, .10, .05),
    faros=[(faro_, dict(giro_en=giro_))],
    traseras=[(tras_, [(rect(.5, .74, 1, .80), "luz_giro"), (rect(.5, .66, 1, .73), "luz_atras")], dict(costillas=5))],
    parrillas=[(rect(-.36, .63, .36, .70, .015), dict(tipo="h", n=2, fondo=.04)), (rect(-.40, .29, .40, .39, .02), dict(tipo="malla", n=3))],
    del_paragolpes=dict(y0=.24, y1=.575, z=-1.60, mat="plastico", fuera=[rect(-.40, .29, .40, .39, .02)], franja=(.50, .545, "goma")),
    tras_paragolpes=dict(y0=.26, y1=.545, z=1.58, mat="plastico", franja=(.47, .515, "goma")),
    cadera=(.36, .60, .10), filas=[(.98, 3, "banco")], tablero=dict(tipo="noventa"), patente_y=(.46, .63)))
for y in (.50,): moldura(R.puertas["1d"], R.c, [(-.68, y), (.29, y)], lados=(1,)); moldura(R.puertas["1i"], R.c, [(-.68, y), (.29, y)], lados=(-1,)); moldura(R.puertas["2d"], R.c, [(.37, y), (.84, y)], lados=(1,)); moldura(R.puertas["2i"], R.c, [(.37, y), (.84, y)], lados=(-1,))
terminar("hatch")
