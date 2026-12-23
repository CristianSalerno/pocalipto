shader_type spatial;
// MATERIAL CON DESGASTE para la bici nueva (y lo que quiera usarlo): pintura rayada que deja ver el
// metal, manchas de óxido, mugre y polvo abajo. No necesita coordenadas de textura: proyecta dos
// texturas de ruido desde los tres lados ("triplanar") en las coordenadas de la propia pieza.

global uniform float noche;
#include "res://shaders/nieve.gdshaderinc"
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
// Lluvia (lo pone scripts/3d/mojado_3d.gd): más oscuro y brillante
uniform float mojado : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2D rayas : filter_linear_mipmap, repeat_enable;

varying vec3 p_obj;
varying vec3 n_obj;

void vertex() {
	p_obj = VERTEX;
	n_obj = NORMAL;
}

float tri(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy).r * w.x + texture(t, p.xz).r * w.y + texture(t, p.xy).r * w.z;
}

void fragment() {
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
	col *= 1.0 - 0.28 * mojado;
	rug = mix(rug, min(rug, 0.12), mojado);
	vec3 pn = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float kn = nieve_tapa(pn, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), nieve_sitio(pn) * 0.8);
	col = mix(col, nieve_color(pn, noche), kn);
	rug = mix(rug, 0.85, kn);
	met *= 1.0 - kn;
	ALBEDO = col;
	METALLIC = met;
	ROUGHNESS = rug;
	EMISSION = color_base * emision;
	SPECULAR = mix(0.5, 0.9, mojado);
}
