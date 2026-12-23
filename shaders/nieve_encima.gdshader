shader_type spatial;
// NIEVE ENCIMA de los materiales comunes (tejados, veredas, muros, casas del campo): una segunda pasada
// compartida por todos, que solo existe mientras hay nieve (la pone scripts/3d/invierno/nevada.gd).
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
global uniform float noche;
#include "res://shaders/nieve.gdshaderinc"
varying vec3 pos_mundo;
varying vec3 normal_mundo;

void vertex() {
	VERTEX += NORMAL * 0.006;
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = normalize(normal_mundo);
	float k = nieve_tapa(pos_mundo, n, nieve_sitio(pos_mundo));
	if (k < 0.01) discard;
	vec3 h = pos_mundo.y < 0.4 ? nieve_pisada(pos_mundo.xz) : vec3(0.0);
	ALBEDO = nieve_color(pos_mundo, noche) * (1.0 - h.x * 0.45);
	ALPHA = k * (1.0 - h.x * 0.35);
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	vec3 torcida = normalize(n + vec3(h.y, 0.0, h.z) * 0.9);
	NORMAL = normalize((VIEW_MATRIX * vec4(torcida, 0.0)).xyz);
}
