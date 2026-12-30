shader_type canvas_item;
// LAS ONDAS VIVAS del agua cerca del jugador: la ecuación de ondas en una imagen que se lee a sí misma.
// r = altura (m), g = velocidad (m/s). El cuerpo que se mueve empuja el agua que le estorba y deja un
// hueco detrás: es la "esfera" de WebGL Water, de Evan Wallace (MIT, ver CREDITOS.md).
render_mode blend_disabled, unshaded;

uniform sampler2D antes : hint_screen_texture, filter_nearest, repeat_disable;
uniform float dt = 0.016;
uniform float metros = 20.0;
uniform vec2 esquina;  // x, z del mundo
uniform vec2 corrido;  // casillas que se movió la ventana desde el cuadro anterior
uniform bool borrar = false;
uniform int cuantas_gotas = 0;
uniform vec4 gotas[16];  // x, z, radio, fuerza (m)
uniform int cuantos_cuerpos = 0;
uniform vec4 cuerpo_de[8];  // x, z, radio, cuánto hunde: dónde estaba...
uniform vec4 cuerpo_a[8];  // ...y dónde está
uniform float lluvia = 0.0;
uniform float azar = 0.0;

const float N = 256.0;
const float VEL = 1.35;

vec2 lee(ivec2 c) {
	if (c.x < 0 || c.y < 0 || c.x >= int(N) || c.y >= int(N)) { return vec2(0.0); }
	return texelFetch(antes, c, 0).rg;
}

float hundido(vec2 p, vec4 c) {
	vec2 d = (p - c.xy) / max(c.z, 0.01);
	return exp(-dot(d, d) * 1.6) * c.w;
}

float al_azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	ivec2 c = ivec2(FRAGCOORD.xy) + ivec2(corrido);
	vec2 e = lee(c);
	float lap = lee(c + ivec2(1, 0)).r + lee(c - ivec2(1, 0)).r + lee(c + ivec2(0, 1)).r + lee(c - ivec2(0, 1)).r - 4.0 * e.r;
	float dx = metros / N;
	e.g += VEL * VEL / (dx * dx) * lap * dt;
	e.g *= exp(-dt * 0.55);
	e.r += e.g * dt;
	e.r *= exp(-dt * 0.35);

	vec2 p = esquina + FRAGCOORD.xy * dx;
	for (int i = 0; i < cuantas_gotas; i++) {
		vec2 d = (p - gotas[i].xy) / gotas[i].z;
		float r2 = dot(d, d);
		e.r -= gotas[i].w * (1.0 - r2) * exp(-r2);  // un hoyo con su borde levantado: no agrega agua
	}
	for (int i = 0; i < cuantos_cuerpos; i++) {
		e.r += hundido(p, cuerpo_de[i]) - hundido(p, cuerpo_a[i]);
	}
	if (lluvia > 0.0) {
		vec2 celda = floor(p / 0.8);
		vec2 s = celda + azar * 61.7;
		if (al_azar(s) < lluvia * dt * 3.5) {
			vec2 q = (celda + 0.15 + 0.7 * vec2(al_azar(s + 3.1), al_azar(s + 7.7))) * 0.8;
			vec2 d = (p - q) / 0.11;
			float r2 = dot(d, d);
			e.r -= 0.011 * (1.0 - r2) * exp(-r2);
		}
	}
	// En el borde de la ventana la onda se deshace en vez de rebotar
	vec2 b = min(FRAGCOORD.xy, N - FRAGCOORD.xy);
	e *= mix(0.9, 1.0, smoothstep(0.0, 14.0, min(b.x, b.y)));
	e = clamp(e, vec2(-0.4, -4.0), vec2(0.4, 4.0));
	COLOR = borrar ? vec4(0.0, 0.0, 0.0, 1.0) : vec4(e, 0.0, 1.0);
}
