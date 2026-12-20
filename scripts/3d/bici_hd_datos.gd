extends RefCounted
## MEDIDAS DE LA BICI NUEVA (las escribe _referencias/blender/bici/bici.py: no tocar a mano).
## Coordenadas de la bici: X derecha, Y arriba, mira a -Z, origen en el suelo debajo del pedalier.

const EJE_TRAS := Vector3(0.0000, 0.3600, 0.5500)
const EJE_DEL := Vector3(0.0000, 0.3600, -0.5800)
const PEDALIER := Vector3(0.0000, 0.3300, 0.0000)
## Punto de giro del manillar (arriba del tubo de dirección) y su inclinación (radianes, hacia atrás)
const ORIGEN_MANILLAR := Vector3(0.0000, 0.9836, -0.3051)
const ANGULO_DIRECCION := 0.34907
## Centro del puño derecho en coordenadas del manillar (el izquierdo: x negativa)
const PUNO := Vector3(0.3000, 0.0770, -0.0700)
## Faro en coordenadas del manillar
const FARO := Vector3(0.0000, -0.0050, -0.1500)
## Pedal derecho en coordenadas de su biela (el izquierdo: x negativa)
const PEDAL := Vector3(0.1600, -0.1700, 0.0000)
const SILLIN := Vector3(0.0000, 0.9750, 0.2150)
## Triángulos del modelo más pesado de los dos
const TRIANGULOS := 22644
