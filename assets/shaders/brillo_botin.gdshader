shader_type spatial;
// Destello de "acá hay algo" (scripts/3d/botin/brillo.gd): una estrella de cuatro puntas que mira a la cámara y late.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

varying float fase;

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	fase = fract(sin(dot(centro.xz, vec2(12.98, 78.23))) * 437.5) * 6.28;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float late = pow(0.5 + 0.5 * sin(TIME * 2.1 + fase), 3.0);
	float r = length(p);
	float puntas = exp(-abs(p.x) * 26.0) * exp(-abs(p.y) * 4.5) + exp(-abs(p.y) * 26.0) * exp(-abs(p.x) * 4.5);
	float nucleo = exp(-r * r * 60.0);
	float a = (puntas * 0.75 + nucleo) * smoothstep(1.0, 0.55, r) * mix(0.1, 0.75, late);
	ALBEDO = vec3(1.0, 0.86, 0.56) * a;
}
