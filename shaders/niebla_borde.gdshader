shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Banco de niebla en el borde del mundo: jirones que pasan despacio y se borran por arriba y a los lados.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 de_dia : source_color = vec3(0.72, 0.74, 0.72);
uniform vec3 de_noche : source_color = vec3(0.045, 0.06, 0.075);
uniform float espesor = 0.8;
global uniform float noche;
varying vec3 mundo_p;
void vertex() { mundo_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = vec2(mundo_p.x + mundo_p.z, mundo_p.y * 2.2);
	float a = texture(ruido, q * 0.006 + vec2(TIME * 0.004, 0.0)).r;
	float b = texture(ruido, q * 0.017 - vec2(TIME * 0.009, TIME * 0.002)).r;
	float alto = 1.0 - smoothstep(0.15, 1.0, (1.0 - UV.y) + (a - 0.5) * 0.7);
	float lados = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x);
	float cerca = smoothstep(3.0, 26.0, -VERTEX.z);
	cerca *= smoothstep(0.05, 0.4, abs(dot(NORMAL, VIEW)));  // de canto se verían rayas
	ALBEDO = mix(de_dia, de_noche, noche) * (0.88 + b * 0.24);
	ALPHA = clamp(alto * lados * cerca * espesor * (0.55 + 0.75 * b), 0.0, 0.96);
}
