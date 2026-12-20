#!/bin/bash
# Ronda de optimización de MUNDO_VIVO.md: mide los fps del juego de antes (POCALIPTO_MUNDO_VIEJO=1,
# todas las mejoras apagadas) y del de ahora, alternando (viejo, nuevo, viejo...) para que si la compu
# se calienta les afecte a los dos igual. Sitios: "campo" (en el campo abierto) y "dia" (en el barrio).
#   tools/mundo_vivo/medir_lote.sh NOMBRE [RONDAS]
# Deja los .json en _capturas_rendimiento/mundo_vivo/NOMBRE/ y escribe una tabla con la mediana.
cd "$(dirname "$0")/../.." || exit 1
NOMBRE="${1:-prueba}"; RONDAS="${2:-2}"
SALIDA="_capturas_rendimiento/mundo_vivo/$NOMBRE"
mkdir -p "$SALIDA"
for r in $(seq 1 "$RONDAS"); do
	for sit in ${SITUACIONES:-campo dia}; do
		for lado in viejo nuevo; do
			if [ "$lado" = viejo ]; then export POCALIPTO_MUNDO_VIEJO=1; else unset POCALIPTO_MUNDO_VIEJO; fi
			QUIETO_MAX=70 tools/rendimiento/godot_quieto.sh --disable-vsync --path . -s res://tools/rendimiento/medir.gd -- "$sit" 0.75 "$SALIDA/${lado}_${sit}_$r.json" 2>&1 | grep -q MEDICION || echo "falló $lado $sit $r"
		done
	done
done
unset POCALIPTO_MUNDO_VIEJO
python3 - "$SALIDA" <<'PY'
import json, glob, sys, statistics as st
d = sys.argv[1]
print(f"{'sitio':6} {'':6} {'fps':>6} {'1% peor':>8} {'ms gpu':>7} {'llamadas':>9} {'triángulos':>11}")
for sit in ["campo", "dia", "noche"]:
    filas = {}
    for lado in ["viejo", "nuevo"]:
        fs = [json.load(open(f)) for f in sorted(glob.glob(f"{d}/{lado}_{sit}_*.json"))]
        if not fs: continue
        m = lambda k: st.median(x[k] for x in fs)
        filas[lado] = m('fps')
        print(f"{sit:6} {lado:6} {m('fps'):6.1f} {m('fps_1_peor'):8.1f} {m('ms_gpu'):7.2f} {m('llamadas_dibujo'):9.0f} {m('primitivas'):11.0f}")
    if len(filas) == 2:
        print(f"{'':6} cambio {100 * (filas['nuevo'] / filas['viejo'] - 1):+.1f} %")
PY
