shader_type spatial;
// Charco de nafta: película oscura, muy lisa, con el arcoíris del aceite. UV: x = ángulo, y = 0 centro → 1 borde.
render_mode blend_mix, depth_draw_opaque, cull_back;

varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += distance(mundo, CAMERA_POSITION_WORLD) * 0.0006;  // el asfalto hace lo mismo de lejos
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)),
		dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	vec2 p = mundo.xz;
	float r = ruido(p * 3.1 + ruido(p * 6.0) * 1.7);
	float grosor = (1.0 - UV.y) * 2.2 + r * 1.9;
	vec3 irisado = 0.5 + 0.5 * cos(6.2832 * (grosor + vec3(0.0, 0.33, 0.67)));
	float de_lado = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	float banda = smoothstep(0.25, 0.75, r);
	ALBEDO = mix(vec3(0.022, 0.02, 0.018), irisado * vec3(0.22, 0.17, 0.24), banda * (0.22 + 0.4 * de_lado));
	METALLIC = 0.35;
	ROUGHNESS = 0.08 + 0.12 * r;
	SPECULAR = 0.7;
	ALPHA = 0.9 * (1.0 - smoothstep(0.82, 1.0, UV.y));
}
