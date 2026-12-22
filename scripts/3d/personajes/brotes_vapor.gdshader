shader_type spatial;
render_mode skip_vertex_transform, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Vapor verde que sale de la herida: bocanadas que suben, crecen y se deshacen. COLOR = turno y azar de cada una.
#include "suciedad.gdshaderinc"
global uniform float noche;
varying float vida;

void vertex() {
	vida = fract(TIME * 0.22 + COLOR.r);
	float tam = length(MODEL_MATRIX[0].xyz);
	vec3 sale = (MODEL_MATRIX * vec4((COLOR.g - 0.5) * 0.09, 0.0, (COLOR.b - 0.5) * 0.09, 1.0)).xyz;
	sale.y += vida * (0.30 + 0.16 * COLOR.g) * tam;
	sale.x += sin(vida * 5.0 + COLOR.g * 30.0) * 0.035 * vida * tam;
	sale.z += cos(vida * 4.0 + COLOR.b * 30.0) * 0.035 * vida * tam;
	float giro = COLOR.b * 6.28 + vida * (COLOR.g - 0.5) * 2.5;
	vec2 e = (UV - 0.5) * mix(0.07, 0.24, vida) * tam;
	e = vec2(e.x * cos(giro) - e.y * sin(giro), e.x * sin(giro) + e.y * cos(giro));
	VERTEX = (VIEW_MATRIX * vec4(sale, 1.0)).xyz + vec3(e, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 d = UV - 0.5;
	float n = grumos(UV * 3.2 + COLOR.rg * 40.0 + vec2(0.0, vida * 0.8));
	float forma = smoothstep(0.5, 0.05, length(d) + (n - 0.5) * 0.35);
	float a = forma * smoothstep(0.25 + vida * 0.35, 0.95, n + 0.25);
	ALBEDO = mix(vec3(0.20, 0.34, 0.07), vec3(0.10, 0.19, 0.04), noche);
	ALPHA = a * smoothstep(0.0, 0.12, vida) * (1.0 - vida) * 0.55;
}
