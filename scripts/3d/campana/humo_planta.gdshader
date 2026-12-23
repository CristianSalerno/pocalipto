shader_type spatial;
// La columna de humo de la planta, vista de lejos (un solo cartel que mira a la cámara).
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform vec3 color_humo : source_color = vec3(0.3);
uniform float brasa = 0.0;    // resplandor rojo de abajo (de noche)
uniform float fuerza = 1.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float nube(vec2 p) {
	return ruido(p) * 0.55 + ruido(p * 2.1 + 7.0) * 0.28 + ruido(p * 4.3 + 3.0) * 0.17;
}

void fragment() {
	float alto = 1.0 - UV.y;                       // 0 abajo, 1 arriba
	float eje = 0.3 + 0.42 * pow(alto, 1.7);       // el viento la tumba
	float ancho = mix(0.035, 0.27, pow(alto, 0.8));
	float t = TIME * 0.05;
	float n = nube(vec2(UV.x * 7.0 - alto * 1.5, UV.y * 9.0 + t * 6.0));
	float d = abs(UV.x - eje + (n - 0.5) * 0.13) / ancho;
	float a = smoothstep(1.05, 0.35, d + (n - 0.5) * 0.7);
	a *= smoothstep(1.0, 0.5, alto) * smoothstep(0.0, 0.03, alto);
	float luz = mix(0.72, 1.25, smoothstep(0.3, 0.7, n + (eje - UV.x) * 1.2));
	float ascua = brasa * exp(-alto * 9.0);
	ALBEDO = color_humo * luz + vec3(1.0, 0.22, 0.06) * ascua;
	ALPHA = clamp(a * mix(0.92, 0.5, alto) * fuerza, 0.0, 1.0);
}
