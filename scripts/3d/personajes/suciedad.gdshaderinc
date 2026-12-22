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

const vec3 CARNE = vec3(0.23, 0.022, 0.016);
const vec3 HUESO = vec3(0.52, 0.42, 0.27);

// Una herida abierta: borde muerto y negro, carne viva adentro y, en lo más hondo, hueso. h = qué tan adentro (0 = fuera)
void herida(inout vec3 c, inout float aspero, float h, vec2 uv, float fibras) {
	float f = ruido_s(uv * fibras) * 0.6 + ruido_s(uv * fibras * vec2(3.1, 2.3) + 4.0) * 0.4;
	c = mix(c, c * vec3(0.95, 0.38, 0.30), smoothstep(-0.07, -0.01, h));   // alrededor, inflamado
	c = mix(c, vec3(0.018, 0.008, 0.007), smoothstep(-0.012, 0.004, h));
	c = mix(c, CARNE * (0.35 + 1.5 * f), smoothstep(0.012, 0.030, h));
	c = mix(c, vec3(0.03, 0.004, 0.004), smoothstep(0.075, 0.095, h));
	c = mix(c, HUESO * (0.45 + 0.75 * f), smoothstep(0.105, 0.125, h));
	aspero = mix(aspero, 0.22, smoothstep(0.0, 0.03, h) * (1.0 - smoothstep(0.1, 0.12, h)));
}

// Piel que se cae a pedazos: manchas negras y verdosas, venas negras, heridas, mejilla abierta y dedos muertos
void pudrir_piel(inout vec3 c, inout float aspero, vec2 uv, bool cabeza, float mano, float podrido, float semilla) {
	float escala = cabeza ? 7.0 : 11.0;
	float g = grumos(uv * escala + semilla * vec2(7.0, 3.0));
	float fino = ruido_s(uv * escala * 9.0 + semilla);
	float borde = 0.72 - podrido * 0.22;
	float luz = dot(c, vec3(0.3, 0.55, 0.15));
	c = mix(c, vec3(0.62, 0.66, 0.24) * luz * 1.1, smoothstep(borde - 0.16, borde - 0.03, g) * 0.6);   // verdoso
	c = mix(c, vec3(0.20, 0.10, 0.15) * (0.25 + luz), smoothstep(borde - 0.05, borde + 0.02, g) * 0.8);   // morado
	c = mix(c, vec3(0.022, 0.019, 0.016) * (0.6 + 1.2 * fino), smoothstep(borde + 0.03, borde + 0.10, g + fino * 0.05) * 0.95);   // muerta
	// venas negras que se ramifican
	vec2 q = uv * escala * 1.3 + vec2(ruido_s(uv * escala * 3.0), ruido_s(uv * escala * 3.0 + 9.0)) * 0.55 + semilla * 4.0;
	float v = min(abs(ruido_s(q) - 0.5), abs(ruido_s(q * 2.1 + 3.0) - 0.5) * 0.7);
	c = mix(c, vec3(0.045, 0.030, 0.055), (1.0 - smoothstep(0.008, 0.035, v)) * podrido * 0.75);
	// heridas abiertas al azar
	float h = grumos(uv * escala * 1.25 + semilla * vec2(13.0, 5.0) + 21.0) - (0.86 - podrido * 0.16);
	if (cabeza) {
		vec2 b = (uv - vec2(0.77, 0.5)) * vec2(1.0, 2.0);
		vec2 oj = (uv - vec2(0.565, uv.y < 0.5 ? 0.457 : 0.543)) * vec2(1.0, 2.0);
		h -= (1.0 - smoothstep(0.04, 0.08, length(oj))) * 0.3;   // el ojo queda entero
		c *= mix(vec3(1.0), vec3(0.16, 0.09, 0.10), (1.0 - smoothstep(0.03, 0.10, length(oj))) * podrido * 0.85);
		c = mix(c, vec3(0.02, 0.006, 0.007), (1.0 - smoothstep(0.012, 0.055, length(b * vec2(1.6, 0.8)))) * podrido * 0.85);   // boca negra
		if (fract(semilla * 3.7) < 0.5) {   // a la mitad se le ve la dentadura por la mejilla
			float lado = fract(semilla * 5.3) < 0.5 ? -1.0 : 1.0;
			vec2 m = (uv - vec2(0.765, 0.5 + lado * 0.075)) * vec2(1.0, 1.0);
			float hueco = 0.13 - length(m * vec2(3.4, 2.4)) + (ruido_s(uv * 38.0 + semilla) - 0.5) * 0.09;
			if (hueco > -0.07) {
				herida(c, aspero, min(hueco, 0.06), uv, 90.0);
				float fila = abs(m.x) - 0.011;
				float diente = smoothstep(0.012, 0.009, abs(fila)) * smoothstep(0.08, 0.28, abs(fract(uv.y * 95.0) - 0.5));
				c = mix(c, HUESO * (0.55 + 0.4 * fino), diente * smoothstep(0.03, 0.05, hueco));
				h = min(h, -0.08);
			}
		}
	}
	h -= mano * 0.1;
	herida(c, aspero, h, uv, 140.0);
	c = mix(c, vec3(0.025, 0.018, 0.020), mano * podrido * 0.6);
}

