shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Resplandor verde del reactor roto: un haz que sube y humo que respira.
float azar(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	float y = p.y - 0.22;
	float humo = ruido(vec2(p.x * 9.0 + sin(TIME * 0.1), p.y * 6.0 - TIME * 0.22)) * 0.6 + ruido(vec2(p.x * 20.0, p.y * 14.0 - TIME * 0.4)) * 0.4;
	float ancho = 0.05 + max(y, 0.0) * 0.22;
	float haz = exp(-pow(p.x / ancho, 2.0)) * smoothstep(-0.02, 0.05, y) * smoothstep(0.75, 0.0, y) * (0.35 + humo);
	float bola = exp(-dot(vec2(p.x, y) * vec2(3.4, 4.6), vec2(p.x, y) * vec2(3.4, 4.6)) * 1.8) * 0.4;
	float pulso = 0.85 + 0.15 * sin(TIME * 0.7) * sin(TIME * 1.9);
	float borde = smoothstep(0.5, 0.3, abs(p.x)) * smoothstep(1.0, 0.8, p.y) * smoothstep(0.0, 0.15, p.y);
	ALBEDO = (vec3(0.30, 0.95, 0.38) * haz * 0.75 + vec3(0.22, 0.6, 0.25) * bola) * pulso * borde;
}
