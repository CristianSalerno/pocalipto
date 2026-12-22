// Sangre, mugre y piel enferma de los infectados. Lo comparten piel.gdshader, barato_piel.gdshader,
// barato_tela.gdshader y mugre_encima.gdshader, para que el modo detalle y el barato se vean igual.

float azar_s(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float ruido_s(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar_s(i), azar_s(i + vec2(1.0, 0.0)), f.x),
		mix(azar_s(i + vec2(0.0, 1.0)), azar_s(i + vec2(1.0, 1.0)), f.x), f.y);
}

// 0..1, con grumos grandes y borde roto
float grumos(vec2 p) {
	return ruido_s(p) * 0.55 + ruido_s(p * 2.7 + 7.1) * 0.28 + ruido_s(p * 7.3 + 3.7) * 0.17;
}

// Cuánta sangre hay: "cuanto" la extiende (0 = nada, 1 = casi todo cubierto)
float sangre_en(vec2 uv, float escala, float semilla, float cuanto) {
	float n = grumos(uv * escala + semilla * vec2(17.0, 29.0));
	return smoothstep(0.0, 0.07, n - (1.0 - cuanto * 0.8));
}

const vec3 SANGRE = vec3(0.070, 0.0065, 0.005);
const vec3 BARRO = vec3(0.045, 0.032, 0.02);

// La UV de la cabeza es la misma en todos los cuerpos: boca en (0.77, 0.5), ojos en (0.563, 0.457) y (0.563, 0.543)
void ensuciar_piel(inout vec3 c, inout float aspero, vec2 uv, bool cabeza, float mano, float enfermo, float sangre, float mugre, float semilla) {
	float escala = cabeza ? 16.0 : 22.0;
	vec2 d = (uv - vec2(0.77, 0.5)) * vec2(1.0, 2.0);
	if (cabeza && enfermo > 0.0) {
		vec2 o = (uv - vec2(0.565, uv.y < 0.5 ? 0.457 : 0.543)) * vec2(1.0, 2.0);
		float ojera = 1.0 - smoothstep(0.025, 0.085, length(o));
		c *= mix(vec3(1.0), vec3(0.42, 0.30, 0.34), ojera * enfermo * 0.85);
	}
	if (enfermo > 0.0) {   // venas y manchas de piel muerta
		float v = abs(ruido_s(uv * escala * 1.6 + semilla * 5.0) - 0.5) + abs(ruido_s(uv * escala * 3.7 + semilla * 9.0) - 0.5) * 0.4;
		c = mix(c, c * vec3(0.55, 0.60, 0.72), (1.0 - smoothstep(0.02, 0.07, v)) * enfermo * 0.55);
		c = mix(c, c * vec3(0.62, 0.55, 0.5), smoothstep(0.55, 0.7, grumos(uv * escala * 0.5 + semilla * 3.0)) * enfermo * 0.7);
	}
	if (mugre > 0.0) {
		float m = smoothstep(0.42, 0.75, grumos(uv * escala * 0.7 + semilla * vec2(3.0, 11.0))) * 0.75 + mano * 0.25;
		c = mix(c, BARRO * 1.6, m * mugre * 0.8);
	}
	if (sangre > 0.0) {
		float cerca = 0.12;   // salpicaduras sueltas
		if (cabeza) {   // boca y mentón (la barbilla está hacia uv.x = 1)
			float r = length(d * vec2(d.x > 0.0 ? 0.5 : 1.1, 0.75));
			cerca = mix(cerca, 1.0, 1.0 - smoothstep(0.005, 0.13, r));
		}
		cerca = max(cerca, mano * 0.72);
		float s = sangre_en(uv, escala * 1.9, semilla, cerca * sangre);
		c = mix(c, SANGRE * (0.35 + 1.0 * ruido_s(uv * escala * 6.0)), s * 0.93);
		aspero = mix(aspero, 0.36, s);
	}
}

// Ropa: mugre por todos lados y manchones de sangre
void ensuciar_tela(inout vec3 c, inout float aspero, vec2 uv, float sangre, float mugre, float semilla) {
	float m = smoothstep(0.3, 0.72, grumos(uv * 6.0 + semilla * vec2(5.0, 13.0)));
	c = mix(c, c * 0.45 + BARRO * 0.55, m * mugre);
	float s = sangre_en(uv, 7.0, semilla + 0.37, sangre * 0.62);
	c = mix(c, SANGRE * (0.75 + 0.5 * ruido_s(uv * 60.0)), s * 0.9);
	aspero = mix(aspero, 0.5, s);
}
