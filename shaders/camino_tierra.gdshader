shader_type spatial;
// CAMINO DE TIERRA (estilo nuevo): una capa que se pinta ENCIMA del pasto y lo deja ver
// por los bordes. No dibuja losas: lee una textura con la DISTANCIA al centro del camino
// (la hace scripts/3d/caminos_tierra.gd) y decide en cada punto cuánta tierra hay.
// Como es una distancia, las curvas y los cruces salen continuos solos (sin solapes).
//
// Qué hace, de dentro hacia fuera:
//   - centro: pasto que crece entre las dos rodadas (solo si con_rodadas = 1)
//   - rodadas: dos franjas más oscuras y apretadas, por donde pasan las ruedas
//   - tierra con manchas de pasto que se meten
//   - borde irregular (ruido a dos tamaños) y que serpentea un poco
//   - grumos de tierra derramada y un halo de pasto pisado que se funde con el suelo
render_mode blend_mix, depth_draw_never, cull_back;

global uniform float noche;
#include "res://shaders/nieve.gdshaderinc"
uniform sampler2D distancia : filter_linear, repeat_disable;  // R = distancia al centro / dist_max
uniform vec2 origen;         // esquina del rectángulo del camino (x, z del mundo)
uniform vec2 tamano;         // tamaño del rectángulo en metros
uniform float dist_max = 6.0;
uniform sampler2D tex_tierra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_relieve : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float escala_tex = 0.33;
uniform vec3 tinte : source_color = vec3(1.0);
uniform float medio_ancho = 1.5;   // metros del centro al borde (de media)
uniform float con_rodadas = 1.0;   // 1 = dos rodadas con pasto en el medio
uniform float sitio_rodada = 0.62; // distancia del centro a cada rodada
uniform float serpenteo = 0.6;     // cuánto se tuerce el trazado (metros)
uniform float desorden = 0.55;     // cuánto se mete/sale el borde (metros)
uniform float opacidad = 1.0;
// Con el suelo del mundo vivo (shaders/suelo.gdshader): la misma textura de tierra que usa el suelo
uniform bool con_capas = false;
uniform sampler2DArray capas_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray capas_relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float capa = 2.0;          // la capa "tierra"
uniform float escala_capa = 0.4;

varying vec2 q;  // posición en el mundo relativa al origen (números pequeños: ruido sin cortes)

float azar(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), u.x),
		mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Ruido "de nubes" (4 capas): de 0 a ~1, media ~0.47
float nubes(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += a * ruido(p);
		p = p * 2.03 + vec2(17.1, 9.7);
		a *= 0.5;
	}
	return s / 0.9375;
}

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	q = p.xz - origen;
}

void fragment() {
	// El trazado serpentea: se lee la distancia en un punto algo desplazado
	vec2 alabeo = vec2(nubes(q * 0.045), nubes(q * 0.045 + vec2(31.7, 11.3))) - 0.5;
	float d = texture(distancia, (q + alabeo * serpenteo * 2.0) / tamano).r * dist_max;
	if (d > medio_ancho * 1.3 + desorden + 2.0) {
		discard;  // lejos del camino: ni se calcula
	}
	// El ancho cambia a lo largo del camino
	float w = medio_ancho * (0.8 + 0.42 * nubes(q * 0.035 + 5.0));
	// Borde irregular: ondas grandes y pequeñas
	float b = (nubes(q * 0.85 + 3.0) - 0.5) * desorden + (nubes(q * 3.6) - 0.5) * desorden * 0.4;
	float de = d + b;
	float tierra = 1.0 - smoothstep(w - 0.32, w + 0.12, de);

	// Manchas de pasto que se meten en la tierra (más hacia los bordes)
	float manchas = smoothstep(0.6, 0.72, nubes(q * 1.5 + 40.0)) * smoothstep(0.25 * w, 0.95 * w, d);
	tierra *= 1.0 - manchas * 0.85;

	// Rodadas y pasto del medio
	float rodada = 0.0;
	float centro = 0.0;
	if (con_rodadas > 0.5) {
		float sitio = sitio_rodada * w / medio_ancho + (nubes(q * 0.4 + 60.0) - 0.5) * 0.12;
		rodada = (1.0 - smoothstep(0.08, 0.26, abs(d - sitio))) * (0.7 + 0.3 * nubes(q * 2.0 + 50.0));
		float ancho_centro = 0.2 + 0.18 * nubes(q * 0.7 + 20.0);
		centro = (1.0 - smoothstep(ancho_centro - 0.08, ancho_centro + 0.08, d)) * smoothstep(0.35, 0.6, nubes(q * 1.1 + 80.0));
	}
	float a_tierra = tierra * (1.0 - centro * 0.75);

	// Grumos de tierra derramada por el pasto, cerca del borde
	float derrame = smoothstep(0.64, 0.76, nubes(q * 2.3 + 70.0)) * (1.0 - smoothstep(w, w + 0.9, de));
	a_tierra = max(a_tierra, derrame * 0.8);

	// Halo de pasto pisado (más oscuro y pardo) que funde la tierra con el suelo
	// (a manchas: no es una banda pareja alrededor)
	float pisado = (1.0 - smoothstep(w - 0.1, w + 0.45 + 0.7 * nubes(q * 1.2 + 11.0), de));
	pisado *= 0.32 * smoothstep(0.3, 0.65, nubes(q * 0.7 + 23.0));

	float alfa = max(a_tierra, pisado);
	if (alfa < 0.004) {
		discard;
	}

	vec2 uv = q * escala_tex;
	vec3 col;
	vec3 rel;
	float aspereza = 0.93;
	if (con_capas) {
		vec3 donde = vec3((q + origen) * escala_capa, capa);
		col = texture(capas_color, donde).rgb * tinte;
		vec3 r = texture(capas_relieve, donde).rgb;
		rel = vec3(r.rg, 1.0);
		aspereza = r.b;
	} else {
		col = texture(tex_tierra, uv).rgb * tinte;
		rel = texture(tex_relieve, uv).rgb;
	}
	col *= 0.82 + 0.36 * nubes(q * 0.45 + 90.0);  // tierra más clara y más oscura a manchas
	col *= mix(1.0, 0.5, rodada * tierra);        // rodadas: tierra apretada y húmeda
	vec3 col_pisado = col * vec3(0.7, 0.68, 0.55);  // tierra sucia de pasto
	ALBEDO = mix(col_pisado, col, clamp(a_tierra / alfa, 0.0, 1.0));
	ALPHA = alfa * opacidad;
	vec3 aqui = vec3(q.x + origen.x, 0.0, q.y + origen.y);
	float nevado = nieve_tapa(aqui, vec3(0.0, 1.0, 0.0), nieve_sitio(aqui));
	if (nevado > 0.0) {
		vec3 h = nieve_pisada(aqui.xz);
		ALBEDO = mix(ALBEDO, nieve_color(aqui, noche) * (1.0 - h.x * 0.42 - rodada * tierra * 0.15), nevado * (1.0 - h.x * 0.3));
		rel.rg = mix(rel.rg, vec2(0.5), nevado * 0.7) + h.yz * vec2(0.8, -0.8) * nevado;
	}
	ROUGHNESS = mix(aspereza, 0.72, rodada * tierra);
	NORMAL_MAP = rel;
	NORMAL_MAP_DEPTH = mix(0.9, 0.4, rodada);  // las rodadas están más lisas
}
