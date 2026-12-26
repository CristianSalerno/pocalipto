shader_type spatial;
render_mode cull_back;
#include "res://shaders/borde.gdshaderinc"
// PELAJE DE LOS ANIMALES (23/12/2026). Los colores van pintados en la malla (_referencias/blender/animales):
//   COLOR.r = lomo oscuro, .g = zonas claras, .b = rincones (sombra), .a = largo del pelo
//   UV y UV2.x = dónde estaba ese punto con el animal quieto (así manchas y pelos no resbalan al moverse)
//   UV2.y = 0 pelo, 0.5 piel rosa (trufa, orejas, ubre), 1 boca por dentro
// El pelo son varias capas de la misma malla, cada una un poco más afuera (next_pass, ver aspecto.gd):
// en cada capa solo se dibujan los puntos donde todavía hay pelo. capa = 0 es la piel de debajo.

uniform vec3 dorso = vec3(0.10, 0.055, 0.03);
uniform vec3 base = vec3(0.34, 0.19, 0.09);
uniform vec3 claro = vec3(0.62, 0.52, 0.38);
uniform vec3 mancha = vec3(0.6, 0.55, 0.45);
uniform float manchas = 0.0;  // 0 = sin manchas, 1 = casi todo mancha
uniform float manchas_escala = 5.0;
uniform float semilla = 0.0;
uniform float capa = 0.0;  // 0 piel .. 1 punta del pelo
uniform float largo = 0.03;  // metros
uniform float pelos = 170.0;  // pelos por metro
uniform float lana = 0.0;
uniform float infeccion = 0.0;
uniform float sucio = 0.25;
uniform vec4 cara = vec4(0.0, 0.0, 0.0, 0.0);  // punta del hocico en reposo y tamaño: ahí el pelo es corto y se ven los ojos

instance uniform float mojado = 0.0;
instance uniform float herida = 0.0;  // sangre (0 a 1)
instance uniform float golpe = 0.0;  // destello rojo al recibir un golpe

varying vec3 reposo;
varying float clase;
varying float corto;

