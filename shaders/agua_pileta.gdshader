shader_type spatial;
// AGUA QUIETA de piletas, bañeras y baldes (scripts/3d/hogar/fuente_agua.gd). Una sola malla (un disco de lados
// redondeados) que sube y baja; "agita" la revuelve cuando cae el chorro o se va por el desagüe.
render_mode cull_disabled, depth_draw_never;

uniform vec4 color : source_color = vec4(0.5, 0.68, 0.7, 0.45);
uniform float brillo = 0.0;  // la radiactiva se ve sola
uniform float mugre = 0.0;
instance uniform float agita = 0.0;
instance uniform float remolino = 0.0;
instance uniform vec2 chorro = vec2(0.0);  // dónde cae, en metros desde el centro

varying vec2 p;

float ruido(vec2 q) {
	return sin(q.x * 1.7 + sin(q.y * 2.3)) * 0.5 + sin(q.y * 3.1 - q.x * 1.1) * 0.5;
}

void vertex() {
	p = VERTEX.xz * vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
}

float alto(vec2 q) {
	float d = length(q - chorro);
	float h = sin(d * 95.0 - TIME * 17.0) * exp(-d * 7.0) * agita;
	h += ruido(q * 34.0 + vec2(TIME * 1.1, -TIME * 0.8)) * (0.05 + agita * 0.35);
	h += sin(length(q) * 46.0 + atan(q.y, q.x) * 3.0 - TIME * 13.0) * remolino * 0.8;
	return h;
}

void fragment() {
	float e = 0.006;
	float h = alto(p);
	vec2 g = vec2(alto(p + vec2(e, 0.0)) - h, alto(p + vec2(0.0, e)) - h);
	vec3 n = normalize(vec3(-g.x * 0.55, 1.0, -g.y * 0.55));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float f = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 4.0);
	float sucio = smoothstep(0.35, 0.9, ruido(p * 21.0) * 0.5 + 0.5) * mugre;
	float espuma = smoothstep(0.55, 0.95, sin(length(p - chorro) * 95.0 - TIME * 17.0)) * exp(-length(p - chorro) * 13.0) * agita;
	ALBEDO = mix(color.rgb, color.rgb * 0.45, sucio) + espuma * 0.5;
	EMISSION = color.rgb * brillo * (0.7 + 0.3 * sin(TIME * 1.3 + p.x * 9.0));
	ALPHA = clamp(color.a + f * 0.35 + espuma * 0.5 + sucio * 0.2, 0.0, 0.96);
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
}
