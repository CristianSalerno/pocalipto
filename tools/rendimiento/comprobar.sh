#!/bin/bash
# COMPROBAR EL RENDIMIENTO (R-09): pasa los casos más exigentes y FALLA (código 1) si alguno
# no llega a la meta: peor 1 % de los fotogramas por encima de META_FPS y ningún tirón
# (fotograma de más de 25 ms). Usar antes de dar por buena una tarea que añada cosas al mundo.
#   tools/rendimiento/comprobar.sh            (unos 8 minutos)
# Variables: CASOS (ver medir_casos.sh), PASADAS (1), META_FPS (80), TIRONES_MAX (0), FRIO=1
# Antes de lanzarlo, cierra cualquier otro Godot: ensucia los números.
cd "$(dirname "$0")/../.." || exit 1
CARPETA="$(mktemp -d -t pocalipto-comprobar)"
export CASOS="${CASOS:-barrio:noche este:noche oeste:noche horda:noche coche:noche fp:noche pueblo:noche}"
SEGUNDOS="${SEGUNDOS:-30}" tools/rendimiento/medir_casos.sh "$CARPETA" "${PASADAS:-1}" > /dev/null
python3 - "$CARPETA" "${META_FPS:-80}" "${TIRONES_MAX:-0}" <<'PY'
import glob, json, os, re, statistics as st, sys
carpeta, meta, tirones_max = sys.argv[1], float(sys.argv[2]), int(sys.argv[3])
casos = {}
for f in glob.glob(os.path.join(carpeta, "*.json")):
    m = re.match(r"(.+)_(\d+)$", os.path.basename(f)[:-5])
    if m:
        casos.setdefault(m.group(1), []).append(json.load(open(f)))
mal = 0
for caso, ds in sorted(casos.items()):
    p1 = st.median(d["fps_1_peor"] for d in ds)
    tir = st.median(d["tirones_25ms"] for d in ds)
    ok = p1 >= meta and tir <= tirones_max
    mal += not ok
    print(f"{'OK   ' if ok else 'FALLA'} {caso:32} peor 1 %: {p1:6.1f} fps   tirones: {tir:.0f}")
if not casos:
    print("FALLA: no se pudo medir nada (¿el juego arranca?)")
    mal = 1
print("RESULTADO:", "todo dentro de la meta" if not mal else f"{mal} caso(s) por debajo de la meta")
sys.exit(1 if mal else 0)
PY
