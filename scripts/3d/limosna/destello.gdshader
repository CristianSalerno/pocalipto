shader_type spatial;
// Destello de moneda: una estrellita de cuatro puntas que guiña cada tanto, mirando siempre a la cámara.
render_mode unshaded, blend_add, shadows_disabled, cull_disabled, fog_disabled;

varying float guino;

void vertex() {
	vec3 donde = MODEL_MATRIX[3].xyz;
	float f = fract(TIME * 0.42 + dot(donde.xz, vec2(0.37, 0.73)));
	guino = smoothstep(0.0, 0.06, f) * (1.0 - smoothstep(0.06, 0.24, f));
	mat4 cara = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * cara;
	VERTEX *= 0.35 + 0.65 * guino;
}

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float rayo = max(0.0, 1.0 - p.x) * 0.02 / (p.y + 0.02) + max(0.0, 1.0 - p.y) * 0.02 / (p.x + 0.02);
	float borde = max(0.0, 1.0 - length(p));
	ALBEDO = vec3(1.0, 0.86, 0.55) * rayo * borde * guino * 1.6;
}
