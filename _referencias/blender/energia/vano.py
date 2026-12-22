# VANOS DEL MOTOR (22/12/2026): lo que se ve al abrir el capó, con cuatro huecos para poner los repuestos.
#   Blender -b --python _referencias/blender/energia/vano.py -- <repo> [radiador vano_nafta vano_electrico vano_chico]
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Vector  # noqa: E402
import taller_energia as T  # noqa: E402
from vano_partes import (ALZA, FUN, MET, NARANJA, NEG, OXI, PLA, abrazadera, arriba, bandeja_bateria, bola, borne, cable, cable_pelado, caja, cartel_curvo,  # noqa: E402
                         carroceria, cartel, codo, correa, corrugado, cubo_rueda, cuna_motor, curva, detalle, disco, exportar, extruir, ficha, hojas,
                         hueco, hueco_rueda, malla, manguera, mover, para_leer, perno, pernos, polea, radiador, redondeo, rev, rng, rueda_auto,
                         soporte_radiador, tubo)


def deposito(pz, x, y0, z, w, d, h, tinte, tapa, calco=None, ry=0, nivel=None):
    """Tanque de plástico amarillento con costura, boca y tapa."""
    with mover(x, y0, z, ry):
        with detalle(0.6):
            with arriba():
                extruir(pz, redondeo(w, d, min(w, d) * 0.28, 4), 0, h, PLA, tinte, 0.012, 2)
                extruir(pz, redondeo(w + 0.008, d + 0.008, min(w, d) * 0.28, 4), h * 0.52, h * 0.52 + 0.005, PLA, tinte, 0.001)
                if nivel:                                            # líquido que se transparenta
                    extruir(pz, redondeo(w + 0.0012, d + 0.0012, min(w, d) * 0.28, 4), 0.012, h * 0.40, PLA, nivel, 0.001)
            rev(pz, (0, h - 0.002, 0), "y", [(0.026, 0), (0.024, 0.014)], PLA, tinte, 18)
            rev(pz, (0, h + 0.010, 0), "y", [(0.029, 0), (0.030, 0.003), (0.030, 0.018), (0.027, 0.022), (0, 0.022)], PLA, tapa, 22)
            for k in range(12):
                with mover(0, h + 0.021, 0, ry=360 * k / 12):
                    caja(pz, (0.030, 0, 0), (0.004, 0.014, 0.004), PLA, tapa, 0)
            if calco:
                an = min(w * 0.8, 0.10)
                with mover(0, h * 0.72, -d / 2 - 0.0008, ry=180):
                    cartel(pz, (0, 0, 0), an, an / T.REG[calco][5], calco)


def bancada(pz, s, z0, z1, tapa_tinte):
    """Una fila de cilindros de la V, con culata, tapa de válvulas, bobinas y múltiple de escape. s: lado."""
    zc, L = (z0 + z1) / 2, z1 - z0
    with mover(0, -0.42, 0, rz=-s * 35):
        caja(pz, (0, 0.165, zc), (0.150, 0.20, L - 0.02), FUN, "b8aca0", 0.006, 0.08)
        for k in range(5):
            caja(pz, (s * 0.077, 0.165, z0 + 0.05 + k * (L - 0.10) / 4), (0.010, 0.17, 0.012), FUN, "b8aca0", 0.003)
        caja(pz, (0, 0.268, zc), (0.164, 0.006, L - 0.004), MET, "9a8f80", 0.001, 0.08)
        caja(pz, (0, 0.300, zc), (0.160, 0.060, L), FUN, None, 0.006, 0.07)
        with detalle(0.7):                                           # tapa de válvulas con nervios
            extruir(pz, redondeo(0.150, 0.014, 0.004, 2, 0, 0.336), z0 + 0.006, z1 - 0.006, FUN, tapa_tinte, 0.003)
            con = [(-0.064, 0.340), (0.064, 0.340), (0.062, 0.375), (0.052, 0.392), (0.036, 0.397), (-0.036, 0.397), (-0.052, 0.392), (-0.062, 0.375)]
            extruir(pz, con, z0 + 0.012, z1 - 0.012, FUN, tapa_tinte, 0.010, 2)
            for k in range(3):
                caja(pz, (s * 0.036 - s * 0.014 * k, 0.3985, zc - 0.03), (0.006, 0.005, L * 0.62), FUN, "e8e0d4", 0.0015)
            for z in (z0 + 0.03, zc, z1 - 0.03):
                for q in (-1, 1):
                    perno(pz, (q * 0.070, 0.343, z), r=0.0058)
            # tres bobinas del lado de afuera... en el centro del valle
            for k in range(3):
                z = z0 + 0.075 + k * (L - 0.15) / 2
                rev(pz, (-s * 0.034, 0.396, z), "y", [(0.017, 0), (0.017, 0.006), (0.0145, 0.008), (0.0145, 0.012)], NEG, None, 16)
                caja(pz, (-s * 0.034, 0.415, z), (0.034, 0.020, 0.030), NEG, None, 0.004)
                ficha(pz, (-s * 0.034 + s * 0.026, 0.414, z), 90, t=(0.018, 0.013, 0.022), tinte="8c8c90" if k else "d8d0c0")
                perno(pz, (-s * 0.050, 0.4245, z + 0.004), r=0.0045)
        if s > 0:                                                    # tapa del aceite
            with detalle(0.4):
                rev(pz, (0.026, 0.397, z0 + 0.052), "y", [(0.026, 0), (0.024, 0.012), (0.029, 0.013), (0.030, 0.026), (0.026, 0.030), (0.010, 0.030), (0.009, 0.034), (0, 0.034)], PLA, "c8a028", 22)
                caja(pz, (0.026, 0.433, z0 + 0.052), (0.044, 0.012, 0.009), PLA, "c8a028", 0.002)
        # múltiple de escape con chapa térmica
        for k in range(3):
            z = z0 + 0.07 + k * (L - 0.14) / 2
            caja(pz, (s * 0.083, 0.298, z), (0.010, 0.046, 0.062), OXI, "b89880", 0.003)
            tubo(pz, curva((s * 0.084, 0.298, z), (s * 0.125, 0.300, z), (s * 0.128, 0.272, z), (s * 0.128, 0.240, z + 0.012), 7), 0.0205, OXI, "b08468", 10)
            for q in (-1, 1):
                perno(pz, (s * 0.088, 0.298, z + q * 0.025), (s, 0, 0), 0.0055, OXI, "8a7060")
        tubo(pz, [(s * 0.128, 0.240, z0 + 0.04), (s * 0.128, 0.236, zc), (s * 0.120, 0.215, z1), (s * 0.095, 0.12, z1 + 0.07)], [0.024, 0.027, 0.029, 0.029], OXI, "a87c60", 12)