float azar(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float nube(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(azar(i), azar(i + vec3(1, 0, 0)), f.x), mix(azar(i + vec3(0, 1, 0)), azar(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(azar(i + vec3(0, 0, 1)), azar(i + vec3(1, 0, 1)), f.x), mix(azar(i + vec3(0, 1, 1)), azar(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	reposo = vec3(UV.x, UV.y, UV2.x);
	clase = UV2.y;
	corto = cara.w > 0.0 ? mix(0.22, 1.0, smoothstep(0.55, 1.15, distance(reposo, cara.xyz) / cara.w)) : 1.0;
	if (capa > 0.0) {
		// Peinado hacia atrás y hacia abajo, más cuanto más cerca de la punta; mojado se pega al cuerpo
		vec3 peine = vec3(0.0, -0.45, 1.0);
		peine -= NORMAL * dot(peine, NORMAL);
		float l = largo * COLOR.a * corto;
		float sale = mix(1.0, 0.35, mojado) * mix(1.0, 0.6, infeccion);
		VERTEX += NORMAL * l * capa * sale + peine * l * capa * capa * mix(0.95, 0.0, lana);
	}
}

void fragment() {
	vec3 p = reposo;
	float grande = nube(p * 9.0 + semilla);
	float fino = nube(p * 60.0);
	float pelado = 0.0;  // zonas de carne viva del infectado
	if (infeccion > 0.0) {
		float n = nube(p * 11.0 + semilla * 3.1) * 0.7 + nube(p * 31.0) * 0.3;
		pelado = smoothstep(0.60, 0.68, n) * infeccion;
	}
	float es_pelo = 1.0 - smoothstep(0.1, 0.35, clase);
	if (capa > 0.0) {
		// ¿Queda pelo a esta altura? Cada celda es un pelo, con su largo; se afina hacia la punta
		vec3 q = p * pelos;
		q.xy *= mix(vec2(1.0), vec2(0.8), lana);
		if (lana < 0.5) {
			q.z *= 0.45;  // mechones alargados hacia atrás
			q += (nube(p * 22.0) - 0.5) * 5.0;
		}
		vec3 c = floor(q);
		float alto = azar(c + semilla) * 0.75 + 0.25;
		if (lana > 0.5) {
			alto = nube(p * 95.0) * 0.65 + nube(p * 38.0) * 0.55;
		}
		float gordo = length(fract(q).xy - 0.5) * 1.1;
		if (alto < capa + gordo * capa * (1.0 - lana) || COLOR.a < 0.06 || es_pelo < 0.5 || pelado > 0.3) {
			discard;
		}
	}
	vec3 c = mix(base, dorso, clamp(COLOR.r + (grande - 0.5) * 0.35 * COLOR.r, 0.0, 1.0));
	float m = 0.0;
	if (manchas > 0.0) {
		float n = nube(p * manchas_escala + semilla) * 0.75 + nube(p * manchas_escala * 2.7 + semilla) * 0.25;
		m = smoothstep(1.0 - manchas - 0.015, 1.0 - manchas + 0.015, n + (fino - 0.5) * 0.05);
		c = mix(c, mancha, m);
	}
	c = mix(c, claro, clamp(COLOR.g, 0.0, 1.0));
	// Pelos sueltos más claros y más oscuros, tierra en las patas y la panza
	c *= 0.78 + 0.30 * grande + 0.28 * (azar(floor(p * pelos * 0.6)) - 0.35);
	c = mix(c, vec3(0.13, 0.10, 0.065), sucio * smoothstep(0.35, 0.8, nube(p * 7.0 + 9.0) * 0.6 + 0.4 * (1.0 - smoothstep(0.0, 0.35, p.y))));
	c = mix(c, vec3(0.42, 0.17, 0.15), smoothstep(0.2, 0.45, clase));  // piel rosa
	c = mix(c, vec3(0.040, 0.011, 0.010), smoothstep(0.7, 0.95, clase));  // boca
	float rug = mix(0.92, 0.55, smoothstep(0.2, 0.45, clase));
	if (infeccion > 0.0) {
		c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(0.80, 0.86, 0.62), 0.6 * infeccion);
		vec3 carne = mix(vec3(0.16, 0.012, 0.010), vec3(0.34, 0.06, 0.035), nube(p * 80.0));
		c = mix(c, carne, pelado);
		c = mix(c, vec3(0.05, 0.008, 0.006), smoothstep(0.52, 0.60, nube(p * 11.0 + semilla * 3.1) * 0.7 + nube(p * 31.0) * 0.3) * (1.0 - pelado) * infeccion * 0.75);
		rug = mix(rug, 0.32, pelado);
	}
	if (herida > 0.0) {
		float s = smoothstep(1.0 - herida * 0.55, 1.05 - herida * 0.55, nube(p * 8.0 + 4.0) * 0.8 + fino * 0.3);
		c = mix(c, vec3(0.13, 0.006, 0.005), s * 0.9);
		rug = mix(rug, 0.4, s);
	}
	c *= mix(1.0, 0.5, mojado);
	rug = mix(rug, 0.45, mojado * 0.8);
	// Entre los pelos se hace sombra: abajo oscuro, en las puntas claro
	float hondo = largo * COLOR.a * corto > 0.002 ? mix(0.50, 1.18, capa) : 1.0;
	c *= mix(1.0, hondo, es_pelo * (1.0 - pelado));
	ALBEDO = mix(c, vec3(0.9, 0.05, 0.03), golpe * 0.6) * mix(0.55, 1.0, COLOR.b);
	AO = COLOR.b;
	ROUGHNESS = rug;
	SPECULAR = mix(0.18, 0.5, 1.0 - rug);
	BACKLIGHT = c * 0.12 * es_pelo;
	EMISSION += borde_emision(NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, AO * mix(1.0, mix(0.4, 1.0, capa), es_pelo));
	BACKLIGHT += borde_lampara(NORMAL, VIEW, ALBEDO, AO);
}
