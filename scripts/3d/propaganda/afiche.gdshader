shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// AFICHES: una sola hoja con todos los dibujos; cada cartel dice qué casilla usa y cuánto ha sufrido.
uniform sampler2D hoja : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool tela = false;  // pancartas: ondean, no se rasgan por el medio
instance uniform vec4 celda = vec4(0.0, 0.0, 1.0, 1.0);   // origen y tamaño en la hoja
instance uniform vec4 estado = vec4(0.4, 0.3, 1.0, 0.0);  // rasgado, mojado, semilla, luz propia (focos)

float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}
float capas(vec2 p) { return ruido(p) * 0.55 + ruido(p * 2.3 + 7.1) * 0.3 + ruido(p * 5.1 + 3.3) * 0.15; }

void vertex() {
	float s = estado.z;
	if (tela) {
		float suelto = sin(UV.x * 3.14159) * (0.35 + UV.y);
		VERTEX.z += sin(TIME * 1.7 + UV.x * 9.0 + s) * 0.09 * suelto;
		VERTEX.y -= sin(UV.x * 3.14159) * 0.16;
	} else {
		// Una esquina despegada que se levanta un poco
		vec2 e = vec2(azar(vec2(s, 1.0)) < 0.5 ? UV.x : 1.0 - UV.x, azar(vec2(s, 2.0)) < 0.7 ? UV.y : 1.0 - UV.y);
		float k = max(0.0, e.x + e.y - 1.75 + estado.x * 0.35);
		VERTEX += NORMAL * k * k * (0.22 + 0.03 * sin(TIME * 2.3 + s));
	}
}

void fragment() {
	float s = estado.z * 13.7;
	vec2 cuerpo = UV;
	vec3 c = texture(hoja, celda.xy + clamp(cuerpo, 0.004, 0.996) * celda.zw).rgb;
	float papel = 1.0;
	if (!tela) {
		// Rasgado: muerde los bordes y arranca tiras; en el filo asoma el papel blanco
		float borde = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
		float n = capas(UV * vec2(5.0, 7.0) + s);
		float tira = capas(vec2(UV.x * 9.0 + s, UV.y * 1.6 + s * 0.3));
		float queda = min(borde * 3.2 + n - 0.12 - estado.x * 0.55, 1.12 - estado.x * 0.5 - tira * smoothstep(0.1, 0.9, UV.y * 0.7 + 0.2));
		papel = queda;
		c = mix(vec3(0.72, 0.68, 0.58), c, smoothstep(0.02, 0.06, queda));
		ALPHA = queda < 0.0 ? 0.0 : 1.0;
		ALPHA_SCISSOR_THRESHOLD = 0.5;
	}
	// Mojado: chorretones oscuros que bajan y brillan; arrugas del engrudo
	float chorro = capas(vec2(UV.x * 14.0 + s, UV.y * 1.3)) * smoothstep(1.1, 0.2, UV.y);
	float moja = smoothstep(0.62 - estado.y * 0.5, 0.95 - estado.y * 0.35, chorro + capas(UV * 3.0 + s) * 0.35);
	c *= mix(vec3(1.0), vec3(0.6, 0.57, 0.5), moja);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))) * vec3(1.05, 1.0, 0.86), 0.18);  // el sol lo comió
	float arruga = capas(UV * vec2(9.0, 26.0) + s);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, (arruga - 0.5) * 0.35, 0.0, 0.0)).xyz);
	ALBEDO = c * 0.86;
	ROUGHNESS = mix(0.92, 0.42, moja);
	SPECULAR = 0.3;
	if (estado.w > 0.0) {
		float focos = pow(abs(cos(UV.x * 12.566)), 2.0) * 0.6 + 0.4;
		EMISSION = c * vec3(1.0, 0.85, 0.62) * focos * smoothstep(-0.25, 1.0, UV.y) * estado.w;
	}
	if (tela) BACKLIGHT = vec3(0.12, 0.05, 0.04);
}
