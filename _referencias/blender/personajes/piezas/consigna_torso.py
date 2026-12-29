"""Villa Consigna: el delantal de Sol ("PEOPLE'S LATTE").   python3 consigna_torso.py [textura] [pieza...] [cuerpos...]"""
from aldea_torso import *
from aldea_torso import DEL, delantal
import aldea_torso as A

ARCO = ["#d8322b", "#ef8a34", "#f6cf4a", "#3fa35a", "#2f6fd0", "#8a4fc0"]


def corazon(x, y, r):
    t = np.linspace(0, 2 * np.pi, 70); return list(zip(x + r * np.sin(t) ** 3, y - r * (13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t)) / 16))


def latte_t():
    azul, cl = "#2f63b8", "#f7f1e2"; l = A.Lienzo(71); l.lona("frente", azul, .6).lona("canto", "#234a8c").lona("tira", "#234a8c", .8).lona("vivo", "#f6cf4a", .8)
    def f(d, w, h, im):
        A.texto(d, (w * .5, h * .125), "PEOPLE'S", h * .066, cl); A.texto(d, (w * .5, h * .205), "LATTE", h * .098, "#f6cf4a")
        d.polygon(corazon(w * .5, h * .335, h * .062), fill="#ee6fa8")
        for i, co in enumerate(ARCO): d.rectangle([0, h * (.432 + .0135 * i), w, h * (.4455 + .0135 * i)], fill=co)
        d.rounded_rectangle([w * .24, h * .575, w * .76, h * .79], 22, fill="#2a59a8", outline=cl, width=7); d.line([(w * .24, h * .615), (w * .76, h * .615)], fill=cl, width=5)
    l.dibujar("frente", f, .06, alto=.8).pliegues("frente", 7, 3).mugre("frente", .16, .85); l.guardar("pecho_delantal_latte")


if __name__ == "__main__": correr({"pecho_delantal_latte": (DEL, delantal, latte_t, {})})
