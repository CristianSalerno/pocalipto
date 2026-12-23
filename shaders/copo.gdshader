shader_type spatial;
// UN COPO: puntito blando que mira a la cámara. De noche casi no se ve, salvo donde le da una luz.
render_mode blend_mix, cull_disabled, shadows_disabled, depth_draw_never, ambient_light_disabled, specular_disabled;
uniform float base = 0.4;  // lo que se ven sin luces (lo pone nevada.gd según la hora)
varying float cerca;
void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	float tam = length(MODEL_MATRIX[0].xyz);
	vec3 p = centro + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * tam;
	float d = distance(CAMERA_POSITION_WORLD, centro);
	cerca = smoothstep(0.5, 2.0, d) * COLOR.a;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.86, 0.9, 0.96);
	EMISSION = vec3(0.86, 0.9, 0.96) * base;
	ALPHA = (1.0 - smoothstep(0.25, 1.0, r)) * cerca * clamp(base * 1.6 + 0.35, 0.0, 0.95);
}
void light() {
	float k = LIGHT_IS_DIRECTIONAL ? 0.05 : 2.2;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * k * (0.5 + 1.5 * pow(max(dot(LIGHT, -VIEW), 0.0), 3.0)) / PI;
}