// Cierra los ojos un instante cada tanto (1 = abiertos). Lo usan el ojo y su resplandor, para apagarse a la vez.
float parpadeo(float semilla, float tiempo) {
	float cada = 3.0 + fract(semilla * 7.7) * 4.0;
	float t = mod(tiempo + semilla * 13.0, cada);
	return smoothstep(0.05, 0.09, abs(t - 0.1));
}

// Ojo de infectado. tipo: ver OJO_* en zombificar.gd. En luz sale cuánto brilla ese punto.
// (nada de "blanco" ni "venas" aquí adentro: ojos.gdshader tiene uniform con esos nombres y no compila)
vec3 ojo_infectado(vec2 p, vec3 iris, float tipo, float semilla, bool muerto, out float luz) {
	float r = length(p);
	float a = atan(p.y, p.x);
	float rojeces = smoothstep(0.55, 1.0, sin(a * 9.0 + r * 14.0 + semilla) * sin(a * 17.0 - r * 9.0) + 0.6);
	vec3 globo = mix(vec3(0.50, 0.40, 0.24), vec3(0.32, 0.02, 0.015), clamp(rojeces * 0.7 + smoothstep(0.55, 1.0, r) * 0.6, 0.0, 1.0));
	luz = 0.0;
	if (muerto) {   // reventado: gris, hundido, con un tajo
		vec3 c = mix(vec3(0.34, 0.33, 0.27), vec3(0.10, 0.02, 0.02), smoothstep(0.25, 0.75, r + 0.3 * ruido_s(p * 5.0 + semilla)));
		return mix(c, vec3(0.03, 0.004, 0.004), 1.0 - smoothstep(0.03, 0.09, abs(p.x + p.y * 0.5)));
	}
	if (tipo < 1.5) {
		luz = (1.0 - smoothstep(0.36, 0.44, r)) * smoothstep(0.06, 0.09, r);
	} else if (tipo < 2.5) {
		globo = mix(vec3(0.28, 0.012, 0.010), vec3(0.09, 0.004, 0.004), rojeces);
		luz = smoothstep(0.22, 0.27, r) * (1.0 - smoothstep(0.40, 0.47, r));
	} else if (tipo < 3.5) {
		globo = vec3(0.010, 0.008, 0.009);
		luz = 1.0 - smoothstep(0.10, 0.34, r);
	} else {
		globo = mix(vec3(0.55, 0.54, 0.46), globo, smoothstep(0.45, 0.9, r));
		luz = (1.0 - smoothstep(0.15, 0.75, r)) * 0.8;
	}
	float adentro = tipo > 3.5 ? 0.0 : 1.0 - smoothstep(0.40, 0.47, r);
	return mix(mix(globo, vec3(0.008), adentro), iris * 0.8, luz);
}

// La UV de la cabeza es la misma en todos los cuerpos: boca en (0.77, 0.5), ojos en (0.563, 0.457) y (0.563, 0.543)
void ensuciar_piel(inout vec3 c, inout float aspero, vec2 uv, bool cabeza, float mano, float enfermo, float sangre, float mugre, float semilla, float podrido) {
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
	if (podrido > 0.0) {
		pudrir_piel(c, aspero, uv, cabeza, mano, podrido, semilla);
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

// Ropa rota: x = cuánto se ve lo de abajo, y = borde deshilachado
vec2 desgarro(vec2 uv, float semilla, float podrido) {
	vec2 q = uv + (ruido_s(uv * 40.0) - 0.5) * 0.012;
	float n = ruido_s(q * vec2(15.0, 6.0) + semilla * vec2(9.0, 4.0)) * 0.6 + ruido_s(q * vec2(8.0, 21.0) + semilla * 6.0) * 0.4 - (0.90 - podrido * 0.17);
	return vec2(smoothstep(0.0, 0.012, n), smoothstep(-0.035, 0.0, n));
}

vec3 bajo_la_tela(vec2 uv, float semilla) {   // carne y piel podrida que asoman por el agujero
	float f = grumos(uv * 26.0 + semilla * 3.0);
	return mix(mix(vec3(0.16, 0.14, 0.08), CARNE * 0.8, smoothstep(0.40, 0.52, f)), vec3(0.02, 0.008, 0.008), smoothstep(0.60, 0.72, f)) * (0.5 + ruido_s(uv * 160.0));
}

// Ropa: mugre por todos lados y manchones de sangre
void ensuciar_tela(inout vec3 c, inout float aspero, vec2 uv, float sangre, float mugre, float semilla, float podrido) {
	float m = smoothstep(0.3, 0.72, grumos(uv * 6.0 + semilla * vec2(5.0, 13.0)));
	c = mix(c, c * 0.62 + BARRO * 0.32, m * mugre);
	float s = sangre_en(uv, 7.0, semilla + 0.37, sangre * 0.45);
	c = mix(c, SANGRE * (0.75 + 0.5 * ruido_s(uv * 60.0)), s * 0.9);
	aspero = mix(aspero, 0.5, s);
	if (podrido > 0.0) {
		vec2 d = desgarro(uv, semilla, podrido);
		c = mix(c, mix(c * 0.25, SANGRE, 0.45), d.y * 0.85);
		c = mix(c, bajo_la_tela(uv, semilla), d.x);
		aspero = mix(aspero, 0.45, d.x);
	}
}
