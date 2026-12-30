shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// El hilo que sube de la brasa: una cinta (la arma humo_cigarro.gd) de bordes blandos.
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float borde = pow(1.0 - x, 1.3) * 0.75 + 0.25 * smoothstep(1.0, 0.7, x) * smoothstep(0.35, 0.75, x);
	ALBEDO = COLOR.rgb;
	ALPHA = clamp(COLOR.a * borde, 0.0, 1.0) * smoothstep(0.03, 0.16, -VERTEX.z);
}
