#!/bin/bash
# Compara el rendimiento de dos copias del juego ALTERNANDO las pruebas (antes, después, antes...),
# así si la compu se calienta o está ocupada les afecta a las dos por igual.
#   tools/rendimiento/comparar.sh CARPETA_ANTES ESCALA_ANTES CARPETA_DESPUES ESCALA_DESPUES SALIDA [RONDAS]
# Cada carpeta es un proyecto de Godot entero (por ejemplo una copia de main hecha con git worktree)
# con tools/rendimiento/ dentro. Con QUITAR_DESPUES=msaa,vol se apagan esos efectos solo en "después".
ANTES="$1"; E_ANTES="$2"; DESPUES="$3"; E_DESPUES="$4"; SALIDA="$5"; RONDAS="${6:-3}"
QUIETO="$(cd "$(dirname "$0")" && pwd)/godot_quieto.sh"
mkdir -p "$SALIDA"
for r in $(seq 1 "$RONDAS"); do
	for situacion in ${SITUACIONES:-noche dia}; do
		for lado in antes despues; do
			if [ "$lado" = antes ]; then dir="$ANTES"; esc="$E_ANTES"; q=""; else dir="$DESPUES"; esc="$E_DESPUES"; q="$QUITAR_DESPUES"; fi
			(cd "$dir" && QUIETO_MAX=60 "$QUIETO" --disable-vsync --path . -s res://tools/rendimiento/medir.gd -- "$situacion" "$esc" "$SALIDA/${lado}_${situacion}_$r.json" "$q" 2>&1 | grep -q MEDICION) || echo "falló $lado $situacion $r"
		done
	done
done
python3 - "$SALIDA" <<'PY'
import json, glob, sys, statistics as st
d = sys.argv[1]
print(f"{'situación':10} {'':8} {'fps medio':>10} {'1% peor':>8} {'llamadas':>9} {'objetos':>8}")
for sit in ["noche", "dia"]:
    for lado in ["antes", "despues"]:
        fs = [json.load(open(f)) for f in sorted(glob.glob(f"{d}/{lado}_{sit}_*.json"))]
        if not fs: continue
        m = lambda k: st.median(x[k] for x in fs)
        print(f"{sit:10} {lado:8} {m('fps'):10.1f} {m('fps_1_peor'):8.1f} {m('llamadas_dibujo'):9.0f} {m('objetos'):8.0f}   ({fs[0]['dibujo_3d']}, {len(fs)} rondas)")
PY
