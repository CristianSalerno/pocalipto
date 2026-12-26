// Lo que comparten bici_desgaste.gdshader (cada pieza suelta) y bici_desgaste_junta.gdshader (la bici
// aparcada, entera en una malla). Un cambio aquí vale para las dos.
global uniform float noche;
#include "res://shaders/nieve.gdshaderinc"
#ifdef JUNTA
// La bici aparcada entera en una sola malla (scripts/3d/bici_junta.gd): los mismos valores de abajo, pero uno
// por material; cada vértice dice cuál es el suyo (UV.x) y de dónde salió en su pieza (CUSTOM0 y CUSTOM1).
uniform vec3 t_color_base[16];  // (los colores ya vienen en lineal)
uniform vec3 t_color_rayon[16];
uniform vec3 color_oxido : source_color = vec3(0.36, 0.19, 0.09);
uniform vec3 color_polvo : source_color = vec3(0.45, 0.4, 0.32);
uniform vec4 t_uno[16];   // metal, rugosidad, rayones, óxido
uniform vec4 t_dos[16];   // mugre, polvo abajo, altura del polvo, emisión
uniform float t_moja[16];  // 1: este material se moja con la lluvia
uniform float escala = 7.0;
uniform float fase = 0.0;  // cómo quedaron los pedales
uniform vec3 pedalier;
uniform vec3 pedal;       // centro del pedal derecho respecto al pedalier, con la biela a cero
varying flat int cual;
#else
uniform vec3 color_base : source_color = vec3(0.33, 0.35, 0.18);
uniform float metal_base : hint_range(0.0, 1.0) = 0.0;
uniform float rugosidad_base : hint_range(0.0, 1.0) = 0.5;
// Rayones: dejan ver el metal de debajo
uniform float rayones : hint_range(0.0, 1.0) = 0.0;
uniform vec3 color_rayon : source_color = vec3(0.58, 0.57, 0.54);
// Óxido en manchas
uniform float oxido : hint_range(0.0, 1.0) = 0.0;
uniform vec3 color_oxido : source_color = vec3(0.36, 0.19, 0.09);
// Mugre (variación oscura en manchas grandes) y polvo claro en la parte de abajo de la pieza
uniform float mugre : hint_range(0.0, 1.0) = 0.3;
uniform float polvo_abajo : hint_range(0.0, 1.0) = 0.0;
uniform float altura_polvo = 0.45;   // por debajo de esta altura (m, en la pieza) se acumula el polvo
uniform vec3 color_polvo : source_color = vec3(0.45, 0.4, 0.32);
uniform float escala = 7.0;
uniform float emision = 0.0;
#endif
// Lluvia (lo pone scripts/3d/mojado_3d.gd): más oscuro y brillante
uniform float mojado : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2D rayas : filter_linear_mipmap, repeat_enable;

varying vec3 p_obj;
varying vec3 n_obj;

void vertex() {
#ifdef JUNTA
	p_obj = CUSTOM0.xyz;
	n_obj = CUSTOM1.xyz;
	cual = int(UV.x + 0.5);
	// Las bielas giran sobre el pedalier; los pedales las siguen sin inclinarse (UV.y: 1 biela, 2 y 3 pedales)
	float s = sin(fase);
	float c = cos(fase);
	mat3 giro = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, -s), vec3(0.0, s, c));
	if (UV.y > 0.5 && UV.y < 1.5) {
		VERTEX = pedalier + giro * (VERTEX - pedalier);
		NORMAL = giro * NORMAL;
	} else if (UV.y > 1.5) {
		vec3 centro = UV.y < 2.5 ? pedal : vec3(-pedal.x, -pedal.y, -pedal.z);
		VERTEX += giro * centro - centro;
	}
#else
	p_obj = VERTEX;
	n_obj = NORMAL;
#endif
}

float tri(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy).r * w.x + texture(t, p.xz).r * w.y + texture(t, p.xy).r * w.z;
}

void fragment() {
#ifdef JUNTA
	vec3 color_base = t_color_base[cual];
	vec3 color_rayon = t_color_rayon[cual];
	float metal_base = t_uno[cual].x;
	float rugosidad_base = t_uno[cual].y;
	float rayones = t_uno[cual].z;
	float oxido = t_uno[cual].w;
	float mugre = t_dos[cual].x;
	float polvo_abajo = t_dos[cual].y;
	float altura_polvo = t_dos[cual].z;
	float emision = t_dos[cual].w;
	float agua = mojado * t_moja[cual];
#else
	float agua = mojado;
#endif
	vec3 w = pow(abs(normalize(n_obj)), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 p = p_obj * escala;
	float grande = tri(ruido, p * 0.35, w);          // manchas grandes
	float fino = tri(ruido, p * 2.3 + 7.1, w);       // grano fino
	// rayones: líneas finas estiradas (bordes de celdas), cortadas por manchas para que no estén por todos lados
	float r1 = tri(rayas, p * vec3(1.0, 2.6, 1.0) * 0.8, w);
	float r2 = tri(rayas, p * vec3(2.4, 1.0, 1.4) * 0.6 + 3.3, w);
	float linea = max(smoothstep(0.06, 0.0, r1), smoothstep(0.05, 0.0, r2));
	float zona = smoothstep(0.62 - rayones * 0.5, 0.75 - rayones * 0.5, grande + fino * 0.35);
	float rayon = linea * zona * step(0.001, rayones);
	// desconchón: manchas donde salta la pintura (más con más rayones)
	float salto = smoothstep(0.78 - rayones * 0.18, 0.8 - rayones * 0.18, fino * 0.7 + grande * 0.45) * step(0.001, rayones);
	rayon = max(rayon, salto);
	float ox = smoothstep(0.7 - oxido * 0.35, 0.78 - oxido * 0.35, grande * 0.6 + fino * 0.6) * step(0.001, oxido);

	vec3 col = color_base * (1.0 - mugre * 0.35 * (1.0 - grande) - 0.08 * (fino - 0.5));
	float met = metal_base;
	float rug = clamp(rugosidad_base + (fino - 0.5) * 0.2 + mugre * 0.1 * (1.0 - grande), 0.04, 1.0);
	col = mix(col, color_rayon * (0.85 + 0.3 * fino), rayon);
	met = mix(met, 0.85, rayon);
	rug = mix(rug, 0.38, rayon);
	col = mix(col, color_oxido * (0.7 + 0.6 * fino), ox);
	met = mix(met, 0.1, ox);
	rug = mix(rug, 0.95, ox);
	float polvo = polvo_abajo * smoothstep(altura_polvo, 0.0, p_obj.y) * (0.55 + 0.45 * fino);
	col = mix(col, color_polvo, polvo * 0.75);
	rug = mix(rug, 1.0, polvo);
	met = mix(met, 0.0, polvo);
	col *= 1.0 - 0.28 * agua;
	rug = mix(rug, min(rug, 0.12), agua);
	vec3 pn = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float kn = nieve_tapa(pn, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), nieve_sitio(pn) * 0.8);
	col = mix(col, nieve_color(pn, noche), kn);
	rug = mix(rug, 0.85, kn);
	met *= 1.0 - kn;
	ALBEDO = col;
	METALLIC = met;
	ROUGHNESS = rug;
	EMISSION = color_base * emision;
	SPECULAR = mix(0.5, 0.9, agua);
}
