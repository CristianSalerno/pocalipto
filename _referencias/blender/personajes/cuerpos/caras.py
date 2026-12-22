"""Caras: objetivos de la base (se suman sobre cualquier cuerpo). Gente común, no modelos."""
CARAS = {
    "comun": {  # cara larga y cansada, nariz ancha, mentón corto
        "nose/nose-volume-incr": .45, "nose/nose-hump-incr": .45, "nose/nose-width2-incr": .5, "nose/nose-point-down": .35,
        "nose/nose-trans-in": .0, "*eyes/eye-bag-incr": .9, "*eyes/eye-bag-out": .5, "*eyes/eye-corner2-down": .6,
        "*eyes/eye-scale-decr": .3, "chin/chin-prominent-decr": .5, "chin/chin-width-decr": .2, "chin/chin-bones-decr": .7,
        "mouth/mouth-angles-down": .5, "mouth/mouth-laugh-lines-out": .7, "mouth/mouth-upperlip-volume-decr": .7,
        "*cheek/cheek-bones-decr": .7, "*cheek/cheek-trans-down": .5, "*ears/ear-scale-incr": .45, "*ears/ear-wing-incr": .45,
        "eyebrows/eyebrows-angle-down": .5, "head/head-fat-incr": .25, "forehead/forehead-scale-vert-incr": .5,
        "l-eyes": 0},
    "redonda": {  # cachetes, papada, nariz de papa, ojos chicos y hundidos
        "head/head-round": .7, "head/head-fat-incr": .9, "*cheek/cheek-volume-incr": 1.0, "*cheek/cheek-trans-down": .6,
        "*cheek/cheek-bones-decr": .8, "nose/nose-volume-incr": .8, "nose/nose-point-width-incr": .9, "nose/nose-point-up": .25,
        "nose/nose-nostrils-width-incr": .6, "nose/nose-width3-incr": .6, "nose/nose-scale-vert-decr": .4,
        "*eyes/eye-scale-decr": .55, "*eyes/eye-bag-incr": .8, "*eyes/eye-push2-in": .3, "*eyes/eye-corner2-down": .4,
        "chin/chin-prominent-decr": .9, "chin/chin-height-decr": .5, "chin/chin-bones-decr": 1.0,
        "mouth/mouth-scale-horiz-decr": .35, "mouth/mouth-lowerlip-volume-incr": .5, "mouth/mouth-angles-down": .35,
        "*ears/ear-scale-incr": .2, "*ears/ear-lobe-incr": .6, "head/head-scale-horiz-incr": .35},
    "huesuda": {  # nariz ganchuda, orejas de soplillo, ojos salidos, mentón metido
        "head/head-oval": .5, "head/head-fat-decr": 1.0, "head/head-scale-vert-incr": .3, "head/head-scale-horiz-decr": .3,
        "*cheek/cheek-volume-decr": .9, "*cheek/cheek-inner-decr": .6, "*cheek/cheek-bones-incr": .4,
        "nose/nose-hump-incr": 1.0, "nose/nose-scale-vert-incr": .7, "nose/nose-scale-depth-incr": .6, "nose/nose-point-down": .8,
        "nose/nose-septumangle-decr": .3, "nose/nose-width1-decr": .3, "*ears/ear-wing-incr": 1.0, "*ears/ear-scale-incr": .7,
        "*eyes/eye-push1-out": .4, "*eyes/eye-bag-incr": .8, "*eyes/eye-bag-in": .5, "*eyes/eye-trans-in": .25,
        "chin/chin-prominent-decr": 1.0, "chin/chin-height-incr": .2, "chin/chin-width-decr": .6, "chin/chin-triangle": .3,
        "mouth/mouth-upperlip-volume-decr": .6, "mouth/mouth-lowerlip-volume-incr": .3, "mouth/mouth-trans-forward": .3,
        "forehead/forehead-temple-decr": .6, "eyebrows/eyebrows-angle-up": .3},
    "pera": {  # cara ancha abajo, boca chica, ojeras, nariz de botón
        "head/head-invertedtriangular": -.0, "head/head-round": .5, "head/head-fat-incr": .9, "*cheek/cheek-volume-incr": .9,
        "*cheek/cheek-trans-down": .9, "*cheek/cheek-bones-decr": .8, "nose/nose-volume-incr": .5, "nose/nose-point-up": .6,
        "nose/nose-point-width-incr": .7, "nose/nose-scale-vert-decr": .5, "*eyes/eye-bag-incr": .8, "*eyes/eye-corner2-down": .5,
        "*eyes/eye-scale-decr": .2, "chin/chin-prominent-decr": .8, "chin/chin-bones-decr": 1.0, "chin/chin-width-incr": .3,
        "mouth/mouth-scale-horiz-decr": .4, "mouth/mouth-angles-down": .5, "mouth/mouth-laugh-lines-out": .7,
        "*ears/ear-lobe-incr": .5},
    "caballo": {  # larga, dientona, nariz larga, ojos juntos
        "head/head-oval": .4, "head/head-fat-decr": .35, "head/head-scale-vert-incr": .15, "head/head-scale-horiz-decr": .1,
        "nose/nose-scale-vert-incr": .5, "nose/nose-hump-incr": .8, "nose/nose-point-down": .4, "nose/nose-volume-incr": .3,
        "chin/chin-height-incr": .25, "chin/chin-prominent-incr": .3, "chin/chin-width-decr": .5, "chin/chin-bones-decr": .8, "*cheek/cheek-volume-decr": .35,
        "mouth/mouth-trans-forward": .5, "mouth/mouth-upperlip-volume-decr": .5, "mouth/mouth-angles-down": .3, "mouth/mouth-laugh-lines-out": .8,
        "*eyes/eye-trans-in": .4, "*eyes/eye-bag-incr": 1.0, "*eyes/eye-scale-decr": .15, "*ears/ear-wing-incr": .6, "*ears/ear-scale-incr": .3},
    "frentudo": {  # frente grande, nariz hundida arriba y ancha abajo, mandíbula fuerte
        "forehead/forehead-scale-vert-incr": .25, "forehead/forehead-trans-forward": .6, "head/head-round": .3, "head/head-scale-horiz-incr": .4, "head/head-fat-incr": .5,
        "nose/nose-volume-incr": .9, "nose/nose-point-width-incr": .8, "nose/nose-hump-decr": .8, "nose/nose-point-up": .4, "nose/nose-nostrils-width-incr": .7,
        "*eyes/eye-bag-incr": .9, "*eyes/eye-push2-in": .3, "eyebrows/eyebrows-trans-forward": .5, "eyebrows/eyebrows-angle-down": .6,
        "chin/chin-prominent-incr": .3, "chin/chin-width-incr": .6, "mouth/mouth-scale-horiz-incr": .4, "mouth/mouth-angles-down": .5,
        "mouth/mouth-laugh-lines-out": .9, "*ears/ear-scale-incr": .4, "*cheek/cheek-volume-incr": .4},
}
for c in CARAS.values(): c.pop("l-eyes", None); [c.pop(k) for k in [k for k, x in c.items() if x == 0]]
# gesto de siempre: ojos cansados y boca floja
GESTO = {"*expression/eye-@-closure": .22}
