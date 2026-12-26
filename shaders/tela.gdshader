shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/borde.gdshaderinc"
// TELAS AL VIENTO (lote 7, interruptor "telas"): trapos, banderas rotas, ropa tendida y lonas.
// La malla va de x = 0..1 y de y = 0..-1. INSTANCE_CUSTOM.x dice por dónde está atada:
// 0 = colgada del borde de arriba (ropa, lona), 1 = atada del borde izquierdo (bandera en un poste).
// Se mueve con el viento global (el mismo que mueve el pasto y los árboles).

global uniform vec2 viento_direccion;
global uniform float viento_fuerza;
global uniform float viento_tiempo;

varying vec3 color_tela;
varying float es_bandera;

void vertex() {
	float bandera = INSTANCE_CUSTOM.x;
	float suelta = mix(-VERTEX.y, VERTEX.x, bandera);  // 0 donde está atada, 1 en la punta
	float semilla = float(INSTANCE_ID) * 1.73;
	float fuerza = 0.25 + viento_fuerza * 1.3;
	float fase = viento_tiempo * 7.0 - suelta * 4.5 + semilla;
	// Ondas que recorren la tela desde donde está atada
	VERTEX.z += (sin(fase) * 0.16 + sin(fase * 2.3 + VERTEX.y * 5.0) * 0.05) * suelta * fuerza;
	// El viento la empuja hacia donde sopla (pasado a las coordenadas de la tela)
	vec3 v = vec3(viento_direccion.x, 0.0, viento_direccion.y);
	vec3 local = normalize(transpose(mat3(MODEL_MATRIX)) * v);
	VERTEX += local * suelta * suelta * fuerza * mix(0.35, 0.15, bandera);
	// La bandera se cae un poco cuando no hay viento
	VERTEX.y -= bandera * suelta * suelta * (0.45 - fuerza * 0.2);
	color_tela = COLOR.rgb;
	es_bandera = bandera;
}

void fragment() {
	// Borde roto y deshilachado en la punta suelta
	float punta = mix(UV.y, UV.x, es_bandera);  // 1 en el borde suelto
	float lado = mix(UV.x, UV.y, es_bandera);
	float flecos = 0.86 + sin(lado * 37.0) * 0.05 + sin(lado * 91.0 + punta * 13.0) * 0.04;
	if (punta > flecos) {
		discard;
	}
	// Manchas de suciedad
	float sucio = 0.82 + 0.18 * sin(UV.x * 9.0 + UV.y * 7.0) * sin(UV.y * 11.0 - UV.x * 3.0);
	ALBEDO = color_tela * sucio * mix(1.0, 0.8, punta);
	ROUGHNESS = 0.95;
	BACKLIGHT = color_tela * 0.5 * mas_contraluz(VIEW, INV_VIEW_MATRIX);
}
