shader_type spatial;
// Rayas pintadas sobre un manto: gastadas, con trozos que ya no están.
render_mode blend_mix, depth_draw_never, cull_back;
global uniform float noche;
#include "res://shaders/nieve.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(0.8, 0.7, 0.33);
varying vec3 pos_mundo;
void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += distance(pos_mundo, CAMERA_POSITION_WORLD) * 0.0007;
}
void fragment() {
	vec2 p = pos_mundo.xz;
	float n = texture(ruido, p * 0.39).r * 0.6 + texture(ruido, p * 1.7).r * 0.4;
	vec2 b = min(UV, 1.0 - UV) * 2.0;
	float k = smoothstep(0.4, 0.56, n) * smoothstep(0.0, 0.5, min(b.x * 6.0, b.y * 2.0) + (n - 0.5));
	k *= 1.0 - nieve_tapa(pos_mundo, vec3(0.0, 1.0, 0.0), nieve_sitio(pos_mundo));
	ALBEDO = color * 0.75;
	ALPHA = k * 0.8;
	ROUGHNESS = 0.8;
}
