shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
// El piso donde apoya el motor en el menú del capó: cemento oscuro que se pierde en el fondo.
uniform vec3 fondo : source_color = vec3(0.03, 0.033, 0.038);
varying vec2 lugar;

float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { lugar = VERTEX.xz; }

void fragment() {
	float m = ruido(lugar * 2.2) * 0.5 + ruido(lugar * 9.0) * 0.3 + ruido(lugar * 60.0) * 0.2;
	ALBEDO = mix(vec3(0.035, 0.036, 0.039), vec3(0.075, 0.074, 0.072), m);
	ROUGHNESS = mix(0.55, 0.95, m);
	ALPHA = 1.0 - smoothstep(0.6, 1.9, length(lugar));
}
