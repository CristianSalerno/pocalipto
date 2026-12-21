shader_type spatial;
// BRUMA BAJA del menú: manchas grandes y suaves de niebla que pasan despacio a ras de suelo.
// Un solo material para todas las manchas (cada una cambia su "opacidad" sin crear materiales).
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 color : source_color = vec3(0.42, 0.36, 0.4);
instance uniform float opacidad = 0.1;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float suave = 1.0 - smoothstep(0.0, 1.0, length(p * vec2(1.0, 1.4)));
	ALBEDO = color;
	ALPHA = suave * suave * opacidad;
}
