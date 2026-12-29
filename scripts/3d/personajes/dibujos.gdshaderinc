// Dibujos que se pintan con cuentas, sin texturas: telas (rayas, cuadros...), marcas de la cara y dónde cae un tatuaje.
// Los números siguen el orden de las listas de datos/personajes/catalogo.gd.

float azar_d(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float ruido_d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar_d(i), azar_d(i + vec2(1.0, 0.0)), f.x), mix(azar_d(i + vec2(0.0, 1.0)), azar_d(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Franja periódica con el borde suavizado (fino = cuánto cambia x de un píxel al otro): de lejos se funde y no titila.
float franja(float x, float ancho, float fino) {
	float d = abs(fract(x) - 0.5) * 2.0;
	float b = clamp(fino * 2.0, 0.02, 1.0);
	return mix(1.0 - smoothstep(ancho - b, ancho + b, d), ancho, smoothstep(0.4, 1.2, fino));
}

// 1 lisa, 2 rayas, 3 rayas finas, 4 cuadros, 5 camuflado, 6 dos tonos, 7 batik, 8 lunares, 9 batik arcoíris. 1 de UV = 1 metro, más o menos.
vec3 dibujo_tela(vec3 a, vec3 b, vec2 uv, vec2 fino, int cual) {
	if (cual == 2) {
		return mix(a, b, franja(uv.y * 14.0, 0.45, fino.y * 14.0));
	} else if (cual == 3) {
		return mix(a, b, franja(uv.x * 34.0, 0.14, fino.x * 34.0));
	} else if (cual == 4) {
		float x = franja(uv.x * 13.0, 0.5, fino.x * 13.0);
		float y = franja(uv.y * 13.0, 0.5, fino.y * 13.0);
		vec3 c = mix(a, b, (x + y) * 0.5);
		float hilo = max(franja(uv.x * 13.0 + 0.5, 0.07, fino.x * 13.0), franja(uv.y * 13.0 + 0.5, 0.07, fino.y * 13.0));
		return mix(c, vec3(0.85, 0.80, 0.68), hilo * 0.55);
	} else if (cual == 5) {
		float n = ruido_d(uv * 13.0) * 0.65 + ruido_d(uv * 31.0 + 7.0) * 0.35;
		float m = ruido_d(uv * 16.0 + 41.0) * 0.65 + ruido_d(uv * 37.0 + 3.0) * 0.35;
		vec3 c = mix(a, a * 0.45, smoothstep(0.52, 0.55, n));
		c = mix(c, mix(a, b, 0.6), smoothstep(0.55, 0.58, m));
		return mix(c, a * 0.12, smoothstep(0.66, 0.69, 0.5 * (n + 1.0 - m) + 0.06));
	} else if (cual == 6) {
		return mix(a, b, smoothstep(0.268, 0.272, uv.y));
	} else if (cual == 7) {
		vec2 p = vec2(fract(uv.x * 2.0) * 0.5 - 0.247, uv.y - 0.26);
		float r = length(p);
		float giro = atan(p.y, p.x) / 6.2832 * 4.0 + r * 9.0 + ruido_d(uv * 22.0) * 0.55;
		float t = smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(giro * 6.2832));
		vec3 c = mix(a, b, t);
		return mix(c, vec3(0.86, 0.84, 0.78), smoothstep(0.55, 0.8, ruido_d(uv * 17.0 + 9.0)) * 0.55);
	} else if (cual == 8) {
		vec2 p = uv * 22.0;
		p.x += 0.5 * mod(floor(p.y), 2.0);
		float f = max(fino.x, fino.y) * 22.0;
		float d = length(fract(p) - 0.5);
		float lejos = smoothstep(0.4, 1.0, f);
		return mix(a, b, mix(1.0 - smoothstep(0.27 - f, 0.27 + f + 0.01, d), 0.23, lejos));
	} else if (cual == 9) {   // espiral de todos los colores, una en el pecho y otra en la espalda
		vec2 p = vec2(fract(uv.x * 2.0) * 0.5 - 0.247, uv.y - 0.26);
		float r = length(p);
		float giro = atan(p.y, p.x) / 6.2832 * 2.0 + r * 5.0 + ruido_d(uv * 24.0) * 0.22;
		vec3 c = clamp(abs(fract(giro + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
		c = mix(vec3(0.95, 0.90, 0.80), c * vec3(0.90, 0.72, 0.82) + vec3(0.03, 0.05, 0.05), 0.95);
		return mix(c, vec3(0.93, 0.89, 0.82), smoothstep(0.62, 0.85, ruido_d(uv * 19.0 + 9.0)) * 0.25);
	}
	return a;
}

// Puntos sueltos, uno cada tanto, en una rejilla de "paso" metros. Devuelve 1 en el centro del punto.
float puntos_d(vec2 q, float paso, float radio, float cuantos, float semilla) {
	vec2 i = floor(q / paso);
	vec2 al = vec2(azar_d(i + semilla), azar_d(i + semilla + 17.3));
	float r = radio * (0.6 + 0.8 * azar_d(i + semilla + 5.1));
	float d = length(q - (i + 0.25 + 0.5 * al) * paso);
	return step(azar_d(i + semilla + 31.7), cuantos) * (1.0 - smoothstep(r * 0.6, r, d));
}

// Marcas de la cara: 1 pecas, 2 lunares, 3 cicatriz, 4 nariz roja, 5 ojeras, 6 granos. uv = la de la cabeza.
vec3 marcar_cara(vec3 c, vec2 uv, int cual, float semilla) {
	if (cual == 0 || abs(uv.y - 0.5) > 0.2) {
		return c;
	}
	vec2 q = vec2((uv.y - 0.5) * 0.65, (uv.x - 0.65) * 0.37);   // metros desde la punta de la nariz; y hacia abajo
	float s = floor(semilla * 97.0) + 3.0;
	if (cual == 1) {
		float zona = exp(-dot((q - vec2(0.0, -0.008)) / vec2(0.055, 0.022), (q - vec2(0.0, -0.008)) / vec2(0.055, 0.022)));
		float p = max(puntos_d(q, 0.0056, 0.0013, 0.75, s), puntos_d(q + 0.003, 0.0075, 0.0017, 0.5, s + 9.0));
		return mix(c, c * vec3(0.58, 0.40, 0.30), p * smoothstep(0.12, 0.5, zona) * 0.65);
	} else if (cual == 2) {
		float p = max(puntos_d(q, 0.034, 0.0036, 0.45, s), puntos_d(q + 0.01, 0.055, 0.0058, 0.4, s + 4.0));
		return mix(c, c * vec3(0.24, 0.16, 0.13), p);
	} else if (cual == 3) {
		float lado = fract(semilla * 7.3) < 0.5 ? -1.0 : 1.0;
		vec2 p = vec2(q.x * lado - 0.034, q.y + 0.012);
		p = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * p;
		p.x += 0.0022 * sin(p.y * 170.0);
		float largo = 1.0 - smoothstep(0.036, 0.042, abs(p.y));
		float raya = 1.0 - smoothstep(0.0012, 0.0032, abs(p.x));
		float puntadas = (1.0 - smoothstep(0.0004, 0.0012, abs(mod(p.y, 0.011) - 0.0055))) * (1.0 - smoothstep(0.0055, 0.0068, abs(p.x)));
		c = mix(c, c * vec3(1.12, 0.62, 0.56), (1.0 - smoothstep(0.002, 0.009, abs(p.x))) * largo * 0.6);
		c = mix(c, c * vec3(1.35, 1.05, 1.0) + vec3(0.03, 0.01, 0.01), raya * largo);
		return mix(c, c * vec3(0.40, 0.22, 0.20), puntadas * largo * 0.8);
	} else if (cual == 4) {
		float n = exp(-dot(q / vec2(0.020, 0.019), q / vec2(0.020, 0.019)));
		vec2 k = vec2(abs(q.x) - 0.05, q.y - 0.004);
		float cachete = exp(-dot(k / vec2(0.020, 0.018), k / vec2(0.020, 0.018)));
		float venas = 0.75 + 0.5 * ruido_d(q * 520.0);
		return mix(c, c * vec3(1.12, 0.42, 0.38), clamp((n + cachete * 0.55) * venas, 0.0, 1.0) * 0.85);
	} else if (cual == 5) {
		vec2 k = vec2(abs(q.x) - 0.027, q.y + 0.018);
		k.y -= 0.35 * k.x * k.x / 0.02;
		float bolsa = exp(-dot(k / vec2(0.017, 0.0085), k / vec2(0.017, 0.0085)));
		return mix(c, c * vec3(0.52, 0.36, 0.48), clamp(bolsa * 1.1, 0.0, 1.0) * 0.85);
	} else if (cual == 7) {   // maquillaje: párpados celestes, cachetes y labios rosados
		vec2 k = (vec2(abs(q.x) - 0.031, q.y + 0.041)) / vec2(0.019, 0.0085);
		c = mix(c, vec3(0.22, 0.52, 0.74), exp(-dot(k, k)) * 0.8);
		k = (vec2(abs(q.x) - 0.052, q.y - 0.006)) / vec2(0.020, 0.014);
		c = mix(c, c * vec3(1.12, 0.52, 0.55), exp(-dot(k, k)) * 0.6);
		k = (q - vec2(0.0, 0.0396)) / vec2(0.031, 0.0125);
		return mix(c, c * vec3(1.05, 0.38, 0.52), (1.0 - smoothstep(0.7, 1.05, dot(k, k))) * 0.8);
	}
	float zona = 1.0 - smoothstep(0.07, 0.11, abs(q.x));
	float g = puntos_d(q, 0.015, 0.0040, 0.35, s) * zona;
	float punta = puntos_d(q, 0.015, 0.0008, 0.35, s) * zona;
	c = mix(c, c * vec3(0.95, 0.50, 0.45), g * 0.7);
	return mix(c, vec3(0.75, 0.66, 0.42), punta * 0.45);
}

// Dónde cae este punto de la piel dentro del dibujo (0..1; afuera = no hay tatuaje).
// sitio = capa + 1, centro en la UV, tamaño en metros. m = metros por UV (derecha, abajo).
vec2 en_tatuaje(vec2 uv, vec4 sitio, vec4 m) {
	vec2 d = uv - sitio.yz;
	return vec2(dot(m.xy, d), dot(m.zw, d)) / sitio.w + 0.5;
}

vec3 con_tinta(vec3 c, vec4 t, vec2 q) {
	vec2 dentro = step(vec2(0.01), q) * step(q, vec2(0.99));
	return mix(c, t.rgb * (0.55 + 0.45 * c / max(max(c.r, max(c.g, c.b)), 0.01)), t.a * dentro.x * dentro.y * 0.95);
}
