#!/usr/bin/env python3
"""Tabla con la mediana de cada caso medido por medir_casos.sh.
   python3 tools/rendimiento/tabla.py CARPETA [CARPETA_ANTES]
Con CARPETA_ANTES pone al lado los números de antes para comparar.
La META: peor 1 % por encima de 80 fps y cero tirones (fotogramas de más de 25 ms)."""
import glob, json, os, re, statistics as st, sys


def leer(carpeta):
    casos = {}
    for f in sorted(glob.glob(os.path.join(carpeta, "*.json"))):
        nombre = os.path.basename(f)[:-5]
        m = re.match(r"(.+)_(\d+)$", nombre)
        if not m or nombre.startswith("censo"):
            continue
        try:
            casos.setdefault(m.group(1), []).append(json.load(open(f)))
        except Exception:
            pass
    tabla = {}
    for caso, ds in casos.items():
        med = lambda k: st.median(d[k] for d in ds)
        tabla[caso] = {
            "fps": med("fps"), "p1": med("fps_1_peor"), "peor": med("ms_peor_fotograma"),
            "tir": med("tirones_25ms"), "cong": med("congelados_50ms"), "llam": med("llamadas_dibujo"),
            "gpu": med("ms_gpu"), "n": len(ds),
            "scripts": st.median(d.get("ms_proceso", 0) + d.get("ms_fisica", 0) for d in ds),
        }
    return tabla


ahora = leer(sys.argv[1])
antes = leer(sys.argv[2]) if len(sys.argv) > 2 else {}
print("| Caso | fps medio | peor 1 % | más lento (ms) | tirones >25 ms | congel. >50 ms | órdenes de dibujo | proceso ms* | meta |")
print("|---|---|---|---|---|---|---|---|---|")
for caso in sorted(ahora, key=lambda c: (c.startswith("FRIO"), c)):
    a = ahora[caso]
    b = antes.get(caso)
    def col(k, fmt="{:.0f}"):
        t = fmt.format(a[k])
        return f"{fmt.format(b[k])} → {t}" if b else t
    meta = "✅" if a["p1"] >= 80 and a["tir"] == 0 else ("🟡" if a["p1"] >= 80 or a["tir"] <= 1 else "❌")
    print(f"| {caso.replace('_despejado', '')} | {col('fps')} | {col('p1')} | {col('peor')} | {col('tir')} | {col('cong')} | {col('llam')} | {col('scripts', '{:.1f}')} | {meta} |")