def vano_nafta():
    pz = T.pieza("vano_nafta", (0, ALZA, 0))
    with mover(0, ALZA, 0):
        carroceria(pz, "vano_chapa")
        soporte_radiador(pz)
        hueco("hueco_radiador", 0, -0.470, -0.375)
        bandeja_bateria(pz, (-0.485, -0.285, -0.235), patas=0.16)
        rueda_auto(pz)
        # ---- bloque, cárter y bancadas
        z0, z1 = -0.155, 0.305
        extruir(pz, [(-0.13, -0.53), (0.13, -0.53), (0.165, -0.40), (0.10, -0.29), (-0.10, -0.29), (-0.165, -0.40)], z0, z1, FUN, "a89c90", 0.008)
        for s in (-1, 1):
            bancada(pz, s, z0, z1, "a8402c")
        caja(pz, (0, -0.245, 0.07), (0.17, 0.10, 0.44), FUN, None, 0.006, 0.08)                      # admisión baja
        for s in (-1, 1):                                            # toberas y riel de inyectores
            for k in range(3):
                z = z0 + 0.09 + k * 0.14
                tubo(pz, [(s * 0.060, -0.245, z), (s * 0.115, -0.215, z)], 0.019, FUN, None, 10, False)
        cuna_motor(pz, (0, -0.165, 0.030), 90, 0.85)
        # ---- frente del motor: tapa de distribución, poleas y correa
        extruir(pz, [(-0.115, -0.50), (0.115, -0.50), (0.165, -0.36), (0.185, -0.20), (0.115, -0.165), (-0.115, -0.165), (-0.185, -0.20), (-0.165, -0.36)],
                -0.176, -0.152, FUN, None, 0.005)
        pernos(pz, [(-0.105, -0.485, -0.176), (0.105, -0.485, -0.176), (-0.15, -0.35, -0.176), (0.15, -0.35, -0.176), (0.09, -0.178, -0.176), (-0.09, -0.178, -0.176)], (0, 0, -1), 0.0068)
        pol = {"ciguenal": (0, -0.415, 0.062), "alternador": (0.212, -0.235, 0.030), "agua": (0.0, -0.245, 0.050), "tensor": (0.105, -0.330, 0.028), "bomba": (-0.205, -0.250, 0.044)}
        zp = -0.206
        for n, (x, y, r) in pol.items():
            polea(pz, (x, y, zp), r, 0.024)
            tubo(pz, [(x, y, zp + 0.010), (x, y, -0.170)], min(0.018, r * 0.5), MET, "8a8379", 10)
        correa(pz, [pol["ciguenal"], pol["alternador"], pol["bomba"]], zp)
        # alternador con bobinado de cobre a la vista
        with mover(0.212, -0.235, -0.120):
            rev(pz, (0, 0, 0), "z", [(0.020, -0.058), (0.044, -0.056), (0.058, -0.046), (0.062, -0.034), (0.062, 0.028), (0.054, 0.046), (0.020, 0.052), (0, 0.052)], FUN, None, 26)
            rev(pz, (0, 0, -0.003), "z", [(0.0628, -0.012), (0.0645, -0.008), (0.0645, 0.008), (0.0628, 0.012)], MET, "c87840", 26)
            for k in range(10):
                with mover(rz=36 * k):
                    caja(pz, (0.0625, 0, -0.038), (0.004, 0.012, 0.016), NEG, "1a1a1a", 0.001)
            caja(pz, (0.066, 0.02, 0.0), (0.028, 0.034, 0.030), FUN, None, 0.005)
            perno(pz, (0.02, 0.035, 0.050), (0, 0, 1), 0.007)
        cable(pz, (0.232, -0.200, -0.070), (0.25, -0.12, -0.03), (0.36, -0.10, -0.06), (0.385, -0.17, -0.12), 0.0052, "a02c20", 14, 8)
        # bomba de dirección con su depósito
        rev(pz, (-0.205, -0.250, -0.130), "z", [(0, -0.050), (0.036, -0.050), (0.044, -0.040), (0.044, 0.030), (0.030, 0.045), (0, 0.045)], FUN, None, 20)
        with mover(-0.225, -0.205, -0.115):
            rev(pz, (0, 0, 0), "y", [(0, 0), (0.030, 0), (0.034, 0.010), (0.034, 0.062), (0.026, 0.074), (0.018, 0.076)], NEG, None, 20)
            rev(pz, (0, 0.074, 0), "y", [(0.022, 0), (0.023, 0.010), (0.020, 0.014), (0, 0.014)], PLA, "d0b030", 18)
        manguera(pz, (-0.245, -0.250, -0.105), (-0.33, -0.27, -0.07), (-0.36, -0.40, 0.0), (-0.40, -0.45, 0.08), 0.0085, 14, (1, 0), seg=9)
        # termostato y mangueras del radiador, sueltas
        rev(pz, (0.075, -0.185, -0.168), (0.25, 0.55, -1), [(0.040, 0), (0.038, 0.012), (0.024, 0.016), (0.021, 0.040)], FUN, None, 18)
        manguera(pz, (0.082, -0.166, -0.200), (0.092, -0.140, -0.245), (0.150, -0.085, -0.245), (0.215, -0.068, -0.292), 0.0205, 16, (1, 0), (0, 1), seg=16)
        abrazadera(pz, (0.200, -0.0715, -0.281), (0.6, 0.12, -0.45), 0.0206)
        manguera(pz, (-0.080, -0.360, -0.170), (-0.100, -0.365, -0.225), (-0.170, -0.395, -0.230), (-0.215, -0.400, -0.270), 0.0205, 14, (1, 1), (0, 1), seg=16)
        # ---- admisión trasera: pleno, mariposa y caja del filtro
        with detalle(0.8):
            with mover(ry=90):                                       # pleno atravesado
                extruir(pz, redondeo(0.105, 0.085, 0.034, 5, -0.305, -0.165), -0.165, 0.165, FUN, None, 0.014, 2)
            for k in range(6):
                x = -0.125 + k * 0.05
                tubo(pz, curva((x, -0.150, 0.262), (x, -0.120, 0.235), (x * 0.9, -0.150, 0.215), (x * 0.8, -0.215, 0.215), 8), 0.0165, FUN, None, 10, False)
        with mover(0, -0.1212, 0.308):
            with para_leer(-0.02, 0, 0):
                cartel(pz, (0, 0, 0.0004), 0.20, 0.05, "placa_motor")
        rev(pz, (0.165, -0.160, 0.305), "x", [(0.030, 0), (0.044, 0.002), (0.044, 0.010), (0.036, 0.012), (0.036, 0.046), (0.042, 0.048), (0.042, 0.054), (0.032, 0.054)], MET, "a8a296", 22)
        caja(pz, (0.190, -0.113, 0.305), (0.040, 0.022, 0.050), NEG, None, 0.004)
        ficha(pz, (0.190, -0.110, 0.272), 0, t=(0.026, 0.016, 0.026), tinte="b8b8b8")
        # manguera de aire corrugada
        pts = curva((0.214, -0.160, 0.305), (0.300, -0.150, 0.305), (0.330, -0.140, 0.110), (0.395, -0.140, 0.010), 32)
        tubo(pz, pts, [0.040 if k % 2 else 0.034 for k in range(33)], NEG, None, 16)
        for q, v in ((pts[1], pts[2] - pts[0]), (pts[-2], pts[-1] - pts[-3])):
            abrazadera(pz, q, v, 0.040)
        # caja del filtro
        with mover(0.485, -0.300, -0.085):
            with detalle(0.8):
                with arriba():
                    extruir(pz, redondeo(0.205, 0.235, 0.026, 4), 0, 0.110, NEG, None, 0.008, 2)
                    extruir(pz, redondeo(0.222, 0.252, 0.030, 4), 0.106, 0.122, NEG, None, 0.003)
                    extruir(pz, redondeo(0.205, 0.235, 0.030, 4), 0.120, 0.186, NEG, None, 0.020, 3)
                for k in range(6):
                    caja(pz, (-0.068 + 0.027 * k, 0.187, 0.050), (0.007, 0.006, 0.100), NEG, None, 0.002)
                with para_leer(0, 0.1864, -0.055):
                    cartel(pz, (0, 0, 0.0004), 0.140, 0.070, "aire")
                for (x, z, g) in ((-0.06, -0.128, 0), (0.06, -0.128, 0), (-0.113, 0.05, 90), (-0.06, 0.128, 180), (0.06, 0.128, 180)):
                    with mover(x, 0.118, z, ry=g):                   # ganchos de alambre
                        tubo(pz, codo([(-0.014, -0.028, -0.002), (-0.014, 0.022, -0.006), (0.014, 0.022, -0.006), (0.014, -0.028, -0.002)], 0.007, 2), 0.0018, MET, "c8c0b0", 5)
                        caja(pz, (0, -0.012, -0.006), (0.020, 0.032, 0.003), MET, "a8a090", 0.001)
                rev(pz, (-0.098, 0.150, 0.075), (-1, 0.05, 0.25), [(0.040, 0), (0.038, 0.022)], NEG, None, 18)
                tubo(pz, curva((0.0, 0.07, -0.118), (0.0, 0.07, -0.17), (-0.02, 0.07, -0.19), (-0.03, 0.02, -0.235), 8), 0.036, NEG, None, 14, True, (1.3, 0.8))
        # ---- tabique: servofreno, limpiaparabrisas, cables de comando
        with mover(-0.445, -0.165, 0.425):
            rev(pz, (0, 0, 0), "z", [(0.118, 0.030), (0.120, -0.018), (0.126, -0.022), (0.126, -0.032), (0.112, -0.040), (0.095, -0.075), (0.050, -0.086), (0, -0.088)], MET, "4a4640", 34)
            tubo(pz, [(0, 0, -0.084), (0, 0, -0.205)], 0.024, FUN, None, 16)
            for z in (-0.12, -0.17):
                tubo(pz, [(0.020, -0.005, z), (0.050, -0.012, z)], 0.0055, MET, "a88850", 8)
                tubo(pz, codo([(0.045, -0.011, z), (0.085, -0.02, z), (0.10, -0.10, z + 0.04), (0.13, -0.24, z + 0.05)], 0.03, 4), 0.0030, MET, "9a8a70", 6)
            deposito(pz, 0, 0.020, -0.145, 0.062, 0.105, 0.046, "d8c890", "c09820", None, 0, "8a6a30")
            manguera(pz, (0.07, 0.07, -0.050), (0.10, 0.10, -0.10), (0.20, 0.07, -0.11), (0.285, 0.015, -0.118), 0.0085, 14, (1, 1), seg=9)
        with mover(-0.445, -0.054, 0.375):
            with para_leer(0.0, -0.006, 0.0):
                pass
        # vaso de expansión y lavaparabrisas
        deposito(pz, 0.520, -0.235, 0.345, 0.190, 0.125, 0.165, "dcd2b0", "28282a", "refri", 0, "6c9c50")
        manguera(pz, (0.42, -0.125, 0.345), (0.36, -0.10, 0.345), (0.30, -0.30, 0.36), (0.24, -0.33, 0.335), 0.0100, 14, (1, 0), seg=9)
        deposito(pz, 0.590, -0.250, -0.345, 0.150, 0.115, 0.180, "d6d2c0", "2c5aa0", "lava", 0, "6888b0")
        cable(pz, (0.56, -0.10, -0.30), (0.52, -0.04, -0.20), (0.66, -0.05, 0.0), (0.685, -0.09, 0.30), 0.0040, "20201e", 16, 6, NEG)
        # caja de fusibles, con la tapa puesta de costado y relés
        with mover(-0.625, -0.150, 0.310, ry=0):
            caja(pz, (0, 0, 0), (0.105, 0.070, 0.175), NEG, None, 0.006, 0.06)
            with detalle(0.4):
                for k in range(8):
                    x, z = -0.028 + 0.028 * (k % 3), -0.062 + 0.030 * (k // 3)
                    caja(pz, (x, 0.044, z), (0.022, 0.024, 0.024), NEG, "8a8a8a" if k % 2 else None, 0.002)
                for k in range(12):
                    if k == 5:
                        continue
                    caja(pz, (-0.038 + 0.0152 * (k % 6), 0.040, 0.040 + 0.024 * (k // 6)), (0.0055, 0.013, 0.017), PLA, ("c03020", "2858a8", "d8b828", "38884a")[k * 7 % 4], 0.001)
        with mover(-0.640, -0.170, 0.170, ry=-6, rx=-68):
            caja(pz, (0, 0, 0), (0.108, 0.020, 0.160), NEG, None, 0.006, 0.06)
            with para_leer(0, 0.0104, 0):
                cartel(pz, (0, 0, 0), 0.092, 0.092 / T.REG["fusibles"][5], "fusibles")
        # ---- bornes sueltos de la batería
        borne(pz, (-0.330, -0.105, -0.120), 200, "a8281c", (-0.590, -0.185, 0.225), 0.07, rz=-12)
        borne(pz, (-0.655, -0.120, -0.150), 75, "222222", (-0.630, -0.30, -0.02), 0.07, rz=10)
        perno(pz, (-0.612, -0.235, 0.0), (1, 0, 0), 0.009)
        # ---- mazos de cables
        corrugado(pz, curva((-0.575, -0.165, 0.330), (-0.48, -0.06, 0.36), (-0.20, -0.02, 0.40), (0.06, -0.075, 0.395), 20), 0.0135)
        corrugado(pz, curva((0.06, -0.075, 0.395), (0.26, -0.11, 0.39), (0.30, -0.02, 0.38), (0.400, -0.045, 0.415), 14), 0.0115)
        corrugado(pz, curva((-0.17, -0.055, 0.385), (-0.10, -0.03, 0.28), (-0.145, -0.055, 0.22), (-0.150, -0.058, -0.10), 20), 0.0090)
        corrugado(pz, curva((0.11, -0.080, 0.395), (0.15, -0.02, 0.28), (0.145, -0.055, 0.22), (0.150, -0.058, -0.09), 20), 0.0090)
        for s in (-1, 1):
            for k in range(3):
                z = z0 + 0.075 + k * 0.155
                for q, t in ((-0.004, "c8a020"), (0, "b03020"), (0.004, "3a6a9a")):
                    cable(pz, (s * 0.150, -0.060, z + 0.03 + q), (s * 0.158, -0.042, z + 0.02 + q), (s * 0.182, -0.045, z + 0.006 + q), (s * 0.196, -0.062, z + q), 0.0021, t, 6, 5)
        corrugado(pz, curva((-0.62, -0.19, 0.24), (-0.66, -0.08, 0.0), (-0.68, -0.10, -0.20), (-0.66, -0.12, -0.42), 22), 0.0105)
        ficha(pz, (-0.655, -0.115, -0.425), 10)
        for k, t in enumerate(("c8a020", "3a6a9a", "d8d0c0")):       # un cable cortado y pelado
            cable_pelado(pz, (-0.02 + 0.01 * k, -0.085, 0.385), (-0.03, -0.03, 0.30), (0.03 + 0.02 * k, -0.02, 0.27), (-0.03 + 0.05 * k, -0.075, 0.245 - 0.006 * k), 0.0022, t)
        # varilla del aceite y calcos
        tubo(pz, codo([(-0.30, -0.36, 0.05), (-0.325, -0.18, 0.045), (-0.318, -0.085, 0.02)], 0.05, 4), 0.0042, MET, None, 6)
        tubo(pz, [(-0.318 + 0.016 * math.cos(a), -0.068 + 0.016 * math.sin(a), 0.017) for a in [2 * math.pi * k / 14 for k in range(15)]], 0.0034, PLA, "d8a818", 6, False)
        with para_leer(0.42, 0.0012, -0.555):
            cartel(pz, (0, -0.0075, 0.001), 0.072, 0.034, "aviso_calor")
        with para_leer(-0.36, -0.0012, -0.474):
            cartel(pz, (0, 0, 0.0004), 0.058, 0.040, "aviso_correa")
        hojas(pz, [(-0.68, 0.68, 0.014, 0.47, 0.51), (-0.60, 0.60, -0.010, -0.515, -0.500), (-0.66, -0.36, -0.275, -0.33, -0.15), (0.40, 0.56, -0.112, -0.16, 0.0),
                   (-0.36, 0.36, -0.540, -0.33, -0.24), (0.44, 0.68, -0.096, 0.05, 0.22), (-0.6, 0.6, 0.018, 0.53, 0.58)], 40)
    exportar("vano_nafta", 0.40, 0.35)


# ------------------------------------------------------------------ eléctrico
def enchufe_hv(pz, c, dir_, r=0.0135, tinte=NARANJA):
    """Conector naranja de alta tensión: base negra, cuerpo con nervios y prensacable. dir_: hacia dónde sale."""
    with detalle(0.4):
        rev(pz, c, dir_, [(0, 0), (r * 2.1, 0), (r * 2.1, 0.005), (r * 1.75, 0.007), (r * 1.75, 0.012)], NEG, None, 16)
        rev(pz, c, dir_, [(r * 1.70, 0.010), (r * 1.70, 0.036), (r * 1.50, 0.040), (r * 1.50, 0.046), (r * 1.62, 0.047), (r * 1.62, 0.058), (r * 1.10, 0.064), (r * 0.9, 0.064)], PLA, tinte, 16)


def cable_hv(pz, a, va, b, vb, r=0.0135, tiro=0.13, tiro2=None, n=20):
    """Cable grueso naranja entre dos conectores; va y vb son las direcciones de salida."""
    a, b, va, vb = Vector(a), Vector(b), Vector(va).normalized(), Vector(vb).normalized()
    enchufe_hv(pz, a, va, r)
    enchufe_hv(pz, b, vb, r)
    p0, p3 = a + va * 0.050, b + vb * 0.050
    pts = curva(p0, p0 + va * tiro, p3 + vb * (tiro2 or tiro), p3, n)
    tubo(pz, pts, r, PLA, NARANJA, 11)
    for k in (n // 3, 2 * n // 3):                                   # precintos y cinta
        v = (pts[k + 1] - pts[k - 1]).normalized()
        rev(pz, pts[k], v, [(r * 0.98, -0.010), (r * 1.09, -0.009), (r * 1.09, 0.009), (r * 0.98, 0.010)], NEG, None, 11)
    return pts


def vano_electrico():
    pz = T.pieza("vano_electrico", (0, ALZA, 0))
    with mover(0, ALZA, 0):
        carroceria(pz, "vano_chapa_e", False, False)
        soporte_radiador(pz)
        hueco("hueco_radiador", 0, -0.470, -0.375)
        bandeja_bateria(pz, (-0.485, -0.285, -0.235), patas=0.16)
        rueda_auto(pz)
        # ---- tapa negra moldeada donde iría el radiador
        with arriba(0, -0.046, -0.362):
            extruir(pz, redondeo(0.700, 0.176, 0.030, 4), 0, 0.022, NEG, None, 0.008, 2)
        for k in range(11):
            caja(pz, (-0.30 + 0.060 * k, -0.0235, -0.395), (0.036, 0.006, 0.070), NEG, None, 0.0025)
        with para_leer(0, -0.0236, -0.312):
            cartel(pz, (0, 0, 0.0004), 0.300, 0.030, "no_cortar")
        for (x, z) in ((-0.325, -0.300), (0.325, -0.300), (-0.325, -0.425), (0.325, -0.425)):
            rev(pz, (x, -0.0245, z), "y", [(0.0125, 0), (0.0115, 0.004), (0.004, 0.005), (0.003, 0.002), (0, 0.002)], PLA, "4a4844", 14)
        # ---- motor con carcasa nervada, tapa y reductora
        y0, zm = -0.375, -0.050
        rev(pz, (0, y0, zm), "x", [(0, -0.265), (0.060, -0.265), (0.066, -0.250), (0.128, -0.242), (0.150, -0.225), (0.150, 0.150), (0.158, 0.152), (0.158, 0.170)], FUN, None, 36)
        for k in range(11):
            x = -0.195 + 0.031 * k
            rev(pz, (x, y0, zm), "x", [(0.149, -0.004), (0.164, -0.0025), (0.164, 0.0025), (0.149, 0.004)], FUN, None, 30)
        rev(pz, (0.170, y0, zm), "x", [(0.170, 0), (0.176, 0.006), (0.170, 0.050), (0.135, 0.085), (0.070, 0.100), (0.060, 0.120), (0, 0.120)], FUN, "a89c90", 32)
        with detalle(0.5):
            for k in range(8):
                a = 2 * math.pi * k / 8
                perno(pz, (-0.243, y0 + 0.105 * math.sin(a), zm + 0.105 * math.cos(a)), (-1, 0, 0), 0.0068)
                caja(pz, (0.215, y0 + 0.160 * math.sin(a), zm + 0.160 * math.cos(a)), (0.060, 0.012, 0.012), FUN, None, 0.003)
        caja(pz, (0, -0.215, -0.050), (0.390, 0.085, 0.236), FUN, "b8aca0", 0.008, 0.07)
        cuna_motor(pz, (0, -0.150, -0.050), 0, 0.85, True)
        for s in (-1, 1):                                            # patas de goma del motor
            caja(pz, (s * 0.265, -0.440, -0.05), (0.200, 0.030, 0.070), OXI, "a89888", 0.004)
            disco(pz, (s * 0.360, -0.440, -0.05), "y", 0.040, 0.050, NEG, None, 20)
            perno(pz, (s * 0.360, -0.415, -0.05), r=0.010)
        # ---- inversor: caja de aluminio con aletas
        with mover(0, -0.265, 0.255):
            with detalle(0.7):
                with arriba():
                    extruir(pz, redondeo(0.500, 0.250, 0.022, 4), 0, 0.095, FUN, "d8d2c8", 0.004)
                    extruir(pz, redondeo(0.524, 0.274, 0.026, 4), 0.094, 0.104, FUN, "d8d2c8", 0.002)
                    extruir(pz, redondeo(0.506, 0.256, 0.022, 4), 0.106, 0.142, FUN, None, 0.006)
                for k in range(19):                                  # aletas a los dos lados del cartel
                    x = -0.234 + 0.026 * k
                    corto = abs(x) < 0.150
                    caja(pz, (x, 0.156, 0.052 if corto else 0.0), (0.0055, 0.034, 0.130 if corto else 0.236), FUN, "e4ded4", 0.0012)
                pernos(pz, [(x, 0.104, z) for x in (-0.236, -0.08, 0.08, 0.236) for z in (-0.1310, 0.1310)], r=0.0062)
                with para_leer(0, 0.1424, -0.070):
                    caja(pz, (0, 0, 0.0005), (0.278, 0.088, 0.003), NEG, None, 0.001)
                    cartel(pz, (0, 0, 0.0024), 0.268, 0.0804, "inversor")
                with mover(-0.172, 0.052, -0.1256, ry=180):
                    cartel(pz, (0, 0, 0), 0.110, 0.055, "tension")
                for k in range(9):                                   # nervios del costado de delante
                    caja(pz, (-0.09 + 0.040 * k, 0.050, -0.127), (0.006, 0.076, 0.010), FUN, None, 0.002)
            # ficha de señal y su mazo
            ficha(pz, (0.150, 0.060, -0.145), 0, t=(0.050, 0.026, 0.034), tinte="8c8c90")
        corrugado(pz, curva((0.150, -0.205, 0.090), (0.17, -0.20, 0.03), (0.245, -0.18, 0.06), (0.250, -0.10, 0.20), 14), 0.0095)
        corrugado(pz, curva((0.250, -0.10, 0.20), (0.255, 0.0, 0.36), (0.10, -0.02, 0.405), (-0.10, -0.035, 0.405), 20), 0.0095)
        corrugado(pz, curva((-0.10, -0.035, 0.405), (-0.30, -0.05, 0.405), (-0.42, -0.03, 0.40), (-0.575, -0.150, 0.350), 20), 0.0115)
        # ---- caja de conexiones de alta tensión, adelante del lado +X
        with mover(0.500, -0.290, -0.215):
            with detalle(0.7):
                with arriba():
                    extruir(pz, redondeo(0.250, 0.245, 0.020, 4), 0, 0.100, NEG, None, 0.005)
                    extruir(pz, redondeo(0.268, 0.263, 0.024, 4), 0.100, 0.112, PLA, NARANJA, 0.003)
                    extruir(pz, redondeo(0.250, 0.245, 0.022, 4), 0.112, 0.140, NEG, None, 0.010, 2)
                for (x, z) in ((-0.106, -0.102), (0.106, -0.102), (-0.106, 0.102), (0.106, 0.102)):
                    rev(pz, (x, 0.137, z), "y", [(0.012, 0), (0.012, 0.004), (0.010, 0.005)], NEG, None, 14)
                    perno(pz, (x, 0.140, z), r=0.0055)
                with para_leer(0, 0.1404, -0.030):
                    cartel(pz, (0, 0, 0.0004), 0.170, 0.085, "tension")
                # desconectador de servicio, con la manija naranja a medio sacar
                caja(pz, (0.0, 0.147, 0.066), (0.120, 0.018, 0.052), NEG, None, 0.004)
                with mover(0.0, 0.160, 0.066, rz=9):
                    caja(pz, (0, 0.004, 0), (0.098, 0.018, 0.038), PLA, NARANJA, 0.004)
                    tubo(pz, codo([(-0.040, 0.010, 0), (-0.040, 0.044, 0.004), (0.040, 0.044, 0.004), (0.040, 0.010, 0)], 0.014, 4), 0.0068, PLA, NARANJA, 9)
        # ---- cables gruesos
        cable_hv(pz, (0.255, -0.215, 0.205), (1, 0.12, 0), (0.372, -0.225, -0.150), (-1, 0.15, 0.35), 0.0135, 0.10, 0.10)
        cable_hv(pz, (0.255, -0.215, 0.268), (1, 0.12, 0), (0.440, -0.225, -0.090), (-0.2, 0.25, 1), 0.0135, 0.12, 0.10)
        for k in range(3):                                           # tres fases, del inversor al motor
            cable_hv(pz, (-0.254, -0.215, 0.180 + 0.056 * k), (-1, 0.10 + 0.12 * k, 0), (-0.236, -0.330 - 0.012 * k, -0.115 + 0.062 * k), (-1, 0.25, 0.1), 0.0125, 0.085 + 0.022 * k, 0.09 + 0.02 * k)
        cable_hv(pz, (-0.150, -0.150, 0.387), (0, 0.55, 0.6), (-0.640, -0.255, 0.235), (0, 1, 0.1), 0.0120, 0.06, 0.16, 24)
        # cable de carga que cruza por delante, mordido y con el cobre a la vista
        p = curva((0.624, -0.235, -0.250), (0.70, -0.20, -0.27), (0.66, -0.05, -0.36), (0.560, -0.060, -0.385), 14)
        enchufe_hv(pz, (0.622, -0.235, -0.250), (1, 0.1, 0), 0.0115)
        tubo(pz, p, 0.0115, PLA, NARANJA, 11)
        v = (p[-1] - p[-2]).normalized()
        disco(pz, p[-1], v, 0.0112, 0.002, NEG, None, 11)
        for k in range(11):
            a = k * 2.4
            w = Vector((math.cos(a) * 0.3, math.cos(a), math.sin(a))) * 0.0018 * math.sqrt(k)
            tubo(pz, [p[-1] + w, p[-1] + v * 0.016 + w * 1.3, p[-1] + v * (0.026 + 0.003 * (k % 3)) + w * 2.6], 0.0013, MET, "d8843c", 4)
        # ---- refrigerante rosado, bomba y mangueras
        deposito(pz, 0.520, -0.235, 0.350, 0.190, 0.125, 0.165, "e0d6c0", "28282a", "refri", 0, "c05a80")
        manguera(pz, (0.42, -0.170, 0.345), (0.36, -0.15, 0.345), (0.33, -0.18, 0.33), (0.262, -0.225, 0.330), 0.0110, 14, (1, 1), seg=10)
        rev(pz, (0.330, -0.470, 0.190), "y", [(0, 0), (0.046, 0), (0.050, 0.010), (0.050, 0.050), (0.040, 0.060), (0.034, 0.110), (0, 0.112)], NEG, None, 22)
        manguera(pz, (0.330, -0.365, 0.190), (0.330, -0.30, 0.19), (0.40, -0.28, 0.30), (0.47, -0.225, 0.330), 0.0130, 14, (1, 1), seg=12)
        # ---- servofreno eléctrico y su depósito
        with mover(-0.420, -0.235, 0.405):
            caja(pz, (0, 0, -0.045), (0.105, 0.100, 0.090), FUN, None, 0.008, 0.06)
            tubo(pz, [(0, 0.005, -0.088), (0, 0.005, -0.150)], 0.026, FUN, None, 16)
            for z in (-0.105, -0.135):
                tubo(pz, codo([(-0.020, 0.0, z), (-0.055, -0.01, z), (-0.07, -0.10, z - 0.02), (-0.10, -0.24, z - 0.04)], 0.025, 4), 0.0030, MET, "9a8a70", 6)
            deposito(pz, 0, 0.040, -0.085, 0.075, 0.110, 0.055, "d8c890", "c09820", "frenos", 0, "8a6a30")
        # ---- caja de fusibles y vestiduras negras sobre los costados
        with mover(-0.640, -0.180, 0.350):
            caja(pz, (0, 0, 0), (0.095, 0.070, 0.150), NEG, None, 0.008, 0.06)
            with para_leer(0, 0.0354, 0):
                cartel(pz, (0, 0, 0), 0.080, 0.080 / T.REG["fusibles"][5], "fusibles")
        malla(pz, lambda u, v: (-0.66 + 1.32 * u, -0.030 - 0.030 * v ** 2 - 0.004 * (math.sin(u * 60) > 0.8), 0.446 - 0.062 * v), 60, 4, NEG, (0, 1, -0.5), None, (1.32, 0.07))
        malla(pz, lambda u, v: (-0.66 + 1.32 * u, -0.060 - 0.034 * v, 0.384 + 0.004 * v), 30, 1, NEG, (0, 0, -1), None, (1.32, 0.034))
        for x in (-0.60, -0.30, 0.0, 0.30, 0.60):
            rev(pz, (x, -0.0320, 0.420), (0, 1, -0.35), [(0.0125, 0), (0.0115, 0.004), (0.004, 0.005), (0, 0.003)], PLA, "4a4844", 14)
        # ---- bornes sueltos y mazos
        borne(pz, (-0.330, -0.105, -0.120), 200, "a8281c", (-0.590, -0.200, 0.330), 0.07, rz=-12)
        borne(pz, (-0.655, -0.120, -0.150), 75, "222222", (-0.630, -0.30, -0.02), 0.07, rz=10)
        perno(pz, (-0.612, -0.235, 0.0), (1, 0, 0), 0.009)
        corrugado(pz, curva((0.60, -0.17, -0.10), (0.68, -0.06, 0.02), (0.69, -0.07, 0.20), (0.66, -0.09, 0.36), 18), 0.0100)
        corrugado(pz, curva((-0.62, -0.20, 0.28), (-0.68, -0.08, 0.05), (-0.68, -0.10, -0.20), (-0.66, -0.12, -0.42), 22), 0.0100)
        ficha(pz, (-0.655, -0.115, -0.425), 10)
        for k, t in enumerate(("c8a020", "3a6a9a", "d8d0c0")):
            cable_pelado(pz, (0.235, -0.110 + 0.004 * k, 0.17), (0.27, -0.06, 0.10), (0.26 + 0.02 * k, -0.10, 0.05), (0.262 + 0.022 * k, -0.105 - 0.012 * k, 0.000 - 0.012 * k), 0.0022, t)
        with para_leer(0.42, 0.0012, -0.555):
            cartel(pz, (0, -0.0075, 0.001), 0.085, 0.0425, "datos")
        hojas(pz, [(-0.68, 0.68, 0.014, 0.47, 0.51), (-0.60, 0.60, -0.010, -0.515, -0.500), (-0.66, -0.36, -0.275, -0.33, -0.15), (0.40, 0.58, -0.150, -0.30, -0.18),
                   (-0.30, 0.30, -0.024, -0.43, -0.30), (0.44, 0.68, -0.096, 0.05, 0.22), (-0.6, 0.6, 0.018, 0.53, 0.58), (-0.2, 0.2, -0.124, 0.17, 0.24)], 38)
    exportar("vano_electrico", 0.40, 0.35)


# ------------------------------------------------------------------ chico: un cilindro al aire, sobre su bastidor
def vano_chico():
    pz = T.pieza("vano_chico", (0, ALZA, 0))
    PIN = "pintura_amarilla"
    with mover(0, ALZA, 0):
        # ---- bastidor de caños con soldaduras
        cano = lambda pts, r=0.019, cod=0.07, mat=PIN: tubo(pz, codo([Vector(p) for p in pts], cod, 5), r, mat, None, 12)
        for z in (-0.40, 0.40):
            cano([(-0.66, -0.505, z), (0.66, -0.505, z)], 0.021)
        for x in (-0.64, 0.0, 0.64):
            cano([(x, -0.507, -0.40), (x, -0.507, 0.40)], 0.019)
        cano([(-0.64, -0.50, 0.40), (-0.64, -0.055, 0.40), (0.64, -0.055, 0.40), (0.64, -0.50, 0.40)], 0.021, 0.10)       # arco de atrás
        for s in (-1, 1):
            cano([(s * 0.64, -0.075, 0.34 if s > 0 else 0.40), (s * 0.64, -0.13, 0.05), (s * 0.64, -0.36, -0.34), (s * 0.64, -0.50, -0.40)], 0.019, 0.09)
            cano([(s * 0.64, -0.50, 0.0), (s * 0.64, -0.17, 0.02)], 0.015)
            cano([(s * 0.30, -0.055, 0.40), (s * 0.30, -0.50, 0.40)], 0.014)
        for (x, y, z) in ((-0.64, -0.505, -0.40), (0.64, -0.505, -0.40), (-0.64, -0.505, 0.40), (0.64, -0.505, 0.40)):
            for k in range(9):                                       # cordón de soldadura
                a = 2 * math.pi * k / 9
                bola(pz, (x + 0.021 * math.cos(a), y + 0.017, z + 0.021 * math.sin(a)), 0.0062, OXI, "8a7868", 5, 3)
        for s in (-1, 1):
            for z in (-0.40, 0.40):
                rev(pz, (s * 0.665, -0.505, z), (s, 0, 0), [(0.024, -0.03), (0.026, -0.028), (0.026, 0.004), (0.020, 0.010), (0, 0.010)], NEG, None, 14)
                caja(pz, (s * 0.60, -0.555, z), (0.075, 0.060, 0.050), NEG, None, 0.008)
        # piso de chapa con bultitos y agujeros
        malla(pz, lambda u, v: (-0.655 + 1.31 * u, -0.483 + 0.0025 * math.sin(u * 31) * math.sin(v * 17), -0.392 + 0.784 * v), 14, 10, OXI, (0, 1, 0), "e0d4c8", (1.31, 0.78))
        with detalle(0.6):
            for i in range(19):
                for j in range(11):
                    x, z = -0.60 + 0.0667 * i, -0.36 + 0.072 * j
                    if abs(x) < 0.24 and -0.12 < z < 0.22:
                        continue
                    with mover(x, -0.4825, z, ry=45 if (i + j) % 2 else -45):
                        caja(pz, (0, 0, 0), (0.032, 0.005, 0.009), OXI, "ece0d4", 0.0015)
        # ---- radiador chico, adelante
        soporte_radiador(pz, -0.460, -0.350, 0.42, 0.294, 0.228)
        caja(pz, (0, -0.478, -0.350), (0.40, 0.022, 0.060), OXI, None, 0.003)
        for s in (-1, 1):
            cano([(s * 0.228, -0.500, -0.350), (s * 0.228, -0.172, -0.350)], 0.010)
        hueco("hueco_radiador", 0, -0.460, -0.350, 0, 0.70)
        # ---- batería sobre una repisa
        bandeja_bateria(pz, (-0.445, -0.385, -0.215), 0.78, 0.105)
        borne(pz, (-0.300, -0.235, -0.110), 205, "a8281c", (-0.235, -0.330, 0.080), 0.06, rz=-10)
        borne(pz, (-0.580, -0.245, -0.120), 70, "222222", (-0.600, -0.45, 0.10), 0.06, rz=8)
        perno(pz, (-0.600, -0.478, 0.10), r=0.009)
        # ---- cárter
        for s in (-1, 1):
            caja(pz, (s * 0.115, -0.468, 0.03), (0.050, 0.030, 0.330), FUN, "a89c90", 0.005)
            pernos(pz, [(s * 0.115, -0.453, z) for z in (-0.105, 0.165)], r=0.009)
        with mover(ry=90):
            con = [(-0.125, -0.455), (0.085, -0.455), (0.130, -0.410), (0.135, -0.235), (0.120, -0.205), (-0.120, -0.205), (-0.150, -0.250), (-0.155, -0.400)]
            extruir(pz, con, -0.120, 0.120, FUN, None, 0.010, 2)
            con2 = [(a * 0.93 - 0.001, -0.330 + (b + 0.330) * 0.92) for (a, b) in con]
            extruir(pz, con2, 0.120, 0.150, FUN, "b8aca0", 0.008, 2)
            extruir(pz, con2, -0.150, -0.120, FUN, "b8aca0", 0.008, 2)
        pernos(pz, [(0.150, y, z) for (y, z) in ((-0.235, -0.09), (-0.235, 0.10), (-0.42, 0.11), (-0.42, -0.08), (-0.33, 0.125))], (1, 0, 0), 0.0068)
        for k in range(6):                                           # nervios de delante
            caja(pz, (-0.090 + 0.036 * k, -0.335, -0.136), (0.007, 0.170, 0.012), FUN, None, 0.002)
        caja(pz, (0, -0.196, 0.0), (0.300, 0.030, 0.205), FUN, None, 0.005, 0.06)
        cuna_motor(pz, (0, -0.160, -0.015), 0, 0.68, bocas=(0.0,))
        rev(pz, (0.085, -0.255, -0.133), (0, 0.45, -1), [(0.020, 0), (0.020, 0.018), (0.027, 0.019), (0.027, 0.034), (0.022, 0.038), (0, 0.038)], PLA, "c8a028", 18)       # tapón del aceite
        # ---- cilindro inclinado hacia atrás, con aletas
        with mover(0.0, -0.285, 0.130, rx=33):
            tubo(pz, [(0, -0.02, 0), (0, 0.250, 0)], 0.056, FUN, "9a9084", 20)
            with detalle(0.5):
                for k in range(11):
                    y = 0.028 + 0.0185 * k
                    w = 0.205 if k < 7 else 0.222
                    with arriba(0, y, 0):
                        extruir(pz, redondeo(w, w * 0.92, 0.040, 4), 0, 0.0055, FUN, "c8beb0" if k < 7 else "dcd4c8", 0.0012)
                for (x, z) in ((-0.066, -0.058), (0.066, -0.058), (-0.066, 0.058), (0.066, 0.058)):
                    tubo(pz, [(x, 0.0, z), (x, 0.246, z)], 0.0065, MET, "8a7a68", 8)
                    perno(pz, (x, 0.244, z), r=0.0095)
            with arriba(0, 0.236, 0):
                extruir(pz, redondeo(0.112, 0.112, 0.030, 4), 0, 0.022, FUN, "a8402c", 0.006, 2)
            # bujía, capuchón y cable que salta
            with mover(0.0, 0.252, -0.030, rx=-28):
                rev(pz, (0, 0, 0), "y", [(0.0125, 0), (0.0125, 0.010), (0.009, 0.012), (0.0085, 0.022)], MET, "a89a84", 6)
                rev(pz, (0, 0.018, 0), "y", [(0.0125, 0), (0.0140, 0.004), (0.0125, 0.034), (0.009, 0.040), (0, 0.040)], NEG, None, 14)
            buj = T.PILA[-1] @ Vector((0, 0.285, -0.045))
        buj = T.PILA[-1].inverted() @ buj
        cable(pz, buj, buj + Vector((0, 0.05, -0.04)), (-0.13, 0.0, 0.10), (-0.165, -0.205, 0.070), 0.0052, "1c1c1c", 16, 8, NEG)
        caja(pz, (-0.160, -0.215, 0.075), (0.050, 0.046, 0.060), NEG, None, 0.005)                    # bobina de encendido
        # ---- arranque a soga del lado de la batería
        with mover(-0.150, -0.335, 0.010):
            rev(pz, (0, 0, 0), (-1, 0, 0), [(0.118, 0), (0.122, 0.006), (0.122, 0.034), (0.112, 0.046), (0.060, 0.050), (0.054, 0.060), (0.026, 0.064), (0, 0.064)], FUN, "b03a28", 34)
            with detalle(0.5):
                for k in range(12):
                    with mover(rx=30 * k):
                        caja(pz, (-0.0485, 0.086, 0), (0.004, 0.034, 0.009), NEG, "141414", 0.001)
                for k in range(3):
                    a = 2 * math.pi * k / 3 + 0.5
                    perno(pz, (-0.046, 0.105 * math.sin(a), 0.105 * math.cos(a)), (-1, 0, 0), 0.0060)
                perno(pz, (-0.064, 0, 0), (-1, 0, 0), 0.0100)
            caja(pz, (-0.022, 0.108, -0.062), (0.026, 0.026, 0.030), NEG, None, 0.004)
            tubo(pz, curva((-0.022, 0.112, -0.070), (-0.022, 0.135, -0.105), (-0.030, 0.120, -0.150), (-0.040, 0.060, -0.165), 12), 0.0034, PLA, "d8d0b8", 6)
            with mover(-0.040, 0.052, -0.166, rz=12):                # manija colgando
                tubo(pz, codo([(-0.042, 0, 0), (0.042, 0, 0)], 0.01, 2), [0.0125, 0.0125], NEG, None, 12)
        # ---- piñón, cadena y corona hacia el eje de la rueda
        with mover(ry=90):                                           # x local = -z, z local = x
            circ = [(0.020, -0.345, 0.040), (-0.265, -0.400, 0.072)]
            correa(pz, circ, 0.192, 0.013, 0.007)
            for (x, y, r) in circ:
                disco(pz, (x, y, 0.192), "z", r, 0.006, OXI, "a08c7a", 26)
                n = int(2 * math.pi * r / 0.016)
                for k in range(n):
                    a = 2 * math.pi * k / n
                    with mover(x + (r + 0.004) * math.cos(a), y + (r + 0.004) * math.sin(a), 0.192, rz=math.degrees(a)):
                        caja(pz, (0, 0, 0), (0.014, 0.007, 0.0045), OXI, "8a7868", 0)
                rev(pz, (x, y, 0.194), "z", [(r * 0.45, 0), (r * 0.42, 0.012), (0.012, 0.014), (0.012, 0.022), (0, 0.022)], MET, "9a9184", 18)
                for k in range(5):
                    a = 2 * math.pi * k / 5
                    disco(pz, (x + r * 0.68 * math.cos(a), y + r * 0.68 * math.sin(a), 0.1955), "z", r * 0.15, 0.001, NEG, "181818", 10)
            tubo(pz, [(0.020, -0.345, 0.14), (0.020, -0.345, 0.20)], 0.014, MET, "9a9184", 12)
        tubo(pz, [(-0.60, -0.400, 0.265), (0.60, -0.400, 0.265)], 0.0125, MET, "a09688", 14)
        for x in (-0.34, 0.36):                                      # soportes de rulemán del eje
            caja(pz, (x, -0.472, 0.265), (0.050, 0.014, 0.140), FUN, None, 0.003)
            caja(pz, (x, -0.425, 0.265), (0.036, 0.090, 0.070), FUN, None, 0.012)
            pernos(pz, [(x, -0.465, 0.265 + q) for q in (-0.055, 0.055)], r=0.0085)
        # ---- escape: caño y silenciador con chapa perforada
        tubo(pz, curva((0.075, -0.165, 0.215), (0.210, -0.150, 0.200), (0.330, -0.150, 0.180), (0.400, -0.235, 0.110), 16), 0.0190, OXI, "b08468", 12)
        rev(pz, (0.088, -0.163, 0.214), (1, 0.1, -0.1), [(0.036, -0.004), (0.036, 0.006), (0.019, 0.008)], OXI, "a08068", 14)
        with mover(0.410, -0.285, -0.020):
            rev(pz, (0, 0, 0), "z", [(0, -0.160), (0.045, -0.160), (0.066, -0.148), (0.070, -0.138), (0.070, 0.138), (0.066, 0.148), (0.045, 0.160), (0, 0.160)], OXI, "a87c60", 28)
            for z in (-0.105, 0.105):
                rev(pz, (0, 0, z), "z", [(0.0695, -0.009), (0.0735, -0.008), (0.0735, 0.008), (0.0695, 0.009)], MET, "8a8074", 28)
                caja(pz, (0, -0.120, z), (0.020, 0.100, 0.022), OXI, None, 0.003)
            malla(pz, lambda u, v: (0.080 * math.cos(math.radians(38 + 104 * u)), 0.080 * math.sin(math.radians(38 + 104 * u)), -0.085 + 0.170 * v), 12, 4, MET, (0, 1, 0), "b0a89a", (0.145, 0.17))
            with detalle(0.5):
                for i in range(5):
                    for j in range(8):
                        a = math.radians(54 + 18 * i)
                        disco(pz, (0.0803 * math.cos(a), 0.0803 * math.sin(a), -0.070 + 0.020 * j), (math.cos(a), math.sin(a), 0), 0.0058, 0.001, NEG, "141210", 8)
            tubo(pz, codo([(0, 0.010, -0.155), (0, 0.010, -0.195), (0.055, -0.010, -0.250)], 0.03, 4), 0.0155, OXI, "8a6450", 12, False)
            tubo(pz, [(0.020, 0.0027, -0.215), (0.0545, -0.0098, -0.2495)], 0.0138, NEG, "141210", 10)
            with mover(0.052, 0.052, -0.118, ry=0):
                pass
        # ---- tanque de nafta con tapa, llave y calco
        with mover(-0.385, -0.170, 0.235):
            with mover(ry=90):
                extruir(pz, redondeo(0.205, 0.165, 0.070, 7), -0.175, 0.175, FUN, "e2503a", 0.030, 4)
                for x in (-0.105, 0.105):
                    extruir(pz, redondeo(0.211, 0.171, 0.072, 7), x - 0.010, x + 0.010, MET, "8a8074", 0.002)
            for x in (-0.105, 0.105):
                caja(pz, (x, -0.180, 0.0), (0.024, 0.250, 0.045), OXI, None, 0.004)
                perno(pz, (x, 0.040, -0.1062), (0, 0, -1), 0.0065)
            with mover(0, 0.0125, -0.0325):                          # calco que sigue la curva del tanque
                cartel_curvo(pz, 0.0708, 6, 82, 0.0940 * T.REG["motorcito"][5], "motorcito")
            rev(pz, (0.030, 0.080, 0.012), "y", [(0.036, -0.004), (0.036, 0.006), (0.030, 0.008), (0.030, 0.012)], MET, "a8a296", 24)
            rev(pz, (0.030, 0.090, 0.012), "y", [(0.0345, 0), (0.036, 0.003), (0.036, 0.016), (0.031, 0.021), (0.012, 0.022), (0.010, 0.019), (0, 0.019)], NEG, None, 24)
            rev(pz, (0.120, -0.082, -0.03), "y", [(0.012, 0.006), (0.012, -0.010), (0.018, -0.012), (0.018, -0.040), (0.010, -0.046), (0, -0.046)], PLA, "c8a860", 14)
        # ---- carburador con filtro redondo
        with mover(-0.105, -0.170, 0.205):
            caja(pz, (0.0, 0, 0), (0.050, 0.050, 0.050), FUN, None, 0.006, 0.05)
            rev(pz, (0, -0.022, 0), "y", [(0.024, 0), (0.024, -0.030), (0.018, -0.040), (0, -0.040)], MET, "b0a48c", 18)
            rev(pz, (0, 0.024, 0), "y", [(0.030, 0), (0.030, 0.010), (0.062, 0.014), (0.064, 0.018)], MET, "8a8379", 26)
            rev(pz, (0, 0.040, 0), "y", [(0.058, 0), (0.058, 0.042)], PLA, "c8a868", 40)
            for k in range(26):
                with mover(0, 0.061, 0, ry=360 * k / 26):
                    caja(pz, (0.0585, 0, 0), (0.005, 0.040, 0.0045), PLA, "a88850", 0)
            rev(pz, (0, 0.082, 0), "y", [(0.064, -0.002), (0.066, 0.002), (0.062, 0.008), (0.030, 0.011), (0, 0.011)], MET, "b0a898", 28)
            perno(pz, (0, 0.092, 0), r=0.0100)
        pl = curva((-0.265, -0.295, 0.205), (-0.265, -0.350, 0.200), (-0.180, -0.330, 0.190), (-0.132, -0.200, 0.195), 14)
        tubo(pz, pl, 0.0058, PLA, "b8a050", 8)
        for q in (1, 12):
            abrazadera(pz, pl[q], pl[q + 1] - pl[q], 0.0060)
        # ---- cables de comando y mazo suelto
        cable(pz, (-0.110, -0.145, 0.175), (-0.06, -0.06, 0.13), (0.22, 0.05, 0.25), (0.300, -0.040, 0.385), 0.0042, "20201e", 18, 6, NEG)
        corrugado(pz, curva((0.300, -0.030, 0.385), (0.45, -0.02, 0.40), (0.58, -0.01, 0.38), (0.640, -0.080, 0.300), 14), 0.0085)
        corrugado(pz, curva((0.640, -0.080, 0.300), (0.66, -0.10, 0.15), (0.655, -0.13, 0.02), (0.640, -0.235, -0.110), 14), 0.0085)
        for k, t in enumerate(("c8a020", "3a6a9a", "b03020")):
            cable_pelado(pz, (0.640, -0.230, -0.105), (0.63, -0.30, -0.17), (0.57 + 0.015 * k, -0.22, -0.20), (0.545 - 0.012 * k, -0.265 - 0.012 * k, -0.225 - 0.015 * k), 0.0024, t)
        for (x, y, z, e) in ((0.45, -0.055, 0.40, (1, 0, 0)), (0.64, -0.135, 0.02, (0, 0.3, 1)), (-0.50, -0.055, 0.40, (1, 0, 0))):
            rev(pz, (x, y, z), e, [(0.0205, -0.012), (0.0225, -0.010), (0.0225, 0.010), (0.0205, 0.012)], NEG, None, 14)
        # ---- manguera del radiador, suelta
        manguera(pz, (0.125, -0.250, -0.125), (0.135, -0.235, -0.185), (0.180, -0.150, -0.170), (0.200, -0.130, -0.240), 0.0150, 14, (1, 0), (0, 1), seg=14)
        # ---- rueda: brazos hasta el bastidor, amortiguador y cubo
        c = (0.930, -0.430, -0.060)
        eje, freno = cubo_rueda(pz, c, 62, 24, 0.75)
        hueco_rueda(c, 62, 24, 0.75)
        k = eje @ Vector((0, -0.040, 0))
        for z in (-0.20, 0.13):
            tubo(pz, [k + Vector((0, -0.02, 0)), (0.645, -0.470, z)], [0.015, 0.017], PIN, None, 12)
            rev(pz, (0.645, -0.470, z), "z", [(0, -0.026), (0.024, -0.026), (0.024, 0.026), (0, 0.026)], NEG, None, 16)
        alto = Vector((0.655, -0.130, 0.030))
        d = alto - k
        tubo(pz, [k, k + d * 0.55], 0.019, NEG, "b0a89c", 14)
        tubo(pz, [k + d * 0.5, alto], 0.008, MET, None, 10)
        a, b = T._marco(d.normalized())
        tubo(pz, [k + d * (0.30 + 0.64 * i / 72) + (a * math.cos(i * 0.5236) + b * math.sin(i * 0.5236)) * 0.033 for i in range(73)], 0.0052, OXI, "9c6a48", 6)
        rev(pz, k + d * 0.30, d, [(0.018, -0.004), (0.040, -0.004), (0.042, 0.003), (0.018, 0.003)], OXI, None, 18)
        rev(pz, k + d * 0.95, d, [(0.008, -0.003), (0.040, -0.003), (0.040, 0.003), (0.008, 0.003)], OXI, None, 18)
        manguera(pz, freno, freno + Vector((-0.06, 0.06, -0.06)), (0.72, -0.30, -0.16), (0.640, -0.330, -0.270), 0.0050, 14, (0, 0), seg=7)
        # ---- olvidos sobre la chapa: llave, tuercas y charco de aceite
        with mover(0.300, -0.4795, -0.265, ry=24):
            caja(pz, (0, 0.003, 0), (0.120, 0.006, 0.013), MET, None, 0.002)
            for s in (-1, 1):
                with arriba(s * 0.072, 0, 0):
                    rs = [(0.017 * math.cos(math.radians(q)), 0.017 * math.sin(math.radians(q))) for q in range(35, 326, 24)]
                    ho = [(0.0085 * math.cos(math.radians(q)), 0.0085 * math.sin(math.radians(q))) for q in range(320, 39, -40)]
                    extruir(pz, [(s * x, y if s > 0 else -y) for (x, y) in rs + ho], 0, 0.007, MET, None, 0.001)
        with mover(0.500, -0.480, -0.300, ry=-8):                    # regulador con aletas y su ficha
            caja(pz, (0, 0.006, 0), (0.150, 0.012, 0.080), FUN, "c8beb0", 0.003)
            for k in range(8):
                caja(pz, (-0.042 + 0.012 * k, 0.026, 0), (0.0045, 0.034, 0.076), FUN, "dcd4c8", 0.0012)
            pernos(pz, [(q * 0.064, 0.012, 0) for q in (-1, 1)], r=0.0075)
            ficha(pz, (0, 0.018, 0.056), 0, t=(0.046, 0.022, 0.036), tinte="d8d0c0")
        corrugado(pz, curva((0.488, -0.462, -0.225), (0.47, -0.455, -0.12), (0.56, -0.47, -0.05), (0.60, -0.465, 0.10), 14), 0.0085)
        corrugado(pz, curva((0.60, -0.465, 0.10), (0.63, -0.46, 0.25), (0.30, -0.47, 0.36), (-0.10, -0.470, 0.345), 26), 0.0085)
        corrugado(pz, curva((-0.10, -0.470, 0.345), (-0.36, -0.47, 0.34), (-0.50, -0.47, 0.20), (-0.585, -0.470, 0.02), 20), 0.0085)
        for (x, z) in ((0.22, -0.20), (0.255, -0.175), (-0.24, -0.31), (0.50, -0.33)):
            rev(pz, (x, -0.481, z), "y", [(0.0045, 0), (0.010, 0), (0.010, 0.008), (0.0045, 0.008), (0.0045, 0)], MET, "a89a84", 6)
        hojas(pz, [(-0.60, 0.60, -0.478, -0.38, -0.20), (0.18, 0.60, -0.478, -0.10, 0.36), (-0.60, -0.25, -0.478, 0.0, 0.36), (-0.52, -0.37, -0.378, -0.27, -0.16)], 26)
    exportar("vano_chico", 0.35, 0.40)


def f_radiador():
    pz = T.pieza("radiador")
    radiador(pz)
    exportar("radiador", 0.10, 0.25, 0.6, alza=0.0)


CLAVES = {"radiador": f_radiador, "vano_nafta": vano_nafta, "vano_electrico": vano_electrico, "vano_chico": vano_chico}

if __name__ == "__main__":
    for clave in sys.argv[sys.argv.index("--") + 2:] or list(CLAVES):
        T.reiniciar(11)
        CLAVES[clave]()
