extends RefCounted
## Vueltas por minuto a las que se grabó cada bucle de assets/audio/motores/ (ralentí, bajo, medio, alto).
## Lo escribe tools/sonido_motores/generar.py: no tocar a mano.

const VUELTAS := {
	"cuatro": [850.0, 1593.5, 2987.2, 5600.0],
	"dos_tiempos": [900.0, 1615.0, 2897.9, 5200.0],
	"seis": [700.0, 1365.8, 2665.0, 5200.0],
	"v8": [650.0, 1316.4, 2666.3, 5400.0],
	"moto": [1300.0, 2430.9, 4545.6, 8500.0],
	"chico": [1500.0, 2044.8, 2787.5, 3800.0],
	"boxer": [800.0, 1453.7, 2641.5, 4800.0],
	"tractor": [520.0, 828.1, 1318.7, 2100.0],
	"diesel": [750.0, 1299.4, 2251.1, 3900.0],
	"camion": [550.0, 923.1, 1549.2, 2600.0],
}
