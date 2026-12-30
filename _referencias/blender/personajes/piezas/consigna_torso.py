"""Villa Consigna: el delantal de Sol ("PEOPLE'S LATTE") y las correas del bombo de Bruno.   python3 consigna_torso.py [textura] [pieza...] [cuerpos...]"""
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


def delantal_latte(c):
    """el delantal compartido; la falda se prueba también contra el jogging, que es lo que lleva Sol"""
    return delantal(c, ancho=1.22, arriba=.80, abajo=("piernas_jogging_", "torso_camisa_"))


def arnes(c):
    """las correas del bombo de Bruno: del vientre (detrás del bombo) por el hombro hasta el cinto de atrás. Van pegadas a la remera y se mueven con el cuerpo"""
    e = c.e; a, h = A.alturas(c); y = a + .07 * e; en = A.frente(c, a - .10 * e, h - .08 * e, aire=.004)
    return A.K.juntar(*A.tiras(c, en, y, .115 * e, "tira", .021, y, .42, .004, aire=.0085), A.cinto(c, y, "tira", .021, .004, en))


def arnes_t():
    l = A.Lienzo(72); [l.lona(n, "#2f63b8", .8) for n in ("frente", "canto", "tira", "vivo")]; l.guardar("pecho_correas_bombo")


if __name__ == "__main__": correr({"pecho_delantal_latte": (DEL, delantal_latte, latte_t, {}), "pecho_correas_bombo": (DEL, arnes, arnes_t, {})})
