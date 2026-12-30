shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// La llama del mechero: una gota que tiembla, con el pie azul y el centro claro. Mira a la cámara sin tumbarse.

void vertex() {
	vec3 alto = normalize(MODEL_MATRIX[1].xyz);
	vec3 lado = normalize(cross(alto, INV_VIEW_MATRIX[2].xyz));
	float e = length(MODEL_MATRIX[1].xyz);
	vec3 p = MODEL_MATRIX[3].xyz + (lado * VERTEX.x + alto * VERTEX.y) * e;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = p;
}

void fragment() {
	float h = 1.0 - UV.y;  // 0 en el pie, 1 en la punta
	float tiembla = (sin(TIME * 19.0 + h * 5.0) + 0.6 * sin(TIME * 31.0 + h * 9.0)) * 0.05 * h * h;
	float x = abs((UV.x - 0.5) * 2.0 + tiembla * 2.0);
	float alto = 0.93 + 0.05 * sin(TIME * 23.0);
	float g = clamp(h / alto, 0.0, 1.0);
	float ancho = 0.62 * pow(g, 0.42) * pow(1.0 - g, 0.72) * 1.75;
	float d = x / max(ancho, 0.001);
	float forma = (1.0 - smoothstep(0.55, 1.0, d)) * step(h, alto);
	float centro = 1.0 - smoothstep(0.0, 0.75, d);
	vec3 color = mix(vec3(0.85, 0.13, 0.0), vec3(1.7, 0.6, 0.03), centro);
	color = mix(vec3(0.03, 0.12, 0.9), color, smoothstep(0.1, 0.36, h));
	ALBEDO = color;
	ALPHA = forma * mix(0.45, 0.95, smoothstep(0.08, 0.4, h));
}
