// NIEVE (MS-06): lo que comparten todos los sombreadores del mundo para taparse de nieve.
// Nadie crea mallas de nieve: cada superficie se blanquea sola según hacia dónde mira y cuánto nevó.
// Los valores globales los registra scripts/mundo_vivo.gd y los mueve scripts/3d/invierno/nevada.gd.
global uniform float nieve;             // 0..1: lo que se juntó con la nevada (en todo el mundo)
global uniform sampler2D nieve_mapa;    // zonas nevadas estables: 1 = siempre nevado (10 × 10 km)
global uniform vec4 nieve_mapa_caja;    // esquina x, z, 1 / tamaño, 0
global uniform sampler2D nieve_techos;  // casillas del barrio con tejado (debajo no nieva)
global uniform vec2 nieve_techos_tam;
global uniform sampler2D nieve_cobijos; // casas y gasolineras del campo cerca del jugador: hasta qué altura hay techo (cada 128 m se repite)
global uniform sampler2D nieve_huellas; // pisadas y rodadas alrededor del jugador (se repite cada 51,2 m)
global uniform vec4 nieve_huellas_en;   // centro x, z, radio, 0 = apagado

global uniform vec4 nieve_deshielo;     // el pozo del reactor derrite la suya: centro x, z, radio, borde

float nieve_azar(vec2 p) {
	return fract(sin(dot(p, vec2(41.31, 289.17))) * 43758.5453);
}

float nieve_ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(nieve_azar(i), nieve_azar(i + vec2(1.0, 0.0)), f.x),
		mix(nieve_azar(i + vec2(0.0, 1.0)), nieve_azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Cuánta nieve hay en este sitio (0..1), sin mirar la forma de la superficie
float nieve_sitio(vec3 p) {
	if (p.y < -3.0) return 0.0;  // bajo tierra (metro, túneles, búnker) no nieva
	float k = max(nieve, textureLod(nieve_mapa, clamp((p.xz - nieve_mapa_caja.xy) * nieve_mapa_caja.z, vec2(0.0), vec2(1.0)), 0.0).r);
	if (k > 0.0 && p.y < 2.35 && p.x > 0.0 && p.z > 0.0 && p.x < nieve_techos_tam.x && p.z < nieve_techos_tam.y) {
		// (bajo techo nada, y afuera se va afinando contra la pared: sin línea de casillas)
		vec2 q = p.xz - 0.5;
		ivec2 i = ivec2(floor(q));
		vec2 f = fract(q);
		ivec2 tope = ivec2(nieve_techos_tam) - 1;
		float t = mix(mix(texelFetch(nieve_techos, clamp(i, ivec2(0), tope), 0).r, texelFetch(nieve_techos, clamp(i + ivec2(1, 0), ivec2(0), tope), 0).r, f.x),
			mix(texelFetch(nieve_techos, clamp(i + ivec2(0, 1), ivec2(0), tope), 0).r, texelFetch(nieve_techos, clamp(i + ivec2(1, 1), ivec2(0), tope), 0).r, f.x), f.y);
		k *= 1.0 - smoothstep(0.02, 0.5, t + (nieve_ruido(p.xz * 2.7) - 0.5) * 0.35 * step(0.02, t));
	}
	// (la textura de cobijos se repite cada 128 m: solo vale cerca del jugador, o saldrían huecos fantasma)
	vec2 lejos = abs(p.xz - nieve_huellas_en.xy);
	if (k > 0.0 && (nieve_huellas_en.w < 0.5 || max(lejos.x, lejos.y) < 62.0)) {
		vec2 q = p.xz - 0.5;
		vec2 i = floor(q);
		vec2 f = q - i;
		float t = mix(mix(step(texelFetch(nieve_cobijos, ivec2(mod(i, 128.0)), 0).r, p.y), step(texelFetch(nieve_cobijos, ivec2(mod(i + vec2(1.0, 0.0), 128.0)), 0).r, p.y), f.x),
			mix(step(texelFetch(nieve_cobijos, ivec2(mod(i + vec2(0.0, 1.0), 128.0)), 0).r, p.y), step(texelFetch(nieve_cobijos, ivec2(mod(i + vec2(1.0), 128.0)), 0).r, p.y), f.x), f.y);
		k *= smoothstep(0.5, 0.98, t + (nieve_ruido(p.xz * 2.7) - 0.5) * 0.35 * step(t, 0.98));
	}
	if (k > 0.0 && nieve_deshielo.z > 0.1) {
		float d = distance(p.xz, nieve_deshielo.xy) + (nieve_ruido(p.xz * 0.45) - 0.5) * 6.0;
		k *= smoothstep(nieve_deshielo.z - nieve_deshielo.w, nieve_deshielo.z + nieve_deshielo.w, d);
	}
	return k;
}

// Lo que tapa la nieve en este punto (0..1): llega a manchas, primero lo que mira al cielo
float nieve_tapa(vec3 p, vec3 n, float cuanta) {
	if (cuanta <= 0.002) return 0.0;
	// Manchas grandes, medianas y chicas, cada una girada distinto: si no, desde arriba se ve una cuadrícula
	vec2 g = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p.xz;
	vec2 h = mat2(vec2(0.39, 0.92), vec2(-0.92, 0.39)) * p.xz;
	float r = nieve_ruido(g * 0.19) * 0.32 + nieve_ruido(h * 0.83 + p.y * 0.7) * 0.32 + nieve_ruido(g * 4.3 + 7.0) * 0.23 + nieve_ruido(p.xz * 19.0 + p.y * 9.0) * 0.13;
	float llega = 1.0 - cuanta * 1.3;
	float manchas = smoothstep(llega, llega + 0.3, r);
	float arriba = smoothstep(mix(0.85, 0.42, cuanta), mix(0.97, 0.72, cuanta), n.y + (r - 0.5) * 0.25);
	return manchas * arriba;
}

// Color de la nieve: casi blanca con sombras azuladas; de noche baja, para que la oscuridad siga igual
vec3 nieve_color(vec3 p, float oscuro) {
	float r = nieve_ruido(p.xz * 0.35 + 3.0) * 0.6 + nieve_ruido(p.xz * 2.1) * 0.4;
	return mix(vec3(0.54, 0.60, 0.69), vec3(0.72, 0.75, 0.80), r) * mix(1.0, 0.42, oscuro);
}

// Pisadas y rodadas: x = lo hundido (0..1), yz = para dónde se inclina el borde
vec3 nieve_pisada(vec2 p) {
	vec2 d = abs(p - nieve_huellas_en.xy);
	float cerca = 1.0 - smoothstep(nieve_huellas_en.z * 0.8, nieve_huellas_en.z, max(d.x, d.y));
	if (nieve_huellas_en.w < 0.5 || cerca <= 0.0) return vec3(0.0);
	vec2 uv = p / 51.2;
	float e = 0.05 / 51.2;
	float c = textureLod(nieve_huellas, fract(uv), 0.0).r;
	float dx = textureLod(nieve_huellas, fract(uv + vec2(e, 0.0)), 0.0).r - textureLod(nieve_huellas, fract(uv - vec2(e, 0.0)), 0.0).r;
	float dz = textureLod(nieve_huellas, fract(uv + vec2(0.0, e)), 0.0).r - textureLod(nieve_huellas, fract(uv - vec2(0.0, e)), 0.0).r;
	return vec3(c, dx, dz) * cerca;
}
